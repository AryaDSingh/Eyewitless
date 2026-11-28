extends Node2D
## Lighting experiment in the park: a starry night sky (2D, works in the web build too).
## 1 / 2 / 3: day, sunset, night. The landscape is tinted by a CanvasModulate;
## the sky and stars sit on their own layer behind it so the tint doesn't dim them.
## Stars are drawn like the art (ink-sketch sparkles and dots in paper colour) but
## follow a real sky: many faint stars and few bright ones, slightly different
## colours, a Milky Way band, fewer near the hazy horizon, twinkling, and the Big
## Dipper. Bright stars glow and throw a faint light on the hill and tree edges near
## them. At sunset only the brightest show. `-- --self-check` checks the set-up.

const DATA := preload("res://prototypes/park_walk/park_walk_data.gd")
const MENU := "res://prototypes/playtest_menu.tscn"
const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)
## [landscape tint, sky colour, how many stars show (0 to 1), glow along the horizon,
##  how much of the pale day sky shows, sunlight colour, sunlight strength].
const TIMES := {
	"Day": [Color(1, 1, 1), Color(1, 1, 1), 0.0, Color(1, 0.6, 0.4, 0.0), 1.0, Color(1.0, 0.95, 0.82), 0.32],
	"Sunset": [Color(1.0, 0.72, 0.55), Color(0.85, 0.6, 0.6), 0.22, Color(1.0, 0.55, 0.3, 0.55), 0.0, Color(1.0, 0.6, 0.35), 0.12],
	# At night the horizon keeps a faint glow (airglow and far-off town lights), as real skies do.
	# Night: no glow at the horizon; the night sky gradient (dark blues only) covers the sky.
	"Night": [Color(0.2, 0.22, 0.36), Color(0.32, 0.36, 0.62), 1.0, Color(0.45, 0.5, 0.8, 0.0), 0.0, Color(0.6, 0.7, 1.0), 0.0],
}
## The black-and-white look (key C): lights are pure white, the landscape is only ever
## tinted grey (never darker than DARKEST, so the ink lines stay readable), and only
## the sky keeps its colour.
const DARKEST := 0.36
const HORIZON := 520.0  # stars fade out toward here (the hills' tops)
## The Big Dipper, as it looks: seven bright stars (screen positions), no lines drawn.
const DIPPER := [Vector2(1180, 120), Vector2(1290, 150), Vector2(1380, 195), Vector2(1470, 250),
	Vector2(1490, 335), Vector2(1620, 350), Vector2(1630, 262)]
const SEED := 1987

var _tint := CanvasModulate.new()
var _back := CanvasLayer.new()  # the sky and stars, behind the landscape
var _sky := Sprite2D.new()
var _horizon := Sprite2D.new()  # warm glow low in the sky at sunset
var _day_sky := Sprite2D.new()  # pale daytime sky over the art's grey one
var _night_sky := Sprite2D.new()  # dark blue gradient at night
var _sun := DirectionalLight2D.new()  # daylight: brightens the whole landscape
var _milky := Sprite2D.new()  # the Milky Way's haze
var _stars := Node2D.new()
var _star_list: Array[Dictionary] = []  # {pos, b (brightness 0-1), r, col, phase, kind}
var _lights: Array[PointLight2D] = []
var _night := 0.0  # 0 day .. 1 night: how many stars show
var _time := "Day"
var _ui := CanvasLayer.new()
var _status := Label.new()
var _clock := 0.0
var _bw := true  # the black-and-white look


