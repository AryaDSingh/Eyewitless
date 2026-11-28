class_name TitleScreen
extends Control
## The first screen: the game title, START, and Settings (opens the Options
## panel, which main.gd owns).

signal start_pressed
signal settings_pressed
## shortcut: "Skip to Case 2" for testing while Case 2 is built; remove before release.
signal skip_pressed

@onready var _start_button: Button = %StartButton
@onready var _settings_button: Button = %SettingsButton


func _ready() -> void:
	hide()
	_start_button.pressed.connect(func():
		if Audio.try_click(self):
			start())
	_settings_button.pressed.connect(func():
		if Audio.try_click(self):
			settings_pressed.emit())
	var skip := Button.new()
	skip.name = "SkipButton"
	skip.text = "Skip to Case 2"
	skip.theme_type_variation = &"TagButton"
	skip.add_theme_font_size_override("font_size", 28)
	skip.position = Vector2(14, 124)  # under the options gear (main.gd's OptionsButton)
	skip.pressed.connect(func():
		if Audio.try_click(self):
			skip_pressed.emit())
	add_child(skip)


## Shows the title screen and waits for START.
func open() -> void:
	show()
	_start_button.grab_focus.call_deferred()
	EventLog.log_event("title_shown")
	await start_pressed


func start() -> void:
	hide()
	start_pressed.emit()
