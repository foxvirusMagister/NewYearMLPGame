extends "board.gd"

const SPONGE := preload("sponge.svg")
const ICING := preload("icing.svg")
const CAKES := [Vector2(103, 226), Vector2(273, 226)]
const TOPPINGS := ["Звёзды", "Сердца", "Бусины"]
const SLOTS := [Vector2(94, 286), Vector2(188, 286), Vector2(282, 286)]

var _frosting := [0.0, 0.0]
var _toppings := [-1, -1]
var _selected := -1
var _vertical := false
var _slots := [true, false, true]
var _angle := 0.0


func prepare() -> void:
	if rng.randi_range(0, 1):
		_slots = [false, true, false]
	_vertical = not _slots[0]
	_angle = PI / 2 if _vertical else 0.0


func build() -> void:
	if host == &"table":
		if step == 3:
			prompt("Всё поместилось! Закрой корзинку.", 4)
			action(2, "Закрыть крышку")
		else:
			prompt("Поверни свёрток по форме ячейки и уложи его в корзинку.", 3, "Свёрток")
			choices(["Повернуть", "Уложить"])
			target(3, Vector2(188, 139), Vector2(114, 94), "Повернуть свёрток")
		return
	if step == 2:
		prompt("Оба кекса готовы. Осталось собрать коробку.", 3)
		action(5, "Упаковать кексы")
		return
	if _selected == -1:
		prompt("Коснись кекса, чтобы выдавить завиток крема.", 2, "Кекс")
		for i in 2:
			if _toppings[i] == -1:
				target(i, CAKES[i], Vector2(158, 194), "Нанести крем на кекс %d" % (i + 1))
		caption("Ванильный крем", Vector2(188, 394))
	else:
		prompt("Какую посыпку добавим?" if step == 0 else "Теперь выбери другую посыпку.", 2, "Кекс")
		for i in 3:
			if i not in _toppings:
				target(i + 2, Vector2(72 + 116 * i, 391), Vector2(106, 96), TOPPINGS[i])
				caption(TOPPINGS[i], Vector2(72 + 116 * i, 421), 110, 16)


func choose(index: int) -> void:
	if host == &"table":
		_pack(index)
	elif index == 5:
		win("Кексы упакованы. В дорогу!")
	elif index < 2:
		_selected = index
		busy = true
		chime(1)
		var tween := create_tween()
		tween.tween_method(_pipe, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			busy = false
			chime(4)
			refresh())
	else:
		_toppings[_selected] = index - 2
		_selected = -1
		step += 1
		chime(4 + step)
		refresh()


func _pipe(amount: float) -> void:
	_frosting[_selected] = amount
	queue_redraw()


func _pack(index: int) -> void:
	if index == 2:
		win("Корзинка закрылась!")
	elif index == 1:
		if _vertical != _slots[step]:
			hint.text = "Края не помещаются. Поверни свёрток ещё раз."
			return
		step += 1
		chime(step + 1)
		refresh()
	else:
		_vertical = not _vertical
		busy = true
		chime(0)
		var tween := create_tween()
		tween.tween_method(_turn, _angle, _angle + PI / 2, 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func() -> void: busy = false)


func _turn(angle: float) -> void:
	_angle = angle
	queue_redraw()


func _draw() -> void:
	if host == &"table":
		_draw_basket()
		return
	# Two pleated cases sit in a confectioner's folding box.
	box(Vector2(188, 248), Vector2(348, 182), Color("ffbfd5"), BERRY, 29)
	box(Vector2(188, 244), Vector2(332, 163), Color("ffebcf"), WHITE, 23)
	for i in 2:
		var pos: Vector2 = CAKES[i]
		oval(pos + Vector2(0, 84), Vector2(70, 13), SHADOW)
		picture(SPONGE, pos + Vector2(0, 29), 156)
		if _frosting[i] > 0.0:
			var height: float = ICING.get_height() * _frosting[i]
			var source := Rect2(0, ICING.get_height() - height, ICING.get_width(), height)
			draw_texture_rect_region(ICING, Rect2(pos + Vector2(-78, 20 - height * 0.4875), source.size * 0.4875), source)
		if _toppings[i] != -1:
			for offset: Vector2 in [Vector2(-30, -23), Vector2(26, -8), Vector2(0, -57), Vector2(10, -31), Vector2(-4, 1)]:
				_topping(_toppings[i], pos + offset, 18)
	if done:
		box(Vector2(188, 323), Vector2(352, 51), PINK, WHITE, 13)
		item("bow", Vector2(188, 325), 95)
	elif _selected >= 0 and not busy:
		for i in 3:
			if i not in _toppings:
				var pos := Vector2(72 + 116 * i, 373)
				disc(pos, 27, CREAM)
				_topping(i, pos, 34)


func _topping(index: int, pos: Vector2, extent: float) -> void:
	match index:
		0: star(pos, extent)
		1: picture(HEART, pos, extent)
		2: disc(pos, extent * 0.34, BLUE)


func _draw_basket() -> void:
	box(Vector2(188, 283), Vector2(354, 170), Color("ffd2cd"), WHITE, 22)
	for i in 13:
		draw_line(Vector2(32 + i * 26, 206), Vector2(32 + i * 26, 361), Color("fff5ed85"), 12)
	for i in 6:
		draw_line(Vector2(19, 218 + i * 26), Vector2(357, 218 + i * 26), Color("fff5ed85"), 12)
	draw_arc(Vector2(188, 288), 105, PI, TAU, 48, Color("b7674c"), 15, true)
	draw_arc(Vector2(188, 286), 105, PI, TAU, 48, GOLD, 8, true)
	box(Vector2(188, 290), Vector2(313, 137), Color("df895c"), Color("a95641"), 20)
	box(Vector2(188, 286), Vector2(303, 120), CREAM, GOLD, 17)
	for i in 3:
		if step > i:
			_bundle(SLOTS[i], i, PI / 2 if _slots[i] else 0.0)
		else:
			var bounds := Vector2(49, 88) if _slots[i] else Vector2(88, 49)
			box(SLOTS[i], bounds, Color("ffdeb5"), BERRY if step == i else Color("daae89"), 12, 2)
	if step < 3:
		_bundle(Vector2(188, 138), step, _angle)
	if done:
		box(Vector2(188, 286), Vector2(312, 124), Color("fdbd6d"), Color("b46546"), 17)
		for y in range(244, 344, 18):
			draw_dashed_line(Vector2(46, y), Vector2(330, y), Color("dd8a50"), 8, 24)
		picture(BUNNY, Vector2(188, 280), 110)


func _bundle(pos: Vector2, index: int, angle: float) -> void:
	draw_set_transform(pos, angle)
	box(Vector2.ZERO, Vector2(87, 48), COLORS[index], WHITE, 12)
	draw_line(Vector2(0, -22), Vector2(0, 22), CREAM, 9)
	draw_line(Vector2(-40, 0), Vector2(40, 0), CREAM, 5)
	star(Vector2.ZERO, 29)
	draw_set_transform(Vector2.ZERO)
