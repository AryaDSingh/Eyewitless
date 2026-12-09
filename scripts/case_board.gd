class_name CaseBoard
extends Control
## The case board on the office wall (CDD 2.8): the open cases pinned up as
## cards with their poop rating (1-3) and stamp, the photos pinned to each
## case joined by red string, and a photo box for storage (GameState.archive,
## up to 1000; the notebook holds 9). Click a photo, then pick what to do with
## it at the bottom. Placeholder look (cork colour) until the board is drawn.

signal closed

const CORK := Color(0.62, 0.47, 0.32)
const PAPER := Color(0.97, 0.95, 0.9)
const INK := Color(0.15, 0.13, 0.12)
const STRING := Color(0.78, 0.12, 0.12)
const POOP := preload("res://art/ui/map_poop_marker.png")
const CARD_SIZE := Vector2(540, 600)
const PIN_WIDTH := 130.0
const LIST_WIDTH := 110.0

## Says a line in the dialogue box (main.gd), for Jason's comment.
var say: Callable

var _cases := HBoxContainer.new()
var _notebook_grid := GridContainer.new()
var _box_grid := GridContainer.new()
var _box_label := Label.new()
var _selected_view := Polaroid.new()
var _actions := HBoxContainer.new()
var _selected := ""
var _strings: Array[Control] = []  # per case card: draws its red string
## Box only (the photo box, from Case 2): no case cards or pinning. The board
## itself comes at the end of Case 2 (Arya, 2026-11-29; may be revisited).
var box_only := false
var _title: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var cork := ColorRect.new()
	cork.color = CORK
	cork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cork)
	_title = _label("Case Board", 52, Color.WHITE)
	_title.position = Vector2(820, 22)
	add_child(_title)
	var close := Button.new()
	close.name = "Close"
	close.theme_type_variation = &"CloseButton"
	close.text = "Close ×"
	close.position = Vector2(140, 24)
	close.pressed.connect(func():
		if Audio.try_click(close):
			close_board())
	add_child(close)
	_cases.position = Vector2(60, 110)
	_cases.add_theme_constant_override("separation", 40)
	add_child(_cases)
	# Right: the notebook's photos, then the photo box.
	var right := VBoxContainer.new()
	right.position = Vector2(1250, 110)
	right.custom_minimum_size = Vector2(620, 0)
	right.add_theme_constant_override("separation", 10)
	add_child(right)
	right.add_child(_label("Notebook", 30, Color.WHITE))
	_notebook_grid.columns = 5
	_notebook_grid.add_theme_constant_override("h_separation", 12)
	_notebook_grid.add_theme_constant_override("v_separation", 12)
	right.add_child(_notebook_grid)
	_box_label.add_theme_font_size_override("font_size", 30)
	_box_label.add_theme_color_override("font_color", Color.WHITE)
	right.add_child(_box_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box_grid.columns = 5
	_box_grid.add_theme_constant_override("h_separation", 12)
	_box_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_box_grid)
	right.add_child(scroll)
	# Bottom left: the photo picked, and what to do with it.
	_selected_view.position = Vector2(60, 780)
	_selected_view.size = Vector2(240 * Polaroid.ASPECT, 240)
	add_child(_selected_view)
	_actions.position = Vector2(300, 860)
	_actions.add_theme_constant_override("separation", 14)
	add_child(_actions)


func open(only_box := false) -> void:
	box_only = only_box
	_title.text = "Photo Box" if box_only else "Case Board"
	_cases.visible = not box_only
	_selected = ""
	_rebuild()
	show()
	EventLog.log_event("board_opened", {"pinned": GameState.archive.filter(func(p): return p.get("case", "") != "").size(), "boxed": GameState.archive.size()})


func close_board() -> void:
	if not visible:
		return
	hide()
	EventLog.log_event("board_closed")
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_board()


## Tests: pick a photo (as clicking it would).
func select(photo_id: String) -> void:
	_selected = photo_id
	_rebuild()


func _rebuild() -> void:
	for container in [_cases, _notebook_grid, _box_grid, _actions]:
		for child in container.get_children():
			container.remove_child(child)  # gone now, not at the end of the frame (no overlap with the new ones)
			child.queue_free()
	_strings.clear()
	for case_id in GameState.opened_cases:
		_cases.add_child(_case_card(case_id))
	for photo in GameState.photos:
		_notebook_grid.add_child(_photo_button(photo, LIST_WIDTH))
	var boxed := GameState.archive.filter(func(p): return p.get("case", "") == "")
	_box_label.text = "Photo box (%d)" % boxed.size()
	for photo in boxed:
		_box_grid.add_child(_photo_button(photo, LIST_WIDTH))
	_show_selected()


