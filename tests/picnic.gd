extends SceneTree
## Exercise every reachable stop, then use the public table with an empty album.

const MAIN := preload("res://app/main.tscn")
const Picnic := preload("res://modules/ponyville/activities/picnic.gd")
const Gesture := preload("gesture.gd")
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr(message)


func _check_cloths() -> void:
	var board := Picnic.new()
	var total := 0
	for layout in Picnic.CLOTHS.size():
		for orientation in 8:
			board.set_table(layout, orientation)
			var stops: Array[Vector3i] = [board._state]
			var hints: Dictionary[Vector3i, Vector3i] = {}
			var index := 0
			while index < stops.size():
				var here := stops[index]
				index += 1
				if board._ready_to_pack(here):
					continue
				board._state = here
				var hint := board.next_move()
				_check(hint in range(4), "No way out at %s, cloth %d" % [here, layout])
				for direction in 4:
					var next := board._slide(here, direction)
					if next not in stops:
						stops.append(next)
					if direction == hint:
						hints[here] = next
			for start in stops:
				var current := start
				var steps := 0
				while hints.has(current) and steps < stops.size():
					current = hints[current]
					steps += 1
				_check(board._ready_to_pack(current), "Hints failed from %s, cloth %d" % [start, layout])
				if start == stops[0]:
					_check(steps >= 4 and steps <= 8, "Unexpected opening difficulty.")
			total += stops.size()
	board.free()
	print("Checked ", total, " stops across ", Picnic.CLOTHS.size() * 8, " settings.")


func _tap(button: Button) -> void:
	await process_frame
	var bounds := button.get_global_rect()
	_check(button.is_visible_in_tree() and root.get_visible_rect().encloses(bounds)
		and bounds.size.x >= 44 and bounds.size.y >= 44, "Unreachable target " + button.name)
	Gesture.swipe(root, bounds.get_center(), Vector2.ZERO)
	await process_frame


func _roll(board: Picnic) -> void:
	await _tap(board._buttons[Picnic.HINT])
	_check(board._suggested in board._moves.values(), "Suggested an impossible move.")
	if _failed:
		return
	var id: int = board._moves.find_key(board._suggested)
	await _tap(board._buttons[id])
	while board.busy:
		await process_frame
	_check(board.hint.get_line_count() <= 3, "Instruction overflow.")


func _run() -> void:
	_check_cloths()
	var game := MAIN.instantiate()
	root.add_child(game)
	var town: Control = game.tabs.get_tab_control(1)
	var session: GameSession = town.session
	game.tabs.current_tab = 1
	await process_frame
	await _tap(town.get_node("%Table"))
	if town.get_node("%Clouds").visible:
		await town.get_node("%Clouds").visibility_changed
	await _tap(town.page.body.get_child(-1))
	for round_number in 3:
		var board: Picnic = town._activity.get_node("%Stage").get_child(0)
		var start := board._state
		_check(board._buttons[Picnic.UNDO].disabled, "Undo available before first move.")
		await _roll(board)
		_check(board._state != start and session.food_count() == round_number, "A single roll awarded food.")
		if _failed:
			break
		await _tap(board._buttons[Picnic.UNDO])
		_check(board._state == start and board._history.is_empty(), "Undo lost the original setting.")
		if round_number == 2:
			await _roll(board)
			await _tap(town.get_node("%Return"))
			if town.get_node("%Clouds").visible:
				await town.get_node("%Clouds").visibility_changed
			break
		for step in 8:
			if board.done or _failed:
				break
			await _roll(board)
		_check(board.done and not town._round_id and board._ready_to_pack(board._state), "No picnic reward.")
		if _failed:
			break
		board.act(Picnic.UNDO)
		_check(session.item_count(&"bun") == round_number + 1, "Wrong portion count.")
		await _tap(town.page.body.get_child(-2))
	_check(session.can_enter(&"table") and session.food_count() == 2, "Cancel or replay changed the reward.")
	_check(session.friendship_shards == 780 and session.owned_count() == 0, "Table changed the album.")
	await process_frame
	game.free()
	if DisplayServer.get_name() != "headless":
		# Let the audio mixer release the town's last notes before shutdown.
		await create_timer(0.2).timeout
	if not _failed:
		print("Picnic checks passed.")
	quit(1 if _failed else 0)
