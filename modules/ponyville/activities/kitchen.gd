extends "board.gd"

const SPONGE := preload("sponge.svg")
const ICING := preload("icing.svg")
const CAKES := [Vector2(103, 226), Vector2(273, 226)]
const TOPPINGS := ["Звёзды", "Сердца", "Бусины"]

var _frosting := [0.0, 0.0]
var _toppings := [-1, -1]
var _selected := -1


func build() -> void:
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
	if index == 5:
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


func _draw() -> void:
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
