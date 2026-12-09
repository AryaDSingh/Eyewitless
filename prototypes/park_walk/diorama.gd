extends Node3D
## Open-world prototype 2, "paper diorama" (2.5D). The park is a diorama box on
## the detective's desk: its layers and people are cut-out paper cards (white
## border, paper edge, a soft shadow on the cards behind) standing in a 3D box.
## It opens on the desk, the cards pop up like a pop-up book and the camera leans
## in to the game's park view. Then: W/S or Up/Down walk in and out, A/D or
## Left/Right step sideways, drag the mouse (or Q/E) to look around, Space goes
## back to the start, Tab steps back to the desk. Clicking the footprints walks
## there, clicking a person makes them talk. `-- --self-check` tests the projection.

const DATA := preload("res://prototypes/park_walk/park_walk_data.gd")
const SHADER := preload("res://prototypes/park_walk/paper_card.gdshader")
const MENU := "res://prototypes/playtest_menu.tscn"
const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)
const SPEED := 6.0  # world units per second
const WALK_TIME := 1.6
## How far the camera may go: sideways (x), in (z, as cz) and turn (degrees).
const LIMIT_X := 4.0
const LIMIT_CZ := 24.0
const LIMIT_YAW := 14.0
## The box: open at the front (z FRONT) and top, back wall at BACK, floor at FLOOR.
const FRONT := 3.5
const BACK := 34.0
const HALF_W := 30.0
const FLOOR := -16.0
const WALL := 0.5
const CARDBOARD := Color(0.62, 0.47, 0.32)
const DESK := Color(0.36, 0.25, 0.17)
## Where the camera sees the whole box from.
const DESK_VIEW := Vector3(0, 34, 30)
const DESK_LOOK := Vector3(0, -7, -20)

