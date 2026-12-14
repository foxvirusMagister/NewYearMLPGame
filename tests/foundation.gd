extends SceneTree
## Exercises the launch scene, the two feature screens, and the empty shell.

const MAIN := preload("res://app/main.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func _run() -> void:
	var game := MAIN.instantiate()
	root.add_child(game)
	var tabs: TabContainer = game.get_node("%Modules")
	_check(tabs.get_tab_count() == 2, "Expected both example modules.")
	var collection: GameModule = tabs.get_tab_control(0)
	var town: GameModule = tabs.get_tab_control(1)
	var session := collection.session
	var row = collection.get_node("%Cards").get_child(1)
	var action: Button = row.get_node("%Action")
	var id: StringName = row.card.id
	var resident: Label = town.get_node("%Residents").get_child(2)

	_check(town.get_node("%Welcome").visible and not resident.visible, "Town should start empty.")
	var friendship_before := session.friendship_shards
	action.pressed.emit()
	_check(session.level_of(id) == 1 and resident.visible, "Invitation should reveal the resident.")
	_check(not town.get_node("%Welcome").visible, "First resident should replace the welcome text.")
	_check(not session.invite(id), "A second invitation should be rejected.")
	_check(session.friendship_shards == friendship_before - GameSession.INVITE_COST, "Invitation cost mismatch.")

	var memory_before := session.memory_shards
	action.pressed.emit()
	_check(session.level_of(id) == 2 and action.disabled, "Second memory should complete the sample card.")
	_check(not session.upgrade(id), "A completed card should reject another upgrade.")
	_check(session.memory_shards == memory_before - GameSession.UPGRADE_COST, "Upgrade cost mismatch.")
	_check(not session.invite(&"missing") and not session.upgrade(&"missing"), "Unknown card should be rejected.")
	game.free()

	# Removing either module, or both, must still leave a working main scene.
	for index in [0, 1]:
		var solo := MAIN.instantiate()
		solo.modules.remove_at(index)
		root.add_child(solo)
		_check(solo.get_node("%Modules").get_tab_count() == 1, "A single module should start.")
		solo.free()
	var empty := MAIN.instantiate()
	empty.modules.clear()
	root.add_child(empty)
	_check(empty.get_node("%Empty").visible and not empty.get_node("%Modules").visible, "Empty shell should start.")
	empty.free()

	if failures == 0:
		print("Foundation checks passed.")
	quit(1 if failures else 0)
