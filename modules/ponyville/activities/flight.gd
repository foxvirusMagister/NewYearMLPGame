extends "board.gd"
## Four manoeuvres, repeated twice. Construct a safe course before placing the rain clouds.

const DIR := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const NAMES := ["Вправо", "Вниз", "Влево", "Вверх"]
const ROUTES := [[0, 0, 1, 1], [0, 1, 0, 1], [0, 1, 1, 0], [1, 0, 3, 0], [0, 1, 0, 3]]
const UNDO := 4
const FLY := 5

var _start: Vector2i
var _rings: Array[Vector2i] = []
var _clouds: Array[Vector2i] = []
var _finish: Vector2i
var _plan: Array[int] = []
var _route: Array[Vector2i] = []
var _distance := 0.0


func prepare() -> void:
	var moves: Array = ROUTES[rng.randi_range(0, ROUTES.size() - 1)]
	var turn := rng.randi_range(0, 3)
	var forward: Vector2i = DIR[turn]
	var side: Vector2i = DIR[(turn + 1) % 4]
	_start = Vector2i(2, 2) - 2 * forward - 2 * side
	if 3 in moves:
		_start += side * rng.randi_range(0, 3)
	var path := [_start]
	for i in 8:
		path.append(path.back() + DIR[(moves[i % 4] + turn) % 4])
	_rings.assign([path[2], path[5], path[7]])
	_finish = path.back()
	var spare := []
	for i in 25:
		var cell := Vector2i(i % 5, i / 5)
		if cell not in path:
			spare.append(cell)
	mix(spare)
	_clouds.assign(spare.slice(0, 4))
	_route.append(_start)


func build() -> void:
	hint.text = "Звено дважды выполнит 4 шага. Пройди три кольца мимо туч. Финиш у флажков."
	progress.text = "Шаги  ·  %d из 4" % _plan.size()
	for i in 4:
		var button := target(i, _key(i), Vector2(70, 50), NAMES[i])
		button.disabled = _plan.size() == 4
	choices(["Убрать шаг", "Взлететь"], 410, UNDO)
	_buttons[UNDO].disabled = _plan.is_empty()
	_buttons[FLY].disabled = _plan.size() < 4


func choose(i: int) -> void:
	if i == FLY:
		_launch()
		return
	if i == UNDO:
		_plan.pop_back()
	else:
		_plan.append(i)
	chime(i)
	_route.assign([_start])
	for j in _plan.size() * (2 if _plan.size() == 4 else 1):
		var cell: Vector2i = _route.back() + DIR[_plan[j % 4]]
		if cell in _clouds or not Rect2i(0, 0, 5, 5).has_point(cell):
			break
		_route.append(cell)
	refresh()
	if _route.size() <= _plan.size() or (_plan.size() == 4 and _route.size() < 9):
		progress.text = "Путь прерывается. Измени шаги."


func _launch() -> void:
	busy = true
	hint.text = "Следи за полётом звена. После четвёртого шага план начнётся снова."
	var flight := create_tween()
	flight.tween_method(_move, 0.0, float(_route.size() - 1), maxf(0.2, (_route.size() - 1) * 0.29))
	flight.tween_callback(_land)


func _move(t: float) -> void:
	if int(t) > int(_distance) and _route[int(t)] in _rings:
		chime(int(t))
	_distance = t
	progress.text = "Полёт  ·  %d из 8" % int(t)
	queue_redraw()


func _land() -> void:
	busy = false
	if _route.size() == 9 and _route.back() == _finish and _rings.all(func(p: Vector2i) -> bool: return p in _route):
		win("Всё звено у флажков! Ни одного пропущенного кольца.")
		return
	_distance = 0.0
	refresh()
	hint.text = "Попробуй изменить план. Пройди все кольца и закончи у флажков."


func _pos(cell: Vector2i) -> Vector2:
	return Vector2(52, 110) + Vector2(cell) * 45


func _key(i: int) -> Vector2:
	return Vector2(65 + [2, 3, 0, 1][i] * 82, 348)


func _arrow(pos: Vector2, direction: int, color: Color) -> void:
	draw_set_transform(pos, direction * PI / 2)
	line([Vector2(-12, 0), Vector2(12, 0)], color, 5)
	line([Vector2(1, -11), Vector2(12, 0), Vector2(1, 11)], color, 5)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	backdrop(Vector2(142, 200), Vector2(242, 232), Color("7fc6f2"), Color("d7f0ff"))
	for i in 25:
		var point := _pos(Vector2i(i % 5, i / 5))
		draw_circle(point, 4, WHITE, true, -1, true)
	for cell in _clouds:
		var pos := _pos(cell)
		oval(pos + Vector2(0, 3), Vector2(19, 10), Color("73649d"))
		draw_circle(pos - Vector2(2, 4), 11, Color("73649d"), true, -1, true)
		line([pos + Vector2(2, -3), pos + Vector2(-3, 5), pos + Vector2(3, 5), pos + Vector2(-1, 14)], GOLD, 3)
	for j in _route.size() - 1:
		var a := _pos(_route[j])
		var b := _pos(_route[j + 1])
		draw_dashed_line(a, b, Color("8659bc") if j < 4 else BERRY, 4, 6, true, true)
	for cell in _rings:
		var pos := _pos(cell)
		draw_circle(pos, 15, WHITE, false, 9, true)
		draw_circle(pos, 15, GOLD, false, 5, true)
		if cell in _route.slice(0, int(_distance) + 1):
			star(pos, 24)
	item("flags", _pos(_finish), 43)
	var leg := maxi(0, mini(int(_distance), _route.size() - 2))
	var start := _pos(_route[leg])
	var end := _pos(_route[mini(leg + 1, _route.size() - 1)])
	var here := start.lerp(end, _distance - leg)
	var heading := (end - start).angle()
	for side in [-1, 1]:
		paper_plane(here + Vector2(-13, side * 12).rotated(heading), heading, LILAC, 0.39)
	paper_plane(here, heading, PINK, 0.78)
	for j in 4:
		var pos := Vector2(313, 119 + j * 54)
		var flying := busy and j == int(_distance) % 4
		box(pos, Vector2(58, 46), GOLD if flying else Color("f2e7ff"), WHITE, 14)
		if j < _plan.size():
			_arrow(pos, _plan[j], INK)
		else:
			draw_circle(pos, 5, LILAC, true, -1, true)
		if not done:
			box(_key(j), Vector2(68, 46), CREAM if _plan.size() < 4 else Color("ede2f3"))
			_arrow(_key(j), j, INK if _plan.size() < 4 else LILAC)
