class_name JointScene
extends Resource
## One shared entry for every participant. The first meeting has zero stars.

@export var title: String
@export var participants: Array[StringName]
@export var stars: int
## The session preloads the catalog. Only the viewer needs the full-size texture.
@export_file("*.png") var photo_path: String
@export_multiline var description: String
