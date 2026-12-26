extends Node2D
## A short exchange over the pair. All poses follow the session's visit clock.

const HEART := preload("res://modules/collection/art/heart.svg")
const STAR := preload("res://modules/collection/art/star.svg")
const CAKE := preload("../items/cupcake.svg")
const BOW := preload("../items/bow.svg")
const APPLE := preload("../items/apple.svg")
const HARVEST := preload("harvest.svg")
const ROUND_TIME := 7.5
const RELEASE := [0.85, 2.45, 4.05]
const FALL_TIME := 0.85
const GIFTS := {
	&"pinkie_pie": CAKE,
	&"rarity": BOW,
	&"twilight_sparkle": STAR,
	&"spike": preload("../items/pendant.svg"),
	&"mayor_mare": preload("../items/bouquet.svg"),
}

var _time := 0.0
var _close := false
var _box := false
var _orchard := false
var _school := false
var _gift: Texture2D
var _direction := 1.0


func nod(time: float, region: StringName, guest: bool) -> float:
	if region == &"orchard":
		# Guest and host take turns, then catch the last apple together.
		var beat := fmod(time, ROUND_TIME)
		for i in RELEASE.size():
			if i != 2 and guest != (i == 0):
				continue
			var age: float = beat - RELEASE[i]
			if age >= -0.5 and age < FALL_TIME + 0.45:
				var look := smoothstep(-0.5, 0.0, age) - smoothstep(0.0, FALL_TIME, age)
				var catch := smoothstep(0.45, FALL_TIME, age) - smoothstep(FALL_TIME, FALL_TIME + 0.45, age)
				return catch - look
		return 0.0
	if region == &"school":
		var beat := fmod(time + (0.0 if guest else 1.2), 2.4)
		return smoothstep(0.0, 0.3, beat) - smoothstep(0.3, 0.9, beat)
	if not guest:
		time -= 0.8
	if time < 0:
		return 0.0
	var t := fmod(time, 4.0)
	return smoothstep(0.0, 0.4, t) - smoothstep(0.4, 1.0, t)


func show_visit(guest: StringName, host: StringName, middle: Vector2, close: bool, time: float) -> void:
	position = middle
	_close = close
	_box = guest == &"pinkie_pie" and host == &"rarity"
	_orchard = WorldCatalog.region(guest) == &"orchard"
	_school = WorldCatalog.region(guest) == &"school"
	_gift = GIFTS.get(guest, HEART)
	_direction = 1.0 if middle.x > 210 else -1.0
	_time = time
	queue_redraw()


func _icon(texture: Texture2D, point: Vector2, width: float) -> void:
	draw_texture_rect(texture, Rect2(point - Vector2.ONE * (width / 2), Vector2.ONE * width), false)


func _draw() -> void:
	var rise := sin(_time * 2.4)
	if _orchard:
		_harvest(fmod(_time, ROUND_TIME))
		return
	if _school:
		_chalk_sun(fmod(_time, ROUND_TIME))
		return
	if not _close:
		_icon(HEART, Vector2(0, -21 + rise), 17)
		return
	var centre := Vector2(0, -81 + 1.2 * rise)
	draw_set_transform(centre)
	draw_colored_polygon([Vector2(-6, 12), Vector2(0, 21), Vector2(6, 12)], Color("fff7ec"))
	draw_circle(Vector2.ZERO, 17.5, Color("874363"), true, -1, true)
	draw_circle(Vector2.ZERO, 16.7, Color("fff7ec"), true, -1, true)
	draw_circle(Vector2.ZERO, 14.8, Color("ffe6ed"), true, -1, true)
	var t := fmod(_time, ROUND_TIME)
	var progress := smoothstep(0.4, 2.4, t)
	var offset := Vector2(_direction * lerpf(-5, 0, progress), -3 * sin(progress * PI))
	var done := smoothstep(5.8, 6.35, t)
	if _box:
		_icon(CAKE, offset + Vector2(0, -1), 22 * (1 - done))
		# The lid rises around the cupcake, then the bow settles on top.
		var wrap := smoothstep(1.9, 3.2, t) * (1 - done)
		if wrap > 0.05:
			var height := 12.0 * wrap
			draw_rect(Rect2(-10, 10 - height, 20, height), Color("a14170"))
			draw_rect(Rect2(-9, 10 - height, 18, height - 0.6), Color("ff89b6"))
			draw_rect(Rect2(-2, 10 - height, 4, height), Color("ffde83"))
			draw_rect(Rect2(-11, 8 - height, 22, 3), Color("c74880"))
		var tie := smoothstep(3.0, 4.3, t)
		_icon(BOW, Vector2(6.0 * (1 - tie), -10 + 5.5 * tie), 20 * tie * (1 - done))
	else:
		_icon(_gift, offset, (21 + 1.3 * rise) * (1 - done))
	_icon(HEART, Vector2.ZERO, 22 * done)
	for i in 3:
		var angle := i * TAU / 3.0 + _time * 0.55
		_icon(STAR, Vector2.from_angle(angle) * 19, 5.8 + 1.3 * sin(_time * 4 + i))
	draw_set_transform(Vector2.ZERO)


