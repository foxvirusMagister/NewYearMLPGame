extends Node2D
## The sky is independent of the static landscape. All values meet at midnight.

# Hour, zenith, horizon, surface light, window brightness.
const CLOUD := preload("cloud.svg")
const LIGHT := [
	[0.0, "34325f", "7877ac", "777db6", 1.0],
	[4.0, "3b396c", "8985bd", "8791c4", 0.9],
	[6.0, "927bb7", "ffd4c0", "e4b7c8", 0.35],
	[8.0, "9ed5ed", "fff0cf", "fff2df", 0.0],
	[12.0, "85c9f0", "fff9dd", "ffffff", 0.0],
	[16.0, "a9c5e8", "ffe5ae", "fff0d3", 0.0],
	[18.0, "a87bc2", "ffba98", "f9c4a0", 0.15],
	[20.0, "57518b", "c6a0cf", "a6a0cf", 0.85],
	[24.0, "34325f", "7877ac", "777db6", 1.0],
]
var hour := 10.0
var tint := Color.WHITE
var lamplight := 0.0
var _zenith := Color.WHITE
var _horizon := Color.WHITE


func update_time(value: float, sky: Color) -> void:
	hour = fposmod(value, 24.0)
	for i in range(1, LIGHT.size()):
		var end: Array = LIGHT[i]
		if hour > end[0]:
			continue
		var start: Array = LIGHT[i - 1]
		var blend := smoothstep(float(start[0]), float(end[0]), hour)
		_zenith = Color(start[1]).lerp(Color(end[1]), blend)
		_horizon = Color(start[2]).lerp(Color(end[2]), blend)
		tint = Color(start[3]).lerp(Color(end[3]), blend)
		lamplight = lerpf(start[4], end[4], blend)
		break
	# Each region retains its own palette, including the cooler forest and crystal sky.
	_zenith = _zenith.lerp(sky, 0.28)
	_horizon = _horizon.lerp(sky.lightened(0.55), 0.14)
	queue_redraw()


func _draw() -> void:
	draw_polygon([Vector2.ZERO, Vector2(420, 0), Vector2(420, 126), Vector2(0, 126)],
		[_zenith, _zenith, _horizon, _horizon])
	var stars := smoothstep(0.35, 0.95, lamplight)
	for i in 30:
		var point := Vector2(11 + (i * 137 % 399), 8 + (i * 37 % 76))
		var radius := 1.6 if i % 7 == 0 else 0.85
		draw_circle(point, radius, Color(1, 0.96, 0.86, stars * 0.8), true, -1, true)
	_celestial(hour, false)
	_celestial(fposmod(hour + 12.0, 24.0), true)
	for i in 3:
		# A complete wrap occurs offscreen. Drift advances with the world clock.
		var x := fposmod(hour * (520.0 / 24.0) + i * 173.0, 520.0) - 50.0
		var y := 30.0 + i * 16.0
		var cloud := _horizon.lerp(Color.WHITE, 0.4)
		cloud.a = lerpf(0.75, 0.32, lamplight)
		var width := 61.0 + i * 9.0
		draw_texture_rect(CLOUD, Rect2(x - width / 2.0, y - 11.0, width, width * 0.4167), false, cloud)


func _celestial(time: float, moon: bool) -> void:
	var progress := (time - 5.0) / 14.0
	if progress < 0.0 or progress > 1.0:
		return
	var elevation := sin(progress * PI)
	var centre := Vector2(22 + progress * 376, 89 - 58 * elevation)
	var alpha := smoothstep(0.0, 0.16, elevation)
	var light := Color("e6e9ff") if moon else Color("fff3bc")
	for i in range(8, 0, -1):
		draw_circle(centre, 16 + i * 4, Color(light, alpha * 0.035), true, -1, true)
	if moon:
		# The inner arc shares the outer crescent's tips. No opaque sky-coloured disc.
		var crescent := PackedVector2Array()
		for i in 33:
			var angle := lerpf(-PI * 0.38, PI * 0.80, i / 32.0) + PI * 0.72
			crescent.append(centre + Vector2.from_angle(angle) * 16.0)
		var tip_a := crescent[-1]
		var tip_b := crescent[0]
		var control := centre + Vector2(-10, 0)
		for i in range(1, 25):
			var t := i / 24.0
			crescent.append(tip_a.lerp(control, t).lerp(control.lerp(tip_b, t), t))
		draw_colored_polygon(crescent, Color(light, alpha))
	else:
		draw_circle(centre, 16, Color(light, alpha), true, -1, true)
