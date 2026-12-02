extends Node
## Plays through Case 1 automatically, the way a playtester would, and checks
## each step works. Run it from the project folder:
##   godot --headless --path . res://tests/playthrough_test.tscn
## Exits with code 0 if everything passed, 1 if something failed.
##
## To start at Case 2 through the F12 dev skip (quicker while building Case 2):
##   godot --headless --path . res://tests/playthrough_test.tscn -- --from=case2
##
## To also save screenshots (needs a display, so not --headless):
##   godot --path . res://tests/playthrough_test.tscn -- --screenshots=/some/folder

const MAIN_SCENE := preload("res://scenes/main.tscn")

var main: Node
var failures: Array[String] = []
## Choices the bot should pick, in order, when it sees them. Anything else
## picks the first option.
var choice_plan: Array[String] = ["… 75 kg…?"]
var screenshot_dir := ""
var from_case2 := false
var _shots_taken: Array[String] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			screenshot_dir = arg.trim_prefix("--screenshots=")
		elif arg == "--from=case2":
			from_case2 = true
	Engine.time_scale = 1.0 if screenshot_dir != "" else 8.0
	# Real mouse clicks/hover on the window must not reach the game: the test
	# clicks for itself (push_input still works), and a stray click on someone
	# would change the story mid-test.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Audio.click_cooldown = 0.0
	EventLog.upload_url = ""  # don't send test runs to the team's Drive folder
	for problem in Story.validate():
		_fail("story: " + problem)
	main = MAIN_SCENE.instantiate()
	main.nudge_after = 0.0  # nudges are tested separately below
	add_child(main)
	await _play()
	if failures.is_empty():
		print("PASS: %s played start to finish" % ("Case 2" if from_case2 else "Case 1 and Case 2 so far"))
	else:
		for failure in failures:
			printerr("FAIL: ", failure)
	# Sounds still playing at quit show up as leaks, so stop them first.
	for player in Audio.get_children():
		player.stop()
		player.stream = null
	await get_tree().create_timer(0.2, true, false, true).timeout
	get_tree().quit(0 if failures.is_empty() else 1)


func _play() -> void:
	_check_voices()
	if from_case2:
		while not main.title_screen.visible:
			await get_tree().process_frame
		await _shot("title_skip")
		main.title_screen.get_node("SkipButton").pressed.emit()  # the title screen's Skip to Case 2
		_expect("case_01" in GameState.solved_cases and main.hud.is_tool_shown("camera"),
			"the dev skip finishes Case 1")
		_expect("park" in GameState.visited_locations, "the dev skip marks Case 1 places as visited")
		await _settle()
		await _play_case2()
		return
	await _settle()
	main.options_button.pressed.emit()
	_expect(main.options.visible, "the gear button opens Options")
	await _shot("options")
	main.options._sound.button_pressed = false
	_expect(Audio.is_muted(), "Sound: off mutes the game")
	main.options._sound.button_pressed = true
	_expect(not Audio.is_muted(), "Sound: on unmutes it")
	main.options.close()
	_expect(GameState.current_location == "office", "stays in the office after the letters")
	_expect("arya_half_photo" in GameState.found_clues, "Arya's half of the photo is added automatically")
	_expect(not GameState.is_location_unlocked("park"), "only the flower shop is open at first")
	main.nudge_after = 0.5
	await get_tree().create_timer(1.0).timeout
	await _settle()
	main.nudge_after = 0.0
	_expect(GameState.has_flag("nudged_shop"), "the Detective nudges towards the flower shop")
	await _travel("flower_shop")
	_expect("arya" in GameState.met_characters, "walking into the shop starts Arya's scene")
	_expect(GameState.is_location_unlocked("park"), "Arya unlocks the park")
	_expect(main.hud.is_tool_shown("notebook") and main.hud.is_tool_shown("map"), "notebook and map are unlocked")
	_expect(not main.hud.is_tool_shown("camera"), "camera stays hidden until Arya's gift")
	_expect(GameState.notes.get("arya", []).size() == 2, "Arya's answers go in the notebook")
	_expect("felix" not in GameState.met_characters and not GameState.notes.get("felix", []).is_empty(), "Felix is only heard of (a silhouette) until you meet him")

	await _travel("park")
	await _shot("park")
	await _check_spam_click("Walker1")
	await _check_click_switch()
	await _click("Walker1", true)
	_check_animals()
	await _click("Cat1")
	await _click("Kangaroo2")
	await _click("Dog2", true)
	_expect(not GameState.has_flag("alex_done"), "the animals aren't Alex")
	await _click("Marwan")
	_expect(not GameState.has_flag("alex_done"), "Marwan isn't Alex")
	await _click("Alex")
	_expect("felix_in_photo" in GameState.found_clues, "Alex's photo adds the Felix clue")
	_expect(GameState.is_location_unlocked("bar"), "Alex unlocks the bar")
	var badge: Label = main.hud.get_node("%NotebookButton").get_child(0)
	_expect(badge.visible and int(badge.text) >= 2, "new notebook entries show a count on the icon")
	await _shot("hud_badge")
	main.notebook.open("case_01")
	await _shot("notebook_case")
	await _check_no_page_flash()
	main.notebook._show_page(main.notebook._page_count - 1)
	await _shot("notebook_case_clues")
	main.notebook.view_clue("felix_in_photo")
	await _shot("notebook_clue_zoom")
	main.notebook.close()
	main.notebook.open("alex")
	await _check_notebook_fits("Alex's page")
	await _shot("notebook_residents")
	main.notebook.close()
	main.notebook.open("regina")
	await _check_notebook_fits("Regina's page")
	main.notebook.close()

	await _travel("bar")
	await _click("Felix")
	_expect("felix" in GameState.met_characters, "meeting Felix reveals him")
	await _click("Bartender")
	await _click("Bartender", true)
	_expect(main.location.get_hotspot("Bartender")._exchanges == 2, "the bartender has a second joke")
	_expect(EventLog.has_event("felix_nonsense_branch"), "the 75 kg detour leads back to the pigeon")
	_expect(GameState.is_location_unlocked("pond"), "Felix unlocks the pond")

	await _travel("pond")
	_expect(GameState.has_flag("saw_ducks"), "the pond shows the ducks")
	main.nudge_after = 0.5
	await get_tree().create_timer(1.0).timeout
	await _settle()
	main.nudge_after = 0.0
	_expect(GameState.has_flag("nudged_ducks"), "standing still at the pond makes the Detective mutter about Felix")
	await _travel("bar")
	_expect(not main.location.get_hotspot("Felix").visible, "Felix has sobered up after the pond")
	await _click("FelixSober")
	_expect("pigeon_photo" in GameState.found_clues, "Felix gives the pigeon photo")
	_expect(GameState.is_location_unlocked("plaza"), "Felix unlocks the plaza")
	await _click("FelixSober")
	_expect(EventLog.has_event_with("knot", "felix_after"), "Felix has a line after giving the photo")
	await _travel("park")
	await _click("Alex")
	_expect(EventLog.has_event_with("knot", "alex_after"), "Alex has a line after their scene")
	await _travel("flower_shop")
	await _click("Arya")
	_expect(EventLog.has_event_with("knot", "arya_felix"), "Arya has a line mid-case")
	await _travel("pond")
	_expect(EventLog.has_event_with("knot", "pond_again"), "the pond doesn't replay the ducks")

	main.map_screen.open()
	await _shot("map")
	main.map_screen.close()
	await _travel("plaza")
	_expect(not main.hud.is_holding_photo(), "the plaza doesn't hold the photo up by itself")
	main.notebook.open("case_01")
	main.notebook.view_clue("pigeon_photo")
	await _shot("notebook_zoom_hold")
	main.notebook.hold_clue("pigeon_photo")
	_expect(main.hud.is_holding_photo() and not main.notebook.visible, "Hold it up puts the photo on screen")
	await _check_layout("plaza holding the photo")
	await _shot("plaza")
	await _click("Pigeon2", true)
	await _click("Pigeon4", true)  # a very short reply ("Coo.") still gets a whole bubble
	_expect("case_01" not in GameState.solved_cases, "a wrong pigeon doesn't solve the case")
	# The Arrest tag (got Felix's photo): a wrong pigeon protests, the right one is caught.
	main.location.get_hotspot("Pigeon2").chase()
	await _settle()
	_expect(EventLog.has_event_with("knot", "arrest_wrong") and "case_01" not in GameState.solved_cases, "arresting a wrong pigeon doesn't solve the case")
	await _click("ScarfPigeon")
	_expect("case_01" not in GameState.solved_cases, "clicking the right pigeon only gets its bubble")
	main.location.get_hotspot("ScarfPigeon").chase()
	await _settle()
	_expect("case_01" in GameState.solved_cases, "the right pigeon solves the case")
	_expect(main.hud.is_tool_shown("camera"), "Arya's gift unlocks the camera")
	_expect(EventLog.has_event("camera_opened"), "Arya's gift opens the camera")
	_expect(not main.hud.is_tool_shown("pigeon"), "only one Jason in the last scene (no HUD companion yet)")
	await _play_case2()


