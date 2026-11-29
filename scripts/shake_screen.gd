class_name ShakeScreen
extends Control
## "Hold and shake": a dirty letter (Case 2: Jason's poop and coffee). The
## player holds the mouse button and shakes the mouse left and right; each
## shake knocks a blob off, until the letter is clean.
## Story: `~ shake <letter_art>` (art/poop_blob_1..4 for the blobs).

signal closed

const BLOB_COUNT := 7
## Mouse travel (pixels) in one direction before a turn counts as a shake.
const SHAKE_DISTANCE := 60.0
const LETTER_SIZE := Vector2(620, 820)

var _letter := PlaceholderArt.new()
var _label := Label.new()
var _blobs: Array[PlaceholderArt] = []
var _holding := false
var _travel := 0.0  # mouse travel since the last turn, signed
var _shakes := 0


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.07, 0.07, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter.size = LETTER_SIZE
	_letter.pivot_offset = LETTER_SIZE / 2
	add_child(_letter)
	_label.text = "HOLD AND SHAKE"
	_label.add_theme_font_size_override("font_size", 48)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.offset_top = -110.0
	_label.offset_bottom = -40.0
	_label.offset_left = -400.0
	_label.offset_right = 400.0
	add_child(_label)


## Shows the dirty letter and waits until it's shaken clean.
func open(letter_art: String) -> void:
	_letter.art_id = letter_art
	_letter.position = (get_viewport_rect().size - LETTER_SIZE) / 2 - Vector2(0, 40)
	for blob in _blobs:
		blob.queue_free()
	_blobs.clear()
	# Blobs scattered over the letter, the same each time.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in BLOB_COUNT:
		var blob := PlaceholderArt.new()
		blob.art_id = "poop_blob_%d" % (i % 4 + 1)
		blob.placeholder_color = Color(0.45, 0.38, 0.3)
		blob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blob.size = Vector2(120, 100)
		blob.pivot_offset = blob.size / 2
		blob.position = Vector2(rng.randf_range(20, LETTER_SIZE.x - 140), rng.randf_range(20, LETTER_SIZE.y - 120))
		blob.rotation = rng.randf_range(-0.6, 0.6)
		_letter.add_child(blob)
		_blobs.append(blob)
	_shakes = 0
	_travel = 0.0
	_holding = false
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_label.show()
	show()
	EventLog.log_event("shake_opened", {"art": letter_art})
	await closed


## Knocks every blob off at once (tests).
func finish() -> void:
	while not _blobs.is_empty():
		_knock_blob()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_holding = event.pressed
		# Ruby's cursors: an open hand over the letter, a fist while shaking (main.gd).
		mouse_default_cursor_shape = Control.CURSOR_CAN_DROP if _holding else Control.CURSOR_DRAG
		_travel = 0.0
	elif event is InputEventMouseMotion and _holding:
		var dx: float = event.relative.x
		_letter.position.x += dx * 0.25  # the letter follows the shake a little
		if signf(dx) != signf(_travel) and absf(_travel) >= SHAKE_DISTANCE:
			_shakes += 1
			_knock_blob()
			_travel = 0.0
		_travel += dx


func _process(delta: float) -> void:
	if not visible:
		return
	# The letter drifts back to the middle.
	var home := (get_viewport_rect().size.x - LETTER_SIZE.x) / 2
	_letter.position.x = lerpf(_letter.position.x, home, minf(1.0, delta * 6.0))


func _knock_blob() -> void:
	if _blobs.is_empty():
		return
	var blob: PlaceholderArt = _blobs.pop_front()
	var tween := create_tween().set_parallel()
	tween.tween_property(blob, "position:y", blob.position.y + 700.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(blob, "rotation", blob.rotation + randf_range(-3.0, 3.0), 0.6)
	tween.tween_property(blob, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(blob.queue_free)
	if _blobs.is_empty():
		EventLog.log_event("shake_done", {"shakes": _shakes})
		_label.hide()
		await get_tree().create_timer(0.7).timeout
		hide()
		closed.emit()
