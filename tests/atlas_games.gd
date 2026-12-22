extends SceneTree
## Enter through the town, solve the six puzzles via their actual hit areas and check the wallet.
## The embedded shell and its route unlocks are isolated from the player's save.

const MAIN := preload("res://app/main.tscn")
const Gesture := preload("gesture.gd")
const HOSTS := [&"discord", &"spitfire", &"soarin", &"fleetfoot", &"sombra", &"nightmare_moon"]
var _board: Control
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr(message)


func _run() -> void:
	var game := MAIN.instantiate()
	game.cards = game.cards.filter(func(card: PonyCard) -> bool: return card.id in HOSTS)
	root.add_child(game)
	var town: Control = game.tabs.get_tab_control(1)
	var session: GameSession = town.session
	town.map.set_process(false)
	town.music.music = 0.0
	town.music.sounds = 0.0
	for id in HOSTS:
		session.open_envelope()
	game.tabs.current_tab = 1
	await process_frame
	Engine.time_scale = 4.0
	for id: StringName in HOSTS:
		var region := WorldCatalog.region(id)
		for attempt in 3:
			if session.is_unlocked(region):
				break
			for i in 2:
				session.finish_round(session.start_round(&"table"))
			session.acknowledge_trip(session.travel(region, [&"bun", &"bun"]).id)
		town.show_map(region)
		town._door(id)
		await town.get_node("%Clouds").visibility_changed
		await _click(town.page.body.get_child(-1))
		_board = town._activity.get_node("%Stage").get_child(0)
		var reward: Array = WorldCatalog.REWARDS[id]
		var before := _amount(session, reward[0])
		match id:
			&"discord": await _tea()
			&"spitfire": await _flight()
			&"soarin": await _pie()
			&"fleetfoot": await _wind()
			&"sombra": await _light()
			&"nightmare_moon": await _constellations()
		_check(_board.done and not town._round_id, "Unfinished game at " + str(id))
		if _failed:
			break
		_board.act(0)
		await _capture(str(id) + "_result")
		_check(_amount(session, reward[0]) == before + reward[1], "Wrong reward at " + str(id))
		await _click(town.page.body.get_child(-2))
		_check(town._round_id != 0 and is_instance_valid(town._activity), "Replay failed at " + str(id))
		await _click(town.get_node("%Return"))
		if town.get_node("%Clouds").visible:
			await town.get_node("%Clouds").visibility_changed
		await process_frame
		_check(session.can_enter(id) and _amount(session, reward[0]) == before + reward[1], "Cancel changed reward at " + str(id))
		if _failed:
			break
	await process_frame
	game.free()
	if not _failed:
		print("Atlas game checks passed.")
	quit(1 if _failed else 0)


func _amount(session: GameSession, item: StringName) -> int:
	match item:
		&"memory": return session.memory_shards
		&"friendship": return session.friendship_shards
		_: return session.item_count(item)


func _click(button: Button) -> void:
	await process_frame
	var bounds := button.get_global_rect()
	_check(root.get_visible_rect().encloses(bounds) and bounds.size.x >= 44 and bounds.size.y >= 44,
		"Unreachable target %s %s" % [button.accessibility_name, bounds])
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = bounds.get_center()
		tap.pressed = down
		root.push_input(tap, true)
	await process_frame


func _tap(id: int) -> void:
	if not _board._buttons.has(id) or _board._buttons[id].disabled:
		_check(false, "Missing action %d at %s" % [id, _board.host])
		return
	await _click(_board._buttons[id])
	while _board.busy and not _board.done:
		await process_frame
	_check(_board.hint.get_line_count() <= 3, "Hint overflow at " + str(_board.host))


