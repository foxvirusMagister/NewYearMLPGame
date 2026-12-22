extends SceneTree
## Walk through the shell with a single-card fixture, isolated from the player's save.

const MAIN := preload("res://app/main.tscn")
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
	if DisplayServer.get_name() != "headless":
		# Give the mixer time to release stopped voices before shutting down the engine.
		await create_timer(0.15).timeout
	if not _failures:
		print("Town flow passed.")
	quit(1 if _failures else 0)


func _capture(screen: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(screen + ".png"))
