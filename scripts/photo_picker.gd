class_name PhotoPicker
extends Control
## The Show photo button's picker: the photos in the notebook (up to 9) over
## a dimmed screen. pick() waits for one, or {} for "Never mind".

signal _picked(photo: Dictionary)

const PHOTO_WIDTH := 200.0

var _grid := GridContainer.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 20)
	add_child(column)
	var title := Label.new()
	title.text = "Show which photo?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(title)
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 18)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_grid)
	var cancel := Button.new()
	cancel.name = "NeverMind"
	cancel.theme_type_variation = &"TagButton"
	cancel.text = "Never mind"
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(func(): _picked.emit({}))
	column.add_child(cancel)


## Shows the photos and returns the one picked ({} if none).
func pick() -> Dictionary:
	for child in _grid.get_children():
		child.queue_free()
	for photo: Dictionary in GameState.photos:
		var button := Button.new()
		button.custom_minimum_size = Vector2(PHOTO_WIDTH, PHOTO_WIDTH / Polaroid.ASPECT)
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var polaroid := Polaroid.new().setup(photo.id, photo.label)
		polaroid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.add_child(polaroid)
		button.pivot_offset = button.custom_minimum_size / 2
		button.mouse_entered.connect(func(): button.rotation_degrees = -2.0)
		button.mouse_exited.connect(func(): button.rotation_degrees = 0.0)
		button.pressed.connect(func(): _picked.emit(photo))
		_grid.add_child(button)
	show()
	var photo: Dictionary = await _picked
	hide()
	return photo


## Tests: pick the photo with this id (or "" for Never mind).
func choose(photo_id: String) -> void:
	for photo in GameState.photos:
		if photo.id == photo_id:
			_picked.emit(photo)
			return
	_picked.emit({})


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_picked.emit({})