## Case 2, from just after Case 1's SOLVED stamp.
func _play_case2() -> void:
	# Calling it a night: the park can be visited, empty (night wandering), then home.
	_expect(GameState.is_night, "after Case 1 it's night")
	await get_tree().create_timer(0.5).timeout  # the icon flips over
	_expect(main.hud.time_icon_art() == "time_night", "the time icon shows the moon")
	_expect(GameState.current_location == "flower_shop", "Case 2 starts where Case 1 ended")
	main.map_screen.open()
	main.map_screen.get_pin("park").pressed.emit()
	await _settle()
	_expect(GameState.current_location == "park", "at night the park can be visited")
	_expect(EventLog.has_event_with("knot", "night_park"), "the park gets its night arrival line")
	_expect(EventLog.has_event_with("knot", "night_roam"), "Jason says there's nothing to find at night")
	var awake: Array = main.location.get_hotspots().filter(func(h): return h.visible)
	_expect(awake.is_empty(), "the park is empty at night")
	await _travel("office")
	_expect(EventLog.has_event_with("knot", "home_arrive"), "arriving home plays Jason's line")
	await _shot("office_night")
	await _click("Bed")
	_expect(EventLog.has_event_with("knot", "office_bed"), "clicking the bed goes to sleep")
	_expect(GameState.has_flag("window_note"), "the note says to look out the window")
	await _click("Bed")
	_expect(EventLog.has_event_with("knot", "bed_not_now"), "no sleeping again during Case 2")
	await _click("Window")
	_expect(GameState.current_location == "office_window", "the player stays at the window after the lines")
	main.open_camera()
	await get_tree().process_frame
	_expect(not main.location._step_back.visible, "the Step back tab hides while the camera is open (never in a photo)")
	var arya: Control = main.location.find_child("Arya", true, false)
	arya.scale.x = -1.0  # facing left
	var centre := arya.get_global_transform() * (arya.size / 2)
	var scored: Array = main.camera_screen._scored_subjects()
	_expect(not scored.is_empty() and (scored.filter(func(e): return e[1] == "Arya")[0][2] as Rect2).has_point(centre),
		"the focus box sits on Arya when he faces left")
	await main.camera_screen.snap()
	_expect("Arya" in GameState.photos[-1].subjects, "Arya counts as in the window photo, whichever way he's running")
	main.camera_screen.close()
	await get_tree().process_frame
	_expect(main.location._step_back.visible, "the Step back tab is back after the camera")
	var test_print := Polaroid.new()
	add_child(test_print)
	test_print.size = Vector2(260, 260 / Polaroid.ASPECT)
	test_print.setup("", "Detective Office · night")
	var cap: Label = test_print._caption
	_expect(cap.get_theme_font("font").get_string_size(cap.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cap.get_theme_font_size("font_size")).x <= test_print.size.x,
		"long photo captions shrink to fit the polaroid")
	test_print.queue_free()
	await _shot("window_closeup")
	_expect(main.location.step_back(), "a Step back tab shows once the lines are done")
	await _settle()
	_expect(GameState.has_flag("saw_arya") and GameState.current_location == "office",
		"Step back returns to the office")
	await _shot("office_after_window")
	_expect(main.location.step_back(), "the To the street tab shows once you've seen Arya")
	await _settle()
	_expect(GameState.current_location == "street" and GameState.has_flag("street_mutter"),
		"outside, Arya's gone and the Detective wants to head back")
	await _shot("street_night")
	# Felix peeks from behind the houses: only the gaps between them show him.
	var peek1: Hotspot = main.location.get_hotspot("FelixPeek1")
	await get_tree().create_timer(0.6).timeout  # his slide-out (0.45 s) is done
	var houses := main.location.find_child("Houses", false, false) as PlaceholderArt
	# Points on his drawing: the ones behind a house wall don't click, the ones in the gap do.
	var behind := 0
	var in_gap := 0
	for x in range(0, int(peek1.size.x), 4):
		for y in range(0, int(peek1.size.y), 4):
			var local := Vector2(x, y)
			if not peek1.is_drawn_at(local):
				continue
			var on_houses := houses.is_opaque_at(houses.get_global_transform().affine_inverse() * (peek1.get_global_transform() * local))
			if on_houses and not peek1._has_point(local):
				behind += 1
			elif not on_houses and peek1._has_point(local):
				in_gap += 1
	_expect(behind > 0 and in_gap > 0, "only the part of Felix in the gap is clickable, not what's behind a house")
	await _click("FelixPeek1")
	_expect(GameState.has_flag("saw_felix_peek") and not peek1.visible, "Felix ducks when clicked")
	await _shot("street_felix_2")
	await _click("FelixPeek2")
	await _shot("street_felix_3")
	await _click("FelixPeek3")
	_expect(GameState.has_flag("felix_peek_3") and not main.location.get_hotspot("FelixPeek3").visible, "Felix's third peek, then he's gone")
	await _shot("street_felix_gone")
	# Tom at the lit window: a photo subject (no snap, so the notebook's photo count stays as it was).
	main.open_camera()
	main.camera_screen.set_zoom(3.0)
	main.camera_screen.aim_at(main.location.get_hotspot("TomWindow").get_global_rect().get_center())
	await get_tree().process_frame
	var at_window: Array = main.camera_screen._scored_subjects()
	_expect(not at_window.is_empty() and at_window[0][1] == "TomWindow", "Tom can be photographed through his window")
	main.camera_screen.close()
	await get_tree().process_frame
	await _click("TomWindow")
	_expect(GameState.has_flag("saw_tom") and GameState.has_flag("tom_blinds"), "Tom pulls his blinds")
	await _shot("street_tom_blinds")
	main.map_screen.open()
	main.map_screen.get_pin("flower_shop").pressed.emit()
	await _settle()
	_expect(GameState.current_location == "street", "at night the flower shop is shut")
	_expect(EventLog.has_event_with("knot", "too_late_flower_shop"), "the flower shop gets its shut-for-the-night line")
	# Going home by the map (not the street door) still plays Alex's scene, so the night can't get stuck.
	main.map_screen.open()
	main.map_screen.get_pin("office").pressed.emit()
	await _settle()
	_expect(EventLog.has_event_with("knot", "office_heard_dog"), "taking the map home first hears the dog outside")
	_expect(GameState.has_flag("saw_dog_night") and GameState.has_flag("asked_alex_arya")
		and GameState.has_flag("alex_left"), "a dog runs past, then Alex asks for help")
	_expect(main.location.step_back(), "the Back to office tab shows on the street")
	await _settle()
	_expect(GameState.current_location == "office", "after Alex, the door goes back inside")
	await _click("Bed")
	_expect(not GameState.is_night and GameState.has_flag("morning"), "back to bed, then it's morning")
	_expect(GameState.has_flag("letter_waiting"), "in the morning there's a dirty letter")
	_expect(main.location._step_back != null and main.location._step_back_allowed(), "by day the To the street tab still leads outside")
	main.map_screen.get_pin("park").pressed.emit()
	await _settle()
	_expect(GameState.current_location == "office" and EventLog.has_event_with("knot", "letter_first"),
		"the letter comes before the town")
	await _click("Letter")
	_expect(EventLog.has_event("shake_done"), "the letter gets shaken clean")
	_expect("case_02" in GameState.opened_cases and "dog_photo_ruined" in GameState.found_clues,
		"Alex's letter opens Case 2 with the ruined photo")
	_expect(EventLog.has_event_with("knot", "alex_letter_ps"), "asking Alex about Arya adds a P.S.")
	_expect(EventLog.has_event_with("knot", "letter_short_legs"), "seeing the dog last night gets a line")
	_expect(not main.map_screen.visible, "after the letter the town is open: no map pop-up")
	# Open world: Felix and Arya deny the night, then talk about the dog.
	await _travel("bar")
	await _click("FelixSober")
	_expect(GameState.has_flag("asked_felix_peek"), "Felix denies peeking (only if you saw him)")
	_expect(GameState.has_flag("felix_window_slip"), "Felix lets slip about the window")
	await _click("FelixSober")
	_expect(GameState.has_flag("asked_felix_dog"), "Felix talks about the dog")
	_expect(not GameState.picked_choices.is_empty(), "picked choices are remembered (greyed out next time)")
	_expect(main.location.get_hotspot("BartenderDay").visible and not main.location.get_hotspot("Bartender").visible,
		"by day the bartender gets asked about dogs")
	var lights: BarLights = main.location.get_node("Lights")
	for i in 6:
		lights.toggle(i % 4)
	_expect(not lights.is_on(2) and lights.is_on(0) and GameState.counters.get("bar_lamp_clicks") == 6, "the bar lamps switch on and off")
	_expect(EventLog.count_events("bar_lamp") == 6, "fiddling with the lamps is counted (the bartender says something)")
	main.open_camera()
	var bubbles: Array = main.location.find_children("*", "PanelContainer", true, false).filter(func(n): return n.has_meta("speech_bubble"))
	_expect(not bubbles.is_empty() and bubbles.all(func(n): return not n.visible), "speech bubbles hide while the camera is open")
	main.camera_screen.close()
	await _shot("bar_lights")
	await _travel("flower_shop")
	_expect(not main.location.get_hotspot("Pigeon").visible, "Jason isn't left behind at the flower shop")
	await _click("Arya")
	_expect(GameState.has_flag("asked_arya_night"), "Arya denies being out last night")
	await _click("Arya")
	_expect(GameState.has_flag("dog_detail_1"), "Arya gives a detail about the dog")
	await _travel("alex_house")
	await _click("Alex")
	_expect(GameState.has_flag("dog_detail_3"), "Alex describes their dog at home")
	await _travel("park")
	_expect(GameState.has_flag("dog_hunt"), "Jason asks which one's Alex's dog")
	await _shot("park_case2")
	await _click("Tom")
	_expect(EventLog.has_event_with("knot", "tom_peeping"), "Tom remembers the peeping Tom")
	await _click("Walker1")
	_expect(GameState.has_flag("dog_detail_2"), "Regina gives a detail about the dog")
	# The camera: snap the dachshund, then fill the notebook's 9 photo slots.
	var cam: CameraScreen = main.camera_screen
	main.open_camera()
	_expect(cam.visible and not main.hud.visible, "the camera opens over the scene (HUD hidden)")
	cam.set_zoom(3.0)
	cam.aim_at(main.location.get_hotspot("AlexDog").get_global_rect().get_center())
	await get_tree().process_frame
	await cam.snap()
	_expect("AlexDog" in GameState.photos[-1].subjects and GameState.photos[-1].label == "Park" and not GameState.photos[-1].night, "a photo of the dog, captioned with the place (a sun for day)")
	_expect(GameState.photos[-1].subjects[0] == "AlexDog" and GameState.has_flag("photo_park_alexdog"), "what you aim at is the main subject")
	if screenshot_dir != "":
		await get_tree().create_timer(0.5).timeout  # let the flash fade
	await _shot("camera")
	cam.set_zoom(3.0)
	await get_tree().process_frame
	_expect(is_equal_approx(main.location_layer.scale.x, 3.0), "zooming in scales the scene")
	while not cam.is_full():
		await cam.snap()
	_expect(GameState.photos.size() == GameState.PHOTO_SLOTS and cam._shutter.disabled, "9 photos fill the notebook; the shutter greys out")
	cam.close()
	_expect(main.hud.visible and main.location_layer.scale == Vector2.ONE, "closing the camera puts the scene back")
	main.notebook.open()
	await get_tree().process_frame
	main.notebook._switch_tab(Notebook.Tab.PHOTOS)
	await get_tree().process_frame
	_expect(main.notebook._photos_tab.visible, "the Photos tab shows once there are photos")
	GameState.remove_photo(GameState.photos[0].id)
	_expect(GameState.photos.size() == GameState.PHOTO_SLOTS - 1 and not cam.is_full(), "throwing a photo away frees a slot")
	_expect(GameState.photos[-1].subjects.size() > 0, "photos remember who's in them")
	await _shot("notebook_photos")
	main.notebook.close()
	await _settle()
	await _check_show_photo()
	await _check_board()
	var alex_dog: Hotspot = main.location.get_hotspot("AlexDog")
	# The Grab button is in the animal's speech bubble (a floating tag got covered by bubbles).
	_expect(alex_dog.knot == "" and alex_dog.tag_active(), "clicking a chaseable animal only gets a bubble, with a Grab button")
	alex_dog.clicked.emit(alex_dog)
	await get_tree().create_timer(0.3).timeout
	_expect(alex_dog.find_child("TagButton", true, false) != null, "the animal's bubble has the Grab button")
	await _click("ParkDog1")
	_expect(not Story.is_running and not GameState.has_flag("tracked"), "clicking an animal doesn't start a chase")
	var grab := alex_dog.find_child("TagButton", true, false) as Button
	if grab == null or not grab.visible:  # the bubble may have closed meanwhile: click the dog again
		alex_dog.clicked.emit(alex_dog)
		await get_tree().create_timer(0.3).timeout
		grab = alex_dog.find_child("TagButton", true, false) as Button
	await get_tree().create_timer(1.1).timeout  # past the click cooldown
	grab.pressed.emit()  # the Grab button in the dog's bubble
	await _settle()
	_expect(GameState.has_flag("tracked_alex_dog"), "picking Alex's dog sends Jason after it")
	_expect(EventLog.has_event_with("knot", "pick_alex_dog_legs"), "seeing the dog last night pays off")
	_expect(main.hud.is_tool_shown("poop_gps"), "the poop GPS appears")
	_expect(main.map_screen.trail_stops() == ["park", "street"], "the poop trail leads to the street")
	main.map_screen.open()
	await get_tree().create_timer(1.2).timeout  # let the new leg grow in
	var gps: TextureButton = main.map_screen.gps
	_expect(gps.visible and gps.button_pressed, "the map's Poop GPS switch shows, on, once there's a trail")
	gps.button_pressed = false
	_expect(not main.map_screen._trail.visible, "switching the Poop GPS off hides the trail")
	gps.button_pressed = true
	await _shot("map_trail")
	main.map_screen.close()
	await _travel("street")
	_expect(not main.location.get_hotspot("FelixPeek1").visible and main.location.get_hotspot("TomBlinds").visible,
		"by day the street is quiet")
	await _shot("street_day")
	_expect(main.location.get_hotspot("TrailAnimal").art_id == "alex_dog", "the picked animal hides by the bins")
	await _click("TrailAnimal")
	_expect(GameState.has_flag("trail_at_bar"), "it bolts, and the trail grows to the bar")
	_expect(main.location.step_back(), "the Back to office tab shows on the street")
	await _settle()
	_expect(GameState.current_location == "office" and not GameState.has_flag("go_to_bed"),
		"by day the street door goes back inside without bedtime")
	await _travel("bar")
	_expect(EventLog.has_event_with("knot", "bar_felix_hat"), "Felix sticks to the hat")
	_expect(main.hud.is_tool_shown("poop_gps"), "the poop button shows after the magic-poo reveal")
	main.hud.poop_gps_pressed.emit()
	_expect(main.poop_mode and main.location.get_hotspot("Dennis").mouse_default_cursor_shape == Control.CURSOR_CROSS,
		"the poop button turns on poop mode (splat cursor over people)")
	await _click("Dennis")
	await get_tree().create_timer(0.5).timeout  # the drop falls
	_expect(EventLog.count_events("pooped_on") == 1 and not main.poop_mode, "Jason poops on someone for fun")
	main.hud.poop_gps_pressed.emit()
	await _click("Taps")
	await get_tree().create_timer(0.5).timeout
	_expect(EventLog.count_events("pooped_on") == 1, "the scenery can't be pooped on")
	_expect(main.location.get_hotspot("TrailAnimal").art_id == "alex_dog", "the picked animal hides at the bar")
	await _click("TrailAnimal")
	_expect(GameState.has_flag("trail_at_plaza"), "it bolts, and the trail grows to the plaza")
	await _travel("plaza")
	var hopper: Hotspot = main.location.get_hotspot("TrailAnimal")
	var start_spot := hopper.position
	await _click("TrailAnimal")
	await get_tree().create_timer(0.5).timeout
	_expect(not GameState.has_flag("caught") and hopper.position != start_spot, "the first click makes it jump")
	await _shot("plaza_catch")
	await _click("TrailAnimal")
	await get_tree().create_timer(0.5).timeout
	await _click("TrailAnimal")
	_expect(GameState.has_flag("caught"), "caught it in the plaza crowd")
	_expect(main.map_screen.trail_stops().size() == 5, "the trail ends at Alex's house")
	await _travel("alex_house")
	_expect(GameState.has_flag("case2_solved") and GameState.has_flag("jason_hat"), "Alex's dog solves the case and Jason gets a hat")
	_expect(GameState.case_results.get("case_02") == "SOLVED", "the right dog gets the SOLVED stamp")
	# The other endings, straight from the story (no replaying the trail).
	for ending in [["kazama", "SOLVED?", "jason_hat_wacky"], ["kangaroos", "SOLVED?", "jason_hat_wacky"], ["cat_1", "NOT SOLVED", ""]]:
		GameState.solved_cases.erase("case_02")
		for flag in ["tracked_alex_dog", "tracked_kazama", "tracked_kangaroos", "tracked_cat_1", "case2_done", "jason_hat_wacky"]:
			GameState.flags.erase(flag)
		GameState.set_flag("tracked_" + ending[0])
		Story.run("alex_house_ending")
		await _settle()
		_expect(GameState.case_results.get("case_02") == ending[1], "giving Alex %s gets %s" % [ending[0], ending[1]])
		_expect(ending[2] == "" or GameState.has_flag(ending[2]), "%s gets the wacky hat" % ending[0])
	_expect(GameState.has_flag("gave_kazama") and GameState.has_flag("gave_kangaroos"), "Kazama and the kangaroos set up the next letters")
	_expect(main.map_screen.trail_stops().is_empty(), "the poop trail clears once the case is over")
	main.map_screen.get_pin("park").pressed.emit()
	await _settle()
	_expect(GameState.current_location == "alex_house" and EventLog.has_event_with("knot", "go_office_first"),
		"after the ending, the office comes first")
	await _travel("office")
	_expect(main.location.get_hotspot("PigeonCigar") == null and main.location.get_hotspot("Pigeon") == null,
		"Jason isn't a clickable in the office (he's with you)")
	_expect(GameState.has_flag("board_unlocked") and main.location.get_hotspot("Board").visible, "the case board works after Case 2")
	# From the office it plays on by itself: bed, the letters, the end (playtest: it used to stop here).
	_expect(EventLog.has_event_with("knot", "bed_last_night") and EventLog.has_event_with("knot", "letters_pile"), "back at the office: bed, then the pile of letters, without clicking")
	_expect(EventLog.has_event_with("knot", "letters_pick_alex") or EventLog.has_event_with("knot", "letters_end"), "a letter from the pile, then the end")
	_expect(EventLog.has_event("game_end"), "the game reaches the end screen")


