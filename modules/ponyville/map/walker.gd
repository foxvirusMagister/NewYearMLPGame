extends Node2D
## Map-scale figures. Each piece samples the original card inside its portrait region.
## Coordinates below use a 400-unit-wide portrait, with no change to the album art.

const COATS := {
	&"pinkie_pie": ["f6b6d2", "cd608b", "ed4364"],
	&"rarity": ["edf3f3", "997aaa", "dfa333"],
	&"twilight_sparkle": ["d8a6e2", "85528f", "405fae"],
	&"mayor_mare": ["e3b57d", "946141", "008d92"],
	&"spike": ["bd85be", "754c86", "e64e39"],
}

var _head: Polygon2D
var _tail: Polygon2D
var _wing: Polygon2D
var _portrait: TextureRect
var _card: PonyCard
var _coat: Color
var _ink: Color
var _trim: Color
var _key: ShaderMaterial
var _step := 0.0
var _bob := 0.0
var _greeting := 0.0
var _walking := false
var _dragon := false


func setup(card: PonyCard) -> void:
	_card = card
	if not COATS.has(card.id):
		_portrait = TextureRect.new()
		_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_portrait.size = Vector2(45, 45)
		_portrait.position = Vector2(-22.5, -42)
		_portrait.pivot_offset = -_portrait.position
		AlbumCard.set_portrait(_portrait, card, false)
		_portrait.material.set_shader_parameter("thumbnail", true)
		add_child(_portrait)
		return
	var colors: Array = COATS[card.id]
	_coat = Color(colors[0])
	_ink = Color(colors[1])
	_trim = Color(colors[2])
	_key = ShaderMaterial.new()
	_key.shader = AlbumCard.KEY
	_key.set_shader_parameter("thumbnail", true)
	_key.set_shader_parameter("green_screen", card.green_screen)
	_cut_pieces()


func _piece(outline: PackedVector2Array, pivot: Vector2, width: float, behind := false) -> Polygon2D:
	var piece := Polygon2D.new()
	var crop := Rect2(_card.portrait_region)
	var pixels := PackedVector2Array()
	for point in outline:
		pixels.append(crop.position + point * crop.size.x / 400.0)
	piece.texture = _card.portrait
	piece.material = _key
	piece.polygon = outline
	piece.uv = pixels
	piece.offset = -pivot
	piece.scale = Vector2.ONE * width / 400.0
	piece.show_behind_parent = behind
	add_child(piece)
	return piece


func _cut_pieces() -> void:
	match _card.id:
		&"pinkie_pie":
			_head = _piece([Vector2(20, 0), Vector2(280, 0), Vector2(262, 179), Vector2(243, 204), Vector2(219, 219),
				Vector2(201, 254), Vector2(162, 256), Vector2(158, 220), Vector2(134, 219),
				Vector2(140, 200), Vector2(87, 210), Vector2(54, 159), Vector2(23, 136)], Vector2(150, 202), 56)
			_tail = _piece([Vector2(260, 198), Vector2(276, 142), Vector2(400, 140), Vector2(400, 374),
				Vector2(313, 368), Vector2(294, 304), Vector2(266, 225)], Vector2(263, 205), 48, true)
		&"rarity":
			_head = _piece([Vector2(110, 0), Vector2(337, 0), Vector2(322, 195), Vector2(316, 258),
				Vector2(273, 270), Vector2(256, 210), Vector2(225, 200), Vector2(177, 181), Vector2(119, 183)], Vector2(237, 201), 55)
			_tail = _piece([Vector2(34, 176), Vector2(128, 179), Vector2(158, 220), Vector2(144, 239),
				Vector2(108, 271), Vector2(88, 317), Vector2(53, 376), Vector2(0, 387), Vector2(0, 305)],
				Vector2(151, 225), 51, true)
			_tail.scale.x *= -1
		&"twilight_sparkle":
			_head = _piece([Vector2(20, 0), Vector2(259, 0), Vector2(256, 82), Vector2(205, 94),
				Vector2(192, 148), Vector2(160, 182), Vector2(119, 182), Vector2(92, 162),
				Vector2(87, 118), Vector2(31, 119)], Vector2(151, 175), 58)
			_tail = _piece([Vector2(0, 149), Vector2(80, 149), Vector2(143, 179), Vector2(140, 210),
				Vector2(114, 240), Vector2(93, 348), Vector2(0, 319)], Vector2(136, 194), 40, true)
			_tail.scale.x *= -1
			_wing = _piece([Vector2(208, 105), Vector2(365, 24), Vector2(381, 156),
				Vector2(306, 184), Vector2(214, 191)], Vector2(221, 173), 41)
		&"mayor_mare":
			_head = _piece([Vector2(67, 0), Vector2(235, 0), Vector2(234, 136), Vector2(202, 167),
				Vector2(182, 185), Vector2(138, 166), Vector2(106, 174), Vector2(68, 122)], Vector2(162, 166), 60)
			_head.scale.x *= -1
			_tail = _piece([Vector2(0, 129), Vector2(79, 129), Vector2(100, 169), Vector2(100, 181), Vector2(79, 222),
				Vector2(29, 279), Vector2(0, 264)], Vector2(96, 180), 58, true)
			_tail.scale.x *= -1
		&"spike":
			_dragon = true
			_head = _piece([Vector2(0, 0), Vector2(295, 0), Vector2(291, 220), Vector2(304, 266),
				Vector2(256, 307), Vector2(201, 318), Vector2(146, 302), Vector2(0, 278)], Vector2(195, 300), 38)
			_head.scale.x *= -1
			_tail = _piece([Vector2(0, 315), Vector2(126, 332), Vector2(163, 405),
				Vector2(112, 468), Vector2(0, 400)], Vector2(135, 425), 43, true)
			_tail.scale.x *= -1


