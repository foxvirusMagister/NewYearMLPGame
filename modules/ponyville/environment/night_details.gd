extends Node2D
## A small transparent layer over the terrain. Decorations never receive input.

var _region: StringName
var _light := 0.0
var _elapsed := 0.0


func present(region: StringName, strength: float, elapsed: float) -> void:
	_region = region
	_light = strength
	_elapsed = elapsed
	queue_redraw()


func _draw() -> void:
	if _light < 0.005:
		return
	if _region == &"orchard":
		_reflections(Vector2(210, 337), 48.0)
	elif _region == &"ponyville":
		_reflections(Vector2(210, 301), 20.0)
	var count := 12 if _region in [&"orchard", &"forest"] else 7
	for i in count:
		var x := 17.0 + (i * 13 % 34) if i % 2 == 0 else 369.0 + (i * 17 % 34)
		var y := 210.0 + (i * 79 % 340)
		var point := Vector2(x, y) + Vector2(6.0 * sin(_elapsed * 0.7 + i), 8.0 * sin(_elapsed * 0.53 + i * 2.0))
		var opacity := _light * (0.25 + 0.75 * pow(0.5 + 0.5 * sin(_elapsed * 1.65 + i * 2.1), 2))
		var color := Color("e2d4ff") if _region in [&"clouds", &"crystal"] else Color("fff3ac")
		for radius in [6.0, 3.5]:
			draw_circle(point, radius, Color(color, opacity * 0.11), true, -1, true)
		draw_circle(point, 1.5, Color(color, opacity), true, -1, true)


func _reflections(center: Vector2, width: float) -> void:
	for i in 5:
		var point := center + Vector2(sin(i * 5.0 + _elapsed * 0.65) * width * 0.35, (i - 2) * 3.0)
		var size := width * (0.18 + 0.14 * sin(i * 3.4 + _elapsed))
		draw_line(point - Vector2(size, 0), point + Vector2(size, 0),
			Color(0.86, 0.91, 1.0, _light * 0.38), 1.8, true)
