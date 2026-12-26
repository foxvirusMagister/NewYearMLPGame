extends "../activities/board.gd"
## Choose a blueprint, fit three pieces, paint the roof and save a personal design.

const Art := preload("birdhouse_view.gd")
const BENCH := preload("workbench.svg")
const BRUSH := preload("brush.svg")
const Catalog := preload("res://core/birdhouse_catalog.gd")
const PART_NAMES := ["Корпус", "Крыша", "Жёрдочка"]
const MODEL_LABELS := ["Яблочный", "Весенний", "Грибочек", "Лунный", "Фермерский", "Лесной"]

var model := 0
var palette := 0
var decor := 0
var fitted := 0
var selected := -1
var coats := 0
var _preview: Art
var _paint_next: Button
var _paint_action: Button
var _brush_icon: TextureRect
var _brush_down := false
var _brush_last := Vector2.ZERO
var _paint_tween: Tween


func _draw() -> void:
	if step in [1, 2, 3, 4]:
		draw_texture_rect(BENCH, Rect2(20, 72, 336, 270 if step == 4 else 244), false)


func build() -> void:
	match step:
		0: _blueprints()
		1: _assembly()
		2: _painting()
		3: _ornaments()
		4: _review()
	if step > 0:
		target(90, Vector2(188, 433), Vector2(180, 44), "Вернуться на предыдущий шаг", "На шаг назад")


func _view(parent: Control, bounds: Rect2, part := -1, crop := false, coat := 1.0, ornament := -1, variant := -1) -> Art:
	var art := Art.new()
	art.configure(model if variant < 0 else variant, palette if variant < 0 else 0, ornament, part, crop, coat)
	parent.add_child(art)
	art.position = bounds.position
	art.size = bounds.size
	return art


func _label_on(parent: Control, text: String, bounds: Rect2, color := INK) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = bounds.position
	label.size = bounds.size


func _blueprints() -> void:
	prompt("Выбери чертёж своего скворечника.", 5)
	for i in Catalog.MODELS.size():
		var column := i % 3
		var row := floori(float(i) / 3)
		var button := target(i, Vector2(69 + column * 119, 142 + row * 137), Vector2(111, 130),
			Catalog.NAMES[i], "", &"ActivityTab")
		button.toggle_mode = true
		button.set_pressed_no_signal(i == model)
		_view(button, Rect2(7, 5, 97, 99), -1, false, 1.0, -1, i)
		_label_on(button, MODEL_LABELS[i], Rect2(0, 100, 111, 25), Color.WHITE if model == i else INK)
	action(10, "Выбрать чертёж", 379)


func _assembly() -> void:
	var next := mini(fitted, PART_NAMES.size() - 1)
	prompt("Все детали на месте!" if fitted == 3 else "Возьми «%s» и примерь к чертежу." % PART_NAMES[next], 5)
	var work := target(30, Vector2(188, 203), Vector2(220, 244), "Примерить выбранную деталь")
	work.flat = true
	work.set_drag_forwarding(Callable(), _can_drop, _drop)
	var ghost := _view(work, Rect2(0, 0, 220, 244), -1, false, 0.0)
	ghost.modulate = Color(0.75, 0.62, 0.7, 0.23)
	for i in fitted:
		_view(work, Rect2(0, 0, 220, 244), i, false, 0.0)
	if fitted < 3:
		for i in 3:
			var button := target(20 + i, Vector2(69 + i * 119, 359), Vector2(111, 77), PART_NAMES[i], "", &"ActivityTab")
			button.toggle_mode = true
			button.set_pressed_no_signal(selected == i)
			button.disabled = i < fitted
			if i < fitted:
				_label_on(button, "Готово", Rect2(0, 17, 111, 30))
			else:
				_view(button, Rect2(10, 4, 91, 48), i, true, 0.0)
				_label_on(button, PART_NAMES[i], Rect2(0, 50, 111, 24), Color.WHITE if selected == i else INK)
				button.set_drag_forwarding(_drag_piece.bind(i, button), Callable(), Callable())
	else:
		action(10, "К покраске", 365)


func _drag_piece(_point: Vector2, part: int, source: Button) -> Variant:
	if part < fitted or step != 1:
		return null
	var preview := Art.new()
	preview.configure(model, palette, -1, part, true, 0.0)
	preview.size = Vector2(125, 110)
	source.set_drag_preview(preview)
	return {"birdhouse_part": part}


func _can_drop(_point: Vector2, data: Variant) -> bool:
	return step == 1 and data is Dictionary and data.has("birdhouse_part")


func _drop(_point: Vector2, data: Variant) -> void:
	if _can_drop(_point, data):
		_fit_part(int(data.birdhouse_part))


func _fit_part(part: int) -> void:
	if part != fitted or fitted >= 3:
		hint.text = "Сначала примерь «%s». Другие детали подождут." % PART_NAMES[mini(fitted, 2)]
		return
	fitted += 1
	selected = -1
	chime(fitted)
	refresh()


