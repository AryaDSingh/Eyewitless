class_name CameraScreen
extends Control
## The camera (HUD camera button): Ruby's full-screen viewfinder over the
## scene. Zoom with - / + or the mouse wheel (x1 to x7); zoomed in, moving the
## mouse pans the view. The shutter (or a click on the scene) snaps the whole
## view (the brackets are decoration). The game remembers who's in it (the
## subject, for reactions); the caption is just the place and the time. Photos go to the notebook's Photos tab (GameState.photos, 9 at most).

signal closed

## Ruby's frame without its centre circle (camera_frame.png has it); the circle is its own
## piece (camera_reticle) that follows the aim, so what's under it gets the focus.
const FRAME := preload("res://art/ui/camera_frame_grid.png")
const RETICLE := preload("res://art/ui/camera_reticle.png")
const ZOOM_MIN := 1.0
const ZOOM_MAX := 7.0  # x7: the small dogs side by side need it (playtests); ruler relabelled x1-x7
const ZOOM_STEP := 1.0  # a + / - click; the wheel moves half that
## The zoom ruler in the frame art (fractions): where the ruler's two ends (x1 and x7) sit, and the marker's height.
const RULER_X1 := 0.363
const RULER_X3 := 0.636
const RULER_Y := 0.745
const THUMB_WIDTH := 480
const INK := Color(0.93, 0.93, 0.93)

## Set by main.gd: the layer the location is in (scaled and moved to zoom and pan).
var location_layer: Control
var location_getter: Callable  # returns the current Location

const ZOOM_BUTTON := 144.0
var zoom := 1.0
var _frame := TextureRect.new()
var _marker := Control.new()
var _shutter := TextureButton.new()
var _zoom_out := TextureButton.new()
var _zoom_in := TextureButton.new()
var _reticle := TextureRect.new()  # the aiming circle, at _aim_screen
var _pulse: Tween  # the + pulse on first opens
var _zoom_hint := TextureRect.new()  # "Zoom in!" tag, first time only
var _close := Button.new()
var _full_label := Label.new()
var _flash := ColorRect.new()
var _print: Control
var _snapping := false
var _aim := Vector2(-1, -1)  # tests: a fixed point to aim at instead of the mouse
## Where the player is aiming, on screen. The crosshair, until the view reaches
## a scene edge; then the aim keeps going towards the edge (things at the edge can be the subject).
var _aim_screen := Vector2.ZERO
var _held_target := Vector2(-1, -1)  # the last aim, kept while the mouse is on a button
## Focus brackets: corner marks around what the photo will count as its main
## subject (no name), so the player knows what they're photographing.
var _focus := Control.new()
var _focus_rect := Rect2()
const FOCUS_INK := Color(1, 1, 1, 0.9)


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A slight dim so Ruby's light-grey frame reads on bright scenes (not in the photo).
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.28)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_focus.draw.connect(_draw_focus)
	add_child(_focus)
	_frame.texture = FRAME
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_reticle.texture = RETICLE
	_reticle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reticle.stretch_mode = TextureRect.STRETCH_SCALE
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reticle)
	# The zoom marker: a small triangle above the ruler, slid along by the zoom.
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(func():
		_marker.draw_colored_polygon(PackedVector2Array([Vector2(-11, -10), Vector2(11, -10), Vector2(0, 8)]), INK))
	add_child(_marker)
	_full_label.text = "Notebook's full. I'll clear some photos at the office."
	_full_label.add_theme_font_size_override("font_size", 38)
	_full_label.add_theme_color_override("font_color", INK)
	# Readable on a bright scene too.
	_full_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
	_full_label.add_theme_constant_override("outline_size", 10)
	_full_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_full_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_full_label.offset_left = -600
	_full_label.offset_right = 600
	_full_label.offset_top = 40
	_full_label.offset_bottom = 100
	add_child(_full_label)
	# Bottom centre: - , shutter, + (Ruby's camera tray).
	var tray := HBoxContainer.new()
	tray.add_theme_constant_override("separation", 40)
	tray.alignment = BoxContainer.ALIGNMENT_CENTER
	tray.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tray.offset_left = -300
	tray.offset_right = 300
	tray.offset_top = -180
	tray.offset_bottom = -36
	add_child(tray)
	# Zoom buttons: bigger, and Ruby's red pen art (playtests didn't notice them).
	_setup_button(_zoom_out, "camera_zoom_out", Vector2(ZOOM_BUTTON, ZOOM_BUTTON), func(): set_zoom(zoom - ZOOM_STEP))
	_setup_button(_shutter, "camera_shutter", Vector2(124, 124), snap)
	_setup_button(_zoom_in, "camera_zoom_in", Vector2(ZOOM_BUTTON, ZOOM_BUTTON), func(): set_zoom(zoom + ZOOM_STEP))
	for button in [_zoom_out, _shutter, _zoom_in]:
		tray.add_child(button)
	# Ruby's "Zoom in! or scroll your mouse" tag above +, until the player first zooms.
	_zoom_hint.texture = load("res://art/ui/camera_zoom_message.png")
	_zoom_hint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zoom_hint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_zoom_hint.size = Vector2(300, 300 * 252.0 / 411.0)  # the art's own proportions (411x252)
	_zoom_hint.pivot_offset = _zoom_hint.size / 2
	_zoom_hint.rotation = -0.04
	_zoom_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_hint.hide()
	add_child(_zoom_hint)
	_zoom_in.item_rect_changed.connect(_place_zoom_hint)  # follows + once the tray lays out
	_close.theme_type_variation = &"CloseButton"
	_close.text = "Close ×"
	_close.position = Vector2(140, 24)
	_close.pressed.connect(func():
		if Audio.try_click(_close):  # its own cooldown: Close right after a photo still works
			close())
	add_child(_close)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)