## Clicks through cards, dialogue and the notebook until the story is idle.
func _settle() -> void:
	for i in 3000:
		await get_tree().process_frame
		if EventLog.has_event("game_end"):
			return
		if main.title_screen.visible:
			await _check_layout("title screen")
			await _shot("title")
			main.title_screen.start()
		elif main.card_screen.visible:
			if screenshot_dir != "":
				await get_tree().create_timer(2.0).timeout  # let the card's animation finish
			await _check_layout("card " + main.card_screen.get_node("%Art").art_id)
			await _shot("card_" + main.card_screen.get_node("%Art").art_id)
			var pinned: Polaroid = main.card_screen.get_node("%Pinned")
			if pinned.visible:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				main.card_screen._on_pinned_input(click, true)
				_expect(main.card_screen._pinned_zoom.visible, "clicking the photo pinned to a letter shows it big")
				await _shot("letter_photo_zoom")
				main.card_screen._on_pinned_input(click, false)
			main.card_screen.press()
		elif main.shake_screen.visible:
			await _check_layout("hold and shake")
			await _shot("shake")
			# A real shake: hold the button, move left and right.
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = true
			main.shake_screen._gui_input(press)
			for dx in [90.0, -90.0, 90.0, -90.0]:
				var move := InputEventMouseMotion.new()
				move.relative = Vector2(dx, 0)
				main.shake_screen._gui_input(move)
			# (This branch repeats while the clean letter fades out, so the count keeps growing.)
			_expect(main.shake_screen._shakes >= 3, "shaking left and right knocks the poop off")
			main.shake_screen.finish()
		elif main.case_board.visible:
			_expect(main.case_board.box_only or GameState.has_flag("board_unlocked"), "the case board only opens after Case 2")
			await _shot("case_board_end" if not main.case_board.box_only else "photo_box")
			main.case_board.close_board()
		elif main.camera_screen.visible:
			await _check_layout("camera")
			if screenshot_dir != "":
				await get_tree().create_timer(1.0).timeout  # let it fade in
			await _shot("viewfinder")
			main.camera_screen.close()
		elif main.notebook.visible:
			await _check_layout("notebook")
			if screenshot_dir != "":
				await get_tree().create_timer(2.5).timeout  # let the stamp animation play
				await _shot("notebook_%s_%d" % [GameState.current_location, GameState.solved_cases.size()])
			main.notebook.close()
		elif main.dialogue_box.visible and main.dialogue_box.is_waiting_for_choice():
			await _check_layout("dialogue choice '%s'" % main.dialogue_box.get_choice_texts()[0])
			await _shot("dialogue_" + main.dialogue_box.get_choice_texts()[0].left(12).validate_filename())
			main.dialogue_box.choose(_pick_choice(main.dialogue_box.get_choice_texts()))
		elif main.dialogue_box.visible:
			if main.dialogue_box._ready_to_advance:
				_expect(main.dialogue_box._arrow.visible, "the continue arrow shows once a line is typed")
				await _shot("dialogue_arrow")
			main.dialogue_box.advance()
			await _check_layout("dialogue at " + GameState.current_location)
		elif not Story.is_running:
			return
	_fail("the story got stuck")


