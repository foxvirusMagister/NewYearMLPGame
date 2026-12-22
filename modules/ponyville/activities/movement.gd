extends "board.gd"
## No timed misses. Moving the basket starts a fall, and traced routes also accept individual taps.

const RINGS := [Vector2(66, 291), Vector2(114, 152), Vector2(190, 237), Vector2(278, 155), Vector2(312, 313)]
const GLASS := [Vector2(156, 125), Vector2(82, 171), Vector2(129, 231), Vector2(74, 297), Vector2(155, 330)]
const LABELS := ["Слева", "В центре", "Справа"]
var _lane := 1
var _basket := 1
var _fall := 0.0
var _path: Array[int] = []
var _tracing := false
var _apple_ready := false


func prepare() -> void:
	_lane = rng.randi_range(0, 2)


func build() -> void:
	match host:
		&"rainbow_dash", &"sunset_shimmer":
			var flying := host == &"rainbow_dash"
			if step == 5:
				hint.text = "Осталось пролететь по радуге!" if flying else "Выбери знак для своего витража."
				if flying:
					action(10, "Взлететь")
				else:
					choices(["Звезда", "Сердце"], 403, 10)
				return
			prompt("Проведи пальцем через кольца или касайся их по очереди." if flying else "Соедини пять точек слева. Справа появится зеркальный узор.", 5, "Кольцо" if flying else "Точка")
			for i in 5:
				if i not in _path:
					target(i, RINGS[i] if flying else GLASS[i], Vector2(60, 60), "Кольцо %d" % (i + 1) if flying else "Точка %d" % (i + 1))
		&"applejack":
			if not _apple_ready:
				prompt("Коснись спелого яблока, чтобы качнуть ветку.", 6, "Яблоко")
				target(3, Vector2(_x(_lane), 162), Vector2(94, 92), "Потрясти ветку")
			else:
				prompt("Куда подставить корзинку?", 6, "Яблоко")
				choices(LABELS)
		&"snails":
			prompt("Подставь корзинку под тень мяча. Выбери дорожку внизу.", 5, "Мяч")
			choices(LABELS)


func _gui_input(event: InputEvent) -> void:
	if host not in [&"rainbow_dash", &"sunset_shimmer"] or busy or done or step == 5:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_tracing = event.pressed
	if event is InputEventMouseMotion and _tracing and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_trace_at(event.position)


func _trace_at(point: Vector2) -> void:
	for i in 5:
		var pos: Vector2 = RINGS[i] if host == &"rainbow_dash" else GLASS[i]
		if i not in _path and point.distance_to(pos) < 33.0:
			act(i)
			break


func choose(index: int) -> void:
	if host in [&"rainbow_dash", &"sunset_shimmer"]:
		if step == 5:
			pattern = index - 10
			if host == &"sunset_shimmer":
				win("Свет заполнил обе половины витража!")
			else:
				busy = true
				var flight := create_tween()
				flight.tween_method(_move, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
				flight.tween_callback(win.bind("Все пять колец пройдены!"))
			return
		_path.append(index)
		step += 1
		chime(step)
		refresh()
		return
	if index == 3:
		_apple_ready = true
		chime(2)
		refresh()
		return
	_basket = index
	if _basket != _lane:
		progress.text = "Посмотри, куда падает тень."
		queue_redraw()
		return
	busy = true
	var tween := create_tween()
	tween.tween_method(_move, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_caught)


func _move(t: float) -> void:
	_fall = t
	queue_redraw()


func _caught() -> void:
	step += 1
	chime(step)
	busy = false
	if step == (6 if host == &"applejack" else 5):
		win("Шесть яблок в корзине!" if host == &"applejack" else "Все пять мячей пойманы!")
		return
	_fall = 0.0
	_lane = (_lane + rng.randi_range(1, 2)) % 3
	_apple_ready = false
	refresh()


func _x(i: int) -> float:
	return 72.0 + i * 116


func _draw() -> void:
	if host in [&"rainbow_dash", &"sunset_shimmer"]:
		_draw_path()
		return
	box(Vector2(188, 231), Vector2(349, 266), Color("e6f4fb"))
	if host == &"applejack":
		for i in 3:
			oval(Vector2(_x(i), 132), Vector2(59, 39), MINT)
		line([Vector2(28, 147), Vector2(182, 136), Vector2(348, 148)], Color("a96c54"), 11)
	else:
		for i in 3:
			oval(Vector2(_x(i), 144), Vector2(52, 25), WHITE)
	oval(Vector2(_x(_lane), 273), Vector2(36, 10), Color("5b45658a"))
	if host == &"applejack":
		item("apple", Vector2(_x(_lane), (191 if _apple_ready else 161) + _fall * 112), 80)
	else:
		var pos := Vector2(lerpf(188.0, _x(_lane), _fall), 160 + _fall * 142)
		disc(pos, 36, GOLD)
		star(pos, 41)
	item("basket", Vector2(_x(_basket), 316), 92)


func _draw_path() -> void:
	var flying := host == &"rainbow_dash"
	var points: Array = RINGS if flying else GLASS
	box(Vector2(188, 230), Vector2(349, 275), Color("d7f0ff") if flying else INK, WHITE, 54)
	if not flying:
		draw_line(Vector2(188, 98), Vector2(188, 356), GOLD, 4)
	for side in ([1] if flying else [1, -1]):
		for index in _path.size() - 1:
			var a: Vector2 = points[_path[index]]
			var b: Vector2 = points[_path[index + 1]]
			a.x = 188 + (a.x - 188) * side
			b.x = 188 + (b.x - 188) * side
			if flying:
				for i in 5:
					var d := a.direction_to(b).orthogonal() * (i - 2) * 4
					draw_line(a + d, b + d, COLORS[i], 4.5, true)
			else:
				draw_line(a, b, COLORS[index], 8, true)
		for i in 5:
			var pos: Vector2 = points[i]
			pos.x = 188 + (pos.x - 188) * side
			draw_circle(pos, 23, WHITE, false, 9.0, true)
			draw_circle(pos, 23, COLORS[i], false, 5.0, true)
			if i in _path:
				star(pos, 28)
	if flying and _fall > 0:
		var index := mini(floori(4 * _fall), 3)
		var a: Vector2 = RINGS[_path[index]]
		var b: Vector2 = RINGS[_path[index + 1]]
		picture(LETTER, a.lerp(b, 4 * _fall - index), 45)
	if not flying and done:
		picture(STAR if pattern == 0 else HEART, CENTER, 53)
