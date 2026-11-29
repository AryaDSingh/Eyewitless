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
## The Chase tag shows while this flag is set and until CHASE_UNTIL is (Case 2's dog hunt).
const CHASE_WHILE := "dog_hunt"
const CHASE_UNTIL := "tracked"
const BUBBLE_MIN_WIDTH := 240.0
## Bubbles stay below the row of HUD icons (options, notebook, map) at the top.
const HUD_BOTTOM := 150.0
const BUBBLE_LEFT := preload("res://art/ui/bubble_speech_left.png")
const BUBBLE_RIGHT := preload("res://art/ui/bubble_speech_right.png")
const BUBBLE_SHOUT := preload("res://art/ui/bubble_shout.png")
## How far the bubble's tail is from its side, in pixels.
const TAIL_INSET := 100.0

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
## Something you can chase: a "Chase" tag floats over it (during the hunt) and
## plays this knot. Clicking the animal itself only gets its bubble and sound.
@export var chase_knot := ""

var _busy := false
var _ran := false  # has run off (or had already when the scene loaded)
var _running := false
var _exchanges := 0  # how many times this hotspot has answered
var _feel: Tween
var _tag: Button
var _tag_hidden := false  # the camera hides it, so it's never in a photo
## The tag only shows on hover (over the animal or the tag), lingering a moment
## so the mouse can reach it, and for a few seconds after a click (touch screens).
const TAG_LINGER := 0.3
const TAG_AFTER_CLICK := 3.0
var _over_animal := false
var _over_tag := false
var _tag_lingering := false
var _linger_id := 0  # only the latest linger timer counts


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	mouse_default_cursor_shape = Control.CURSOR_HELP  # Ruby's magnifier (main.gd sets the cursors)
	_ran = run_off_flag != "" and GameState.has_flag(run_off_flag)
	if not hop_spots.is_empty():
		position = hop_spots[0]
	# Hover: lift a little (from the feet). Click: a quick squash. Reads on line art
	# without outlines or tints.
	mouse_entered.connect(_bounce.bind(Vector2(1.05, 1.05), 0.15))
	mouse_exited.connect(_bounce.bind(Vector2.ONE, 0.15))
	if chase_knot != "":
		_tag = Button.new()
		_tag.name = "ChaseTag"
		_tag.text = "Grab"
		_tag.theme_type_variation = &"SmallTagButton"
		_tag.pressed.connect(chase)
		_tag.mouse_entered.connect(_hover_tag.bind(true, true))
		_tag.mouse_exited.connect(_hover_tag.bind(true, false))
		mouse_entered.connect(_hover_tag.bind(false, true))
		mouse_exited.connect(_hover_tag.bind(false, false))
		add_child(_tag)
		Story.started.connect(_update_tag)
		Story.finished.connect(_update_tag)
		_tag.position = Vector2((size.x - _tag.get_combined_minimum_size().x) / 2, -_tag.get_combined_minimum_size().y - 6)
		_update_tag()


## Jason's poop for fun (main.gd poop mode): people and animals, not scenery.
func can_be_pooped() -> bool:
	for prefix in ["townie_", "park_", "plaza_pigeon", "alex_", "dog_running"]:
		if art_id.begins_with(prefix):
			return true
	return false


## The Grab tag: asks whether to go for it (chase_knot).
func chase() -> void:
	if Story.is_running or not Audio.try_click(self):
		return
	EventLog.log_event("chase_pressed", {"location": GameState.current_location, "hotspot": String(name)})
	Story.run(chase_knot)


func _hover_tag(on_tag: bool, inside: bool) -> void:
	if on_tag:
		_over_tag = inside
	else:
		_over_animal = inside
	if not inside:
		_show_tag_for(TAG_LINGER)
	_update_tag()


func _show_tag_for(seconds: float) -> void:
	_linger_id += 1
	var id := _linger_id
	_tag_lingering = true
	get_tree().create_timer(seconds).timeout.connect(func():
		if id == _linger_id:
			_tag_lingering = false
			_update_tag())


func set_tag_hidden(hidden: bool) -> void:
	_tag_hidden = hidden
	_update_tag()


func _update_tag() -> void:
	if _tag:
		# Not while someone's talking (it would sit on the dialogue box).
		var wanted := _over_animal or _over_tag or _tag_lingering
		_tag.visible = wanted and not _tag_hidden and not Story.is_running and GameState.has_flag(CHASE_WHILE) and not GameState.has_flag(CHASE_UNTIL)


## Hover and clicks only count on the drawing, not its see-through corners, so
## overlapping pigeons each get their own clicks.
func _has_point(point: Vector2) -> bool:
	return is_drawn_at(point)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if Audio.try_click(self):
			_squash()
			if _tag:
				_show_tag_for(TAG_AFTER_CLICK)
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


func refresh_visibility() -> void:
	if art_from_tracked and art_id != GameState.tracked_art():
		art_id = GameState.tracked_art()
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
	visible = shown
	_update_tag()


func _draw() -> void:
	super._draw()
	# (No poop drawn on the art: the chased animal is just itself.)


var _spot := 0


## Jumps to the next hop spot (`~ hop <name>` in the story).
func hop_next() -> void:
	if hop_spots.is_empty():
		return
	_spot = (_spot + 1) % hop_spots.size()
	create_tween().tween_property(self, "position", hop_spots[_spot], 0.3).set_trans(Tween.TRANS_BACK)


func _run_off() -> void:
	_running = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(self, "position:x", get_viewport_rect().size.x + 60.0, 0.9) \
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
	if reply != "":
		Audio.play_sfx(sfx, sfx_pitch)
		await say(reply)
	_busy = false


## Shows a speech bubble above this hotspot for a moment, its tail on the
## left. All-caps lines ("NO!") get the shout bubble.
func say(text: String) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("speech_bubble", true)  # the camera hides these
	var shout := text == text.to_upper() and text.ends_with("!") and text.to_lower() != text
	panel.add_theme_stylebox_override("panel", _bubble_style(
			"shout" if shout else "left"))
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 36)
	panel.add_child(label)
	# The bubble art's ends (tail 150 + far side 40) don't shrink, so short replies
	# like "Coo." need a minimum width or the far end gets cut off.
	if not shout:
		panel.custom_minimum_size.x = BUBBLE_MIN_WIDTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(panel)
	var bubble_size := panel.get_combined_minimum_size()
	# Speech goes in front of everything (HUD icons, other people), and stays on screen.
	panel.z_index = 50
	var screen := get_viewport_rect().size
	# The tail lines up with the middle of the hotspot.
	var top_left := global_position + Vector2(size.x / 2 - TAIL_INSET, -bubble_size.y - 4)
	# On screen, and below the HUD icons along the top.
	top_left = top_left.clamp(Vector2(8, HUD_BOTTOM), screen - bubble_size - Vector2(8, 8))
	# Not scaled by the hotspot's hover/click bounce, which would push it off screen.
	panel.top_level = true
	panel.position = top_left
	await get_tree().create_timer(BUBBLE_SECONDS + BUBBLE_PER_WORD * text.split(" ", false).size()).timeout
	panel.queue_free()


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
