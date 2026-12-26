extends Node2D
## Visitors use the same path and porch entrances as the painted streets.

const BirdhouseArt := preload("../birdhouses/birdhouse_view.gd")
const LANDMARKS := preload("res://modules/ponyville/map/landmarks.svg")
const ORCHARD := preload("orchard.svg")
const SCHOOL := preload("school.svg")
const SchoolPaths := preload("school_paths.gd")
const ResidentBird := preload("../birdhouses/resident_bird.gd")
const SCHOOL_SITES := {
	&"tree": Vector2(210, 235), &"garden": Vector2(174, 372), &"fence": Vector2(210, 503),
}
const PATH_SITE := Vector2(36, 220)
const DOORS := [
	Vector2(210, 146), Vector2(347, 176), Vector2(350, 318), Vector2(345, 454),
	Vector2(210, 503), Vector2(75, 454), Vector2(70, 318), Vector2(73, 176),
]
const STOPS := [
	Vector2(210, 171), Vector2(279, 196), Vector2(301, 295), Vector2(282, 388),
	Vector2(210, 409), Vector2(138, 388), Vector2(119, 295), Vector2(141, 196),
]
# The five porches stand off the main path, leaving the fountain walk free.
const SQUARE := [
	Vector2(210, 178), Vector2(253, 195), Vector2(286, 286), Vector2(251, 369),
	Vector2(210, 376), Vector2(169, 369), Vector2(143, 286), Vector2(167, 195),
]
const PORCHES := {
	1: Vector2(302, 185), 3: Vector2(300, 394), 5: Vector2(120, 394),
	6: Vector2(106, 333), 7: Vector2(118, 185),
}
const FARM_ROAD := [
	Vector2(210, 160), Vector2(253, 204), Vector2(295, 342), Vector2(253, 461),
	Vector2(210, 488), Vector2(167, 461), Vector2(125, 342), Vector2(167, 204),
]
const FARM_PORCHES := {
	1: Vector2(311, 213), 3: Vector2(311, 469), 5: Vector2(109, 469), 7: Vector2(109, 213),
}
# Sky, grass, leaf shade, path and central illustration.
const PALETTES := {
	&"ponyville": ["b98cde", "c6e7a0", "66af8a", "ffdfa4", 0],
	&"orchard": ["ffac8c", "eedf91", "8bb867", "ffd292", 1],
	&"school": ["78c3ed", "a9e3b1", "4db0a1", "fff0bc", 2],
	&"forest": ["563f80", "72ad97", "386277", "d9c58f", 3],
	&"clouds": ["609ee5", "dcfaff", "9fb6ef", "fffef4", 4],
	&"hope": ["f38bbd", "f9c5b7", "a084bb", "fff2ce", 5],
	&"crystal": ["393171", "b6c1f3", "6864a8", "ebf4ff", 0],
}
const DISPLAYS := {
	&"birdhouse": Vector2(26, 220), &"flags": Vector2(210, 44),
	&"kite": Vector2(382, 44), &"stone": Vector2(170, 339),
	&"bouquet": Vector2(244, 337), &"glass": Vector2(388, 209),
	&"lantern": Vector2(36, 490), &"pendant": Vector2(388, 494),
}

var region: StringName
var route := Curve2D.new()
var distances: Array[float] = []
var _slots: Array = []
var _garlands := 0
var _decor: Array[StringName] = []
var _birdhouse: BirdhouseArt
var _birdhouse_id := &""
var _birdhouse_site := &""
var _preview := false
var _bird: ResidentBird
var _school := SchoolPaths.new()
var _icons: Dictionary[StringName, Texture2D] = {}
var _rng := RandomNumberGenerator.new()
@onready var _bridges: Array[Sprite2D] = [$West, $East]


