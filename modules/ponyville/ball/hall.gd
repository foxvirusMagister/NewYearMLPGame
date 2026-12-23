extends Control
## A portrait fitting and a three-guest dance share their backdrop and costume layers.
## Still images replay one deterministic pose, with no animation or random numbers.

const GUEST := preload("guest.tscn")
const STAR := preload("res://modules/collection/art/star.svg")
const POSITIONS := [Vector2(198, 246), Vector2(286, 383), Vector2(110, 385)]
const HEIGHTS := [154, 150, 165]
const TINTS := [Color.WHITE, Color("f1e2ff"), Color("fff1cc")]

var frame := 0
var decor := 0
var _time := 0.0
var _guests: Array[Control] = []


func _ready() -> void:
	set_process(false)
	$Guests.draw.connect(_shadows)
	$Lights.draw.connect(_lights)


func _add_guest(card: PonyCard, style: int, height: float) -> Control:
	var guest := GUEST.instantiate()
	$Guests.add_child(guest)
	guest.fit(card, style, height)
	_guests.append(guest)
	return guest


func fitting(card: PonyCard, style: int) -> Control:
	var guest := _add_guest(card, style, 302)
	guest.position = Vector2(198, 389) - guest.pivot_offset
	return guest


func present(session: GameSession, styles: Dictionary, theme_id: int, moment := 0) -> void:
	for i in GameSession.BALL_GUESTS.size():
		var id: StringName = GameSession.BALL_GUESTS[i]
		_add_guest(session.card_by_id(id), styles[id], HEIGHTS[i])
	decorate(theme_id)
	_pose(moment)


func decorate(choice: int) -> void:
	decor = choice
	$Backdrop.modulate = TINTS[decor]
	$Lights.queue_redraw()


func dance() -> void:
	visibility_changed.connect(_update_dance)
	_update_dance()


func _update_dance() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	var next := int(_time * 30) % GameSession.BALL_FRAMES
	if next != frame:
		_pose(next)


func _pose(moment: int) -> void:
	frame = moment
	var phase := TAU * frame / GameSession.BALL_FRAMES
	for i in _guests.size():
		var guest := _guests[i]
		var bar := phase * 4 + i * TAU / 3.0
		var sway := sin(bar * 0.5)
		var rise := pow(maxf(0.0, sin(bar)), 2.0)
		var lift := (12.0 if i == 1 else 6.0) * rise
		var step := Vector2(sway * 9.0, sin(phase + i * 2.0) * 7.0 - lift)
		guest.position = POSITIONS[i] + step - guest.pivot_offset
		guest.rotation = 0.06 * sway + 0.025 * cos(bar)
	$Guests.queue_redraw()
	$Lights.queue_redraw()


func _shadows() -> void:
	var layer := $Guests as Node2D
	for guest in _guests:
		var feet := guest.position + guest.pivot_offset
		layer.draw_set_transform(feet, 0, Vector2(1.0, 0.14))
		layer.draw_circle(Vector2.ZERO, guest.size.x * 0.34, Color("97286a40"), true, -1, true)
	layer.draw_set_transform(Vector2.ZERO)


func _lights() -> void:
	var layer := $Lights as Node2D
	var phase := TAU * frame / GameSession.BALL_FRAMES
	for i in 9:
		var x := 198 + (i - 4) * 42
		var pos := Vector2(x, 37 + 29 * absf(sin(i * PI / 4)))
		var r := 12.0 if i == 4 else 8.0
		var swing := sin(phase * 2 + i * 0.6)
		layer.draw_line(Vector2(x, 14), pos, Color("ffe6ad"), 1.8, true)
		layer.draw_set_transform(pos, 0.17 * swing)
		layer.draw_circle(Vector2.ZERO, r * 2.1, Color(1, 0.9, 0.52, 0.23 + swing * 0.06))
		match decor:
			0:
				for petal in 5:
					var centre := Vector2.from_angle(petal * TAU / 5.0) * r * 0.69
					layer.draw_circle(centre, r * 0.64, Color("fff7ec"), true, -1, true)
					layer.draw_circle(centre, r * 0.47, Color("ff9abb"), true, -1, true)
				layer.draw_circle(Vector2.ZERO, r * 0.43, Color("ffdc6b"), true, -1, true)
			1:
				layer.draw_texture_rect(STAR, Rect2(-Vector2.ONE * r * 1.65, Vector2.ONE * r * 3.3), false)
			2:
				layer.draw_line(Vector2(0, -r), Vector2(0, r * 2), Color("ffb856"), 4, true)
				layer.draw_circle(Vector2.ZERO, r * 1.35, Color("ff9565"), true, -1, true)
				layer.draw_circle(Vector2.ZERO, r, Color("ffe47c"), true, -1, true)
				layer.draw_circle(Vector2.ZERO, r * 0.66, Color("fffbe5"), true, -1, true)
		layer.draw_set_transform(Vector2.ZERO)
	for i in 16:
		var side := 1 if i % 2 else -1
		var pos := Vector2(198 + side * (95 + (i * 17) % 70), 78 + (i * 43) % 123)
		var r := 3.5 + 2.2 * sin(phase * 3 + i)
		var sparkle := PackedVector2Array()
		for j in 8:
			var point := Vector2.from_angle(j * PI / 4) * r * (0.32 if j % 2 else 1.0)
			sparkle.append(pos + point * Vector2(0.9, 1.45))
		layer.draw_colored_polygon(sparkle, Color("fffde9"))
