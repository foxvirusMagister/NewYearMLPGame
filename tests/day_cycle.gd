extends SceneTree
## Check the world clock independently of the movement clock and inspect the map at fixed hours.

const MAIN := preload("res://app/main.tscn")
const Gesture := preload("gesture.gd")
const Clock := preload("res://core/world_clock.gd")
var _errors := 0
var _slot := "user://test-day-%d.json" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors += 1
		printerr(message)


func _run() -> void:
	var a := Clock.new()
	var b := Clock.new()
	a.fast = true
	b.fast = true
	for i in 360:
		a.advance(1.0 / 30.0)
	for i in 720:
		b.advance(1.0 / 60.0)
	_check(is_equal_approx(a.hour, b.hour) and a.speed > 59.9, "Clock depends on frame rate.")
	_check(a.hour > 21.0 and a.hour < 22.0, "Fast cycle is not approximately 24 seconds.")
	a.fast = false
	a.advance(3.0)
	_check(a.speed < 1.02, "Clock did not decelerate.")
	a.restore(23.99)
	a.advance(1.2)
	_check(is_equal_approx(a.hour, 0.01), "Midnight wrap failed.")
	a.restore("invalid")
	_check(is_equal_approx(a.hour, 0.01), "Bad saved hour changed the clock.")

	var game := MAIN.instantiate()
	game.save_path = _slot
	root.add_child(game)
	await process_frame
	var tabs: TabContainer = game.get_node("%Modules")
	tabs.current_tab = 1
	var town: GameModule = tabs.get_tab_control(1)
	var session := town.session
	var map: Control = town.map
	map.set_process(false)
	await process_frame
	await process_frame
	var button: Button = town.get_node("%Time")
	_check(button.is_visible_in_tree() and root.get_visible_rect().encloses(button.get_global_rect())
		and button.size.x >= 44 and button.size.y >= 44, "Clock button inaccessible.")
	# Real pointer input toggles the speed while the same simulation continues.
	var point := button.get_global_rect().get_center()
	_mouse(point, true)
	_mouse(point, false)
	await process_frame
	_check(session.clock.fast and button.button_pressed, "Could not accelerate by tapping the clock.")
	while session.can_open_envelope():
		session.open_envelope()
	_check(session.begin_visit(&"pinkie_pie", &"rarity"), "Could not start test walk.")
	map._process(2.0)
	_check(is_equal_approx(float(session.visit(&"ponyville").progress), 2.0 / GameSession.Visits.WALK), "Day speed affected a visit.")
	Gesture.swipe(root, point, Vector2.ZERO)
	await process_frame
	_check(not session.clock.fast and not button.button_pressed, "Could not restore normal speed.")
	session.call_home(&"pinkie_pie")
	map._process(2.0)
	_check(session.visit(&"ponyville").is_empty(), "Clock affected return.")

	var paths := OS.get_cmdline_user_args()
	for hour: float in [6.0, 12.0, 18.0, 23.0]:
		session.clock.restore(hour)
		map._update_daylight(true)
		await process_frame
		await process_frame
		_capture(paths, "ponyville-%02d" % int(hour))
	_check(map._daylight.lamplight > 0.9 and map._daylight.tint != Color.WHITE, "Night lighting missing.")
	session.clock.restore(23.999)
	map._update_daylight(true)
	var midnight: Color = map._daylight.tint
	session.clock.restore(0.001)
	map._update_daylight(true)
	_check(midnight.is_equal_approx(map._daylight.tint), "Light jumped at midnight.")
	preload("exploration.gd").unlock(session, &"orchard")
	session.clock.restore(18.5)
	town.show_map(&"orchard")
	_check(is_equal_approx(map._daylight.hour, 18.5), "District reset the hour.")
	await process_frame
	await process_frame
	_capture(paths, "orchard-18")
	session.advance_clock(0.5)
	var saved := session.clock.hour
	session.save_clock()
	var restored := GameSession.new(game.cards, _slot)
	_check(is_equal_approx(restored.clock.hour, saved) and not restored.clock.fast and restored.clock.speed == 1.0, "Hour did not survive restart.")
	_check(restored.owned_count() == session.owned_count(), "Clock checkpoint lost cards.")
	# All seven districts use the same timeline; opening a region cannot reveal a locked resident.
	for region: StringName in WorldCatalog.MAPS:
		preload("exploration.gd").unlock(session, region)
		town.show_map(region)
		_check(is_equal_approx(map._daylight.hour, session.clock.hour), "Clock reset on " + region)
		_check(is_finite(map._daylight.tint.r) and is_finite(map._daylight.tint.g) and is_finite(map._daylight.tint.b), "Invalid lighting on " + region)
		session.clock.restore(23.0)
		map._update_daylight(true)
		_check(map._daylight.lamplight > 0.9, "No night lighting on " + region)
		var details := map.get_node("World/NightDetails")
		_check(details._region == region and details._light == map._daylight.lamplight, "Local light not updated on " + region)
		await process_frame
		await process_frame
		_capture(paths, "%s-night" % region)
		session.clock.restore(19.0)
		map._update_daylight(true)
		_check(details._light > 0.0 and details._light < 0.9, "Evening light jumped on " + region)
		session.clock.restore(12.0)
		map._update_daylight(true)
		_check(details._light == 0.0, "Night details visible at noon on " + region)
	# A version-two save created before the optional hour field still loads.
	var legacy := session._snapshot()
	var legacy_slot := _slot + ".legacy"
	var store := preload("res://core/progress_store.gd").new(legacy_slot)
	_check(store.write(legacy), "Could not write legacy fixture.")
	var migrated := GameSession.new(game.cards, legacy_slot)
	_check(migrated.clock.hour == Clock.START_HOUR and migrated.owned_count() == session.owned_count(), "Legacy hours or cards lost.")
	DirAccess.remove_absolute(legacy_slot)
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	DirAccess.remove_absolute(_slot)
	if not _errors:
		print("Day cycle checks passed.")
	quit(1 if _errors else 0)


func _mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)


func _capture(paths: PackedStringArray, name: String) -> void:
	if not paths.is_empty() and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(paths[0].path_join(name + ".png"))
