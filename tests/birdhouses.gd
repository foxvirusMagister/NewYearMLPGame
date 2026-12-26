extends SceneTree
## The actual workshop, pointer gestures, one reward, inventory, placement and older saves.

const MAIN := preload("res://app/main.tscn")
const ART := preload("res://modules/ponyville/birdhouses/birdhouse_view.gd")
const CATALOG := preload("res://core/birdhouse_catalog.gd")
const STORE := preload("res://core/progress_store.gd")
const GESTURE := preload("gesture.gd")
var _errors := 0
var _slot := "user://test-birdhouses-%d.json" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors += 1
		printerr(message)


func _tap(control: Control) -> void:
	await process_frame
	if not is_instance_valid(control):
		_check(false, "Missing control")
		return
	var bounds := control.get_global_rect()
	_check(control.is_visible_in_tree() and root.get_visible_rect().encloses(bounds), "Clipped control: " + str(bounds))
	GESTURE.swipe(root, bounds.get_center(), Vector2.ZERO)
	await process_frame
	await process_frame


func _button(town: GameModule, caption: String) -> Button:
	for button: Button in town.page.body.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text.begins_with(caption):
			return button
	_check(false, "Missing button " + caption)
	return null


func _choose(town: GameModule, caption: String) -> void:
	var button := _button(town, caption)
	if button:
		await _tap(button)


func _capture(name: String) -> void:
	await process_frame
	await process_frame
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


func _run() -> void:
	var cards: Array[PonyCard] = [preload("res://content/ponies/apple_bloom.tres")]
	var game := MAIN.instantiate()
	game.cards = cards
	game.save_path = _slot
	root.add_child(game)
	await process_frame
	game.tabs.current_tab = 1
	var town: GameModule = game.tabs.get_tab_control(1)
	var session := town.session
	town.map.set_process(false)
	preload("exploration.gd").unlock(session, &"school")
	_check(session.level_of(&"apple_bloom") > 0, "Apple Bloom was not discovered.")
	town.show_map(&"school")
	await process_frame
	town._door(&"apple_bloom")
	await town.get_node("%Clouds").visibility_changed
	await _choose(town, "Начать занятие")
	if not is_instance_valid(town._activity):
		quit(1)
		return
	var board: Control = town._activity.get_node("%Stage").get_child(0)
	await _capture("01-blueprints")
	await _tap(board._buttons[3])
	await _tap(board._buttons[10])
	await _capture("02-assembly")
	# Clicking a wrong component cannot advance the construction.
	await _tap(board._buttons[22])
	await _tap(board._buttons[30])
	_check(board.fitted == 0, "A perch was installed before the body.")
	await _tap(board._buttons[20])
	await _tap(board._buttons[30])
	_check(board.fitted == 1, "Two-tap assembly failed.")
	# Drag the illustrated roof with native mouse input.
	var start: Vector2 = board._buttons[21].get_global_rect().get_center()
	var end: Vector2 = board._buttons[30].get_global_rect().get_center()
	_drag(start, end)
	await process_frame
	await process_frame
	_check(board.fitted == 2, "Roof drag did not fit.")
	if board.fitted != 2:
		board.act(21)
		board.act(30)
	var touch_start: Vector2 = board._buttons[22].get_global_rect().get_center()
	var touch_end: Vector2 = board._buttons[30].get_global_rect().get_center()
	GESTURE.swipe(root, touch_start, touch_end - touch_start, 8)
	await process_frame
	await process_frame
	_check(board.fitted == 3, "Touch drag did not fit the perch.")
	if board.fitted != 3:
		board.act(22)
		board.act(30)
	await _tap(board._buttons[10])
	await _capture("03-unpainted")
	await _tap(board._buttons[42])
	# Brush the painted area; several motion samples can finish the coat.
	var surface := board.get_child(board._preview.get_index() + 1) as Control
	var area := surface.get_global_rect()
	GESTURE.swipe(root, area.position + Vector2(30, 50), Vector2(125, 0), 5)
	await process_frame
	_check(board.coats >= 2, "Brush gesture did not paint the roof.")
	while board.coats < 3:
		await _tap(board._buttons[50])
	await create_timer(0.35).timeout
	await _capture("04-painted")
	await _tap(board._buttons[51])
	await _tap(board._buttons[63])
	await _capture("05-decoration")
	await _tap(board._buttons[70])
	await _capture("06-review")
	_check(session.item_count(&"birdhouse") == 0, "Draft already granted a reward.")
	var pattern := CATALOG.encode(3, 2, 3)
	var ID := CATALOG.id_for(pattern)
	var token: int = town._round_id
	_check(DirAccess.make_dir_absolute(_slot + ".tmp") == OK, "Could not block save for test.")
	await _tap(board._buttons[80])
	_check(session.item_count(ID) == 0 and board._preview.get_child_count() == 2, "Failed save granted reward or celebrated.")
	DirAccess.remove_absolute(_slot + ".tmp")
	await _choose(town, "Повторить сохранение")
	_check(session.item_count(ID) == 1 and not session.finish_round(token, pattern), "Incorrect or repeated reward.")
	_check(board._preview.get_child_count() == 3, "Saved reward did not invite the bird.")
	await create_timer(1.5).timeout
	await _capture("07-result")
	await _choose(town, "Найти место")
	await _capture("08-bag")
	await _choose(town, CATALOG.title(ID))
	await _capture("09-inspect")
	await _choose(town, "Поставить скворечник")
	await _choose(town, "Подтвердить место")
	_check(session.placed_birdhouse(&"school") == ID and session.item_count(ID) == 0, "Placed design changed or duplicated.")
	await _capture("10-map")
	town._door(&"apple_bloom")
	await town.get_node("%Clouds").visibility_changed
	await _choose(town, "Начать занятие")
	var unfinished: Control = town._activity.get_node("%Stage").get_child(0)
	unfinished.act(1)
	unfinished.act(10)
	unfinished.act(20)
	unfinished.act(30)
	town._leave_house()
	await town.get_node("%Clouds").visibility_changed
	_check(session.item_count(&"birdhouse") == 0 and session.placed_birdhouse(&"school") == ID, "Cancelled workshop changed inventory.")
	# Another design can replace the installed one for free, then both return intact.
	var second := CATALOG.id_for(CATALOG.encode(5, 1, 2))
	_check(session.finish_round(session.start_round(&"apple_bloom"), CATALOG.encode(5, 1, 2)), "Could not receive second design.")
	_check(not session.place_item(second, &"clouds"), "Placed in hidden region.")
	_check(DirAccess.make_dir_absolute(_slot + ".tmp") == OK, "Could not block replacement save.")
	_check(not session.place_item(second, &"school"), "Failed replacement was accepted.")
	_check(session.placed_birdhouse(&"school") == ID and session.item_count(second) == 1, "Failed replacement changed stock.")
	DirAccess.remove_absolute(_slot + ".tmp")
	_check(session.place_item(second, &"school"), "Could not replace birdhouse.")
	_check(session.item_count(ID) == 1 and session.placed_birdhouse(&"school") == second, "Replacement lost old design.")
	var reopened := GameSession.new(cards, _slot)
	_check(reopened.item_count(ID) == 1 and reopened.placed_birdhouse(&"school") == second, "Restart lost artwork.")
	_check(reopened.remove_item(second, &"school") and reopened.item_count(second) == 1, "Removal lost artwork.")
	var cancelled := reopened.start_round(&"apple_bloom")
	_check(reopened.cancel_round(cancelled) and not reopened.finish_round(cancelled, 0), "Cancelled round paid.")
	var invalid := reopened.start_round(&"apple_bloom")
	_check(not reopened.finish_round(invalid, -1) and not reopened.finish_round(invalid, 96), "Accepted invalid design.")
	reopened.cancel_round(invalid)
	_check(reopened.item_count(&"birdhouse") == 2, "Invalid reward changed inventory.")
	# All 96 IDs are unique, validated, and round-trip through the same encoding.
	var ids := CATALOG.ids()
	_check(ids.size() == 96, "Missing designs.")
	var unique := {}
	for item in ids:
		var variant := CATALOG.design(item)
		unique[item] = true
		_check(CATALOG.id_for(CATALOG.encode(variant.x, variant.y, variant.z)) == item, "Unstable design ID.")
	_check(unique.size() == 96, "Duplicate design ID.")
	_legacy(cards)
	_all_variants(cards)
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	DirAccess.remove_absolute(_slot)
	await _capture_palettes()
	if _errors == 0:
		print("Birdhouse checks passed.")
	quit(1 if _errors else 0)


