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
	for entry: AlbumCard in grid.get_children():
		for partner_id in entry.card.partners:
			_check(session.card_by_id(partner_id) != null, "Unknown partner on " + entry.card.display_name)
		_check(entry.card.memories.size() == 5, "Each card needs an introduction and four memories.")
	_check(session.owned_count() == 0 and grid.get_child_count() == 31, "Starting roster mismatch.")
	await process_frame
	_check(album.get_node("%Header").size.y == 206 and album.get_node("%Library").size.y == 640, "Album layout does not match the design frame.")
	_check(grid.get_child(0).size == Vector2(195, 355), "Grid card size changed.")
	album.get_node("%Locked").pressed.emit()
	grid.get_child(0).pressed.emit()
	_check(detail.visible and detail.get_node("%History").text == "История пока скрыта.", "Locked biography leaked.")
	var funds := session.friendship_shards
	action.pressed.emit()
	_check(not detail.visible and session.owned_count() == 0 and session.friendship_shards == funds, "Locked detail purchased a selected card.")

	# Opening from a filtered list still draws from the entire undiscovered catalog.
	album.get_node("%Favorites").pressed.emit()
	action.pressed.emit()
	var card: PonyCard = detail.selected
	var tile: AlbumCard
	for entry: AlbumCard in grid.get_children():
		if entry.card == card:
			tile = entry
	_check(detail.visible and session.level_of(card.id) == 1 and town._residents[card.id].visible, "Draw did not reveal the resident.")
	_check(session.friendship_shards == funds - GameSession.INVITE_COST, "Incorrect envelope price.")
	_check(detail.get_node("%History").text == card.memories[0], "Later chapters are visible too early.")
	await process_frame
	for view: AlbumCard in [detail.preview, grid.get_child(0)]:
		var texture: AtlasTexture = view.get_node("%Portrait").texture
		_check(texture.region == Rect2(view.card.portrait_region), "Portrait was cropped.")
	var partners := detail.get_node("%Partners")
	for partner in partners.get_children():
		_check(partner.get_child(0).material.get_shader_parameter("silhouette"), "Undiscovered partner was visible.")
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
	_check(not session.upgrade(&"missing"), "Unknown card accepted.")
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
	_check(action.disabled and session.open_envelope() == null and session.friendship_shards == 0, "Unfunded draw was allowed.")
	_check_draw_pool(session.cards())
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

func _check_draw_pool(catalog: Array[PonyCard]) -> void:
	var first_draws := {}
	for fixed_seed in range(6):
		seed(fixed_seed)
		var fresh := GameSession.new(catalog)
		fresh.friendship_shards = (catalog.size() + 1) * GameSession.INVITE_COST
		var seen := {}
		for i in catalog.size():
			var drawn := fresh.open_envelope()
			_check(drawn != null and not seen.has(drawn.id), "Envelope repeated an owned card.")
			seen[drawn.id] = true
			if i == 0:
				first_draws[drawn.id] = true
		_check(fresh.open_envelope() == null and fresh.friendship_shards == GameSession.INVITE_COST, "Completed album charged for an envelope.")
	_check(first_draws.size() > 1, "First envelope always yielded the same card.")
