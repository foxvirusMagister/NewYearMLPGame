extends SceneTree
## Exercise real session operations and isolated on-disk saves, never the player's slot.

const MAIN := preload("res://app/main.tscn")
const BUNS := [&"bun", &"bun"]
var _failures := 0
var _catalog: Array[PonyCard]
var _slot := "user://test-world-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr(message)


func _run() -> void:
	var game := MAIN.instantiate()
	_catalog = game.cards
	game.free()
	_check_house()
	_check_ribbons()
	_check_legacy_ribbons()
	_check_next_envelope()
	_check_trips()
	_check_known_destination()
	_check_ball()
	_check_visits()
	_check_full_world()
	_check_save_error()
	if FileAccess.file_exists(_slot):
		DirAccess.remove_absolute(_slot)
	if _failures == 0:
		print("World state checks passed.")
	quit(1 if _failures else 0)


func _one_card(id: StringName) -> Array[PonyCard]:
	for card in _catalog:
		if card.id == id:
			return [card]
	return []


func _play(session: GameSession, id: StringName) -> void:
	var token := session.start_round(id)
	_check(token > 0 and session.finish_round(token), "Could not finish activity at %s." % id)


func _check_house() -> void:
	var pinkie := &"pinkie_pie"
	var session := GameSession.new(_one_card(pinkie), _slot)
	_check(not session.can_enter(pinkie) and not session.start_round(&"invalid"), "Unknown host available.")
	session.open_envelope()
	session.toggle_favorite(pinkie)
	_check(session.upgrade(pinkie), "Could not upgrade Pinkie.")
	var first := session.start_round(pinkie)
	_check(first > 0 and not session.start_round(pinkie), "Two rounds open simultaneously.")
	_check(session.cancel_round(first) and not session.finish_round(first), "Cancelled round paid.")
	var second := session.start_round(pinkie)
	_check(not session.finish_round(first) and session.food_count() == 0, "Stale round accepted.")
	_check(session.finish_round(second) and not session.finish_round(second), "Reward was not granted exactly once.")
	# The shell restores before the collection and town read their initial state.
	var game := MAIN.instantiate()
	game.save_path = _slot
	root.add_child(game)
	var restored: GameSession = game.get_node("%Modules").get_tab_control(0).session
	_check(restored.item_count(&"cupcake") == 2 and restored.is_favorite(pinkie), "Lost cupcakes or favorite.")
	_check(restored.level_of(pinkie) == 2 and restored.friendship_shards == 730 and restored.memory_shards == 82, "Lost level or funds.")
	_check(not restored.finish_round(second), "Restart credited an old round.")
	game.free()
	DirAccess.remove_absolute(_slot)


func _check_ribbons() -> void:
	var cards := _one_card(&"rarity")
	var session := GameSession.new(cards, _slot)
	session.open_envelope()
	var token := session.start_round(&"rarity")
	_check(not session.finish_round(token, -1) and not session.finish_round(token, 3), "Unknown pattern accepted.")
	_check(session.finish_round(token, 0) and not session.finish_round(token, 1), "Repeated ribbon reward.")
	_check(not session.place_item(&"ribbon_dots", &"ponyville"), "Ribbon placed on map.")
	_check(session.place_item(&"ribbon_dots", &"basket"), "Could not tie first ribbon.")
	for pattern in [1, 1, 2]:
		_check(session.finish_round(session.start_round(&"rarity"), pattern), "Workshop failed.")
	session = GameSession.new(cards, _slot)
	_check(session.basket_ribbon() == &"ribbon_dots" and session.item_count(&"ribbon") == 3, "Workshop changed the basket.")
	_check(session.item_count(&"ribbon_stars") == 2 and session.item_count(&"ribbon_hearts") == 1, "Patterns merged.")
	_check(not session.remove_item(&"ribbon_stars", &"basket"), "Removed the wrong pattern.")
	# Block the temporary file. The old ribbon and the chosen one must roll back together.
	DirAccess.make_dir_absolute(_slot + ".tmp")
	_check(not session.place_item(&"ribbon_stars", &"basket"), "Swap survived a failed save.")
	DirAccess.remove_absolute(_slot + ".tmp")
	_check(session.basket_ribbon() == &"ribbon_dots" and session.item_count(&"ribbon_stars") == 2, "Failed swap changed stock.")
	var signals := []
	session.bag_changed.connect(func() -> void: signals.append("bag"))
	session.world_changed.connect(func() -> void: signals.append("world"))
	_check(session.place_item(&"ribbon_stars", &"basket"), "Could not swap ribbons.")
	_check(not session.place_item(&"ribbon_stars", &"basket") and signals == ["bag", "world"], "Duplicate placement or notifications.")
	session = GameSession.new(cards, _slot)
	_check(session.basket_ribbon() == &"ribbon_stars" and session.item_count(&"ribbon_dots") == 1, "Lost the previous ribbon.")
	_check(session.remove_item(&"ribbon_stars", &"basket") and not session.remove_item(&"ribbon", &"basket"), "Untied twice.")
	session = GameSession.new(cards, _slot)
	_check(session.basket_ribbon().is_empty() and session.item_count(&"ribbon_stars") == 2, "Removal did not persist.")
	_check(not session.place_item(&"ribbon", &"basket") and session.place_item(&"ribbon_dots", &"basket"), "Cannot choose old pattern.")
	_check(session.item_count(&"ribbon") == 3 and session.friendship_shards == 730 and session.memory_shards == 86, "Swap changed totals.")
	DirAccess.remove_absolute(_slot)