func _harvest(t: float) -> void:
	if not _close:
		_icon(APPLE if t < RELEASE[2] + FALL_TIME else HEART, Vector2(0, -22 + sin(3 * t)), 21)
		return
	var size := smoothstep(0, 0.35, t) - smoothstep(7.05, ROUND_TIME, t)
	if size <= 0.0:
		return
	# The branch lifts after each release. The basket answers each landing.
	var branch := 0.0
	var bounce := 0.0
	for drop: float in RELEASE:
		branch -= 3 * sin(PI * clampf((t - drop) / 0.55, 0, 1))
		bounce += 2.5 * sin(PI * clampf((t - drop - FALL_TIME) / 0.32, 0, 1))
	var top := Vector2(0, -79 + branch)
	draw_set_transform(top, 0, Vector2.ONE * size)
	draw_texture_rect_region(HARVEST, Rect2(-50, -26, 100, 34), Rect2(0, 0, 300, 102))
	var base := Vector2(0, -6 + bounce)
	draw_set_transform(base, 0, Vector2.ONE * size)
	draw_texture_rect_region(HARVEST, Rect2(-20, -18, 40, 35), Rect2(0, 105, 120, 105))
	draw_set_transform(Vector2.ZERO)
	for i in RELEASE.size():
		var side := _direction * (1 if i == 0 else (-1 if i == 1 else 0))
		var u := clampf((t - RELEASE[i]) / FALL_TIME, 0, 1)
		var start := top + Vector2(21 * side, 3 - 2 * side) * size
		var finish := base + Vector2(side * 6, -13 if i == 2 else -5) * size
		var p := start.lerp(finish, u * u)
		p.x = lerpf(start.x, finish.x, smoothstep(0.0, 0.78, u))
		var width := lerpf(18, 15, u) * size
		draw_texture_rect_region(HARVEST, Rect2(p - Vector2.ONE * width / 2, Vector2.ONE * width), Rect2(240, 135, 60, 60))
		var glint := clampf((t - RELEASE[i] - FALL_TIME) / 0.58, 0, 1)
		if glint > 0 and glint < 1:
			for sign_x in [-1, 1]:
				_icon(STAR, finish + Vector2(sign_x * (6 + glint * 5), -14 * glint), 7 * sin(glint * PI))
	draw_set_transform(base, 0, Vector2.ONE * size)
	draw_texture_rect_region(HARVEST, Rect2(-20, -18, 40, 35), Rect2(120, 105, 120, 105))
	draw_set_transform(Vector2.ZERO)
	var cheer := smoothstep(5.1, 5.55, t) - smoothstep(6.7, 7.0, t)
	if cheer > 0:
		_icon(HEART, Vector2(0, -44 - 3 * cheer), 18 * cheer)


func _chalk_sun(t: float) -> void:
	var centre := Vector2(0, -79 if _close else -22)
	var radius := 12.0 if _close else 8.0
	draw_circle(centre, radius + 6, Color("fff5d5e0"), true, -1, true)
	var chalk := Color("eeb660")
	draw_arc(centre, radius * 0.52, -PI * 0.5, -PI * 0.5 + TAU * smoothstep(0.0, 1.1, t), 28, chalk, 2.3, true)
	for i in 8:
		var length := smoothstep(1.0 + i * 0.57, 1.45 + i * 0.57, t)
		var dir := Vector2.from_angle(i * TAU / 8.0)
		var start := centre + dir * radius * 0.72
		draw_line(start, start + dir * radius * 0.38 * length, chalk, 2.2, true)
	if t > 5.7:
		var shine := sin(PI * smoothstep(5.7, 7.5, t))
		_icon(STAR, centre + Vector2(radius, -radius), 12 * shine)
