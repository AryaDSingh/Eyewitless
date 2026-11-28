extends Control
## "Find the target in a crowd" playtest: Jason shows someone on a polaroid,
## the player clicks them in a crowd (plaza birds, park people).
## Finds run back to back until the facilitator ends the session (F10), then
## the player rates it. Everything goes to EventLog. Scenes, sizes and lines
## live in find_target_data.gd. Run with F6; see README.md.

const DATA := preload("res://prototypes/find_target/find_target_data.gd")
const ART := "res://prototypes/find_target/art/"
const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)
const SELECT := Color(0.2, 0.45, 0.85)
const SCREEN := Rect2(0, 0, 1920, 1080)
const HORIZON := 432.0  # plaza placeholder: top 40% is the wall, the rest is ground
# Jason's corner (plus the Ask Jason button) and the card: nobody stands there.
# The bubbles may cover people: they only show for a few seconds.
const JASON_ZONE := Rect2(0, 820, 250, 260)
const ASK_ZONE := Rect2(226, 990, 190, 90)  # the Ask Jason button (it can be switched on mid-find)
# Jason's bubble at its biggest (three lines): the target never stands under it,
# or the 60 s wiggle and the reveal could play behind the bubble.
const BUBBLE_ZONE := Rect2(70, 590, 680, 290)
const CARD_ZONE := Rect2(1540, 0, 380, 420)
const CARD_RECT := Rect2(1560, 24, 320, 374)
const WRONG_LINES := ["Nah, that's me cousin Dave.", "Not 'im, guv. 'E owes me a crumb."]
const FOUND_LINES := ["Lovely jubbly!", "Told ya, sharp as a tack you are."]
const HINT_EVERY := {"slow": 45.0, "normal": 30.0, "fast": 15.0}

# Tuning (F10). Static so it survives "Next player" reloading the scene.
static var scene := "plaza"
static var layout := "samantha"  # park only: "samantha" (her story composition) or "crowded"
static var crowd := {"plaza": 90, "park": 40}
static var lookalikes := {"plaza": 8, "park": 3}
static var zoom := 1.0
static var reference := "clean"
static var time_limit := 90  # seconds; 0 = off
static var guesses := 3  # 0 = unlimited
static var wrong_pause := 1.5
static var hints := "normal"

var _bg := Control.new()
var _far_shadows := Control.new()  # shadows of the hill people
var _far := Control.new()  # park: people on the hills, sorted by feet y
var _near := Control.new()  # park: background layers in front of the hills (field, lake)
var _mid_shadows := Control.new()  # shadows of the middle-band people
var _mid := Control.new()  # park: people on the field between the hills and the path, sorted by feet y
var _front := Control.new()  # park: background layers in front of the middle band (bushes, tree)
var _shadows := Control.new()  # ground shadows, under the whole crowd
var _crowd := Control.new()  # people and the scene's front layers, sorted by feet y
var _hills: TextureRect  # the layer hill people stand on
var _field: TextureRect  # the layer middle-band people stand on
var _hill_tops := {}  # int x -> y of the hills layer's top edge
var _photo := TextureRect.new()
var _jason := TextureRect.new()
var _bubble := PanelContainer.new()
var _line := Label.new()
var _counter := Label.new()
var _ask: Button
var _tuning := PanelContainer.new()
var _spins := {}  # "crowd"/"lookalikes" -> SpinBox, refreshed when the scene changes
var _start: Control
var _person_bubble: Control
var _target: TextureRect
var _scene_now := "plaza"  # the scene of the find on screen; `scene` applies from the next find
var _running := false  # between Start and End session
var _active := false  # a find is waiting for the right click
var _n := 0
var _found := 0
var _revealed := 0
var _skipped := 0
var _player := ""
var _wrong := 0
var _elapsed := 0.0
var _hints := 0  # hint levels shown this find (1 = feature line, 2 = wiggle)
var _locked_until := 0.0  # clicks ignored until then (anti-spam / between finds)
var _say_id := 0
var _wiggle: Tween
var _images := {}  # Texture2D -> Image, for alpha hit-testing