## Sends two real mouse clicks 0.15 s apart to a hotspot, the way a player
## spamming it would. Only the first may count (1 s click cooldown).
## Gibberish voices: set per character, the Detective and Jason only tick,
## anyone else gets the same voice from their name every time.
func _check_voices() -> void:
	_expect(Audio.voice_banks().size() == 5, "the five gibberish voice banks load")
	_expect(GameState.voice_for("Alex").get("bank") == "female_low", "Alex talks in the voice set in characters.json")
	_expect(GameState.voice_for("Detective").is_empty() and GameState.voice_for("Pigeon").is_empty()
		and GameState.voice_for("Pigeon_unnamed").is_empty(), "the Detective and Jason don't talk gibberish")
	var stranger := GameState.voice_for("Dennis")
	_expect(not stranger.is_empty() and stranger == GameState.voice_for("Dennis"), "someone with no voice set gets one from their name")
	GameState.voice_pitch["alex"] = 1.3
	_expect(is_equal_approx(GameState.voice_for("Alex").pitch, 1.3), "~ voice_pitch changes someone's pitch")
	GameState.voice_pitch.clear()
	Audio.start_babble(GameState.voice_for("Felix"))
	_expect(Audio.is_babbling(), "a voice babbles while a line types")
	Audio.stop_babble()
	_expect(Audio._random_take("pigeon_accent_rafa").begins_with("pigeon_accent_rafa_"), "a pigeon plays one of its accent's takes")
	OptionsPanel.screen_shake = true
	OptionsPanel.impact_pause = true
	var speed := Engine.time_scale
	await main.impact()
	# The shake is 5 short steps; at the test's 8x speed give it frames to finish.
	for i in 120:
		if main.position == Vector2.ZERO:
			break
		await get_tree().process_frame
	_expect(Engine.time_scale == speed and main.position == Vector2.ZERO and EventLog.has_event("impact"), "the test shake and pause play and settle back")
	OptionsPanel.screen_shake = false
	OptionsPanel.impact_pause = false


