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
	_check(_map._portraits[GUEST].scale.x > 0 and _map._portraits[HOST].scale.x < 0, "Neighbours face away.")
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
	_check(_map.following and _map._portraits[GUEST].scale.x < 0, "Guest did not turn home.")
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
	_check_turn(&"rarity", &"twilight_sparkle")
	_check_turn(&"twilight_sparkle", &"mayor_mare")
	await _orchard()
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(0.25).timeout
	if not _failed:
		print("Walk checks passed.")
	quit(1 if _failed else 0)


func _check_turn(guest: StringName, host: StringName) -> void:
	# The original art has a backward glance. Compare the chest with actual
	# displacement in world coordinates, even when the camera tracks the pony.
	_check(_session.begin_visit(guest, host), "Could not check the walk for " + guest)
	_map.focus_resident(guest)
	var walker: Node2D = _map._portraits[guest]
	var start: Vector2 = _map._positions[guest]
	_step(1.0, 30)
	var turn := walker.position
	_check((turn.x - start.x) * walker.transform.x.x > 0, "Backwards on departure for " + guest)
	_check(_session.call_home(guest) and walker.position == turn, "Jump at recall for " + guest)
	_step(0.5, 60)
	_check((walker.position.x - turn.x) * walker.transform.x.x > 0, "Backwards on return for " + guest)
	_step(0.6, 60)
	_check(_session.can_enter(guest) and walker.position == start, "Failed to get home for " + guest)


func _orchard() -> void:
	preload("exploration.gd").unlock(_session, &"orchard")
	_town.show_map(&"orchard")
	# The first successful trip already introduces exactly one local.
	var first: StringName = _map._portraits.keys().front()
	_check(_map._portraits.size() == 1 and _session.level_of(first) == 1 and _session.visit_hosts(first).is_empty(),
		"Orchard exposed an unknown neighbour.")
	_session.friendship_shards = 3 * GameSession.INVITE_COST
	while _session.can_open_envelope():
		_session.open_envelope()
	var before := _session._snapshot()
	_check_turn(&"big_macintosh", &"applejack")
	var west: Sprite2D = _map._land.get_node("West")
	var east: Sprite2D = _map._land.get_node("East")
	var rest := west.position
	_check(west.visible and east.visible, "Missing bridges.")
	_check(_session.begin_visit(&"applejack", &"babs_seed"), "Could not cross the stream.")
	_map._process(3.9)
	var crossing: Vector2 = _map._positions[&"applejack"]
	_check(west.position.y > rest.y and east.position.y == rest.y and crossing.distance_to(west.position) < 15,
		"Wrong bridge moved on the overview.")
	_map.focus_resident(&"applejack")
	_check(_session.call_home(&"applejack") and crossing == _map._positions[&"applejack"], "Jump at recall on bridge.")
	_map._process(4.0)
	_check(west.position == rest and west.rotation == 0, "Empty bridge still tilted.")
	for guest: StringName in WorldCatalog.HOSTS[&"orchard"]:
		for host: StringName in WorldCatalog.HOSTS[&"orchard"]:
			if guest == host:
				continue
			_check(_session.begin_visit(guest, host), "Failed to visit " + host)
			_map.focus_resident(guest)
			_map._process(3.9)
			if guest == &"granny_smith" and host == &"big_macintosh":
				_check(east.position.y > rest.y and west.position == rest, "East bridge didn't move.")
			_map._process(3.2)
			_map._process(1.7)
			await process_frame
			var meet: Node2D = _map._meeting
			var a: Node2D = _map._portraits[guest]
			var b: Node2D = _map._portraits[host]
			_check(meet.visible and meet._orchard and meet._close and not meet._box, "No harvest at " + host)
			_check(a.scale.x * a._facing == signf(b.position.x - a.position.x)
				and b.scale.x * b._facing == signf(a.position.x - b.position.x), "Turned away at " + host)
			var bounds := Rect2(meet.position - Vector2(57, 110), Vector2(114, 132))
			_check(_map.get_global_rect().encloses(_map._world.global_transform * bounds), "Clipped harvest at " + host)
			_check(_town.get_node("%Welcome").text.contains("не тратится"), "Missing food hint.")
			_map.overview()
			_map._process(4.0)
			_check(meet.visible and not meet._close, "Lost visit when zooming out.")
			_map._process(GameSession.Visits.STAY)
			_map._process(GameSession.Visits.WALK)
			_check(not meet.visible and _session.can_enter(guest), "Door stayed locked for " + guest)
	_check(before == _session._snapshot(), "Harvest changed the bag or saved progress.")
	_town.show_map(&"ponyville")
	_check(not west.visible and not east.visible, "Bridges leaked into another district.")
