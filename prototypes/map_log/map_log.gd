extends Control
## Guided playtest of the "poop tracker": Jason the pigeon poops on a townie to
## tag them. Only tagged townies leave a poop trail on the map and entries in
## the map log; nobody else is tracked. In Part 1 three townies are tagged
## already; in Part 2 the player picks who to tag and then waits. A question
## card asks seven questions; answers go to EventLog. The facilitator tunes the
## display between players (F10). Run with F6; see README.md.
##
## Times are game minutes since midnight: 360 = 06:00, 960 = 16:00.

const FONT := preload("res://ui/fonts/CaveatBrush-Regular.ttf")
const PAPER := Color(0.965, 0.957, 0.925)
const INK := Color(0.12, 0.11, 0.1)
## Selection colour for clicked log entries, picked answers and hovered townies.
const SELECT := Color(0.2, 0.45, 0.85)
const FADED := Color(0.38, 0.37, 0.35)
const POOP := Color(0.45, 0.28, 0.1)
const UNKNOWN := "Can't tell"
const NONE := "None of them"

const MAP_WIDTH := 1248.0
## The map is drawn shrunk and pushed down so the question card fits above it.
const MAP_OFFSET := Vector2(65, 108)
const MAP_SCALE := 0.88
const PLACE_SIZE := Vector2(380, 316)
const PLACES := {
	"Office": Vector2(230, 380),
	"Flower Shop": Vector2(640, 290),
	"Bar": Vector2(1040, 330),
	"Plaza": Vector2(640, 640),
	"Park": Vector2(1030, 860),
}
const ROADS := [["Office", "Plaza"], ["Office", "Flower Shop"], ["Flower Shop", "Plaza"],
	["Bar", "Plaza"], ["Park", "Plaza"], ["Bar", "Park"]]
## [name, colour, schedule]. A schedule is [start hour, place] pairs; hours
## past 24 are after midnight (25 = 01:00).
const TOWNIES := [
	["Felix", Color(0.85, 0.55, 0.1), [[6, "Home"], [11, "Bar"], [15, "Park"], [18, "Plaza"], [22, "Bar"], [25, "Home"]]],
	["Alex", Color(0.2, 0.5, 0.85), [[6, "Home"], [8, "Park"], [12, "Plaza"], [17, "Flower Shop"], [19, "Plaza"], [21, "Home"]]],
	["Regina", Color(0.6, 0.3, 0.7), [[6, "Home"], [7, "Park"], [11, "Plaza"], [13, "Home"], [19, "Bar"], [22, "Home"]]],
	["Marwan", Color(0.3, 0.6, 0.3), [[6, "Home"], [10, "Plaza"], [13, "Park"], [18, "Bar"], [21, "Home"]]],
	["Arya", Color(0.9, 0.45, 0.6), [[6, "Home"], [7.5, "Plaza"], [8, "Flower Shop"], [18, "Plaza"], [19, "Bar"], [23, "Home"]]],
	["Bartender", Color(0.45, 0.3, 0.2), [[6, "Home"], [10, "Bar"], [26, "Home"]]],
	["Florist", Color(0.95, 0.8, 0.2), [[6, "Home"], [7.5, "Flower Shop"], [12, "Plaza"], [13, "Flower Shop"], [18, "Home"]]],
	["Mail Carrier", Color(0.2, 0.7, 0.75), [[6, "Home"], [7, "Office"], [9, "Flower Shop"], [10, "Bar"], [11, "Plaza"], [13, "Park"], [14, "Office"], [17, "Home"]]],
	["Baker", Color(0.75, 0.6, 0.45), [[6, "Plaza"], [14, "Home"], [20, "Bar"], [23, "Home"]]],
	["Jogger", Color(0.9, 0.3, 0.15), [[6, "Park"], [7.5, "Home"], [12, "Park"], [13, "Office"], [17.5, "Park"], [18.5, "Home"]]],
]
## Part 1: the clock is frozen here and these townies were pooped on earlier
## (name -> minutes). The self-check makes sure each was at a real place then.
const PART1_NOW := 960.0
const PART1_TAGS := {"Felix": 660, "Alex": 480, "Mail Carrier": 420}
## Part 2 questions start at this time with no tags.
const PART2_START := 720.0
## The test, in order. type is place (pick one place) or people (pick any
## names: the Part 1 tags, or `people`); unknown adds "Can't tell". Questions
## with wait_to are Part 2: tag first (poops, or the F10 setting), then wait.
## The self-check works each answer out from TOWNIES, so run it after edits.
const QUESTIONS := [
	{"id": "p1a", "type": "place", "answer": ["Bar"], "text": "Where was Felix at 12:00?"},
	{"id": "p1b", "type": "place", "answer": ["Plaza"], "text": "Where did Alex go after the Park?"},
	{"id": "p1c", "type": "people", "answer": ["Alex", "Mail Carrier"],
		"text": "Which tagged townie(s) passed through the Plaza? Pick all that fit."},
	{"id": "p1d", "type": "place", "answer": ["Office"], "text": "Where is the Mail Carrier now?"},
	{"id": "p1e", "type": "place", "unknown": true, "answer": [UNKNOWN], "text": "Where was the Baker at 10:00?"},
	{"id": "p2a", "type": "place", "unknown": true, "answer": ["Flower Shop"], "poops": 1, "wait_to": 960,
		"wait": "Wait 4 hours", "task": "Find out where the Florist goes this afternoon. You have 1 poop.",
		"text": "Where was the Florist at 15:00?"},
	# p2b's answer is who really goes to the Bar; the player is scored only on the
	# townies they tagged, so a "wrong" tag choice isn't marked as a wrong reading.
	{"id": "p2b", "type": "people", "none": true, "people": ["Marwan", "Regina", "Alex"],
		"answer": ["Marwan", "Regina"], "wait_to": 1200, "wait": "Wait until 20:00",
		"task": "Which of Marwan, Regina and Alex go to the Bar this evening? You have %s.",
		"text": "Of the townies you tagged, who went to the Bar this evening? Pick all that fit."},
]
const SHOWS := ["both", "trail only", "log only"]
const DETAILS := ["exact", "rough", "period"]
const LENGTHS := ["all stops", "last 3 stops"]
const TRAILS_START := ["off", "on"]

