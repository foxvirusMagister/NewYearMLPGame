extends Node2D
## A shared grid bends the entire silhouette, including the mane and the neck.
## Sheet, crop in pixels, neck, tail root, gaps between hooves, optional wing.
## Landmarks use percentages of the crop. An empty sheet uses the album portrait.
const POSES := {
	&"apple_bloom": ["hill", Rect2(688, 22, 461, 584), Vector2(70, 55), Vector2(39, 58), Vector3(38, 52, 68)],
	&"applejack": ["farm", Rect2(76, 34, 463, 554), Vector2(69, 51), Vector2(40, 52), Vector3(36, 52, 68)],
	&"babs_seed": ["farm", Rect2(731, 686, 414, 525), Vector2(67, 52), Vector2(32, 53), Vector3(32, 50, 67)],
	&"big_macintosh": ["farm", Rect2(692, 53, 469, 535), Vector2(68, 47), Vector2(31, 50), Vector3(28, 46, 63)],
	&"chrysalis": ["crystal", Rect2(644, 637, 551, 572), Vector2(74, 44), Vector2(41, 54), Vector3(40, 57, 71), Vector2(66, 54)],
	&"daisy": ["hope", Rect2(70, 684, 455, 510), Vector2(70, 46), Vector2(39, 52), Vector3(38, 56, 71)],
	&"daring_do": ["hope", Rect2(654, 678, 510, 519), Vector2(70, 47), Vector2(40, 51), Vector3(40, 56, 69), Vector2(65, 58)],
	&"derpy": ["hope", Rect2(666, 28, 477, 547), Vector2(70, 51), Vector2(40, 55), Vector3(41, 57, 71), Vector2(66, 61)],
	&"diamond_tiara": ["hill", Rect2(689, 639, 485, 593), Vector2(71, 54), Vector2(40, 54), Vector3(39, 53, 69)],
	&"discord": ["", Rect2(), Vector2(46, 38), Vector2(43, 77), Vector3(0, 56, 0)],
	&"flash_sentry": ["crystal", Rect2(42, 89, 519, 495), Vector2(70, 39), Vector2(36, 44), Vector3(37, 54, 70), Vector2(65, 52)],
	&"fleetfoot": ["clouds", Rect2(652, 663, 541, 536), Vector2(75, 49), Vector2(40, 51), Vector3(41, 56, 71), Vector2(66, 55)],
	&"fluttershy": ["forest", Rect2(53, 46, 649, 620), Vector2(69, 49), Vector2(41, 52), Vector3(40, 54, 65), Vector2(61, 58)],
	&"granny_smith": ["farm", Rect2(88, 666, 441, 548), Vector2(71, 49), Vector2(30, 52), Vector3(28, 48, 66)],
	&"maud_pie": ["forest", Rect2(1509, 44, 597, 623), Vector2(69, 47), Vector2(39, 51), Vector3(35, 51, 65)],
	&"mayor_mare": ["town", Rect2(83, 647, 467, 550), Vector2(72, 50), Vector2(37, 57), Vector3(38, 55, 71)],
	&"nightmare_moon": ["crystal", Rect2(28, 670, 580, 539), Vector2(69, 40), Vector2(43, 48), Vector3(40, 55, 69), Vector2(65, 53)],
	&"petunia_petals": ["hope", Rect2(78, 65, 464, 509), Vector2(66, 51), Vector2(35, 53), Vector3(35, 52, 66)],
	&"pinkie_pie": ["town", Rect2(664, 18, 533, 571), Vector2(71, 51), Vector2(37, 52), Vector3(38, 52, 65)],
	&"rainbow_dash": ["clouds", Rect2(52, 29, 520, 559), Vector2(71, 50), Vector2(37, 52), Vector3(39, 54, 67), Vector2(62, 58)],
	&"rarity": ["", Rect2(), Vector2(65, 45), Vector2(42, 50), Vector3(35, 49, 62)],
	&"snails": ["", Rect2(), Vector2(49, 47), Vector2(70, 50), Vector3(42, 53, 67)],
	&"soarin": ["clouds", Rect2(40, 677, 547, 522), Vector2(72, 45), Vector2(39, 50), Vector3(41, 57, 72), Vector2(66, 54)],
	&"sombra": ["crystal", Rect2(687, 30, 486, 555), Vector2(72, 43), Vector2(34, 50), Vector3(35, 52, 69)],
	&"spike": ["", Rect2(), Vector2(53, 56), Vector2(32, 74), Vector3(0, 51, 0)],
	&"spitfire": ["clouds", Rect2(648, 48, 542, 540), Vector2(75, 49), Vector2(42, 50), Vector3(42, 57, 70), Vector2(67, 57)],
	&"starlight_glimmer": ["hill", Rect2(75, 12, 496, 596), Vector2(70, 53), Vector2(42, 54), Vector3(39, 54, 71)],
	&"sunset_shimmer": ["town", Rect2(687, 637, 482, 561), Vector2(65, 49), Vector2(37, 51), Vector3(34, 50, 64)],
	&"sweetie_belle": ["hill", Rect2(57, 639, 497, 591), Vector2(72, 53), Vector2(40, 55), Vector3(40, 55, 71)],
	&"twilight_sparkle": ["town", Rect2(31, 28, 541, 559), Vector2(70, 50), Vector2(38, 51), Vector3(42, 55, 69), Vector2(69, 58)],
	&"zecora": ["forest", Rect2(792, 15, 597, 651), Vector2(70, 45), Vector2(35, 51), Vector3(38, 55, 68)],
}
const COLUMNS := 32
const ROWS := 24

