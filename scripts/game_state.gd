extends Node
## Everything the player has discovered so far: flags, map locations, cases,
## clues, characters met and what they said. Story commands change this.
## Case and character data is read from the JSON files in resources/.

signal changed
signal clue_added(clue_id: String)
signal note_added(character_id: String, text: String)
signal location_unlocked(location_id: String)

const CASE_FILES: Array[String] = [
	"res://resources/cases/case_01.json",
	"res://resources/cases/case_02.json",
]
const CHARACTERS_FILE := "res://resources/characters.json"

var cases: Dictionary = {}       # case_id -> case data
var characters: Dictionary = {}  # character_id -> character data
var clues: Dictionary = {}       # clue_id -> clue data (with "case_id" added)

var flags: Dictionary = {}       # flag -> true
var unlocked_locations: Array[String] = []
var visited_locations: Array[String] = []
var opened_cases: Array[String] = []
var solved_cases: Array[String] = []  # closed cases, whatever the result
var case_results: Dictionary = {}  # case_id -> its stamp text ("SOLVED", "SOLVED?", "NOT SOLVED")
var found_clues: Array[String] = []
var met_characters: Array[String] = []
var notes: Dictionary = {}       # character_id -> Array of statements
var counters: Dictionary = {}    # name -> int, e.g. bar_lamp_clicks
## Camera photos in the notebook (9 at most): {id, subjects (node names, main one first), label, location, night}.
## Story photos (clues like Alex's ruined photo) live on the case pages and don't count.
const PHOTO_SLOTS := 9
var photos: Array[Dictionary] = []
## The office case board (CaseBoard): photos taken off the notebook. In the
## photo box, or pinned to a case ("case": its id). Doesn't count toward the 9.
const ARCHIVE_SLOTS := 1000
var archive: Array[Dictionary] = []
var _photos_taken := 0
var current_location := ""
var picked_choices: Dictionary = {}  # "target knot|choice text" -> true; the dialogue box greys these out
var voice_pitch: Dictionary = {}  # speaker -> pitch, from `~ voice_pitch`; cleared when the story ends
var is_night := false  # `~ time night` / `~ time day`; the HUD icon and location tint follow it


func _ready() -> void:
	characters = _load_json(CHARACTERS_FILE)
	for path in CASE_FILES:
		var case_data := _load_json(path)
		if case_data.is_empty() or not case_data.has("id"):
			push_error("Couldn't load case file %s (skipped)" % path)
			continue
		cases[case_data.id] = case_data
		for clue_id in case_data.get("clues", {}):
			var clue: Dictionary = case_data.clues[clue_id].duplicate()
			clue.case_id = case_data.id
			clues[clue_id] = clue


## Clears all progress (used by "Play again").
func reset() -> void:
	flags.clear()
	unlocked_locations.clear()
	visited_locations.clear()
	opened_cases.clear()
	solved_cases.clear()
	case_results.clear()
	found_clues.clear()
	met_characters.clear()
	notes.clear()
	counters.clear()
	photos.clear()
	archive.clear()
	_photos_taken = 0
	PlaceholderArt.runtime_textures.clear()
	PlaceholderArt._images.clear()  # pixel copies for clicks (old photos too)
	picked_choices.clear()
	voice_pitch.clear()
	current_location = ""
	is_night = false
	changed.emit()


func set_flag(flag: String) -> void:
	flags[flag] = true
	changed.emit()


func clear_flag(flag: String) -> void:
	flags.erase(flag)
	changed.emit()


func set_night(night: bool) -> void:
	if night == is_night:
		return
	is_night = night
	EventLog.log_event("time_changed", {"time": "night" if night else "day"})
	changed.emit()


## The picture of whatever Jason pooped on (Case 2's "trackables" and the
## tracked_<id> flag), or "" before anything is tracked.
func tracked_art() -> String:
	for case_id in cases:
		var trackables: Dictionary = cases[case_id].get("trackables", {})
		for id in trackables:
			if has_flag("tracked_" + id):
				return trackables[id]
	return ""


func has_flag(flag: String) -> bool:
	return flags.has(flag)


## quiet: on the map, but no badge on the map icon and no red "new" circle
## (marked as visited for the map's look), so it doesn't read as "go here".
func unlock_location(location_id: String, quiet := false) -> void:
	if location_id in unlocked_locations:
		return
	unlocked_locations.append(location_id)
	EventLog.log_event("location_unlocked", {"location": location_id, "quiet": quiet})
	if quiet:
		if location_id not in visited_locations:
			visited_locations.append(location_id)
	else:
		location_unlocked.emit(location_id)
	changed.emit()


func is_location_unlocked(location_id: String) -> bool:
	return location_id in unlocked_locations


func enter_location(location_id: String) -> void:
	current_location = location_id
	if location_id not in unlocked_locations:
		unlocked_locations.append(location_id)
	if location_id not in visited_locations:
		visited_locations.append(location_id)
	changed.emit()


func open_case(case_id: String) -> void:
	if not cases.has(case_id):
		push_error("Unknown case: %s" % case_id)
		return
	if case_id not in opened_cases:
		opened_cases.append(case_id)
		EventLog.log_event("case_opened", {"case": case_id})
		changed.emit()


## Closes a case. `result` is its stamp: "SOLVED", "SOLVED?" or "NOT SOLVED".
func solve_case(case_id: String, result := "SOLVED") -> void:
	if case_id not in solved_cases:
		solved_cases.append(case_id)
		case_results[case_id] = result
		EventLog.log_event("case_solved", {"case": case_id, "result": result})
		changed.emit()


