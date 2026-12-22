extends "board.gd"
## Short illustrated conversations, clues and observations. Mistakes keep the current clue.

const ROUNDS := {
	&"diamond_tiara": [
		["«У меня за ухом кисточка. Где добавим цвета?»", "Красить", "Вязать", "Измерять", 0],
		["«Я выучу морской узел и хоть сто раз его повторю!»", "Красить", "Вязать", "Измерять", 1],
		["«Хочу проверить, что обе верёвки одной длины».", "Красить", "Вязать", "Измерять", 2],
	],
	&"fluttershy": [
		["Зайчонок зевает и ищет, куда положить голову.", "Вода", "Подушка", "Отойти", 1],
		["Лисёнок прячет нос. Он робеет, когда к нему подходят.", "Вода", "Подушка", "Отойти", 2],
		["Мишка облизнулся и потянулся к пустой миске.", "Вода", "Подушка", "Отойти", 0],
	],
	&"zecora": [
		["У тропинки, у ручья\nблещет капелька дождя.", "Звезда", "Капля", "Сердце", 1],
		["Хоть сейчас и день в лесу,\nночью я на небе сплю.", "Звезда", "Капля", "Сердце", 0],
		["Бьётся тихо, чуть слышно в тиши.\nЛист с таким же значком отыщи.", "Звезда", "Капля", "Сердце", 2],
		["Что за знак на листке у ручья?\nС ним и чашка нужна для питья.", "Звезда", "Капля", "Сердце", 1],
	],
	&"petunia_petals": [
		["На обороте написано «Солнце цвета мёда». Выбери краску.", "Роза", "Небо", "Мёд", 2],
		["Над ярмаркой сияло ясное голубое небо.", "Роза", "Небо", "Мёд", 1],
		["А флажок над крышей был в тон розам у окна.", "Роза", "Небо", "Мёд", 0],
	],
	&"flash_sentry": [
		["«Мне к окну, где свет горит даже ночью». Куда ведёт указатель?", "К чашке", "К фонарю", "К цветам", 1],
		["«Мне бы согреться с дороги за чашечкой чая».", "К чашке", "К фонарю", "К цветам", 0],
		["«Хочу купить букет к празднику».", "К чашке", "К фонарю", "К цветам", 2],
	],
}
const FINALS := {
	&"diamond_tiara": "Вместе украсили качели!",
	&"fluttershy": "В саду стало тихо. Все спят.",
	&"zecora": "Листья раскрылись, чай готов!",
	&"petunia_petals": "Теперь ярмарка снова в цвете!",
	&"flash_sentry": "Все гости нашли дорогу!",
}
const LETTERS := [
	["«Мы обещали вместе запустить змея. А она ушла!»", "Когда ты пришёл?", "Где ты её ждал?"],
	["«Я ждала до заката! А потом пошёл дождь».", "Куда ты пришла?", "В какое время?"],
	["Напиши обоим, где и когда встретиться.", "У школы в полдень", "В саду на закате"],
]
const ANSWERS := [
	["«Я пришёл в полдень».", "«Я ждал у школы». "],
	["«Я весь вечер была в саду».", "«К вечеру, как обычно». "],
]
var _reply := ""
var _side := 0
var _marks: Array[int] = []


func build() -> void:
	if host == &"starlight_glimmer":
		var letter: Array = LETTERS[step]
		prompt(letter[0], 3)
		caption(_reply, Vector2(188, 262))
		for i in 2:
			target(i, Vector2(188, 326 + 69 * i), Vector2(312, 52), letter[i + 1], letter[i + 1], &"AlbumTab")
	elif host == &"daring_do":
		if step < 2:
			prompt("Поворачивай находку. Коснись метки на каждой из двух её сторон.", 2, "Метка")
			choices(["Повернуть"], 403, 3)
			if _side % 2 == 0 and _side not in _marks:
				target(4, CENTER, Vector2(90, 90), "Рассмотреть метку")
		else:
			hint.text = "Одна метка похожа на письмо, другая на сердце. Что это за вещь?"
			progress.text = "Подпись к экспонату"
			choices(["Чайник", "Валентинка", "Ключ"])
	else:
		var all: Array = ROUNDS[host]
		var row: Array = all[step]
		prompt(row[0], all.size())
		choices(row.slice(1, 4))
		if host in [&"zecora", &"flash_sentry", &"petunia_petals"]:
			for i in 3:
				target(i + 3, Vector2(72 + 116 * i, 296), Vector2(92, 96), row[i + 1])