## The Show photo button in a talk menu: pick a photo, they react, the menu
## comes back. Alex knows the dog in the park photo; a 3rd photo is too many.
func _check_show_photo() -> void:
	var box: DialogueBox = main.dialogue_box
	var dog_photo: String = GameState.photos[-1].id
	_expect(GameState.photos[-1].shows.has("alex_dog"), "a photo remembers what it shows (photo_as)")
	main.notebook.hold_clue(dog_photo)
	_expect(main.hud.is_holding_photo(), "a photo can be held up from the notebook")
	main.hold_photo("off")
	Story.run("alex_home_again")
	for shown in 3:
		await _until(func(): return box.is_waiting_for_choice())
		_expect(box._show_button != null and box._show_button.visible, "a talk menu has the Show photo button")
		box.choose(box.get_choice_texts().size())
		await _until(func(): return main.photo_picker.visible)
		main.photo_picker.choose(dog_photo)
		await _until(func(): return box.visible and box._text.text.begins_with("THAT'S PIPI") or box._text.text.contains("photo album"))
		_expect(box._text.text.contains("photo album") == (shown == 2),
			"Alex knows the dog in the photo (%s)" % box._text.text)
		box.advance()
		box.advance()
	await _until(func(): return box.is_waiting_for_choice())
	box.choose(box.get_choice_texts().size() - 1)  # I'm on it.
	await _until(func(): return not Story.is_running)
	_expect(EventLog.count_events("photo_shown") == 3, "showing photos is logged")


