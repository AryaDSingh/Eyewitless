extends Control
## Root of the game. Holds the current location and the overlay screens, and
## is the `ui` that the Story runner calls (show_line, show_card, go_to...).

const LOCATIONS := {
	"office": "res://scenes/locations/office.tscn",
	"office_window": "res://scenes/locations/office_window.tscn",
	"street": "res://scenes/locations/street.tscn",
	"alex_house": "res://scenes/locations/alex_house.tscn",
	"flower_shop": "res://scenes/locations/flower_shop.tscn",
	"park": "res://scenes/locations/park.tscn",
	"bar": "res://scenes/locations/bar.tscn",
	"pond": "res://scenes/locations/pond.tscn",
	"plaza": "res://scenes/locations/plaza.tscn",
}
const START_LOCATION := "office"
const START_KNOT := "start"

## Turn off to load the scene without starting the story (used by tests).
@export var autostart := true
## Seconds with nothing new happening (while the player is free to act) before
## the Detective mutters a nudge (the `nudge` knot). 0 = never.
@export var nudge_after := 25.0

var _idle := 0.0
var _arrive_fade := ColorRect.new()
var _arrive_tween: Tween
var _speed_before_pause := 1.0
## Falling asleep (`~ sleep` / `~ wake`): a dim over the room, Zzz from the bed, eyelids.
var _sleep := Control.new()
var _sleep_dim := ColorRect.new()
var _lids: Array[ColorRect] = []

var location: Location

@onready var location_layer: Control = %LocationLayer
@onready var hud: Hud = %Hud
@onready var dialogue_box: DialogueBox = %DialogueBox
@onready var notebook: Notebook = %Notebook
@onready var map_screen: MapScreen = %MapScreen
@onready var card_screen: CardScreen = %CardScreen
@onready var title_screen: TitleScreen = %TitleScreen
@onready var options_button: Button = %OptionsButton
var options := OptionsPanel.new()
var shake_screen := ShakeScreen.new()
var camera_screen := CameraScreen.new()
var photo_picker := PhotoPicker.new()
var case_board := CaseBoard.new()


## Jason's poop for fun: click his HUD icon, then someone. Splat, a blob, a
## reaction. No tracking (Case 2's tracking is the story's own pick).
var poop_mode := false
const POOP_LINES := {
	"felix": "SEE?! Spies!", "marwan": "My capybaras!", "arya": "Not AGAIN!",
	"alex": "Ew! Not in front of Pipi!", "tom": "Well, I'll be…", "regina": "NO!",
	"bartender": "That's going on your tab.",
	"hoolala": "Ooh la la! Do it again, darling!",
}
const POOP_GENERIC := ["Oi!", "Ew!", "…Rude.", "Really?!", "My good shirt!"]


