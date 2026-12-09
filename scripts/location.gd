class_name Location
extends Control
## A place in Muddleford (park, bar, plaza...). Holds a background and the
## Hotspots the player can click. Each location is its own scene in
## scenes/locations/, so artists can move things around in the editor.

signal hotspot_clicked(hotspot: Hotspot)

## Must match the id used by the map pins and `~ goto` / `~ unlock`.
@export var location_id := ""
@export var display_name := ""
## Story knot that plays every time the player arrives here (optional).
@export var on_enter_knot := ""
## Music track here (audio/<id>). Empty keeps whatever is already playing.
@export var music := ""
## Background loop here, e.g. birds or a crowd. Empty means silence.
@export var ambience := ""
## Play the music as if through a wall.
@export var muffle_music := false
## Close-ups (e.g. looking out the office window): a "Leave" tab at the
## bottom plays this knot, which should `~ goto` somewhere. Shown only when no
## dialogue is playing. Empty = no tab.
@export var step_back_knot := ""
## The tab's words, and what hovering it says (e.g. the street: "Back to office ↓").
@export var step_back_text := "Leave ↓"
@export var step_back_tooltip := ""
## Map travel from here plays step_back_knot too (close-ups go back the way they
## came). Off for a tab that's just a shortcut (the street's office tab).
@export var step_back_on_travel := true
## Only show the tab once this flag is set (the office's "To the street" tab waits
## until you've seen Arya). Empty = always.
@export var step_back_if_flag := ""
## Draw people and animals back to front by their feet (each refresh): the park.
@export var sort_by_feet := false
## The night tint (multiplied over the scene). Light scenes (the flower shop) need a darker
## one, or the paper-white turns a bright pool-water blue.
@export var night_tint := Color(0.45, 0.5, 0.75)
## At night everyone here is gone (Case 2 night wandering), except Hotspots with
## metadata at_night = true. Those with night_only = true only show at night.
@export var empty_at_night := false
## The background loop at night (Case 2), instead of `ambience`. Empty = the same.
@export var ambience_night := ""

## Parallax: a child with metadata "parallax" drifts sideways against the mouse,
## up to that many pixels at the screen edges (0 or none = still). Far layers
## get small numbers, near ones big. Background layers need that much extra
## width past the screen edges.
const PARALLAX_EASE := 5.0

var _drift := 0.0  # -1..1, eased towards the mouse
var _step_back: Button


func _ready() -> void:
	if step_back_knot != "":
		_step_back = Button.new()
		_step_back.theme_type_variation = &"CloseButton"
		_step_back.text = step_back_text
		_step_back.tooltip_text = step_back_tooltip
		_step_back.rotation = -0.02
		# Bottom centre. It only shows when no dialogue is playing, so the dialogue box is never there.
		_step_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_step_back.offset_top = -96.0
		_step_back.offset_bottom = -28.0
		_step_back.offset_left = -120.0
		_step_back.offset_right = 120.0
		_step_back.grow_horizontal = Control.GROW_DIRECTION_BOTH  # longer words stay centred
		_step_back.pressed.connect(step_back)
		add_child(_step_back)
		Tape.stick(_step_back)
	for hotspot in get_hotspots():
		hotspot.clicked.connect(func(clicked: Hotspot): hotspot_clicked.emit(clicked))
	GameState.changed.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	if _step_back:
		_step_back.visible = not Story.is_running and not _ui_hidden and _step_back_allowed()
	var width := get_viewport_rect().size.x
	var target := clampf(1.0 - 2.0 * get_viewport().get_mouse_position().x / width, -1.0, 1.0)
	var eased := lerpf(_drift, target, minf(1.0, delta * PARALLAX_EASE))
	var step := eased - _drift
	_drift = eased
	if is_zero_approx(step):
		return
	# Moves by the change only, so layout or other code can still place things.
	for child in get_children():
		if child.has_meta("parallax"):
			child.position.x += step * float(child.get_meta("parallax"))


