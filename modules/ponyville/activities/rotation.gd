extends "board.gd"
## Short orientation puzzles. The marked direction remains visible for the whole turn.

const OBJECTS := {
	&"discord": ["tea", "Направь каплю в чашку.", "Налить чай", "Три чашки наполнены!"],
	&"fleetfoot": ["kite", "Поверни ветер к воздушному змею.", "Отпустить самолётики", "Оба самолётика у цели!"],
	&"sombra": ["lantern", "Направь луч на фонарь.", "Зажечь фонарь", "Три луча осветили архив!"],
	&"nightmare_moon": ["star", "Совмести стрелку диска со звездой.", "Зажечь звезду", "Созвездие отразилось во льду!"],
	&"soarin": ["pie", "Направь разрез к кусочку пирога.", "Разрезать поровну", "Каждому досталось поровну!"],
	&"spitfire": ["flags", "Задай курс к флажкам.", "Выполнить манёвр", "Звено у финиша!"],
}
const TARGETS := [1, 3, 2]
const PIVOT := Vector2(188, 206)
var _direction := 0


func build() -> void:
	prompt(OBJECTS[host][1], 2 if host == &"soarin" else 3)
	choices(["Влево", "Вправо"], 343)
	action(2, OBJECTS[host][2], 408)


func choose(index: int) -> void:
	if index == 2:
		if _direction != TARGETS[step]:
			progress.text = "Поверни стрелку к цели."
			return
		step += 1
		chime(step + 3)
		if step == (2 if host == &"soarin" else 3):
			win(OBJECTS[host][3])
			return
		refresh()
	else:
		_direction = posmod(_direction + (1 if index else -1), 4)
		chime(_direction)
		queue_redraw()


func _draw() -> void:
	disc(PIVOT, 89, LILAC if host in [&"sombra", &"nightmare_moon"] else BLUE)
	for i in 4:
		var pos := PIVOT + Vector2.UP.rotated(i * PI / 2) * 87
		if i == TARGETS[step - 1 if done else step]:
			if host == &"nightmare_moon":
				star(pos, 56)
			else:
				item(OBJECTS[host][0], pos, 58)
		else:
			disc(pos, 7, CREAM)
	draw_set_transform(PIVOT, _direction * PI / 2)
	polygon([Vector2(-13, 30), Vector2(-13, -22), Vector2(-26, -22), Vector2(0, -56),
		Vector2(26, -22), Vector2(13, -22), Vector2(13, 30)], GOLD, WHITE)
	draw_set_transform(Vector2.ZERO)
	disc(PIVOT, 10, PINK)
	for i in step:
		star(Vector2(50, 134 + i * 57), 35)