func _capture_palettes() -> void:
	if OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless":
		return
	var paper := ColorRect.new()
	paper.color = Color("fff7ec")
	root.add_child(paper)
	paper.size = Vector2(440, 956)
	for model in 6:
		for palette in 4:
			var art := ART.new()
			art.configure(model, palette, 3)
			paper.add_child(art)
			art.position = Vector2(8 + palette * 108, 12 + model * 156)
			art.size = Vector2(100, 145)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("palettes.png"))
	paper.queue_free()
	await process_frame


func _all_variants(cards: Array[PonyCard]) -> void:
	var session := GameSession.new(cards)
	preload("exploration.gd").unlock(session, &"school")
	for i in 96:
		var token := session.start_round(&"apple_bloom")
		var item := CATALOG.id_for(i)
		_check(session.finish_round(token, i) and session.item_count(item) == 1, "Could not earn design %d" % i)
	_check(session.birdhouse_designs().size() == 96 and session.item_count(&"birdhouse") == 96, "Design stacks were merged.")
	_check(not session.place_item(&"birdhouse", &"school"), "Generic placement guessed a variant.")
	for item in CATALOG.ids():
		_check(session.place_item(item, &"school") and session.placed_birdhouse(&"school") == item, "Could not place " + item)
	_check(session.item_count(&"birdhouse") == 95, "Replacement lost a design.")
	_check(session.remove_item(&"birdhouse", &"school") and session.item_count(&"birdhouse") == 96, "Removing the last item lost it.")


func _legacy(cards: Array[PonyCard]) -> void:
	var path := _slot + ".legacy"
	var state := GameSession.new(cards)._snapshot()
	state.version = 2
	state.bag = {"birdhouse": 2}
	state.placements = {"ponyville": ["birdhouse"]}
	state.world_hour = 19.5
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(state))
	file.close()
	var session := GameSession.new(cards, path)
	_check(session.item_count(CATALOG.DEFAULT) == 2 and session.placed_birdhouse(&"ponyville") == CATALOG.DEFAULT, "Legacy birdhouses lost.")
	_check(is_equal_approx(session.clock.hour, 19.5), "Migration lost world hour.")
	_check(session.remove_item(&"birdhouse", &"ponyville") and session.item_count(CATALOG.DEFAULT) == 3, "Legacy placement could not be removed.")
	_check(STORE.new(path).read().version == 4, "Save version did not upgrade.")
	DirAccess.remove_absolute(path)


func _drag(start: Vector2, end: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	root.push_input(press, true)
	for i in range(1, 9):
		var motion := InputEventMouseMotion.new()
		motion.position = start.lerp(end, i / 8.0)
		motion.relative = (end - start) / 8.0
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion, true)
	var release := InputEventMouseButton.new()
	release.position = end
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	root.push_input(release, true)