func _ready() -> void:
	_back.layer = -1
	add_child(_back)
	_sky.texture = load(DATA.LAYERS[0][0])
	_sky.centered = false
	_sky.position = DATA.LAYER_RECT.position
	_sky.scale = DATA.LAYER_RECT.size / _sky.texture.get_size()
	_back.add_child(_sky)
	# A real day sky: pale blue overhead, fading to a warm haze at the horizon.
	var day := GradientTexture2D.new()
	day.width = 4
	day.height = 256
	day.fill_from = Vector2(0.5, 0)
	day.fill_to = Vector2(0.5, 1)
	day.gradient = Gradient.new()
	day.gradient.set_color(0, Color(0.66, 0.78, 0.9))
	day.gradient.set_color(1, Color(0.96, 0.94, 0.86))
	_day_sky.texture = day
	_day_sky.centered = false
	_day_sky.scale = Vector2(1920.0 / 4.0, 640.0 / 256.0)
	_back.add_child(_day_sky)
	# Night: only dark blues, deep navy overhead to a slightly lighter blue at the horizon.
	var night := GradientTexture2D.new()
	night.width = 4
	night.height = 256
	night.fill_from = Vector2(0.5, 0)
	night.fill_to = Vector2(0.5, 1)
	night.gradient = Gradient.new()
	night.gradient.set_color(0, Color(0.02, 0.03, 0.09))
	night.gradient.set_color(1, Color(0.07, 0.10, 0.24))
	_night_sky.texture = night
	_night_sky.centered = false
	_night_sky.scale = Vector2(1920.0 / 4.0, 640.0 / 256.0)
	_back.add_child(_night_sky)
	_horizon.texture = _band_texture(Color.WHITE, false)
	_horizon.centered = false
	_horizon.scale = Vector2(1920.0 / 64.0, HORIZON / 256.0)
	_back.add_child(_horizon)
	# The Milky Way's glow: one soft band, faint like smudged pencil.
	_milky.texture = _band_texture(PAPER, true)
	_milky.scale = Vector2(2600.0 / 64.0, 260.0 / 256.0)
	_milky.position = Vector2(960, 40 + 960 * 0.28)
	_milky.rotation = atan(0.28)
	_back.add_child(_milky)
	_make_stars()
	_stars.draw.connect(_draw_stars)
	_back.add_child(_stars)
	add_child(_tint)
	for i in range(1, DATA.LAYERS.size()):
		var s := Sprite2D.new()
		s.texture = load(DATA.LAYERS[i][0])
		s.centered = false
		s.position = DATA.LAYER_RECT.position
		s.scale = DATA.LAYER_RECT.size / s.texture.get_size()
		add_child(s)
	for person in DATA.PEOPLE:
		var s := Sprite2D.new()
		s.texture = load(person[0])
		var h: float = DATA.HUMAN / person[1] * person[3]
		s.scale = Vector2.ONE * h / s.texture.get_height()
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)  # origin at the feet
		s.position = person[2]
		add_child(s)
	# Sunlight: lights every landscape layer the same amount (no shadows, nothing blocks it).
	_sun.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(_sun)
	# The brightest stars light the landscape edges near them a little.
	var glow := _glow_texture()
	var cover := []  # the landscape layers' images, to skip stars hidden behind them
	for i in range(1, DATA.LAYERS.size()):
		cover.append(load(DATA.LAYERS[i][0]).get_image())
	for star in _star_list:
		if star.kind == "bright" and not _hidden(star.pos, cover):
			var light := PointLight2D.new()
			light.texture = glow
			light.texture_scale = 0.9
			light.color = star.col
			light.set_meta("col", star.col)
			light.position = star.pos
			add_child(light)
			_lights.append(light)
	for light in _lights:
		light.color = Color.WHITE  # starts in black and white
	_build_ui()
	_set_time("Day", 0.0)
	if "--self-check" in OS.get_cmdline_user_args():
		var fails: Array[String] = []
		if _star_list.filter(func(s): return s.pos.y > HORIZON).size() > 0:
			fails.append("stars below the horizon")
		if _lights.size() < DIPPER.size():
			fails.append("only %d glowing stars" % _lights.size())
		_set_time("Night", 0.0)
		if _night != 1.0 or _lights[0].energy <= 0.0:
			fails.append("night not set")
		print("lighting self-check: ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
		get_tree().quit(0 if fails.is_empty() else 1)


## Whether a landscape layer covers screen point `p` (then a star there can't light anything).
func _hidden(p: Vector2, images: Array) -> bool:
	for img: Image in images:
		var uv := (p - DATA.LAYER_RECT.position) / DATA.LAYER_RECT.size
		var px := Vector2i(uv * Vector2(img.get_size()))
		if Rect2i(Vector2i.ZERO, img.get_size()).has_point(px) and img.get_pixelv(px).a > 0.5:
			return true
	return false


## A vertical gradient: fading in from the top (or both edges, `soft_both`) to `col`.
func _band_texture(col: Color, soft_both: bool) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 256
	tex.fill_from = Vector2(0.5, 0)
	tex.fill_to = Vector2(0.5, 1)
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color(col, 0))
	tex.gradient.set_color(1, Color(col, 0) if soft_both else col)
	if soft_both:
		tex.gradient.add_point(0.5, Color(col, 1))
	return tex


## A believable sky: faint stars everywhere, denser along a Milky Way band, a few
## bright ones, the Big Dipper, and fewer toward the horizon (haze).
func _make_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var temps := [Color(0.75, 0.82, 1.0), PAPER, PAPER, PAPER, Color(1.0, 0.92, 0.75), Color(1.0, 0.82, 0.68)]
	var made := 0
	while made < 420:
		var p := Vector2(rng.randf_range(-20, 1940), rng.randf_range(0, HORIZON))
		# The Milky Way: a soft band from the top left to the hills on the right.
		var band := absf((p.y - 40) - (p.x * 0.28)) / 120.0
		var keep := 0.35 + 0.65 * exp(-band * band)
		keep *= 1.0 - smoothstep(HORIZON - 200, HORIZON, p.y) * 0.8  # haze near the horizon
		if rng.randf() > keep:
			continue
		# Real skies have many faint stars and few bright ones.
		var b := pow(rng.randf(), 3.2)
		var kind := "dot" if b < 0.55 else "small"
		_star_list.append({"pos": p, "b": 0.25 + 0.75 * b, "r": 0.7 + 1.6 * b, "col": temps[rng.randi() % temps.size()],
			"phase": rng.randf() * TAU, "kind": kind})
		made += 1
	for p in DIPPER:
		_star_list.append({"pos": p, "b": 1.0, "r": 3.0, "col": PAPER, "phase": rng.randf() * TAU, "kind": "bright"})
	for p in [Vector2(760, 395), Vector2(1030, 330), Vector2(1250, 60)]:  # a few other bright ones, in open sky
		_star_list.append({"pos": p, "b": 1.0, "r": 2.8, "col": temps[rng.randi() % temps.size()], "phase": rng.randf() * TAU, "kind": "bright"})