# Tuning (F10). Static so it survives "Next player" reloading the scene.
static var show_mode := "both"
static var time_detail := "exact"
static var trail_length := "all stops"
static var p2b_poops := 2
static var question_timeout := 120
## Whether each tagged townie's trail starts shown when a question starts.
static var trails_start := "off"

var _index := {}  # name -> townie index
var _now := PART1_NOW
var _tags := {}  # name -> minute Jason pooped on them, in tagging order
var _q := -1  # current question; -1 before the start, QUESTIONS.size() after the end
var _q_time := 0.0
var _clicks := 0
var _toggles := 0  # Trail and "Show everyone" toggles this question
var _trail_on := {}  # name -> bool; missing names follow `trails_start`
var _show_all := false  # "Show everyone on the map"
var _score := 0
var _phase := "answer"  # Part 2 goes tag -> confirm -> answer
var _poops := 0
var _player_tags: Array = []
var _pending := -1  # townie waiting for "Poop on X?"
var _hover := -1
var _splat := {}  # {pos, age}: the drop animation
var _highlight := {}  # the clicked log entry
var _dirty := true
var _groups: Array = []  # the answer toggles

var _map := Control.new()
var _log_panel := PanelContainer.new()
var _list := VBoxContainer.new()
var _legend := VBoxContainer.new()
var _tuning := PanelContainer.new()
var _card := PanelContainer.new()
var _q_title := Label.new()
var _q_text := Label.new()
var _answers := VBoxContainer.new()
var _submit: Button
var _start: Control