func pose(at: Vector2, facing: float, stride: float, walking: bool, time: float, nod: float) -> void:
	position = at
	var phase := stride if walking else time * 2.2
	var bob := absf(sin(phase)) * 1.65 if walking else 0.42 * sin(phase)
	if _portrait:
		_portrait.position.y = -42.0 - bob
		_portrait.rotation = 0.05 * cos(phase) - 0.09 * nod
		return
	scale.x = -facing
	_walking = walking
	_step = phase
	_greeting = nod
	_bob = bob
	_head.position = Vector2(-3, -18) if _dragon else Vector2(-9, -23)
	_head.position.y += 1.4 * nod - bob + 0.7
	_head.rotation = 0.045 * sin(phase - 0.6) - 0.18 * nod
	_tail.position = Vector2(4, -10) if _dragon else Vector2(8, -19)
	_tail.position.y -= bob
	_tail.rotation = 0.15 * sin(phase - 1.2) + 0.13 * nod
	if _wing:
		_wing.position = Vector2(-2, -17 - bob)
		_wing.rotation = 0.17 * cos(phase - 0.6) - nod * 0.28
	queue_redraw()


func _oval(at: Vector2, radius: Vector2, color: Color) -> void:
	draw_set_transform(at, 0.0, radius / 25)
	draw_circle(Vector2.ZERO, 25, color, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _leg(hip: Vector2, phase: float, far: bool) -> void:
	# Two feet on the ground through most of the stride. Knees fold on the swing.
	var dx := cos(phase) * 4.6 if _walking else (3.4 if far else -1.4)
	var lift := maxf(0, sin(phase)) * 3.8 if _walking else 0.0
	if not far and hip.x < 0 and not _dragon:
		lift += 5.5 * _greeting
		dx -= 4.5 * _greeting
	var foot := Vector2(hip.x + dx, -0.6 - lift - float(far))
	var knee := hip.lerp(foot, 0.55) + Vector2(lift * (-0.52 if hip.x < 0 else 0.46), 0)
	var leg := PackedVector2Array([hip + Vector2(-2.7, -1), knee + Vector2(-2.1, 0),
		foot + Vector2(-3, -0.8), foot + Vector2(-2.8, 0.35), foot + Vector2(2, 0.35),
		foot + Vector2(2.5, -0.5), knee + Vector2(2.1, 0), hip + Vector2(2.7, -1)])
	var fill := _coat.darkened(0.13) if far else _coat
	draw_colored_polygon(leg, fill)
	draw_polyline(leg, _ink, 0.78, false)


func _arm(centre: Vector2, side: float) -> void:
	var swing := sin(_step) * 2.7 if _walking else _greeting * 3.2
	var elbow := centre + Vector2(side * 6.4, -3.2)
	var hand := elbow + Vector2(-3.2 + swing * side, 5.0 - 4.2 * _greeting)
	draw_line(elbow, hand, _ink, 4.6)
	draw_line(elbow, hand, _coat, 3.5)
	_oval(hand, Vector2(2.5, 2.2), _ink)
	_oval(hand, Vector2(1.9, 1.7), _coat)


func _draw() -> void:
	if not _head:
		return
	var centre := Vector2(0, -15 - _bob)
	if _dragon:
		_leg(centre + Vector2(3, 5), _step, true)
		_leg(centre + Vector2(-3, 5), _step + PI, false)
		_oval(centre, Vector2(8, 10), _ink)
		_oval(centre, Vector2(7, 9), _coat)
		_oval(centre + Vector2(-2, 1), Vector2(4, 7), Color("dcf3a5"))
		_arm(centre, -1)
		_arm(centre, 1)
		draw_line(centre + Vector2(-6, -2), centre + Vector2(6, -2), _trim, 3.0)
		_oval(centre + Vector2(-2, -2), Vector2(1.6, 1.6), Color("ffdb67"))
		return
	_leg(centre + Vector2(-6, 1), _step + PI, true)
	_leg(centre + Vector2(6, 1), _step + 1.5 * PI, true)
	_oval(centre, Vector2(11.9, 7.9), _ink)
	_oval(centre, Vector2(11.0, 7.0), _coat)
	_leg(centre + Vector2(-6, 2), _step, false)
	_leg(centre + Vector2(6, 2), _step + 0.5 * PI, false)
	_oval(centre + Vector2(6, 2), Vector2(4, 4.7), _coat)
	_oval(centre + Vector2(-7, -4), Vector2(6.7, 9.5), _ink)
	_oval(centre + Vector2(-7, -4), Vector2(6, 9.0), _coat)
	draw_arc(centre + Vector2(-7, -7), 7.0, 0.16, 2.6, 14, _trim, 2.8)
	_oval(centre + Vector2(-9, 0), Vector2(1.55, 1.55), Color("fff3a0"))
	_oval(centre + Vector2(6, -2), Vector2(1.3, 1.6), _trim)
	_oval(centre + Vector2(8, -0.7), Vector2(1, 1.2), Color("ffeb9e"))
