extends "board.gd"
## The sky stays visible until the player is ready. Peeking never erases a partial line.

const STARS := [
	Vector2(51, 125), Vector2(130, 113), Vector2(201, 131), Vector2(264, 111),
	Vector2(84, 193), Vector2(162, 185), Vector2(232, 202), Vector2(308, 181),
	Vector2(48, 260), Vector2(129, 251), Vector2(209, 268), Vector2(287, 248),
]
const SKY := [
	{
		"Корона": [0, 4, 1, 5, 2], "Чаша": [4, 9, 10, 11, 7], "Волна": [8, 4, 1, 5, 6],
		"Ступени": [9, 5, 6, 2, 3], "Парус": [4, 1, 5, 10, 9],
	},
	{
		"Мостик": [8, 4, 5, 1, 2, 6, 7], "Завиток": [1, 4, 9, 10, 6, 2, 5],
		"Горы": [8, 9, 5, 2, 6, 11, 7], "Ковш": [0, 1, 5, 6, 7, 11, 10],
		"Домик": [8, 4, 2, 7, 11, 10, 9],
	},
]
const SWITCH := 12
const REFLECT := 13
const HORIZON := 301

var _titles: Array[String] = []
var _shapes: Array[Array] = []
var _study := true
var _length := 1
var _choosing := false
var _reflection := -1


func prepare() -> void:
	for group: Dictionary in SKY:
		var title: String = group.keys()[rng.randi_range(0, group.size() - 1)]
		var shape: Array = group[title].duplicate()
		if rng.randi_range(0, 1):
			shape.reverse()
		_titles.append(title)
		_shapes.append(shape)


func build() -> void:
	var shape := _shapes[step]
	if _choosing:
		hint.text = "Оба созвездия зажглись. Какое отразим во льду?"
		choices(_titles, 409, REFLECT)
		progress.text = "Выбери созвездие"
	elif _study:
		hint.text = "Запомни созвездие «%s». Золотая звезда — начало пути." % _titles[step]
		action(SWITCH, "Продолжить" if _length > 1 else "Спрятать линии")
		progress.text = "Созвездие %d из 2" % (step + 1)
	else:
		hint.text = "Касайся звёзд по памяти. Начало уже горит. Если нужно, подсмотри рисунок."
		for i in STARS.size():
			if i not in shape.slice(0, _length):
				target(i, STARS[i], Vector2(54, 54), "Звезда %d" % (i + 1))
		action(SWITCH, "Подсмотреть")
		progress.text = "«%s»  ·  Звёзды %d из %d" % [_titles[step], _length, shape.size()]


func choose(i: int) -> void:
	if i >= REFLECT:
		_reflection = i - REFLECT
		chime(7)
		win("На льду сияет созвездие «%s»." % _titles[_reflection])
		return
	if i == SWITCH:
		_study = not _study
	elif i != _shapes[step][_length]:
		hint.text = "Эта звезда из другого узора. Попробуй ещё раз или подсмотри рисунок."
		return
	else:
		_length += 1
		chime(_length)
		if _length == _shapes[step].size():
			_study = true
			if step == 0:
				step += 1
				_length = 1
			else:
				_choosing = true
	refresh()


func _draw() -> void:
	backdrop(Vector2(188, 226), Vector2(350, 286), Color("302763"), Color("d481bb"))
	for i in 65:
		var pos := Vector2(32 + (i * 133) % 310, 97 + (i * i * 31) % 195)
		sparkle(pos, 1.4 + (i % 3), Color("ffffff77"))
	draw_circle(Vector2(318, 122), 21, CREAM, true, -1, true)
	draw_circle(Vector2(326, 115), 18, Color("493674"), true, -1, true)
	for i in 14:
		var pos := Vector2(14 + i * 25, HORIZON)
		var height := 9 + (i * 13) % 17
		draw_colored_polygon(PackedVector2Array([pos, pos + Vector2(13, -height), pos + Vector2(26, 0)]), Color("65518b"))
	draw_rect(Rect2(13, HORIZON, 350, 41), Color("605d9b"))
	draw_line(Vector2(13, HORIZON), Vector2(363, HORIZON), CREAM, 2)
	for i in 11:
		var a := Vector2(26 + (i * 53) % 260, 304 + i * 5)
		draw_line(a, a + Vector2(16 + i * 2, 0), Color("fff5ff66"), 2, true)
	var shape := _shapes[_reflection if done else step]
	var visible_count := shape.size() if _study else _length
	var path := []
	for i in visible_count:
		path.append(STARS[shape[i]])
	if path.size() > 1:
		line(path, Color("ffc37255"), 9)
		line(path, CREAM, 3)
	if done:
		var reflection := []
		for pos: Vector2 in path:
			var point := Vector2(pos.x, HORIZON + (HORIZON - pos.y) * 0.32)
			reflection.append(point)
			sparkle(point, 6, CREAM)
		line(reflection, Color("fff3d4c0"), 2)
	for pos: Vector2 in STARS:
		if pos == path.front():
			disc(pos, 20, Color("fff1a1"))
			star(pos, 33)
		elif pos in path:
			draw_circle(pos, 19, Color("fff2e555"), true, -1, true)
			sparkle(pos, 17, CREAM)
		else:
			draw_circle(pos, 17, Color("e6cfff33"), true, -1, true)
			sparkle(pos, 11, Color("dddfff"))