func add_clue(clue_id: String) -> void:
	if not clues.has(clue_id):
		push_error("Unknown clue: %s" % clue_id)
		return
	if clue_id in found_clues:
		return
	found_clues.append(clue_id)
	open_case(clues[clue_id].case_id)
	EventLog.log_event("clue_added", {"clue": clue_id})
	clue_added.emit(clue_id)
	changed.emit()


## Called when the player opens a clue in the notebook. Sets the flag
## "viewed_<clue_id>", which the story can check with `~ if`.
func view_clue(clue_id: String) -> void:
	EventLog.log_event("clue_viewed", {"clue": clue_id})
	set_flag("viewed_" + clue_id)


func get_clue(clue_id: String) -> Dictionary:
	return clues.get(clue_id, {})


func meet(character_id: String) -> void:
	if not characters.has(character_id):
		push_error("Unknown character: %s" % character_id)
		return
	if character_id not in met_characters:
		met_characters.append(character_id)
		EventLog.log_event("character_met", {"character": character_id})
		changed.emit()


## Keeps a camera photo. Returns its id (also its picture's id for Polaroid / PlaceholderArt).
## shows: what the main subject is (camera_screen._shows), for reactions.
func add_photo(texture: Texture2D, subjects: Array[String], label: String, location: String, shows: Array[String] = []) -> String:
	_photos_taken += 1
	var id := "photo_%d" % _photos_taken
	if texture:
		PlaceholderArt.runtime_textures[id] = texture
	photos.append({"id": id, "subjects": subjects, "shows": shows, "label": label, "location": location, "night": is_night})
	changed.emit()
	return id


## Moves a photo off the notebook (or around the board): into the photo box
## (case_id "") or pinned to a case. Returns false if it can't.
func store_photo(id: String, case_id := "") -> bool:
	for photo in archive:
		if photo.id == id:
			photo.case = case_id
			changed.emit()
			return true
	if archive.size() >= ARCHIVE_SLOTS:
		return false
	for photo in photos:
		if photo.id == id:
			photos.erase(photo)
			photo.case = case_id
			archive.append(photo)
			changed.emit()
			return true
	return false


## Brings a photo from the board or the box back into the notebook, if there's room.
func take_out_photo(id: String) -> bool:
	if photos.size() >= PHOTO_SLOTS:
		return false
	for photo in archive:
		if photo.id == id:
			archive.erase(photo)
			photo.erase("case")
			photos.append(photo)
			changed.emit()
			return true
	return false


func pinned_photos(case_id: String) -> Array[Dictionary]:
	var pinned: Array[Dictionary] = []
	for photo in archive:
		if photo.get("case", "") == case_id:
			pinned.append(photo)
	return pinned


## Throws a photo away (the Photos tab's button), freeing its slot.
func remove_photo(id: String) -> void:
	photos = photos.filter(func(p): return p.id != id)
	PlaceholderArt.runtime_textures.erase(id)
	changed.emit()


## The dialogue portrait for a character. Jason's changes with the story (his
## pipe, then his hat); until that art is drawn, his usual portrait is used.
func portrait_for(character_id: String) -> String:
	var base: String = get_character(character_id).get("portrait", "portrait_" + character_id.to_lower())
	if character_id.to_lower() != "pigeon":
		return base
	var look := base
	if has_flag("jason_hat"):
		look = "portrait_pigeon_hat"
	elif has_flag("jason_hat_wacky"):
		look = "portrait_pigeon_hat_wacky"
	elif has_flag("morning"):
		look = "portrait_pigeon_pipe"
	# Falls back to the plain portrait if the art is missing.
	return look if ResourceLoader.exists("res://art/%s.png" % look) else base


func add_note(character_id: String, text: String) -> void:
	if not notes.has(character_id):
		notes[character_id] = []
	if text in notes[character_id]:
		return
	# Hearing about someone doesn't mean meeting them: the notebook shows a
	# silhouette until `~ meet`.
	notes[character_id].append(text)
	EventLog.log_event("note_added", {"character": character_id, "text": text})
	note_added.emit(character_id, text)
	changed.emit()


## Finds a character by id or display name ("Arya", "arya"). Returns {} if unknown.
func get_character(name_or_id: String) -> Dictionary:
	var key := name_or_id.to_lower()
	if characters.has(key):
		return characters[key]
	for id in characters:
		if characters[id].get("name", "").to_lower() == key:
			return characters[id]
	return {}


## The gibberish voice a speaker talks in while their line types:
## {bank, pitch, drunk}, or {} for just the soft tick. Set per character in
## characters.json ("voice": {"bank": "female_low", "pitch": 1.15}); "tick"
## = no gibberish (the Detective, and Jason, who's voice acted). Anyone with
## no voice set gets one picked from their name: different for everyone,
## but always the same for the same name.
func voice_for(speaker: String) -> Dictionary:
	if speaker == "":
		return {}
	var voice = get_character(speaker).get("voice")
	if voice is String:
		return {}
	var result: Dictionary
	if voice is Dictionary:
		result = voice.duplicate()
	else:
		var banks := Audio.voice_banks()
		if banks.is_empty():
			return {}
		var h := absi(speaker.to_lower().hash())
		result = {"bank": banks[h % banks.size()], "pitch": 0.85 + float(h / 7 % 100) / 250.0}
	result.pitch = voice_pitch.get(speaker.to_lower(), result.get("pitch", 1.0))
	return result


func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if data is Dictionary:
		return data
	push_error("Could not read %s (is the JSON valid?)" % path)
	return {}