func _capture(screen: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		var path := OS.get_cmdline_user_args()[0].path_join(screen + ".png")
		_check(root.get_texture().get_image().save_png(path) == OK, "Could not save " + path)


func _tea() -> void:
	var original: Array = _board._cups.duplicate(true)
	for i in [0, 1, 3, 5]:
		await _tap(i)
	_check(_board._cups == original and _board._history.is_empty(), "Invalid pour or undo.")
	await _tap(0)
	await _capture("discord")
	for i in [3, 0, 4]:
		await _tap(i)
	for source in [1, 2]:
		for layer in 3:
			var flavour: int = _board._cups[source].back()
			for dest in [0, 3, 4]:
				if _board._cups[dest].front() == flavour:
					await _tap(source)
					await _tap(dest)
					break


func _flight() -> void:
	# Flying in a straight line twice cannot fit in a five-cell sky.
	for i in [0, 0, 0, 0, 5]:
		await _tap(i)
	_check(not _board.done, "A flight outside the map reached the finish.")
	for i in 4:
		await _tap(4)
	for code in 256:
		var path := [_board._start]
		var moves := []
		for i in 8:
			var direction := (code >> ((i % 4) * 2)) & 3
			var cell: Vector2i = path.back() + _board.DIR[direction]
			if cell in _board._clouds or not Rect2i(0, 0, 5, 5).has_point(cell):
				break
			moves.append(direction)
			path.append(cell)
		if path.size() == 9 and path.back() == _board._finish and _board._rings.all(func(p: Vector2i) -> bool: return p in path):
			for i in 4:
				await _tap(moves[i])
			await _capture("spitfire")
			await _tap(5)
			return
	_check(false, "No flight plan.")


func _pie() -> void:
	for i in [0, 1, 1, 0]:
		await _tap(i)
		_check(not _board._buttons.has(_board.SERVE), "Unequal portions accepted.")
	for pie in 2:
		var berries: Array = _board._berries
		for start in berries.size():
			var cuts := []
			var total := 0
			for offset in berries.size():
				var slot := (start + offset) % berries.size()
				if total % 6 == 0:
					cuts.append(slot)
				total += berries[slot]
			if cuts.size() == pie + 2:
				for slot in cuts:
					await _tap(slot)
				if pie == 1:
					await _capture("soarin")
				await _tap(_board.SERVE)
				break


func _wind() -> void:
	var original: Array = _board._order.duplicate()
	_check(_board._knots.size() >= 3 and not _board._buttons.has(_board.LAUNCH), "Unsafe takeoff.")
	var start: Vector2 = _board._buttons[0].get_global_rect().get_center()
	var end: Vector2 = _board._buttons[1].get_global_rect().get_center()
	Gesture.swipe(root, start, end - start, 4)
	await process_frame
	_check(_board._order[0] == original[1] and _board._order[1] == original[0], "Drag did not swap markers.")
	await _tap(6)
	_check(_board._order == original, "Wind undo failed.")
	await _capture("fleetfoot")
	for i in 6:
		if _board._knots.is_empty():
			break
		if _board._order[i] != i:
			var other: int = _board._order.find(i)
			await _tap(i)
			await _tap(other)
	await _tap(_board.LAUNCH)


func _light() -> void:
	var original: Array = _board._rise.duplicate()
	for i in [0, 1, 7, 8]:
		await _tap(i)
	_check(_board._rise == original, "Mirror reset failed.")
	# Find the next reflection from each successive bend, independent of the stored slants.
	for i in _board._mirrors.size():
		var a: Vector2i = _board._mirrors[i]
		var previous: Vector2i = _board._source if i == 0 else _board._mirrors[i - 1]
		var next: Vector2i = _board._mirrors[i + 1] if i + 1 < _board._mirrors.size() else _board._gems.back()
		var direction := (a - previous).sign()
		if Vector2i(direction.y, direction.x) * (-1 if _board._rise[i] else 1) != (next - a).sign():
			await _tap(i)
		if i == 3:
			await _capture("sombra")
		if _board.done:
			break


func _constellations() -> void:
	for sky in 2:
		var order: Array = _board._shapes[sky]
		await _tap(_board.SWITCH)
		await _tap(order[2])
		_check(_board._length == 1, "Wrong star accepted.")
		await _tap(order[1])
		await _tap(_board.SWITCH)
		if sky == 1:
			await _capture("nightmare_moon")
		await _tap(_board.SWITCH)
		_check(_board._length == 2, "Peeking lost the current star.")
		for i in range(2, order.size()):
			await _tap(order[i])
	_check(not _board.done, "Skipped the choice of reflection.")
	await _tap(_board.REFLECT)
	_check(_board._reflection == 0, "Wrong reflection.")
