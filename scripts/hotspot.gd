@tool
class_name Hotspot
extends PlaceholderArt
## Something the player can click in a location: a townie, a pigeon, a duck.
## When clicked it either plays a story knot, or a quick exchange: the
## Detective asks in the dialogue box, the hotspot answers in a bubble.

signal clicked(hotspot: Hotspot)

## Speech bubbles stay this long, plus BUBBLE_PER_WORD for each word.
const BUBBLE_SECONDS := 2.5
const BUBBLE_PER_WORD := 0.25
const BUBBLE_MIN_WIDTH := 240.0
## Bubbles stay below the row of HUD icons (options, notebook, map) at the top.
const HUD_BOTTOM := 150.0
const BUBBLE_LEFT := preload("res://art/ui/bubble_speech_left.png")
const BUBBLE_RIGHT := preload("res://art/ui/bubble_speech_right.png")
const BUBBLE_SHOUT := preload("res://art/ui/bubble_shout.png")
## The tail's tip, from the left edge of the (left-tailed) bubble art.
const TAIL_TIP := 75.0
## Mouth height and head size, as parts of a drawing's height (people drawn head to toe).
const MOUTH_AT := 0.11
const HEAD_HALF := 0.065

## Story knot to play when clicked (see resources/cases/*.story).
@export var knot := ""
## Without a knot: what the detective asks first (optional)...
@export var ask := ""
## ...and the short reply shown above this hotspot, e.g. "NO!".
## Both can hold several lines split by "|": each click plays the next pair,
## and the last pair repeats. An empty part = no question that time.
@export var bubble := ""
## Only show this hotspot once this flag is set (empty = always shown).
@export var show_if_flag := ""
## Hide this hotspot once this flag is set.
@export var hide_if_flag := ""
## Sound played with the reply bubble, or on click for a knot (audio/<id>.ogg).
@export var sfx := ""
## Plays `sfx` higher (above 1) or lower, so the same bark fits different dogs.
@export var sfx_pitch := 1.0
## When this flag is set while the player is here, it bolts off the right edge and is gone
## (Case 2: the animal Jason chases). Already set on arrival = just not there.
@export var run_off_flag := ""
## Shows whatever Jason pooped on (GameState.tracked_art), with a poop on its back.
@export var art_from_tracked := false
## Spots it jumps between (top-left corners, in the location), one per `~ hop`.
@export var hop_spots := PackedVector2Array()
## What a photo of this shows, for reactions when it's shown to someone
## (`~ if showing_<name>`). Comma list, e.g. "alex_dog,animal". Empty = the
## node name in lower case, without numbers or "Day" (FelixPeek2 -> felixpeek).
@export var photo_as := ""
## Their name, shown in their speech bubbles ("Marcus: Wanna climb with me?").
## Empty = no name (pigeons, ducks, things).
@export var speaker_name := ""
## Something you can chase / arrest: while its tag is on, clicking it shows its bubble
## with a Grab / Arrest button, which plays this knot.
@export var chase_knot := ""
## The tag's word, and when it shows: while tag_while is set, until tag_until is
## (Case 2's dog hunt: "Grab"; Case 1's plaza: "Arrest" once you have Felix's photo).
@export var tag_text := "Grab"
@export var tag_while := "dog_hunt"
@export var tag_until := "tracked"
## Said by this hotspot when its tag is pressed, before chase_knot plays
## (a wrong pigeon: "Oi! Unhand me!").
@export var tag_bubble := ""
## Talks gibberish in its bubbles (a voice bank, like dialogue) instead of `sfx`,
## e.g. Daisy in the park. Empty = just `sfx`.
@export var voice_bank := ""
@export var voice_pitch := 1.0
## Peeks out from behind something (Case 2: Felix behind the houses). When it
## shows, it slides `peek_distance` px that way and leans `peek_lean` degrees
## from its feet; when its hide flag is set, it ducks back, then hides.
@export_enum("None", "Left", "Right") var peek_side := 0
@export var peek_distance := 30.0
@export var peek_lean := 10.0
## The layer it stands behind (e.g. ../Houses): clicks only count where that
## layer is see-through, so the hidden part of it isn't clickable.
@export var hidden_by: NodePath
## Where it stands in Case 1 (before `case2` is set), if not where the scene puts it
## (the park crowd has a Case 1 and a Case 2 layout, Samantha's references). Empty = same place.
@export var case1_rect := Rect2()
## Its parallax there, when it stands on different ground in Case 1 (-1 = the same).
@export var case1_parallax := -1.0

