extends SceneTree
## Walk through the shell with a single-card fixture, isolated from the player's save.

const MAIN := preload("res://app/main.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := MAIN.instantiate()
	game.cards.assign([preload("res://content/ponies/pinkie_pie.tres")])
	root.add_child(game)
	var tabs: TabContainer = game.get_node("%Modules")
	var town := tabs.get_tab_control(1)
	var session: GameSession = town.session
	session.open_envelope()
	tabs.current_tab = 1
	await process_frame
	await _capture("town")
	town._door(&"pinkie_pie")
	await create_timer(1.3).timeout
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
	town._leave_house()
	await create_timer(1.3).timeout
	town.get_node("%Bag").pressed.emit()
	await _capture("bag")
	town.journey.pack(&"orchard")
	town.journey._add(&"cupcake")
	town.journey._add(&"cupcake")
	await _capture("trip")
	town.journey._depart()
	town.journey.result()
	await process_frame
	if session.food_count() != 0 or session.pending_trip().is_empty():
		printerr("Trip did not commit.")
		quit(1)
		return
	game.free()
	print("Town flow passed.")
	quit()


func _capture(screen: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(screen + ".png"))