var _cam := Camera3D.new()
var _yaw := 0.0
var _cards: Array[Dictionary] = []  # {pivot, z, line, mats, size, want, talk}
var _walking: Tween
var _intro: Tween
var _at_desk := true
var _drag := false
var _time := 0.0
var _ui := CanvasLayer.new()
var _marks := Control.new()
var _bubble := PanelContainer.new()
var _bubble_text := Label.new()
var _bubble_for: Dictionary = {}
var _place := Label.new()
var _help := Label.new()


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.09, 0.08, 0.08)
	add_child(env)
	_cam.fov = 50.0  # vertical; matches DATA.F
	_cam.far = 400.0
	_cam.near = 0.05
	add_child(_cam)
	# The first layer is the flat sky: it becomes the back wall of the box.
	var sky: Color = load(DATA.LAYERS[0][0]).get_image().get_pixel(8, 8)
	_build_box(sky)
	for i in range(1, DATA.LAYERS.size()):
		var layer: Array = DATA.LAYERS[i]
		var tex: Texture2D = load(layer[0])
		# A layer card spans LAYER_RECT on screen at the start: 2160 px for 2048 texels.
		var px: float = layer[1] / DATA.F * DATA.LAYER_RECT.size.x / tex.get_width()
		_add_card(tex, layer[1], Vector2(DATA.LAYER_RECT.get_center().x, DATA.LAYER_RECT.end.y), px, false, "")
	for person in DATA.PEOPLE:
		var tex: Texture2D = load(person[0])
		var h: float = DATA.HUMAN / person[1] * person[3]
		_add_card(tex, person[1], person[2], person[1] / DATA.F * h / tex.get_height(), true, person[4])
	_build_ui()
	if "--self-check" in OS.get_cmdline_user_args():
		_skip_intro()
		await get_tree().process_frame
		var fails := self_check()
		print("diorama self-check: ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
		get_tree().quit(0 if fails.is_empty() else 1)
	else:
		_play_intro()


## The cardboard box (sky-coloured inside at the back), its label and the desk.
func _build_box(sky: Color) -> void:
	var depth := BACK - FRONT
	var mid_z := -(FRONT + BACK) / 2.0
	var top := -FLOOR
	# A raked stage: every card's bottom edge is at the bottom of the starting view
	# (y = -540 z / F), so the floor slopes up toward the front and they all stand on it.
	var slope := 540.0 / DATA.F
	var front_y := -FRONT * slope
	var back_y := -BACK * slope
	var rake := Vector2(depth, front_y - back_y)
	var parts := [
		# [size, position, colour, tilt about x]
		[Vector3(WALL, top * 2, depth), Vector3(-HALF_W, 0, mid_z), CARDBOARD, 0.0],
		[Vector3(WALL, top * 2, depth), Vector3(HALF_W, 0, mid_z), CARDBOARD, 0.0],
		[Vector3(HALF_W * 2 + WALL, top * 2, WALL), Vector3(0, 0, -BACK - WALL / 2), sky, 0.0],
		[Vector3(HALF_W * 2, WALL, rake.length()), Vector3(0, (front_y + back_y) / 2 - WALL, mid_z), CARDBOARD.darkened(0.3), -atan2(rake.y, rake.x)],
		# The front of the stage, from the desk up to just under the starting view.
		[Vector3(HALF_W * 2 + WALL, front_y - 0.3 - FLOOR, WALL), Vector3(0, (front_y - 0.3 + FLOOR) / 2, -FRONT + WALL / 2), CARDBOARD, 0.0],
		[Vector3(400, 0.2, 400), Vector3(0, FLOOR - 0.1, 0), DESK, 0.0],
	]
	for part in parts:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mesh.mesh = box
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = part[2]
		mesh.material_override = mat
		mesh.position = part[1]
		mesh.rotation.x = part[3]
		add_child(mesh)
	var label := Label3D.new()
	label.text = "CASE 1 · THE PARK"
	label.font = FONT
	label.font_size = 220
	label.pixel_size = 0.01
	label.modulate = INK
	label.outline_size = 0
	label.position = Vector3(0, (front_y + FLOOR) / 2, -FRONT + WALL + 0.05)
	add_child(label)


## A paper card at depth z: shadow, paper edge and the drawing, on a pivot at its
## bottom edge (`base_px` on screen at the start: the feet, for people) so it can
## fold flat and pop up.
func _add_card(tex: Texture2D, z: float, base_px: Vector2, pixel_size: float, person: bool, line: String) -> void:
	var size := tex.get_size() * pixel_size
	var pivot := Node3D.new()
	pivot.position = Vector3((base_px.x - DATA.CENTER.x) * z / DATA.F, -(base_px.y - DATA.CENTER.y) * z / DATA.F, -z)
	add_child(pivot)
	var screen_px := z / DATA.F  # one screen pixel at this depth, at the start
	# Border about 4 px on screen at the start, at most 28 texels (the shader samples a ring).
	var border := clampf(4.0 * screen_px / pixel_size, 2.0, 28.0)
	var mats := []
	# [mode, offset]: shadow down-right and just behind, paper edge just below and behind.
	for part in [[2, Vector3(7, -9, 0) * screen_px + Vector3(0, 0, -0.35)], [1, Vector3(0, -3, 0) * screen_px + Vector3(0, 0, -0.04)], [0, Vector3.ZERO]]:
		var quad := QuadMesh.new()
		quad.size = size
		quad.center_offset = Vector3(0, size.y / 2, 0)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("tex", tex)
		mat.set_shader_parameter("texel", Vector2.ONE / tex.get_size())
		mat.set_shader_parameter("border_px", border)
		mat.set_shader_parameter("mode", part[0])
		var mesh := MeshInstance3D.new()
		mesh.mesh = quad
		mesh.material_override = mat
		mesh.position = part[1]
		pivot.add_child(mesh)
		mats.append(mat)
	if person:  # a soft contact shadow on the ground at the feet
		var spot := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(size.x * 0.8, size.x * 0.3)
		spot.mesh = plane
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var grad := GradientTexture2D.new()
		grad.fill = GradientTexture2D.FILL_RADIAL
		grad.fill_from = Vector2(0.5, 0.5)
		grad.fill_to = Vector2(1.0, 0.5)
		grad.gradient = Gradient.new()
		grad.gradient.set_color(0, Color(0, 0, 0, 0.45))
		grad.gradient.set_color(1, Color(0, 0, 0, 0))
		mat.albedo_texture = grad
		spot.material_override = mat
		spot.position = Vector3(0, 0.01, -0.02)
		pivot.add_child(spot)
	_cards.append({"pivot": pivot, "z": z, "line": line, "mats": mats, "size": size, "want": base_px, "person": person})


func _build_ui() -> void:
	add_child(_ui)
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	_ui.add_child(_marks)
	for label in [_place, _help]:
		label.add_theme_font_override("font", FONT)
		label.add_theme_color_override("font_color", PAPER)
		label.add_theme_color_override("font_outline_color", INK)
		label.add_theme_constant_override("outline_size", 10)
		_ui.add_child(label)
	_place.add_theme_font_size_override("font_size", 44)
	_place.position = Vector2(32, 20)
	_help.add_theme_font_size_override("font_size", 28)
	_help.position = Vector2(32, 76)
	if ResourceLoader.exists(MENU):
		var menu := Button.new()
		menu.text = "Menu"
		menu.add_theme_font_override("font", FONT)
		menu.add_theme_font_size_override("font_size", 36)
		menu.position = Vector2(32, 990)
		menu.pressed.connect(get_tree().change_scene_to_file.bind(MENU))
		_ui.add_child(menu)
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
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.hide()
	_ui.add_child(_bubble)


# --- Desk and pop-up ------------------------------------------------------

func _desk_transform() -> Transform3D:
	return Transform3D.IDENTITY.translated(DESK_VIEW).looking_at(DESK_LOOK)


## From the desk: the cards fold up far to near, then the camera leans into the box.
func _play_intro() -> void:
	_at_desk = true
	_bubble.hide()
	_bubble_for = {}
	_cam.transform = _desk_transform()
	_yaw = 0.0
	for card in _cards:
		card.pivot.rotation.x = -PI / 2
	_intro = create_tween()
	_intro.tween_interval(0.5)
	var order := _cards.duplicate()
	order.sort_custom(func(a, b): return a.z > b.z)
	var pop := _intro.parallel()
	for i in order.size():
		pop.tween_property(order[i].pivot, "rotation:x", 0.0, 0.55).set_delay(0.5 + i * 0.12) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro.chain().tween_interval(0.3)
	_intro.chain().tween_property(_cam, "transform", Transform3D.IDENTITY, 2.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro.chain().tween_callback(func(): _at_desk = false)


func _skip_intro() -> void:
	if _intro:
		_intro.kill()
	for card in _cards:
		card.pivot.rotation.x = 0.0
	_cam.transform = Transform3D.IDENTITY
	_at_desk = false


func _back_to_desk() -> void:
	_bubble.hide()
	_bubble_for = {}
	_at_desk = true
	_intro = create_tween()
	_intro.tween_property(self, "_yaw", 0.0, 0.3)
	_intro.tween_property(_cam, "transform", _desk_transform(), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _lean_in() -> void:
	_intro = create_tween()
	_intro.tween_property(_cam, "transform", Transform3D.IDENTITY, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro.tween_callback(func(): _at_desk = false)


# --- Walking ---------------------------------------------------------------

func _cz() -> float:
	return -_cam.position.z


func _busy() -> bool:
	return _at_desk or (_walking and _walking.is_running())


func _process(delta: float) -> void:
	_time += delta
	if not _busy():
		var move := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if Input.is_key_pressed(KEY_A): move.x -= 1
		if Input.is_key_pressed(KEY_D): move.x += 1
		if Input.is_key_pressed(KEY_W): move.y -= 1
		if Input.is_key_pressed(KEY_S): move.y += 1
		if Input.is_key_pressed(KEY_Q): _yaw += 40 * delta
		if Input.is_key_pressed(KEY_E): _yaw -= 40 * delta
		if move != Vector2.ZERO:
			_bubble.hide()
			_bubble_for = {}
			var step := move.limit_length(1.0) * SPEED * delta
			_cam.position.x = clampf(_cam.position.x + step.x, -LIMIT_X, LIMIT_X)
			_cam.position.z = clampf(_cam.position.z + step.y, -LIMIT_CZ, 0.0)
			_cam.position.y = sin(_cam.position.z * 2.2) * 0.04  # a little head bob
		_yaw = clampf(_yaw, -LIMIT_YAW, LIMIT_YAW)
		_cam.rotation_degrees.y = _yaw
	for i in _cards.size():
		var card: Dictionary = _cards[i]
		var d: float = card.z - _cz()
		card.pivot.visible = d > 0.3
		for mat: ShaderMaterial in card.mats:
			mat.set_shader_parameter("fade", clampf((d - 0.3) / 2.5, 0.0, 1.0))  # cards the camera walks past fade out
		if card.person:  # paper people sway a little, and wobble while they talk
			var talk := 0.05 * sin(_time * 14.0) if card == _bubble_for else 0.0
			card.pivot.rotation.z = sin(_time * 1.6 + i) * 0.012 + talk
	var nearest := 0
	for i in DATA.SPOTS.size():
		if absf(DATA.SPOTS[i].cz - _cz()) < absf(DATA.SPOTS[nearest].cz - _cz()):
			nearest = i
	_place.text = "Detective's desk" if _at_desk else DATA.SPOTS[nearest].name
	_help.text = "Click the box to lean in" if _at_desk and not (_intro and _intro.is_running()) \
			else "W/S walk · A/D step · drag or Q/E to look · Space: start · Tab: back to the desk"
	if not _bubble_for.is_empty():
		_place_bubble(_bubble_for)
	_marks.queue_redraw()


## Footprints for the places further in than the camera.
func _draw_marks() -> void:
	if _busy():
		return
	for s in DATA.SPOTS:
		var p := _mark_screen(s)
		if p == Vector2.INF:
			continue
		for side in [-1, 1]:
			_marks.draw_set_transform(p + Vector2(side * 9, -side * 6), 0.0, Vector2(1, 1.6))
			_marks.draw_circle(Vector2.ZERO, 6, PAPER)
			_marks.draw_arc(Vector2.ZERO, 6, 0, TAU, 16, INK, 1.5)
		_marks.draw_set_transform(Vector2.ZERO)
		_marks.draw_string_outline(FONT, p + Vector2(-60, 40), s.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, 8, INK)
		_marks.draw_string(FONT, p + Vector2(-60, 40), s.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, PAPER)


func _world(p: Vector2, z: float) -> Vector3:
	return Vector3((p.x - DATA.CENTER.x) * z / DATA.F, -(p.y - DATA.CENTER.y) * z / DATA.F, -z)


func _mark_screen(s: Dictionary) -> Vector2:
	if not s.has("mark") or s.mark_z - _cz() < 1.5 or absf(s.cz - _cz()) < 1.0:  # not the spot you stand on
		return Vector2.INF
	var world := _world(s.mark, s.mark_z)
	if _cam.is_position_behind(world):
		return Vector2.INF
	return _cam.unproject_position(world)


## Screen rectangle of a person card.
func _card_rect(card: Dictionary) -> Rect2:
	var feet: Vector3 = card.pivot.global_position
	var size: Vector2 = card.size
	var a := _cam.unproject_position(feet + Vector3(-size.x / 2, 0, 0))
	var b := _cam.unproject_position(feet + Vector3(size.x / 2, size.y, 0))
	return Rect2(Vector2(a.x, b.y), Vector2(b.x - a.x, a.y - b.y))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag = false
		elif not _drag:
			_click(event.position)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and not _busy():
		if event.relative.length() > 2:
			_drag = true
		_yaw += event.relative.x * 0.08
	elif event is InputEventKey and event.pressed and not _at_desk:
		if event.keycode == KEY_SPACE:
			_walk_to(0)
		elif event.keycode == KEY_TAB:
			_back_to_desk()


func _click(pos: Vector2) -> void:
	if _at_desk:
		if _intro and _intro.is_running():
			_skip_intro()  # impatient: skip the pop-up
		else:
			_lean_in()
		return
	if _walking and _walking.is_running():
		return
	for i in DATA.SPOTS.size():
		var m := _mark_screen(DATA.SPOTS[i])
		if m != Vector2.INF and m.distance_to(pos) < 60:
			_walk_to(i)
			return
	var hits := _cards.filter(func(c): return c.line != "" and c.pivot.visible and c.z - _cz() > 1.0 \
			and not _cam.is_position_behind(c.pivot.global_position) and _card_rect(c).has_point(pos))
	hits.sort_custom(func(a, b): return a.z < b.z)  # nearest first
	if hits.is_empty():
		_bubble.hide()
		_bubble_for = {}
		return
	_bubble_text.text = hits[0].line
	_bubble.reset_size()
	_bubble.show()
	_bubble_for = hits[0]
	_place_bubble(hits[0])


func _place_bubble(card: Dictionary) -> void:
	var r := _card_rect(card)
	var p := Vector2(r.get_center().x - _bubble.size.x / 2, r.position.y - _bubble.size.y - 12)
	_bubble.position = p.clamp(Vector2(16, 120), Vector2(1904, 1064) - _bubble.size)


func _walk_to(i: int) -> void:
	_bubble.hide()
	_bubble_for = {}
	var s: Dictionary = DATA.SPOTS[i]
	var c := DATA.aim_offset(s) / DATA.F
	_walking = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walking.tween_property(_cam, "position", Vector3(c.x, -c.y, -s.cz), WALK_TIME)
	_walking.tween_property(self, "_yaw", 0.0, WALK_TIME)


## Once the pop-up is done the view must match the 2D game: every card's base
## lands on its screen position, and walking to a spot centres its aim.
func self_check() -> Array[String]:
	var fails: Array[String] = []
	var size := get_viewport().get_visible_rect().size
	var k := size.y / 1080.0  # the check may run at any window size
	for card in _cards:
		var want: Vector2 = size / 2 + (card.want - DATA.CENTER) * k
		var got := _cam.unproject_position(card.pivot.global_position)
		if got.distance_to(want) > 1.0:
			fails.append("card at depth %s at %s, want %s" % [card.z, got, want])
	for s in DATA.SPOTS:
		var c := DATA.aim_offset(s) / DATA.F
		_cam.position = Vector3(c.x, -c.y, -s.cz)
		if _cam.unproject_position(_world(s.aim, s.aim_z)).distance_to(size / 2) > 1.0:
			fails.append("%s aim off centre" % s.name)
		# The box must stay out of the starting view: its walls are outside the cards' frame.
	_cam.position = Vector3.ZERO
	if _cards.size() != DATA.LAYERS.size() - 1 + DATA.PEOPLE.size():
		fails.append("%d cards" % _cards.size())
	return fails
