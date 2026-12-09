extends Node2D
## Lighting experiment in the bar: the game's bar scene, dimmed, lit by its own
## ceiling lamps. Each pendant lamp throws a cone of warm light down onto the
## counter and floor (a PointLight2D with a cone texture) and has a small bulb glow.
## 1 / 2 / 3: Open (as in the game), Evening, Last orders (darker, one lamp
## flickers). Click a lamp to switch it on or off. `-- --self-check` checks the set-up.
##
## The bar drifts with the mouse (parallax): each layer by its own amount. So each
## lamp has one cone of light per layer depth, lighting only that layer (light mask)
## and drifting with it, so the light stays put on the counter, the stools and Felix.

const BAR := "res://scenes/locations/bar.tscn"
const MENU := "res://prototypes/playtest_menu.tscn"
const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)
## Bulb positions of the pendant lamps (screen px, with the bar not drifted), measured from the
## bulbs in screenshots at both drift extremes; the last is half off screen.
const LAMPS := [Vector2(432, 222), Vector2(895, 208), Vector2(1356, 198), Vector2(1920, 196)]
## The lamps are drawn on the counter layer, so they drift with it.
const LAMP_DEPTH := 32.0
const WARM := Color(1.0, 0.82, 0.55)
## [room tint, lamp strength, flicker].
const MOODS := {
	"Open": [Color(1, 1, 1), 0.0, false],
	"Evening": [Color(0.42, 0.36, 0.33), 1.25, false],
	"Last orders": [Color(0.2, 0.18, 0.18), 1.5, true],
}

var _tint := CanvasModulate.new()
var _bar: Control
var _depths: Array[float] = []  # the bar's parallax amounts, one light mask bit each
var _lamps: Array[Dictionary] = []  # {cones: [one per depth], bulb, on}
var _mood := "Open"
var _strength := 0.0
var _clock := 0.0
## The black-and-white look (key C): white light on a grey room (never darker than
## DARKEST, so the ink lines stay readable). Off = the warm, tinted version.
var _bw := true
const DARKEST := 0.36
var _ui := CanvasLayer.new()
var _status := Label.new()


func _ready() -> void:
	_bar = load(BAR).instantiate()
	add_child(_bar)
	_bar.size = Vector2(1920, 1080)  # a Control under a Node2D has no parent rect to fill
	# Each parallax depth gets its own light mask bit (2, 4, 8, ...; bit 1 is the default).
	for child in _bar.get_children():
		var depth := float(child.get_meta("parallax", 0.0))
		if depth not in _depths:
			_depths.append(depth)
		_set_mask(child, 1 << (_depths.find(depth) + 1))
	add_child(_tint)
	# The shades' mouths are about 150 px wide on screen; the cone texture is drawn 1.7x.
	var cone := _cone_texture(512, deg_to_rad(36.0), 150.0 / 1.7)
	var glow := _glow_texture(128)
	for p in LAMPS:
		var cones := []
		for i in _depths.size():
			var light := PointLight2D.new()
			light.texture = cone
			light.texture_scale = 1.7
			light.offset = Vector2(0, 256 * light.texture_scale)  # the cone's tip (top centre of the texture) at the bulb; offset isn't scaled
			light.position = p
			light.color = WARM
			light.range_item_cull_mask = 1 << (i + 1)
			add_child(light)
			cones.append(light)
		var bulb := PointLight2D.new()
		bulb.range_item_cull_mask = 1 << (_depths.find(LAMP_DEPTH) + 1)  # lights the lamp shade itself
		bulb.texture = glow
		bulb.texture_scale = 1.3
		bulb.color = Color(1.0, 0.9, 0.7)
		bulb.position = p
		add_child(bulb)
		_lamps.append({"cones": cones, "bulb": bulb, "on": true, "pos": p})
	_apply_light_colours()
	_build_ui()
	_set_mood("Open", 0.0)
	if "--self-check" in OS.get_cmdline_user_args():
		var fails: Array[String] = []
		_set_mood("Evening", 0.0)
		_process(0.0)
		if _lamps.size() != LAMPS.size() or not _lamps[0].cones[0].enabled or _lamps[0].cones[0].energy <= 0.0:
			fails.append("lamps not lit in the evening")
		_toggle(0)
		_process(0.0)
		if _lamps[0].cones[0].enabled:
			fails.append("lamp 1 didn't switch off")
		print("bar_lights self-check: ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
		get_tree().quit(0 if fails.is_empty() else 1)


func _set_mask(item: Node, mask: int) -> void:
	if item is CanvasItem:
		item.light_mask = mask
	for child in item.get_children():
		_set_mask(child, mask)


## A downward cone of light: it starts as wide as the lampshade's mouth (`mouth`
## texels across, at the top centre), fading with distance and softly toward its
## edges. `half_angle` is how fast it widens below the shade.
func _cone_texture(size: int, half_angle: float, mouth := 0.0) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var tip := Vector2(size / 2.0, 0)
	for y in size:
		for x in size:
			# Distance sideways beyond the mouth, so the light leaves the whole shade.
			var side := maxf(absf(x - tip.x) - mouth / 2.0, 0.0)
			var d := Vector2(side, y)
			var dist := d.length() / size
			var ang := absf(atan2(d.x, maxf(d.y, 0.001)))
			var edge := 1.0 - smoothstep(half_angle * 0.6, half_angle, ang)
			var fall := clampf(1.0 - dist, 0.0, 1.0)
			var a := edge * fall * fall
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _glow_texture(size: int) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = size
	tex.height = size
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color.WHITE)
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	return tex


