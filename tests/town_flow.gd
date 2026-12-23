extends SceneTree
## Walk through the shell with a single-card fixture, isolated from the player's save.

const MAIN := preload("res://app/main.tscn")
const Gesture := preload("gesture.gd")
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr(message)


func _system_back() -> void:
	_check(not quit_on_go_back, "System Back would exit from the town.")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame


func _run() -> void:
	var game := MAIN.instantiate()
	game.cards.assign([preload("res://content/ponies/pinkie_pie.tres")])
	root.add_child(game)
	var tabs: TabContainer = game.get_node("%Modules")
	var album := tabs.get_tab_control(0)
	var town := tabs.get_tab_control(1)
	var clouds: Control = town.get_node("%Clouds")
	var session: GameSession = town.session
	session.open_envelope()
	album.get_node("%Cards").get_child(0).pressed.emit()
	await process_frame
	album.get_node("%Detail").get_node("%Route").pressed.emit()
	await _capture("town")
	var door: Button = town.map._doors[&"pinkie_pie"]
	_check(door.has_focus(), "The card did not lead to the bakery.")
	door.pressed.emit()
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = town.get_node("%Album").get_global_rect().get_center()
		tap.pressed = down
		root.push_input(tap, true)
	_check(tabs.current_tab == 1, "Tap reached the album button behind the clouds.")
	await _system_back()
	_check(clouds.visible and not town.page.visible, "Back interrupted the approach to the bakery.")
	await town.page.visibility_changed
	var bank: TextureRect = clouds.get_node("Left")
	var bounds := clouds.get_global_transform() * Rect2(Vector2.ZERO, clouds.size)
	# Ignore subpixel rounding from the 90-degree rotation.
	_check(bounds.grow(0.01).encloses(root.get_visible_rect()), "Clouds do not cover the portrait viewport.")
	_check(is_equal_approx(clouds.scale.x, clouds.scale.y) and is_equal_approx(bank.size.aspect(), bank.texture.get_size().aspect()), "Stretched cloud bank.")
	_check(clouds.visible and bank.position.x == 0 and clouds.get_node("Right").position.x < bank.size.x, "House swapped before the banks overlapped.")
	await _capture("covered")
	if clouds.visible:
		await clouds.visibility_changed
	await _capture("greeting")
	town._play()
	await process_frame
	await _capture("cakes")
	var board: Control = town._activity.get_node("%Stage").get_child(0)
	board.act(0)
	await create_timer(0.6).timeout
	board.act(2)
	board.act(1)
	await create_timer(0.6).timeout
	board.act(3)
	board.act(5)
	board.act(5)
	await process_frame
	if session.item_count(&"cupcake") != 2:
		printerr("Expected exactly two cupcakes.")
		quit(1)
		return
	await _system_back()
	await clouds.visibility_changed
	await process_frame
	_check(door.has_focus() and not town.page.visible, "Leaving the bakery lost the door.")
	town.get_node("%Bag").pressed.emit()
	await _capture("bag")
	town.journey.pack(&"orchard")
	town.journey._add(&"cupcake")
	town.journey._add(&"cupcake")
	await _capture("trip")
	await _system_back()
	_check(session.food_count() == 2 and session.pending_trip().is_empty() and not session.attempts(&"orchard"), "Back spent the draft basket.")
	town.journey.pack(&"orchard")
	town.journey._add(&"cupcake")
	town.journey._add(&"cupcake")
	seed(1)
	town.journey._depart()
	town.journey.result()
	await process_frame
	if session.food_count() != 0 or session.pending_trip().is_empty():
		printerr("Trip did not commit.")
		quit(1)
		return
	town.journey._finish(session.pending_trip().id, &"orchard")
	_check(clouds.visible and town.region == &"ponyville", "Arrival skipped the closing clouds.")
	await create_timer(1.3).timeout
	_check(town.region == &"orchard" and not clouds.visible, "The orchard did not open.")
	town.get_node("%Atlas").pressed.emit()
	for entry in town.page.body.get_children():
		if entry is Button and entry.text.begins_with(WorldCatalog.MAPS[&"ponyville"]):
			entry.pressed.emit()
			break
	await _system_back()
	_check(clouds.visible and town.region == &"orchard", "Atlas changed the map too early.")
	await create_timer(1.3).timeout
	_check(town.region == &"ponyville" and not town.page.visible and not clouds.visible, "Atlas did not return to Ponyville.")
	_check(session.food_count() == 0 and session.friendship_shards == 730 + GameSession.TRIP_FRIENDSHIP, "Switching districts changed the reward.")
	await _system_back()
	_check(tabs.current_tab == 0 and album.get_node("%Detail").visible, "Back skipped the original card.")
	game.free()
	await _check_boutique()
	if DisplayServer.get_name() != "headless":
		# Give the mixer time to release stopped voices before shutting down the engine.
		await create_timer(0.15).timeout
	if not _failures:
		print("Town flow passed.")
	quit(1 if _failures else 0)