func _ready() -> void:
	# Ruby's cursors: the magnifier over things in a scene; the hand and fist on the shake screen.
	# The arrow is a stand-in in her ink style until she draws one.
	Input.set_custom_mouse_cursor(preload("res://art/ui/cursor_arrow.png"), Input.CURSOR_ARROW, Vector2(5, 4))
	Input.set_custom_mouse_cursor(preload("res://art/ui/cursor_inspect_hover.png"), Input.CURSOR_HELP, Vector2(17, 17))
	Input.set_custom_mouse_cursor(preload("res://art/ui/cursor_letter_hover.png"), Input.CURSOR_DRAG, Vector2(28, 28))
	Input.set_custom_mouse_cursor(preload("res://art/ui/cursor_letter_shaking.png"), Input.CURSOR_CAN_DROP, Vector2(38, 38))
	Story.ui = self
	Story.started.connect(_on_story_started)
	Story.finished.connect(_on_story_finished)
	GameState.clue_added.connect(_on_clue_added)
	GameState.note_added.connect(_on_note_added)
	GameState.location_unlocked.connect(_on_location_unlocked)
	hud.notebook_pressed.connect(_on_notebook_pressed)
	hud.map_pressed.connect(_on_map_pressed)
	hud.camera_pressed.connect(_on_camera_pressed)
	# The HUD poop button: poop mode (the map has the GPS switch).
	hud.poop_gps_pressed.connect(func(): set_poop_mode(not poop_mode and not Story.is_running))
	map_screen.travel_requested.connect(travel_to)
	GameState.changed.connect(func(): _idle = 0.0)
	# A quick fade from paper colour when arriving somewhere (under the HUD).
	_arrive_fade.color = Color(0.96, 0.94, 0.88, 0)
	_arrive_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrive_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	location_layer.add_sibling(_arrive_fade)
	# Sleep: over the room and the HUD, under the dialogue box and cards.
	_sleep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sleep_dim.color = Color(0.02, 0.02, 0.06, 0)
	_sleep_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sleep.add_child(_sleep_dim)
	for i in 2:
		var lid := ColorRect.new()
		lid.color = Color.BLACK
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sleep.add_child(lid)
		_lids.append(lid)
	_sleep.hide()
	hud.add_sibling(_sleep)
	notebook.hold_requested.connect(func(clue_id: String): hold_photo(clue_id))
	# Muting lasts until the game is closed, even through "Play again".
	# Options (sound, volumes): Ruby's taped paper square with a drawn gear, top left.
	var paper := StyleBoxTexture.new()
	paper.texture = preload("res://art/ui/icon_bg.png")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		options_button.add_theme_stylebox_override(state, paper)
	options_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	options_button.icon = preload("res://art/ui/icon_options.png")
	options_button.pressed.connect(func():
		if Audio.try_click(options_button):
			options.open())
	add_child(shake_screen)
	camera_screen.location_layer = location_layer
	camera_screen.location_getter = func(): return location
	add_child(camera_screen)
	add_child(photo_picker)
	# Under the dialogue box, so Jason can comment while it's open.
	add_child(case_board)
	move_child(case_board, dialogue_box.get_index())
	case_board.say = func(speaker: String, text: String):
		await dialogue_box.show_line(speaker, text, [])
		dialogue_box.hide()
	add_child(options)  # last, so it's on top of everything
	title_screen.settings_pressed.connect(options.open)
	title_screen.skip_pressed.connect(dev_skip_case1)
	if autostart:
		await title_screen.open()
		if _dev_skipped:
			return
		go_to(START_LOCATION)
		Story.run(START_KNOT)


func _process(delta: float) -> void:
	var free := not Story.is_running and not dialogue_box.visible and not poop_mode and not case_board.visible and not photo_picker.visible and not notebook.visible and not map_screen.visible 			and not card_screen.visible and not title_screen.visible and not options.visible and not shake_screen.visible and not camera_screen.visible and location != null
	if nudge_after <= 0 or not free:
		return
	_idle += delta
	if _idle >= nudge_after:
		_idle = 0.0
		EventLog.log_event("nudge", {"location": GameState.current_location})
		Story.run("nudge")


## Places you can go at night (Case 2): the park, bar, plaza and pond are empty (Location.empty_at_night);
## the street plays its own night scenes.
const NIGHT_OPEN := ["park", "bar", "plaza", "pond", "street"]  # the street: its own night scenes


func travel_to(location_id: String) -> void:
	# Close-ups (the office window) go back the way they came, so their step-back
	# knot still runs.
	if location and location.step_back_knot != "" and location.step_back_on_travel:
		Story.run(location.step_back_knot)
		return
	# Case 2 morning: read Alex's letter before going out.
	if GameState.has_flag("morning") and not GameState.has_flag("letter_read") and location_id != GameState.current_location:
		Story.run("letter_first")
		return
	# At night (Case 2) the office, plus a few empty places to wander (NIGHT_OPEN, playtests
	# wanted to explore). Others get their "too late" line.
	if GameState.is_night and location_id != "office" and location_id not in NIGHT_OPEN:
		if location_id != GameState.current_location:
			var knot := "too_late_" + location_id
			Story.run(knot if Story.knots.has(knot) else "too_late")
		return
	# After Case 2's ending, close the case at the office first.
	if GameState.has_flag("case2_done") and location_id != "office" and location_id != GameState.current_location:
		Story.run("go_office_first")
		return
	EventLog.log_event("travel", {"from": GameState.current_location, "to": location_id})
	go_to(location_id)