func _build_ui() -> void:
	add_child(_ui)
	var row := HBoxContainer.new()
	row.position = Vector2(32, 990)
	row.add_theme_constant_override("separation", 14)
	_ui.add_child(row)
	for m in MOODS:
		var b := _button(m)
		b.pressed.connect(_set_mood.bind(m))
		row.add_child(b)
	var look := _button("Colour / B&W (C)")
	look.pressed.connect(_toggle_look)
	row.add_child(look)
	if ResourceLoader.exists(MENU):
		var menu := _button("Menu")
		menu.pressed.connect(get_tree().change_scene_to_file.bind(MENU))
		row.add_child(menu)
	_status.add_theme_font_override("font", FONT)
	_status.add_theme_font_size_override("font_size", 40)
	_status.add_theme_color_override("font_color", PAPER)
	_status.add_theme_color_override("font_outline_color", INK)
	_status.add_theme_constant_override("outline_size", 10)
	_status.position = Vector2(32, 20)
	_ui.add_child(_status)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 34)
	return b


func _toggle_look() -> void:
	_bw = not _bw
	_apply_light_colours()
	_set_mood(_mood, 0.4)


func _apply_light_colours() -> void:
	for lamp in _lamps:
		for cone: PointLight2D in lamp.cones:
			cone.color = Color.WHITE if _bw else WARM
		lamp.bulb.color = Color.WHITE if _bw else Color(1.0, 0.9, 0.7)


func _set_mood(m: String, seconds := 1.2) -> void:
	_mood = m
	var to: Array = MOODS[m].duplicate()
	if _bw and to[0] != Color.WHITE:
		var v := maxf(to[0].get_luminance() + 0.1, DARKEST)  # a touch lighter: grey reads darker than warm brown
		to[0] = Color(v, v, v)
	if seconds <= 0.0:
		_tint.color = to[0]
		_strength = to[1]
	else:
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(_tint, "color", to[0], seconds)
		tw.tween_property(self, "_strength", to[1], seconds)
	_status.text = m + ("  ·  click a lamp to switch it" if m != "Open" else "") + ("  ·  black & white" if _bw else "  ·  colour")


func _toggle(i: int) -> void:
	_lamps[i].on = not _lamps[i].on


func _process(delta: float) -> void:
	_clock += delta
	for i in _lamps.size():
		var lamp: Dictionary = _lamps[i]
		var energy := _strength if lamp.on else 0.0
		# Last orders: the second lamp's bulb is going, so it flickers now and then.
		if MOODS[_mood][2] and i == 1 and lamp.on:
			var buzz := sin(_clock * 31.0) * sin(_clock * 7.3) + sin(_clock * 1.7)
			if buzz > 1.2:
				energy *= 0.25
		for d in _depths.size():
			var cone: PointLight2D = lamp.cones[d]
			cone.energy = energy
			cone.enabled = energy > 0.01
			# Behind the lamps the cone stays on the lamp; in front (stools, Felix) the light
			# pool drifts with that layer, exactly as location.gd moves it, so it stays put on them.
			cone.position.x = lamp.pos.x + _bar._drift * maxf(_depths[d], LAMP_DEPTH)
		lamp.bulb.position.x = lamp.pos.x + _bar._drift * LAMP_DEPTH
		lamp.bulb.energy = energy * 0.9
		lamp.bulb.enabled = energy > 0.01


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _set_mood("Open")
			KEY_2: _set_mood("Evening")
			KEY_3: _set_mood("Last orders")
			KEY_C: _toggle_look()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in LAMPS.size():
			if event.position.distance_to(LAMPS[i] + Vector2(_bar._drift * LAMP_DEPTH, -40)) < 90:
				_toggle(i)
				return
