extends "board.gd"
## A mark on the crust cuts just before the corresponding wedge, clockwise.

const SERVE := 10
const PLATE := Vector2(188, 228)
const PORTIONS := [Color("ffcc80"), Color("ffa5b7"), Color("cda7f5")]

var _berries: Array[int] = []
var _cuts: Array[int] = []


func prepare() -> void:
	# Each group adds up to six. Different lengths keep equal angles from being the answer.
	var groups := [[3, 2, 1], [1, 1, 1, 2, 1]] if step == 0 else [[1, 2, 3], [2, 2, 2], [1, 1, 2, 2]]
	mix(groups)
	_berries.clear()
	_cuts.clear()
	for group: Array in groups:
		mix(group)
		_berries.append_array(group)
	for i in rng.randi_range(0, _berries.size() - 1):
		_berries.push_back(_berries.pop_front())


func _at(slot: float, radius: float) -> Vector2:
	return PLATE + Vector2.UP.rotated(slot * TAU / _berries.size()) * radius


func _portion(i: int) -> int:
	# Wedges before the first cut belong to the portion that wraps past twelve o'clock.
	return posmod(_cuts.bsearch(i, false) - 1, _cuts.size())


func _sums() -> Array[int]:
	var sums: Array[int] = []
	sums.resize(_cuts.size())
	sums.fill(0)
	if _cuts:
		for i in _berries.size():
			sums[_portion(i)] += _berries[i]
	return sums


func build() -> void:
	hint.text = "Раздели пирог на %d части по 6 ягод. Ставь и снимай разрезы на кружках по краю." % (step + 2)
	for i in _berries.size():
		var label := "Убрать разрез" if i in _cuts else "Наметить разрез"
		target(i, _at(i, 124), Vector2(46, 46), "%s перед долькой %d, ягод %d" % [label, i + 1, _berries[i]])
	var sums := _sums()
	progress.text = "Пирог %d из 2  ·  Разрезы %d из %d" % [step + 1, _cuts.size(), step + 2]
	if _cuts.size() == step + 2:
		if sums.count(6) == sums.size():
			action(SERVE, "Подать пирог")
		else:
			caption("Сними разрез и попробуй ещё раз.", Vector2(188, 408), 348, 16, BERRY)
	else:
		caption("Ягод в пироге  ·  %d" % ((step + 2) * 6), Vector2(188, 408), 320, 16)


func choose(i: int) -> void:
	if i == SERVE:
		chime(7)
		if step == 1:
			win("Оба пирога на столе! Всем поровну ягод.")
			return
		step += 1
		prepare()
	elif i in _cuts:
		_cuts.erase(i)
	elif _cuts.size() == step + 2:
		hint.text = "Для нового разреза сначала сними один из отмеченных."
		return
	else:
		_cuts.insert(_cuts.bsearch(i), i)
		chime(_cuts.size() + 1)
	refresh()


func _draw() -> void:
	disc(PLATE, 142, Color("b1dfed"))
	draw_circle(PLATE, 135, WHITE, false, 3, true)
	draw_circle(PLATE, 121, Color("bc623e"), true, -1, true)
	for i in 42:
		var pos := _at(i * _berries.size() / 42.0, 111)
		draw_circle(pos, 12, Color("eb914c"), true, -1, true)
		draw_circle(pos, 9, Color("ffcb71"), true, -1, true)
	for i in _berries.size():
		var wedge := PackedVector2Array([PLATE])
		for j in 17:
			wedge.append(_at(i + j / 16.0, 105))
		draw_colored_polygon(wedge, PORTIONS[_portion(i)] if _cuts.size() > 1 else Color("ffdd91"))
		draw_line(PLATE, _at(i, 108), Color("e58a58"), 2, true)
		for j in _berries[i]:
			var pos := _at(i + 0.5 + (j - (_berries[i] - 1) * 0.5) * 0.25, 68 if j == 1 and _berries[i] == 3 else 86)
			draw_circle(pos, 10, Color("ac335f"), true, -1, true)
			draw_circle(pos - Vector2(0, 1), 8, Color("f44170"), true, -1, true)
			draw_circle(pos - Vector2(3, 4), 2.5, WHITE, true, -1, true)
	var sums := _sums()
	for i in _berries.size():
		var pos := _at(i, 124)
		if i in _cuts:
			draw_line(PLATE, pos, BERRY, 7, true)
			draw_line(PLATE, pos, WHITE, 3, true)
			disc(pos, 15, MINT)
			sparkle(pos, 10)
		else:
			disc(pos, 10, Color("f79f70"))
			draw_circle(pos, 4, CREAM, true, -1, true)
	for i in _cuts.size():
		var end := _cuts[i + 1] if i + 1 < _cuts.size() else _cuts[0] + _berries.size()
		var pos := _at((_cuts[i] + end) / 2.0, 43)
		disc(pos, 15, Color("99ecd0") if sums[i] == 6 else CREAM)
		draw_string(get_theme_default_font(), pos - Vector2(18, -6), str(sums[i]), HORIZONTAL_ALIGNMENT_CENTER, 36, 18, INK)
	star(PLATE, 37)