## The office case board: box a photo (frees a notebook slot), pin it to a
## case (Jason comments the first time), take it back out.
func _check_board() -> void:
	var board: CaseBoard = main.case_board
	var count := GameState.photos.size()
	var id: String = GameState.photos[0].id
	Story.run("office_photo_box")
	await _until(func(): return board.visible)
	board.select(id)
	_expect(board.box_only and not board._cases.visible, "the photo box opens without the case cards")
	_expect(not board._actions.get_children().any(func(b): return b is Button and b.text.begins_with("Pin")), "no pinning in the photo box")
	board.close_board()
	await _until(func(): return not Story.is_running)
	Story.run("office_board")
	await _until(func(): return board.visible)
	board.select(id)
	board._move(id, "")
	_expect(GameState.photos.size() == count - 1 and GameState.archive.size() == 1, "the photo box takes a photo off the notebook")
	board._pin(id, "case_02")
	await _until(func(): return main.dialogue_box.visible)
	_expect(main.dialogue_box._text.text.contains("Frame it"), "Jason comments on the first pinned photo")
	await _shot("case_board")
	main.dialogue_box.advance()
	main.dialogue_box.advance()
	_expect(GameState.pinned_photos("case_02").size() == 1, "a photo can be pinned to a case")
	board._take_out(id)
	_expect(GameState.photos.size() == count and GameState.archive.is_empty(), "a pinned photo can go back to the notebook")
	board.close_board()
	await _until(func(): return not Story.is_running)


