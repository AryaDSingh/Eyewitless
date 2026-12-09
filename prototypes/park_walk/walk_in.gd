extends Control
## Open-world prototype 1, "walk in" (2D). The park's existing layers each sit at
## a depth (park_walk_data.gd). Clicking the footprints walks the camera into the
## scene: near layers grow faster than far ones, and layers the camera passes fade
## out, so far-away people get bigger as the detective gets closer. Back walks out.
## Click a person to hear them. Run with F6; `-- --self-check` tests the maths.

const DATA := preload("res://prototypes/park_walk/park_walk_data.gd")
const MENU := "res://prototypes/playtest_menu.tscn"
const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)
const WALK_TIME := 1.6

var _cz := 0.0  # how far forward the camera is
var _c := Vector2.ZERO  # its sideways offset (x F)
var _bob := 0.0  # head bob while walking, px on a layer at depth 1
var _spot := 0
var _walking: Tween
var _items: Array[Dictionary] = []  # {node, z, pos, size, line}, far to near
var _world := Control.new()
var _marks := Control.new()
var _bubble := PanelContainer.new()
var _bubble_text := Label.new()
var _back: Button
var _place := Label.new()


func _ready() -> void:
	clip_contents = true
	_world.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_world)
	var all := []
	for layer in DATA.LAYERS:
		all.append({"art": layer[0], "z": layer[1], "pos": DATA.LAYER_RECT.position, "size": DATA.LAYER_RECT.size})
	for person in DATA.PEOPLE:
		var tex: Texture2D = load(person[0])
		var h: float = DATA.HUMAN / person[1] * person[3]
		var size := tex.get_size() / tex.get_height() * h
		all.append({"art": person[0], "z": person[1], "pos": person[2] - Vector2(size.x / 2, size.y), "size": size, "line": person[4]})
	all.sort_custom(func(a, b): return a.z > b.z)
	for item in all:
		var node := TextureRect.new()
		node.texture = load(item.art)
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.size = item.size
		node.mouse_filter = MOUSE_FILTER_IGNORE
		_world.add_child(node)
		item.node = node
		_items.append(item)
	_marks.mouse_filter = MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_build_ui()
	_update()
	if "--self-check" in OS.get_cmdline_user_args():
		var fails := self_check()
		print("walk_in self-check: ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
		get_tree().quit(0 if fails.is_empty() else 1)


func _build_ui() -> void:
	_place.add_theme_font_override("font", FONT)
	_place.add_theme_font_size_override("font_size", 44)
	_place.add_theme_color_override("font_color", PAPER)
	_place.add_theme_color_override("font_outline_color", INK)
	_place.add_theme_constant_override("outline_size", 10)
	_place.position = Vector2(32, 20)
	add_child(_place)
	var row := HBoxContainer.new()
	row.position = Vector2(32, 990)
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	_back = _button("Walk back")
	_back.pressed.connect(func(): _walk_to(_spot - 1))
	row.add_child(_back)
	if ResourceLoader.exists(MENU):
		var menu := _button("Menu")
		menu.pressed.connect(get_tree().change_scene_to_file.bind(MENU))
		row.add_child(menu)
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	_bubble.add_theme_stylebox_override("panel", style)
	_bubble_text.add_theme_font_override("font", FONT)
	_bubble_text.add_theme_font_size_override("font_size", 32)
	_bubble_text.add_theme_color_override("font_color", INK)
	_bubble.add_child(_bubble_text)
	_bubble.mouse_filter = MOUSE_FILTER_IGNORE
	_bubble.hide()
	add_child(_bubble)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 36)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	return b


## Places every layer and person for the current camera.
func _update() -> void:
	var c := _c + Vector2(0, _bob)
	for item in _items:
		var d: float = item.z - _cz
		var node: TextureRect = item.node
		node.visible = d > 0.3
		if not node.visible:
			continue
		node.scale = Vector2.ONE * (item.z / d)
		node.position = DATA.project(item.pos, item.z, _cz, c)
		node.modulate.a = clampf((d - 0.3) / 2.5, 0.0, 1.0)  # layers the camera walks past fade out
	_place.text = DATA.SPOTS[_spot].name
	_back.visible = _spot > 0
	_marks.queue_redraw()


