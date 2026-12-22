extends "board.gd"
## Every sound cue has a visual counterpart. A rest occupies a whole beat.

const STONES := [Vector2(86, 315), Vector2(189, 254), Vector2(284, 352)]
const NAMES := ["Пауза", "До", "Ми", "Соль", "Ля"]
const NOTES := [0, 60, 64, 67, 69]
const RITUALS := ["Поклон", "Хлопок", "Прыжок"]
var _score := [-1, -1, -1, -1]
var _beat := -1
var _struck: Array[int] = []
var _wave := 0.0
var _recipe := [1, 0, 2]


func prepare() -> void:
	_recipe = _recipe.slice(rng.randi_range(0, 2)) + _recipe
	_recipe.resize(3)


func build() -> void:
	match host:
		&"sweetie_belle":
			hint.text = "Коснись такта, чтобы менять ноту или поставить паузу."
			progress.text = "Заполни все четыре такта"
			for i in 4:
				var pos := Vector2(62 + i * 84, 224)
				target(i, pos, Vector2(76, 222), "Такт %d" % (i + 1))
				caption(NAMES[_score[i]] if _score[i] >= 0 else "+", pos + Vector2(0, 85), 78, 16)
			if not -1 in _score and _score.max() > 0:
				action(4, "Сыграть дуэт")
				progress.text = "Можно изменить ноты"
		&"maud_pie":
			prompt("Коснись каждого камня у воды. Смотри, как меняется отражение.", 3, "Камень")
			for i in 3:
				if i not in _struck:
					target(i, STONES[i], Vector2(88, 83), "Камень %d" % (i + 1))
		&"granny_smith":
			if step < 3:
				prompt("Повтори ритуал по порядку.", 3, "Движение")
				for i in 3:
					caption(RITUALS[_recipe[i]], Vector2(72 + 116 * i, 127), 113, 15, WHITE if i < step else INK)
				choices(RITUALS)
			elif step == 3:
				prompt("Осталось хорошенько помешать варенье.", 6)
				action(3, "Помешать")
			else:
				prompt("Коснись крышки каждой баночки.", 2)
				progress.text = "Закрыто %d из 2" % _struck.size()
				for i in 2:
					if i not in _struck:
						target(i, Vector2(106 + 164 * i, 227), Vector2(153, 167), "Закрыть баночку %d" % (i + 1))


func choose(index: int) -> void:
	match host:
		&"sweetie_belle":
			if index < 4:
				_score[index] = (_score[index] + 1) % NOTES.size()
				if _score[index] > 0:
					note.emit(NOTES[_score[index]])
				refresh()
			else:
				_perform()
		&"maud_pie":
			_struck.append(index)
			step += 1
			note.emit([48, 55, 60][index])
			busy = true
			var ripple := create_tween()
			ripple.tween_method(_ripple, 0.0, 1.0, 0.68)
			ripple.tween_callback(func() -> void:
				busy = false
				if step == 3:
					win("В озере зажглись звёзды.")
				else:
					refresh())
		&"granny_smith":
			if step < 3 and _recipe[step] != index:
				hint.text = "Подсмотри в рецепт. Сейчас нужен " + RITUALS[_recipe[step]].to_lower() + "."
				return
			if step >= 4:
				_struck.append(index)
			step += 1
			chime(index + 1)
			if step == 6:
				win("Две баночки лета готовы!")
			else:
				refresh()


func _ripple(t: float) -> void:
	_wave = t
	queue_redraw()


func _perform() -> void:
	busy = true
	hint.text = "Слушай свою мелодию и следи за огоньком."
	progress.text = "Играет дуэт"
	var phrase := create_tween()
	for i in 4:
		phrase.tween_callback(_play_beat.bind(i))
		phrase.tween_interval(0.52)
	phrase.tween_callback(win.bind("Вот как звучит твой первый дуэт!"))


func _play_beat(i: int) -> void:
	_beat = i
	note.emit([48, 45, 43, 48][i])
	if _score[i]:
		note.emit(NOTES[_score[i]])
	queue_redraw()


func _draw() -> void:
	match host:
		&"sweetie_belle":
			for i in 4:
				var x := 62 + i * 84
				box(Vector2(x, 224), Vector2(76, 225), CREAM if i == _beat else Color("f5eafa"))
				for j in 5:
					draw_line(Vector2(x - 34, 157 + 23 * j), Vector2(x + 34, 157 + 23 * j), Color("cca9d2"), 2, true)
				if _score[i] > 0:
					var pos := Vector2(x, 265 - 23 * _score[i])
					disc(pos, 13, COLORS[_score[i]])
					draw_line(pos + Vector2(11, 0), pos + Vector2(11, -43), INK, 4, true)
				elif _score[i] == 0:
					box(Vector2(x, 208), Vector2(30, 11), INK, INK, 2, 0)
		&"maud_pie":
			box(Vector2(188, 254), Vector2(338, 320), Color("535690"), WHITE, 55)
			if step >= 1:
				oval(Vector2(188, 276), Vector2(146, 104), Color("648cb9"))
			if step >= 2:
				disc(Vector2(124, 160), 36, CREAM)
				draw_circle(Vector2(138, 150), 32, Color("535690"), true, -1.0, true)
				for i in 8:
					oval(Vector2(123, 236 + i * 8), Vector2(20 + 6 * sin(i), 2), Color("ffedc89e"))
			if step >= 3:
				for pos: Vector2 in [Vector2(220, 147), Vector2(271, 185), Vector2(175, 186), Vector2(216, 316), Vector2(276, 270), Vector2(174, 300)]:
					star(pos, 18)
			for i in 3:
				if i in _struck:
					oval(STONES[i], Vector2(42, 18), CREAM, false, 4)
				item("stone", STONES[i], 81)
			if _struck and _wave < 1:
				oval(STONES[_struck.back()], Vector2(44, 21) * (1.0 + _wave), Color(1, 1, 1, 1 - _wave), false, 4)
		&"granny_smith":
			if step < 4:
				if step < 3:
					for i in 3:
						box(Vector2(72 + i * 116, 127), Vector2(104, 51), BERRY if i < step else CREAM, GOLD if i == step else WHITE)
				item("jam", Vector2(188, 257), 176)
			else:
				for i in 2:
					var pos := Vector2(106 + 164 * i, 227)
					item("jam", pos, 151)
					if i in _struck:
						star(pos + Vector2(0, -68), 53)
