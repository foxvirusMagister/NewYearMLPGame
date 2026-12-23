extends "board.gd"
## A reversible fitting table. Each design keeps its preview until explicitly accepted.

const STEPS := {
	&"rarity": [
		["Какую юбку сошьём?", "Пышную", "Прямую", "Клёш"],
		["Выбери оттенок ткани.", "Роза", "Небо", "Мёд"],
		["Этот же узор будет на ленте."],
		["Где приколоть бант?", "Слева", "На поясе", "Справа"],
	],
	&"babs_seed": [
		["Какой длины оставить ленты?", "До плеч", "По пояс", "Длинные"],
		["Подровняй кончики.", "По дуге", "Ровно", "Уголком"],
		["Заплети ленты в косу.", "Туже", "Свободнее"],
		["Каким бантом завяжем?", "Розовым", "Голубым", "Медовым"],
	],
	&"apple_bloom": [
		["Поверни дощечки вдоль пазов на раме.", "Положить", "Поставить"],
		["Подбери крышу по вкусу.", "Роза", "Небо", "Мёд"],
		["Примерь жёрдочку под окошком.", "Слева", "В центре", "Справа"],
	],
	&"daisy": [
		["Какой формы будет букет?", "Круг", "Веер", "Сердце"],
		["Подрежь стебли под вазу.", "Покороче", "Подлиннее"],
		["Где поставить маленький бутон, чтобы его было видно?", "С краю", "За цветком", "Сверху"],
	],
}
const RESULTS := {
	&"rarity": "Платье готово, а узор остался на ленте!",
	&"babs_seed": "Коса заплетена!",
	&"apple_bloom": "У птички новый дом!",
	&"daisy": "Теперь видно каждый бутон!",
}
var _design: Array[int] = []


func build() -> void:
	var steps: Array = STEPS[host]
	step = _design.size()
	if step == steps.size():
		prompt("Посмотри, как получилось. Оставим так?", step + 1)
		action(10, "Оставить как есть", 366)
	else:
		var row: Array = steps[step]
		prompt(row[0], steps.size() + 1)
		choices(WorldCatalog.RIBBONS.values() if host == &"rarity" and step == 2 else row.slice(1), 365)
	if step:
		target(11, Vector2(188, 423), Vector2(216, 45), "Отменить последний шаг", "На шаг назад")


func choose(index: int) -> void:
	if index == 11:
		_design.pop_back()
	elif index == 10:
		if host == &"rarity":
			pattern = _design[2]
		win(RESULTS[host])
		return
	elif host == &"apple_bloom" and step == 0 and index == 0:
		hint.text = "Пазы идут сверху вниз. Попробуй поставить дощечки вертикально."
		return
	elif host == &"daisy" and step == 2 and index == 1:
		hint.text = "Большой цветок закрыл бутон. Поставь его с краю или сверху."
		return
	else:
		_design.append(index)
		chime(step + 1)
	refresh()


func _draw() -> void:
	oval(Vector2(188, 311), Vector2(116, 13), SHADOW)
	match host:
		&"rarity": _dress()
		&"babs_seed": _braid()
		&"apple_bloom": _house()
		&"daisy": _flowers()


func _dress() -> void:
	draw_line(Vector2(188, 104), Vector2(188, 308), BERRY, 7)
	box(Vector2(188, 308), Vector2(104, 13), GOLD, BERRY, 7, 2)
	disc(Vector2(188, 105), 11, GOLD)
	var fabric: Color = COLORS[_design[1]] if step > 1 else Color("ecd9f7")
	var width: int = [108, 48, 83][_design[0]] if step else 75
	polygon([Vector2(144, 129), Vector2(170, 119), Vector2(188, 138), Vector2(206, 119), Vector2(232, 129),
		Vector2(218, 183), Vector2(188 + width, 276), Vector2(188, 291), Vector2(188 - width, 276), Vector2(158, 183)], fabric)
	for side in [-1, 1]:
		line([Vector2(188 + 15 * side, 186), Vector2(188 + width * 0.63 * side, 279)], fabric.darkened(0.13), 7)
	box(Vector2(188, 184), Vector2(79, 14), CREAM, WHITE, 5, 2)
	if step > 2:
		for i in 3:
			for j in 3:
				var pos := Vector2(188 + (j - 1) * (21 + i * (width - 25) / 4.0), 209 + 26 * i)
				match _design[2]:
					0: draw_circle(pos, 5, WHITE, true, -1.0, true)
					1: star(pos, 19)
					2: picture(HEART, pos, 17)
	if step > 3:
		item("bow", Vector2(188 + 32 * (_design[3] - 1), 184), 57)


func _braid() -> void:
	var length: float = [121, 152, 185][_design[0]] if step else 185
	box(Vector2(188, 103), Vector2(151, 15), GOLD, BERRY, 8)
	for i in 3:
		var strip: Array = []
		for j in 40:
			var t := j / 39.0
			var x := 36.0 * (i - 1)
			if step > 2:
				x = cos(TAU * (i / 3.0 + t * (3.0 if _design[2] == 0 else 2.0))) * 23
			var offset: float = [(i % 2) * 12 - 6, 0, (i % 2) * 24 - 12][_design[1]] if step > 1 else i * 6
			strip.append(Vector2(188 + x, 111 + (length + offset) * t))
		line(strip, BERRY, 26)
		line(strip, COLORS[i], 21)
	if step > 3:
		var pos := Vector2(188, 97 + length)
		for side in [-1, 1]:
			disc(pos + Vector2(21 * side, 0), 20, COLORS[_design[3]])
		star(pos, 28)


func _house() -> void:
	box(Vector2(188, 225), Vector2(160, 162), CREAM, Color("b76b52"))
	for i in 5:
		box(Vector2(130 + i * 29, 225), Vector2(28, 145), GOLD if step else WHITE, Color("e6ad76"), 6, 2)
	if step >= 1:
		disc(Vector2(188, 209), 30, INK)
	if step >= 2:
		polygon([Vector2(83, 169), Vector2(188, 96), Vector2(293, 169)], COLORS[_design[1]])
		star(Vector2(188, 138), 26)
	if step >= 3:
		var perch := Vector2(188 + 34 * (_design[2] - 1), 265)
		box(perch, Vector2(72, 15), MINT, INK, 7, 2)
		if done:
			disc(perch - Vector2(0, 29), 23, BLUE)
			draw_circle(perch + Vector2(7, -34), 3.0, INK)
			polygon([perch + Vector2(18, -33), perch + Vector2(32, -28), perch + Vector2(18, -22)], GOLD, BERRY, 1.5)


func _flowers() -> void:
	var spread: float = [63, 83, 57][_design[0]] if step else 62
	for i in 3:
		var rise := 0.0 if step < 2 else [14.0, -12.0][_design[1]] as float
		if i == 1 and step:
			rise += [-35, 0, 40][_design[0]]
		var center := Vector2(188 + spread * (i - 1), 159 + rise)
		draw_line(center, Vector2(188, 264), MINT.darkened(0.14), 7, true)
		for j in 7:
			disc(center + Vector2.from_angle(j * TAU / 7) * 21, 14, COLORS[i])
		disc(center, 14, CREAM)
	if step > 2:
		var small := Vector2(74, 199) if _design[2] == 0 else Vector2(243, 107)
		draw_line(small, Vector2(188, 253), MINT, 4, true)
		disc(small, 17, LILAC)
	box(Vector2(188, 268), Vector2(111, 86), BLUE, WHITE, 32)
	box(Vector2(188, 232), Vector2(123, 16), MINT)
	picture(HEART, Vector2(188, 270), 35)
