@tool
class_name Wanderer
extends PlaceholderArt
## A looping drawing that runs back and forth across its parent, turning at the
## edges, e.g. Arya flapping outside the office window (Case 2). The frames are
## art/<frame_prefix>0.png, 1.png, ... played in order.

@export var frame_prefix := ""
@export var frame_count := 1
@export var fps := 10.0
## Pixels per second.
@export var speed := 260.0
## How far from the parent's left and right edges it turns around.
@export var margin := 80.0
## Only shown once this flag is set (empty = always), hidden once hide_if_flag is.
@export var show_if_flag := ""
@export var hide_if_flag := ""
## Once this flag is set it stops turning, runs off the right edge (faster) and is gone.
@export var leave_flag := ""
## What a photo of this shows, for reactions when it's shown to someone
## (`~ if showing_<name>`). Comma list, e.g. "alex_dog,animal". Empty = the
## node name in lower case, without numbers or "Day" (FelixPeek2 -> felixpeek).
@export var photo_as := ""

var _time := 0.0
var _direction := 1.0
var _left := false  # ran off screen


func _ready() -> void:
	pivot_offset = size / 2
	if frame_prefix != "":
		art_id = frame_prefix + "0"
	if not Engine.is_editor_hint():
		GameState.changed.connect(_refresh)
		_refresh()


func _refresh() -> void:
	visible = not _left and (show_if_flag == "" or GameState.has_flag(show_if_flag)) \
		and not (hide_if_flag != "" and GameState.has_flag(hide_if_flag))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	_time += delta
	if frame_prefix != "" and frame_count > 1:
		var frame := "%s%d" % [frame_prefix, int(_time * fps) % frame_count]
		if frame != art_id:
			art_id = frame
	var parent := get_parent_area_size()
	if leave_flag != "" and GameState.has_flag(leave_flag):
		_direction = 1.0
		scale.x = 1.0
		position.x += speed * 1.6 * delta
		if position.x > parent.x:
			_left = true
			hide()
		return
	position.x += _direction * speed * delta
	if position.x + size.x > parent.x - margin:
		_direction = -1.0
	elif position.x < margin:
		_direction = 1.0
	scale.x = _direction  # faces the way it runs (the drawing faces right)