func _ready() -> void:
	for i in TOWNIES.size():
		_index[TOWNIES[i][0]] = i
	_build_map()
	_build_card()
	_build_log_panel()
	_build_start()
	_build_tuning()
	EventLog.log_event("map_log_started")
	if "--self-check" in OS.get_cmdline_user_args():
		var fails := self_check()
		print("map_log self-check: ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
		get_tree().quit(0 if fails.is_empty() else 1)


# --- Rules ---------------------------------------------------------------

## Where townie `i`'s schedule says they are at `t`.
func place_at(i: int, t: float) -> String:
	var schedule: Array = TOWNIES[i][2]
	var place: String = schedule[0][1]
	for slot in schedule:
		if slot[0] * 60.0 <= t:
			place = slot[1]
	return place


## Each townie has its own spot in a 4x3 grid in every place, so dots and poops
## never overlap and two trails between the same places start apart.
func spot(i: int, place: String) -> Vector2:
	return PLACES[place] + Vector2(-135 + (i % 4) * 90, -50 + int(i / 4.0) * 84)


## The poop trail: every place townie `i` was seen from their tag until now,
## oldest first. Home isn't on the map, so it never shows. Untagged = empty.
func trail(i: int) -> Array:
	var who: String = TOWNIES[i][0]
	if not _tags.has(who):
		return []
	var since: float = _tags[who]
	var stops := [{"who": who, "place": place_at(i, since), "time": int(since)}]
	for slot in TOWNIES[i][2]:
		var t: float = slot[0] * 60.0
		if t > since and t <= _now and slot[1] != "Home":
			stops.append({"who": who, "place": slot[1], "time": int(t)})
	return stops


## What the tracking can tell about townie `i` at `t` (the self-check's answer key).
func known_place(i: int, t: float) -> String:
	var who: String = TOWNIES[i][0]
	if not _tags.has(who) or t < _tags[who] or t > _now:
		return UNKNOWN
	return place_at(i, t)


func format_time(t: float, detail := time_detail) -> String:
	var m := int(t) % 1440
	var hour := int(m / 60.0)
	match detail:
		"rough":
			return "about %02d:00" % (roundi(m / 60.0) % 24)
		"period":
			if hour >= 6 and hour < 12:
				return "morning"
			if hour >= 12 and hour < 17:
				return "afternoon"
			if hour >= 17 and hour < 21:
				return "evening"
			return "night"
	return "%02d:%02d" % [hour, m % 60]


# --- Test flow -----------------------------------------------------------

func start_test(player: String) -> void:
	EventLog.log_event("test_start", {"player": player, "show": show_mode, "time_detail": time_detail,
		"trail_length": trail_length, "p2b_poops": p2b_poops, "question_timeout_s": question_timeout,
		"trails_start": trails_start})
	_start.queue_free()
	var box := _overlay()
	_add_label(box, "How tracking works", 64)
	_add_label(box, "When Jason the pigeon poops on a townie, that townie is tagged.\n"
		+ "From then on they leave a poop trail on the map and show up in the map log.\n"
		+ "Nobody else is tracked: if Jason hasn't pooped on them, you can't tell where they went.\n"
		+ "Use the Trail toggles to show or hide each person's trail.", 34)
	var go := _button("Continue")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(go)
	var sheet := box.get_parent().get_parent()
	go.pressed.connect(func():
		sheet.queue_free()
		_card.show()
		show_question(0))


func show_question(n: int) -> void:
	_q = n
	_q_time = 0.0
	_clicks = 0
	_toggles = 0
	_trail_on = {}  # every question starts with a clean map
	_show_all = false
	_highlight = {}
	if n >= QUESTIONS.size():
		_finish()
		return
	var q: Dictionary = QUESTIONS[n]
	if q.has("wait_to"):
		_q_title.text = "Part 2 · Now you choose who Jason poops on · Question %d of 2" % (n - 4)
		_now = PART2_START
		_tags = {}
		_player_tags = []
		_poops = q.get("poops", p2b_poops)
		_phase = "tag"
		_q_text.text = q.task % ("1 poop" if _poops == 1 else "%d poops" % _poops) if "%s" in q.task else q.task
		_render_tag()
	else:
		_q_title.text = "Part 1 · Three townies are tagged already · Question %d of 5" % (n + 1)
		_now = PART1_NOW
		_tags = PART1_TAGS.duplicate()
		_phase = "answer"
		_q_text.text = q.text
		_render_answers()
	_dirty = true
	EventLog.log_event("question_shown", {"q": q.id})


## Empties the answer area and returns a fresh row for it.
func _answer_row() -> HBoxContainer:
	for child in _answers.get_children():
		_answers.remove_child(child)
		child.queue_free()
	_groups.clear()
	_submit.visible = _phase == "answer"
	_submit.disabled = true
	_card.reset_size.call_deferred()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_answers.add_child(row)
	return row


func _render_answers() -> void:
	var row := _answer_row()
	var q: Dictionary = QUESTIONS[_q]
	var items: Array = PLACES.keys() if q.type == "place" else q.get("people", PART1_TAGS.keys())
	if q.get("none", false):
		items = items.filter(func(who): return who in _player_tags) + [NONE]
	if q.get("unknown", false):
		items = items + [UNKNOWN]
	var single := ButtonGroup.new() if q.type == "place" else null
	for item in items:
		var button := _button(item, true)
		button.button_group = single
		button.toggled.connect(func(on: bool): _picked_changed(button, on))
		row.add_child(button)
		_groups.append(button)


## "Can't tell" and names exclude each other; Submit waits for an answer.
func _picked_changed(button: Button, on: bool) -> void:
	if on and button.button_group == null:
		for other: Button in _groups:
			if other != button and (other.text in [UNKNOWN, NONE] or button.text in [UNKNOWN, NONE]):
				other.set_pressed_no_signal(false)
	_submit.disabled = picked().is_empty()


func _render_tag(message := "") -> void:
	var row := _answer_row()
	var hint := _add_label(row, "", 32, HORIZONTAL_ALIGNMENT_LEFT)
	hint.add_theme_color_override("font_color", SELECT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if message != "":
		hint.text = message
	elif _poops > 0:
		hint.text = "Click a townie on the map to poop on them.  Poops left: %d" % _poops
		if not _player_tags.is_empty():
			hint.text += "  (or wait)"
	else:
		hint.text = "No poops left. Now wait and watch the trail."
	if not _player_tags.is_empty():
		var wait := _button(QUESTIONS[_q].wait)
		wait.pressed.connect(_wait)
		row.add_child(wait)


func _render_confirm(i: int) -> void:
	_phase = "confirm"
	_pending = i
	var row := _answer_row()
	_add_label(row, "Poop on %s?" % TOWNIES[i][0], 34)
	var yes := _button("Yes, poop!")
	yes.pressed.connect(_tag.bind(i))
	row.add_child(yes)
	var no := _button("No")
	no.pressed.connect(func():
		_phase = "tag"
		_pending = -1
		_render_tag())
	row.add_child(no)


func _tag(i: int) -> void:
	var who: String = TOWNIES[i][0]
	_tags[who] = int(_now)
	_player_tags.append(who)
	_poops -= 1
	_phase = "tag"
	_pending = -1
	_set_hover(-1)
	_splat = {"pos": spot(i, place_at(i, _now)), "age": 0.0}
	_dirty = true
	EventLog.log_event("tagged", {"who": who, "time": format_time(_now, "exact"), "q": QUESTIONS[_q].id})
	_render_tag()


func _wait() -> void:
	var q: Dictionary = QUESTIONS[_q]
	_now = q.wait_to
	_phase = "answer"
	_splat = {}  # a drop still falling would land on the old spot after the time jump
	_set_hover(-1)
	_q_text.text = q.text
	_dirty = true
	EventLog.log_event("wait_pressed", {"q": q.id, "to": format_time(_now, "exact")})
	_render_answers()


## Clicks on the map: only townie dots during tagging do anything.
func _map_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(_townie_at(event.position) if _phase == "tag" and _poops > 0 else -1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _hover >= 0:
		var who: String = TOWNIES[_hover][0]
		var allowed: Array = QUESTIONS[_q].get("people", [])
		if _tags.has(who):
			_render_tag("%s is tagged already. Pick someone else, or wait." % who)
		elif not allowed.is_empty() and who not in allowed:
			_render_tag("%s is not part of this question. Pick %s or %s." % [who, ", ".join(allowed.slice(0, -1)), allowed[-1]])
		else:
			_render_confirm(_hover)


## Hovered townies get a blue ring and the pointing hand.
func _set_hover(i: int) -> void:
	_hover = i
	_map.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i >= 0 else Control.CURSOR_ARROW


## The townie whose dot or name is under `screen_pos`, or -1.
func _townie_at(screen_pos: Vector2) -> int:
	var p := (screen_pos - MAP_OFFSET) / MAP_SCALE
	for i in TOWNIES.size():
		if _dot_shown(i):
			var d := p - spot(i, place_at(i, _now))
			if absf(d.x) < 40 and d.y > -16 and d.y < 40:
				return i
	return -1


## Everyone is visible while Jason picks a target; otherwise tagged townies, plus
## everyone else only if the player turned on "Show everyone on the map".
func _dot_shown(i: int) -> bool:
	return place_at(i, _now) != "Home" and (_phase != "answer" or _show_all or _tags.has(TOWNIES[i][0]))


func _trail_shown(who: String) -> bool:
	return _trail_on.get(who, trails_start == "on")


## Shows or hides a tagged townie's trail. A log click passes from_log: it is
## logged but not counted as a toggle.
func _set_trail(who: String, on: bool, from_log := false) -> void:
	_trail_on[who] = on
	if not on and _highlight.get("who") == who:
		_highlight = {}
	if not from_log:
		_toggles += 1
	_dirty = true
	var data := {"who": who, "on": on, "q": QUESTIONS[_q].id}
	if from_log:
		data["from"] = "log"
	EventLog.log_event("trail_toggled", data)


func picked() -> Array:
	return _groups.filter(func(b: Button): return b.button_pressed).map(func(b: Button): return b.text)


func submit() -> void:
	var q: Dictionary = QUESTIONS[_q]
	var answer := picked()
	var expected: Array = q.answer
	var data := {}
	if q.get("none", false):
		expected = q.answer.filter(func(who): return who in _player_tags)
		if expected.is_empty():
			expected = [NONE]
		# Did they spend their poops on the townies who actually went?
		data["best_tags"] = same(_player_tags.filter(func(who): return who in q.answer), q.answer)
	var correct := same(answer, expected)
	if correct:
		_score += 1
	data.merge({"q": q.id, "answer": ", ".join(answer), "correct": correct,
		"seconds": snappedf(_q_time, 0.1), "clicks": _clicks, "toggles": _toggles, "tags": ", ".join(_player_tags)})
	EventLog.log_event("answer", data)
	show_question(_q + 1)


## True if both hold the same items, in any order.
func same(a: Array, b: Array) -> bool:
	var x := a.duplicate()
	var y := b.duplicate()
	x.sort()
	y.sort()
	return x == y


func _skip(event: String) -> void:
	if _q >= 0 and _q < QUESTIONS.size():
		EventLog.log_event(event, {"q": QUESTIONS[_q].id, "seconds": snappedf(_q_time, 0.1)})
		show_question(_q + 1)


func _process(delta: float) -> void:
	if _q >= 0 and _q < QUESTIONS.size():
		_q_time += delta
		if _q_time >= question_timeout:
			_skip("question_timeout")
	if not _splat.is_empty():
		_splat.age += delta
		if _splat.age > 0.6:
			_splat = {}
	if _dirty:
		_refresh_panels()
	_map.queue_redraw()


func _finish() -> void:
	_card.hide()
	var box := _overlay()
	_add_label(box, "Thanks for playing!", 72)
	_add_label(box, "How easy was it to follow where people went?", 40)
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
	for button: Button in row.get_children():
		button.disabled = true
	EventLog.log_event("ease_rating", {"value": n})
	EventLog.log_event("test_end", {"score": _score, "of": QUESTIONS.size()})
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


# --- Map -----------------------------------------------------------------

func _build_map() -> void:
	_map.size = Vector2(1920, 1080)  # full width, so "trail only" has no empty strip
	_map.clip_contents = true
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_map_input)
	add_child(_map)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper(16))
	# Below the Office and left of the Plaza: room for the clock, the
	# "Show everyone" toggle and three tagged rows.
	panel.position = Vector2(20, 612)
	panel.custom_minimum_size = Vector2(420, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_theme_constant_override("separation", 4)
	panel.add_child(_legend)
	_map.add_child(panel)


func _draw_map() -> void:
	_map.draw_rect(Rect2(Vector2.ZERO, _map.size), Color(0.74, 0.72, 0.66))
	_map.draw_set_transform(MAP_OFFSET, 0.0, Vector2.ONE * MAP_SCALE)
	for road in ROADS:
		_map.draw_line(PLACES[road[0]], PLACES[road[1]], Color(0.62, 0.6, 0.54), 12)
	for place in PLACES:
		var rect := Rect2(PLACES[place] - PLACE_SIZE / 2, PLACE_SIZE)
		_map.draw_rect(rect, PAPER)
		_map.draw_rect(rect, INK, false, 2.0)
		_map.draw_rect(Rect2(rect.get_center().x - 28, rect.position.y - 11, 56, 22), Tape.COLOR)
	var trails := {}
	if show_mode != "log only":
		for who in _tags.keys().filter(_trail_shown):
			var stops := trail(_index[who])
			trails[who] = stops.slice(-3) if trail_length == "last 3 stops" else stops
		for who in trails:
			_draw_trail_line(_index[who], trails[who])
	for place in PLACES:  # after the trails, so dots never cross a place name
		_text(PLACES[place] + Vector2(0, 44 - PLACE_SIZE.y / 2), place, 36, INK)
	for i in TOWNIES.size():
		if not _dot_shown(i):
			continue
		var pos := spot(i, place_at(i, _now))
		var allowed: Array = QUESTIONS[_q].get("people", []) if _phase != "answer" else []
		var color: Color = TOWNIES[i][1]
		if not allowed.is_empty() and TOWNIES[i][0] not in allowed:
			color.a = 0.45
		_map.draw_circle(pos, 13, color)
		_map.draw_arc(pos, 13, 0, TAU, 24, Color(INK, color.a), 2)
		_text(pos + Vector2(0, 33), TOWNIES[i][0], 22, Color(INK, color.a))
		if i == _hover or i == _pending:
			_map.draw_arc(pos, 21, 0, TAU, 32, SELECT, 5 if i == _pending else 3)
	for who in trails:
		_draw_trail_marks(_index[who], trails[who])
	if not _highlight.is_empty():
		var lit := spot(_index[_highlight.who], _highlight.place)
		_map.draw_arc(lit, 24, 0, TAU, 32, SELECT, 5)
	if not _splat.is_empty():
		var k: float = _splat.age / 0.6
		if k < 0.5:  # falling
			_draw_poop(_splat.pos + Vector2(0, -160 * (1.0 - k * 2)), 1.2)
		else:  # splat ring
			_map.draw_arc(_splat.pos, 14 + 40 * (k - 0.5), 0, TAU, 32, Color(POOP, 2.0 - k * 2), 4)
			_draw_poop(_splat.pos, 1.6 - (k - 0.5))


## Dotted, slightly curved lines in the townie's colour; each townie bends by a
## different amount so trails along the same road don't sit on top of each other.
func _draw_trail_line(i: int, stops: Array) -> void:
	var color: Color = TOWNIES[i][1]
	for n in range(1, stops.size()):
		var a := spot(i, stops[n - 1].place)
		var b := spot(i, stops[n].place)
		var mid := (a + b) / 2 + (b - a).orthogonal().normalized() * (20 + (i % 5) * 14)
		var steps := maxi(int(a.distance_to(b) / 14), 2)
		for s in steps + 1:
			var t := float(s) / steps
			var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			_map.draw_circle(p, 5, INK)
			_map.draw_circle(p, 3.5, color)


## A poop at each stop with its time on a paper tag above it.
func _draw_trail_marks(i: int, stops: Array) -> void:
	var times := {}
	for stop in stops:
		times[stop.place] = times.get(stop.place, []) + [format_time(stop.time)]
	var here := place_at(i, _now)
	for place in times:
		var p := spot(i, place)
		if place == here and _dot_shown(i):
			_draw_poop(p + Vector2(-27, 2), 0.95)  # beside the dot, which sits on the stop
		else:
			_map.draw_circle(p, 14, TOWNIES[i][1])
			_map.draw_arc(p, 14, 0, TAU, 24, INK, 2)
			_draw_poop(p, 1.0)
		var text := ", ".join(times[place])
		var font_size := 22
		while FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 78 and font_size > 17:
			font_size -= 1  # shrink to the spot's width so neighbours' tags don't touch
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 10
		var box := Rect2(p + Vector2(-w / 2, -44), Vector2(w, 25))
		_map.draw_rect(box, PAPER)
		_map.draw_rect(box, TOWNIES[i][1].darkened(0.2), false, 2)
		_map.draw_string(FONT, box.position + Vector2(5, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)


## Text centred on `p` (x centre, y baseline) with a paper outline, so trail dots
## running underneath don't make it unreadable.
func _text(p: Vector2, text: String, font_size: int, color: Color) -> void:
	var x := p.x - FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2
	_map.draw_string_outline(FONT, Vector2(x, p.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(PAPER, color.a))
	_map.draw_string(FONT, Vector2(x, p.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## A little brown swirl: three stacked blobs.
func _draw_poop(p: Vector2, s: float) -> void:
	for blob in [[Vector2(0, 4), 8.0], [Vector2(0, -2), 6.0], [Vector2(1, -7), 3.5]]:
		_map.draw_circle(p + blob[0] * s, blob[1] * s, POOP)
	_map.draw_arc(p + Vector2(0, 1) * s, 5 * s, 0.3, 2.6, 8, POOP.lightened(0.35), 1.5)


# --- Question card -------------------------------------------------------

func _build_card() -> void:
	_card.add_theme_stylebox_override("panel", _paper(14))
	_card.position = Vector2(20, 12)
	_card.custom_minimum_size = Vector2(MAP_WIDTH - 40, 0)
	_card.hide()
	add_child(_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_card.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	_ink(_q_title, 28)
	_q_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_q_title.add_theme_color_override("font_color", FADED)
	header.add_child(_q_title)
	_submit = _button("Submit")
	_submit.pressed.connect(submit)
	header.add_child(_submit)
	_ink(_q_text, 40)
	_q_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_q_text)
	column.add_child(_answers)


# --- Log panel and legend ------------------------------------------------

func _build_log_panel() -> void:
	_log_panel.add_theme_stylebox_override("panel", _paper(24))
	_log_panel.position = Vector2(MAP_WIDTH, 0)
	_log_panel.size = Vector2(1920 - MAP_WIDTH, 1080)
	_log_panel.visible = show_mode != "trail only"
	add_child(_log_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_log_panel.add_child(column)
	_add_label(column, "Map log", 52, HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(column, "Only tagged townies show up here, newest first.\nClick an entry to see it on the map.", 26,
		HORIZONTAL_ALIGNMENT_LEFT).add_theme_color_override("font_color", FADED)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	column.add_child(scroll)


func _refresh_panels() -> void:
	_dirty = false
	for child in _list.get_children() + _legend.get_children():
		child.queue_free()
	_add_label(_legend, "It is now %s" % format_time(_now, "exact"), 40, HORIZONTAL_ALIGNMENT_LEFT)
	# While choosing who to poop on everyone shows anyway, so the toggle is off duty.
	var everyone := _toggle("Show everyone on the map", _show_all or _phase != "answer", func(on: bool):
		_show_all = on
		_toggles += 1
		_dirty = true
		EventLog.log_event("everyone_toggled", {"on": on, "q": QUESTIONS[_q].id}))
	everyone.disabled = _phase != "answer"
	_legend.add_child(everyone)
	_add_label(_legend, "Tagged:" if not _tags.is_empty() else "Nobody is tagged yet.", 28, HORIZONTAL_ALIGNMENT_LEFT)
	if _tags.is_empty():
		_add_row(_list, null, "Nobody is tagged yet.", FADED)
	for who in _tags:
		var color: Color = TOWNIES[_index[who]][1]
		var since := "%s  since %s" % [who, format_time(_tags[who])]
		var row := _add_row(_legend, color, since, INK)
		row.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if show_mode != "log only":
			row.add_child(_toggle("Trail", _trail_shown(who), func(on: bool): _set_trail(who, on)))
		_add_row(_list, color, since, INK, 32)
		var stops := trail(_index[who])
		stops.reverse()
		for e in stops:
			var line := Button.new()
			line.flat = true
			line.alignment = HORIZONTAL_ALIGNMENT_LEFT
			line.text = "      %s · %s · %s" % [e.who, e.place, format_time(e.time)]
			line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			line.add_theme_font_override("font", FONT)
			line.add_theme_font_size_override("font_size", 28)
			var lit: bool = _highlight == e
			for state in ["font_color", "font_focus_color"]:
				line.add_theme_color_override(state, SELECT if lit else INK)
			for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				line.add_theme_color_override(state, SELECT)
			line.pressed.connect(func():
				_highlight = {} if lit else e
				_dirty = true
				_clicks += 1
				EventLog.log_event("log_entry_clicked", {"who": e.who})
				if not lit and not _trail_shown(e.who):
					_set_trail(e.who, true, true))
			_list.add_child(line)


## A colour swatch and a label in a row (null colour = no swatch).
func _add_row(parent: Control, color: Variant, text: String, ink: Color, font_size := 26) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	if color != null:
		var swatch := ColorRect.new()
		swatch.color = color
		swatch.custom_minimum_size = Vector2(20, 20)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
	_add_label(row, text, font_size, HORIZONTAL_ALIGNMENT_LEFT).add_theme_color_override("font_color", ink)
	return row


## A legend toggle (>= 46 px tall, pointing hand): a paper button, blue while on.
func _toggle(text: String, on: bool, changed: Callable) -> Button:
	var button := _button(text, true)
	button.custom_minimum_size = Vector2(96, 46)
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_constant_override("h_separation", 10)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.set_pressed_no_signal(on)
	button.icon = _checkbox(on)  # the legend is rebuilt on every toggle, so this stays in step
	button.toggled.connect(changed)
	return button


## A hand-made checkbox icon: an ink box, filled in when ticked.
func _checkbox(on: bool) -> ImageTexture:
	var image := Image.create(26, 26, false, Image.FORMAT_RGBA8)
	image.fill(INK)
	image.fill_rect(Rect2i(3, 3, 20, 20), PAPER)
	if on:
		image.fill_rect(Rect2i(7, 7, 12, 12), INK)
	return ImageTexture.create_from_image(image)


# --- Start screen --------------------------------------------------------

func _build_start() -> void:
	var box := _overlay()
	_start = box.get_parent().get_parent()
	_add_label(box, "Poop Tracker Test", 80)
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
	# Every answer is filed under this number, so don't start without one.
	player.text_changed.connect(func(text: String): start.disabled = text.strip_edges() == "")
	var go := func(_text: String):
		if player.text.strip_edges() != "":
			start_test(player.text.strip_edges())
	start.pressed.connect(go.bind(""))
	player.text_submitted.connect(go)
	player.grab_focus.call_deferred()


# --- Tuning panel (F10) --------------------------------------------------

func _build_tuning() -> void:
	_tuning.add_theme_stylebox_override("panel", _paper(28))
	_tuning.position = Vector2(300, 170)
	_tuning.hide()
	add_child(_tuning)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	_tuning.add_child(grid)
	_row(grid, "Facilitator (F10, Esc closes)", Control.new())
	_row(grid, "Change settings between players, not during a session.", Control.new())
	_choice(grid, "Show", "show", SHOWS, show_mode, func(v: String):
		show_mode = v
		_log_panel.visible = v != "trail only")
	_choice(grid, "Time detail", "time_detail", DETAILS, time_detail, func(v: String): time_detail = v)
	_choice(grid, "Trail length", "trail_length", LENGTHS, trail_length, func(v: String): trail_length = v)
	_choice(grid, "Trails start", "trails_start", TRAILS_START, trails_start, func(v: String): trails_start = v)
	_spin(grid, "Poops allowed in Part 2, question 2", "p2b_poops", 1, 3, p2b_poops, func(v: int): p2b_poops = v)
	_spin(grid, "Question timeout (seconds)", "question_timeout_s", 60, 180, question_timeout,
		func(v: int): question_timeout = v)
	var skip := Button.new()
	skip.text = "Skip question"
	skip.pressed.connect(func(): _skip("question_skipped"))
	_row(grid, "", skip)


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
		_dirty = true
		_param(param, items[n]))
	_row(grid, text, box)


func _spin(grid: GridContainer, text: String, param: String, low: int, high: int, value: int, set_value: Callable) -> void:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.value = value
	spin.get_line_edit().add_theme_color_override("font_color", Color.WHITE)
	spin.value_changed.connect(func(v: float):
		set_value.call(int(v))
		_param(param, int(v)))
	_row(grid, text, spin)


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


## Works every answer out from the schedules and tag times. Run:
## `godot --headless --path . res://prototypes/map_log/map_log.tscn -- --self-check`
func self_check() -> Array[String]:
	var fails: Array[String] = []
	for c in [["exact", 675.0, "11:15"], ["rough", 690.0, "about 12:00"], ["period", 675.0, "morning"]]:
		if format_time(c[1], c[0]) != c[2]:
			fails.append("%s format of %d should be %s" % c)
	for who in PART1_TAGS:
		if place_at(_index[who], PART1_TAGS[who]) == "Home":
			fails.append("%s is at Home when tagged" % who)
	# Part 1: three tags, clock at 16:00.
	_now = PART1_NOW
	_tags = PART1_TAGS.duplicate()
	for i in TOWNIES.size():
		if not _tags.has(TOWNIES[i][0]) and not trail(i).is_empty():
			fails.append("untagged %s has a trail" % TOWNIES[i][0])
	_trail_on = {}
	_show_all = false
	if _trail_shown("Felix") != (trails_start == "on"):
		fails.append("trails should start %s" % trails_start)
	if _dot_shown(_index["Bartender"]):
		fails.append("untagged Bartender's dot shows with Show everyone off")
	var passed := func(place: String) -> Array:
		return _tags.keys().filter(func(who): return trail(_index[who]).any(func(s): return s.place == place))
	var alex := trail(_index["Alex"]).map(func(s): return s.place)
	var computed := {
		"p1a": [known_place(_index["Felix"], 720)],
		"p1b": [alex[alex.find("Park") + 1]] if alex.find("Park") + 1 < alex.size() else [UNKNOWN],
		"p1c": passed.call("Plaza"),
		"p1d": [known_place(_index["Mail Carrier"], _now)],
		"p1e": [known_place(_index["Baker"], 600)],
	}
	# Part 2a: the Florist is the only tag; she must be out (taggable) at 12:00.
	var florist: int = _index["Florist"]
	_now = PART2_START
	if place_at(florist, _now) == "Home":
		fails.append("p2a: Florist is at Home at 12:00, so can't be tagged")
	_tags = {"Florist": int(_now)}
	_now = QUESTIONS[5].wait_to
	computed["p2a"] = [known_place(florist, 900)]
	# Part 2b: tag all three to find the true answer, then check the default
	# number of poops is enough to tag everyone in it.
	var p2b: Dictionary = QUESTIONS[6]
	_now = PART2_START
	_tags = {}
	for who in p2b.people:
		if place_at(_index[who], _now) == "Home":
			fails.append("p2b: %s is at Home at 12:00" % who)
		_tags[who] = int(_now)
	_now = p2b.wait_to
	computed["p2b"] = passed.call("Bar")
	if p2b.answer.size() > p2b_poops:
		fails.append("p2b needs %d poops, only %d allowed" % [p2b.answer.size(), p2b_poops])
	for q in QUESTIONS:
		var got: Array = computed.get(q.id, ["no check"])
		if not same(got, q.answer):
			fails.append("%s: schedules say %s, question says %s" % [q.id, got, q.answer])
		if q.type == "place" and got.size() != 1:
			fails.append("%s should have exactly one place" % q.id)
	return fails
