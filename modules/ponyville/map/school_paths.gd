extends RefCounted
## Two loops meet at the chalk sun. The same baked curves paint and guide walks.

const CROSS := Vector2(210, 301)
const POINTS := [
	[CROSS, Vector2(127, 247), Vector2(143, 196), Vector2(210, 180), Vector2(277, 196), Vector2(293, 247)],
	[CROSS, Vector2(295, 352), Vector2(270, 414), Vector2(210, 453), Vector2(150, 414), Vector2(125, 352)],
]
const STOPS := {0: Vector2i(0, 3), 6: Vector2i(0, 1), 2: Vector2i(0, 5), 3: Vector2i(1, 2), 5: Vector2i(1, 4)}
const PORCHES := {0: Vector2(210, 134), 6: Vector2(78, 259), 2: Vector2(342, 259), 3: Vector2(334, 457), 5: Vector2(86, 457)}
const DOORS := {0: Vector2(210, 119), 6: Vector2(70, 234), 2: Vector2(350, 234), 3: Vector2(345, 454), 5: Vector2(75, 454)}

var loops: Array[Curve2D] = []
var stops: Array[PackedFloat32Array] = []


func _init() -> void:
	for points: Array in POINTS:
		var curve := Curve2D.new()
		var offsets := PackedFloat32Array()
		for i in points.size() + 1:
			var index := i % points.size()
			var tangent: Vector2 = (points[(index + 1) % points.size()] - points[posmod(index - 1, points.size())]) * 0.18
			if index == 0:
				tangent = Vector2.ZERO
			curve.add_point(points[index], -tangent, tangent)
			offsets.append(curve.get_baked_length())
		loops.append(curve)
		stops.append(offsets)


func junction(slot: int) -> Vector2:
	var location: Vector2i = STOPS[slot]
	return POINTS[location.x][location.y]


func path_between(origin: int, destination: int) -> Curve2D:
	var a: Vector2i = STOPS[origin]
	var b: Vector2i = STOPS[destination]
	var path := Curve2D.new()
	path.add_point(PORCHES[origin])
	var start := stops[a.x][a.y]
	var finish := stops[b.x][b.y]
	if a.x == b.x:
		_append_arc(path, a.x, start, finish)
	else:
		_append_arc(path, a.x, start, 0)
		_append_arc(path, b.x, 0, finish)
	return path


func _append_arc(path: Curve2D, loop: int, start: float, finish: float) -> void:
	var curve := loops[loop]
	var length := curve.get_baked_length()
	var arc := wrapf(finish - start, -length * 0.5, length * 0.5)
	var segments := maxi(1, ceili(absf(arc) / 4.0))
	for i in segments + 1:
		var point := curve.sample_baked(wrapf(start + arc * i / segments, 0.0, length), true)
		if path.get_point_position(path.point_count - 1).distance_to(point) > 0.05:
			path.add_point(point)