# --- Dev menu (F12): skip ahead while building. Only when run with the Godot
# editor binary (editor, or the PowerShell command), never in exported builds.

var _dev_skipped := false
var _dev_menu: PopupMenu


func _open_dev_menu() -> void:
	if _dev_menu == null:
		_dev_menu = PopupMenu.new()
		_dev_menu.add_item("Skip to end of Case 1", 0)
		_dev_menu.id_pressed.connect(_on_dev_menu)
		add_child(_dev_menu)
	_dev_menu.popup_centered()


func _on_dev_menu(id: int) -> void:
	if id == 0:
		dev_skip_case1()


## Jumps to just after Case 1's SOLVED stamp, where Case 2 starts.
func dev_skip_case1() -> void:
	if Story.is_running:
		push_warning("Dev skip: wait until the dialogue ends, or use it on the title screen.")
		return
	EventLog.log_event("dev_skip", {"to": "case2_start"})
	if title_screen.visible:
		_dev_skipped = true
		title_screen.start()
	# shortcut: sets Case 1's results directly, without its notebook notes; add notes if Case 2 needs them.
	GameState.open_case("case_01")
	for clue_id in GameState.cases["case_01"].get("clues", {}):
		GameState.add_clue(clue_id)
	for character_id in ["arya", "alex", "felix", "regina", "marwan", "pigeon"]:
		GameState.meet(character_id)
	for flag in ["met_arya", "find_arya", "find_alex", "alex_done", "felix_met", "pond_lead",
			"saw_ducks", "got_pigeon_photo", "been_plaza", "pigeon_caught"]:
		GameState.set_flag(flag)
	for location_id in ["flower_shop", "park", "bar", "pond", "plaza"]:
		GameState.unlock_location(location_id)
		if location_id not in GameState.visited_locations:
			GameState.visited_locations.append(location_id)  # no red "new" circles on the map
	GameState.solve_case("case_01")
	notebook.mark_celebrated("case_01")
	for tool_name in ["notebook", "map", "camera"]:
		show_tool(tool_name)
	go_to("flower_shop")
	Story.run("case2_start")


## A few white feathers flutter down past the splat (Jason was here).
func _feathers(at: Vector2) -> void:
	for i in 3:
		var feather := Control.new()
		feather.top_level = true
		feather.z_index = 61
		feather.mouse_filter = Control.MOUSE_FILTER_IGNORE
		feather.size = Vector2(26, 12)
		feather.pivot_offset = feather.size / 2
		feather.draw.connect(func():
			var shape := PackedVector2Array()
			for a in 16:
				var t := TAU * a / 16
				shape.append(Vector2(13 + 12 * cos(t), 6 + 4.5 * sin(t)))
			feather.draw_colored_polygon(shape, Color(0.98, 0.98, 0.96))
			shape.append(shape[0])
			feather.draw_polyline(shape, Color(0.12, 0.11, 0.1), 1.5, true)
			feather.draw_line(Vector2(2, 6), Vector2(24, 6), Color(0.12, 0.11, 0.1), 1.0))
		feather.position = at + Vector2(randf_range(-70, 70), randf_range(-140, -60))
		feather.rotation = randf_range(-1.0, 1.0)
		add_child(feather)
		var fall := create_tween().set_parallel()
		fall.tween_property(feather, "position:y", feather.position.y + randf_range(120, 180), 1.6).set_ease(Tween.EASE_OUT)
		fall.tween_property(feather, "position:x", feather.position.x + randf_range(-30, 30), 1.6).set_trans(Tween.TRANS_SINE)
		fall.tween_property(feather, "rotation", feather.rotation + randf_range(-1.2, 1.2), 1.6)
		fall.tween_property(feather, "modulate:a", 0.0, 0.6).set_delay(1.0)
		fall.chain().tween_callback(feather.queue_free)


## Poop mode (the HUD poop button): the cursor is a poop, and a splat over
## anyone who can be pooped on; clicking them lets fly. Esc or the button again cancels.
const POOP_CURSOR := preload("res://art/ui/cursor_poop.png")
const SPLAT_CURSOR := preload("res://art/ui/cursor_splat.png")