func _until(condition: Callable) -> void:
	for frame in 600:
		if condition.call():
			return
		await get_tree().process_frame
	_fail("waited too long")


func _check_spam_click(hotspot_name: String) -> void:
	var hotspot: Hotspot = main.location.get_hotspot(hotspot_name)
	Audio.click_cooldown = Audio.CLICK_COOLDOWN
	# The cooldown counts from the last click (the map pin), so wait it out first. Real time.
	await get_tree().create_timer(Audio.CLICK_COOLDOWN + 0.1, true, false, true).timeout
	var before := EventLog.count_events("hotspot_clicked")
	var target := _drawn_point(hotspot)
	var motion := InputEventMouseMotion.new()
	motion.position = target
	motion.global_position = target
	get_viewport().push_input(motion, true)  # the GUI needs to know where the mouse is first
	for i in 2:
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = target
			click.global_position = target
			get_viewport().push_input(click, true)  # position is in game coordinates
		await get_tree().create_timer(0.15, true, false, true).timeout
	var counted := EventLog.count_events("hotspot_clicked") - before
	_expect(counted == 1, "spam clicks on %s count once (counted %d)" % [hotspot_name, counted])
	Audio.click_cooldown = 0.0
	await get_tree().create_timer(Hotspot.BUBBLE_SECONDS * 3).timeout


## Clicking the same thing again within 1 s is ignored, but clicking something
## else right away (the last dialogue line, then the person) isn't. Real time.
func _check_click_switch() -> void:
	Audio.click_cooldown = Audio.CLICK_COOLDOWN
	await get_tree().create_timer(Audio.CLICK_COOLDOWN + 0.1, true, false, true).timeout
	var first := Node.new()
	var other := Node.new()
	_expect(Audio.try_click(first), "a first click counts")
	_expect(not Audio.try_click(first), "the same thing clicked again right away doesn't")
	await get_tree().create_timer(Audio.SWITCH_COOLDOWN + 0.05, true, false, true).timeout
	_expect(Audio.try_click(other), "something else clicked straight after does count")
	first.free()
	other.free()
	Audio.click_cooldown = 0.0


## Clicking the case again and again rebuilds the page; nothing from page 2
## (the clue photos) may show while it's being split into pages.
func _check_no_page_flash() -> void:
	var nb: Notebook = main.notebook
	var area := nb._detail_scroll.get_global_rect()
	var seen: Array[Control] = []  # what was on screen in the page area while rebuilding
	for click in 3:
		nb._rebuild()
		for frame in 3:
			await get_tree().process_frame
			if nb._detail.modulate.a == 0.0:
				continue
			for child: Control in nb._detail.get_children():
				if child.is_visible_in_tree() and area.intersects(child.get_global_rect()):
					seen.append(child)
	for frame in 3:
		await get_tree().process_frame
	_expect(nb._detail.modulate.a == 1.0, "the notebook page shows again after rebuilding")
	for child in seen:
		if is_instance_valid(child) and child.get_meta("page", nb._page) != nb._page:
			_fail("rebuilding the notebook page flashes something from page %d" % (child.get_meta("page") + 1))
			return


