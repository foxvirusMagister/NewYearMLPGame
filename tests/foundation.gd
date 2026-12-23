extends SceneTree
## Exercise the same controls players use, including both sides of a card invitation.

const MAIN := preload("res://app/main.tscn")
const Gesture := preload("gesture.gd")
const Exploration := preload("exploration.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func _system_back() -> void:
	_check(not quit_on_go_back, "System Back would quit from a nested screen.")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame


func _swipe_up(target: Control) -> void:
	Gesture.swipe(root, target.get_global_rect().get_center(), Vector2(0, -90))


func _run() -> void:
	var initial_quit := quit_on_go_back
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
	var envelope := album.get_node("%Envelope")
	var letter: TextureButton = envelope.get_node("%Letter")
	for label: Label in [town.get_node("%Welcome"), album.get_node("%Title"), envelope.get_node("%Hint")]:
		_check(label.get_theme_font("font").get_font_name().begins_with("Nunito"), "Missing Nunito on " + str(label.name))
	_check(session.cards().size() == 31 and session.owned_count() == 0 and grid.get_child_count() == 5, "Starting roster mismatch.")
	_check(album.get_node("%Counter").text == "0 / 31", "Global collection count changed.")
	for tile: AlbumCard in grid.get_children():
		_check(WorldCatalog.region(tile.card.id) == &"ponyville", "Hidden district left a tile in the album.")
	album._open(session.card_by_id(&"applejack"))
	_check(not detail.visible, "Inaccessible card opened directly.")
	await process_frame
	_check(album.get_node("%Header").size.y == 206 and album.get_node("%Library").size.y == 640, "Album layout does not match the design frame.")
	_check(grid.get_child(0).size == Vector2(195, 355), "Grid card size changed.")
	_swipe_up(grid.get_child(0))
	_check(album.get_node("%Library").scroll_vertical > 0, "Swipe on a card must scroll the grid.")
	_check(not detail.visible, "Swipe opened a card.")
	album.get_node("%Sort").pressed.emit()
	await _system_back()
	_check(not album.get_node("%SortMenu").visible and tabs.current_tab == 0 and quit_on_go_back == initial_quit, "Back from sorting left the grid.")
	album.get_node("%Locked").pressed.emit()
	grid.get_child(0).pressed.emit()
	_check(detail.visible and detail.get_node("%History").text == "История пока скрыта.", "Locked biography leaked.")
	_check(not detail.get_node("%Personality").text.contains(detail.selected.character[0]), "Locked personality leaked.")
	var funds := session.friendship_shards
	action.pressed.emit()
	_check(not detail.visible and session.owned_count() == 0 and session.friendship_shards == funds, "Locked detail purchased a selected card.")
	_check_empty_filters(album)

	# Opening from a filtered list still draws from the entire undiscovered catalog.
	album.get_node("%Favorites").pressed.emit()
	action.pressed.emit()
	await process_frame
	_check(envelope.is_visible_in_tree() and envelope.size == album.size, "Envelope must cover the album.")
	_check(not action.is_visible_in_tree() and letter.has_focus(), "Album controls must yield to the letter.")
	envelope.get_node("%Return").pressed.emit()
	_check(not envelope.visible and action.has_focus() and session.friendship_shards == funds, "Cancelling a sealed envelope should be free.")
	action.pressed.emit()
	await _system_back()
	_check(not envelope.visible and action.has_focus() and session.friendship_shards == funds and quit_on_go_back == initial_quit, "System Back lost the grid or charged for a letter.")
	action.pressed.emit()
	_check(session.owned_count() == 0 and not detail.visible, "A sealed envelope revealed a card.")
	letter.pressed.emit()
	letter.pressed.emit()
	await _system_back()
	back.pressed.emit()
	_check(envelope.visible and letter.disabled, "Opening should ignore repeated input.")
	await envelope.reveal
	_check(envelope.get_node("Whiteout").color.a == 1.0, "Card swap needs a fully white screen.")
	var balance_at_reveal := session.memory_shards
	action.pressed.emit()
	_check(session.memory_shards == balance_at_reveal, "An input during the reveal bought an upgrade.")
	await envelope.closed
	_check(not envelope.visible and back.has_focus() and session.owned_count() == 1, "Reveal must finish on exactly one new card.")
	var card: PonyCard = detail.selected
	var tile: AlbumCard
	for entry: AlbumCard in grid.get_children():
		if entry.card == card:
			tile = entry
	_check(detail.visible and session.level_of(card.id) == 1 and town._residents[card.id].visible, "Draw did not reveal the resident.")
	_check(session.friendship_shards == funds - GameSession.INVITE_COST, "Incorrect envelope price.")
	_check(detail.get_node("%History").text == card.memories[0], "Later chapters are visible too early.")
	_check(detail.get_node("%Personality").text == card.character[0], "Later traits are visible too early.")
	await process_frame
	for view: AlbumCard in [detail.preview, grid.get_child(0)]:
		var texture: AtlasTexture = view.get_node("%Portrait").texture
		_check(texture.region == Rect2(view.card.portrait_region), "Portrait was cropped.")
	var partners := detail.get_node("%Partners")
	for group in partners.get_children():
		for id in group._partners:
			_check(session.card_available(id), "Partner silhouette exposed a hidden district.")
		_check(not group.get_node("%Available").visible, "A new partner already has an unlocked scene.")
		for partner in group.get_node("%Cast").get_children():
			_check(partner.get_node("Portrait").material.get_shader_parameter("silhouette"), "Undiscovered partner was visible.")
			_check(partner.get_node("Name").text == "Не открыта", "Undiscovered partner's name leaked.")
	detail.get_node("%FavoriteButton").pressed.emit()
	_check(session.is_favorite(card.id), "Favorite did not update.")

	var memories := session.memory_shards
	var preview: AlbumCard = detail.preview
	var portrait_rect: Rect2 = preview.get_node("%Portrait").get_global_rect()
	_check(preview.get_node("%Backdrop").get_index() < preview.get_node("%Window").get_index(), "Sky must draw behind the portrait.")
	_check(preview.get_node("%Window").get_index() < preview.get_node("%Frame").get_index(), "Frame must draw over the portrait.")
	for stars in range(1, GameSession.MAX_STARS + 1):
		action.pressed.emit()
		await process_frame
		_check(preview.get_node("%Portrait").get_global_rect().is_equal_approx(portrait_rect), "Upgrade moved or resized the portrait.")
		_check(session.level_of(card.id) == stars + 1, "Upgrade skipped a star.")
		_check(detail.preview.get_node("%Frame").material.get_shader_parameter("stars") == stars, "Wrong frame.")
		_check(detail.get_node("%History").text == "\n\n".join(card.memories.slice(0, stars + 1)), "Wrong unlocked chapters.")
		_check(detail.get_node("%Personality").text == " ".join(card.character.slice(0, stars + 1)), "Wrong personality.")
	_check(action.disabled and not session.upgrade(card.id), "Fifth upgrade should be unavailable.")
	_check(session.memory_shards == memories - 4 * GameSession.UPGRADE_COST, "Wrong memory cost.")
	_check(not session.upgrade(&"missing"), "Unknown card accepted.")
	await _system_back()
	_check(not detail.visible and tabs.current_tab == 0 and quit_on_go_back == initial_quit, "Back from details did not restore the grid.")
	album.get_node("%Favorites").pressed.emit()
	_check(tile.visible and not detail.visible, "Favorite filter lost the new card.")
	tile.pressed.emit()
	detail.get_node("%FavoriteButton").pressed.emit()
	back.pressed.emit()
	_check(album.get_node("%Empty").visible and album.get_node("%Favorites").has_focus(), "Removing the last favorite lost focus.")
	session.toggle_favorite(card.id)
	_check(not album.get_node("%Empty").visible, "Favorite didn't hide the empty state.")
	album.get_node("%Sort").pressed.emit()
	album.get_node("%SortMenu").hide()
	album.get_node("%SortMenu").id_pressed.emit(2)
	_check(session.level_of(grid.get_child(0).card.id) == 5, "Star sort did not put a completed card first.")

	album.get_node("%All").pressed.emit()
	funds = session.friendship_shards
	action.pressed.emit()
	_check(not letter.disabled and envelope.visible, "Second envelope did not reset.")
	letter.pressed.emit()
	await envelope.closed
	await process_frame
	_check(detail.visible and session.friendship_shards == funds - GameSession.INVITE_COST, "Envelope did not open a new card.")
	back.pressed.emit()
	session.friendship_shards = 0
	album.get_node("%Locked").pressed.emit()
	action.pressed.emit()
	_check(not envelope.visible, "An unfunded draw started the envelope animation.")
	_check(action.disabled and session.open_envelope() == null and session.friendship_shards == 0, "Unfunded draw was allowed.")
	_check_draw_pool(session.cards())
	back.pressed.emit()
	_check(tabs.current_tab == 1 and not tabs.tabs_visible and town.get_node("%Album").visible, "Back should open Ponyville.")
	await _system_back()
	_check(tabs.current_tab == 0 and not tabs.tabs_visible and quit_on_go_back == initial_quit, "Returning to the album should restore the full-screen layout and default Back behavior.")
	game.free()
	await _check_viewer()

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


func _check_empty_filters(album: GameModule) -> void:
	var grid := album.get_node("%Cards")
	for order in [1, 2]:
		album.get_node("%SortMenu").id_pressed.emit(order)
		for i in grid.get_child_count():
			var tile: AlbumCard = grid.get_child(i)
			_check(tile.number == album.session.cards().find(tile.card) + 1 and not tile.accessibility_name.contains(tile.card.display_name), "Sorting or accessibility exposed a locked identity.")
			if i:
				_check(grid.get_child(i - 1).number < tile.number, "Locked tiles sorted by secret names.")
	album.get_node("%SortMenu").id_pressed.emit(0)
	album.get_node("%Favorites").pressed.emit()
	_check(album.get_node("%Empty").visible and album.get_node("%EmptyHint").text.contains("В любимые"), "Empty favorites lack instructions.")
	album.get_node("%ShowAll").pressed.emit()
	_check(not album.get_node("%Empty").visible and album.get_node("%All").has_focus(), "Empty state didn't return to all cards.")
	_check(album.session.owned_count() == 0 and album.session.friendship_shards == 780, "Filter charged for a card.")


func _check_scene_catalog(session: GameSession) -> void:
	var titles := {}
	var stories: Dictionary = preload("res://content/scene_stories.json").data
	_check(stories.size() == GameSession.SCENES.entries.size(), "Story count differs from scene count.")
	var requirements := {}
	var last_stars := 0
	for entry: JointScene in GameSession.SCENES.entries:
		_check(not entry.title.is_empty() and not titles.has(entry.title), "Missing or duplicate scene title.")
		titles[entry.title] = true
		_check(not stories.get(entry.title, "").strip_edges().is_empty(), "Missing story for " + entry.title)
		var filename := "%02d_%s_%d.png" % [titles.size(), "_".join(entry.participants), entry.stars]
		_check(entry.photo_path.get_file() == filename, "Wrong photo for " + entry.title)
		var photo := load(entry.photo_path) as Texture2D
		_check(photo != null and photo.get_size() == Vector2(1920, 1080), "Invalid photo for " + entry.title)
		_check(entry.stars >= last_stars and entry.stars in range(1, GameSession.MAX_STARS + 1), "Invalid scene order.")
		last_stars = entry.stars
		_check(entry.participants.size() >= 2, "A joint scene needs at least two cards.")
		var seen := {}
		for id in entry.participants:
			_check(not seen.has(id) and session.card_by_id(id) != null, "Duplicate or unknown scene participant.")
			seen[id] = true
			_check(entry in session.scenes_for(id), "Scene unavailable from one of its cards.")
			if not requirements.has(id):
				requirements[id] = []
			if entry.stars not in requirements[id]:
				requirements[id].append(entry.stars)
		_check(not session.can_view_scene(entry), "Undiscovered scene opened.")
	var main_six := [&"twilight_sparkle", &"rainbow_dash", &"pinkie_pie", &"fluttershy", &"applejack", &"rarity"]
	for card in session.cards():
		var expected := [1, 3, 4] if card.id in main_six else [2, 4]
		_check(requirements.get(card.id) == expected, "Wrong scene milestones on " + card.display_name)


func _check_viewer() -> void:
	var game := MAIN.instantiate()
	game.modules.remove_at(1)
	root.add_child(game)
	await process_frame
	var album := game.get_node("%Modules").get_tab_control(0) as GameModule
	var session := album.session
	var viewer := album.get_node("%Viewer")
	var detail := album.get_node("%Detail")
	Exploration.full_atlas(session)
	for entry: AlbumCard in album.get_node("%Cards").get_children():
		var sky: AtlasTexture = entry.get_node("%Backdrop").texture
		_check((sky.region.position.x > 0) == entry.card.moonlit, "Wrong sky for " + entry.card.display_name)
		_check(entry.card.character.size() == 5, "Each card needs five character traits.")
		_check(entry.card.memories.size() == 5, "Each card needs an introduction and four memories.")
		for i in entry.card.memories.size():
			_check(not entry.card.character[i].is_empty() and not entry.card.memories[i].is_empty(), "Missing biography text.")
	_check_scene_catalog(session)
	session.friendship_shards = (session.cards().size() - session.owned_count()) * GameSession.INVITE_COST
	while session.can_open_envelope():
		session.open_envelope()
	album.get_node("%Locked").pressed.emit()
	_check(album.get_node("%Empty").visible and album.get_node("%EmptyTitle").text == "Все карточки открыты!", "Completed filter suggests the album is empty.")
	_check(album.get_node("%Action").disabled and not album.get_node("%Cost").visible, "Completed album offered a purchase.")
	album.get_node("%ShowAll").pressed.emit()
	album.get_node("%Cards").get_child(0).pressed.emit()
	var pair := detail.get_node("%Partners").get_child(0)
	var choices := pair.get_node("%Available")
	var first := choices.get_child(0) as Button
	var entry: JointScene = session.scenes_for(&"twilight_sparkle")[0]
	_check(pair.get_node("%Requirement").visible and first.disabled, "Known partner needs a threshold.")
	session.upgrade(&"pinkie_pie")
	_check(not session.can_view_scene(entry), "The selected pony also needs a star.")
	first.pressed.emit()
	_check(not viewer.visible, "Forcing a locked button bypassed the session.")
	session.upgrade(&"twilight_sparkle")
	_check(session.can_view_scene(entry) and first.visible and not first.disabled, "The exact threshold did not unlock the pair.")
	_check(pair.get_node("%Needed").text == "По 3 звезды", "Next threshold hasn't advanced.")
	await process_frame
	await process_frame
	var portrait := pair.get_node("%Cast").get_child(0).get_node("Portrait")
	for target: Control in [detail.get_node("%Personality"), detail.get_node("%History"), portrait, first]:
		detail.ensure_control_visible(target)
		await process_frame
		var before: int = detail.scroll_vertical
		_swipe_up(target)
		_check(detail.scroll_vertical > before, "Swipe did not scroll details over " + str(target.get_path()))
		_check(not viewer.visible, "Swipe opened a joint scene.")
		await process_frame
	var initial_balance := session.memory_shards
	var quit_on_back_before := quit_on_go_back
	first.pressed.emit()
	album.get_node("%Action").pressed.emit()
	await viewer.opened
	_check(viewer.get_node("%Next").disabled and viewer.get_node("%Previous").disabled, "One scene needs no paging.")
	_check(not quit_on_go_back and session.memory_shards == initial_balance, "Viewer allowed an upgrade or system exit.")
	album.get_node("%Back").pressed.emit()
	await viewer.closed
	await process_frame
	_check(quit_on_go_back == quit_on_back_before and first.has_focus(), "Closing the viewer didn't restore input.")
	for id in [&"pinkie_pie", &"twilight_sparkle", &"starlight_glimmer"]:
		while session.can_upgrade(id):
			session.upgrade(id)
	var group: Control
	for row in detail.get_node("%Partners").get_children():
		if &"sunset_shimmer" in row._partners:
			group = row
	var group_button := group.get_node("%Available").get_child(0) as Button
	_check(group.get_node("%Cast").get_child_count() == 2 and group.get_node("%Requirement").visible, "Expected two partners sharing one requirement.")
	for i in 3:
		session.upgrade(&"sunset_shimmer")
	_check(group_button.disabled and group_button.text.is_empty(), "A third participant was one star short.")
	session.upgrade(&"sunset_shimmer")
	_check(group_button.visible and not group_button.disabled and not group.get_node("%Requirement").visible, "Last participant did not unlock the group.")
	await process_frame
	await process_frame
	detail.scroll_vertical = 9999
	var scroll: int = detail.scroll_vertical
	var balance := session.memory_shards
	var original_size := root.content_scale_size
	group_button.pressed.emit()
	group_button.pressed.emit()
	album.get_node("%Back").pressed.emit()
	album.get_node("%Action").pressed.emit()
	_check(viewer.visible and viewer.get_node("Clouds").visible, "Transition didn't capture repeated input.")
	await viewer.covered
	_check(not album.get_node("Page").visible and viewer.get_node("Clouds/Left").position.x == 0.0, "Scene changed outside the cloud cover.")
	await viewer.opened
	_check(root.content_scale_size == Vector2i(956, 440) and viewer.size == Vector2(956, 440), "Viewer must be horizontal.")
	var group_entry: JointScene = group._entries[0]
	_check(viewer.get_node("%SceneTitle").text == group_button.text, "Wrong group scene.")
	_check(viewer.get_node("%Photo").texture == load(group_entry.photo_path), "Wrong group photo.")
	viewer.get_node("%ReadStory").pressed.emit()
	_check(viewer.get_node("Story").is_visible_in_tree() and viewer.get_node("%Dismiss").has_focus(), "Story must take focus.")
	_check(viewer.get_node("%FullStory").text == preload("res://content/scene_stories.json").data[group_entry.title], "Wrong scene story.")
	viewer.get_node("%Next").pressed.emit()
	_check(viewer.get_node("%SceneTitle").text == group_entry.title, "Paging behind story.")
	await _system_back()
	_check(not viewer.get_node("Story").visible and viewer.get_node("%ReadStory").has_focus() and not viewer._busy, "Back must return to the photo.")
	var original_description := entry.description
	entry.description = "Проверка подписи к фотографии."
	viewer.get_node("%Next").pressed.emit()
	_check(viewer.get_node("%SceneTitle").text == entry.title, "Next did not wrap to the first unlocked scene.")
	_check(viewer.get_node("%Photo").texture == load(entry.photo_path) and not viewer.get_node("%EmptyPhoto").visible, "Photo did not replace the placeholder.")
	viewer.get_node("%ReadStory").pressed.emit()
	_check(viewer.get_node("%StoryTitle").text == entry.title, "Story did not follow photo.")
	viewer.get_node("%Dismiss").pressed.emit()
	_check(viewer.get_node("%Description").text == entry.description and viewer.get_node("%StoryScroll").visible, "Scene description did not appear.")
	entry.description = original_description
	viewer.get_node("%Next").pressed.emit()
	_check(viewer.get_node("%SceneTitle").text == choices.get_child(1).text, "Scene order must follow star counts.")
	viewer.get_node("%Previous").pressed.emit()
	_check(viewer.get_node("%SceneTitle").text == entry.title, "Previous scene failed.")
	viewer.get_node("%Close").pressed.emit()
	await viewer.closed
	await process_frame
	_check(not viewer.visible and detail.is_visible_in_tree() and root.content_scale_size == original_size, "Portrait view did not return.")
	_check(group_button.has_focus() and detail.scroll_vertical == scroll, "Viewer lost the source position.")
	_check(session.memory_shards == balance and session.friendship_shards == 0, "Viewing a scene spent shards.")
	game.free()


func _check_draw_pool(catalog: Array[PonyCard]) -> void:
	var first_draws := {}
	for fixed_seed in range(6):
		seed(fixed_seed)
		var fresh := GameSession.new(catalog)
		fresh.friendship_shards = (catalog.size() + 1) * GameSession.INVITE_COST
		var seen := {}
		for i in WorldCatalog.HOSTS[&"ponyville"].size():
			var drawn := fresh.open_envelope()
			_check(drawn != null and not seen.has(drawn.id) and WorldCatalog.region(drawn.id) == &"ponyville", "Invalid draw.")
			seen[drawn.id] = true
			if i == 0:
				first_draws[drawn.id] = true
		var before := fresh.friendship_shards
		_check(not fresh.can_open_envelope() and fresh.open_envelope() == null and fresh.friendship_shards == before, "Empty local pool charged for an envelope.")
	_check(first_draws.size() > 1, "First envelope always yielded the same card.")
