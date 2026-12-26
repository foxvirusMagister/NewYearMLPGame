extends Control
## A postcard retains the selected house, site illustration and light at the moment of the story.

const Art := preload("birdhouse_view.gd")
const Bird := preload("resident_bird.gd")
const Daylight := preload("../environment/daylight.gd")
const PAPER := preload("postcard.svg")
const PLACES := preload("postcard_sites.svg")
var _scene: Dictionary
var _tint := Color.WHITE
var _night := 0.0
var _art: Art


func present(snapshot: Dictionary) -> void:
	_scene = snapshot.duplicate()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 380
	var light := Daylight.new()
	light.update_time(_scene.hour, Color("78c3ed"))
	_tint = light.tint.lerp(Color.WHITE, 0.38)
	_night = light.lamplight
	light.free()
	_art = Art.new()
	var design := BirdhouseCatalog.design(_scene.design)
	_art.configure(design.x, design.y, design.z)
	add_child(_art)
	_art.modulate = _tint
	var bird := Bird.new()
	_art.add_child(bird)
	bird.present(_scene.hour, 0.0)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_art.size = Vector2(178, 190) * minf(size.x / 390.0, size.y / 380.0)
	_art.position = Vector2(size.x * 0.55, size.y * 0.38) - _art.size / 2
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(PAPER, Rect2(Vector2.ZERO, size), false, _tint)
	var place := BirdhouseCatalog.SCHOOL_SITES.keys().find(_scene.site)
	draw_texture_rect_region(PLACES, Rect2(Vector2.ZERO, size), Rect2(place * 780, 0, 780, 760), _tint)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color.TRANSPARENT
	frame.border_color = Color("fff7e9")
	frame.set_border_width_all(7)
	frame.set_corner_radius_all(27)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	if _night > 0.02:
		var moon := Vector2(size.x * 0.77, size.y * 0.24)
		for radius in [30.0, 23.0, 17.0]:
			draw_circle(moon, radius, Color(1, 0.94, 0.82, _night * 0.12), true, -1, true)
		draw_circle(moon, 14, Color(1, 0.97, 0.85, _night * 0.95), true, -1, true)
		for i in 5:
			var point := Vector2(size.x * (0.57 + (i * 13 % 34) / 100.0), size.y * (0.07 + (i * 7 % 27) / 100.0))
			draw_circle(point, 1.8, Color(1, 0.98, 0.87, _night * 0.8), true, -1, true)
