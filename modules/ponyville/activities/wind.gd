extends "board.gd"
## Move the numbered wind markers. A flight is safe when neither trail crosses itself or the other.

# Convex outline keeps intersections clear of the movable markers.
const SLOTS := [Vector2(72, 296), Vector2(45, 226), Vector2(72, 156),
	Vector2(304, 296), Vector2(331, 226), Vector2(304, 156)]
const TRAILS := [Color("dc5189"), Color("337dc6")]
const UNDO := 6
const LAUNCH := 7

var _order := [0, 1, 2, 3, 4, 5]
var _selected := -1
var _history: Array[Vector2i] = []
var _knots: Array[Vector2] = []
var _flight := 0.0
var _dragging := -1


func prepare() -> void:
	for attempt in 32:
		mix(_order)
		_find_knots()
		if _knots.size() >= 3 and _knots.size() <= 6 and _separated():
			return
	_order = [0, 5, 4, 2, 1, 3]
	_find_knots()


func _separated() -> bool:
	var misplaced := 0
	for i in _order.size():
		misplaced += int(_order[i] != i)
	if misplaced <= 2:
		return false
	for i in _knots.size():
		for j in i:
			if _knots[i].distance_to(_knots[j]) < 22:
				return false
	return true


func _point(lane: int, index: int) -> Vector2:
	if index == 0:
		return Vector2(144 + 88 * lane, 339)
	if index == 4:
		return Vector2(144 + 88 * lane, 113)
	return _marker(lane * 3 + index - 1)


func _marker(i: int) -> Vector2:
	if i == _dragging:
		return get_local_mouse_position().clamp(Vector2(36, 105), Vector2(340, 347))
	return SLOTS[_order[i]]


func _find_knots() -> void:
	_knots.clear()
	for i in 8:
		var a := _point(i / 4, i % 4)
		var b := _point(i / 4, i % 4 + 1)
		for j in i:
			if j == i - 1 and j / 4 == i / 4:
				continue
			var c := _point(j / 4, j % 4)
			var d := _point(j / 4, j % 4 + 1)
			var hit: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
			if hit != null:
				_knots.append(hit)


func build() -> void:
	hint.text = "Распутай пути. Перетащи кружок на другой или коснись обоих по очереди."
	progress.text = "Пересечений  ·  %d" % _knots.size()
	for i in 6:
		var lane := "Левый" if i < 3 else "Правый"
		var marker := target(i, SLOTS[_order[i]], Vector2(54, 54), "%s самолётик, метка %d" % [lane, i % 3 + 1])
		marker.set_drag_forwarding(_begin_drag.bind(i), _can_drop.bind(i), _drop.bind(i))
	if _knots.is_empty():
		hint.text = "Оба пути свободны! Можно отпускать самолётики."
		action(LAUNCH, "Запустить самолётики")
	else:
		choices(["Отменить ход"], 409, UNDO)
		_buttons[UNDO].disabled = _history.is_empty()


func _begin_drag(_at: Vector2, i: int) -> Variant:
	if busy or done:
		return null
	_dragging = i
	_selected = -1
	queue_redraw()
	return self


func _can_drop(_at: Vector2, data: Variant, i: int) -> bool:
	return data == self and _dragging >= 0 and _dragging != i and not busy and not done


func _drop(_at: Vector2, _data: Variant, i: int) -> void:
	_selected = _dragging
	_dragging = -1
	act(i)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _dragging >= 0:
		_dragging = -1
		queue_redraw()


func _input(event: InputEvent) -> void:
	if _dragging >= 0 and event is InputEventMouseMotion:
		queue_redraw()


func choose(i: int) -> void:
	if i == LAUNCH:
		busy = true
		_selected = -1
		var glide := create_tween()
		glide.tween_method(_move, 0.0, 4.0, 1.65).set_trans(Tween.TRANS_SINE)
		glide.tween_callback(win.bind("Ветер довёл оба самолётика до флажков!"))
		return
	if i == UNDO:
		var move: Vector2i = _history.pop_back()
		_swap(move.x, move.y)
	elif i == _selected:
		_selected = -1
	elif _selected < 0:
		_selected = i
	else:
		_history.append(Vector2i(_selected, i))
		_swap(_selected, i)
	chime(i)
	refresh()


func _swap(i: int, j: int) -> void:
	var slot: int = _order[i]
	_order[i] = _order[j]
	_order[j] = slot
	_selected = -1
	_find_knots()


func _move(t: float) -> void:
	if int(t) > int(_flight):
		chime(int(t) + 2)
	_flight = t
	queue_redraw()


func _draw() -> void:
	backdrop(Vector2(188, 226), Vector2(350, 286), Color("a6d9fc"), Color("ffdee9"))
	for pos in [Vector2(56, 125), Vector2(189, 312), Vector2(304, 232)]:
		oval(pos, Vector2(36, 12), Color("ffffff80"))
		oval(pos - Vector2(6, 9), Vector2(18, 14), Color("ffffff80"))
	for lane in 2:
		var path := []
		for i in 5:
			path.append(_point(lane, i))
		line(path, WHITE, 10)
		line(path, TRAILS[lane], 5)
		var finish := _point(lane, 4)
		draw_line(finish, finish + Vector2.UP * 21, INK, 3, true)
		polygon([finish + Vector2(0, -21), finish + Vector2(24, -15), finish + Vector2(0, -8)], TRAILS[lane], WHITE, 2)
	for knot in _knots if _dragging < 0 else []:
		draw_circle(knot, 10, BERRY, true, -1, true)
		for side in [-1, 1]:
			var offset := Vector2(4, side * 4)
			draw_line(knot - offset, knot + offset, WHITE, 2.5, true)
	for i in 6:
		var pos := _marker(i)
		if i == _selected or i == _dragging:
			draw_circle(pos, 27, GOLD, true, -1, true)
		disc(pos, 18, TRAILS[i / 3])
		draw_string(get_theme_default_font(), pos + Vector2(-14, 6), str(i % 3 + 1), HORIZONTAL_ALIGNMENT_CENTER, 28, 19, WHITE)
	for lane in 2:
		var leg := mini(3, int(_flight))
		var a := _point(lane, leg)
		var b := _point(lane, leg + 1)
		paper_plane(a.lerp(b, _flight - leg), (b - a).angle(), TRAILS[lane])
