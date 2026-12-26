extends SceneTree
## School paths, actual preview input, atomic placement and the permanent postcard.

const MAIN := preload("res://app/main.tscn")
const EXPLORE := preload("exploration.gd")
const GESTURE := preload("gesture.gd")
const CATALOG := preload("res://core/birdhouse_catalog.gd")
const PATHS := preload("res://modules/ponyville/map/school_paths.gd")
const SCHOOL := &"school"
const APPLE := &"apple_bloom"
const FIRST := &"birdhouse_garden_rose_flower"
const SECOND := &"birdhouse_moon_sky_star"
var _errors := 0
var _slot := "user://test-school-hill-%d.json" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors += 1
		printerr(message)


func _capture(name: String) -> void:
	await process_frame
	await process_frame
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


func _button(town: GameModule, caption: String) -> Button:
	for button: Button in town.page.body.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text.begins_with(caption):
			return button
	_check(false, "Missing button " + caption)
	return null


func _choose(town: GameModule, caption: String) -> void:
	await process_frame
	var button := _button(town, caption)
	if not button:
		return
	var bounds := button.get_global_rect()
	_check(root.get_visible_rect().encloses(bounds), "Clipped button " + caption)
	GESTURE.swipe(root, bounds.get_center(), Vector2.ZERO)
	await process_frame
	await process_frame


func _preview(town: GameModule) -> Control:
	for node in town.page.body.get_children():
		if node.has_method("preview_birdhouse"):
			return node
	_check(false, "Missing map preview")
	return null


func _tap_site(preview: Control, site: StringName) -> void:
	var point: Vector2 = preview.get_global_transform() * (preview._world.transform * preview._land.site_point(site))
	GESTURE.swipe(root, point, Vector2.ZERO)
	await process_frame


func _check_paths(land: Node2D) -> void:
	var cross_count := 0
	for origin: int in PATHS.STOPS:
		for destination: int in PATHS.STOPS:
			if origin == destination:
				continue
			var path: Curve2D = land.path_between(origin, destination)
			_check(path.get_point_position(0).is_equal_approx(land.porch(origin)), "Walk began away from porch.")
			var crossed := false
			var length := path.get_baked_length()
			for i in 121:
				var p := path.sample_baked(length * i / 120.0)
				crossed = crossed or p.distance_to(PATHS.CROSS) < 4
				_check(Rect2(24, 106, 372, 410).has_point(p), "Walk outside map.")
				for slot: int in PATHS.STOPS:
					if slot != origin:
						_check(p.distance_to(land.porch(slot)) >= 39, "Walk covered resident at %d." % slot)
			var last := path.sample_baked(length)
			_check(last.distance_to(land.porch(destination)) > 39, "Walk ended on resident.")
			if PATHS.STOPS[origin].x != PATHS.STOPS[destination].x:
				_check(crossed, "Visit between loops missed the crossing.")
				cross_count += int(crossed)
	_check(cross_count == 12, "Missing cross-loop walks.")