## Each park animal is its own drawing: clicking it hits the animal, not its
## owner (the animals were cut out of the owners' pictures).
func _check_animals() -> void:
	var owners := {"Cat": "Walker1", "Kangaroo": "Marwan", "Dog": "Alex"}
	for animal in ["Cat1", "Cat2", "Kangaroo1", "Kangaroo2", "Dog1", "Dog2", "Dog3", "Dog4", "Dog5"]:
		var hotspot: Hotspot = main.location.get_hotspot(animal)
		if hotspot == null:
			_fail("the park has no %s" % animal)
			continue
		var point := _drawn_point(hotspot)
		var owner: Hotspot = main.location.get_hotspot(owners[animal.left(-1)])
		_expect(hotspot.is_drawn_at(point - hotspot.global_position), "%s can be clicked" % animal)
		_expect(not owner.is_drawn_at(point - owner.global_position), "clicking %s doesn't hit %s" % [animal, owner.name])


## A point on the hotspot's drawing (clicks on see-through parts don't count),
## as close to its middle as possible.
func _drawn_point(hotspot: Hotspot) -> Vector2:
	var rect := hotspot.get_global_rect()
	var best := rect.get_center()
	var best_distance := INF
	for x in range(0, int(rect.size.x), 10):
		for y in range(0, int(rect.size.y), 10):
			var local := Vector2(x, y)
			var distance := local.distance_to(rect.size / 2)
			if distance < best_distance and hotspot.is_drawn_at(local):
				best = rect.position + local
				best_distance = distance
	return best


## Every page of the notebook's right side fits (nothing cut off), and you can
## flip forward and back.
func _check_notebook_fits(where: String) -> void:
	var nb: Notebook = main.notebook
	for i in 4:
		await get_tree().process_frame
	var bottom := nb._detail_scroll.get_global_rect().end.y
	for page in nb._page_count:
		nb._show_page(page)
		await get_tree().process_frame
		for child in nb._detail.get_children():
			if child.visible and child.get_global_rect().end.y > bottom + 1:
				_fail("%s page %d: '%s' is cut off" % [where, page + 1, child.get("text") if child.get("text") else child.name])
	if nb._page_count > 1:
		nb._show_page(nb._page_count - 1)
		nb._show_page(0)
		_expect(nb._page == 0 and nb._prev.disabled, "%s flips back to page 1" % where)
	await _shot("notebook_pages_%s" % nb._page_count)


## Fails if a visible button overlaps another button or a piece of text.
## Things under a full-screen screen (notebook, map, card, title) are skipped,
## since the player can't see or click them.
func _check_layout(where: String) -> void:
	await get_tree().process_frame
	var blocking := ["Notebook", "MapScreen", "CardScreen", "TitleScreen"]
	var top := -1
	for i in main.get_child_count():
		var layer: Control = main.get_child(i)
		if layer.visible and String(layer.name) in blocking:
			top = i
	var buttons: Array[Control] = []
	var texts: Array[Control] = []
	for node in main.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or _layer_index(control) < top or control.has_meta("decor"):
			continue
		if control is BaseButton:
			buttons.append(control)
		elif (control is Label and control.text != "") or (control is RichTextLabel and control.text != ""):
			texts.append(control)
	for i in buttons.size():
		for other in buttons.slice(i + 1) + texts:
			if buttons[i].is_ancestor_of(other) or other.is_ancestor_of(buttons[i]):
				continue
			var overlap := buttons[i].get_global_rect().intersection(other.get_global_rect())
			if overlap.get_area() > 4.0:
				_fail("%s: '%s' overlaps '%s'" % [where, _describe(buttons[i]), _describe(other)])


func _layer_index(control: Control) -> int:
	var node: Node = control
	while node.get_parent() != main:
		node = node.get_parent()
	return node.get_index()


func _describe(control: Control) -> String:
	return "%s (%s)" % [control.name, control.get("text") if control.get("text") else control.get_class()]


func _pick_choice(options: Array[String]) -> int:
	for i in options.size():
		if options[i] in choice_plan:
			choice_plan.erase(options[i])
			return i
	# Otherwise the first option not asked yet (greyed-out ones come last), like a player would.
	for i in options.size():
		if i >= Story.choices_picked_before.size() or not Story.choices_picked_before[i]:
			return i
	return 0


func _travel(location_id: String) -> void:
	_expect(GameState.is_location_unlocked(location_id), "%s is on the map" % location_id)
	main.map_screen.open()
	var pin: MapPin = main.map_screen.get_pin(location_id)
	if pin == null or pin.disabled:
		_fail("no visible map pin for %s" % location_id)
		return
	await _check_layout("map")
	pin.pressed.emit()
	await _settle()
	await _check_layout(location_id)
	_expect(GameState.current_location == location_id, "travelled to %s" % location_id)


func _click(hotspot_name: String, screenshot_bubble := false) -> void:
	var hotspot: Hotspot = main.location.get_hotspot(hotspot_name)
	if hotspot == null or not hotspot.visible:
		_fail("can't click %s in %s" % [hotspot_name, GameState.current_location])
		return
	hotspot.clicked.emit(hotspot)
	if screenshot_bubble and main.dialogue_box.visible:
		await get_tree().create_timer(0.5).timeout
		await _shot("ask_" + hotspot_name)
	await _settle()  # clicks through the Detective's question, if there is one
	if screenshot_bubble:
		await get_tree().create_timer(Hotspot.BUBBLE_SECONDS * 0.5).timeout
		await _shot("bubble_" + hotspot_name)
	await get_tree().create_timer(Hotspot.BUBBLE_SECONDS * 2.5).timeout
	await _settle()


## Saves a screenshot the first time each name comes up (only with --screenshots).
func _shot(shot_name: String) -> void:
	if screenshot_dir == "" or shot_name in _shots_taken:
		return
	_shots_taken.append(shot_name)
	for i in 3:
		await RenderingServer.frame_post_draw
	var path := "%s/%02d_%s.png" % [screenshot_dir, _shots_taken.size(), shot_name]
	get_viewport().get_texture().get_image().save_png(path)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		_fail(description)


func _fail(message: String) -> void:
	if message not in failures:
		failures.append(message)
