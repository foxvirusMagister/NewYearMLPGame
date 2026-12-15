class_name JointScene
extends Resource
## One shared entry for every participant. The first meeting has zero stars.

@export var title: String
@export var participants: Array[StringName]
@export var stars: int
@export var photo: Texture2D
@export_multiline var description: String
