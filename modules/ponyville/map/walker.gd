extends Node2D
## A single skinned portrait keeps every contour and accessory from the album.
## Anchors are percentages of the card crop, never of the source file or screen.
## Facing, neck, tail root, gap between supporting legs, optional wing hinge.
const ANCHORS := {
	&"twilight_sparkle": [-1, Vector2(49, 47), Vector2(32, 54), Vector2(51, 65), Vector2(61, 43)],
	&"spike": [1, Vector2(53, 56), Vector2(32, 74), Vector2(51, 80)],
	&"pinkie_pie": [-1, Vector2(40, 49), Vector2(67, 47), Vector2(58, 68)],
	&"rarity": [-1, Vector2(61, 47), Vector2(35, 57), Vector2(52, 69)],
	&"mayor_mare": [1, Vector2(43, 52), Vector2(24, 63), Vector2(32, 70)],
	&"applejack": [1, Vector2(58, 53), Vector2(31, 51), Vector2(42, 69)],
	&"big_macintosh": [1, Vector2(28, 54), Vector2(48, 36), Vector2(24, 70)],
	&"granny_smith": [1, Vector2(53, 49), Vector2(24, 61), Vector2(40, 69)],
	&"babs_seed": [-1, Vector2(40, 52), Vector2(73, 55), Vector2(64, 69)],
	&"starlight_glimmer": [1, Vector2(65, 50), Vector2(33, 54), Vector2(49, 66)],
	&"apple_bloom": [1, Vector2(54, 51), Vector2(31, 60), Vector2(31, 72)],
	&"sweetie_belle": [1, Vector2(60, 53), Vector2(31, 62), Vector2(45, 70)],
	&"diamond_tiara": [1, Vector2(66, 53), Vector2(36, 62), Vector2(54, 71)],
	&"snails": [-1, Vector2(49, 47), Vector2(70, 50), Vector2(54, 61)],
	&"fluttershy": [1, Vector2(61, 52), Vector2(36, 58), Vector2(49, 70), Vector2(46, 51)],
	&"zecora": [1, Vector2(66, 47), Vector2(29, 55), Vector2(48, 70)],
	&"maud_pie": [1, Vector2(56, 61), Vector2(32, 49), Vector2(38, 70)],
	&"discord": [1, Vector2(46, 38), Vector2(43, 77), Vector2(56, 79)],
	&"rainbow_dash": [-1, Vector2(45, 51), Vector2(70, 49), Vector2(60, 71), Vector2(58, 53)],
	&"spitfire": [-1, Vector2(32, 60), Vector2(64, 33), Vector2(26, 72), Vector2(43, 43)],
	&"soarin": [-1, Vector2(38, 57), Vector2(72, 47), Vector2(47, 69), Vector2(50, 49)],
	&"fleetfoot": [1, Vector2(64, 56), Vector2(32, 58), Vector2(46, 73), Vector2(74, 54)],
	&"petunia_petals": [1, Vector2(48, 55), Vector2(24, 61), Vector2(33, 69)],
	&"derpy": [-1, Vector2(42, 53), Vector2(57, 69), Vector2(42, 68), Vector2(58, 54)],
	&"daisy": [1, Vector2(51, 47), Vector2(30, 60), Vector2(36, 65)],
	&"daring_do": [1, Vector2(65, 46), Vector2(27, 55), Vector2(30, 66), Vector2(46, 52)],
	&"sunset_shimmer": [-1, Vector2(42, 47), Vector2(66, 55), Vector2(57, 70)],
	&"flash_sentry": [-1, Vector2(35, 55), Vector2(70, 52), Vector2(54, 70), Vector2(48, 53)],
	&"sombra": [-1, Vector2(35, 47), Vector2(70, 54), Vector2(54, 68)],
	&"nightmare_moon": [-1, Vector2(42, 51), Vector2(68, 51), Vector2(55, 66), Vector2(55, 54)],
	&"chrysalis": [1, Vector2(72, 51), Vector2(38, 58), Vector2(49, 67), Vector2(57, 52)],
}
const FLYING := [&"spitfire", &"soarin", &"fleetfoot", &"daring_do", &"rainbow_dash", &"derpy"]
const COLUMNS := 20
const ROWS := 24

var _body: Bone2D
var _head: Bone2D
var _tail: Bone2D
var _wing: Bone2D
var _left: Bone2D
var _right: Bone2D
var _walking := false
var _flying := false
var _facing := -1.0
var _reach := 0.0


