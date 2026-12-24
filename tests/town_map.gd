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
	map.set_process(false)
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
	map._process(0.5)
	var retraced: Vector2 = map._path.sample_baked(map._walk_distance(1.5 / GameSession.Visits.WALK))
	_check(map._positions[PINKIE].is_equal_approx(retraced), "Recall took a different path.")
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
		preload("exploration.gd").unlock(session, area)
		while session.can_open_envelope():
			session.open_envelope()
		map.show_region(area)
		await process_frame
		_check_paths(map, area)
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
			_check_portrait(map._portraits[id], session.card_by_id(id))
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


func _check_portrait(art: Node2D, card: PonyCard) -> void:
	# One continuous, fully weighted copy of the exact album crop, even at the neck.
	var portrait := art.get_node("Portrait") as Polygon2D
	var crop := Rect2(card.portrait_region)
	if not crop.has_area():
		crop = Rect2(Vector2.ZERO, card.portrait.get_size())
	var uv := portrait.uv
	_check(portrait.texture == card.portrait and uv[0] == crop.position and uv[-1] == crop.end
		and portrait.material.shader == AlbumCard.KEY
		and portrait.material.get_shader_parameter("green_screen") == card.green_screen, "Wrong crop or key for " + card.id)
	var rig := portrait.get_node(portrait.skeleton) as Skeleton2D
	_check(rig.get_bone_count() == portrait.get_bone_count(), "Unbound rig for " + card.id)
	var total := PackedFloat32Array()
	total.resize(uv.size())
	for i in portrait.get_bone_count():
		var weights := portrait.get_bone_weights(i)
		_check(rig.get_node(portrait.get_bone_path(i)) is Bone2D and weights.size() == uv.size(), "Bad bone for " + card.id)
		for v in weights.size():
			total[v] += weights[v]
	for weight in total:
		_check(is_equal_approx(weight, 1.0), "Detached vertex on " + card.id)
	art.pose(Vector2.ZERO, 1.0, 0.0, true, 0.0, 0.0)
	var left: Vector2 = art._left.position
	var tail: float = art._tail.rotation
	var wing: float = art._wing.rotation if art._wing else 0.0
	art.pose(Vector2.ZERO, -1.0, PI / 2, true, 0.0, 1.0)
	_check(art._tail.rotation != tail and art.scale.x == -art._facing, "Rigid tail or wrong direction on " + card.id)
	if art._flying:
		_check(art._wing.rotation != wing and left == art._left.position, "Walking in flight on " + card.id)
	else:
		_check(art._left.position != left and art._left.position.y < art._right.position.y, "Hooves did not alternate on " + card.id)


func _check_paths(map: Control, area: StringName) -> void:
	# All 108 directed walks. A visit ends next to the host, never on top of it.
	var land: Node2D = map._land
	for guest: StringName in WorldCatalog.HOSTS[area]:
		var start: int = map.HOMES[guest][0]
		for host: StringName in WorldCatalog.HOSTS[area]:
			if host == guest:
				continue
			var end: int = map.HOMES[host][0]
			var path: Curve2D = land.path_between(start, end)
			var last: Vector2 = land.porch(start)
			for i in 121:
				var p := path.sample_baked(path.get_baked_length() * i / 120.0)
				_check(p.is_finite() and p.distance_to(last) < 7.0, "Jump on walk from %s to %s" % [guest, host])
				_check(Rect2(24, 106, 372, 410).has_point(p), "Clipped walk from %s to %s" % [guest, host])
				if area in [&"ponyville", &"orchard"]:
					for neighbour: StringName in WorldCatalog.HOSTS[area]:
						if neighbour != guest:
							_check(p.distance_to(land.porch(map.HOMES[neighbour][0])) >= 39, "Walk over " + neighbour)
				last = p
			_check(last.distance_to(land.porch(end)) > 35, "Guest covered host " + host)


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
