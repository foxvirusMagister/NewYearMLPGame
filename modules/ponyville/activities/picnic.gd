extends "board.gd"
## A roll stops at a cup or the hem. All stops can reach each other on every cloth.

const DIR := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const NAMES := ["вправо", "вниз", "влево", "вверх"]
const SIDE := 5
const PITCH := 54
const ALL := 0b111
const UNDO := 25
const HINT := 26
# Cells numbered across each row. Start at 0, then mirror and rotate the whole setting.
# Each row holds three cups, three berries and the basket, in that order.
const CLOTHS := [
	[13, 2, 15, 10, 11, 22, 20],
	[2, 23, 13, 5, 9, 12, 4],
	[14, 7, 12, 2, 18, 20, 24],
	[6, 14, 19, 8, 10, 21, 20],
	[10, 12, 18, 2, 16, 24, 4],
]

var _cups: Array[Vector2i] = []
var _berries: Array[Vector2i] = []
var _basket: Vector2i
# A position and a bit for each berry already on the bun.
var _state: Vector3i
var _history: Array[Vector3i] = []
var _moves: Dictionary[int, int] = {}
var _suggested := -1
var _bun: Vector2
var _angle := 0.0


func prepare() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_table(rng.randi_range(0, CLOTHS.size() - 1), rng.randi_range(0, 7))


func set_table(layout: int, orientation: int) -> void:
	var cells: Array[Vector2i] = []
	for n: int in CLOTHS[layout] + [0]:
		var cell := Vector2i(n % SIDE, n / SIDE)
		if orientation >= 4:
			cell.x = SIDE - 1 - cell.x
		for i in orientation % 4:
			cell = Vector2i(SIDE - 1 - cell.y, cell.x)
		cells.append(cell)
	_cups = cells.slice(0, 3)
	_berries = cells.slice(3, 6)
	_basket = cells[6]
	_state = Vector3i(cells[7].x, cells[7].y, 0)
	_bun = _at(cells[7])


func _at(cell: Vector2i) -> Vector2:
	return Vector2(80, 110) + Vector2(cell) * PITCH


func _cell(state: Vector3i) -> Vector2i:
	return Vector2i(state.x, state.y)


func _free(cell: Vector2i) -> bool:
	return Rect2i(0, 0, SIDE, SIDE).has_point(cell) and cell not in _cups


func _slide(state: Vector3i, direction: int) -> Vector3i:
	var cell := _cell(state)
	while _free(cell + DIR[direction]):
		cell += DIR[direction]
		var berry := _berries.find(cell)
		if berry >= 0:
			state.z |= 1 << berry
	return Vector3i(cell.x, cell.y, state.z)


func _ready_to_pack(state: Vector3i) -> bool:
	return state.z == ALL and _cell(state) == _basket


func next_move() -> int:
	# Breadth-first search from the player's current stop, not a prerecorded solution.
	var queue: Array[Vector3i] = [_state]
	var first := {_state: -1}
	while not queue.is_empty():
		var current: Vector3i = queue.pop_front()
		for direction in 4:
			var next := _slide(current, direction)
			if first.has(next):
				continue
			first[next] = direction if current == _state else first[current]
			if _ready_to_pack(next):
				return first[next]
			queue.append(next)
	return -1


func build() -> void:
	_moves.clear()
	var count := 0
	for i in _berries.size():
		if _state.z & (1 << i):
			count += 1
	progress.text = "Ягоды  ·  %d из 3" % count
	if _state.z == ALL:
		hint.text = "Все ягоды собраны! Докати булочку до корзинки."
	elif _cell(_state) == _basket:
		hint.text = "Ещё остались ягоды. За ними можно вернуться!"
	else:
		hint.text = "Собери три ягоды. Стрелка катит булочку до чашки или края."
	for i in 4:
		var cell: Vector2i = _cell(_state) + DIR[i]
		while _free(cell):
			var id := cell.y * SIDE + cell.x
			_moves[id] = i
			target(id, _at(cell), Vector2.ONE * PITCH, "Катить " + NAMES[i])
			cell += DIR[i]
	choices(["Отменить ход", "Подсказка"], 410, UNDO)
	_buttons[UNDO].disabled = _history.is_empty()