var _busy := false
var _ran := false  # has run off (or had already when the scene loaded)
var _running := false
var _exchanges := 0  # how many times this hotspot has answered
var _feel: Tween
## A bubble with the Grab / Arrest button stays a bit longer, and while the mouse is on it.
const TAG_BUBBLE_EXTRA := 2.0
## Tracked animals drawn facing left: they run off to the left (not backwards).
const FACES_LEFT: Array[String] = ["alex_dog", "park_dog_4", "park_cat_1", "park_cat_2", "kazama_run", "kangaroo_run"]
## A tall drawing (a person: Kazama) in a trail spot gets this much more height, feet kept.
const TALL_TRAIL_SCALE := 2.3
var _peek_out := false
var _hop: Tween
var _case2_rect := Rect2()  # where the scene put it (Case 2)
var _in_case1 := false
var _case2_parallax := 0.0
var _trail_box := Rect2()  # a trail spot's box as placed in the scene (art_from_tracked)
var _peek_tween: Tween
## 0 = hidden behind (where the scene puts it), 1 = peeking out. Moves by the
## change only, so the location's parallax drift still adds up.
var _peek := 0.0:
	set(value):
		var way := -1.0 if peek_side == 1 else 1.0
		position.x += (value - _peek) * peek_distance * way
		_peek = value
		pivot_offset = Vector2(size.x / 2, size.y)
		rotation_degrees = value * peek_lean * way


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	mouse_default_cursor_shape = Control.CURSOR_HELP  # Ruby's magnifier (main.gd sets the cursors)
	_ran = run_off_flag != "" and GameState.has_flag(run_off_flag)
	if peek_side != 0:
		visible = false  # peeks out when the location first refreshes
	if not hidden_by.is_empty():
		# Read the covering layer's pixels now, not on the first hover (a hitch on web).
		_warm_cover.call_deferred()
	if not hop_spots.is_empty():
		position = hop_spots[0]
	# Hover: lift a little (from the feet). Click: a quick squash. Reads on line art
	# without outlines or tints.
	mouse_entered.connect(_bounce.bind(Vector2(1.05, 1.05), 0.15))
	mouse_exited.connect(_bounce.bind(Vector2.ONE, 0.15))


## Jason's poop for fun (main.gd poop mode): people and animals, not scenery.
func can_be_pooped() -> bool:
	for prefix in ["townie_", "park_", "plaza_pigeon", "alex_", "dog_running"]:
		if art_id.begins_with(prefix):
			return true
	return false


## The Grab / Arrest button is in this hotspot's speech bubble while the tag is
## on (tag_while set, tag_until not): click the animal, then press it.
func tag_active() -> bool:
	return chase_knot != "" and GameState.has_flag(tag_while) and not GameState.has_flag(tag_until)


## The Grab / Arrest button: plays chase_knot. `by` is the button (its own click
## cooldown, so pressing it right after clicking the animal still works).
func chase(by: Object = null) -> void:
	if by and not tag_active():
		return  # the hunt / arrest is over: the button does nothing
	if Story.is_running or not Audio.try_click(by if by else self):
		return
	EventLog.log_event("chase_pressed", {"location": GameState.current_location, "hotspot": String(name)})
	Story.run(chase_knot)  # first: starting a story clears old bubbles
	if tag_bubble != "":
		Audio.play_sfx(Audio.take(sfx, _exchanges), sfx_pitch)
		_exchanges += 1
		say(tag_bubble)  # its protest shows while the story plays


## Hover and clicks only count on the drawing, not its see-through corners, so
## overlapping pigeons each get their own clicks.
func _has_point(point: Vector2) -> bool:
	if not is_drawn_at(point):
		return false
	var cover_layer := get_node_or_null(hidden_by) as PlaceholderArt if not hidden_by.is_empty() else null
	if cover_layer:
		return not cover_layer.is_opaque_at(cover_layer.get_global_transform().affine_inverse() * (get_global_transform() * point))
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if Audio.try_click(self):
			_squash()
			clicked.emit(self)


