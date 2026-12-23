extends Node2D
## A short exchange over the pair. All poses follow the session's visit clock.

const HEART := preload("res://modules/collection/art/heart.svg")
const STAR := preload("res://modules/collection/art/star.svg")
const CAKE := preload("../items/cupcake.svg")
const BOW := preload("../items/bow.svg")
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
var _gift: Texture2D
var _direction := 1.0


func nod(time: float) -> float:
	if time < 0:
		return 0.0
	var t := fmod(time, 4.0)
	return smoothstep(0.0, 0.4, t) - smoothstep(0.4, 1.0, t)


func show_visit(guest: StringName, host: StringName, middle: Vector2, close: bool, time: float) -> void:
	position = middle
	_close = close
	_box = guest == &"pinkie_pie" and host == &"rarity"
	_gift = GIFTS.get(guest, HEART)
	_direction = 1.0 if middle.x > 210 else -1.0
	_time = time
	queue_redraw()


func _icon(texture: Texture2D, point: Vector2, width: float) -> void:
	draw_texture_rect(texture, Rect2(point - Vector2.ONE * (width / 2), Vector2.ONE * width), false)


func _draw() -> void:
	var rise := sin(_time * 2.4)
	if not _close:
		_icon(HEART, Vector2(0, -21 + rise), 17)
		return
	var centre := Vector2(0, -81 + 1.2 * rise)
	draw_set_transform(centre)
	draw_colored_polygon([Vector2(-6, 12), Vector2(0, 21), Vector2(6, 12)], Color("fff7ec"))
	draw_circle(Vector2.ZERO, 17.5, Color("874363"), true, -1, true)
	draw_circle(Vector2.ZERO, 16.7, Color("fff7ec"), true, -1, true)
	draw_circle(Vector2.ZERO, 14.8, Color("ffe6ed"), true, -1, true)
	var t := fmod(_time, 7.5)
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
