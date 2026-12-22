extends "board.gd"
## Card pairs, bookshelf, and three puzzles on a four-by-four street grid.

const DOORS := [0, 3, 12, 15]
const MAIL := [0, 7, 15]
const EXHIBITS := ["apple", "tea", "bow", "stone", "pie", "kite"]
const BOOK_ORDER := [4, 2, 5, 3, 1]

var _selected := -1
var _matched: Array[int] = []
var _open: Array[int] = []
var _seals := [0, 1, 2, 1, 0, 2]
var _books := [2, 1, 3, 4, 5]
var _stalls: Array[int] = []
var _boxes := [5, 6, 7, 9, 10, 11]
var _history: Array[Array] = []
var _route := [12]
var _different: Array[int] = []


func prepare() -> void:
	for i in range(5, 0, -1):
		var other := rng.randi_range(0, i)
		var seal: int = _seals[i]
		_seals[i] = _seals[other]
		_seals[other] = seal
	while _different.size() < 3:
		var slot := rng.randi_range(0, 5)
		if slot not in _different:
			_different.append(slot)


func build() -> void:
	match host:
		&"spike":
			prompt("Открывай по две печати. Найди три пары одинаковых знаков.", 3, "Пара")
			for i in 6:
				if i not in _matched:
					target(i, _seal_pos(i), Vector2(102, 117), "Письмо %d" % (i + 1))
		&"chrysalis":
			prompt("Сравни витрины. Коснись предмета, который подменили.", 3, "Отличие")
			for i in 12:
				if i % 6 not in _matched:
					target(i, _exhibit_pos(i), Vector2(76, 80), "Предмет %d" % (i + 1))
		&"twilight_sparkle":
			hint.text = "По краям тома 4 и 1. В центре том 5. Том 2 стоит сразу слева от пятого."
			progress.text = "Выбери две книги, чтобы поменять их."
			for i in 5:
				target(i, _book_pos(i), Vector2(61, 190), "Том %d" % _books[i])
				caption(str(_books[i]), _book_pos(i) + Vector2(0, 46), 52, 23)
		_:
			_build_grid()


func _build_grid() -> void:
	match host:
		&"mayor_mare":
			prompt("Поставь три прилавка. Оставь путь от каждого дома к фонтану.", 3, "Прилавок")
			caption("Коснись прилавка, чтобы убрать.", Vector2(188, 405), 345, 16)
		&"big_macintosh":
			hint.text = "Выбери ящик, затем соседнюю пустую клетку. Освободи выезд вправо."
			progress.text = "Дорога свободна!" if _clear() else "Выезд во втором ряду"
			if _clear():
				choices(["Отменить ход", "Выехать"], 407, 20)
			elif _history:
				choices(["Отменить ход"], 407, 20)
		&"derpy":
			prompt("От станции иди по соседним точкам к ящикам 1, 2 и 3. Каждый мост проходи один раз.", 3, "Письмо")
			if _route.size() > 1:
				choices(["Отмотать путь"], 407, 20)
	for i in 16:
		if host == &"mayor_mare" and (i == 5 or i in DOORS):
			continue
		if host == &"big_macintosh" and i == 4:
			continue
		target(i, _spot(i), Vector2(62, 62), "Клетка %d" % (i + 1))
		if host == &"derpy" and i in MAIL:
			caption(str(MAIL.find(i) + 1), _spot(i) + Vector2(15, 13), 28, 16)


func choose(index: int) -> void:
	match host:
		&"spike":
			if _open.size() == 2:
				_open.clear()
			if index in _open:
				return
			_open.append(index)
			if _open.size() == 2 and _seals[_open[0]] == _seals[index]:
				_matched.append_array(_open)
				_open.clear()
				step += 1
			if step == 3:
				win("Три пары на месте. Письма готовы к отправке!")
				return
		&"chrysalis":
			var slot := index % 6
			if slot not in _different:
				hint.text = "Эти предметы совпадают. Сравни соседнюю пару."
				return
			_matched.append(slot)
			step += 1
			if step == 3:
				win("Все три подмены нашлись!")
				return
		&"twilight_sparkle":
			if _selected == -1:
				_selected = index
			else:
				var book: int = _books[index]
				_books[index] = _books[_selected]
				_books[_selected] = book
				_selected = -1
				if _books == BOOK_ORDER:
					refresh()
					win("На корешках засияло созвездие.")
					return
		&"mayor_mare":
			if index in _stalls:
				_stalls.erase(index)
			else:
				_stalls.append(index)
				if not _reachable():
					_stalls.pop_back()
					hint.text = "Так проход закроется. Найди другое место для прилавка."
					return
			step = _stalls.size()
			if step == 3:
				win("Ярмарка открыта. К фонтану можно пройти от каждого дома!")
				return
		&"big_macintosh":
			if index == 20:
				_boxes = _history.pop_back()
				_selected = -1
			elif index == 21:
				win("Тележка у крыльца!")
				return
			elif index in _boxes:
				_selected = index if index != _selected else -1
			elif _selected >= 0 and _near(index, _selected):
				_history.append(_boxes.duplicate())
				_boxes[_boxes.find(_selected)] = index
				_selected = -1
			else:
				hint.text = "Ящик можно сдвинуть на одну клетку по прямой."
				return
		&"derpy":
			if index == 20:
				if _route.pop_back() in MAIL:
					step -= 1
			elif not _near(index, _route.back()) or _used(index):
				hint.text = "Нужен новый мостик до соседней точки. Путь можно отмотать."
				return
			elif index in MAIL and index != MAIL[step]:
				hint.text = "Сначала отнеси письмо в ящик %d." % (step + 1)
				return
			else:
				_route.append(index)
				if index in MAIL:
					step += 1
				if step == 3:
					win("Все письма доставлены!")
					return
	chime(index)
	refresh()


