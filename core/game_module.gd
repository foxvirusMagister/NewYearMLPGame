class_name GameModule
extends ScrollContainer
## Root of a feature screen. The host injects its session before tree entry,
## so modules can connect signals and build their view in _ready().

signal leave_requested
signal system_back_changed

## Leave empty at the root of the game to keep the platform's default behavior.
var system_back: Callable:
	set(action):
		if system_back != action:
			system_back = action
			system_back_changed.emit()

@export var full_screen := false
var has_other_modules := false

@export var module_id: StringName
@export var tab_title: String
var session: GameSession
