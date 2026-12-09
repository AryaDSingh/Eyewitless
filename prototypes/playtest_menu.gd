extends Control
## Start page of the playtest web build: pick which test to run. Each test's
## start screen has "Back to menu"; its "Next player" restarts the same test.

const TESTS := [
	["Poop Tracker Test", "Follow tagged townies' poop trails and read the map log.", "res://prototypes/map_log/map_log.tscn"],
	["Find the Target Test", "Find the pigeon or Alex in the crowd, with Jason's help.", "res://prototypes/find_target/find_target.tscn"],
	["Open World: Walk In", "Click the footprints to walk into the park.", "res://prototypes/park_walk/walk_in.tscn"],
	["Open World: Diorama", "The park as 3D paper cards. W/A/S/D to walk, drag to look.", "res://prototypes/park_walk/diorama.tscn"],
]
const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = PAPER
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(PRESET_CENTER)
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.grow_vertical = GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 28)
	add_child(box)
	_label(box, "Eyewitless Playtests", 88)
	_label(box, "Facilitator: pick a test. F10 opens its settings.", 34)
	for test in TESTS:
		var button := Button.new()
		button.text = test[0]
		button.custom_minimum_size = Vector2(620, 96)
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.add_theme_font_override("font", FONT)
		button.add_theme_font_size_override("font_size", 52)
		for state in ["normal", "hover", "pressed", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = PAPER if state == "normal" else Color(0.9, 0.88, 0.82)
			style.border_color = INK
			style.set_border_width_all(3)
			style.set_corner_radius_all(6)
			button.add_theme_stylebox_override(state, style)
		for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(color, INK)
		button.pressed.connect(get_tree().change_scene_to_file.bind(test[2]))
		box.add_child(button)
		_label(box, test[1], 30)


func _label(parent: Node, text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", INK)
	parent.add_child(label)
