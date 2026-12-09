@tool
class_name SkyLayer
extends PlaceholderArt
## A sky that follows the time of day: day_art by day, night_art at night
## (Alex's clouds and stars, art/bg_sky_*.png).

@export var day_art := "bg_sky_day"
@export var night_art := "bg_sky_night"


func _ready() -> void:
	if Engine.is_editor_hint():
		art_id = day_art
		return
	GameState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var wanted := night_art if GameState.is_night else day_art
	if art_id != wanted:
		art_id = wanted
