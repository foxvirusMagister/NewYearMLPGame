extends Node2D
## Decorative light follows the world clock; the small motions use real seconds.

const HALO := preload("res://modules/collection/envelope/haze.svg")
const SPARK := preload("res://modules/collection/envelope/spark.svg")
const MUSHROOMS := [Vector2(48, 302), Vector2(63, 321), Vector2(369, 290), Vector2(359, 318), Vector2(194, 371), Vector2(224, 371)]
const CRYSTALS := [Vector2(41, 301), Vector2(377, 301), Vector2(165, 363), Vector2(255, 363)]

var _region: StringName
var _light := 0.0
var _elapsed := 0.0


func present(region: StringName, strength: float, elapsed: float) -> void:
	_region = region
	_light = clampf(strength, 0.0, 1.0)
	_elapsed = elapsed
	queue_redraw()


func _draw() -> void:
	if _light <= 0.0:
		return
	match _region:
		&"ponyville":
			_reflections(Vector2(210, 301), 20.0)
			for point in [Vector2(159, 345), Vector2(261, 345)]:
				_lantern(point)
			_fireflies(5, Color("ffe6a4"))
		&"orchard":
			_reflections(Vector2(210, 337), 48.0)
			_fireflies(16, Color("fff0a1"))
		&"school":
			_school_lights()
		&"forest":
			for i in MUSHROOMS.size():
				_mushroom(MUSHROOMS[i], 0.8 + (i % 3) * 0.17, i)
			_fireflies(7, Color("b9f4ce"))
		&"clouds":
			_stardust()
		&"hope":
			_mosaic()
		&"crystal":
			for i in CRYSTALS.size():
				_crystal(CRYSTALS[i], i)
			_reflections(Vector2(210, 301), 23.0)


func _pulse(phase: float, speed := 0.9) -> float:
	return 0.65 + 0.35 * sin(_elapsed * speed + phase)


func _glow(point: Vector2, width: float, color: Color, strength: float) -> void:
	draw_texture_rect(HALO, Rect2(point - Vector2.ONE * width / 2, Vector2.ONE * width), false, Color(color, _light * strength))


func _spark(point: Vector2, width: float, color: Color, strength: float) -> void:
	draw_texture_rect(SPARK, Rect2(point - Vector2.ONE * width / 2, Vector2.ONE * width), false, Color(color, _light * strength))


func _lantern(base: Vector2) -> void:
	var point := base - Vector2(0, 20)
	var gold := Color("ffdb9c")
	draw_line(base, point, Color(0.39, 0.24, 0.39, _light * 0.8), 3, true)
	_glow(point, 49, gold, 0.57 * _pulse(base.x))
	draw_rect(Rect2(point - Vector2(4, 6), Vector2(8, 12)), Color(gold, _light * 0.88))
	draw_line(point + Vector2(-5, -6), point + Vector2(5, -6), Color("825574", _light), 2, true)
	draw_line(point + Vector2(-5, 6), point + Vector2(5, 6), Color("825574", _light), 2, true)


func _fireflies(count: int, color: Color) -> void:
	for i in count:
		var x := 17.0 + (i * 13 % 34) if i % 2 == 0 else 369.0 + (i * 17 % 34)
		var y := 210.0 + (i * 79 % 340)
		var point := Vector2(x, y) + Vector2(6.0 * sin(_elapsed * 0.7 + i), 8.0 * sin(_elapsed * 0.53 + i * 2.0))
		var opacity := pow(_pulse(i * 2.1, 1.65), 2)
		_glow(point, 21, color, opacity * 0.63)
		draw_circle(point, 1.5, Color(color, _light * opacity), true, -1, true)


func _school_lights() -> void:
	# A short strand along the front of the club tree's canopy.
	var cord := PackedVector2Array()
	for i in 7:
		var x := i * 13.0 - 39.0
		var point := Vector2(210 + x, 205 + 12 * sin(i * PI / 6))
		cord.append(point)
	draw_polyline(cord, Color("9b745c", _light * 0.8), 1.3, true)
	for i in cord.size():
		var color := Color("ffe4a3") if i % 2 == 0 else Color("ffc5de")
		_glow(cord[i], 29, color, 0.65 * _pulse(i * 0.6))
		draw_circle(cord[i], 2.8, Color(color, _light), true, -1, true)
	_fireflies(4, Color("fff3bc"))


func _mushroom(base: Vector2, scale: float, phase: float) -> void:
	var cap := base - Vector2(0, 6 * scale)
	var color := Color("a9f6c6") if int(phase) % 2 == 0 else Color("d4c2ff")
	_glow(cap, 40 * scale, color, 0.68 * _pulse(phase))
	draw_line(base, cap, Color("e6e5cb", _light * 0.85), 2.5 * scale, true)
	draw_set_transform(cap, 0, Vector2(scale, scale * 0.62))
	draw_circle(Vector2.ZERO, 7, Color(color, _light * 0.85), true, -1, true)
	draw_arc(Vector2.ZERO, 6.0, PI, TAU, 15, Color("fff9e6", _light * 0.9), 1.4, true)
	draw_set_transform(Vector2.ZERO)


func _stardust() -> void:
	for i in 15:
		var centre := Vector2(27 + (i * 83 % 365), 68 + (i * 47 % 370))
		var point := centre + Vector2(8 * sin(_elapsed * 0.31 + i), 4 * cos(_elapsed * 0.47 + i))
		var opacity := pow(_pulse(i * 1.9, 0.8), 2)
		_spark(point, 12 + (i % 3) * 5, Color("e4edff"), opacity * 0.84)


func _mosaic() -> void:
	var colors := [Color("ffb9cf"), Color("ffdca0"), Color("c3f4db"), Color("b9d8ff"), Color("e2beff"), Color("ffe1af")]
	for i in 6:
		var point := Vector2(210, 275) + Vector2.from_angle(i * TAU / 6 - PI / 2) * 33
		_glow(point, 36, colors[i], 0.53 * _pulse(i * 0.6))
		_spark(point, 15, colors[i], 0.7 * _pulse(i * 0.6))
	_fireflies(5, Color("ffcde0"))


func _crystal(base: Vector2, index: int) -> void:
	var color := Color("b5ddff") if index % 2 == 0 else Color("e0c3ff")
	var tip := base - Vector2(0, 20)
	_glow(tip, 49, color, 0.61 * _pulse(index))
	draw_colored_polygon([base + Vector2(-6, -3), tip + Vector2(-5, 7), tip, tip + Vector2(6, 8), base + Vector2(6, -3), base], Color(color, _light * 0.74))
	draw_line(tip, base, Color("f5edff", _light * 0.85), 1.5, true)
	_spark(tip, 16, color, _pulse(index, 0.7))


func _reflections(center: Vector2, width: float) -> void:
	for i in 5:
		var point := center + Vector2(sin(i * 5.0 + _elapsed * 0.65) * width * 0.35, (i - 2) * 3.0)
		var size := width * (0.18 + 0.14 * sin(i * 3.4 + _elapsed))
		draw_line(point - Vector2(size, 0), point + Vector2(size, 0),
			Color(0.86, 0.91, 1.0, _light * 0.38), 1.8, true)
