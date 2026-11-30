class_name MapScreen
extends Control
## The town map (Alex's street plan, art/map_bg). Every place has a taped name label next
## to its building; locked ones show ???. Click an unlocked place (label or
## building) to travel there. New places get a red pen circle until visited.

signal travel_requested(location_id: String)

## The poop trail's stops in order; each shows once its trail_<place> flag is set.
const TRAIL := ["park", "street", "bar", "plaza", "alex_house"]
const POOP := Color(0.45, 0.28, 0.1)
const FOOTPRINT := preload("res://art/ui/map_footprint.png")
const MARKER := preload("res://art/ui/map_poop_marker.png")

var _opened_at := 0.0
var _trail := Control.new()
var _trail_seen := 0  # stops already drawn; a new one grows in when the map opens
var _grow := 1.0  # 0..1 while the newest leg of the trail draws itself
var _time := 0.0
## Ruby's Poop GPS switch, under Close: shows or hides the poop trail (once there is one).
var gps := TextureButton.new()
const GPS_SCALE := 2.0
## At night the drawing gets a blue tint like the scenes (lighter, so it stays readable);
## the labels, Close and the GPS switch stay as they are.
const NIGHT_TINT := Color(0.62, 0.68, 0.88)
## Close-ups count as the place they're in, for "you are here".
const CLOSE_UPS := {"office_window": "office"}

@onready var _pins: Control = %Pins
@onready var _close_button: Button = %CloseButton
@onready var _title: Label = %Title


func _ready() -> void:
	hide()
	# The town's name on a strip of paper, taped over the map's top edge.
	var strip := StyleBoxFlat.new()
	strip.bg_color = MapPin.PAPER
	strip.border_color = MapPin.INK
	strip.set_border_width_all(4)
	_title.add_theme_stylebox_override("normal", strip)
	_title.add_theme_font_override("font", MapPin.NAME_FONT)
	_title.add_theme_color_override("font_color", MapPin.INK)
	Tape.stick(_title, 96, 40)
	Tape.stick(_close_button)
	_close_button.pressed.connect(close)
	gps.name = "PoopGps"
	gps.toggle_mode = true
	gps.button_pressed = true
	gps.texture_normal = preload("res://art/ui/poop_gps_off.png")
	gps.texture_pressed = preload("res://art/ui/poop_gps_on.png")
	gps.ignore_texture_size = true
	gps.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	gps.size = gps.texture_normal.get_size() * GPS_SCALE
	gps.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gps.toggled.connect(func(on: bool):
		_trail.visible = on
		Audio.play_sfx("sfx_light_switch")
		EventLog.log_event("poop_gps", {"on": on}))
	add_child(gps)
	for pin in get_pins():
		pin.pressed.connect(_on_pin_pressed.bind(pin))
	# Over the map drawing, under the labels.
	_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trail.draw.connect(_draw_trail)
	add_child(_trail)
	move_child(_trail, _pins.get_index())


func open() -> void:
	refresh()
	show()
	gps.visible = not trail_stops().is_empty()
	var close_rect := _close_button.get_global_rect()
	gps.global_position = Vector2(close_rect.end.x - gps.size.x, close_rect.end.y + 24)
	var stops := trail_stops()
	if stops.size() > _trail_seen and _trail_seen > 0:
		_grow = 0.0
		create_tween().tween_property(self, "_grow", 1.0, 0.9).set_ease(Tween.EASE_OUT)
	_trail_seen = stops.size()
	Audio.play_sfx("sfx_paper_unroll")
	_opened_at = EventLog.elapsed_seconds()
	EventLog.log_event("map_opened", {"location": GameState.current_location})


func close() -> void:
	if not visible:
		return
	hide()
	EventLog.log_event("map_closed", {"seconds": snappedf(EventLog.elapsed_seconds() - _opened_at, 0.1)})


func _process(delta: float) -> void:
	if visible and not trail_stops().is_empty():
		_time += delta
		_trail.queue_redraw()


## The places the poop trail has reached so far (Case 2).
func trail_stops() -> Array[String]:
	var stops: Array[String] = []
	for place in TRAIL:
		if GameState.has_flag("trail_" + place):
			stops.append(place)
	return stops


func _stop_point(place: String) -> Vector2:
	var pin := get_pin(place)
	return pin.building.get_center() if pin and pin.building.has_area() else Vector2.ZERO


## Paw prints along a slightly curved path between the stops, a poop at each, and
## the newest one pulsing (Ruby's Poop GPS art).
func _draw_trail() -> void:
	var stops := trail_stops()
	for n in range(1, stops.size()):
		var a := _stop_point(stops[n - 1])
		var b := _stop_point(stops[n])
		var mid := (a + b) / 2 + (b - a).orthogonal().normalized() * 40
		var steps := maxi(int(a.distance_to(b) / 26), 2)
		var shown := 1.0 if n < stops.size() - 1 else _grow
		for s in int(steps * shown) + 1:
			var t := float(s) / steps
			var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			var ahead := a.lerp(mid, t + 0.01).lerp(mid.lerp(b, t + 0.01), t + 0.01)
			var angle := (ahead - p).angle() + PI / 2  # the prints point the way it ran
			var side := (ahead - p).orthogonal().normalized() * (6.0 if s % 2 == 0 else -6.0)
			_trail.draw_set_transform(p + side, angle, Vector2.ONE * 0.5)
			_trail.draw_texture(FOOTPRINT, -FOOTPRINT.get_size() / 2)
			_trail.draw_set_transform(Vector2.ZERO)
	for n in stops.size():
		var last := n == stops.size() - 1
		if last and _grow < 1.0:
			continue
		var p := _stop_point(stops[n])
		var s := 1.6
		if last:
			s += 0.25 * sin(_time * 4.0)
			_trail.draw_arc(p, 30 + 6 * sin(_time * 4.0), 0, TAU, 32, Color(POOP, 0.6), 3)
		var marker := MARKER.get_size() * s * 0.7
		_trail.draw_texture_rect(MARKER, Rect2(p - marker / 2, marker), false)


func get_pins() -> Array[MapPin]:
	var result: Array[MapPin] = []
	for child in _pins.get_children():
		if child is MapPin:
			result.append(child)
	return result


func get_pin(location_id: String) -> MapPin:
	for pin in get_pins():
		if pin.location_id == location_id:
			return pin
	return null


func refresh() -> void:
	var background := get_node_or_null(^"Background") as CanvasItem
	if background:
		background.modulate = NIGHT_TINT if GameState.is_night else Color.WHITE
	var here_id: String = CLOSE_UPS.get(GameState.current_location, GameState.current_location)
	for pin in get_pins():
		var id := pin.location_id
		if not GameState.is_location_unlocked(id):
			pin.set_look("locked")
			pin.set_residents([])
			continue
		var new_place := id not in GameState.visited_locations
		pin.set_look("goto" if new_place else "unlocked", id == here_id)
		pin.set_residents(_residents_at(id))


## Portraits of met characters who are found at this place (the "location"
## field in characters.json).
func _residents_at(location_id: String) -> Array:
	var portraits := []
	for id in GameState.met_characters:
		var character := GameState.get_character(id)
		if character.get("location", "") == location_id:
			portraits.append(character.get("portrait", ""))
	return portraits


func _on_pin_pressed(pin: MapPin) -> void:
	if not Audio.try_click(self):
		return
	close()
	travel_requested.emit(pin.location_id)