func choose(id: int) -> void:
	if id == HINT:
		_suggested = next_move()
		hint.text = "Попробуй покатить %s. Нужный путь отмечен звёздочкой." % NAMES[_suggested]
		queue_redraw()
		return
	_suggested = -1
	if id == UNDO:
		_state = _history.pop_back()
		_bun = _at(_cell(_state))
		chime(0)
		refresh()
		return
	_history.append(_state)
	busy = true
	var direction := _moves[id]
	var end := _slide(_state, direction)
	var distance := _cell(_state).distance_to(_cell(end))
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_roll.bind(direction), 0.0, distance, 0.14 + 0.09 * distance)
	tween.tween_callback(_stop.bind(end))


func _roll(distance: float, direction: int) -> void:
	var from := _cell(_state)
	_bun = _at(from) + Vector2(DIR[direction]) * distance * PITCH
	_angle = distance * PITCH / 20.0 * (1 if direction < 2 else -1)
	var berry := _berries.find(from + DIR[direction] * roundi(distance))
	if berry >= 0 and not (_state.z & (1 << berry)):
		_state.z |= 1 << berry
		chime(3 + berry)
	queue_redraw()


func _stop(end: Vector3i) -> void:
	_state = end
	_bun = _at(_cell(end))
	_angle = 0.0
	busy = false
	if _ready_to_pack(_state):
		chime(7)
		win("Ягодная булочка в корзинке. Можно в путь!")
	else:
		refresh()


func _draw() -> void:
	var center := Vector2(188, 218)
	box(center, Vector2(300, 300), Color("f7a5bc"), WHITE, 28)
	box(center, Vector2(284, 284), CREAM, BERRY, 18, 2)
	for y in SIDE:
		for x in SIDE:
			var cell := Vector2i(x, y)
			var pos := _at(cell)
			var tint := Color("ffecd3") if (x + y) % 2 else Color("ffdbd6")
			var id := y * SIDE + x
			if _moves.has(id) and not busy and not done:
				tint = Color("c2f2de") if _suggested != _moves[id] else Color("ffe28a")
			draw_rect(Rect2(pos - Vector2.ONE * 26, Vector2.ONE * 52), tint)
	if done:
		_boxed(center)
		return
	for cup in _cups:
		item("tea", _at(cup), 53)
	item("basket", _at(_basket), 53)
	for i in _berries.size():
		if not (_state.z & (1 << i)):
			_berry(_at(_berries[i]) - Vector2(0, 4), 1.0)
	if not busy:
		for id in _moves:
			var pos := _at(Vector2i(id % SIDE, id / SIDE))
			var direction := _moves[id]
			var arrow := pos + Vector2(0, 15)
			var vector := Vector2(DIR[direction])
			var side := vector.orthogonal()
			var points := [arrow - vector * 4 + side * 6, arrow + vector * 3, arrow - vector * 4 - side * 6]
			line(points, WHITE, 7)
			line(points, INK, 3.5)
			if direction == _suggested:
				star(pos - Vector2(15, 14), 21)
	oval(_bun + Vector2(0, 17), Vector2(20, 5), SHADOW)
	draw_set_transform(_bun, _angle)
	item("bun", Vector2(0, -3), 54)
	for i in 3:
		if _state.z & (1 << i):
			_berry(Vector2((i - 1) * 11, -6 if i == 1 else 0), 0.45)
	draw_set_transform(Vector2.ZERO)


func _berry(pos: Vector2, factor: float) -> void:
	draw_circle(pos, 14 * factor, WHITE, true, -1, true)
	draw_circle(pos, 12 * factor, Color("ab315e"), true, -1, true)
	draw_circle(pos - Vector2(0, 1.7) * factor, 10 * factor, Color("ff4776"), true, -1, true)
	draw_circle(pos - Vector2(4, 5) * factor, 3 * factor, WHITE, true, -1, true)
	for side in [-1, 1]:
		draw_line(pos - Vector2(0, 10) * factor, pos + Vector2(7 * side, -15) * factor, Color("209577"), factor * 5, true)


func _boxed(center: Vector2) -> void:
	disc(center, 124, Color("ffe3eb"))
	item("basket", center, 236)
	item("bun", center - Vector2(0, 57), 143)
	for i in 3:
		_berry(center + Vector2((i - 1) * 26, -58 if i == 1 else -48), 1.0)
	picture(BUNNY, center + Vector2(64, -8), 72)
	for side in [-1, 1]:
		star(center + Vector2(99 * side, -79), 39)
		sparkle(center + Vector2(112 * side, 45), 12)