func _build_roads() -> void:
	route.clear_points()
	distances.clear()
	var points := STOPS
	if region == &"ponyville":
		points = SQUARE
	elif region == &"orchard":
		points = FARM_ROAD
	for i in points.size() + 1:
		var tangent: Vector2 = (points[(i + 1) % 8] - points[(i - 1) % 8]) * 0.18
		route.add_point(points[i % 8], -tangent, tangent)
		distances.append(route.get_baked_length())


func door(slot: int) -> Vector2:
	return SchoolPaths.DOORS[slot] if region == &"school" else DOORS[slot]


func porch(slot: int) -> Vector2:
	if region == &"school":
		return SchoolPaths.PORCHES[slot]
	if region == &"orchard":
		return FARM_PORCHES[slot]
	return PORCHES[slot] if region == &"ponyville" else STOPS[slot]


func path_between(origin: int, destination: int) -> Curve2D:
	if region == &"school":
		return _school.path_between(origin, destination)
	# Leave the porch, take the shorter arc around the landmark and stop beside the host.
	var length := route.get_baked_length()
	var start := distances[origin]
	var arc := wrapf(distances[destination] - start, -0.5 * length, 0.5 * length)
	var has_porch := region in [&"ponyville", &"orchard"]
	var travel := absf(arc) - (0.0 if has_porch else 39.0)
	var path := Curve2D.new()
	if has_porch:
		path.add_point(porch(origin))
	var segments := ceili(travel / 5.0)
	for i in segments + 1:
		var offset := start + signf(arc) * travel * i / segments
		path.add_point(route.sample_baked(wrapf(offset, 0.0, length), true))
	return path


func crossing(at: Vector2, phase: float) -> Vector2:
	# Only the deck under the guest dips. Keep hooves and shadow on its surface.
	for bridge in _bridges:
		var centre: Vector2 = FARM_ROAD[6 if bridge == $West else 2]
		var weight := 1.0 - smoothstep(5.0, 29.0, at.distance_to(centre))
		var dip := weight * (1.45 + cos(2 * phase))
		bridge.position = centre + Vector2(0, dip)
		bridge.rotation = weight * 0.045 * sin(phase)
		at.y += dip
	return at


func _ready() -> void:
	# Canvas draw commands only keep the texture RID. The map stays in the tree
	# during visits, so it can retain the small shared icons for the whole town.
	for item: StringName in WorldCatalog.FOOD.keys() + WorldCatalog.ITEMS.keys() + [&"basket"]:
		_icons[item] = load("res://modules/ponyville/items/%s.svg" % item)


func paint(area: StringName, slots: Array, decor: Array[StringName], dressed: int, site := &"", preview := &"") -> void:
	if region != area:
		region = area
		_build_roads()
		for bridge in _bridges:
			bridge.visible = region == &"orchard"
	if region == &"orchard":
		crossing(Vector2.ZERO, 0)
	_garlands = dressed if area == &"ponyville" else 0
	_slots = slots
	_decor = decor
	_preview = not preview.is_empty()
	_birdhouse_site = site if not site.is_empty() else BirdhouseCatalog.default_site(region)
	_update_birdhouse(preview)
	queue_redraw()


func site_point(site: StringName) -> Vector2:
	return SCHOOL_SITES.get(site, PATH_SITE) if region == &"school" else PATH_SITE


func _update_birdhouse(preview: StringName) -> void:
	var chosen := preview
	if chosen.is_empty():
		for item in _decor:
			if BirdhouseCatalog.is_design(item):
				chosen = item
				break
	if chosen.is_empty():
		_birdhouse_id = &""
		if is_instance_valid(_birdhouse):
			_birdhouse.hide()
		return
	if not is_instance_valid(_birdhouse):
		_birdhouse = BirdhouseArt.new()
		add_child(_birdhouse)
		_birdhouse.size = Vector2(54, 60)
		_bird = ResidentBird.new()
		_birdhouse.add_child(_bird)
	if chosen != _birdhouse_id:
		_birdhouse_id = chosen
		var design := BirdhouseCatalog.design(chosen)
		_birdhouse.configure(design.x, design.y, design.z)
	_birdhouse.position = site_point(_birdhouse_site) - _birdhouse.size / 2
	_bird.visible = not _preview
	_birdhouse.show()


