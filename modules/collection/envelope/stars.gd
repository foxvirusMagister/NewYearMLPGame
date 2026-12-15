extends Control
## Distant constellations drift as a unit. Nearby streaks cross the screen in under a second.

const SPARK := preload("spark.svg")
const HAZE := preload("haze.svg")
const CONSTELLATIONS := [
	[Vector2(47, 138), Vector2(87, 113), Vector2(121, 124), Vector2(145, 157),
		Vector2(201, 176), Vector2(184, 211), Vector2(138, 194), Vector2(145, 157)],
	[Vector2(292, 238), Vector2(309, 196), Vector2(340, 228), Vector2(379, 191), Vector2(389, 256)],
	[Vector2(64, 747), Vector2(86, 707), Vector2(119, 730), Vector2(145, 700),
		Vector2(179, 724), Vector2(133, 804), Vector2(64, 747)],
	[Vector2(282, 823), Vector2(330, 783), Vector2(346, 718), Vector2(399, 747),
		Vector2(330, 783), Vector2(372, 842)],
]

var travel := 0.0
var _stars: Array[Vector4] = []
var _streaks: Array[Vector4] = []


func _ready() -> void:
	# Cosmetic randomness must not affect the session's card draws.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3245
	for i in 210:
		_stars.append(Vector4(rng.randf() * 440, rng.randf() * 1020, rng.randf(), rng.randf() * TAU))
	for side in [-1, 1]:
		for i in 26:
			var inset := pow(rng.randf(), 1.5) * 99.0
			_streaks.append(Vector4(220 + side * (220 - inset), rng.randf(), rng.randf(), rng.randf()))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(440, 956))
	for points in CONSTELLATIONS:
		var offset := Vector2(0, wrapf(points[0].y + travel * 15.0, -125, 1081) - points[0].y)
		draw_polyline(Transform2D(0.0, offset) * PackedVector2Array(points), Color(1, 0.95, 0.89, 0.51), 1.25, true)
		for point: Vector2 in points:
			_glint(point + offset, 17 + 5 * sin(point.x + travel * 2.1), 1.0)

	for i in _stars.size():
		var star := _stars[i]
		var pos := Vector2(star.x, wrapf(star.y + travel * (21 + 55 * star.z), -32, 988))
		var pulse := 0.67 + 0.32 * sin(star.w + travel * (1.6 + star.z))
		if i < 36:
			_glint(pos, (9 + 27 * star.z) * pulse, pulse)
		elif i < 64:
			var extent := Vector2.ONE * (18 + star.z * 50)
			draw_texture_rect(HAZE, Rect2(pos - extent * 0.5, extent), false, Color(1, 0.85, 0.89, pulse * 0.36))
		else:
			draw_circle(pos, 0.6 + 1.35 * star.z, Color(1, 0.96, 0.85, pulse), true, -1, true)

	for line in _streaks:
		var length := 130.0 + 350.0 * line.w
		var y := fposmod(line.y + travel * (0.75 + line.z * 0.96), 1.0) * (956.0 + length) - length
		var opacity := smoothstep(113.0, 210.0, absf(line.x - 220)) * (0.33 + 0.56 * line.z)
		var width := 5.0 + 13.0 * line.z
		draw_texture_rect(HAZE, Rect2(line.x - width * 0.5, y, width, length), false, Color(1, 1, 1, opacity))


func _glint(pos: Vector2, width: float, alpha: float) -> void:
	var extent := Vector2.ONE * width
	draw_texture_rect(SPARK, Rect2(pos - extent * 0.5, extent), false, Color(1, 1, 1, alpha))