func _painting() -> void:
	prompt("Выбери краску. Проведи кистью по крыше.", 5)
	_preview = _view(self, Rect2(68, 76, 240, 230), -1, false, coats / 3.0)
	var surface := Control.new()
	surface.mouse_filter = Control.MOUSE_FILTER_STOP
	surface.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	surface.position = Vector2(68, 76)
	surface.size = Vector2(240, 138)
	surface.gui_input.connect(_brush_event.bind(surface))
	add_child(surface)
	_brush_icon = TextureRect.new()
	_brush_icon.texture = BRUSH
	_brush_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_brush_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_brush_icon)
	_brush_icon.size = Vector2(44, 49)
	_brush_icon.position = Vector2(266, 255)
	for i in Catalog.PALETTES.size():
		var button := target(40 + i, Vector2(54 + i * 89, 324), Vector2(82, 52),
			Catalog.PALETTE_NAMES[model][i], "", &"ActivityTab")
		button.toggle_mode = true
		button.set_pressed_no_signal(i == palette)
		var swatch := ColorRect.new()
		swatch.color = Art.palette_color(model, i)
		swatch.position = Vector2(28, 4)
		swatch.size = Vector2(26, 19)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(swatch)
		var label := Label.new()
		label.text = Catalog.PALETTE_NAMES[model][i]
		label.add_theme_font_size_override("font_size", 12)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(label)
		label.position = Vector2(0, 23)
		label.size = Vector2(82, 29)
		label.add_theme_color_override("font_color", Color.WHITE if i == palette else INK)
	_paint_action = target(50, Vector2(102, 382), Vector2(156, 49), "Провести кистью", "Кисть %d/3" % coats, &"ActivityTab")
	_paint_next = target(51, Vector2(280, 382), Vector2(165, 49), "Перейти к украшениям", "Украшения", &"FooterButton")
	_paint_next.disabled = coats < 3
	_paint_action.disabled = coats == 3
	_brush_down = false


func _brush_event(event: InputEvent, surface: Control) -> void:
	if step != 2 or done:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_brush_down = event.pressed
		if _brush_down:
			_brush_last = event.position
			_brush_icon.position = surface.position + event.position - Vector2(3, 46)
			_paint_coat()
		else:
			_brush_icon.position = Vector2(266, 255)
		accept_event()
	elif event is InputEventMouseMotion and _brush_down and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_brush_icon.position = surface.position + event.position - Vector2(3, 46)
		if event.position.distance_to(_brush_last) >= 26.0:
			_brush_last = event.position
			_paint_coat()
		accept_event()


func _paint_coat() -> void:
	if coats >= 3:
		return
	coats += 1
	chime(coats + 2)
	if _paint_tween and _paint_tween.is_valid():
		_paint_tween.kill()
	_paint_tween = create_tween().bind_node(_preview)
	_paint_tween.tween_method(_preview.set_coverage, _preview._coverage, coats / 3.0, 0.24).set_trans(Tween.TRANS_SINE)
	_paint_action.text = "Кисть %d/3" % coats
	_paint_action.disabled = coats == 3
	_paint_next.disabled = coats < 3
	if coats == 3:
		hint.text = "Краска легла ровно. Теперь примерь украшение."


func _ornaments() -> void:
	prompt("Какое украшение подойдёт домику?", 5)
	_view(self, Rect2(65, 75, 246, 215), -1, false, 1.0, decor)
	for i in Catalog.DECORS.size():
		var button := target(60 + i, Vector2(54 + i * 89, 325), Vector2(82, 62),
			Catalog.DECOR_NAMES[i], "", &"ActivityTab")
		button.toggle_mode = true
		button.set_pressed_no_signal(i == decor)
		var icon := TextureRect.new()
		icon.texture = Art.texture_region(Art.ORNAMENTS, Rect2(i * 96, 0, 96, 96))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(24, 1)
		icon.size = Vector2(34, 34)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		_label_on(button, Catalog.DECOR_NAMES[i], Rect2(0, 34, 82, 23), Color.WHITE if i == decor else INK)
	action(70, "Посмотреть работу", 384)


func _review() -> void:
	prompt("%s · %s" % [Catalog.NAMES[model], Catalog.PALETTE_NAMES[model][palette]], 5)
	_preview = _view(self, Rect2(43, 74, 290, 267), -1, false, 1.0, decor)
	action(80, "Сохранить домик", 376)


func choose(index: int) -> void:
	if index == 90:
		if step == 1 and fitted > 0:
			fitted -= 1
			selected = -1
		else:
			step -= 1
		refresh()
		return
	match step:
		0:
			if index == 10:
				step = 1
				fitted = 0
				coats = 0
				selected = -1
			else:
				model = index
				palette = 0
				decor = 0
		1:
			if index == 10 and fitted == 3:
				step = 2
			elif index >= 20 and index <= 22:
				selected = index - 20
			elif index == 30:
				_fit_part(selected)
				return
		2:
			if index == 50:
				_paint_coat()
				return
			elif index == 51:
				step = 3
			elif index >= 40 and index <= 43 and palette != index - 40:
				palette = index - 40
				coats = 0
		3:
			if index == 70:
				step = 4
			else:
				decor = index - 60
		4:
			if index == 80:
				pattern = Catalog.encode(model, palette, decor)
				win("Твой скворечник готов!")
				return
	refresh()


func celebrate() -> void:
	_preview.invite_bird()