func setup(card: PonyCard) -> void:
	var anchors: Array = ANCHORS[card.id]
	_facing = anchors[0]
	_flying = card.id in FLYING
	var crop := Rect2(card.portrait_region)
	if not crop.has_area():
		crop = Rect2(Vector2.ZERO, card.portrait.get_size())
	var size := crop.size * minf(54.0 / crop.size.y, 52.0 / crop.size.x)
	# Narrow poses need a shorter swing so the grid cannot fold between hooves.
	_reach = size.x * 0.033
	var origin := Vector2(-size.x * 0.5, -size.y)
	var neck: Vector2 = anchors[1] / 100.0
	var tail: Vector2 = anchors[2] / 100.0
	var feet: Vector2 = anchors[3] / 100.0
	var wing: Vector2 = anchors[4] / 100.0 if anchors.size() > 4 else Vector2.ZERO
	var rig := Skeleton2D.new()
	rig.name = "Rig"
	add_child(rig)
	_body = _bone(rig, "Body", Vector2.ZERO)
	_head = _bone(_body, "Head", origin + size * neck)
	_tail = _bone(_body, "Tail", origin + size * tail)
	_left = _bone(_body, "Left", origin + size * feet - Vector2(5, 0))
	_right = _bone(_body, "Right", origin + size * feet + Vector2(5, 0))
	if wing != Vector2.ZERO:
		_wing = _bone(_body, "Wing", origin + size * wing)
	var skin := Polygon2D.new()
	skin.name = "Portrait"
	skin.texture = card.portrait
	var key := ShaderMaterial.new()
	key.shader = AlbumCard.KEY
	key.set_shader_parameter("green_screen", card.green_screen)
	key.set_shader_parameter("thumbnail", true)
	skin.material = key
	var points := PackedVector2Array()
	var pixels := PackedVector2Array()
	var cells := []
	var weights: Array[PackedFloat32Array] = []
	for bone in [_body, _head, _tail, _left, _right, _wing]:
		if bone:
			weights.append(PackedFloat32Array())
	for y in ROWS + 1:
		for x in COLUMNS + 1:
			var uv := Vector2(float(x) / COLUMNS, float(y) / ROWS)
			points.append(origin + size * uv)
			pixels.append(crop.position + crop.size * uv)
			_bind(weights, uv, neck, tail, feet, wing)
			if x and y:
				var k := points.size() - 1
				cells.append(PackedInt32Array([k - COLUMNS - 2, k - COLUMNS - 1, k, k - 1]))
	skin.polygon = points
	skin.uv = pixels
	skin.polygons = cells
	skin.skeleton = ^"../Rig"
	var paths := [^"Body", ^"Body/Head", ^"Body/Tail", ^"Body/Left", ^"Body/Right", ^"Body/Wing"]
	for i in weights.size():
		skin.add_bone(paths[i], weights[i])
	add_child(skin)


func _bone(parent: Node2D, label: String, anchor: Vector2) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = label
	bone.set_autocalculate_length_and_angle(false)
	bone.position = anchor
	bone.rest = bone.transform
	parent.add_child(bone)
	return bone


func _bind(weights: Array[PackedFloat32Array], uv: Vector2, neck: Vector2, tail: Vector2, feet: Vector2, wing: Vector2) -> void:
	# Gradual transfer between bones on one shared grid. The neck has no cut edge.
	var head := smoothstep(-0.09, 0.11, neck.y - uv.y) * smoothstep(-0.23, -0.02, (uv.x - neck.x) * _facing)
	var rest := 1.0 - head
	if wing != Vector2.ZERO:
		var flap := rest * smoothstep(0.0, 0.25, wing.y - uv.y) * smoothstep(-0.14, 0.08, (wing.x - uv.x) * _facing)
		weights[5].append(flap)
		rest -= flap
	var sway := rest * smoothstep(0.0, 0.18, (uv.x - tail.x) * signf(tail.x - 0.5)) * smoothstep(-0.24, 0.0, uv.y - tail.y)
	rest -= sway
	var feet_weight := rest * smoothstep(feet.y - 0.04, 0.94, uv.y)
	var right := feet_weight * smoothstep(feet.x - 0.105, feet.x + 0.105, uv.x)
	weights[0].append(rest - feet_weight)
	weights[1].append(head)
	weights[2].append(sway)
	weights[3].append(feet_weight - right)
	weights[4].append(right)


func pose(at: Vector2, facing: float, stride: float, walking: bool, time: float, nod: float) -> void:
	position = at
	scale.x = _facing * facing
	_walking = walking
	var phase := stride if walking else time * 2.0
	var lift := 0.0
	if _flying:
		lift = 3.5 + 1.7 * sin(phase)
	elif walking:
		lift = 1.15 * absf(sin(phase))
	_body.position.y = -lift
	_head.rotation = _facing * (0.092 * nod + 0.026 * sin(phase + 0.6))
	_tail.rotation = 0.085 * sin(phase - 1.1) + 0.05 * nod
	if _wing:
		_wing.rotation = _facing * (0.12 if _flying else 0.06) * sin(phase - 0.4)
	_plant(_left, phase, lift)
	_plant(_right, phase + PI, lift)


func _plant(leg: Bone2D, phase: float, lift: float) -> void:
	var step := Vector2.ZERO
	if _walking and not _flying:
		step.x = -_facing * _reach * cos(phase)
		step.y = lift - 2.55 * maxf(0.0, sin(phase))
	leg.position = leg.rest.origin + step
