class_name DialogueBox
extends Control
## The conversation panel: portrait, name, text and choice buttons, drawn on
## the dialogue box art in art/ui/. The Detective's lines use the box without
## a portrait; their thoughts are written in [i]italics[/i].
## Click anywhere (or press Space/Enter) to finish the text or continue.

signal _advanced(choice: int)

const CHARACTERS_PER_SECOND := 35.0
const BOX_WIDTH := 2000.0  # wider than the screen (the art has see-through margins), so nothing peeks out at the ends
const BOTTOM_MARGIN := -8.0  # flush with the bottom (the art has see-through padding), so nothing shows below it
const CHOICES_WIDTH := 560.0
const CHOICES_GAP := 24.0
## The Show photo fan (a column left of the questions) and the size of its photos.
const FAN_SIZE := Vector2(300, 230)
const FAN_CARD_WIDTH := 140.0
## A tick plays every this many letters while the text types (not on voiced
## lines, and not for people who talk gibberish: see GameState.voice_for).
const TICK_EVERY := 3
## Ruby's "→", cut out of the box art so it can nudge. Where it sat on the box picture.
const ARROW := preload("res://art/ui/dialogue_arrow.png")
const ARROW_SPOT := Vector2(1524, 237)
## Where things sit on each box picture, in the picture's own pixels.
const BOXES := {
	"default": {
		"texture": preload("res://art/ui/dialogue_box.png"),
		"portrait": Rect2(55, 90, 170, 160), "name": Rect2(268, 30, 186, 56), "text": Rect2(290, 104, 1290, 176),
	},
	"thought": {
		"texture": preload("res://art/ui/dialogue_box_thought.png"),
		"portrait": Rect2(112, 90, 168, 160), "name": Rect2(325, 29, 242, 58), "text": Rect2(335, 104, 1290, 180),
	},
	"no_portrait": {
		"texture": preload("res://art/ui/dialogue_box_no_portrait.png"),
		"portrait": Rect2(), "name": Rect2(70, 29, 185, 56), "text": Rect2(165, 104, 1415, 176),
	},
}

var _choice_texts: Array[String] = []
var _typing: Tween
var _ready_to_advance := false
var _ticked_at := 0  # letters typed when the last tick played
## The "click to continue" arrow, bottom right, nudging.
var _arrow := TextureRect.new()

@onready var _box: TextureRect = %Box
@onready var _portrait: PlaceholderArt = %Portrait
@onready var _name: Label = %Name
@onready var _text: RichTextLabel = %Text
@onready var _choices: VBoxContainer = %Choices
var _show_button: Button  # Show photo: the photo fan left of the questions (_make_photo_fan)


func _ready() -> void:
	hide()
	_arrow.texture = ARROW
	_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.hide()
	_box.add_child(_arrow)


func _process(_delta: float) -> void:
	if not (_typing and _typing.is_running()):
		return
	var typed := _text.visible_characters
	if typed - _ticked_at >= TICK_EVERY:
		_ticked_at = typed
		var letter := _text.get_parsed_text().substr(typed - 1, 1)
		if letter.strip_edges() != "" and not Audio.is_voice_playing() and not Audio.is_babbling():
			Audio.play_tick()


## Shows one line. Returns the index of the choice picked, or -1 if there
## were no choices.
func show_line(speaker: String, text: String, choices: Array[String]) -> int:
	var character := GameState.get_character(speaker)
	# The Detective has no portrait (for inclusivity; the player is the Detective),
	# so their lines (thoughts too, in italics) use the box without a photo.
	var no_portrait := speaker == "" or speaker.to_lower() == "detective"
	_layout("no_portrait" if no_portrait else "default", not choices.is_empty())
	_name.text = character.get("name", speaker)
	_name.visible = speaker != ""
	_portrait.art_id = GameState.portrait_for(speaker) if not character.is_empty() else "portrait_" + speaker.to_lower()
	_text.text = text
	_text.visible_ratio = 0.0
	_choice_texts = choices
	_ready_to_advance = false
	_ticked_at = 0
	_arrow.hide()
	for child in _choices.get_children():
		child.queue_free()
	if _show_button:
		_show_button.queue_free()
		_show_button = null
	show()
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, maxf(text.length() / CHARACTERS_PER_SECOND, 0.05))
	_typing.finished.connect(_on_typing_finished)
	var voice := GameState.voice_for(speaker)
	if not voice.is_empty():
		voice.shout = _text.get_parsed_text().strip_edges().ends_with("!")  # higher and louder
		Audio.start_babble(voice)
	var picked: int = await _advanced
	return picked