func _draw_stars() -> void:
	for star in _star_list:
		# Twinkle: more near the horizon, where the air is thicker.
		var low: float = star.pos.y / HORIZON
		var twinkle: float = 1.0 - (0.15 + 0.35 * low) * (0.5 + 0.5 * sin(_clock * (2.0 + star.phase) + star.phase * 7.0))
		# Fainter stars come out later: at sunset only the brightest show.
		var a := clampf((_night - (1.0 - star.b)) * 2.5, 0.0, 1.0) * twinkle
		if a <= 0.01:
			continue
		var col := Color(star.col, a)
		var p: Vector2 = star.pos
		match star.kind:
			"dot":
				_stars.draw_circle(p, star.r, col)
			"small":  # a little ink cross
				_stars.draw_line(p - Vector2(star.r * 1.4, 0), p + Vector2(star.r * 1.4, 0), col, 1.2)
				_stars.draw_line(p - Vector2(0, star.r * 1.4), p + Vector2(0, star.r * 1.4), col, 1.2)
				_stars.draw_circle(p, star.r * 0.6, col)
			"bright":  # a sketched four-point sparkle with a soft halo
				_stars.draw_circle(p, 16.0, Color(star.col, 0.06 * a))
				_stars.draw_circle(p, 7.0, Color(star.col, 0.12 * a))
				var arm := 9.0 + 2.5 * sin(_clock * 3.0 + star.phase)
				for dir in [Vector2.RIGHT, Vector2.DOWN]:
					# Two slightly offset strokes, like a hand-drawn line.
					_stars.draw_line(p - dir * arm, p + dir * arm, col, 2.0)
					_stars.draw_line(p - dir * arm * 0.9 + dir.orthogonal() * 0.8, p + dir * arm * 0.85 + dir.orthogonal() * 0.8, Color(col, a * 0.6), 1.2)
				for dir in [Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]:
					_stars.draw_line(p - dir * arm * 0.4, p + dir * arm * 0.4, Color(col, a * 0.7), 1.2)
				_stars.draw_circle(p, star.r, col)


func _glow_texture() -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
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
	for t in TIMES:
		var b := _button(t)
		b.pressed.connect(_set_time.bind(t))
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


## Black and white: the brightness of `c` as a grey, never darker than DARKEST.
func _grey(c: Color) -> Color:
	var v := maxf(c.get_luminance(), DARKEST) if c != Color.WHITE else 1.0
	return Color(v, v, v)


func _toggle_look() -> void:
	_bw = not _bw
	for light in _lights:
		light.color = Color.WHITE if _bw else light.get_meta("col")
	_set_time(_time, 0.4)


func _set_time(t: String, seconds := 1.5) -> void:
	_time = t
	_status.text = t + ("  ·  black & white" if _bw else "  ·  colour")
	var to: Array = TIMES[t].duplicate()
	if _bw:
		to[0] = _grey(to[0])  # landscape: grey only
		to[5] = Color.WHITE  # sunlight: white
	if seconds <= 0.0:
		_tint.color = to[0]
		_sky.modulate = to[1]
		_horizon.modulate = to[3]
		_day_sky.modulate = Color(1, 1, 1, to[4])
		_night_sky.modulate = Color(1, 1, 1, 1.0 if t == "Night" else 0.0)
		_sun.color = to[5]
		_sun.energy = to[6]
		_night = to[2]
		_update_lights()
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_tint, "color", to[0], seconds)
	tw.tween_property(_sky, "modulate", to[1], seconds)
	tw.tween_property(_horizon, "modulate", to[3], seconds)
	tw.tween_property(_day_sky, "modulate", Color(1, 1, 1, to[4]), seconds)
	tw.tween_property(_night_sky, "modulate", Color(1, 1, 1, 1.0 if t == "Night" else 0.0), seconds)
	tw.tween_property(_sun, "color", to[5], seconds)
	tw.tween_property(_sun, "energy", to[6], seconds)
	tw.tween_property(self, "_night", to[2], seconds)


func _update_lights() -> void:
	for light in _lights:
		light.energy = 0.35 * _night
		light.enabled = _night > 0.05


func _process(delta: float) -> void:
	_clock += delta
	_milky.modulate = Color(0.55, 0.62, 0.85, 0.05 * _night)  # a faint blue haze, not a light band
	_update_lights()
	_stars.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _set_time("Day")
			KEY_2: _set_time("Sunset")
			KEY_3: _set_time("Night")
			KEY_C: _toggle_look()
