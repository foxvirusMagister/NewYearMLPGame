extends "board.gd"
## Each layout lists the entrance row, mirror cells in a 5 × 5 room, solved slants and gems.
## A 1 is a rising diagonal. Reflecting the room vertically also reverses every slant.

const ROOMS := [
	[3, [16, 1, 4, 24, 22, 7], [1, 1, 0, 1, 0, 1], [6, 14, 8]],
	[1, [8, 23, 20, 10, 14, 4, 1], [0, 1, 0, 1, 1, 0, 1], [18, 12, 16]],
	[2, [10, 0, 2, 22, 24, 9, 6], [1, 1, 0, 0, 1, 0, 1], [5, 17, 16]],
]
const UNDO := 7
const RESET := 8

var _source: Vector2i
var _mirrors: Array[Vector2i] = []
var _rise: Array[int] = []
var _gems: Array[Vector2i] = []
var _beam: Array[Vector2] = []
var _lit: Array[Vector2i] = []
var _history: Array[int] = []


func prepare() -> void:
	var room: Array = ROOMS[rng.randi_range(0, ROOMS.size() - 1)]
	var flip := rng.randi_range(0, 1)
	_source = Vector2i(-1, 4 - room[0] if flip else room[0])
	for i in room[1].size():
		_mirrors.append(_cell(room[1][i], flip))
		_rise.append(room[2][i] ^ flip)
	for id: int in room[3]:
		_gems.append(_cell(id, flip))
	var indices := range(_mirrors.size())
	mix(indices)
	for i in rng.randi_range(4, indices.size()):
		_rise[indices[i]] ^= 1
	_trace()


func _cell(id: int, flip: int) -> Vector2i:
	return Vector2i(id % 5, 4 - id / 5 if flip else id / 5)


func _pos(cell: Vector2i) -> Vector2:
	var point := Vector2(78, 118) + Vector2(cell) * 54
	return point.clamp(Vector2(36, 90), Vector2(340, 362))


func _trace() -> void:
	_lit.clear()
	_beam.assign([_pos(_source)])
	var ray := Vector2i.RIGHT
	var pos := _source
	# At most four entry directions per cell, even for a closed reflection path.
	for i in 5 * 5 * 4:
		pos += ray
		if not Rect2i(0, 0, 5, 5).has_point(pos):
			_beam.append(_pos(pos))
			return
		var mirror := _mirrors.find(pos)
		if mirror >= 0:
			_beam.append(_pos(pos))
			ray = Vector2i(ray.y, ray.x) * (-1 if _rise[mirror] else 1)
		elif pos in _gems and pos not in _lit:
			_lit.append(pos)


func build() -> void:
	hint.text = "Касайся зеркал, чтобы повернуть их. Освети одним лучом все три кристалла сразу."
	progress.text = "Светятся кристаллы  ·  %d из 3" % _lit.size()
	for i in _mirrors.size():
		var direction := "вверх" if _rise[i] else "вниз"
		target(i, _pos(_mirrors[i]), Vector2(50, 50), "Зеркало %d, наклон %s" % [i + 1, direction])
	choices(["Отменить ход", "Сначала"], 409, UNDO)
	_buttons[UNDO].disabled = _history.is_empty()
	_buttons[RESET].disabled = _history.is_empty()


func choose(i: int) -> void:
	if i == UNDO or i == RESET:
		while _history:
			_rise[_history.pop_back()] ^= 1
			if i == UNDO:
				break
	else:
		_rise[i] ^= 1
		_history.append(i)
	_trace()
	chime(1 + _lit.size() * 2)
	if _lit.size() == 3:
		win("В свете кристаллов проступили башни старого города.")
	else:
		refresh()


func _draw() -> void:
	backdrop(Vector2(188, 226), Vector2(348, 288), Color("332858"), Color("835ba4"))
	for i in 25:
		var point := _pos(_cell(i, 0))
		sparkle(point, 5, Color("f6dcff66"))
	for i in _mirrors.size():
		var pos := _pos(_mirrors[i])
		box(pos, Vector2(45, 45), Color("594d87"), Color("baa8ed"), 13, 2)
	for width in [17, 9, 5, 2]:
		var color: Color = {17: Color("ffc26433"), 9: Color("ffce7080"), 5: GOLD, 2: WHITE}[width]
		line(_beam, color, width)
	star(_pos(_source), 39)
	for i in _mirrors.size():
		var pos := _pos(_mirrors[i])
		var offset := Vector2(14, -14 if _rise[i] else 14)
		draw_line(pos - offset, pos + offset, WHITE, 10, true)
		draw_line(pos - offset, pos + offset, BLUE, 5, true)
		sparkle(pos - offset, 6)
	for cell in _gems:
		_crystal(_pos(cell), cell in _lit)
	if done:
		for i in 7:
			var base := Vector2(86 + 34 * i, 433)
			var roof := base - Vector2(0, [21, 33, 25, 45, 25, 33, 21][i])
			box((base + roof) / 2, Vector2(32, base.y - roof.y), LILAC, WHITE, 4, 2)
			polygon([roof - Vector2(17, 0), roof - Vector2(0, 20), roof + Vector2(17, 0)], INK, WHITE, 2)
			sparkle(roof + Vector2(0, 10), 6, CREAM)


func _crystal(pos: Vector2, lit: bool) -> void:
	if lit:
		draw_circle(pos, 24, Color("fff5ad66"), true, -1, true)
	var tip := pos - Vector2(0, 20)
	var left := pos - Vector2(16, 4)
	var right := pos + Vector2(16, -4)
	var foot := pos + Vector2(0, 20)
	polygon([tip, right, foot, left], GOLD if lit else LILAC, WHITE)
	polygon([tip, left, foot, pos], CREAM if lit else Color("8a60ce"), WHITE, 1.5)
	line([left, pos, right], WHITE, 2)
	if lit:
		sparkle(tip + Vector2(10, 0), 10)