func _place_zoom_hint() -> void:
	var r := _zoom_in.get_global_rect()
	_zoom_hint.global_position = Vector2(r.get_center().x - _zoom_hint.size.x * 0.62, r.position.y - _zoom_hint.size.y + 30)


func _setup_button(button: TextureButton, art: String, size: Vector2, action: Callable) -> void:
	button.texture_normal = load("res://art/ui/%s.png" % art)
	var pressed := "res://art/ui/%s_pressed.png" % art
	if ResourceLoader.exists(pressed):
		button.texture_pressed = load(pressed)
	var disabled := "res://art/ui/%s_disabled.png" % art
	if ResourceLoader.exists(disabled):
		button.texture_disabled = load(disabled)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = size
	button.pressed.connect(func():
		# Zoom has no cooldown (tap + twice); the shutter keeps the photo cooldown, per button.
		if button != _shutter or Audio.try_click(button):
			action.call())


func open() -> void:
	_held_target = Vector2(-1, -1)  # a fresh aim each time it opens
	zoom = 1.0
	_aim = Vector2(-1, -1)
	_print_hide()
	_refresh()
	# Until the player has zoomed once, + pulses twice each time the camera opens.
	_zoom_hint.visible = not GameState.has_flag("camera_zoomed")
	_place_zoom_hint()
	if not GameState.has_flag("camera_zoomed"):
		_zoom_in.pivot_offset = _zoom_in.size / 2
		if _pulse:
			_pulse.kill()  # reopened mid-pulse: start over, no two at once
		_zoom_in.scale = Vector2.ONE
		_pulse = _zoom_in.create_tween().set_loops(2)
		var pulse := _pulse
		pulse.tween_property(_zoom_in, "scale", Vector2.ONE * 1.15, 0.25).set_trans(Tween.TRANS_SINE).set_delay(0.4)
		pulse.tween_property(_zoom_in, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
	var location := location_getter.call() as Location if location_getter.is_valid() else null
	if location:
		location.set_ui_hidden(true)
	show()
	EventLog.log_event("camera_opened", {"location": GameState.current_location})


func close() -> void:
	if not visible or _snapping:  # mid-photo (one frame): the capture would show it again
		return
	hide()
	var location := location_getter.call() as Location if location_getter.is_valid() else null
	if location:
		location.set_ui_hidden(false)
	if location_layer:
		location_layer.scale = Vector2.ONE
		location_layer.position = Vector2.ZERO
	EventLog.log_event("camera_closed", {"photos": GameState.photos.size()})
	closed.emit()


func is_full() -> bool:
	return GameState.photos.size() >= GameState.PHOTO_SLOTS


func set_zoom(value: float) -> void:
	zoom = clampf(value, ZOOM_MIN, ZOOM_MAX)
	if zoom > ZOOM_MIN and not GameState.has_flag("camera_zoomed"):
		GameState.set_flag("camera_zoomed")  # found the zoom: no more pulsing + or hint
		_zoom_hint.hide()
	_refresh()


## Tests: aim the centre crosshair at this point of the scene (unzoomed screen coordinates).
func aim_at(point: Vector2) -> void:
	_aim = point


func _refresh() -> void:
	var full := is_full()
	_shutter.disabled = full
	_full_label.visible = full
	_zoom_out.disabled = zoom <= ZOOM_MIN
	_zoom_in.disabled = zoom >= ZOOM_MAX
	var screen := get_viewport_rect().size
	var t := (zoom - ZOOM_MIN) / (ZOOM_MAX - ZOOM_MIN)
	_marker.position = Vector2(lerpf(RULER_X1, RULER_X3, t) * screen.x, RULER_Y * screen.y)
	_marker.queue_redraw()


func _process(_delta: float) -> void:
	if not visible or location_layer == null:
		return
	# The scene point being aimed at: the mouse across the screen covers the whole
	# scene. The view centres on it, but never goes past the scene's edges; there,
	# the aim moves off the crosshair towards the edge instead.
	var screen := get_viewport_rect().size
	var target: Vector2 = _aim if _aim.x >= 0 		else (get_viewport().get_mouse_position() / screen).clamp(Vector2.ZERO, Vector2.ONE) * screen
	# Reaching for the zoom / shutter / Close buttons doesn't drag the view (or the subject) along.
	if _aim.x < 0 and get_viewport().gui_get_hovered_control() is BaseButton and _held_target.x >= 0:
		target = _held_target
	_held_target = target
	var half := screen / (2.0 * zoom)
	var centre := target.clamp(half, screen - half)
	location_layer.scale = Vector2(zoom, zoom)
	location_layer.position = screen / 2.0 - centre * zoom
	_aim_screen = screen / 2.0 + (target - centre) * zoom
	# The circle sits on the aim (frame art scaled to the screen, so the same scale).
	var art_scale := screen.x / FRAME.get_width()
	_reticle.size = RETICLE.get_size() * art_scale
	_reticle.position = _aim_screen - _reticle.size / 2
	var scored := _scored_subjects()
	_focus_rect = scored[0][2] if not scored.is_empty() else Rect2()
	_focus.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				set_zoom(zoom + ZOOM_STEP / 2)
			MOUSE_BUTTON_WHEEL_DOWN:
				set_zoom(zoom - ZOOM_STEP / 2)
			MOUSE_BUTTON_LEFT:
				if not is_full() and Audio.try_click(self):
					snap()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Takes the photo: the whole view, and who's in it.
func snap() -> void:
	if _snapping or is_full():
		return
	_snapping = true
	var subjects := _subjects()
	var texture := await _capture()
	var location := location_getter.call() as Location if location_getter.is_valid() else null
	var place: String = location.display_name if location else GameState.current_location
	var label := place  # the sun or moon beside it says when (Polaroid)
	var id := GameState.add_photo(texture, subjects, label, GameState.current_location, _shows(location, subjects))
	# Only the main subject (what you aimed at) counts, so one wide shot doesn't "photograph" everyone.
	if not subjects.is_empty():
		GameState.set_flag(("photo_%s_%s" % [GameState.current_location, subjects[0]]).to_lower())
	Audio.play_sfx("sfx_camera_shutter")
	_flash.color.a = 0.9
	_focus.modulate = Color(1, 0.85, 0.2)  # the brackets blink: that's what it counted
	create_tween().tween_property(_focus, "modulate", Color.WHITE, 0.6)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.35)
	_show_print(id, label)
	EventLog.log_event("photo_taken", {"location": GameState.current_location, "subjects": subjects, "zoom": zoom})
	_refresh()
	_snapping = false