func _case_card(case_id: String) -> Control:
	var case_data: Dictionary = GameState.cases.get(case_id, {})
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD_SIZE
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.border_color = INK
	paper.set_border_width_all(3)
	paper.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", paper)
	card.rotation_degrees = -1.2 if _cases.get_child_count() % 2 == 0 else 1.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	# The title, with its stamp beside it (SOLVED, SOLVED? or NOT SOLVED).
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 18)
	heading.add_child(_label(case_data.get("title", case_id), 38, INK))
	var result: String = GameState.case_results.get(case_id, "")
	if result != "":
		var stamp := Notebook._make_stamp(result)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stamp.rotation_degrees = -6
		if stamp is TextureRect:
			stamp.custom_minimum_size = stamp.size * minf(1.0, 150.0 / stamp.size.x)
		else:
			stamp.add_theme_font_size_override("font_size", 22)
			stamp.set_meta("decor", false)
		heading.add_child(stamp)
	column.add_child(heading)
	# The poop rating: how hard the case is (CDD 2.8.2).
	var poops := HBoxContainer.new()
	for i in int(case_data.get("poops", 1)):
		var poop := TextureRect.new()
		poop.texture = POOP
		poop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		poop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		poop.custom_minimum_size = Vector2(44, 44)
		poops.add_child(poop)
	column.add_child(poops)
	var pins := GridContainer.new()
	pins.columns = 3
	pins.add_theme_constant_override("h_separation", 20)
	pins.add_theme_constant_override("v_separation", 16)
	column.add_child(pins)
	var pinned := GameState.pinned_photos(case_id)
	for photo in pinned:
		pins.add_child(_photo_button(photo, PIN_WIDTH))
	if pinned.is_empty():
		column.add_child(_label("Pin photos here.", 24, Color(INK, 0.5)))
	# Red string from photo to photo, over the card.
	var string := Control.new()
	string.mouse_filter = Control.MOUSE_FILTER_IGNORE
	string.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	string.draw.connect(_draw_string.bind(string, pins))
	card.add_child(string)
	pins.sort_children.connect(string.queue_redraw)
	_strings.append(string)
	return card


func _draw_string(string: Control, pins: GridContainer) -> void:
	var points: Array[Vector2] = []
	for button in pins.get_children():
		var rect: Rect2 = (button as Control).get_global_rect()
		points.append(string.get_global_transform().affine_inverse() * (rect.position + Vector2(rect.size.x / 2, 8)))
	for i in points.size() - 1:
		string.draw_line(points[i], points[i + 1], STRING, 4.0, true)
	for point in points:
		string.draw_circle(point, 7, STRING)  # the pin


func _photo_button(photo: Dictionary, width: float) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(width, width / Polaroid.ASPECT)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var polaroid := Polaroid.new()
	polaroid.size = button.custom_minimum_size  # sized before setup, so it's laid out at its real size
	polaroid.setup(photo.id, photo.label)
	button.add_child(polaroid)
	button.pivot_offset = button.custom_minimum_size / 2
	button.modulate = Color(1, 1, 0.75) if photo.id == _selected else Color.WHITE
	button.set_meta("photo_id", photo.id)
	button.pressed.connect(_select_photo.bind(photo.id))
	return button


## Clicking a photo: only the highlight and the action row change (rebuilding every
## Polaroid is slow with a big photo box).
func _select_photo(photo_id: String) -> void:
	_selected = photo_id
	for button in find_children("*", "Button", true, false):
		if button.has_meta("photo_id"):
			button.modulate = Color(1, 1, 0.75) if button.get_meta("photo_id") == _selected else Color.WHITE
	for child in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	_show_selected()


## The picked photo, big, and the buttons for where it can go.
func _show_selected() -> void:
	var photo := _find(_selected)
	_selected_view.visible = not photo.is_empty()
	if photo.is_empty():
		_actions.add_child(_label("Click a photo to pin it to a case or put it in the box.", 26, Color.WHITE))
		return
	_selected_view.setup(photo.id, photo.label)
	var in_notebook := photo in GameState.photos
	var pinned_to: String = photo.get("case", "")
	for case_id in [] if box_only else GameState.opened_cases:
		if case_id != pinned_to:
			_action("Pin to %s" % GameState.cases[case_id].get("title", case_id), _pin.bind(photo.id, case_id))
	if in_notebook or pinned_to != "":
		_action("Put in photo box", _move.bind(photo.id, ""))
	if not in_notebook:
		var take := _action("Back to notebook", _take_out.bind(photo.id))
		take.disabled = GameState.photos.size() >= GameState.PHOTO_SLOTS


func _action(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"SmallTagButton"
	button.text = text
	button.pressed.connect(func():
		if Audio.try_click(button):
			callback.call())
	_actions.add_child(button)
	return button


func _pin(photo_id: String, case_id: String) -> void:
	var first := GameState.pinned_photos(case_id).is_empty() and not GameState.has_flag("board_pinned")
	_move(photo_id, case_id)
	if first and say.is_valid():
		GameState.set_flag("board_pinned")
		Audio.play_voice("voice_jason_48")
		await say.call("Pigeon", "Lovely snap, guv. Frame it.")


func _move(photo_id: String, case_id: String) -> void:
	if GameState.store_photo(photo_id, case_id):
		Audio.play_sfx("sfx_stamp")
		EventLog.log_event("photo_pinned" if case_id != "" else "photo_boxed", {"photo": photo_id, "case": case_id})
	_rebuild()


func _take_out(photo_id: String) -> void:
	if GameState.take_out_photo(photo_id):
		EventLog.log_event("photo_taken_out", {"photo": photo_id})
	_rebuild()


func _find(photo_id: String) -> Dictionary:
	for photo in GameState.photos + GameState.archive:
		if photo.id == photo_id:
			return photo
	return {}


static func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