func set_poop_mode(on: bool) -> void:
	poop_mode = on
	Input.set_custom_mouse_cursor(POOP_CURSOR if on else preload("res://art/ui/cursor_inspect_hover.png"), Input.CURSOR_HELP, Vector2(24, 24) if on else Vector2(17, 17))
	Input.set_custom_mouse_cursor(POOP_CURSOR if on else preload("res://art/ui/cursor_arrow.png"), Input.CURSOR_ARROW, Vector2(24, 24) if on else Vector2(5, 4))
	Input.set_custom_mouse_cursor(SPLAT_CURSOR if on else null, Input.CURSOR_CROSS, Vector2(24, 24))
	if location:
		for hotspot in location.get_hotspots():
			if hotspot.can_be_pooped():
				hotspot.mouse_default_cursor_shape = Control.CURSOR_CROSS if on else Control.CURSOR_HELP
	EventLog.log_event("poop_mode", {"on": on})


var _night_pigeons_bothered := {}  # names of the night pigeons clicked (the storm easter egg)


## The pigeon meeting's revenge: blobs rain down all over the screen, the Detective
## screams (`pigeon_storm` in case_02.story), then it all slides away.
func _pigeon_storm() -> void:
	await get_tree().create_timer(1.2).timeout  # let the last pigeon's coo finish
	EventLog.log_event("pigeon_storm")
	var screen := get_viewport_rect().size
	var splats: Array[Control] = []
	for i in 34:
		var splat := PlaceholderArt.new()
		splat.art_id = "poop_blob_%d" % randi_range(2, 4)
		splat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := randf_range(150, 330)
		splat.size = Vector2(s, s * 0.8)
		splat.pivot_offset = splat.size / 2
		splat.position = Vector2(randf_range(-80, screen.x - 80), randf_range(-60, screen.y - 80))
		splat.rotation = randf_range(-0.8, 0.8)
		splat.scale = Vector2.ONE * 0.2
		splat.modulate.a = 0.0
		add_child(splat)
		move_child(splat, dialogue_box.get_index())  # over the scene and HUD, under the dialogue box (scream readable)
		splats.append(splat)
		var pop := create_tween()
		pop.tween_interval(i * 0.045)
		pop.tween_property(splat, "modulate:a", 1.0, 0.01)
		pop.tween_property(splat, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if i % 4 == 0:
			pop.tween_callback(Audio.play_sfx.bind("sfx_poop_splat", randf_range(0.85, 1.15)))
	impact()
	await get_tree().create_timer(34 * 0.045 + 0.3).timeout
	while Story.is_running:  # another scene started meanwhile (the map): scream after it
		await Story.finished
	await Story.run("pigeon_storm")
	# Slides down the screen and off.
	for splat in splats:
		var slide := create_tween().set_parallel()
		slide.tween_property(splat, "position:y", splat.position.y + randf_range(120, 260), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		slide.tween_property(splat, "modulate:a", 0.0, 0.9)
		slide.chain().tween_callback(splat.queue_free)


func _poop_on(hotspot: Hotspot) -> void:
	set_poop_mode(false)
	if not hotspot.can_be_pooped():
		return
	# A white drop falls onto their head and bursts into a big cartoon splat (Ruby's blob art).
	var drawn := hotspot.get_drawn_rect()
	var head := hotspot.get_global_transform() * Vector2(drawn.get_center().x, drawn.position.y + drawn.size.y * 0.08)
	var drop := PlaceholderArt.new()
	drop.art_id = "poop_blob_1"
	drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop.size = Vector2(34, 30)
	drop.z_index = 60
	drop.top_level = true
	drop.position = Vector2(head.x - 17, -40)
	add_child(drop)
	var fall := create_tween()
	fall.tween_property(drop, "position:y", head.y - 15, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	drop.queue_free()
	Audio.play_sfx("sfx_poop_splat")
	var splat := PlaceholderArt.new()
	splat.art_id = "poop_blob_%d" % randi_range(2, 4)
	splat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splat.size = Vector2(150, 125)
	splat.pivot_offset = splat.size / 2
	splat.z_index = 60
	splat.top_level = true
	splat.position = head - splat.size / 2
	splat.scale = Vector2.ONE * 0.3
	splat.rotation = randf_range(-0.5, 0.5)
	add_child(splat)
	var burst := create_tween()
	burst.tween_property(splat, "scale", Vector2.ONE * 1.2, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst.tween_interval(0.35)
	burst.tween_property(splat, "modulate:a", 0.0, 0.4)
	burst.tween_callback(splat.queue_free)
	_feathers(head)
	impact()
	if not is_instance_valid(hotspot):  # left the place while the drop fell
		return
	var who: String = hotspot.photo_as.split(",")[0] if hotspot.photo_as != "" else String(hotspot.name).to_lower()
	hotspot.say(POOP_LINES.get(who, POOP_GENERIC.pick_random()))
	EventLog.log_event("pooped_on", {"location": GameState.current_location, "hotspot": String(hotspot.name)})


func _on_hotspot_clicked(hotspot: Hotspot) -> void:
	# Not while a quick exchange's question is still up (two lines would share one click).
	if Story.is_running or dialogue_box.visible:
		return
	if poop_mode:
		_poop_on(hotspot)
		return
	EventLog.log_event("hotspot_clicked", {"location": GameState.current_location, "hotspot": String(hotspot.name)})
	if hotspot.knot != "":
		Audio.play_sfx(hotspot.sfx, hotspot.sfx_pitch)
		Story.run(hotspot.knot)
	else:
		hotspot.play_exchange(_detective_says)
	# Easter egg: bother three of the night pigeons at their meeting and they all let fly.
	if hotspot.get_meta("night_only", false) and "pigeon" in hotspot.photo_as and not GameState.has_flag("pigeon_storm"):
		_night_pigeons_bothered[hotspot.name] = true
		if _night_pigeons_bothered.size() >= 3:
			GameState.set_flag("pigeon_storm")
			_pigeon_storm()


## The Detective's side of a quick hotspot exchange: the dialogue box, like
## any other Detective line, so it's clear who's talking.
func _detective_says(text: String) -> void:
	await dialogue_box.show_line("Detective", text, [])
	dialogue_box.hide()


func _on_notebook_pressed() -> void:
	if not Story.is_running:
		if poop_mode:
			set_poop_mode(false)
		clear_bubbles()
		notebook.open()


func _on_map_pressed() -> void:
	if not Story.is_running:
		open_map()


func _on_camera_pressed() -> void:
	EventLog.log_event("camera_pressed")
	if Story.is_running or location == null:
		return
	if poop_mode:
		set_poop_mode(false)
	open_camera()


## The camera (Ruby's viewfinder). The HUD hides while you look through it.
func open_camera() -> void:
	dialogue_box.hide()
	hud.hide()
	options_button.hide()  # or it ends up in the photos
	camera_screen.open()
	await camera_screen.closed
	hud.show()
	options_button.show()


## Hold and shake a dirty letter clean (`~ shake <art>`).
func shake_clean(letter_art: String) -> void:
	dialogue_box.hide()
	await shake_screen.open(letter_art)


## `~ viewfinder` (Arya's gift in Case 1): the real camera, until the player closes it.
func look_through_camera() -> void:
	await open_camera()


func _on_story_started() -> void:
	hud.set_buttons_enabled(false)
	clear_bubbles()  # old ones; the story's own `~ bubble`s come after this
	if poop_mode:
		set_poop_mode(false)


func _on_story_finished() -> void:
	dialogue_box.hide()
	hud.set_buttons_enabled(true)


# New things show on the HUD icon (glow and a count), not as text pop-ups.
func _on_clue_added(_clue_id: String) -> void:
	hud.notify("notebook")


func _on_note_added(_character_id: String, _text: String) -> void:
	hud.notify("notebook")


func _on_location_unlocked(location_id: String) -> void:
	if location_id in LOCATIONS:
		hud.notify("map")


func _unhandled_key_input(event: InputEvent) -> void:
	# Escape closes the notebook or map.
	if event.is_action_pressed("ui_cancel"):
		if poop_mode:
			set_poop_mode(false)
		elif map_screen.visible:
			map_screen.close()
		elif notebook.visible:  # also when a story opened it (same as its Close button)
			notebook.close()
		elif location and not card_screen.visible:
			location.step_back()
	elif OS.has_feature("editor") and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F12:
		_open_dev_menu()


# --- Called by the Story runner -------------------------------------------

func show_line(speaker: String, text: String, choices: Array[String]) -> int:
	return await dialogue_box.show_line(speaker, text, choices)


## The case board (`~ board`, the Board on the office wall). Returns when it's closed.
## only_box: just the photo box (Case 2 has it before the board).
func open_board(only_box := false) -> void:
	hud.hide()  # the board has its own Close; the HUD icons would sit on it
	# The last line's box would sit over the board and eat its clicks (`~ board` mid-story).
	dialogue_box.hide()
	case_board.open(only_box)
	await case_board.closed
	hud.show()


## The Show photo button's picker. Returns the photo, or {} for Never mind.
func pick_photo() -> Dictionary:
	return await photo_picker.pick()


func hide_dialogue() -> void:
	dialogue_box.hide()


func show_card(art_id: String, text: String, button_text: String, options := "") -> void:
	dialogue_box.hide()
	await card_screen.show_card(art_id, text, button_text, options)


func show_tool(tool_name: String) -> void:
	hud.show_tool(tool_name)


## Moves to a location. Its on-enter knot plays after the current one.
func go_to(location_id: String) -> void:
	var path: String = LOCATIONS.get(location_id, "")
	if path == "":
		push_error("Unknown location: %s (add it to LOCATIONS in main.gd)" % location_id)
		return
	if location:
		location.queue_free()
	location = load(path).instantiate()
	location_layer.add_child(location)
	if _arrive_tween:
		_arrive_tween.kill()  # a quick second arrival doesn't fight the first fade
	_arrive_fade.color.a = 1.0
	_arrive_tween = create_tween()
	_arrive_tween.tween_property(_arrive_fade, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	location.hotspot_clicked.connect(_on_hotspot_clicked)
	Audio.play_music(location.music)
	Audio.play_ambience(location.ambience_night if GameState.is_night and location.ambience_night != "" else location.ambience)
	Audio.set_muffled(location.muffle_music)
	GameState.enter_location(location_id)
	var night_knot := "night_" + location.location_id
	if GameState.is_night and location.empty_at_night and Story.knots.has(night_knot):
		Story.run(night_knot)  # an empty place at night: just an arrival thought
	elif location.on_enter_knot != "":
		Story.run(location.on_enter_knot)


## Big moments (the window crash, a splat, the catch, a SOLVED stamp): a short
## screen shake and/or a brief freeze, each only if switched on in Options (playtest).
func impact() -> void:
	if not (OptionsPanel.screen_shake or OptionsPanel.impact_pause):
		return
	EventLog.log_event("impact", {"shake": OptionsPanel.screen_shake, "pause": OptionsPanel.impact_pause})
	if OptionsPanel.impact_pause:
		# Back to the speed it was (tests run faster); an overlapping pause keeps the first one's.
		if Engine.time_scale > 0.0:
			_speed_before_pause = Engine.time_scale
		Engine.time_scale = 0.0
		await get_tree().create_timer(0.1, true, false, true).timeout  # real time
		Engine.time_scale = _speed_before_pause
	if OptionsPanel.screen_shake:
		var shake := create_tween()
		for offset in [Vector2(10, -6), Vector2(-8, 5), Vector2(6, 4), Vector2(-3, -2), Vector2.ZERO]:
			shake.tween_property(self, "position", offset, 0.05)


## Speech bubbles still up go when something takes over the screen: the map,
## the notebook, or a real conversation starting (they'd block it otherwise).
func clear_bubbles() -> void:
	for bubble in get_tree().root.find_children("*", "PanelContainer", true, false):
		if bubble.has_meta("speech_bubble"):
			bubble.queue_free()


func open_map() -> void:
	clear_bubbles()
	if poop_mode:
		set_poop_mode(false)
	hud.stop_blink("map")
	map_screen.open()


func blink(target: String) -> void:
	if target == "step_back":  # the location's bottom tab (the street's "Back to office")
		if location:
			location.nudge_step_back()
		return
	hud.blink(target)


## `~ sleep`: the room dims, a few Z's float up from the bed, then the eyes
## close (black from the top and bottom). Stays shut until `~ wake`.
func sleep_effect() -> void:
	hide_dialogue()  # the last line ("Bed. Finally.") is clicked through, then the box goes
	var screen := get_viewport_rect().size
	_lids[0].position = Vector2.ZERO
	_lids[0].size = Vector2(screen.x, 0)
	_lids[1].position = Vector2(0, screen.y)
	_lids[1].size = Vector2(screen.x, 0)
	_sleep.show()
	await create_tween().tween_property(_sleep_dim, "color:a", 0.55, 0.8).finished
	var bed := location.get_hotspot("Bed") if location else null
	var from := bed.get_global_rect().end - Vector2(320, 300) if bed else screen / 2
	for i in 3:
		_float_z(from + Vector2(i * 26, -i * 30), 44 + i * 16)
		await get_tree().create_timer(0.55).timeout
	await get_tree().create_timer(0.7).timeout
	var close := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	close.tween_property(_lids[0], "size:y", screen.y / 2 + 2, 0.7)
	close.tween_property(_lids[1], "size:y", screen.y / 2 + 2, 0.7)
	close.tween_property(_lids[1], "position:y", screen.y / 2 - 2, 0.7)
	await close.finished
	await get_tree().create_timer(0.8).timeout


## `~ wake`: the eyes snap open and the room comes back.
func wake_effect() -> void:
	if not _sleep.visible:
		return
	var screen := get_viewport_rect().size
	var open := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	open.tween_property(_lids[0], "size:y", 0.0, 0.15)
	open.tween_property(_lids[1], "size:y", 0.0, 0.15)
	open.tween_property(_lids[1], "position:y", screen.y, 0.15)
	open.tween_property(_sleep_dim, "color:a", 0.0, 0.35)
	await open.finished
	_sleep.hide()


## One "Z" drifting up and fading (an animation over the room, not drawn on the art).
func _float_z(at: Vector2, font_size: int) -> void:
	var z := Label.new()
	z.text = "Z"
	z.add_theme_font_size_override("font_size", font_size)
	z.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	z.modulate.a = 0.0
	z.position = at
	_sleep.add_child(z)
	_sleep.move_child(z, 1)  # under the eyelids
	var tween := create_tween().set_parallel()
	tween.tween_property(z, "position", at + Vector2(50, -170), 1.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(z, "rotation", -0.25, 1.8)
	tween.tween_property(z, "modulate:a", 1.0, 0.4)
	tween.chain().tween_property(z, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(z.queue_free)


func show_hint(text: String) -> void:
	hud.show_objective(text)


func hold_photo(clue_id: String) -> void:
	if clue_id == "" or clue_id == "off":
		hud.hold_photo("", "")
		return
	var clue := GameState.get_clue(clue_id)
	hud.hold_photo(clue.get("image", clue_id), "Find this!")


## `~ hop <Hotspot>`: it jumps to its next hop spot (the plaza catch).
func hop_hotspot(hotspot_name: String) -> void:
	var hotspot := location.get_hotspot(hotspot_name) if location else null
	if hotspot == null:
		push_error("No hotspot called '%s' here" % hotspot_name)
		return
	hotspot.hop_next()


func show_bubble(hotspot_name: String, text: String) -> void:
	var hotspot := location.get_hotspot(hotspot_name) if location else null
	if hotspot == null:
		push_error("No hotspot called '%s' here" % hotspot_name)
		return
	await hotspot.say(text)


func open_notebook(page: String, close_label: String) -> void:
	dialogue_box.hide()
	hud.stop_blink("notebook")
	await notebook.open(page, close_label)


func end_game() -> void:
	EventLog.log_event("game_end", {"seconds": snappedf(EventLog.elapsed_seconds(), 0.1)})
	# The playtest log still goes to the team, quietly (nothing on screen about it).
	EventLog.upload()
	await card_screen.show_card("none", "Thanks for playing!", "NEXT")
	await card_screen.show_card("none", "THE END", "Play again")
	Story.stop()
	GameState.reset()
	Audio.play_ambience("")  # the last place's sound stops (Audio is an autoload, so it outlives the reload)
	EventLog.start_session()
	get_tree().reload_current_scene()
