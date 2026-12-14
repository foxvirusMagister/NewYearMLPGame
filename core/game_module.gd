class_name GameModule
extends ScrollContainer
## Root of a feature screen. The host injects its session before tree entry,
## so modules can connect signals and build their view in _ready().

signal leave_requested

@export var full_screen := false
var has_other_modules := false

@export var module_id: StringName
@export var tab_title: String
var session: GameSession