func _ready() -> void:
	EventLog.tag = "FindTarget"
	_bg.mouse_filter = MOUSE_FILTER_IGNORE
	_bg.draw.connect(func():
		if _scene_now == "plaza":
			_bg.draw_rect(Rect2(0, 0, 1920, HORIZON), Color(0.85, 0.82, 0.74))
			_bg.draw_rect(Rect2(0, HORIZON, 1920, 1080 - HORIZON), Color(0.76, 0.73, 0.66))
			_bg.draw_line(Vector2(0, HORIZON), Vector2(1920, HORIZON), Color(0.2, 0.2, 0.2), 3))
	add_child(_bg)
	_far_shadows.draw.connect(func(): _draw_shadows(_far_shadows, _far.get_children(), 0.6))
	_mid_shadows.draw.connect(func(): _draw_shadows(_mid_shadows, _mid.get_children(), 0.8))
	_shadows.draw.connect(func():
		_draw_shadows(_shadows, _crowd.get_children().filter(func(n): return not n.has_meta("front") and not n.has_meta("climb")), 1.0))
	for layer in [_far_shadows, _far, _near, _mid_shadows, _mid, _front, _shadows, _crowd]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(layer)
	_build_card()
	_jason.texture = preload("res://art/companion_pigeon.png")
	_jason.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_jason.flip_h = true  # face the crowd
	_jason.size = Vector2(199, 224)
	_jason.position = Vector2(24, 1080 - 232)
	_jason.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_jason)
	_ask = _button("Ask Jason")
	_ask.position = Vector2(236, 1000)
	_ask.pressed.connect(func():
		if _active and _hints < 2:
			_hint(true))
	_ask.hide()
	add_child(_ask)
	_bubble.add_theme_stylebox_override("panel", Hotspot._bubble_style("left"))
	_bubble.mouse_filter = MOUSE_FILTER_IGNORE
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_color_override("font_color", INK)
	_bubble.add_child(_line)
	add_child(_bubble)
	_bubble.hide()
	_counter.position = Vector2(28, 16)
	_ink(_counter, 52)
	add_child(_counter)
	_build_start()
	_build_tuning()
	EventLog.log_event("find_target_started")
	if "--self-check" in OS.get_cmdline_user_args():
		var fails := self_check()
		print("find_target self-check: ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
		get_tree().quit(0 if fails.is_empty() else 1)


func _build_card() -> void:
	var card := TextureRect.new()
	card.texture = Polaroid.FRAME
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.position = CARD_RECT.position
	card.size = CARD_RECT.size
	card.pivot_offset = card.size / 2
	card.rotation_degrees = 3
	card.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(card)
	Tape.stick(card, 90, 26)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.position = Polaroid.PHOTO_AREA.position * card.size + Vector2(10, 10)
	_photo.size = Polaroid.PHOTO_AREA.size * card.size - Vector2(20, 20)
	card.add_child(_photo)
	var caption := Label.new()
	caption.text = "Find this one!"
	_ink(caption, 44)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(0, Polaroid.PHOTO_AREA.end.y * card.size.y)
	caption.size = Vector2(card.size.x, card.size.y * (0.93 - Polaroid.PHOTO_AREA.end.y))
	card.add_child(caption)

# --- Test flow -----------------------------------------------------------

func settings() -> Dictionary:
	return {"scene": scene, "layout": layout, "crowd": crowd[scene], "zoom": zoom, "lookalikes": lookalikes[scene],
		"reference": reference, "time_limit_s": time_limit, "guesses": guesses,
		"wrong_pause_s": wrong_pause, "hints": hints}


func start_test(player: String) -> void:
	_player = player
	EventLog.log_event("test_start", {"player": player, "settings": settings()})
	_start.queue_free()
	_running = true
	_new_find()


func _new_find() -> void:
	if _wiggle:
		_wiggle.kill()
	_clear_person_bubble()
	var kind := build_crowd(scene)
	_n += 1
	_wrong = 0
	_elapsed = 0.0
	_hints = 0
	_active = true
	_counter.text = "Found: %d" % _found
	var kind_ref: String = DATA.REFERENCES.get(kind, "")
	_photo.texture = _reference(load(kind_ref) if kind_ref else _target.texture)
	_photo.flip_h = _target.flip_h  # the card shows them facing the way they stand
	_ask.visible = hints == "button"
	_ask.disabled = false
	var data := settings()
	data.merge({"n": _n, "target": kind, "target_band": _target.get_meta("band"),
		"target_px": roundi(_target.size.y)})
	EventLog.log_event("find_start", data)
	_say(DATA.SCENES[scene].intro)
	_locked_until = _now() + 0.3


## Fills `_bg` and `_crowd` for scene `sc`; returns the target's kind name.
func build_crowd(sc: String) -> String:
	for node in _crowd.get_children() + _bg.get_children() + _far.get_children() + _near.get_children() \
			+ _mid.get_children() + _front.get_children():
		node.free()
	_scene_now = sc
	_bg.queue_redraw()
	var s: Dictionary = DATA.SCENES[sc]
	# The location's parallax layers, stacked still; bg_near goes in front of the hill people,
	# bg_front also in front of the middle band.
	for pair in [[_bg, s.get("bg", [])], [_near, s.get("bg_near", [])], [_front, s.get("bg_front", [])]]:
		for layer in pair[1]:
			var rect := TextureRect.new()
			rect.texture = load("res://art/%s.png" % layer)
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.position = Vector2(-40, 0)  # 2048x1024 art covering 1920x1080, as the location scenes do
			rect.size = Vector2(2160, 1080)
			rect.mouse_filter = MOUSE_FILTER_IGNORE
			if pair[0] != _bg:
				rect.set_meta("front", true)
			pair[0].add_child(rect)
	_hills = _bg.get_child(-1) if s.has("bands") else null
	_field = _near.get_child(0) if s.has("bands") else null
	for pair in s.get("front", []):  # layers that stand in front of people further back
		var rect := TextureRect.new()
		rect.texture = _tex(pair[0])
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.position = Vector2(-40, 0)
		rect.size = Vector2(2160, 1080)
		rect.mouse_filter = MOUSE_FILTER_IGNORE
		rect.set_meta("front", true)
		rect.set_meta("feet_y", pair[1])
		_crowd.add_child(rect)
	if s.has("story") and layout == "samantha":
		s = s.duplicate(true)
		s.merge(s.story, true)
		_build_story(s)
	else:
		_target = _place(s.targets.pick_random(), null, s, _band(s.get("target_band_share", {})))
		var looks: Array = s.lookalikes.filter(func(k): return _name(k) != _target.get_meta("kind"))
		if sc == "plaza":
			looks.shuffle()  # pigeons: any order; people lists keep their order (hardest last)
		for i in lookalikes[sc]:
			_place(looks[i % looks.size()], _target, s, _band(s.get("band_share", {})))
		while _people().size() < crowd[sc]:
			var band := _band(s.get("band_share", {}))
			var pool: Array = s.animals if band != "hills" and randf() < s.get("animal_share", 0.0) else s.fillers
			_place(pool.pick_random(), _target, s, band)
	var kind: String = _target.get_meta("kind")
	# Lower feet draw in front, front layers included.
	for layer: Control in [_crowd, _mid, _far]:
		var all := layer.get_children()
		all.sort_custom(func(a, b): return a.get_meta("feet_y") < b.get_meta("feet_y"))
		for i in all.size():
			layer.move_child(all[i], i)
	var people := _people()
	assert(people.filter(func(b): return b.get_meta("kind") == kind).size() == 1)
	return kind


## Samantha's layout: the climber on the trunk, then the target, then every other
## drawing once (crowd size and lookalikes don't apply), then a few animals, two
## of them on the dog walker's leashes.
func _build_story(s: Dictionary) -> void:
	var climb: Array = s.climber
	var climber := TextureRect.new()
	climber.texture = _tex(climb[0])
	climber.set_meta("kind", _name(climb[0]))
	climber.set_meta("band", "near")
	climber.set_meta("climb", true)  # no ground shadow
	climber.set_meta("feet_y", 1080.0)  # sorts after the trunk layer (fg_park_tree), so he is in front of it
	climber.self_modulate = s.tint
	climber.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	climber.flip_h = climb[3]
	climber.mouse_filter = MOUSE_FILTER_IGNORE
	climber.size = climber.texture.get_size() / climber.texture.get_height() * climb[2]
	climber.pivot_offset = Vector2(climber.size.x / 2, climber.size.y)
	climber.position = climb[1] - climber.pivot_offset
	_crowd.add_child(climber)
	_target = _place(s.targets.pick_random(), null, s, _band(s.target_band_share))
	var kinds: Array = (s.lookalikes + s.fillers).filter(func(k): return _name(k) != _name(climb[0]))
	kinds.shuffle()
	var animals: Array = s.animals.duplicate()
	animals.shuffle()
	var dogs := animals.filter(func(k): return _name(k).begins_with("park_dog"))
	var left: int = s.animal_count
	for k in kinds:
		var walker := _name(k) == "townie_dog_walker_1"  # on the path, so her dogs fit beside her
		var who := _place(k, _target, s, "near" if walker else _band(s.band_share))
		if walker:
			for dog in dogs.slice(0, 2):  # at the leash ends (right of her hand, or left when flipped)
				var u := Vector2(0.62, 0.95) if not who.flip_h else Vector2(0.05, 0.38)
				var feet_y: float = who.get_meta("feet_y")
				var spot := Rect2(who.position.x + who.size.x * u.x, feet_y - 12, who.size.x * (u.y - u.x), 24)
				_place(dog, _target, s, "near", spot)
				animals.erase(dog)
				left -= 1
	for k in animals.slice(0, maxi(left, 0)):
		_place(k, _target, s, _band(s.band_share))


## "hills", "middle" or "near", picked by `shares` (band -> chance; the rest is near).
func _band(shares: Dictionary) -> String:
	var r := randf()
	for band: String in shares:
		r -= shares[band]
		if r < 0:
			return band
	return "near"


func _name(kind: String) -> String:
	return kind.get_file().get_basename()


func _tex(kind: String) -> Texture2D:
	return load(kind if kind.begins_with("res://") else ART + kind + ".png")


## The crowd without the front layers, hill and middle-band people included.
func _people() -> Array:
	return _far.get_children() + _mid.get_children() + _crowd.get_children().filter(func(n): return not n.has_meta("front"))


## Adds one sprite with its feet on the scene's ground (`band` hills/middle: on
## that band's layer), at a free spot. Sprites in front of the target may not
## cover its middle, and front layers may hide at most 40% of the target.
## `spot` (near only): where the feet go instead of anywhere on the ground. Samantha's
## layout (`spread` in the scene) also keeps people apart and their faces clear, and
## anyone in front of the target (people too) may hide at most 40% of it.
func _place(kind: String, target: TextureRect, s: Dictionary, band := "near", spot := Rect2()) -> TextureRect:
	var who := TextureRect.new()
	who.texture = _tex(kind)
	who.set_meta("kind", _name(kind))
	who.set_meta("band", band)
	who.self_modulate = s.tint
	who.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	who.flip_h = randf() < 0.5
	who.mouse_filter = MOUSE_FILTER_IGNORE
	var tex_size: Vector2 = who.texture.get_size()
	var height: float = DATA.HEIGHTS.get(_name(kind), 0.0)
	var ground: Rect2 = s.ground
	var zones := [JASON_ZONE, CARD_ZONE, ASK_ZONE] + ([BUBBLE_ZONE] if target == null else [])
	var placed := false
	for attempt in 200:
		var area := spot if spot.has_area() else ground
		var feet := Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		# Further back is smaller.
		var k := lerpf(s.far, s.near, (feet.y - ground.position.y) / ground.size.y)
		if band != "near":
			var b: Dictionary = s.bands[band]
			feet = Vector2(randf_range(b.x.x, b.x.y), randf_range(b.y.x, b.y.y))
			if not _stands(feet, band):
				continue
			# The middle band's patches of field are small: keep its people from piling up.
			if band == "middle" and _mid.get_children().any(func(o):
					return absf(o.get_meta("feet_y") - feet.y) < 25 and absf(o.position.x + o.pivot_offset.x - feet.x) < 45):
				continue
			k = lerpf(b.scale.x, b.scale.y, (feet.y - b.y.x) / (b.y.y - b.y.x))
		elif s.get("no_feet", []).any(func(r): return r.has_point(feet)):
			continue
		k *= zoom * randf_range(0.85, 1.05)
		who.size = (tex_size * s.art_scale if height == 0.0 else tex_size / tex_size.y * height * s.human) * k
		if band != "near" and height >= 0.5:  # far people stay findable and clickable; animals stay small
			var least: float = s.bands[band].least.x if target == null else s.bands[band].least.y
			if who.size.y < least:
				who.size *= least / who.size.y
		who.pivot_offset = Vector2(who.size.x / 2, who.size.y)
		who.position = feet - who.pivot_offset
		who.set_meta("feet_y", feet.y)
		var rect := Rect2(who.position, who.size)
		if not SCREEN.encloses(rect) or zones.any(func(zone): return rect.intersects(zone)):
			continue
		var story := s.has("spread")
		if target and not story and feet.y > target.position.y + target.size.y \
				and rect.intersects(Rect2(target.position, target.size).grow(-target.size.x * 0.3)):
			continue
		if _covered(who, [], true) > 0.0:  # nobody behind the trees' leaves or the bushes
			continue
		if (target == null or story and height >= 0.5) and _covered(who, _people() if target == null and story else []) > 0.4:
			continue
		if target and story and feet.y > target.get_meta("feet_y") and rect.intersects(Rect2(target.position, target.size)) \
				and _covered(target, _people() + [who]) > 0.4:
			continue
		# The last near tries may crowd or hide faces rather than not place at all
		# (a full middle band sends them to the near ground instead).
		if story and height >= 0.5 and (band != "near" or attempt < 150) and _too_close(who, s.spread):
			continue
		placed = true
		break
	# No free spot in the band (or at the leash end): stand anywhere on the near ground instead.
	if not placed and (band != "near" or spot.has_area()):
		who.free()
		return _place(kind, target, s)
	{"hills": _far, "middle": _mid, "near": _crowd}[band].add_child(who)
	return who


## Samantha's layout: whether `who` stands within `spread` px sideways of another
## person at a similar depth, or one of the two hides more than a quarter of the
## other's face (the top 15% of the drawing, 16% of its height wide, around its head).
func _too_close(who: TextureRect, spread: float) -> bool:
	var feet := Vector2(_feet_x(who), who.get_meta("feet_y"))
	for other: TextureRect in _people():
		if DATA.HEIGHTS.get(other.get_meta("kind"), 0.0) < 0.5:
			continue
		var other_feet := Vector2(_feet_x(other), other.get_meta("feet_y"))
		if not other.has_meta("climb") and absf(other_feet.x - feet.x) < spread and absf(other_feet.y - feet.y) < 120:
			return true
		var front := who if feet.y > other_feet.y else other
		var back := other if front == who else who
		var u := _span(back.texture, false)
		var head := back.position + Vector2(back.size.x * (1.0 - (u.x + u.y) / 2 if back.flip_h else (u.x + u.y) / 2), 0)
		var hidden := 0
		for i in 6:
			for j in 4:
				if _alpha(front, head + back.size.y * Vector2(((i + 0.5) / 6 - 0.5) * 0.16, (j + 0.5) / 4 * 0.15)) > 0.1:
					hidden += 1
		if hidden > 6:
			return true
	return false


## Whether feet at `point` (and 5 or 10 px around it) stand on visible surface of
## the band's layer: the hills (at least 15 px below their top edge), or the
## field (never in the lake, which is a nearer layer, nor under bushes or the tree).
func _stands(point: Vector2, band: String) -> bool:
	var ground := _field
	var covers := _near.get_children().slice(1) + _front.get_children()
	if band == "hills":
		if point.y < _hill_top(point.x) + 15:
			return false
		ground = _hills
		covers = _near.get_children() + _front.get_children()
	var reach := 5.0 if band == "hills" else 10.0  # wider on the field so no foot touches the lake's edge
	for d: Vector2 in [Vector2.ZERO, Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		var p := point + d * reach
		if _alpha(ground, p) < 0.9 or covers.any(func(n): return _alpha(n, p) > 0.1):
			return false
	return true


## Screen y of the hills layer's first opaque pixel in column `x`.
func _hill_top(x: float) -> float:
	var key := int(x)
	if not _hill_tops.has(key):
		var y := 0.0
		while y < 1080 and _alpha(_hills, Vector2(key, y)) < 0.5:
			y += 2
		_hill_tops[key] = y
	return _hill_tops[key]


## The card picture for the facilitator's Reference setting.
func _reference(tex: Texture2D) -> Texture2D:
	match reference:
		"blurry":
			var image := tex.get_image()
			if image.is_compressed():
				image.decompress()
			var full := image.get_size()
			image.resize(maxi(full.x / 10, 1), maxi(full.y / 10, 1), Image.INTERPOLATE_BILINEAR)
			image.resize(full.x, full.y, Image.INTERPOLATE_BILINEAR)
			return ImageTexture.create_from_image(image)
		"cropped":  # head and shoulders
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(0, 0, tex.get_width(), tex.get_height() * (0.5 if _scene_now == "plaza" else 0.3))
			return atlas
	return tex


func _process(delta: float) -> void:
	_shadows.queue_redraw()  # follows shakes, bounces and wiggles
	_far_shadows.queue_redraw()
	_mid_shadows.queue_redraw()
	if not _active:
		return
	_elapsed += delta
	var every: float = HINT_EVERY.get(hints, 0.0)
	if every > 0 and _hints < 2 and _elapsed >= every * (_hints + 1):
		_hint(false)
	if time_limit > 0 and _elapsed >= time_limit:
		_reveal("timeout")


func _hint(asked: bool) -> void:
	_hints += 1
	EventLog.log_event("hint_shown", {"n": _n, "level": _hints, "seconds": snappedf(_elapsed, 0.1), "asked": asked})
	if _hints == 1:
		_say(DATA.FEATURE_HINTS[_target.get_meta("kind")], 6)
	else:
		_say("Cor blimey, right there! See 'em wigglin'?", 6)
		_start_wiggle()
	_ask.disabled = _hints >= 2


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _active and _who_at(event.position) else CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var who := _who_at(event.position)
		if who:
			accept_event()
			click_bird(who, event.position)


## Front-most sprite with an opaque pixel at `point`; null if a front layer (a
## bush, the tree, the field in front of the hills) is opaque there first.
func _who_at(point: Vector2) -> TextureRect:
	for layer: Control in [_crowd, _front, _mid, _near, _far]:  # front to back
		var all := layer.get_children()
		all.reverse()
		for who: TextureRect in all:
			if _alpha(who, point) > 0.1:
				return null if who.has_meta("front") else who
	return null


## Texture alpha of `who` at screen `point` (0 outside it). Ignores rotation.
func _alpha(who: TextureRect, point: Vector2) -> float:
	var uv := (point - who.position) / who.size
	if uv.x < 0 or uv.y < 0 or uv.x >= 1 or uv.y >= 1:
		return 0.0
	if who.flip_h:
		uv.x = 1.0 - uv.x
	var image := _image(who.texture)
	return 1.0 if image == null else image.get_pixelv(Vector2i(uv * Vector2(image.get_size()))).a


func _image(tex: Texture2D) -> Image:
	if not _images.has(tex):
		var image := tex.get_image()
		if image and image.is_compressed():
			image.decompress()
		_images[tex] = image
	return _images[tex]


## Share of `who`'s opaque pixels hidden by front layers (and `others`) nearer than its feet
## (for hill people also the layers in front of the hills, for the middle band bg_front).
## `leaves`: only the tree and bush layers (bg_front, front), not the field in front of the hills.
func _covered(who: TextureRect, others := [], leaves := false) -> float:
	var fronts := (_crowd.get_children().filter(func(n): return n.has_meta("front")) + others).filter(func(n):
		return n != who and n.get_meta("feet_y") > who.get_meta("feet_y"))
	match who.get_meta("band", "near"):
		"hills":
			fronts += ([] if leaves else _near.get_children()) + _front.get_children()
		"middle":
			fronts += _front.get_children()
	var seen := 0
	var hidden := 0
	for i in 16:
		for j in 32:
			var point := who.position + who.size * Vector2((i + 0.5) / 16, (j + 0.5) / 32)
			if _alpha(who, point) > 0.1:
				seen += 1
				if fronts.any(func(n): return _alpha(n, point) > 0.1):
					hidden += 1
	return float(hidden) / maxi(seen, 1)


## A soft flattened ellipse under each person's feet. It stays on the ground
## (feet_y) when they bounce and follows their shakes sideways. `fade` < 1
## makes the hill people's shadows smaller and lighter.
func _draw_shadows(canvas: Control, people: Array, fade: float) -> void:
	var alpha: float = DATA.SCENES[_scene_now].shadow * fade
	for who: TextureRect in people:
		canvas.draw_set_transform(Vector2(_feet_x(who), who.get_meta("feet_y")), 0.0, Vector2(1.0, 0.22))
		for ring in 3:  # stacked discs: dark middle, soft edge
			canvas.draw_circle(Vector2.ZERO, who.size.x * 0.33 * fade * (1.0 - ring * 0.25), Color(0, 0, 0, alpha / 3), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


## Screen x between `who`'s feet (the middle of `_span`'s bottom rows).
func _feet_x(who: TextureRect) -> float:
	var span := _span(who.texture)
	var u := (span.x + span.y) / 2
	return who.position.x + who.size.x * (1.0 - u if who.flip_h else u)


## Left and right edge (0 to 1) of the opaque pixels in a texture's bottom rows
## (`feet`; else its top rows, the head), so the shadow sits under the feet even
## when the drawing is off-centre.
func _span(tex: Texture2D, feet := true) -> Vector2:
	var key := [tex, feet]
	if not _images.has(key):
		var image := _image(tex)
		var span := Vector2(0.25, 0.75)
		if image:
			var xs := []
			var rows := range(int(image.get_height() * 0.94), image.get_height(), 2) if feet else range(0, int(image.get_height() * 0.08), 2)
			for y in rows:
				for x in range(0, image.get_width(), 2):
					if image.get_pixel(x, y).a > 0.1:
						xs.append(x)
			if xs:
				span = Vector2(xs.min(), xs.max()) / image.get_width()
		_images[key] = span
	return _images[key]


## `point` picks which of several people in one drawing was clicked.
func click_bird(who: TextureRect, point := Vector2.INF) -> void:
	if not _active:
		return
	var kind: String = who.get_meta("kind")
	if _now() < _locked_until:  # logged: clicking the target here gets no answer, which may feel like a miss
		EventLog.log_event("click_ignored", {"n": _n, "clicked": kind, "seconds": snappedf(_elapsed, 0.1)})
		return
	if who == _target:
		_active = false
		_found += 1
		_ask.disabled = true
		EventLog.log_event("found", {"n": _n, "seconds": snappedf(_elapsed, 0.1), "wrong": _wrong, "hints": _hints})
		_counter.text = "Found: %d" % _found
		_say(FOUND_LINES.pick_random())
		var tween := create_tween()
		for i in 3:
			tween.tween_property(who, "position:y", who.position.y - 40, 0.15).set_ease(Tween.EASE_OUT)
			tween.tween_property(who, "position:y", who.position.y, 0.15).set_ease(Tween.EASE_IN)
		_next_find_in(2.0)
		return
	_wrong += 1
	EventLog.log_event("wrong_click", {"n": _n, "clicked": kind, "seconds": snappedf(_elapsed, 0.1)})
	var line = DATA.LINES.get(kind, "")
	if line is Array:
		var u := 0.5
		if point.is_finite():
			u = (point.x - who.position.x) / who.size.x
			u = 1.0 - u if who.flip_h else u
		line = line[clampi(int(u * line.size()), 0, line.size() - 1)]
	var x: float = who.get_meta("x", who.position.x)  # not mid-shake, when clicked again quickly
	who.set_meta("x", x)
	var shake := create_tween()
	for dx in [12, -12, 8, -8, 0]:
		shake.tween_property(who, "position:x", x + dx, 0.05)
	if guesses > 0 and _wrong >= guesses:
		_reveal("guesses")
		return
	if line != "":
		_person_say(who, line)
	else:
		var lines := WRONG_LINES.duplicate()
		if kind.begins_with("chicken"):
			lines.append("Leave it out, that's a chicken!")
		_say(lines.pick_random())
	_locked_until = _now() + wrong_pause


func _reveal(reason: String) -> void:
	_active = false
	_ask.disabled = true
	EventLog.log_event("revealed", {"n": _n, "reason": reason, "seconds": snappedf(_elapsed, 0.1),
		"wrong": _wrong, "hints": _hints})
	_revealed += 1
	_clear_person_bubble()
	_say("Time's up, guv! See 'em wigglin'?" if reason == "timeout" else "Blimey, they was 'ere the 'ole time, guv.")
	_start_wiggle()
	_next_find_in(3.0)


func skip_find() -> void:
	if not _running:
		return
	_log_skip("skip")
	_new_find()


## Logs the find on screen as skipped if it is still running (`reason`: skip or end_session).
func _log_skip(reason: String) -> void:
	if _active:
		_skipped += 1
		EventLog.log_event("skipped", {"n": _n, "reason": reason, "seconds": snappedf(_elapsed, 0.1),
			"wrong": _wrong, "hints": _hints})


func end_session() -> void:
	if not _running:
		return
	_log_skip("end_session")
	_running = false
	_active = false
	_tuning.hide()
	_finish()


func _next_find_in(seconds: float) -> void:
	var n := _n
	await get_tree().create_timer(seconds).timeout
	if n == _n and _running:  # not skipped or ended meanwhile
		_new_find()


func _start_wiggle() -> void:
	if _wiggle:
		_wiggle.kill()
	_wiggle = create_tween().set_loops()
	_wiggle.tween_property(_target, "rotation_degrees", 8.0, 0.12)
	_wiggle.tween_property(_target, "rotation_degrees", -8.0, 0.24)
	_wiggle.tween_property(_target, "rotation_degrees", 0.0, 0.12)
	_wiggle.tween_interval(0.3)


## Jason's bubble, its tail at his head; hides after `seconds` unless replaced.
func _say(text: String, seconds := 3.5) -> void:
	_say_id += 1
	var id := _say_id
	_line.text = text
	var font := _line.get_theme_font("font")
	_line.custom_minimum_size.x = clampf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 4, 140, 560)
	_bubble.modulate.a = 0.0  # the wrapped label's height is only known next frame
	_bubble.show()
	move_child(_bubble, _jason.get_index() + 1)
	await get_tree().process_frame
	if id != _say_id:
		return
	_bubble.reset_size()
	_bubble.modulate.a = 1.0
	_bubble.position = Vector2(_jason.position.x + _jason.size.x * 0.75 - Hotspot.TAIL_INSET, _jason.position.y + 30 - _bubble.size.y)
	await get_tree().create_timer(seconds).timeout
	if id == _say_id:
		_bubble.hide()


## A small bubble over the clicked person's head for 2.5 s.
func _person_say(who: TextureRect, text: String) -> void:
	_clear_person_bubble()
	var head := Vector2(who.position.x + who.size.x / 2, who.position.y + 10)
	var right := head.x > 1300  # tail on the right so the bubble stays on screen
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", Hotspot._bubble_style("right" if right else "left"))
	bubble.mouse_filter = MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink(label, 30)
	label.custom_minimum_size.x = clampf(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 4, 120, 400)
	bubble.add_child(label)
	bubble.modulate.a = 0.0
	add_child(bubble)
	_person_bubble = bubble
	await get_tree().process_frame
	if not is_instance_valid(bubble) or bubble != _person_bubble:  # freed objects compare equal to null
		return
	bubble.reset_size()
	var x := head.x - (bubble.size.x - Hotspot.TAIL_INSET if right else Hotspot.TAIL_INSET)
	bubble.position = Vector2(clampf(x, 8, 1912 - bubble.size.x), maxf(head.y - bubble.size.y, 8))
	bubble.modulate.a = 1.0
	await get_tree().create_timer(2.5).timeout
	if is_instance_valid(bubble) and bubble == _person_bubble:
		_clear_person_bubble()


func _clear_person_bubble() -> void:
	if is_instance_valid(_person_bubble):
		_person_bubble.queue_free()
	_person_bubble = null


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

# --- Start and end screens -----------------------------------------------

const MENU := "res://prototypes/playtest_menu.tscn"


func _build_start() -> void:
	var box := _overlay()
	_start = box.get_parent().get_parent()
	_add_label(box, "Find the Target Test", 80)
	_add_label(box, "Player number", 36)
	var player := LineEdit.new()
	player.custom_minimum_size = Vector2(320, 0)
	player.alignment = HORIZONTAL_ALIGNMENT_CENTER
	player.add_theme_font_override("font", FONT)
	player.add_theme_font_size_override("font_size", 40)
	for state in ["normal", "focus"]:  # paper field, ink text: the default grey box was hard to read
		player.add_theme_stylebox_override(state, _paper(8))
	player.add_theme_color_override("font_color", INK)
	player.add_theme_color_override("caret_color", INK)
	box.add_child(player)
	var start := _button("Start")
	start.disabled = true
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(start)
	if ResourceLoader.exists(MENU):  # only in the combined playtest build
		var back := _button("Back to menu")
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(func(): get_tree().change_scene_to_file(MENU))
		box.add_child(back)
	# Every event is filed under this number, so don't start without one.
	player.text_changed.connect(func(text: String): start.disabled = text.strip_edges() == "")
	var go := func(_text: String):
		if player.text.strip_edges() != "":
			start_test(player.text.strip_edges())
	start.pressed.connect(go.bind(""))
	player.text_submitted.connect(go)
	player.grab_focus.call_deferred()


func _finish() -> void:
	_bubble.hide()
	_clear_person_bubble()
	var box := _overlay()
	_add_label(box, "Thanks for playing!", 72)
	_add_label(box, "How easy was it to find the target?", 40)
	_add_label(box, "1 = very hard, 5 = very easy", 28)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var status := _add_label(box, "", 30)
	var choice := ButtonGroup.new()
	for n in range(1, 6):
		var button := _button(str(n), true)
		button.button_group = choice
		button.custom_minimum_size = Vector2(72, 64)
		button.pressed.connect(func(): _rate(n, row, status))
		row.add_child(button)


func _rate(n: int, row: Control, status: Label) -> void:
	for button: Button in row.get_children():  # the picked number stays blue
		button.disabled = button.text != str(n)
		button.mouse_filter = MOUSE_FILTER_IGNORE
	EventLog.log_event("ease_rating", {"value": n})
	EventLog.log_event("test_end", {"player": _player, "found": _found, "of": _found + _revealed,
		"revealed": _revealed, "skipped": _skipped})
	status.text = "Saving..."
	var box := status.get_parent()
	if await EventLog.upload():
		status.text = "Saved"
	elif OS.has_feature("web"):
		status.text = "Couldn't upload. Please download the log for the team."
		var download := _button("Download log")
		download.pressed.connect(EventLog.download)
		download.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(download)
	else:
		status.text = "Couldn't upload. Log file:\n%s" % ProjectSettings.globalize_path(EventLog.get_log_path())
	var next := _button("Next player")
	next.pressed.connect(func():
		EventLog.start_session()
		get_tree().reload_current_scene())
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(next)

# --- Tuning panel (F10) --------------------------------------------------

func _build_tuning() -> void:
	_tuning.add_theme_stylebox_override("panel", _paper(28))
	_tuning.position = Vector2(300, 90)
	_tuning.hide()
	add_child(_tuning)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	_tuning.add_child(grid)
	_row(grid, "Facilitator (F10, Esc closes)", Control.new())
	_row(grid, "Change settings between finds or players.", Control.new())
	_choice(grid, "Scene (from the next find)", "scene", DATA.SCENES.keys(), scene, func(v: String):
		scene = v
		_spins.crowd.set_value_no_signal(crowd[v])
		_spins.lookalikes.set_value_no_signal(lookalikes[v]))
	_choice(grid, "Layout (park, from the next find)", "layout", ["samantha", "crowded"], layout,
		func(v: String): layout = v)
	_spins.crowd = _spin(grid, "Crowd size (park: crowded only)", "crowd", 10, 150, 1, crowd[scene], func(v): crowd[scene] = int(v))
	_spin(grid, "Zoom (x scene size)", "zoom", 0.5, 1.5, 0.1, zoom, func(v): zoom = v)
	_spins.lookalikes = _spin(grid, "Lookalikes (park: crowded only)", "lookalikes", 0, 10, 1, lookalikes[scene],
		func(v): lookalikes[scene] = int(v))
	_choice(grid, "Reference", "reference", ["clean", "blurry", "cropped"], reference, func(v: String): reference = v)
	_choice(grid, "Time per find (s)", "time_limit_s", ["off", "60", "90", "120"],
		"off" if time_limit == 0 else str(time_limit), func(v: String): time_limit = int(v))
	_choice(grid, "Guesses per find", "guesses", ["1", "2", "3", "4", "5", "unlimited"],
		"unlimited" if guesses == 0 else str(guesses), func(v: String): guesses = int(v))
	_spin(grid, "Wrong-click pause (s)", "wrong_pause_s", 0, 3, 0.5, wrong_pause, func(v): wrong_pause = v)
	_choice(grid, "Hints (normal = 30 s & 60 s)", "hints", ["off", "slow", "normal", "fast", "button"], hints,
		func(v: String):
			hints = v
			_ask.visible = _running and v == "button")
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	for pair in [["Skip find", skip_find], ["End session", end_session]]:
		var button := _button(pair[0])
		button.pressed.connect(pair[1])
		buttons.add_child(button)
	grid.add_child(Control.new())
	grid.add_child(buttons)


func _row(grid: GridContainer, text: String, control: Control) -> void:
	var label := Label.new()
	_ink(label, 30)
	label.text = text
	grid.add_child(label)
	control.add_theme_font_size_override("font_size", 26)
	grid.add_child(control)


func _choice(grid: GridContainer, text: String, param: String, items: Array, value: String, set_value: Callable) -> void:
	var box := OptionButton.new()
	for item in items:
		box.add_item(item)
	box.select(items.find(value))
	box.item_selected.connect(func(n: int):
		set_value.call(items[n])
		_param(param, items[n]))
	_row(grid, text, box)


func _spin(grid: GridContainer, text: String, param: String, low: float, high: float, step: float,
		value: float, set_value: Callable) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.value = value
	spin.get_line_edit().add_theme_color_override("font_color", Color.WHITE)
	spin.value_changed.connect(func(v: float):
		set_value.call(v)
		_param(param, v))
	_row(grid, text, spin)
	return spin


func _param(param: String, value: Variant) -> void:
	EventLog.log_event("param_changed", {"param": param, "value": str(value)})


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F10:
			_tuning.visible = not _tuning.visible
			move_child(_tuning, -1)  # above the start and end sheets
		KEY_ESCAPE:
			if not _tuning.visible:
				return
			_tuning.hide()
		_:
			return
	get_viewport().set_input_as_handled()

# --- Helpers -------------------------------------------------------------

func _ink(label: Label, font_size: int) -> void:
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)


func _paper(margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = INK
	style.set_border_width_all(2)
	style.set_content_margin_all(margin)
	return style


## A paper button; toggles turn blue while picked, and the border turns blue on hover.
func _button(text: String, toggle := false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = toggle
	button.custom_minimum_size.y = 52
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 30)
	var normal := _paper(8)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	var hover := normal.duplicate()
	hover.border_color = SELECT
	hover.set_border_width_all(3)
	var picked_style := normal.duplicate()
	picked_style.bg_color = SELECT
	picked_style.border_color = SELECT
	var disabled := normal.duplicate()
	disabled.border_color = Color(INK, 0.3)
	for pair in [["normal", normal], ["hover", hover], ["pressed", picked_style], ["hover_pressed", picked_style],
			["disabled", disabled], ["focus", StyleBoxEmpty.new()]]:
		button.add_theme_stylebox_override(pair[0], pair[1])
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_color_override("font_disabled_color", Color(INK, 0.35))
	button.add_theme_color_override("font_pressed_color", PAPER)
	button.add_theme_color_override("font_hover_pressed_color", PAPER)
	return button


## A full-screen paper sheet over everything; returns its centred column.
func _overlay() -> VBoxContainer:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _paper(0))
	sheet.position = Vector2.ZERO
	sheet.size = Vector2(1920, 1080)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var center := CenterContainer.new()
	sheet.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	return box


func _add_label(box: Control, text: String, font_size: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	_ink(label, font_size)
	label.text = text
	label.horizontal_alignment = align
	box.add_child(label)
	return label


## Builds each scene a few times: the target appears once, everyone is on
## screen, the target is clear of Jason's corner, the card, the Ask button and
## Jason's bubble, every wrong person in the park has a line, and hill and
## middle-band people stand on their band's layer, at least their least height.
## The park runs in both layouts; Samantha's also has every person drawing exactly
## once and at most 40% of the target hidden by anyone in front. Run:
## `godot --headless --path . res://prototypes/find_target/find_target.tscn -- --self-check`
func self_check() -> Array[String]:
	var fails: Array[String] = []
	var was := layout
	for run in [["plaza", "crowded"], ["park", "samantha"], ["park", "crowded"]]:
		var sc: String = run[0]
		layout = run[1]
		var story: bool = sc == "park" and layout == "samantha"
		for i in 5:
			var kind := build_crowd(sc)
			var people := _people()
			if people.filter(func(b): return b.get_meta("kind") == kind).size() != 1:
				fails.append("%s: %s not exactly once" % [sc, kind])
			if not story and people.size() != crowd[sc]:
				fails.append("%s: crowd %d, wanted %d" % [sc, people.size(), crowd[sc]])
			if story:
				var kinds := people.map(func(b): return b.get_meta("kind"))
				var s: Dictionary = DATA.SCENES[sc]
				for k in s.targets + s.lookalikes + s.fillers:
					if kinds.count(_name(k)) != 1:
						fails.append("samantha: %s %d times" % [_name(k), kinds.count(_name(k))])
				for k in kinds:
					if kinds.count(k) != 1:
						fails.append("samantha: duplicate %s" % k)
				if _covered(_target, people) > 0.4:
					fails.append("samantha: target %d%% hidden" % [_covered(_target, people) * 100])
			var target := Rect2(_target.position, _target.size)
			if not SCREEN.encloses(target) or [JASON_ZONE, CARD_ZONE, ASK_ZONE, BUBBLE_ZONE].any(target.intersects):
				fails.append("%s: target at %s" % [sc, target])
			for who: TextureRect in people:
				if who.has_meta("climb"):
					continue
				if _covered(who, [], true) > 0.0:
					fails.append("%s: %s %d%% behind leaves" % [sc, who.get_meta("kind"), _covered(who, [], true) * 100])
			if sc != "plaza":
				for who in people:
					if who != _target and not DATA.LINES.has(who.get_meta("kind")):
						fails.append("%s: %s has no line" % [sc, who.get_meta("kind")])
			for who: TextureRect in _far.get_children() + _mid.get_children():
				var band: String = who.get_meta("band")
				var feet := who.position + who.pivot_offset
				var least: Vector2 = DATA.SCENES[sc].bands[band].least
				var person: bool = DATA.HEIGHTS.get(who.get_meta("kind"), 0.0) >= 0.5
				if not _stands(feet, band) or person and who.size.y < (least.x if who == _target else least.y) - 0.5:
					fails.append("%s: %s %s at %s, %d px tall" % [sc, band, who.get_meta("kind"), feet, who.size.y])
				if band == "hills" and not person:
					fails.append("%s: animal %s on the hills" % [sc, who.get_meta("kind")])
	layout = was
	return fails
