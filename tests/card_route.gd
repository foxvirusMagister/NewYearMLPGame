extends SceneTree
## Open a place from a card through the real shell. Never use the player's save.

const MAIN := preload("res://app/main.tscn")
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr(message)


func _click(control: Control, drag := Vector2.ZERO) -> void:
	await process_frame
	var center := control.get_global_rect().get_center()
	_check(control.is_visible_in_tree() and root.get_visible_rect().has_point(center), "Off-screen click on " + control.name)
	var emulate := Input.emulate_touch_from_mouse
	if drag != Vector2.ZERO:
		Input.emulate_touch_from_mouse = true
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = center
		root.push_input(event, true)
		if down and drag != Vector2.ZERO:
			var motion := InputEventMouseMotion.new()
			center += drag
			motion.position = center
			motion.relative = drag
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(motion, true)
	Input.emulate_touch_from_mouse = emulate
	await process_frame


func _run() -> void:
	var game := MAIN.instantiate()
	root.add_child(game)
	var tabs: TabContainer = game.get_node("%Modules")
	var album := tabs.get_tab_control(0) as GameModule
	var town := tabs.get_tab_control(1) as GameModule
	var session := album.session
	var grid: GridContainer = album.get_node("%Cards")
	var detail: ScrollContainer = album.get_node("%Detail")
	var place: Control = detail.get_node("%Place")
	var route: Button = detail.get_node("%Route")
	var map: Control = town.get_node("%Map")
	await process_frame
	await _click(grid.get_child(0))
	route.pressed.emit()
	_check(not place.visible and route.accessibility_name.is_empty() and tabs.current_tab == 0, "A locked card gave away a location.")
	await _click(album.get_node("%Back"))
	session.friendship_shards = session.cards().size() * GameSession.INVITE_COST
	while session.can_open_envelope():
		session.open_envelope()
	for tile: AlbumCard in grid.get_children():
		tile.pressed.emit()
		await process_frame
		await process_frame
		var area := WorldCatalog.region(tile.card.id)
		var label: Label = detail.get_node("%PlaceName")
		_check(place.is_visible_in_tree() and label.text == tile.card.place and detail.get_node("%District").text == WorldCatalog.MAPS[area], "Wrong address for " + tile.card.id)
		_check(detail.get_global_rect().encloses(place.get_global_rect()) and route.size.y >= 44, "Clipped address or small target for " + tile.card.id)
		_check(not label.get_global_rect().intersects(route.get_global_rect()), "Label overlaps route for " + tile.card.id)
		album.get_node("%Back").pressed.emit()

	# A focused door does not reserve the host or call a guest home.
	await process_frame
	album.get_node("%Library").ensure_control_visible(grid.get_child(0))
	session.begin_visit(&"twilight_sparkle", &"spike")
	await _click(grid.get_child(0))
	await _click(route, Vector2.UP * 90)
	_check(detail.scroll_vertical > 0 and tabs.current_tab == 0, "A swipe on the address must scroll the card without leaving it.")
	detail.scroll_vertical = 250
	await process_frame
	var position := detail.scroll_vertical
	_check(route.text == "Показать дом", "Known district has no link to the door.")
	await _click(route)
	_check(tabs.current_tab == 1 and map._doors[&"twilight_sparkle"].has_focus() and map._zoom > 1, "The library door did not receive focus.")
	_check(session.visit(&"ponyville").get("state") == &"going" and not session.can_enter(&"twilight_sparkle"), "The shortcut interrupted a visit.")
	var sign: Label = map.get_node("%Resident")
	_check(sign.is_visible_in_tree() and sign.text.contains("Идёт в гости"), "Missing visitor label.")
	session.tick_visits(8.0)
	_check(sign.text.contains("В гостях"), "Visitor label did not update.")
	session.call_home(&"twilight_sparkle")
	_check(sign.text.contains("Идёт домой"), "Missing return status.")
	session.tick_visits(8.0)
	_check(sign.text.ends_with("Дома") and session.can_enter(&"twilight_sparkle"), "Arrival caused an automatic entry or lost the label.")
	await _click(town.get_node("%Album"))
	await process_frame
	_check(route.has_focus() and detail.scroll_vertical == position, "Returning to the album lost the reading position or focus.")
	await _click(album.get_node("%Back"))

	# Both portions may come from one stack. Only explicit departure spends them.
	for i in 2:
		session.finish_round(session.start_round(&"table"))
	await _click(grid.get_child(1))
	_check(route.text == "Найти дорогу", "Unknown district should lead to packing.")
	await _click(route)
	_check(tabs.current_tab == 1 and town.journey._target == &"orchard" and town.page.visible, "Wrong packing destination.")
	town.journey._add(&"bun")
	town.journey._add(&"bun")
	await _click(town.get_node("%Return"))
	_check(session.food_count() == 2 and session.pending_trip().is_empty() and session.attempts(&"orchard") == 0, "Cancelling supplies spent food or counted a trip.")
	_check(session.friendship_shards == 0 and session.memory_shards == 86, "Navigation spent shards.")
	await _click(town.get_node("%Return"))
	await _click(town.get_node("%Album"))
	seed(1)
	await _click(route)
	town.journey._add(&"bun")
	town.journey._add(&"bun")
	town.journey._depart()
	var trip := session.pending_trip()
	_check(session.is_unlocked(&"orchard") and session.food_count() == 0, "The orchard trip failed.")
	if trip.is_empty():
		quit(1)
		return
	town.journey._finish(trip.id, &"ponyville")
	await _click(town.get_node("%Album"))
	_check(route.text == "Показать дом" and route.has_focus(), "Opening a road did not update the source card.")
	await _click(route)
	_check(town.region == &"orchard" and map._doors[&"applejack"].has_focus(), "Cross-district lookup went to the wrong door.")
	_check(session.can_enter(&"applejack") and session.friendship_shards == GameSession.TRIP_FRIENDSHIP, "Showing a door started an activity or trip.")
	if DisplayServer.get_name() != "headless":
		_check_volume(town.music)
	await _click(town.get_node("%Album"))
	_check(not town.music.active, "Music kept playing behind the album.")
	for voice: AudioStreamPlayer in town.music.get_children():
		_check(not voice.playing, "A town voice survived the trip back to the album.")
	game.queue_free()
	await process_frame
	await _check_solo()
	if not _failures:
		print("Card route checks passed.")
	quit(1 if _failures else 0)


func _check_volume(music: Node) -> void:
	# Check the actual mixer voices with the graphical renderer and Dummy audio.
	music._process(1.0)
	music.note(72)
	music.music = 0.0
	var effect_playing := false
	for voice in music.get_children():
		if voice.playing:
			_check(voice.effect, "A musical note ignored mute.")
			effect_playing = true
	_check(effect_playing, "Muting music also muted the action.")
	music.music = 0.5
	music._process(1.0)
	music.sounds = 0.0
	var music_playing := false
	for voice in music.get_children():
		if voice.playing:
			_check(not voice.effect, "An action ignored mute.")
			music_playing = true
	_check(music_playing, "Muting actions also muted music.")


func _check_solo() -> void:
	var game := MAIN.instantiate()
	game.modules.remove_at(1)
	root.add_child(game)
	var album := game.get_node("%Modules").get_tab_control(0) as GameModule
	var card := album.session.open_envelope()
	album._open(card)
	_check(not album.get_node("%Detail").get_node("%Place").visible, "Standalone album offered an unavailable trip.")
	game.queue_free()
	await process_frame