## Puts the box picture at the bottom of the screen, scaled to BOX_WIDTH, and
## the portrait, name and text on their spots on it.
func _layout(kind: String, has_choices: bool) -> void:
	var box: Dictionary = BOXES[kind]
	var texture: Texture2D = box.texture
	var scale := BOX_WIDTH / texture.get_width()
	_box.texture = texture
	_box.size = texture.get_size() * scale
	_box.position = Vector2((size.x - _box.size.x) / 2, size.y - _box.size.y - BOTTOM_MARGIN)
	var portrait: Rect2 = box.portrait
	_portrait.visible = portrait.has_area()
	_place(_portrait, portrait, scale)
	_place(_name, box.name, scale)
	var text: Rect2 = box.text
	_place(_text, text, scale)
	_arrow.size = ARROW.get_size() * scale
	_arrow.position = ARROW_SPOT * scale
	# Nudge right and back, pointing on.
	if not _arrow.has_meta("nudge"):
		var nudge := create_tween().set_loops()
		nudge.tween_property(_arrow, "position:x", _arrow.position.x + 8, 0.45).set_trans(Tween.TRANS_SINE)
		nudge.tween_property(_arrow, "position:x", _arrow.position.x, 0.45).set_trans(Tween.TRANS_SINE)
		_arrow.set_meta("nudge", nudge)
	_choices.visible = has_choices
	if has_choices:
		_text.size.x -= CHOICES_WIDTH + CHOICES_GAP
		if Story.offer_photo:  # the Show photo fan's column, before typing (no rewrap jump)
			_text.size.x = maxf(200.0, _text.size.x - FAN_SIZE.x - CHOICES_GAP)
		_choices.position = Vector2(text.end.x * scale - CHOICES_WIDTH, text.position.y * scale)
		_choices.size = Vector2(CHOICES_WIDTH, text.size.y * scale)


func _place(control: Control, rect: Rect2, scale: float) -> void:
	control.position = rect.position * scale
	control.size = rect.size * scale


func get_choice_texts() -> Array[String]:
	return _choice_texts


func is_waiting_for_choice() -> bool:
	return _ready_to_advance and not _choice_texts.is_empty()


## Same as clicking: finishes the text, or moves to the next line.
func advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		_on_typing_finished()
	elif _ready_to_advance and _choice_texts.is_empty():
		_ready_to_advance = false
		_arrow.hide()
		Audio.stop_voice()
		_advanced.emit(-1)


func choose(index: int) -> void:
	if is_waiting_for_choice():
		_ready_to_advance = false
		Audio.stop_voice()
		_advanced.emit(index)


func _on_typing_finished() -> void:
	if _ready_to_advance:
		return
	_ready_to_advance = true
	Audio.stop_babble()
	_arrow.visible = _choice_texts.is_empty()
	if Story.offer_photo:
		# Show photo (Story._show_photo): a fan of your latest photos with a tag under it,
		# left of the questions. Playtests missed a plain button; the fan says "pick one".
		_show_button = _make_photo_fan()
		_show_button.pressed.connect(_on_choice_pressed.bind(_choice_texts.size()))
		_choices.get_parent().add_child(_show_button)
		# Its own column (_layout already narrowed the text), so long lines are never covered.
		_show_button.position = Vector2(_choices.position.x - FAN_SIZE.x - CHOICES_GAP, _choices.position.y)
	var first: Button = null
	for i in _choice_texts.size():
		var button := Button.new()
		button.text = _choice_texts[i]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_choice_pressed.bind(i))
		if i < Story.choices_picked_before.size() and Story.choices_picked_before[i]:
			button.modulate = Color(1, 1, 1, 0.7)  # asked before: faded ink, still clickable (and readable)
		_choices.add_child(button)
		if first == null:
			first = button
	if first:
		first.grab_focus.call_deferred()  # Enter picks the first question, not Show photo


