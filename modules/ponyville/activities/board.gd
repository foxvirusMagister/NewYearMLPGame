extends Control
## Boards draw their own art. Actual Buttons keep the illustrated tap targets keyboard accessible.

signal solved(design: int)
signal note(pitch: int)

const BERRY := Color("983664")
const INK := Color("563466")
const PINK := Color("ff81a8")
const LILAC := Color("b497eb")
const GOLD := Color("ffc664")
const MINT := Color("52c9ac")
const BLUE := Color("6dc7f2")
const CREAM := Color("fff3d4")
const WHITE := Color("fffdfb")
const SHADOW := Color("a13c6a30")
const COLORS := [PINK, BLUE, GOLD, MINT, LILAC]
const STAR := preload("res://modules/collection/art/star.svg")
const HEART := preload("res://modules/collection/art/heart.svg")
const LETTER := preload("res://modules/collection/art/envelope.svg")
const BUNNY := preload("res://modules/collection/envelope/bunny.svg")
const CENTER := Vector2(188, 236)
const SCALE_NOTES := [60, 62, 64, 67, 69, 72, 74, 76]

var host: StringName
var hint: Label
var progress: Label
var step := 0
var done := false
var busy := false
var pattern := 0
var rng := RandomNumberGenerator.new()
var _buttons: Dictionary[int, Button] = {}


func _ready() -> void:
	rng.randomize()
	prepare()
	refresh()


func prepare() -> void:
	pass


func refresh() -> void:
	var focus_id := -1
	for id: int in _buttons:
		if _buttons[id].has_focus():
			focus_id = id
	_buttons.clear()
	for node in get_children():
		node.hide()
		node.queue_free()
	build()
	if _buttons.has(focus_id):
		_buttons[focus_id].grab_focus()
	elif not _buttons.is_empty() and is_visible_in_tree():
		_buttons.values().front().grab_focus()
	queue_redraw()


func build() -> void:
	pass


func choose(_index: int) -> void:
	pass


func act(index: int) -> void:
	if not done and not busy and _buttons.has(index):
		choose(index)


func win(message: String) -> void:
	if done:
		return
	done = true
	for button: Button in _buttons.values():
		button.hide()
	hint.text = message
	progress.text = "Готово!"
	queue_redraw()
	solved.emit(pattern)


func prompt(message: String, count: int, subject := "Шаг") -> void:
	hint.text = message
	progress.text = "%s %d из %d" % [subject, mini(step + 1, count), count]


func target(index: int, center: Vector2, dimensions: Vector2, description: String, text := "", style: StringName = &"") -> Button:
	var button := Button.new()
	button.name = "Choice%d" % index
	button.text = text
	button.accessibility_name = description
	button.theme_type_variation = style
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(act.bind(index))
	button.position = center - dimensions * 0.5
	button.size = dimensions
	add_child(button)
	_buttons[index] = button
	return button


func action(index: int, text: String, y := 406.0) -> void:
	target(index, Vector2(188, y), Vector2(300, 54), text, text, &"FooterButton")


func choices(labels: Array, y := 403.0, first := 0) -> void:
	var width := 348.0 / labels.size()
	for i in labels.size():
		var label: String = labels[i]
		var button := target(first + i, Vector2(14 + width * (i + 0.5), y), Vector2(width - 8, 52), label, label, &"AlbumTab")
		button.add_theme_font_size_override("font_size", 15)


func caption(text: String, center: Vector2, width := 340.0, font_size := 17, color := INK) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"Heading"
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.size = Vector2(width, 54)
	label.position = center - label.size * 0.5
	add_child(label)
	return label


func chime(index: int) -> void:
	note.emit(SCALE_NOTES[posmod(index, SCALE_NOTES.size())])


func box(center: Vector2, dimensions: Vector2, fill: Color, rim := WHITE, radius := 16, stroke := 3) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.border_color = rim
	style.set_border_width_all(stroke)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 3)
	style.shadow_color = SHADOW
	draw_style_box(style, Rect2(center - dimensions / 2, dimensions))


func disc(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center + Vector2(0, 3), radius + 3, SHADOW, true, -1.0, true)
	draw_circle(center, radius + 3, WHITE, true, -1.0, true)
	draw_circle(center, radius, color.darkened(0.13), true, -1.0, true)
	draw_circle(center + Vector2(0, -1), radius - 2, color, true, -1.0, true)
	draw_arc(center, radius - 5, -2.6, -1.85, 16, Color(1, 1, 1, 0.6), 2.5, true)


func oval(center: Vector2, radii: Vector2, color: Color, filled := true, stroke := 2.0) -> void:
	draw_set_transform(center, 0, Vector2(1.0, radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x, color, filled, stroke if not filled else -1.0, true)
	draw_set_transform(Vector2.ZERO)


func picture(texture: Texture2D, center: Vector2, extent: float, color := Color.WHITE) -> void:
	var dimensions := texture.get_size() * extent / maxf(texture.get_width(), texture.get_height())
	draw_texture_rect(texture, Rect2(center - dimensions * 0.5, dimensions), false, color)


func star(center: Vector2, extent: float) -> void:
	picture(STAR, center, extent)


func item(id: String, center: Vector2, extent: float) -> void:
	picture(load("res://modules/ponyville/items/%s.svg" % id), center, extent)


func line(points: Array, color: Color, width := 3.0) -> void:
	draw_polyline(PackedVector2Array(points), color, width, true)


func polygon(points: Array, fill: Color, rim := BERRY, width := 3.0) -> void:
	draw_colored_polygon(PackedVector2Array(points), fill)
	line(points + [points[0]], rim, width)