func _run() -> void:
	var game := MAIN.instantiate()
	var cards: Array[PonyCard] = game.cards.duplicate()
	game.save_path = _slot
	root.add_child(game)
	await process_frame
	game.tabs.current_tab = 1
	var town: GameModule = game.tabs.get_tab_control(1)
	var session := town.session
	_check(not session.save_bird_postcard() and not session.place_birdhouse(FIRST, SCHOOL, &"tree"), "Locked school accepted action.")
	EXPLORE.unlock(session, SCHOOL)
	session.friendship_shards = GameSession.INVITE_COST * cards.size()
	while session.can_open_envelope():
		session.open_envelope()
	town.show_map(SCHOOL)
	town.map.set_process(false)
	session.clock.restore(12.0)
	town.map._update_daylight(true)
	_check_paths(town.map._land)
	await _capture("01-school")
	_check(session.begin_visit(APPLE, &"snails"), "Could not start crossing visit.")
	town.map._process(3.0)
	town.map.focus_resident(APPLE)
	town.map._process(0.0)
	await _capture("02-crossing")
	var before: Vector2 = town.map._positions[APPLE]
	_check(session.call_home(APPLE) and town.map._positions[APPLE] == before, "Recall jumped.")
	town.map._process(8.0)
	_check(session.can_enter(APPLE), "Guest failed to return.")
	_check(session.begin_visit(APPLE, &"snails"), "Could not repeat visit.")
	town.map.focus_resident(APPLE)
	town.map._process(7.0)
	town.map._process(4.0)
	_check(town.map._meeting.visible and town.map._meeting._school, "School encounter did not start.")
	await _capture("08-chalk")
	_check(session.call_home(APPLE), "Could not leave the meeting.")
	town.map._process(7.0)
	town.map.overview()
	var pattern := CATALOG.encode(1, 1, 1)
	_check(CATALOG.id_for(pattern) == FIRST, "Wrong fixture item.")
	_check(session.finish_round(session.start_round(APPLE), pattern), "No reward.")
	_check(not session.place_birdhouse(FIRST, SCHOOL, &"missing"), "Unknown site accepted.")
	_check(not session.place_birdhouse(SECOND, SCHOOL, &"tree"), "Unowned item accepted.")
	var friendship := session.friendship_shards
	var memory := session.memory_shards
	town.journey.bag(true)
	await _choose(town, CATALOG.title(FIRST))
	await _choose(town, "Поставить скворечник")
	var preview := _preview(town)
	if not preview:
		game.free()
		quit(1)
		return
	var hour := session.clock.hour
	preview._process(10.0)
	_check(session.clock.hour == hour, "Preview advanced world twice.")
	await _tap_site(preview, &"fence")
	_check(preview._preview_site == &"fence", "Tap did not select fence.")
	await _capture("03-preview")
	_check(session.item_count(FIRST) == 1 and session.placed_birdhouse(SCHOOL).is_empty(), "Preview spent an item.")
	town._back()
	await process_frame
	_check(session.item_count(FIRST) == 1 and session.placed_birdhouse(SCHOOL).is_empty(), "Back committed preview.")
	await _choose(town, "Поставить скворечник")
	preview = _preview(town)
	await _choose(town, "Клумба")
	_check(preview._preview_site == &"garden", "Keyboard-accessible button did not select garden.")
	_check(DirAccess.make_dir_absolute(_slot + ".tmp") == OK, "Could not block save.")
	await _choose(town, "Подтвердить место")
	_check(session.item_count(FIRST) == 1 and session.placed_birdhouse(SCHOOL).is_empty(), "Failed placement consumed item.")
	DirAccess.remove_absolute(_slot + ".tmp")
	await _choose(town, "Подтвердить место")
	_check(session.item_count(FIRST) == 0 and session.placed_birdhouse(SCHOOL) == FIRST and session.birdhouse_site(SCHOOL) == &"garden", "Placement failed.")
	_check(town.map._land._birdhouse.position == town.map._land.site_point(&"garden") - Vector2(27, 30), "Art did not move to chosen slot.")
	_check(town.map._land._bird.rest == 0.0, "Bird slept in daylight.")
	town.map._center(town.map._land.site_point(&"garden"))
	town.map._process(0.0)
	await _capture("04-day-bird")
	session.clock.restore(23.0)
	town.map._process(0.0)
	_check(town.map._land._bird.rest == 1.0, "Bird did not sleep at night.")
	await _capture("05-night-bird")
	town.map.overview()
	town.get_node("%Postcard").pressed.emit()
	await _capture("06-story")
	session.clock.restore(8.0)
	await _choose(town, "Побыть рядом")
	_check(session.bird_postcard().is_empty(), "Reading granted a postcard before confirmation.")
	_check(DirAccess.make_dir_absolute(_slot + ".tmp") == OK, "Could not block postcard save.")
	await _choose(town, "Сохранить открытку")
	_check(session.bird_postcard().is_empty(), "Failed save granted postcard.")
	DirAccess.remove_absolute(_slot + ".tmp")
	await _choose(town, "Сохранить открытку")
	var photo := session.bird_postcard()
	_check(photo.get("design") == FIRST and photo.get("site") == &"garden" and photo.get("hour") == 23.0, "Incorrect postcard snapshot.")
	_check(not session.save_bird_postcard(), "Duplicate postcard accepted.")
	await _capture("07-postcard")
	await _choose(town, "Перечитать историю")
	await _choose(town, "Побыть рядом")
	await _choose(town, "К открытке")
	_check(session.bird_postcard() == photo, "Reading rewrote the postcard.")
	await _choose(town, "На карту")
	town.journey.bag(true)
	await _choose(town, CATALOG.title(FIRST))
	await _choose(town, "Переставить скворечник")
	await _choose(town, "Ограда")
	await _choose(town, "Подтвердить место")
	_check(session.birdhouse_site(SCHOOL) == &"fence" and session.item_count(FIRST) == 0, "Move consumed an item.")
	var reopened := GameSession.new(cards, _slot)
	_check(reopened.birdhouse_site(SCHOOL) == &"fence" and reopened.bird_postcard() == photo, "Restart lost place or postcard.")
	_check(DirAccess.make_dir_absolute(_slot + ".tmp") == OK, "Could not block move.")
	_check(not reopened.place_birdhouse(FIRST, SCHOOL, &"tree") and reopened.birdhouse_site(SCHOOL) == &"fence" and reopened.item_count(FIRST) == 0, "Failed move changed placement.")
	DirAccess.remove_absolute(_slot + ".tmp")
	_check(reopened.finish_round(reopened.start_round(APPLE), CATALOG.encode(3, 2, 2)), "No replacement reward.")
	_check(reopened.place_birdhouse(SECOND, SCHOOL, &"tree") and reopened.item_count(FIRST) == 1 and reopened.item_count(SECOND) == 0, "Replacement did not exchange stock.")
	_check(reopened.remove_item(SECOND, SCHOOL) and reopened.item_count(SECOND) == 1 and reopened.can_view_bird_postcard() and reopened.bird_postcard() == photo, "Removing house lost postcard or item.")
	_check(reopened.friendship_shards == friendship and reopened.memory_shards == memory, "Free actions spent shards.")
	# Old version-three placements use a stable new default site.
	var state := reopened._snapshot()
	state.version = 3
	state.placements = {"school": [FIRST]}
	state.bag = {}
	state.erase("birdhouse_sites")
	state.erase("bird_postcard")
	var legacy := _slot + ".legacy"
	var file := FileAccess.open(legacy, FileAccess.WRITE)
	file.store_string(JSON.stringify(state))
	file.close()
	var old := GameSession.new(cards, legacy)
	_check(old.placed_birdhouse(SCHOOL) == FIRST and old.birdhouse_site(SCHOOL) == &"tree" and old.bird_postcard().is_empty(), "Version three migration failed.")
	DirAccess.remove_absolute(legacy)
	DirAccess.remove_absolute(_slot)
	town.music.active = false
	await process_frame
	if DisplayServer.get_name() != "headless":
		await create_timer(0.3).timeout
	game.free()
	await process_frame
	if not _errors:
		print("School hill checks passed.")
	quit(1 if _errors else 0)