## The Show photo button: the latest (up to 3) photos fanned like cards, which
## spread out on hover, a "+N" for the rest, and a tag under them.
func _make_photo_fan() -> Button:
	var button := Button.new()
	button.name = "ShowPhoto"
	button.custom_minimum_size = FAN_SIZE
	button.size = FAN_SIZE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_NONE  # Enter / keys pick the questions
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var latest: Array = GameState.photos.slice(-3)
	var cards: Array[Control] = []
	for i in latest.size():
		var photo: Dictionary = latest[i]
		var card := Polaroid.new().setup(photo.id, "")
		card.compact = true
		card.size = Vector2(FAN_CARD_WIDTH, FAN_CARD_WIDTH / Polaroid.COMPACT_ASPECT)
		card.pivot_offset = Vector2(card.size.x / 2, card.size.y)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(card)
		cards.append(card)
	var spread := func(wide: bool) -> void:
		var n := cards.size()
		for i in n:
			var k := i - (n - 1) / 2.0  # -1, 0, 1 (or -0.5, 0.5)
			var card := cards[i]
			var x := FAN_SIZE.x / 2 - card.size.x / 2 + k * (70.0 if wide else 42.0)
			if card.has_meta("fan_tween"):
				(card.get_meta("fan_tween") as Tween).kill()  # fast in/out: no two tweens at once
			var tween := card.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			card.set_meta("fan_tween", tween)
			tween.tween_property(card, "position", Vector2(x, (8.0 if wide else 18.0) + absf(k) * 8.0), 0.18)
			tween.tween_property(card, "rotation_degrees", k * (16.0 if wide else 9.0), 0.18)
	spread.call(false)
	for card in cards:  # start in place, not tweening in from the corner
		card.position = Vector2(FAN_SIZE.x / 2 - card.size.x / 2, 18.0)
	button.mouse_entered.connect(spread.bind(true))
	button.mouse_exited.connect(spread.bind(false))
	if GameState.photos.size() > 3:
		var more := Label.new()
		more.text = "+%d" % (GameState.photos.size() - 3)
		more.add_theme_font_size_override("font_size", 26)
		more.add_theme_color_override("font_color", Color(0.75, 0.15, 0.12))
		more.position = Vector2(FAN_SIZE.x - 44, 0)
		more.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(more)
	var tag := Button.new()
	tag.text = "Pick a photo to show"
	tag.theme_type_variation = &"TagButton"
	tag.add_theme_font_size_override("font_size", 26)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE  # the whole fan is the button
	tag.focus_mode = Control.FOCUS_NONE
	button.add_child(tag)
	var tag_size := tag.get_combined_minimum_size()
	tag.size = tag_size
	tag.position = Vector2((FAN_SIZE.x - tag_size.x) / 2, FAN_SIZE.y - tag_size.y)
	tag.pivot_offset = tag_size / 2
	tag.rotation = -0.02
	return button


func _on_choice_pressed(index: int) -> void:
	if Audio.try_click(self):
		choose(index)


## Finishing the typing is always allowed; moving on waits for the click cooldown.
func _on_player_advance() -> void:
	if _typing and _typing.is_running():
		advance()
	elif _ready_to_advance and _choice_texts.is_empty() and Audio.try_click(self):
		advance()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_on_player_advance()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept") and _choice_texts.is_empty():
		get_viewport().set_input_as_handled()
		_on_player_advance()