var _body: Bone2D
var _head: Bone2D
var _tail: Bone2D
var _wing: Bone2D
var _legs: Array[Bone2D] = []
var _walking := false
var _facing := 1.0
var _reach := 0.0


func setup(card: PonyCard) -> void:
	var pose_data: Array = POSES[card.id]
	var sheet: String = pose_data[0]
	var skin := Polygon2D.new()
	skin.name = "Portrait"
	var crop: Rect2 = pose_data[1]
	if sheet.is_empty():
		skin.texture = card.portrait
		crop = Rect2(card.portrait_region)
		if not crop.has_area():
			crop = Rect2(Vector2.ZERO, card.portrait.get_size())
	else:
		skin.texture = load("res://modules/ponyville/map/poses/%s.png" % sheet)
	var key := ShaderMaterial.new()
	key.shader = AlbumCard.KEY
	key.set_shader_parameter("green_screen", sheet.is_empty() and card.green_screen)
	key.set_shader_parameter("thumbnail", true)
	skin.material = key

	var size := crop.size * minf(54.0 / crop.size.y, 52.0 / crop.size.x)
	var origin := Vector2(-size.x * 0.5, -size.y)
	var neck: Vector2 = pose_data[2] / 100.0
	var tail: Vector2 = pose_data[3] / 100.0
	var gaps: Vector3 = pose_data[4] / 100.0
	var wing: Vector2 = pose_data[5] / 100.0 if pose_data.size() > 5 else Vector2.ZERO
	# The body leads from tail to chest, independent of where the eyes look.
	_facing = signf(neck.x - tail.x)
	_reach = size.x * (0.024 if gaps.x > 0 else 0.033)
	var rig := Skeleton2D.new()
	rig.name = "Rig"
	add_child(rig)
	_body = _bone(rig, "Body", Vector2.ZERO)
	_head = _bone(_body, "Head", origin + size * neck)
	_tail = _bone(_body, "Tail", origin + size * tail)
	var bones := [_body, _head, _tail]
	# Spike and Discord only need the middle gap between two feet.
	var centres := [gaps.y - 0.11, gaps.y + 0.11]
	if gaps.x > 0:
		centres = [gaps.x - 0.065, (gaps.x + gaps.y) / 2, (gaps.y + gaps.z) / 2, gaps.z + 0.065]
	for x: float in centres:
		var leg := _bone(_body, "Leg%d" % _legs.size(), origin + size * Vector2(x, 0.68))
		_legs.append(leg)
		bones.append(leg)
	if wing != Vector2.ZERO:
		_wing = _bone(_body, "Wing", origin + size * wing)
		bones.append(_wing)

	var points := PackedVector2Array()
	var pixels := PackedVector2Array()
	var cells := []
	var weights: Array[PackedFloat32Array] = []
	for i in bones.size():
		weights.append(PackedFloat32Array())
	for y in ROWS + 1:
		for x in COLUMNS + 1:
			var uv := Vector2(float(x) / COLUMNS, float(y) / ROWS)
			points.append(origin + size * uv)
			pixels.append(crop.position + crop.size * uv)
			_bind(weights, uv, neck, tail, gaps, wing)
			if x and y:
				var k := points.size() - 1
				cells.append(PackedInt32Array([k - COLUMNS - 2, k - COLUMNS - 1, k, k - 1]))
	skin.polygon = points
	skin.uv = pixels
	skin.polygons = cells
	skin.skeleton = ^"../Rig"
	for i in bones.size():
		skin.add_bone(rig.get_path_to(bones[i]), weights[i])
	add_child(skin)


