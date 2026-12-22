extends "board.gd"
## Each cup holds three layers, stored from saucer to rim.

const CUPS := [Vector2(74, 160), Vector2(188, 160), Vector2(302, 160), Vector2(131, 295), Vector2(245, 295)]
const FLAVOURS := ["малина", "лимон", "мята"]
const TEA := [Color("f16492"), Color("ffb747"), Color("37c2a9")]
const UNDO := 5
const RESET := 6

var _cups: Array[Array] = []
var _history: Array[Vector2i] = []
var _selected := -1
var _pour := 0.0
var _drop := Vector2.ZERO


func prepare() -> void:
	for i in 3:
		var layers := [0, 1, 2]
		mix(layers)
		_cups.append(layers)
	_cups.append([])
	_cups.append([])


func _full(cup: Array) -> bool:
	return cup.size() == 3 and cup.count(cup[0]) == 3


func _accepts(i: int) -> bool:
	var cup := _cups[i]
	return cup.is_empty() or (cup.size() < 3 and cup.back() == _cups[_selected].back())


func build() -> void:
	hint.text = "Собери три полные чашки, в каждой один вкус. Выбери чашку с чаем."
	if _selected >= 0:
		hint.text = "Перелей верхний слой в пустую чашку или на такой же значок."
	var ready_count := 0
	for i in _cups.size():
		var names := PackedStringArray()
		for layer: int in _cups[i]:
			names.append(FLAVOURS[layer])
		var contents := "пусто" if names.is_empty() else "снизу вверх " + ", ".join(names)
		target(i, CUPS[i], Vector2(103, 116), "Чашка %d, %s" % [i + 1, contents])
		ready_count += int(_full(_cups[i]))
	progress.text = "Готово чашек  ·  %d из 3" % ready_count
	choices(["Отменить ход", "Сначала"], 406, UNDO)
	_buttons[UNDO].disabled = _history.is_empty()
	_buttons[RESET].disabled = _history.is_empty() and _selected < 0


func choose(i: int) -> void:
	if i == UNDO or i == RESET:
		while _history:
			var move: Vector2i = _history.pop_back()
			_cups[move.x].append(_cups[move.y].pop_back())
			if i == UNDO:
				break
		_selected = -1
	elif _selected == i:
		_selected = -1
	elif _selected < 0:
		if _cups[i].is_empty():
			hint.text = "В этой чашке пока пусто. Начни с чашки, в которой есть чай."
			return
		_selected = i
	elif not _accepts(i):
		hint.text = "Здесь нет места или другой вкус. Коснись первой чашки, чтобы снять выбор."
		return
	else:
		_history.append(Vector2i(_selected, i))
		busy = true
		var from: Vector2 = CUPS[_selected] + Vector2.UP * (9 + 28 * (_cups[_selected].size() - 2))
		var to: Vector2 = CUPS[i] + Vector2.UP * (28 * (_cups[i].size() - 1))
		var tween := create_tween()
		tween.tween_method(_flow.bind(from, to), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE)
		await tween.finished
		_pour = 0.0
		busy = false
		_cups[i].append(_cups[_selected].pop_back())
		_selected = -1
	chime(i)
	if _cups.all(func(cup: Array) -> bool: return cup.is_empty() or _full(cup)):
		win("Малина, лимон и мята! Теперь у каждого свой чай.")
	else:
		refresh()


func _flow(t: float, start: Vector2, end: Vector2) -> void:
	_pour = t
	_drop = start.lerp(end, t) + Vector2.UP * (32 * sin(PI * t))
	queue_redraw()


func _symbol(flavour: int, point: Vector2) -> void:
	match flavour:
		0: picture(HEART, point, 25)
		1: picture(STAR, point, 24)
		2:
			draw_set_transform(point, -0.75)
			for side in [-1, 1]:
				draw_arc(Vector2(0, 6 * side), 12, -PI * side / 2 - 1.0, -PI * side / 2 + 1.0, 14, WHITE, 2.5, true)
			draw_line(Vector2(-12, 0), Vector2(4, 0), WHITE, 2, true)
			draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	backdrop(Vector2(188, 228), Vector2(348, 280), Color("dcc5fa"), Color("ffd8df"))
	for pos in [Vector2(56, 277), Vector2(322, 310)]:
		sparkle(pos, 13)
		sparkle(pos + Vector2(12, -16), 5, CREAM)
	for i in _cups.size():
		var pos: Vector2 = CUPS[i] + Vector2(0, -9 if _selected == i else 0)
		var lit := _selected >= 0 and _accepts(i) and i != _selected
		var rim := GOLD if lit or _selected == i else Color("99659e")
		oval(pos + Vector2(0, 49), Vector2(47, 9), SHADOW)
		oval(pos + Vector2(0, 45), Vector2(46, 9), WHITE)
		oval(pos + Vector2(0, 45), Vector2(42, 6), LILAC)
		draw_arc(pos + Vector2(28, 1), 19, -PI / 2, PI / 2, 24, WHITE, 12, true)
		draw_arc(pos + Vector2(28, 1), 19, -PI / 2, PI / 2, 24, rim, 6, true)
		box(pos, Vector2(74, 94), Color("fff7ec"), rim, 18)
		for j in 3:
			var point := pos + Vector2(0, 28 - 28 * j)
			if j < _cups[i].size() - int(busy and i == _selected):
				var layer: int = _cups[i][j]
				box(point, Vector2(64, 28), TEA[layer], WHITE, 10, 1)
				_symbol(layer, point)
			else:
				draw_dashed_line(point - Vector2(23, 0), point + Vector2(23, 0), Color("e4cbe0"), 2, 5)
		if _full(_cups[i]) and i != _selected:
			star(pos - Vector2(0, 47), 32)
		elif lit:
			disc(pos - Vector2(0, 47), 10, GOLD)
			sparkle(pos - Vector2(0, 47), 8)
		elif _selected == i:
			sparkle(pos - Vector2(0, 48), 14, GOLD)
	if _pour > 0.0:
		var layer: int = _cups[_selected].back()
		disc(_drop, 15, TEA[layer])
		_symbol(layer, _drop)