func _near(a: int, b: int) -> bool:
	return absi(a / 4 - b / 4) + absi(a % 4 - b % 4) == 1


func _used(to: int) -> bool:
	for i in _route.size() - 1:
		if _route[i] == _route.back() and _route[i + 1] == to or _route[i] == to and _route[i + 1] == _route.back():
			return true
	return false


func _reachable() -> bool:
	var reached := [5]
	var pending := [5]
	while pending:
		var cell: int = pending.pop_back()
		for neighbor in 16:
			if _near(cell, neighbor) and neighbor not in reached and neighbor not in _stalls:
				reached.append(neighbor)
				pending.append(neighbor)
	for door: int in DOORS:
		if door not in reached:
			return false
	return true


func _clear() -> bool:
	return not _boxes.has(5) and not _boxes.has(6) and not _boxes.has(7)


func _seal_pos(i: int) -> Vector2:
	return Vector2(74 + 114 * (i % 3), 174 + 145 * (i / 3))


func _exhibit_pos(i: int) -> Vector2:
	return Vector2(60 + 177 * (i / 6) + 79 * (i % 2), 158 + 92 * ((i % 6) / 2))


func _book_pos(i: int) -> Vector2:
	return Vector2(60 + i * 64, 250 - (16 if i == _selected else 0))


func _spot(i: int) -> Vector2:
	return Vector2(89 + (i % 4) * 66, 131 + (i / 4) * 66)


func _draw() -> void:
	match host:
		&"spike":
			for i in 6:
				var pos := _seal_pos(i)
				box(pos, Vector2(93, 113), Color("e4f8e9") if i in _matched else Color("ffe6dd"))
				if i in _matched or i in _open:
					disc(pos, 32, COLORS[_seals[i]])
					picture([HEART, STAR, BUNNY][_seals[i]], pos, 40)
				else:
					picture(LETTER, pos, 65)
		&"chrysalis":
			for i in 2:
				box(Vector2(99 + 177 * i, 251), Vector2(168, 300), Color("e2f5ef"), MINT, 44)
			for i in 12:
				var slot := i % 6
				if slot in _matched:
					disc(_exhibit_pos(i), 32, GOLD)
				var alternate := 2 if i >= 6 and slot in _different else 0
				item(EXHIBITS[(slot + alternate) % 6], _exhibit_pos(i), 65)
		&"twilight_sparkle":
			box(Vector2(188, 356), Vector2(352, 27), Color("e3a470"), Color("a76367"))
			var previous := Vector2.ZERO
			for i in 5:
				var pos := _book_pos(i)
				box(pos, Vector2(59, 184), COLORS[_books[i] - 1], WHITE, 10)
				for y in [-75, -65, 72]:
					draw_line(pos + Vector2(-24, y), pos + Vector2(24, y), CREAM, 4)
				var point := pos + Vector2(0, [-34, -9, -38, -7, -27][i])
				if done and i:
					draw_line(previous, point, WHITE, 3, true)
				star(point, 29)
				previous = point
		_:
			_draw_grid()


func _draw_grid() -> void:
	box(Vector2(188, 230), Vector2(277, 277), Color("e3f5e4") if host == &"mayor_mare" else Color("ffecd8"))
	if host == &"derpy":
		for i in 16:
			for j in [i + 1, i + 4]:
				if j < 16 and _near(i, j):
					draw_line(_spot(i), _spot(j), Color("d2a688"), 7, true)
		for i in _route.size() - 1:
			draw_line(_spot(_route[i]), _spot(_route[i + 1]), MINT, 8, true)
	for i in 16:
		var pos := _spot(i)
		match host:
			&"derpy":
				disc(pos, 19 if i in MAIL else 11, MINT if i in _route else GOLD)
				if i in MAIL:
					picture(LETTER, pos + Vector2(-3, -6), 39)
				if i == _route.back():
					star(pos, 43)
			&"big_macintosh":
				box(pos, Vector2(61, 61), Color("fff7ec") if i / 4 != 1 else Color("bcf4de"), WHITE, 8, 1)
				if i in _boxes:
					box(pos, Vector2(51, 51), GOLD if i == _selected else Color("e4a866"), BERRY if i == _selected else Color("ad6652"), 6)
					for side in [-16, 16]:
						draw_line(pos + Vector2(side, -16), pos - Vector2(side, -16), CREAM, 5, true)
				if i == (7 if done else 4):
					box(pos, Vector2(49, 30), PINK, BERRY, 7)
					for x in [-14, 14]:
						disc(pos + Vector2(x, 15), 7, INK)
			&"mayor_mare":
				if i in DOORS:
					item("birdhouse", pos, 55)
				elif i == 5:
					disc(pos, 24, BLUE)
					star(pos, 28)
				elif i in _stalls:
					box(pos, Vector2(48, 41), GOLD, WHITE, 7)
					for j in 5:
						box(pos + Vector2(-20 + 10 * j, -13), Vector2(11, 22), WHITE if j % 2 else PINK, WHITE, 4, 0)
				else:
					disc(pos, 8, Color("b4d7b3"))