## Who's in the photo: the people and animals at least half in view, nearest
## the aim first (the first is the main subject). Hidden from the
## player; reactions (showing photos) use it.
func _subjects() -> Array[String]:
	var found: Array[String] = []
	for entry in _scored_subjects():
		found.append(entry[1])
	return found


## [distance from the aim, name, on-screen rect] for everything at least half
## in view, nearest the aim first.
func _scored_subjects() -> Array:
	var location := location_getter.call() as Location if location_getter.is_valid() else null
	if location == null:
		return []
	var screen := get_viewport_rect().size
	var view := Rect2(Vector2.ZERO, screen)
	var aim := _aim_screen
	var scored := []
	for node in location.find_children("*", "Control", true, false):
		if not (node is Hotspot or node is Wanderer) or not (node as Control).is_visible_in_tree():
			continue
		if node is Hotspot and (node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE:  # scenery layers (the cracked glass)
			continue
		# Its corners through its real transform: a drawing flipped to face left (scale.x -1)
		# makes get_global_rect() report a rect shifted up and over.
		var xf := (node as Control).get_global_transform()
		# The drawing, not the whole box (transparent margins don't count).
		var local := (node as PlaceholderArt).get_drawn_rect()
		if node is Hotspot and not (node as Hotspot).hidden_by.is_empty():
			local = _visible_part(node as Hotspot)  # Felix: only what shows past the houses
			if not local.has_area():
				continue
		var box := Rect2(xf * local.position, Vector2.ZERO)
		for corner in [Vector2(local.end.x, local.position.y), local.end, Vector2(local.position.x, local.end.y)]:
			box = box.expand(xf * corner)
		var r := box
		# At least half in view, or the circle is on them (a close-up of a face still counts).
		if r.get_area() <= 0.0 or (r.intersection(view).get_area() < r.get_area() * 0.5 and not r.has_point(aim)):
			continue
		# Distance from the aim to the thing's box (0 when the aim is on it); ties go to the nearer middle.
		var d := Vector2(maxf(maxf(r.position.x - aim.x, aim.x - r.end.x), 0.0), maxf(maxf(r.position.y - aim.y, aim.y - r.end.y), 0.0)).length()
		scored.append([d + r.get_center().distance_to(aim) * 0.001, String(node.name), r])
	scored.sort_custom(func(x, y): return x[0] < y[0])
	return scored


## The part of a hotspot that isn't hidden behind its `hidden_by` layer (a coarse
## 10x10 sample of its clickable points), in its own coordinates.
func _visible_part(hotspot: Hotspot) -> Rect2:
	var seen := Rect2()
	var found := false
	for i in 10:
		for j in 10:
			var p := Vector2((i + 0.5) / 10.0 * hotspot.size.x, (j + 0.5) / 10.0 * hotspot.size.y)
			if hotspot._has_point(p):
				seen = seen.expand(p) if found else Rect2(p, Vector2.ZERO)
				found = true
	return seen.grow(hotspot.size.x / 20.0) if found else Rect2()


func _draw_focus() -> void:
	if not _focus_rect.has_area():
		return
	var r := _focus_rect.grow(10)
	var arm := minf(36.0, minf(r.size.x, r.size.y) / 3)
	for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if corner.x == r.position.x else -1.0
		var sy := 1.0 if corner.y == r.position.y else -1.0
		_focus.draw_polyline(PackedVector2Array([corner + Vector2(0, sy * arm), corner, corner + Vector2(sx * arm, 0)]), FOCUS_INK, 5.0, true)


## What a photo shows, for photo reactions: the tags (photo_as) of everything in it,
## the main subject's first. Everything counts (playtests: Pipi with another dog in
## the shot was "not my dog"); the reaction lists check the most specific thing first.
static func _shows(location: Location, subjects: Array[String]) -> Array[String]:
	var shows: Array[String] = []
	var regex := RegEx.create_from_string("([0-9]+|Day)$")
	for subject in subjects:
		var node := location.find_child(subject, true, false) if location else null
		var names: String = node.get("photo_as") if node and node.get("photo_as") else ""
		if names == "":
			names = regex.sub(regex.sub(subject, ""), "").to_lower()
		for name in names.split(",", false):
			if not shows.has(name.strip_edges()):
				shows.append(name.strip_edges())
	return shows


## The whole scene, without the viewfinder. null when nothing
## is drawn (headless tests); the photo then shows a placeholder.
func _capture() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null  # nothing is drawn, so frame_post_draw never comes
	visible = false
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	visible = true
	if image == null or image.is_empty():
		return null
	image.resize(THUMB_WIDTH, int(THUMB_WIDTH * float(image.get_height()) / image.get_width()), Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(image)


func _show_print(photo_id: String, label: String) -> void:
	_print_hide()
	_print = Control.new()
	_print.size = Vector2(260, 260 / Polaroid.ASPECT)
	_print.pivot_offset = _print.size / 2
	_print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var polaroid := Polaroid.new().setup(photo_id, label)
	polaroid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	polaroid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_print.add_child(polaroid)
	var screen := get_viewport_rect().size
	_print.position = screen - _print.size - Vector2(40, 40)
	_print.rotation_degrees = -4.0
	add_child(_print)
	var tween := create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(_print, "modulate:a", 0.0, 0.4)


func _print_hide() -> void:
	if _print:
		_print.queue_free()
		_print = null