func update_bird(hour: float, elapsed: float) -> void:
	if is_instance_valid(_bird) and _birdhouse.visible and _bird.visible:
		_bird.present(hour, elapsed)


func _school_roads(color: Color) -> void:
	var shade := color.lerp(Color("8f5466"), 0.29)
	for i in 3:
		var stroke: Color = [shade, color.lightened(0.38), color][i]
		var width: float = [31.0, 27.0, 21.0][i]
		for loop in _school.loops:
			draw_polyline(loop.get_baked_points(), stroke, width, true)
		for slot: int in _slots:
			var start := _school.junction(slot)
			draw_polyline([start, porch(slot), door(slot) - Vector2(0, 12)], stroke, width * 0.72, true)
			draw_circle(start, width * 0.52, stroke, true, -1, true)
		draw_circle(SchoolPaths.CROSS, width * 0.62, stroke, true, -1, true)
	for loop in _school.loops:
		for i in range(10, int(loop.get_baked_length()) - 10, 15):
			var point := loop.sample_baked(i)
			if point.distance_to(SchoolPaths.CROSS) > 25:
				draw_line(point, loop.sample_baked(i + 5), Color("ffffffa2"), 2, true)


func _skyline(sky: Color, lawn: Color, foliage: Color) -> void:
	var twilight := region in [&"crystal", &"forest"]
	var haze := sky.lightened(0.39) if twilight else Color("fff0d6")
	for i in 12:
		var x := i * 38 - 8
		var tint := haze.lerp(foliage, _rng.randf_range(0.12, 0.55))
		var y := _rng.randf_range(56.0, 89.0)
		if region == &"crystal":
			draw_colored_polygon([Vector2(x - 34, 120), Vector2(x, y - 25), Vector2(x + 54, 120)], tint)
		else:
			draw_circle(Vector2(x, y + 44), 45, tint)
	draw_polygon([Vector2(0, 109), Vector2(420, 109), Vector2(420, 600), Vector2(0, 600)],
			[lawn.lightened(0.36), lawn.lightened(0.36), lawn, lawn])
	for i in 17:
		draw_circle(Vector2(i * 28 - 14, 108 + 9 * sin(i * 0.74)), 23, lawn.lightened(0.36))
	for i in 170:
		var p := Vector2(_rng.randf_range(0, 420), _rng.randf_range(112, 550))
		if i % 4:
			draw_line(p, p + Vector2(4, -2), Color(foliage, 0.25), 1.4, true)
			draw_line(p, p + Vector2(-2, -3), Color(foliage, 0.25), 1.4, true)
		else:
			var blossom := Color("fff5cd") if i % 8 else Color("ffafb9")
			for petal in 5:
				draw_circle(p + Vector2.from_angle(petal * TAU / 5.0) * 2.2, 1.8, blossom, true, -1, true)
			draw_circle(p, 1.4, Color("eeb35e"))


func _hedges(foliage: Color) -> void:
	if region == &"clouds":
		foliage = Color("eaefff")
	for i in 48:
		var p := Vector2(_rng.randf_range(-15, 435), _rng.randf_range(553, 623))
		if i < 32:
			p = Vector2(-12 if i % 2 else 432, 117 + 29 * floori(i / 2.0))
		var radius := _rng.randf_range(20, 42)
		var leaf := foliage.lightened(_rng.randf_range(0.0, 0.35))
		draw_circle(p, radius + 2, foliage.darkened(0.13), true, -1, true)
		draw_circle(p, radius, leaf, true, -1, true)
		draw_arc(p, radius - 4, 3.8, 5.3, 10, leaf.lightened(0.35), 3, true)
		if region == &"orchard":
			draw_circle(p + Vector2(0, -9), 5, Color("fa7375"), true, -1, true)