func _tap(page: TownPage, caption: String) -> void:
	await process_frame
	for button: Button in page.body.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree() or not button.text.begins_with(caption):
			continue
		var bounds := button.get_global_rect()
		_check(root.get_visible_rect().encloses(bounds) and bounds.size.y >= 44, "Unreachable button " + caption)
		# Tap the actual illustration where there is one.
		var icon := button.get_node_or_null("Ribbon") as Control
		var point := icon.get_global_rect().get_center() if icon else bounds.get_center()
		Gesture.swipe(root, point, Vector2.ZERO)
		await process_frame
		return
	_check(false, "Missing button " + caption)


func _check_boutique() -> void:
	var slot := "user://test-ribbons-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var game := MAIN.instantiate()
	game.cards.assign([preload("res://content/ponies/rarity.tres")])
	game.save_path = slot
	root.add_child(game)
	var town: GameModule = game.tabs.get_tab_control(1)
	var session := town.session
	var page: TownPage = town.page
	session.open_envelope()
	game.tabs.current_tab = 1
	await process_frame
	town._door(&"rarity")
	await town.get_node("%Clouds").visibility_changed
	await _tap(page, "Начать занятие")
	for pattern in ["Горошек", "Звёзды", "Звёзды", "Сердца"]:
		if pattern != "Горошек":
			await _tap(page, "Ещё раз")
		for caption in ["Пышную", "Роза", pattern, "На поясе", "Оставить как есть"]:
			await _tap(page, caption)
		if _failures:
			break
		_check(page.body.get_child(-3).text.contains(pattern), "Wrong pattern on the reward screen.")
		if pattern == "Горошек":
			await _capture("ribbon-reward")
	await _system_back()
	if town.get_node("%Clouds").visible:
		await town.get_node("%Clouds").visibility_changed
	await process_frame
	town.get_node("%Bag").pressed.emit()
	await _tap(page, "Вещи")
	await _tap(page, "Лента «Горошек»")
	await _tap(page, "Повязать ленту")
	_check(session.basket_ribbon() == &"ribbon_dots" and session.item_count(&"ribbon") == 3, "Wrong initial ribbon.")
	await _capture("ribbon-bag")
	await _tap(page, "Лента «Сердца»")
	await _tap(page, "Лента «Звёзды»")
	_check(page.body.get_node("Basket/Weave/Ribbon").pattern == &"ribbon_stars", "Preview did not switch.")
	await _capture("ribbon-preview")
	await _system_back()
	_check(session.basket_ribbon() == &"ribbon_dots" and session.item_count(&"ribbon_stars") == 2, "Back applied the preview.")
	var focused := root.gui_get_focus_owner() as Button
	_check(focused and focused.text.begins_with("Лента «Звёзды»"), "Back lost the ribbon choice.")
	for down in [true, false]:
		var enter := InputEventAction.new()
		enter.action = &"ui_accept"
		enter.pressed = down
		root.push_input(enter, true)
	await _tap(page, "Заменить ленту")
	_check(session.item_count(&"ribbon_dots") == 1 and session.item_count(&"ribbon_stars") == 1, "Swap lost a copy.")
	await _capture("ribbon-swapped")
	game.free()

	game = MAIN.instantiate()
	game.save_path = slot
	root.add_child(game)
	game.tabs.current_tab = 1
	town = game.tabs.get_tab_control(1)
	page = town.page
	town.journey.pack(&"orchard")
	_check(page.body.get_node("Basket/Weave/Ribbon").pattern == &"ribbon_stars", "Packing lost the saved pattern.")
	town.journey.bag(true)
	await _tap(page, "Лента «Звёзды»")
	await _tap(page, "Снять ленту")
	_check(town.session.basket_ribbon().is_empty() and town.session.item_count(&"ribbon_stars") == 2, "Lost an untied ribbon.")
	await _tap(page, "Лента «Горошек»")
	await _tap(page, "Повязать ленту")
	_check(town.session.basket_ribbon() == &"ribbon_dots" and town.session.item_count(&"ribbon") == 3, "Could not reuse original ribbon.")
	await process_frame
	game.free()
	if FileAccess.file_exists(slot):
		DirAccess.remove_absolute(slot)


func _capture(screen: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(screen + ".png"))