func choose(index: int) -> void:
	if host == &"starlight_glimmer":
		if step == 2:
			win("«%s. Принесём змея вместе!»" % LETTERS[2][index + 1])
			return
		_reply = ANSWERS[step][index]
		step += 1
	elif host == &"daring_do":
		if index == 3:
			_side = (_side + 1) % 4
		elif index == 4:
			_marks.append(_side)
			step += 1
		elif index == 1:
			win("Нашлась старинная валентинка!")
			return
		else:
			hint.text = "Какая подпись объясняет и сердце, и письмо?"
			return
	else:
		var all: Array = ROUNDS[host]
		var row: Array = all[step]
		if index % 3 != row[4]:
			progress.text = "Посмотри ещё раз. Что подходит?"
			return
		step += 1
		if step == all.size():
			win(FINALS[host])
			return
	chime(step + 1)
	refresh()


func _draw() -> void:
	match host:
		&"starlight_glimmer":
			picture(LETTER, Vector2(188, 165), 144)
			picture(HEART, Vector2(188, 177), 42)
		&"daring_do":
			box(CENTER, Vector2(188 if _side % 2 == 0 else 44, 190), GOLD, BERRY, 33)
			if _side % 2 == 0:
				disc(CENTER, 56, CREAM)
				picture(LETTER if _side == 0 else HEART, CENTER, 69)
			for i in _marks:
				picture(LETTER if i == 0 else HEART, Vector2(52 + i * 136, 155), 55)
		&"diamond_tiara":
			for x in [80, 296]:
				draw_line(Vector2(x, 109), Vector2(x, 326), Color("a96f58"), 15, true)
				draw_line(Vector2(188 + (x - 188) * 0.44, 105), Vector2(188 + (x - 188) * 0.44, 290), GOLD, 6, true)
			box(Vector2(188, 106), Vector2(264, 21), MINT, INK, 9)
			box(Vector2(188, 290), Vector2(148, 18), PINK if step else CREAM, BERRY, 8)
			if step >= 2:
				item("bow", Vector2(138, 281), 42)
			if done:
				item("flags", Vector2(188, 163), 184)
		&"fluttershy":
			if step == 0:
				picture(BUNNY, CENTER, 186)
			else:
				var fur := Color("ea9561") if step == 1 else Color("c38e76")
				for side in [-1, 1]:
					var ear := CENTER + Vector2(60 * side, -56)
					if step == 1:
						polygon([ear + Vector2(0, -49), ear + Vector2(26, 19), ear + Vector2(-26, 19)], fur, WHITE, 5)
					else:
						disc(ear, 29, fur)
				disc(CENTER, 81, fur)
				oval(CENTER + Vector2(0, 29), Vector2(34, 24), CREAM)
				oval(CENTER + Vector2(0, 19), Vector2(10, 7), INK)
				for x in [-32, 32]:
					var eye := CENTER + Vector2(x, -6)
					if done:
						draw_arc(eye, 10, 0, PI, 12, INK, 4, true)
					else:
						draw_circle(eye, 8, INK, true, -1.0, true)
						draw_circle(eye + Vector2(-2, -3), 3, WHITE)
		&"petunia_petals":
			box(Vector2(188, 173), Vector2(264, 157), BLUE if step > 1 else Color("e6e2eb"))
			disc(Vector2(121, 145), 30, GOLD if step else WHITE)
			item("birdhouse", Vector2(210, 199), 110)
			draw_line(Vector2(210, 162), Vector2(210, 109), BERRY, 4, true)
			polygon([Vector2(210, 109), Vector2(253, 120), Vector2(210, 133)], PINK if done else WHITE)
			for i in 3:
				disc(Vector2(72 + i * 116, 305), 34, COLORS[i])
		&"flash_sentry":
			item("lantern", Vector2(188, 164), 118)
			for i in 3:
				item(["tea", "lantern", "bouquet"][i], Vector2(72 + i * 116, 296), 86)
		&"zecora":
			item("tea", Vector2(188, 166), 126)
			for i in 3:
				var p := Vector2(72 + 116 * i, 296)
				if step >= 3:
					item("tea", p, 94)
				else:
					oval(p, Vector2(35, 46), MINT)
					draw_line(p - Vector2(0, 40), p + Vector2(0, 57), MINT.darkened(0.23), 4, true)
				match i:
					0: star(p, 38)
					1: disc(p, 13, BLUE)
					2: picture(HEART, p, 33)