func _bounce(to: Vector2, seconds: float) -> void:
	if _feel:
		_feel.kill()
	pivot_offset = Vector2(size.x / 2, size.y)
	_feel = create_tween()
	_feel.tween_property(self, "scale", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _squash() -> void:
	if _feel:
		_feel.kill()
	pivot_offset = Vector2(size.x / 2, size.y)
	_feel = create_tween()
	_feel.tween_property(self, "scale", Vector2(1.12, 0.92), 0.07)
	_feel.tween_property(self, "scale", Vector2(1.05, 1.05), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Case 1 / Case 2 layouts: moves to case1_rect before `case2`, back after. Keeps the
## parallax drift it has (moves by the difference).
func _apply_layout() -> void:
	if not case1_rect.has_area():
		return
	if not _case2_rect.has_area():
		_case2_rect = Rect2(position, size)
		_case2_parallax = get_meta("parallax", 0.0)
	var want_case1 := not GameState.has_flag("case2")
	if want_case1 == _in_case1:
		return
	var from := case1_rect if _in_case1 else _case2_rect
	var to := case1_rect if want_case1 else _case2_rect
	position += to.position - from.position
	size = to.size
	_in_case1 = want_case1
	if case1_parallax >= 0.0:
		# Moves with the ground under its feet (swaps before any drift: a fresh scene).
		set_meta("parallax", case1_parallax if want_case1 else _case2_parallax)


func refresh_visibility() -> void:
	_apply_layout()
	if art_from_tracked and art_id != GameState.tracked_art():
		art_id = GameState.tracked_art()
		_fit_trail()
	if _running:
		return
	var shown := show_if_flag == "" or GameState.has_flag(show_if_flag)
	if hide_if_flag != "" and GameState.has_flag(hide_if_flag):
		shown = false
	if run_off_flag != "" and GameState.has_flag(run_off_flag):
		if not _ran and shown and is_inside_tree():
			_ran = true
			_run_off()
			return
		shown = false
	if peek_side != 0 and is_inside_tree():
		_peek_to(shown)
		return
	visible = shown


func _warm_cover() -> void:
	var cover_layer := get_node_or_null(hidden_by) as PlaceholderArt
	if cover_layer:
		cover_layer.is_opaque_at(Vector2.ZERO)


## Peeks out (slide and lean), or ducks back then hides.
func _peek_to(out: bool) -> void:
	if out == _peek_out:
		return
	_peek_out = out
	if _peek_tween:
		_peek_tween.kill()
	_peek_tween = create_tween()
	if out:
		show()
		_peek_tween.tween_property(self, "_peek", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_peek_tween.tween_property(self, "_peek", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_peek_tween.tween_callback(hide)


func _draw() -> void:
	# (No poop drawn on the art: the chased animal is just itself.)
	var breath := 1.0 if Engine.is_editor_hint() else _breath()
	if breath != 1.0:
		draw_set_transform(Vector2(0, size.y * (1.0 - breath)), 0.0, Vector2(1, breath))
	super._draw()
	draw_set_transform(Vector2.ZERO)


## Micro effect: people and animals breathe a little (a slow squash from the
## feet; animals quicker), each at its own phase so a crowd doesn't move in step.
## Only the drawing moves: clicks and the hotspot's box stay put.
func _breath() -> float:
	if not can_be_pooped() or _running:
		return 1.0
	var animal := art_id.contains("dog") or art_id.contains("cat") or art_id.contains("pigeon") or art_id.contains("duck") or art_id.contains("kangaroo")
	var t := Time.get_ticks_msec() / 1000.0 * (TAU / (1.6 if animal else 3.6)) + float(absi(String(name).hash()) % 628) / 100.0
	return 1.0 + (0.014 if animal else 0.008) * sin(t)


func _process(_delta: float) -> void:
	# Breathing redraws every 3rd frame (about 20 fps), staggered so a crowd doesn't all redraw at once.
	if not Engine.is_editor_hint() and is_visible_in_tree() and can_be_pooped() and (Engine.get_process_frames() + get_instance_id()) % 3 == 0:
		queue_redraw()


## A little dust puff where it hopped from (the plaza catch).
func _dust_puff() -> void:
	var puff := Control.new()
	puff.top_level = true
	puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var feet := get_global_transform() * Vector2(size.x / 2, size.y)
	puff.position = feet
	puff.draw.connect(func():
		for blob in [[Vector2(-22, -6), 13.0], [Vector2(0, -10), 16.0], [Vector2(22, -6), 12.0]]:
			puff.draw_circle(blob[0], blob[1], Color(0.85, 0.83, 0.8, 0.85)))
	get_parent().add_child(puff)
	var tween := puff.create_tween().set_parallel()
	tween.tween_property(puff, "scale", Vector2(1.8, 1.4), 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(puff, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(puff.queue_free)


var _spot := 0


## Jumps to the next hop spot (`~ hop <name>` in the story).
func hop_next() -> void:
	if hop_spots.is_empty():
		return
	_dust_puff()
	_spot = (_spot + 1) % hop_spots.size()
	if _hop:
		_hop.kill()  # a quick second hop starts from where it is, no jump
	_hop = create_tween()
	# Hop spots are top-left corners for the box as placed; a taller (Kazama) box keeps its feet there.
	var lift := (_trail_box.size.y - size.y) if _trail_box.has_area() else 0.0
	_hop.tween_property(self, "position", hop_spots[_spot] + Vector2(0, lift), 0.3).set_trans(Tween.TRANS_BACK)


func _run_off() -> void:
	_running = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	var target := -size.x - 60.0 if art_id in FACES_LEFT else get_viewport_rect().size.x + 60.0
	tween.tween_property(self, "position:x", target, 0.9) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	_running = false
	hide()


## Plays the ask / bubble exchange. detective_says(text) shows the question
## in the dialogue box and returns once the player clicks on.
func play_exchange(detective_says: Callable) -> void:
	if _busy:
		return
	_busy = true
	var asks := ask.split("|")
	var replies := bubble.split("|")
	var turn := mini(_exchanges, maxi(asks.size(), replies.size()) - 1)
	_exchanges += 1
	var question := asks[turn] if turn < asks.size() else ""
	var reply := replies[turn] if turn < replies.size() else ""
	if question != "":
		await detective_says.call(question)
	var with_tag := tag_active()
	if reply != "" or with_tag:
		if voice_bank != "" and reply != "":
			_babble(reply)
		else:
			Audio.play_sfx(Audio.take(sfx, _exchanges - 1), sfx_pitch)  # its voice's next take each click
		await say(reply, with_tag)
	_busy = false


## A short burst of gibberish in its voice bank, about as long as the line.
func _babble(line: String) -> void:
	var voice := {"bank": voice_bank, "pitch": voice_pitch}
	Audio.start_babble(voice)
	# Stops only its own babble (not someone who started talking since).
	get_tree().create_timer(clampf(line.length() * 0.05, 0.5, 2.0)).timeout.connect(func():
		if Audio._babble_voice == voice:
			Audio.stop_babble())


## A trail spot sized for what's in it: a tall drawing (Kazama) gets a taller box
## (feet where they were), so she isn't tiny; animals keep the box as placed.
func _fit_trail() -> void:
	if not _trail_box.has_area():
		_trail_box = Rect2(position, size)
	var tall := _texture != null and _texture.get_height() > _texture.get_width() * 1.2
	var height := _trail_box.size.y * (TALL_TRAIL_SCALE if tall else 1.0)
	var bottom := position.y + size.y
	var centre := position.x + size.x / 2
	size = Vector2(_trail_box.size.x * (1.3 if tall else 1.0), height)
	position = Vector2(centre - size.x / 2, bottom - height)


func _hide_tag_button(button: Button) -> void:
	if is_instance_valid(button) and not tag_active() and button.visible:
		button.hide()
		# The bubble shrinks to fit; its bottom (the tail) stays where it was.
		var panel := button.get_parent().get_parent() as Control
		var before := panel.size.y
		panel.reset_size()
		panel.position.y += before - panel.size.y


## Shows a speech bubble over this hotspot for a moment, its tail coming out of
## the head. All-caps lines ("NO!") get the shout bubble.
## `with_tag`: the Grab / Arrest button sits under the words (never covered by
## the bubble, the way a floating tag was).
func say(text: String, with_tag := false) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("speech_bubble", true)  # the camera hides these
	var shout := text == text.to_upper() and text.ends_with("!") and text.to_lower() != text and not with_tag
	panel.add_theme_stylebox_override("panel", _bubble_style(
			"shout" if shout else "left"))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var label := Label.new()
	label.text = text if speaker_name == "" else "%s: %s" % [speaker_name, text]
	label.add_theme_font_size_override("font_size", 36)
	label.visible = text != ""
	column.add_child(label)
	if with_tag:
		var button := Button.new()
		button.name = "TagButton"
		button.text = tag_text
		button.theme_type_variation = &"SmallTagButton"
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func(): chase(button))
		column.add_child(button)
		# Gone as soon as it's not needed (the hunt or the arrest is over).
		var hide_check := _hide_tag_button.bind(button)
		GameState.changed.connect(hide_check)
		panel.tree_exiting.connect(func(): if GameState.changed.is_connected(hide_check): GameState.changed.disconnect(hide_check))
	# The bubble art's ends (tail 150 + far side 40) don't shrink, so short replies
	# like "Coo." need a minimum width or the far end gets cut off.
	if not shout:
		panel.custom_minimum_size.x = BUBBLE_MIN_WIDTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		# The burst's spikes eat into its sides, more the wider it stretches: long shouts
		# ("Amy: KAZAMA, GET BACK HERE!") get a smaller font and wider side margins.
		var chars := label.text.length()
		label.add_theme_font_size_override("font_size", int(clampf(36.0 * 20.0 / maxf(chars, 1.0), 26.0, 36.0)))
	add_child(panel)
	if shout:
		var text_w := label.get_combined_minimum_size().x  # in the tree, so the theme font counts
		var style := panel.get_theme_stylebox("panel") as StyleBoxTexture
		style.content_margin_left = 64.0 + text_w * 0.18
		style.content_margin_right = 64.0 + text_w * 0.18
		style.content_margin_top = 64.0 + text_w * 0.04
		style.content_margin_bottom = 64.0 + text_w * 0.04
	var bubble_size := panel.get_combined_minimum_size()
	# Speech goes in front of everything (HUD icons, other people), and stays on screen.
	panel.z_index = 50
	var screen := get_viewport_rect().size
	# The tail comes out of the head: its tip just above the top of the head.
	var head := _head()
	var tip: Vector2 = head.top - Vector2(0, 6)
	var tail_x := TAIL_TIP  # where the tip is, from the bubble's left edge
	var top_left := tip - Vector2(tail_x, bubble_size.y)
	if shout:
		top_left = tip - Vector2(bubble_size.x / 2, bubble_size.y)
	elif top_left.y >= HUD_BOTTOM and top_left.x + bubble_size.x > screen.x - 8:
		panel.add_theme_stylebox_override("panel", _bubble_style("right"))
		tail_x = bubble_size.x - TAIL_TIP
		top_left = tip - Vector2(tail_x, bubble_size.y)
	elif top_left.y < HUD_BOTTOM:
		# No room above (the HUD): beside the head instead, the tail in at mouth level,
		# so it never covers the face. Right side if it fits, else the mirrored bubble on the left.
		tip = Vector2(head.right + TAIL_TIP * 0.6, head.mouth_y)
		top_left = tip - Vector2(tail_x, bubble_size.y)
		if top_left.x + bubble_size.x > screen.x - 8:
			panel.add_theme_stylebox_override("panel", _bubble_style("right"))
			tip = Vector2(head.left - TAIL_TIP * 0.6, head.mouth_y)
			tail_x = bubble_size.x - TAIL_TIP
			top_left = tip - Vector2(tail_x, bubble_size.y)
	# On screen, and below the HUD icons along the top.
	top_left = top_left.clamp(Vector2(8, HUD_BOTTOM), screen - bubble_size - Vector2(8, 8))
	# Not scaled by the hotspot's hover/click bounce, which would push it off screen.
	panel.top_level = true
	panel.position = top_left
	# Pops in from the tail: small, a little overshoot, settle (shouts pop bigger).
	panel.pivot_offset = Vector2(tail_x, bubble_size.y) if not shout else bubble_size / 2
	panel.scale = Vector2.ONE * 0.6
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * (1.15 if shout else 1.06), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_SINE)
	# A tree timer, so a story awaiting this bubble (`~ bubble`) always carries on,
	# even if the place is left meanwhile.
	await get_tree().create_timer(BUBBLE_SECONDS + BUBBLE_PER_WORD * text.split(" ", false).size()
			+ (TAG_BUBBLE_EXTRA if with_tag else 0.0)).timeout
	# The button bubble waits while the mouse is on it (reaching for the button).
	while with_tag and is_instance_valid(panel) and panel.visible and panel.get_global_rect().has_point(panel.get_global_mouse_position()):
		await get_tree().create_timer(0.25).timeout
	if is_instance_valid(panel):  # the map may have cleared it already
		panel.queue_free()


## Where the head is in each drawing (as parts of its width and height), found once.
static var _head_cache: Dictionary = {}  # Texture2D -> Vector2(head x, hair top)


## Where the head is, on screen: its top (centred over the head, found from the
## drawing's topmost pixels), its left and right edges, and the mouth's height.
func _head() -> Dictionary:
	var drawn := get_drawn_rect()
	var spot := Vector2(0.5, 0.0)  # head x, hair top (parts of the drawing)
	if _texture and not cover:
		if not _head_cache.has(_texture):
			_head_cache[_texture] = _find_head()
		spot = _head_cache[_texture]
	var head_x := drawn.position.x + spot.x * drawn.size.x
	var head_y := drawn.position.y + spot.y * drawn.size.y
	var tall := drawn.end.y - head_y  # the figure itself, top of the hair to the feet
	var half := minf(tall * HEAD_HALF, drawn.size.x * 0.4)
	var mouth := head_y + tall * MOUTH_AT
	# Whole points through the transform, so a leaning (Felix) or flipped drawing works too.
	var xf := get_global_transform()
	var a := xf * Vector2(head_x - half, mouth)
	var b := xf * Vector2(head_x + half, mouth)
	return {
		"top": xf * Vector2(head_x, head_y),
		"left": minf(a.x, b.x),
		"right": maxf(a.x, b.x),
		"mouth_y": (a.y + b.y) / 2.0,
	}


## The top of the hair (the topmost pixels) and the middle of the head, as parts of
## the drawing. Scans the pixels once per drawing (_head caches it).
func _find_head() -> Vector2:
	if not _images.has(_texture):
		is_drawn_at(get_drawn_rect().get_center())  # loads the drawing's pixels into the cache
	var image: Image = _images.get(_texture)
	if image == null or image.is_empty():
		return Vector2(0.5, 0.0)
	var top := image.get_used_rect().position.y  # the first row with any pixel
	var w := image.get_width()
	var band := int(image.get_height() * 0.05)  # the top 5%: the head (hair)
	var lo := w
	var hi := -1
	for y in range(top, mini(top + band + 1, image.get_height())):
		for x in range(0, w, 2):
			if image.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	var head_x := (lo + hi) / 2.0 / w if hi >= lo else 0.5
	return Vector2(head_x, float(top) / image.get_height())


static func _bubble_style(kind: String) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	match kind:
		"shout":
			# Spiky outline: stretch the whole picture rather than slicing it.
			style.texture = BUBBLE_SHOUT
			style.set_content_margin_all(64)
		"left", "right":
			style.texture = BUBBLE_LEFT if kind == "left" else BUBBLE_RIGHT
			# Keep the tail corner unstretched.
			style.texture_margin_left = 150.0 if kind == "left" else 40.0
			style.texture_margin_right = 40.0 if kind == "left" else 150.0
			style.texture_margin_top = 66.0  # the tape stays in the unstretched top strip
			style.texture_margin_bottom = 80.0
			style.content_margin_left = 52.0
			style.content_margin_right = 52.0
			style.content_margin_top = 66.0  # below the tape
			style.content_margin_bottom = 84.0
	return style
