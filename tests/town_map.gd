extends SceneTree
## Exercise the same 440 × 956 pointer route used by the town screen.

const MAP := preload("res://modules/ponyville/map/map.tscn")
const MAIN := preload("res://app/main.tscn")
const PINKIE := &"pinkie_pie"
var _failures := 0
var _selected: Array[StringName] = []
var _residents: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr(message)


func _run() -> void:
	var game := MAIN.instantiate()
	var session := GameSession.new(game.cards)
	game.free()
	var map := MAP.instantiate()
	root.add_child(map)
	map.position = Vector2(10, 120)
	map.size = Vector2(420, 600)
	map.setup(session)
	map.selected.connect(func(id: StringName): _selected.append(id))
	map.resident_selected.connect(func(id: StringName): _residents.append(id))
	await process_frame
	_check(map._positions.is_empty(), "A locked character is visible.")
	for item: StringName in WorldCatalog.FOOD.keys() + WorldCatalog.ITEMS.keys() + [&"basket"]:
		_check(ResourceLoader.has_cached("res://modules/ponyville/items/%s.svg" % item), "Missing shared item texture " + item)
	map.show_region(&"forest")
	_check(map._region == &"ponyville", "A locked map was drawn.")
	var pinkie: Vector2 = map._doors[PINKIE].get_global_rect().get_center()
	_check(not map._doors[PINKIE].accessibility_name.contains("Пинки"), "House exposed a name.")
	_mouse(pinkie, true)
	_mouse(pinkie, false)
	_check(_selected == [PINKIE] and session.owned_count() == 0, "Closed house tap or secret failed.")
	_check(not map.get_node("Sign").visible and map.get_node("%Resident").text.is_empty(), "Locked door exposed a nameplate.")
	_selected.clear()
	_touch(0, pinkie, true)
	_drag(0, pinkie + Vector2.UP * 30)
	_drag(0, pinkie)
	_touch(0, pinkie, false)
	_touch(0, pinkie, true)
	_touch(1, pinkie + Vector2.RIGHT * 60, true)
	_drag(1, pinkie + Vector2.RIGHT * 115)
	_touch(1, pinkie + Vector2.RIGHT * 115, false)
	_touch(0, pinkie, false)
	_check(_selected.is_empty() and map._zoom > 1.5, "A swipe or pinch triggered a house.")
	map.get_node("Zoom/Reset").pressed.emit()
	_check(map._zoom == 1 and map._world.position == Vector2.ZERO, "Reset did not restore the district.")
	session.friendship_shards = GameSession.INVITE_COST * session.cards().size()
	while session.can_open_envelope():
		session.open_envelope()
	_check(session.begin_visit(PINKIE, &"rarity"), "Could not start a visit.")
	map._process(2.0)
	var halfway: Vector2 = map._positions[PINKIE]
	map.focus_resident(PINKIE)
	map._process(0.0)
	_check(map._portraits[PINKIE].visible and map._positions[PINKIE] == halfway, "Zoom moved the guest.")
	_check(session.call_home(PINKIE) and map._positions[PINKIE] == halfway, "Recall teleported the guest.")
	map.hide()
	map._process(10.0)
	map.show()
	map._process(0.0)
	_check(session.can_enter(PINKIE) and map._positions[PINKIE] != halfway, "Hidden return was lost.")
	map.get_node("Zoom/Reset").pressed.emit()
	_touch(0, map.position + map._positions[PINKIE], true)
	_touch(0, map.position + map._positions[PINKIE], false)
	_check(_residents == [PINKIE], "A resident tap did not open the status.")
	for area: StringName in WorldCatalog.HOSTS:
		for attempt in 3:
			if session.is_unlocked(area):
				break
			for i in 2:
				session.finish_round(session.start_round(&"table"))
			var result := session.travel(area, [&"bun", &"bun"])
			session.acknowledge_trip(result.id)
		map.show_region(area)
		await process_frame
		for id: StringName in map._doors:
			var rect: Rect2 = map._doors[id].get_global_rect()
			_check(map.get_global_rect().encloses(rect), "Off-screen entry %s." % id)
			_mouse(rect.get_center(), true)
			_mouse(rect.get_center(), false)
			_touch(0, rect.get_center(), true)
			_touch(0, rect.get_center(), false)
			_check(_selected == [id, id], "Bad mouse or touch target for %s." % id)
			_selected.clear()
		for id: StringName in WorldCatalog.HOSTS[area]:
			_check(map._positions.has(id) and map._doors.has(id), "Missing resident %s." % id)
			map.focus_home(id)
			await process_frame
			var sign: Control = map.get_node("Sign")
			_check(sign.is_visible_in_tree() and map.get_global_rect().encloses(sign.get_global_rect()), "Clipped nameplate for %s." % id)
			_check(map.get_node("%Resident").text == session.card_by_id(id).display_name + " · Дома", "Wrong nameplate for %s." % id)
		map.get_node("Zoom/Reset").grab_focus()
		_check(not map.get_node("Sign").visible and map.get_node("%Resident").text.is_empty(), "A house kept its nameplate after losing focus.")
	await process_frame
	map.free()
	if not _failures:
		print("Town map checks passed.")
	quit(1 if _failures else 0)


func _mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)
