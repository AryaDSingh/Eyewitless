class_name LitWindow
extends Control
## A lit window with someone in it (Case 2: Tom on the street). Draws the
## lamplight behind its children and a soft glow around the frame. When
## `close_flag` is set while they're at the window, a blind slides down over
## them and the light goes out. Already set on arrival = blind shut, light off.
##
## Children (street.tscn): the person (a Hotspot over the glass), the frame
## bars (drawn over them, so they're behind the glass), then the blinds hotspot.
## Night tints the whole location blue (location.gd); the light and the person
## undo it, so the window reads as lit.

## Set by the story when they pull the blind (tom_window sets saw_tom, waits,
## then tom_blinds, which hides the person once the blind has covered them).
@export var close_flag := "saw_tom"
## Already shut, no animation (e.g. by morning, even if Tom was never clicked).
@export var shut_flag := "tom_blinds"
## The glass, inside this node's box (light, blind and person fill it).
@export var glass := Rect2(14, 13, 143, 152)
@export var light_color := Color(1.0, 0.96, 0.82)
## How far the glow spreads past the frame, in pixels.
@export var glow := 26.0
@export var blind_time := 0.6
@export var slat_count := 9
## The person in the window (un-tinted while lit).
@export var person: NodePath = ^"TomWindow"
## Drawn blind used only until street_window_blinds.png exists (then the
## blinds hotspot draws that instead).
const BLIND_ART := "street_window_blinds"
const BLIND := Color(0.86, 0.85, 0.8)
const INK := Color(0.08, 0.08, 0.08)

var _light := 1.0  # 1 = on, 0 = off
var _blind := 0.0  # 0 = open, 1 = shut
var _blind_view := Control.new()
var _closing := false
var _has_blind_art := false  # street_window_blinds.png drawn? (looked up once)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind_view.position = glass.position
	_blind_view.size = glass.size
	_blind_view.draw.connect(_draw_blind)
	add_child(_blind_view)
	var frame := get_node_or_null(^"Frame")
	if frame:
		move_child(_blind_view, frame.get_index())  # the blind is behind the glass too
	if GameState.has_flag(close_flag) or GameState.has_flag(shut_flag):
		_light = 0.0
		_blind = 1.0
	_has_blind_art = PlaceholderArt.find_texture(BLIND_ART) != null
	GameState.changed.connect(_on_changed)


func _on_changed() -> void:
	if _closing or _blind >= 1.0 or not (GameState.has_flag(close_flag) or GameState.has_flag(shut_flag)):
		return
	_closing = true
	set_process(true)
	var tween := create_tween()
	tween.tween_property(self, "_blind", 1.0, blind_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "_light", 0.0, 0.35)


func _process(_delta: float) -> void:
	# Undo the night tint on what the lamp lights (modulate can go above 1).
	var lift := Color(1 / maxf(modulate.r, 0.01), 1 / maxf(modulate.g, 0.01), 1 / maxf(modulate.b, 0.01))
	var lit := Color.WHITE.lerp(lift, _light)
	var who := get_node_or_null(person) as CanvasItem
	if who:
		who.self_modulate = lit
	_blind_view.self_modulate = lit
	queue_redraw()
	_blind_view.queue_redraw()
	if _light <= 0.0 and _blind >= 1.0:
		set_process(false)  # dark and shut: nothing moves any more


func _draw() -> void:
	if _light <= 0.0:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var flicker := 1.0 + 0.03 * sin(t * 7.3) + 0.02 * sin(t * 13.1)
	var c := light_color
	c = Color(c.r / maxf(modulate.r, 0.01), c.g / maxf(modulate.g, 0.01), c.b / maxf(modulate.b, 0.01))
	# Glow: soft rings past the frame, fading out.
	var rings := 16
	for i in rings:
		var grow := glow * float(rings - i) / rings
		draw_rect(glass.grow(grow), Color(c, 0.028 * _light * flicker))
	draw_rect(glass, Color(c, 0.92 * _light * clampf(flicker, 0, 1)))


func _draw_blind() -> void:
	if _blind <= 0.0 or (_has_blind_art and _blind >= 1.0):
		return
	var w := glass.size.x
	var h := glass.size.y * _blind
	_blind_view.draw_rect(Rect2(0, 0, w, h), BLIND)
	var gap := glass.size.y / slat_count
	var y := gap
	while y < h - 2:
		_blind_view.draw_line(Vector2(0, y), Vector2(w, y), Color(INK, 0.55), 2.0)
		y += gap
	_blind_view.draw_line(Vector2(0, h), Vector2(w, h), INK, 4.0)  # the bottom rail
