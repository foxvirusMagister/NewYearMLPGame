class_name PonyCard
extends Resource
## Portrait and album copy are authored together. Index zero is the first meeting.

@export var id: StringName
@export var display_name: String
@export var portrait: Texture2D
@export var portrait_region: Rect2i
@export var green_screen := false
@export var moonlit := false
@export var place: String
@export var character: PackedStringArray
@export var memories: PackedStringArray
