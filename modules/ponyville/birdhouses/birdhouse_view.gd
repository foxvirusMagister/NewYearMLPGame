extends Control
## One composited illustration shared by the workshop, bag and town. The atlas
## stays intact; the part mask and tint shader reveal or recolour real painted surfaces.

const MODELS := preload("models.png")
const PARTS := preload("parts.svg")
const ORNAMENTS := preload("ornaments.svg")
const ROBIN := preload("robin.svg")
const PAINT := preload("paint.gdshader")
const RECTS := [
	Rect2(91, 17, 384, 426), Rect2(545, 17, 428, 431), Rect2(1042, 16, 405, 431),
	Rect2(125, 450, 278, 545), Rect2(512, 515, 457, 479), Rect2(1017, 521, 441, 471),
]
# Each model's unscaled atlas rectangles for body, roof and perch.
const DETAIL_RECTS := [
	[Rect2(125, 148, 323, 294), Rect2(91, 17, 384, 284), Rect2(169, 311, 87, 48)],
	[Rect2(590, 96, 338, 348), Rect2(545, 17, 428, 248), Rect2(646, 306, 84, 49)],
	[Rect2(1096, 191, 294, 254), Rect2(1042, 16, 405, 256), Rect2(1148, 320, 86, 47)],
	[Rect2(136, 687, 255, 308), Rect2(125, 450, 278, 287), Rect2(195, 821, 80, 41)],
	[Rect2(550, 567, 370, 427), Rect2(512, 515, 457, 263), Rect2(629, 773, 84, 44)],
	[Rect2(1056, 672, 377, 321), Rect2(1017, 521, 441, 275), Rect2(1102, 833, 112, 55)],
]
const BASES := ["c75b3e", "d67986", "c54632", "557ba1", "9c6038", "a6a044"]
const COLORS := [
	["c75b3e", "c96d9d", "619bc2", "72b091"],
	["d67986", "e69a72", "a494ce", "89ac90"],
	["c54632", "d58a53", "6575ac", "77984d"],
	["557ba1", "bf7b9d", "8b75b5", "499d9e"],
	["9c6038", "ba6d46", "6685a4", "77966b"],
	["a6a044", "c184a4", "65a0c1", "79ac95"],
]
const DECOR_POINT := [
	Vector2(301, 368), Vector2(792, 273), Vector2(1283, 368),
	Vector2(318, 857), Vector2(748, 864), Vector2(1252, 891),
]

const PERCH_POINT := [
	Vector2(193, 330), Vector2(669, 324), Vector2(1171, 337),
	Vector2(215, 831), Vector2(650, 786), Vector2(1127, 849),
]
const ROOF_POINT := [
	Vector2(268, 110), Vector2(778, 48), Vector2(1227, 58),
	Vector2(304, 588), Vector2(785, 540), Vector2(1221, 596),
]

var _model := 0
var _palette := 0
var _decor := -1
var _part := -1
var _crop := false
var _coverage := 1.0
var _picture: TextureRect
var _ornament: TextureRect


func configure(model: int, palette: int, decor: int, part := -1, crop := false, coverage := 1.0) -> void:
	_model = model
	_palette = palette
	_decor = decor
	_part = part
	_crop = crop
	_coverage = coverage
	if is_node_ready():
		apply()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture = TextureRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_picture)
	_ornament = TextureRect.new()
	_ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_ornament)
	resized.connect(_layout)
	apply()


static func palette_color(model: int, palette: int) -> Color:
	return Color(COLORS[model][palette])


static func texture_region(source: Texture2D, area: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = source
	texture.region = area
	texture.filter_clip = true
	return texture


func _region() -> Rect2:
	return DETAIL_RECTS[_model][_part] if _crop and _part >= 0 else RECTS[_model]


func apply() -> void:
	_picture.texture = texture_region(MODELS, _region())
	var material := ShaderMaterial.new()
	material.shader = PAINT
	material.set_shader_parameter("part_mask", PARTS)
	material.set_shader_parameter("part", _part)
	material.set_shader_parameter("original_color", _palette == 0)
	material.set_shader_parameter("preserve_spots", _model == 2)
	var base := Color(BASES[_model])
	var chosen := palette_color(_model, _palette)
	material.set_shader_parameter("base_color", Vector3(base.r, base.g, base.b))
	material.set_shader_parameter("paint_color", Vector3(chosen.r, chosen.g, chosen.b))
	var roof: Rect2 = DETAIL_RECTS[_model][1]
	material.set_shader_parameter("paint_range", Vector2(roof.position.x, roof.end.x) / MODELS.get_width())
	material.set_shader_parameter("coverage", _coverage)
	_picture.material = material
	_ornament.visible = _decor >= 0 and _part == -1
	if _ornament.visible:
		_ornament.texture = texture_region(ORNAMENTS, Rect2(_decor * 96, 0, 96, 96))
	_layout()


func set_coverage(value: float) -> void:
	_coverage = clampf(value, 0, 1)
	if _picture:
		_picture.material.set_shader_parameter("coverage", _coverage)


func invite_bird() -> void:
	var bird := TextureRect.new()
	bird.texture = ROBIN
	bird.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bird.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bird)
	var area := _region()
	var factor := _picture.size.y / area.size.y
	var extent := maxf(area.size.x, area.size.y) * 0.19 * factor
	bird.size = Vector2.ONE * extent
	var origin := _picture.position - area.position * factor - Vector2(extent * 0.45, extent * 0.91)
	var roof: Vector2 = origin + ROOF_POINT[_model] * factor
	var perch: Vector2 = origin + PERCH_POINT[_model] * factor
	var start := roof + Vector2(-extent * 1.8, -extent * 0.65)
	bird.position = start
	bird.modulate.a = 0.0
	var motion := create_tween().bind_node(bird)
	motion.tween_property(bird, "modulate:a", 1.0, 0.2)
	motion.parallel().tween_method(_bird_hop.bind(bird, start, roof, extent * 0.55), 0.0, 1.0, 0.48)
	motion.tween_interval(0.35)
	motion.tween_method(_bird_hop.bind(bird, roof, perch, extent * 0.58), 0.0, 1.0, 0.55)


func _bird_hop(fraction: float, bird: TextureRect, start: Vector2, end: Vector2, height: float) -> void:
	bird.position = start.lerp(end, fraction) - Vector2(0, sin(fraction * PI) * height)


func _layout() -> void:
	if not _picture or size.x <= 0 or size.y <= 0:
		return
	var area := _region()
	var factor := minf(size.x / area.size.x, size.y / area.size.y)
	_picture.size = area.size * factor
	_picture.position = (size - _picture.size) / 2.0
	if _ornament.visible:
		var extent := maxf(area.size.x, area.size.y) * 0.137 * factor
		_ornament.size = Vector2.ONE * extent
		_ornament.position = _picture.position + (DECOR_POINT[_model] - area.position) * factor - _ornament.size / 2.0


func bird_anchor(roof: bool) -> Vector2:
	var area := _region()
	var factor := _picture.size.y / area.size.y
	var point: Vector2 = ROOF_POINT[_model] if roof else PERCH_POINT[_model]
	return _picture.position + (point - area.position) * factor