func _roads(color: Color) -> void:
	if region == &"school":
		_school_roads(color)
		return
	var points := route.get_baked_points()
	var shade := color.lerp(Color("8f5466"), 0.29)
	for i in 3:
		var stroke: Color = [shade, color.lightened(0.38), color][i]
		var width: float = [31.0, 27.0, 21.0][i]
		draw_polyline(points, stroke, width, true)
		for slot: int in _slots:
			var end: Vector2 = DOORS[slot] - Vector2(0, 12)
			var start := route.sample_baked(distances[slot])
			if region == &"orchard" or (region == &"ponyville" and PORCHES.has(slot)):
				draw_polyline([start, porch(slot), end], stroke, width * 0.72, true)
				draw_circle(start, width * 0.57, stroke, true, -1, true)
			else:
				draw_line(start, end, stroke, width * 0.69, true)
	if region == &"orchard":
		# Twin wheel tracks on the same curves that guide the walkers.
		for side in [-6, 6]:
			var track := PackedVector2Array()
			for i in range(0, ceili(route.get_baked_length()), 4):
				var t := route.sample_baked_with_rotation(i, true)
				track.append(t.origin + t.y * side)
			track.append(track[0])
			draw_polyline(track, Color("dd965c80"), 2.0, true)
		return
	for i in range(0, int(route.get_baked_length()), 15):
		var p := route.sample_baked(i)
		draw_line(p, route.sample_baked(i + 5), Color.WHITE * Color(1, 1, 1, 0.67), 2.2, true)


func _draw() -> void:
	if region.is_empty():
		return
	_rng.seed = region.hash()
	var palette: Array = PALETTES[region]
	var foliage := Color(palette[2])
	_skyline(Color(palette[0]), Color(palette[1]), foliage)
	_hedges(foliage)
	_roads(Color(palette[3]))
	if region == &"orchard":
		draw_texture_rect(ORCHARD, Rect2(0, 0, 420, 600), false)
	elif region == &"school":
		draw_texture_rect(SCHOOL, Rect2(0, 0, 420, 600), false)
	else:
		var cell: int = palette[4]
		var source := Rect2((cell % 3) * 360, floori(cell / 3.0) * 360, 360, 360)
		var tint := Color("cceaff") if region == &"crystal" else Color.WHITE
		draw_texture_rect_region(LANDMARKS, Rect2(147, 212, 126, 126), source, tint)
	for i in _garlands:
		var centre := 70 + 140 * i
		draw_arc(Vector2(centre, -102), 126, 0.98, 2.16, 24, Color("fff5bf"), 2, true)
		for offset in [-48, -25, 0, 25, 48]:
			var bulb := Vector2(centre + offset, sqrt(126 * 126 - offset * offset) - 102)
			draw_circle(bulb, 6, Color("fff9d273"), true, -1, true)
			draw_circle(bulb, 3, Color("fffccd"), true, -1, true)
	for item in _decor:
		if DISPLAYS.has(item):
			draw_texture_rect(_icons[item], Rect2(DISPLAYS[item] - Vector2(20, 20), Vector2(40, 40)), false)

	if _preview:
		for site: StringName in BirdhouseCatalog.sites(region):
			var centre := site_point(site)
			var selected := site == _birdhouse_site
			draw_circle(centre, 34, Color("fff7dbb8") if selected else Color("fff7df95"), true, -1, true)
			draw_arc(centre, 34, 0, TAU, 48, Color("b76b83") if selected else Color("fff9e9"), 3, true)
			if not selected:
				draw_line(centre - Vector2(9, 0), centre + Vector2(9, 0), Color("a9607f"), 3, true)
				draw_line(centre - Vector2(0, 9), centre + Vector2(0, 9), Color("a9607f"), 3, true)
