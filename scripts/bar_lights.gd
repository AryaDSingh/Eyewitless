class_name BarLights
extends Node2D
## The bar's own lighting (from prototypes/lighting/bar_lights.gd, "Last orders",
## white light): the room is dimmed to grey and each pendant lamp throws a cone
## of white light down onto the counter, stools and Felix. The second lamp's bulb
## is going, so it flickers. Click a lamp to switch it off or on; fiddle with
## them too much and the bartender says something.
##
## Goes last in the bar scene. The bar drifts with the mouse (parallax), each
## layer by its own amount, so each lamp has one cone per layer depth, lighting
## only that layer (light mask) and drifting with it, as in the prototype.
## The room is dimmed with self_modulate on the scene's layers (not a
## CanvasModulate, which would also dim the HUD and the dialogue box).

## Bulb positions of the pendant lamps (screen px, bar not drifted); the last is half off screen.
const LAMPS := [Vector2(432, 222), Vector2(895, 208), Vector2(1356, 198), Vector2(1920, 196)]
## The lamps are drawn on the counter layer, so they drift with it.
const LAMP_DEPTH := 32.0
const FLICKER_LAMP := 1
## Last orders in black and white: the room grey (never darker than this, so the
## ink lines stay readable), lit by white lamps.
const ROOM_GREY := 0.36
const STRENGTH := 1.5
## Clicks on the lamps (over the whole game) before the bartender reacts, and what they say.
const REACTIONS := {6: "Oi! Leave the lights alone!", 12: "That's going on your tab, Detective."}
const LAST_REACTION := "*stares*"

var _location: Location
var _depths: Array[float] = []
var _lamps: Array[Dictionary] = []  # {cones, bulb, on, pos, switch}
var _clock := 0.0
## The light cone (made once with the same maths as the prototype, saved as a
## PNG so the web build doesn't freeze drawing it pixel by pixel).
const CONE := preload("res://art/ui/bar_light_cone.png")


func _ready() -> void:
	_location = get_parent() as Location
	_setup.call_deferred()  # after the rest of the scene is ready


func _setup() -> void:
	var grey := Color(ROOM_GREY, ROOM_GREY, ROOM_GREY)
	for child in _location.get_children():
		if child == self or not child is CanvasItem:
			continue
		var depth := float(child.get_meta("parallax", 0.0))
		if depth not in _depths:
			_depths.append(depth)
		child.light_mask = 1 << (_depths.find(depth) + 1)
		child.self_modulate = grey
	var cone := CONE
	var glow := _glow_texture(128)
	for i in LAMPS.size():
		var p: Vector2 = LAMPS[i]
		var cones := []
		for d in _depths.size():
			var light := PointLight2D.new()
			light.texture = cone
			light.texture_scale = 1.7
			light.offset = Vector2(0, 256 * light.texture_scale)  # the cone's tip at the bulb
			light.position = p
			light.range_item_cull_mask = 1 << (d + 1)
			add_child(light)
			cones.append(light)
		var bulb := PointLight2D.new()
		bulb.range_item_cull_mask = 1 << (_depths.find(LAMP_DEPTH) + 1)  # lights the lamp shade itself
		bulb.texture = glow
		bulb.texture_scale = 1.3
		bulb.position = p
		add_child(bulb)
		# An invisible click area over the shade, on top of the mirror and bartender.
		var switch := Control.new()
		switch.name = "Lamp%d" % (i + 1)
		switch.size = Vector2(160, 170)
		switch.mouse_filter = Control.MOUSE_FILTER_STOP
		switch.mouse_default_cursor_shape = Control.CURSOR_HELP
		switch.gui_input.connect(_on_switch_input.bind(i))
		_location.add_child(switch)
		_lamps.append({"cones": cones, "bulb": bulb, "on": true, "pos": p, "switch": switch})
	_process(0.0)


func _on_switch_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Story.ui and Story.ui.get("poop_mode"):
			return  # poop mode is for people and animals, not lamps
		if Audio.try_click(_lamps[i].switch):
			toggle(i)


## Switches lamp `i` off or on (not while someone's talking).
func toggle(i: int) -> void:
	if Story.is_running:
		return
	_lamps[i].on = not _lamps[i].on
	Audio.play_sfx("sfx_light_switch")
	var clicks: int = GameState.counters.get("bar_lamp_clicks", 0) + 1
	GameState.counters["bar_lamp_clicks"] = clicks
	EventLog.log_event("bar_lamp", {"lamp": i, "on": _lamps[i].on, "clicks": clicks})
	var line: String = REACTIONS.get(clicks, LAST_REACTION if clicks > REACTIONS.keys().max() else "")
	if line != "":
		var bartender := _visible_bartender()
		if bartender:
			bartender.say(line)


func is_on(i: int) -> bool:
	return _lamps[i].on


func _visible_bartender() -> Hotspot:
	for name in ["BartenderDay", "Bartender"]:
		var hotspot := _location.get_hotspot(name)
		if hotspot and hotspot.visible:
			return hotspot
	return null


func _process(delta: float) -> void:
	_clock += delta
	var drift: float = _location._drift if _location else 0.0
	for i in _lamps.size():
		var lamp: Dictionary = _lamps[i]
		var energy := STRENGTH if lamp.on else 0.0
		if i == FLICKER_LAMP and lamp.on:
			var buzz := sin(_clock * 31.0) * sin(_clock * 7.3) + sin(_clock * 1.7)
			if buzz > 1.2:
				energy *= 0.25
		for d in _depths.size():
			var cone: PointLight2D = lamp.cones[d]
			cone.energy = energy
			cone.enabled = energy > 0.01
			# Behind the lamps the cone stays on the lamp; in front it drifts with that layer.
			cone.position.x = lamp.pos.x + drift * maxf(_depths[d], LAMP_DEPTH)
		lamp.bulb.position.x = lamp.pos.x + drift * LAMP_DEPTH
		lamp.bulb.energy = energy * 0.9
		lamp.bulb.enabled = energy > 0.01
		lamp.switch.position = Vector2(lamp.pos.x + drift * LAMP_DEPTH - 80, lamp.pos.y - 130)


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
