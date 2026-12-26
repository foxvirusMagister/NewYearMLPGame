extends Node2D
## A small resident follows the sun while its movements use real seconds.

const AWAKE := preload("robin.svg")
const ASLEEP := preload("sleeping_robin.svg")
var _elapsed := 0.0
var rest := 0.0


func present(hour: float, elapsed: float) -> void:
	_elapsed = elapsed
	rest = 1.0 - smoothstep(5.5, 7.5, hour) + smoothstep(18.5, 20.5, hour)
	queue_redraw()


func _draw() -> void:
	var house := get_parent()
	var roof: Vector2 = house.bird_anchor(true)
	var perch: Vector2 = house.bird_anchor(false)
	var phase := fposmod(_elapsed, 12.0)
	var up := smoothstep(3.0, 3.8, phase) - smoothstep(6.6, 7.4, phase)
	var lift := sin(up * PI) * 9.0
	var at := perch.lerp(roof, up) - Vector2(0, lift)
	var extent: float = house.size.y * 0.27
	var bob := sin(_elapsed * 5.0) * 0.5
	at.y -= bob * (1.0 - rest)
	_draw_pose(AWAKE, at.lerp(perch, rest), extent, 1.0 - rest)
	_draw_pose(ASLEEP, perch, extent, rest)


func _draw_pose(texture: Texture2D, at: Vector2, extent: float, opacity: float) -> void:
	if opacity > 0.001:
		draw_texture_rect(texture, Rect2(at - Vector2(extent * 0.45, extent * 0.91), Vector2.ONE * extent), false, Color(1, 1, 1, opacity))