## Footprints on the ground for each place further in, with its name.
func _draw_marks() -> void:
	if _walking and _walking.is_running():
		return
	for i in range(_spot + 1, DATA.SPOTS.size()):
		var s: Dictionary = DATA.SPOTS[i]
		if s.mark_z - _cz < 1.0:
			continue
		var p := DATA.project(s.mark, s.mark_z, _cz, _c)
		var k := clampf(30.0 / (s.mark_z - _cz), 0.6, 2.0)
		for side in [-1, 1]:
			var foot := p + Vector2(side * 9, -side * 6) * k
			_marks.draw_set_transform(foot, 0.0, Vector2(1, 1.6) * k)
			_marks.draw_circle(Vector2.ZERO, 6, PAPER)
			_marks.draw_arc(Vector2.ZERO, 6, 0, TAU, 16, INK, 1.5)
		_marks.draw_set_transform(Vector2.ZERO)
		_marks.draw_string_outline(FONT, p + Vector2(-60, 40 * k), s.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, 8, INK)
		_marks.draw_string(FONT, p + Vector2(-60, 40 * k), s.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, PAPER)


func _mark_hit(pos: Vector2) -> int:
	for i in range(_spot + 1, DATA.SPOTS.size()):
		var s: Dictionary = DATA.SPOTS[i]
		if s.mark_z - _cz >= 1.0 and DATA.project(s.mark, s.mark_z, _cz, _c).distance_to(pos) < 60:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _walking and _walking.is_running():
		return
	var target := _mark_hit(event.position)
	if target >= 0:
		_walk_to(target)
		return
	for i in range(_items.size() - 1, -1, -1):  # nearest first
		var item: Dictionary = _items[i]
		var node: TextureRect = item.node
		if item.has("line") and node.visible and node.modulate.a > 0.5 \
				and node.get_global_rect().has_point(event.position) and _opaque(node, event.position):
			_say(item.line, node.get_global_rect())
			return
	_bubble.hide()


func _opaque(node: TextureRect, pos: Vector2) -> bool:
	var img := node.texture.get_image()
	var uv := (pos - node.get_global_rect().position) / node.get_global_rect().size
	var px := Vector2i(uv * Vector2(img.get_size()))
	return img.get_pixelv(px.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).a > 0.2


func _say(text: String, over: Rect2) -> void:
	_bubble_text.text = text
	_bubble.reset_size()
	_bubble.show()
	var p := Vector2(over.get_center().x - _bubble.size.x / 2, over.position.y - _bubble.size.y - 12)
	_bubble.position = p.clamp(Vector2(16, 90), Vector2(1904, 1064) - _bubble.size)


func _walk_to(i: int) -> void:
	if i < 0 or i >= DATA.SPOTS.size() or i == _spot:
		return
	_bubble.hide()
	var to: Dictionary = DATA.SPOTS[i]
	_spot = i
	_walking = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walking.tween_property(self, "_cz", to.cz, WALK_TIME)
	_walking.tween_property(self, "_c", DATA.aim_offset(to), WALK_TIME)
	_walking.tween_method(func(t: float): _bob = sin(t * TAU * 3) * 10.0 * sin(t * PI), 0.0, 1.0, WALK_TIME)
	_walking.chain().tween_callback(_update)


func _process(_delta: float) -> void:
	if _walking and _walking.is_running():
		_update()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		_walk_to(_spot - 1)


## Checks the depth maths and the data. Empty = pass.
func self_check() -> Array[String]:
	var fails: Array[String] = []
	# At the start nothing moves: every layer and person is where the game draws it.
	for item in _items:
		if not DATA.project(item.pos, item.z, 0.0, Vector2.ZERO).is_equal_approx(item.pos):
			fails.append("%s moved at the start" % item.art.get_file())
	# Each spot puts its aim in the middle of the screen, and its footprints are on screen before it.
	for i in DATA.SPOTS.size():
		var s: Dictionary = DATA.SPOTS[i]
		var aim := DATA.project(s.aim, s.aim_z, s.cz, DATA.aim_offset(s))
		if aim.distance_to(DATA.CENTER) > 0.5:
			fails.append("%s aims at %s" % [s.name, aim])
		if i > 0:
			var prev: Dictionary = DATA.SPOTS[i - 1]
			var m := DATA.project(s.mark, s.mark_z, prev.cz, DATA.aim_offset(prev))
			if not Rect2(0, 0, 1920, 1080).has_point(m):
				fails.append("%s footprints off screen from %s: %s" % [s.name, prev.name, m])
	# Walking in, a far person gets bigger.
	var alex: Dictionary = _items.filter(func(it): return it.art.get_file() == "alex_dogs.png")[0]
	var far: float = alex.z / (alex.z - DATA.SPOTS[-1].cz)
	if far < 2.5:
		fails.append("Alex only %.1fx bigger up the hill" % far)
	return fails
