class_name PonyCard
extends Resource
## Authored card content. Each memory is one level, in unlock order.

@export var id: StringName
@export var display_name: String
@export var portrait: Texture2D
@export var place: String
@export var memories: PackedStringArray
