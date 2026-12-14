extends SceneTree
## Exercise the same controls players use, including both sides of a card invitation.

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
	_check(tabs.get_tab_count() == 2, "Expected both modules.")
	var album := tabs.get_tab_control(0) as GameModule
	var town := tabs.get_tab_control(1)
	var session := album.session
	var grid: GridContainer = album.get_node("%Cards")
	var detail := album.get_node("%Detail")
	var action: Button = album.get_node("%Action")
	var back: Button = album.get_node("%Back")
	var tile: AlbumCard
	for entry: AlbumCard in grid.get_children():
		for partner_id in entry.card.partners:
			_check(session.card_by_id(partner_id) != null, "Unknown partner on " + entry.card.display_name)
		_check(entry.card.memories.size() == 5, "Each card needs an introduction and four memories.")
		if entry.card.id == &"fluttershy":
			tile = entry
	_check(session.owned_count() == 18 and grid.get_child_count() == 31, "Starting roster mismatch.")
	await process_frame
	_check(album.get_node("%Header").size.y == 206 and album.get_node("%Library").size.y == 640, "Album layout does not match the design frame.")
	_check(grid.get_child(0).size == Vector2(195, 355), "Grid card size changed.")
	var card := tile.card
	var resident: Label = town._residents[card.id]
	_check(not resident.visible, "Undiscovered pony appeared in town.")

	album.get_node("%Locked").pressed.emit()
	_check(tile.visible and not grid.get_child(0).visible, "Locked filter did not hide owned cards.")
	tile.pressed.emit()
	_check(detail.visible and detail.get_node("%History").text == "История пока скрыта.", "Locked biography leaked.")
	var funds := session.friendship_shards
	action.pressed.emit()
	_check(session.level_of(card.id) == 1 and resident.visible, "Invitation did not reveal the resident.")
	_check(not session.invite(card.id) and session.friendship_shards == funds - GameSession.INVITE_COST, "Duplicate charge.")
	_check(detail.get_node("%History").text == card.memories[0], "Later chapters are visible too early.")
	var partners := detail.get_node("%Partners")
	for i in card.partners.size():
		var black: bool = partners.get_child(i).get_child(0).material.get_shader_parameter("silhouette")
		_check(black == (session.level_of(card.partners[i]) == 0), "Partner silhouette disagrees with ownership.")
	var discord_slot := card.partners.find(&"discord")
	_check(session.invite(&"discord"), "Could not invite a scene partner.")
	_check(not partners.get_child(discord_slot).get_child(0).material.get_shader_parameter("silhouette"), "Newly owned partner stayed hidden.")
	detail.get_node("%FavoriteButton").pressed.emit()
	_check(session.is_favorite(card.id), "Favorite did not update.")

	var memories := session.memory_shards
	for stars in range(1, GameSession.MAX_STARS + 1):
		action.pressed.emit()
		_check(session.level_of(card.id) == stars + 1, "Upgrade skipped a star.")
		_check(detail.preview.get_node("%Frame").material.get_shader_parameter("stars") == stars, "Wrong frame.")
		_check(detail.get_node("%History").text.ends_with(card.memories[stars]), "Wrong unlocked chapter.")
	_check(action.disabled and not session.upgrade(card.id), "Fifth upgrade should be unavailable.")
	_check(session.memory_shards == memories - 4 * GameSession.UPGRADE_COST, "Wrong memory cost.")
	_check(not session.invite(&"missing") and not session.upgrade(&"missing"), "Unknown card accepted.")
	back.pressed.emit()
	album.get_node("%Favorites").pressed.emit()
	_check(tile.visible and not detail.visible, "Favorite filter lost the new card.")
	album.get_node("%Sort").pressed.emit()
	album.get_node("%SortMenu").hide()
	album.get_node("%SortMenu").id_pressed.emit(2)
	_check(session.level_of(grid.get_child(0).card.id) == 5, "Star sort did not put a completed card first.")

	album.get_node("%All").pressed.emit()
	funds = session.friendship_shards
	action.pressed.emit()
	_check(detail.visible and session.friendship_shards == funds - GameSession.INVITE_COST, "Envelope did not open a new card.")
	back.pressed.emit()
	session.friendship_shards = 0
	album.get_node("%Locked").pressed.emit()
	_check(action.disabled, "Unfunded envelope is enabled.")
	back.pressed.emit()
	_check(tabs.current_tab == 1 and tabs.tabs_visible, "Back should open Ponyville.")
	tabs.current_tab = 0
	_check(not tabs.tabs_visible, "Returning to the album should restore the full-screen layout.")
	game.free()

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
