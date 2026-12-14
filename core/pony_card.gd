class_name PonyCard
extends Resource
## Portrait and album copy are authored together. Index zero is the first meeting.

@export var id: StringName
@export var display_name: String
@export var portrait: Texture2D
@export var portrait_region: Rect2i
@export var green_screen := false
@export var place: String
@export_multiline var character: String
@export var memories: PackedStringArray
@export var partners: Array[StringName]
## -1 is undiscovered. An owned card can earn four stars after its first meeting.
@export_range(-1, 4) var starting_stars := -1
@export var starts_favorite := false