func _check_legacy_ribbons() -> void:
	var legacy := {
		"version": 1, "friendship": 57, "memory": 5, "levels": {"rarity": 2}, "favorites": {"rarity": true},
		"bag": {"ribbon": 2, "bun": 1}, "placements": {"basket": ["bow", "ribbon"]}, "ribbon_pattern": 2,
		"routes": {"orchard": -1}, "trip_number": 0, "pending": {}, "outfits": {}, "photos": [],
	}
	var file := FileAccess.open(_slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var session := GameSession.new(_catalog, _slot)
	_check(session.item_count(&"ribbon_hearts") == 2 and session.basket_ribbon() == &"ribbon_hearts", "Lost legacy pattern.")
	_check(not session.place_item(&"ribbon_stars", &"basket"), "Tied an unowned pattern.")
	_check(session.finish_round(session.start_round(&"rarity"), 1) and session.place_item(&"ribbon_stars", &"basket"), "Legacy swap failed.")
	session = GameSession.new(_catalog, _slot)
	_check(session.is_placed(&"bow", &"basket") and session.basket_ribbon() == &"ribbon_stars", "Swap displaced the bow.")
	_check(session.item_count(&"ribbon_hearts") == 3 and session.item_count(&"ribbon") == 3, "Lost or duplicated legacy ribbons.")
	_check(session.is_favorite(&"rarity") and session.level_of(&"rarity") == 2 and session.is_unlocked(&"orchard"), "Migration lost progress.")
	_check(session.food_count() == 1 and session.friendship_shards == 57 and session.memory_shards == 5, "Migration changed resources.")
	DirAccess.remove_absolute(_slot)


func _check_next_envelope() -> void:
	var session := GameSession.new(_catalog, _slot)
	_check(session.open_regions() == [&"ponyville"] and session.search_targets().size() == 6, "Unexpected starting atlas.")
	for i in 5:
		var card := session.open_envelope()
		_check(card != null and WorldCatalog.region(card.id) == &"ponyville", "Non-local invitation.")
	_check(session.owned_count() == 5 and session.friendship_shards == 530, "Starting budget changed.")
	_check(not session.can_open_envelope() and not session.open_envelope() and session.friendship_shards == 530, "Empty local draw spent shards.")
	_check(not session.card_available(&"applejack") and not session.can_enter(&"applejack"), "Closed road leaked Applejack.")
	for attempt in 3:
		_play(session, &"table")
		_play(session, &"table")
		seed(5)
		var trip := session.travel(&"orchard", BUNS)
		_check(session.acknowledge_trip(trip.id), "Missing discovery result.")
		session = GameSession.new(_catalog, _slot)
		if attempt < 2:
			_check(session.search_targets() == [&"orchard"] and not session.can_open_envelope(), "Lost search after restart.")
	_check(session.available_cards().size() == 9 and session.owned_count() == 6, "Missing local or district.")
	for i in 3:
		var card := session.open_envelope()
		_check(card != null and WorldCatalog.region(card.id) == &"orchard", "Wrong follow-up invitation.")
	_check(session.owned_count() == 9 and not session.can_open_envelope(), "Duplicate local.")
	DirAccess.remove_absolute(_slot)


func _check_trips() -> void:
	var session := GameSession.new(_catalog, _slot)
	_check(not session.can_travel(&"orchard", BUNS), "Travel without food.")
	_play(session, &"table")
	_check(session.travel(&"orchard", BUNS).is_empty() and session.food_count() == 1, "One bun counted twice.")
	_play(session, &"table")
	_check(not session.can_travel(&"missing", BUNS) and not session.can_travel(&"orchard", [&"bun", &"bow"]), "Invalid route or provisions.")
	_play(session, &"table")
	_play(session, &"table")
	# Starting from an empty album, explore two routes, interrupt, then come back.
	for region: StringName in [&"orchard", &"forest", &"orchard", &"orchard"]:
		if session.food_count() == 0:
			_play(session, &"table")
			_play(session, &"table")
		var before_food := session.food_count()
		var before := session.friendship_shards
		var memories := session.memory_shards
		seed(5) # First roll misses. The third orchard trip must open the region anyway.
		var result := session.travel(region, BUNS)
		_check(not result.is_empty() and session.food_count() == before_food - 2, "Didn't spend two portions.")
		_check(session.friendship_shards == before + 4 and session.memory_shards == memories + 1, "Wrong travel reward.")
		_check(session.travel(region, BUNS).is_empty() and not session.acknowledge_trip(0), "Pending trip replaced.")
		session = GameSession.new(_catalog, _slot)
		_check(session.pending_trip() == result and session.food_count() == before_food - 2, "Lost trip result or refunded provisions.")
		_check(session.friendship_shards == before + 4 and session.memory_shards == memories + 1, "Reward changed after restart.")
		if not result.is_empty():
			_check(session.acknowledge_trip(result.id) and not session.acknowledge_trip(result.id), "Stale acknowledgement.")
	session = GameSession.new(_catalog, _slot)
	_check(session.pending_trip().is_empty() and session.attempts(&"forest") == 1, "Route progress was not independent.")
	_check(session.is_unlocked(&"orchard") and session.owned_count() == 1, "Third trip did not guarantee a new local.")
	if session.owned_count() == 1:
		for card in _catalog:
			if session.level_of(card.id) > 0:
				_check(WorldCatalog.region(card.id) == &"orchard" and session.can_enter(card.id), "Trip revealed a non-local card.")
	_play(session, &"table")
	_play(session, &"table")
	var repeat := session.travel(&"orchard", BUNS)
	_check(not repeat.is_empty() and repeat.card == &"" and not repeat.unlocked and session.owned_count() == 1, "Repeat trip drew a card.")
	DirAccess.remove_absolute(_slot)


func _check_known_destination() -> void:
	var id := &"applejack"
	var cards := _one_card(id)
	var legacy := GameSession.new(cards)._snapshot()
	legacy.version = 2
	legacy.levels[id] = 2
	legacy.favorites[id] = true
	var file := FileAccess.open(_slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var session := GameSession.new(cards, _slot)
	_check(session.available_cards().is_empty() and session.owned_count() == 0, "Old save revealed a hidden district.")
	_check(not session.can_enter(id) and not session.is_favorite(id) and not session.upgrade(id), "Inaccessible old card.")
	session.toggle_favorite(id)
	_play(session, &"table")
	_play(session, &"table")
	session = GameSession.new(cards, _slot)
	var notifications := []
	session.region_unlocked.connect(func() -> void: notifications.append("region"))
	session.card_changed.connect(func(card: StringName) -> void: notifications.append(card))
	seed(1)
	var result := session.travel(&"orchard", BUNS)
	_check(result.unlocked and result.card.is_empty() and notifications == ["region"], "Known local was awarded twice.")
	session.acknowledge_trip(result.id)
	_check(session.can_enter(id) and session.level_of(id) == 2 and session.is_favorite(id), "Known local lost progress.")
	_check(session.memory_shards == 86 + GameSession.TRIP_MEMORY and not session.can_open_envelope(), "Hidden upgrade or duplicate draw.")
	DirAccess.remove_absolute(_slot)


func _check_ball() -> void:
	# Version 2 saves could contain valid outfits and stills before all roads were open.
	var legacy := GameSession.new(_catalog)._snapshot()
	legacy.version = 2
	legacy.levels[&"rarity"] = 1
	for guest in GameSession.BALL_GUESTS:
		legacy.levels[guest] = 1
		legacy.outfits[guest] = 5
	var old_photo: Dictionary = legacy.outfits.duplicate()
	old_photo.decor = 2
	legacy.photos.append(old_photo)
	var file := FileAccess.open(_slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var session := GameSession.new(_catalog, _slot)
	_check(session.dressed_count() == 1 and not session.can_view_photos(), "A photo revealed a hidden friend.")
	_check(not session.save_photo(0) and not session.set_outfit(&"fluttershy", 1), "Closed district in the ball.")
	for area in [&"forest", &"clouds"]:
		preload("exploration.gd").unlock(session, area)
	session = GameSession.new(_catalog, _slot)
	_check(session.can_hold_ball() and session.can_view_photos() and session.photos[0].frame == 0, "Lost a legacy photo.")
	_check(not session.save_photo(0, -1) and not session.save_photo(0, GameSession.BALL_FRAMES), "Invalid moment.")
	var updates := []
	var record := func() -> void: updates.append(session.photos.size())
	session.world_changed.connect(record)
	DirAccess.make_dir_absolute(_slot + ".tmp")
	_check(not session.set_outfit(&"pinkie_pie", 6) and not session.save_photo(1, 120), "Write failure ignored.")
	DirAccess.remove_absolute(_slot + ".tmp")
	_check(updates.is_empty() and session.outfits.pinkie_pie == 5 and session.photos.size() == 1, "Failed save changed the order.")
	for decor in GameSession.BALL_DECOR_COUNT:
		_check(session.save_photo(decor, decor + 1), "Decor prevented a celebration.")
	_check(updates == [2, 3, 4], "Invalid number of photo notifications.")
	session.world_changed.disconnect(record)
	DirAccess.remove_absolute(_slot)


func _check_visits() -> void:
	var session := GameSession.new(_catalog)
	session.tick_visits(60)
	_check(session.visit(&"ponyville").is_empty(), "Unknown visitor.")
	session.friendship_shards = _catalog.size() * GameSession.INVITE_COST
	while session.can_open_envelope():
		session.open_envelope()
	var guest := &"pinkie_pie"
	var host := &"rarity"
	var region := &"ponyville"
	_check(session.visit_hosts(guest).size() == 4 and not session.visit_hosts(guest).has(guest), "Neighbours of the bakery.")
	_check(session.visit_hosts(&"table").is_empty() and not session.begin_visit(guest, &"table"), "Picnic table used as a resident.")
	_check(session.visit_hosts(&"applejack").is_empty() and not session.begin_visit(&"applejack", &"granny_smith"), "Visit on a hidden road.")
	_check(not session.begin_visit(guest, &"applejack") and not session.begin_visit(host, host), "Invalid visit.")
	_check(session.begin_visit(guest, host) and not session.begin_visit(&"spike", host), "Expected one guest per region.")
	_check(session.visit_hosts(&"spike").is_empty() and session.visit_hosts(host).is_empty(), "Busy district still offers visits.")
	_check(not session.start_round(guest) and session.can_enter(host), "Visiting resident still at home.")
	session.tick_visits(3.0)
	var halfway := session.visit(region)
	_check(session.call_home(guest) and not session.call_home(guest), "Call home repeated.")
	_check(session.visit(region).progress == halfway.progress and halfway.progress > 0.0, "Visitor teleported.")
	session.tick_visits(8.0)
	_check(session.can_enter(guest) and session.visit(region).is_empty(), "Did not return home.")
	session.tick_visits(59.0)
	_check(session.visit(region).is_empty(), "Home rest too short.")
	session.tick_visits(2.0)
	var walk := session.visit(region)
	_check(not walk.is_empty(), "No spontaneous visits.")
	session.tick_visits(8.0)
	_check(session.visit(region).state == &"visiting", "Guest did not reach host.")
	var token := session.start_round(walk.host)
	_check(token > 0 and session.visit(region).state == &"returning", "Guest stayed during activity.")
	session.tick_visits(8.0)
	_check(session.visit_hosts(walk.guest).is_empty(), "Visit available during an activity.")
	_check(not session.begin_visit(walk.host, walk.guest), "Busy host left for a visit.")
	session.cancel_round(token)


func _check_full_world() -> void:
	var session := GameSession.new(_catalog, _slot)
	_check(not session.set_outfit(&"pinkie_pie", 1) and not session.save_photo(0), "Locked photo participants.")
	# Fund the entire album through ordinary play, without assigning test currency.
	while session.can_open_envelope():
		session.open_envelope()
	for region: StringName in WorldCatalog.MAPS:
		if session.is_unlocked(region):
			continue
		for attempt in 3:
			_play(session, &"table")
			_play(session, &"table")
			var trip := session.travel(region, BUNS)
			if not trip.is_empty():
				session.acknowledge_trip(trip.id)
			if session.is_unlocked(region):
				break
		_check(session.is_unlocked(region), "Missing region " + region)
	for attempt in 230:
		if session.owned_count() == _catalog.size():
			break
		if session.can_open_envelope():
			session.open_envelope()
		else:
			# The public table and trips always earn both currencies, even if
			# the player drew no resident with a friendship activity yet.
			_play(session, &"table")
			_play(session, &"table")
			var trip := session.travel(&"ponyville", BUNS)
			session.acknowledge_trip(trip.id)
	_check(session.owned_count() == 31, "All cards should be earnable.")
	_check(WorldCatalog.REWARDS.size() == _catalog.size() + 1, "Wrong activity count.")
	for card in _catalog:
		var reward: Array = WorldCatalog.REWARDS[card.id]
		var item: StringName = reward[0]
		var before := _quantity(session, item)
		var token := session.start_round(card.id)
		_check(token > 0 and session.finish_round(token, 2), "Missing activity for " + card.id)
		_check(_quantity(session, item) == before + reward[1], "Wrong reward for " + card.id)
		if item in WorldCatalog.ITEMS:
			var place := &"basket" if item in [&"ribbon", &"bow"] else WorldCatalog.region(card.id)
			_check(session.place_item(item, place) and not session.place_item(item, place), "Invalid placement count.")
			_check(session.item_count(item) == 0 and session.is_placed(item, place), "Item not transferred.")
	_check(not session.place_item(&"apple", &"orchard"), "Food used as decor.")
	for card in _catalog:
		for i in GameSession.MAX_STARS:
			for j in 2:
				if session.memory_shards < GameSession.UPGRADE_COST:
					_play(session, &"twilight_sparkle")
			_check(session.upgrade(card.id), "Could not earn a star for " + card.id)
	for id in GameSession.BALL_GUESTS:
		_check(session.set_outfit(id, 11), "No outfit for " + id)
	_check(not session.set_outfit(&"rarity", 2) and not session.set_outfit(&"pinkie_pie", 12), "Unexpected outfit.")
	_check(not session.save_photo(3) and session.save_photo(2), "Wrong photo requirements.")
	session.set_outfit(&"pinkie_pie", 0)
	var known_trip := session.travel(&"crystal", [&"apple", &"cupcake"])
	_check(not known_trip.is_empty() and not known_trip.unlocked and known_trip.card.is_empty(), "Full atlas changed.")
	session = GameSession.new(_catalog, _slot)
	_check(session.owned_count() == _catalog.size() and session.basket_ribbon() == &"ribbon_hearts", "Progress not restored.")
	for entry: JointScene in GameSession.SCENES.entries:
		_check(session.can_view_scene(entry), "Earned stars failed to unlock " + entry.title)
	_check(session.outfits[&"pinkie_pie"] == 0 and session.photos.size() == 1, "Garments or photo lost.")
	_check(session.photos[0].pinkie_pie == 11 and session.photos[0].decor == 2, "Taking a new outfit changed the snapshot.")
	for item: StringName in WorldCatalog.ITEMS:
		var removed := false
		for region: StringName in WorldCatalog.MAPS.keys() + [&"basket"]:
			if session.is_placed(item, region):
				removed = session.remove_item(item, region)
				_check(not session.remove_item(item, region), "Removed an item twice.")
		_check(removed and session.item_count(item) == 1, "Lost decoration " + item)
	DirAccess.remove_absolute(_slot)


func _quantity(session: GameSession, item: StringName) -> int:
	match item:
		&"friendship": return session.friendship_shards
		&"memory": return session.memory_shards
		_: return session.item_count(item)


func _check_save_error() -> void:
	var session := GameSession.new(_catalog, _slot + "/missing/slot.json")
	_check(not session.open_envelope() and session.owned_count() == 0, "Save error changed the roster.")
	_check(session.friendship_shards == 780, "Save error spent funds.")