func _step_back_allowed() -> bool:
	return step_back_if_flag == "" or GameState.has_flag(step_back_if_flag)


## Leaves a close-up (the Step back tab, or Esc). Returns false if there's no tab or it's hidden.
func step_back() -> bool:
	if _step_back == null or Story.is_running or not _step_back_allowed():
		return false
	if not Audio.try_click(self):
		return true
	EventLog.log_event("step_back", {"location": location_id})
	Story.run(step_back_knot)
	return true


## One wiggle of the tab, once the story playing now is done (the tab hides
## during dialogue): `~ blink step_back`, so players see where it is.
func nudge_step_back() -> void:
	if _step_back == null:
		return
	while Story.is_running:
		await Story.finished
	await get_tree().process_frame
	if not is_instance_valid(_step_back) or not _step_back.visible:
		return
	_step_back.pivot_offset = _step_back.size / 2
	var tween := create_tween()
	for angle in [0.06, -0.08, 0.05, -0.02]:
		tween.tween_property(_step_back, "rotation", angle, 0.08)
	tween.tween_property(_step_back, "scale", Vector2(1.1, 1.1), 0.12)
	tween.tween_property(_step_back, "scale", Vector2.ONE, 0.2)


## The camera hides the scene's UI (the Step back tab, speech bubbles) while it's open, so it's never in a photo.
var _ui_hidden := false


func set_ui_hidden(hidden: bool) -> void:
	_ui_hidden = hidden
	if _step_back:
		_step_back.visible = not Story.is_running and not hidden and _step_back_allowed()
	for node in find_children("*", "PanelContainer", true, false):
		if node.has_meta("speech_bubble"):
			node.visible = not hidden


func get_hotspots() -> Array[Hotspot]:
	var result: Array[Hotspot] = []
	for node in find_children("*", "", true, false):
		if node is Hotspot:
			result.append(node)
	return result


func get_hotspot(hotspot_name: String) -> Hotspot:
	return find_child(hotspot_name, true, false) as Hotspot


func refresh() -> void:
	# shortcut: night is a flat blue tint on the whole location; swap for real lighting (prototypes/lighting) later.
	var tint := night_tint if GameState.is_night else Color.WHITE
	for child in get_children():
		if child is CanvasItem and child != _step_back:  # the Step back tab is UI, not part of the scene
			child.modulate = Color(tint, child.modulate.a)  # keeps a fade going (dust puffs)
	for hotspot in get_hotspots():
		hotspot.refresh_visibility()
		if hotspot.get_meta("night_only", false) and not GameState.is_night:
			hotspot.visible = false
		elif empty_at_night and GameState.is_night and not hotspot.get_meta("at_night", false):
			hotspot.visible = false
	if sort_by_feet:
		_sort_by_feet()


## People and animals drawn back to front by where their feet are (the park's two
## layouts put people in different rows). Only this location's own Hotspots move,
## among the places they already take in the tree (so keep a scene's Hotspots together,
## after its background layers: anything else between them would be shuffled too).
func _sort_by_feet() -> void:
	# Not those placed behind a layer on purpose (hidden_by, e.g. Diego behind the tree).
	var movers: Array = get_children().filter(func(c): return c is Hotspot and (c as Hotspot).hidden_by.is_empty())
	var slots: Array = movers.map(func(c): return c.get_index())
	slots.sort()
	movers.sort_custom(func(a, b):
		# metadata/feet_bias: drawn as if its feet were that much lower (a cat on Regina's lead).
		var fa: float = a.position.y + a.size.y + float(a.get_meta("feet_bias", 0.0))
		var fb: float = b.position.y + b.size.y + float(b.get_meta("feet_bias", 0.0))
		# Same feet: keep the scene's own order (a click area stays above its drawing).
		return fa < fb if not is_equal_approx(fa, fb) else a.get_index() < b.get_index())
	for i in movers.size():
		move_child(movers[i], slots[i])
