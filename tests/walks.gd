extends SceneTree
## Use the actual roster, map and guest note. Advance only the isolated session's clock.

const MAIN := preload("res://app/main.tscn")
const Gesture := preload("gesture.gd")
const GUEST := &"pinkie_pie"
const HOST := &"rarity"

var _town: GameModule
var _session: GameSession
var _map: Control
var _page: TownPage
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr(message)


func _tap(control: Control) -> void:
	await process_frame
	var bounds := control.get_global_rect()
	_check(control.is_visible_in_tree() and root.get_visible_rect().encloses(bounds)
		and bounds.size.x >= 44 and bounds.size.y >= 44, "Clipped control " + str(bounds))
	Gesture.swipe(root, bounds.get_center(), Vector2.ZERO)
	await process_frame


func _find(caption: String) -> Button:
	for button: Button in _page.body.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text == caption:
			return button
	return null


func _choose(caption: String) -> void:
	var button := _find(caption)
	_check(button != null, "Missing " + caption)
	if button:
		await _tap(button)


func _roster() -> void:
	await _tap(_town.get_node("%Roster"))
	await _tap(_town._residents[GUEST])


func _step(seconds: float, fps: int) -> void:
	for i in roundi(seconds * fps):
		_map._process(1.0 / fps)


func _run() -> void:
	var game := MAIN.instantiate()
	root.add_child(game)
	_town = game.tabs.get_tab_control(1)
	_session = _town.session
	_map = _town.map
	_page = _town.page
	_map.set_process(false)
	game.tabs.current_tab = 1
	var watch := _town.get_node("%Watch") as Button
	_check(not watch.visible and _session.visit_hosts(GUEST).is_empty(), "A hidden resident could visit.")
	var first := _session.open_envelope()
	_town.resident(first.id)
	_check(not _find("Сходить в гости"), "A lone resident got an empty choice.")
	var second := _session.open_envelope()
	_town.resident(first.id)
	await _choose("Сходить в гости")
	for card in _session.cards():
		_check((_find(card.display_name) != null) == (card == second), "Revealed a stranger or offered self.")
	await _tap(_town.get_node("%Return"))
	await _tap(_town.get_node("%Return"))
	_check(_session.visit(&"ponyville").is_empty(), "Back from the picker started a visit.")
	while _session.can_open_envelope():
		_session.open_envelope()
	var before := _session._snapshot()
	await _roster()
	await _choose("Сходить в гости")
	await _choose("Рарити")
	_check(_map.following and _map._zoom > 2.0 and watch.is_visible_in_tree(), "Missing guided walk.")
	_check(not _session.can_enter(GUEST) and _session.can_enter(HOST), "Visit locked the wrong entrance.")
	var start: Vector2 = _map._world.position
	_step(2.0, 30)
	_check(_map._world.position != start and _map._portraits[GUEST]._walking, "Camera or feet stood still.")
	var point: Vector2 = _map.get_global_rect().get_center()
	Gesture.swipe(root, point, Vector2(40, 20), 4)
	_check(not _map.following and not _page.visible, "Pan left the camera locked or opened a door.")
	var panned: Vector2 = _map._world.position
	_step(0.5, 60)
	_check(_map._world.position == panned, "Camera resumed without consent.")
	await _tap(watch)
	_check(_map.following, "Could not resume watching.")
	await _tap(_map.get_node("Zoom/Reset"))
	_step(0.5, 30)
	_check(not _map.following and _map._zoom == 1 and _map._trail.size() > 0, "Missing overview trail.")
	await _tap(watch)
	_step(4.5, 60)
	_check(_session.visit(&"ponyville").state == &"visiting" and _map._meeting.visible and _map._meeting._box,
		"Missing encounter at the boutique.")
	_check(_map._portraits[GUEST].scale.x < 0 and _map._portraits[HOST].scale.x > 0, "Neighbours face away.")
	_check(not _map._portraits[GUEST]._walking, "Guest kept walking at the door.")
	var tail: float = _map._portraits[GUEST]._tail.rotation
	_step(3.0, 30)
	_check(not is_equal_approx(tail, _map._portraits[GUEST]._tail.rotation), "No independent tail motion.")
	await _tap(watch)
	var meeting: Vector2 = _map._positions[GUEST]
	await _choose("Позвать домой")
	_check(_map._positions[GUEST].is_equal_approx(meeting) and not _find("Позвать домой")
		and not _map._meeting.visible, "Call jumped to the door or allowed a second call.")
	await _choose("Показать на карте")
	_step(1.0, 30)
	_check(_map.following and _map._portraits[GUEST].scale.x > 0, "Guest did not turn home.")
	await _tap(_town.get_node("%Album"))
	_step(7.0, 60)
	_check(_session.can_enter(GUEST) and not watch.visible and not _map.following, "Return stalled in album.")
	await _tap(game.tabs.get_tab_control(0).get_node("%Back"))
	await _roster()
	_check(_find("Войти") != null and not _find("Позвать домой"), "Guest did not get their door back.")
	await _choose("Сходить в гости")
	# A spontaneous visit may start while the player is still reading the choices.
	_check(_session.begin_visit(&"spike", HOST), "No spontaneous visit.")
	await _choose("Смотреть прогулку")
	_check(_map.following and _session.visit(&"ponyville").guest == &"spike", "Picker replaced a live visit.")
	_step(8.0, 30)
	_step(16.0, 60)
	_step(8.0, 30)
	_check(_session.visit(&"ponyville").is_empty() and not _map.following, "Automatic return failed.")
	_check(before == _session._snapshot(), "A walk changed persistent progress or resources.")
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(0.25).timeout
	if not _failed:
		print("Walk checks passed.")
	quit(1 if _failed else 0)