func _bone(parent: Node2D, label: String, anchor: Vector2) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = label
	bone.set_autocalculate_length_and_angle(false)
	bone.position = anchor
	bone.rest = bone.transform
	parent.add_child(bone)
	return bone


func _bind(weights: Array[PackedFloat32Array], uv: Vector2, neck: Vector2, tail: Vector2, gaps: Vector3, wing: Vector2) -> void:
	var head := smoothstep(-0.09, 0.11, neck.y - uv.y) * smoothstep(-0.23, -0.02, (uv.x - neck.x) * _facing)
	var rest := 1.0 - head
	if _wing:
		var flap := rest * smoothstep(0.0, 0.22, (wing.x - uv.x) * _facing) * (1.0 - smoothstep(0.04, 0.16, absf(wing.y - uv.y)))
		weights[-1].append(flap)
		rest -= flap
	var sway := rest * smoothstep(0.0, 0.17, (tail.x - uv.x) * _facing) * smoothstep(-0.24, 0.0, uv.y - tail.y)
	rest -= sway
	var feet := rest * smoothstep(0.64, 0.94, uv.y)
	weights[0].append(rest - feet)
	weights[1].append(head)
	weights[2].append(sway)
	# Split at the gaps, keeping the outline of each hoof together.
	var right := feet * smoothstep(gaps.y - 0.055, gaps.y + 0.055, uv.x)
	var left := feet - right
	if _legs.size() == 2:
		weights[3].append(left)
		weights[4].append(right)
	else:
		var inner := left * smoothstep(gaps.x - 0.06, gaps.x + 0.06, uv.x)
		var outer := right * smoothstep(gaps.z - 0.06, gaps.z + 0.06, uv.x)
		weights[3].append(left - inner)
		weights[4].append(inner)
		weights[5].append(right - outer)
		weights[6].append(outer)


func pose(at: Vector2, facing: float, stride: float, walking: bool, time: float, nod: float) -> void:
	position = at
	scale.x = _facing * facing
	_walking = walking
	var phase := stride if walking else time * 2.0
	var lift := 0.85 * absf(sin(phase)) if walking else 0.0
	_body.position.y = -lift
	_head.rotation = _facing * (0.092 * nod + 0.026 * sin(phase + 0.6))
	_tail.rotation = 0.085 * sin(phase - 1.1) + 0.05 * nod
	if _wing:
		_wing.rotation = _facing * 0.065 * sin(phase - 0.4)
	# Opposite feet alternate. The second pair follows a quarter cycle later.
	for i in _legs.size():
		var beat := phase + (i % 2) * PI - (PI / 2 if i >= 2 else 0.0)
		var step := Vector2.ZERO
		if walking:
			step.x = -_facing * _reach * cos(beat)
			step.y = lift - 2.45 * maxf(0.0, sin(beat))
		_legs[i].position = _legs[i].rest.origin + step
