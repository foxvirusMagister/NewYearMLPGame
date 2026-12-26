class_name GameSession
extends RefCounted
## One running game's progress. Screens read the same session and submit actions here.

signal card_changed(card_id: StringName)
signal region_unlocked
signal wallet_changed
signal bag_changed
signal world_changed
signal save_failed

const MAX_STARS := 4
const INVITE_COST := 50
const UPGRADE_COST := 4
const TRIP_FRIENDSHIP := 4
const TRIP_MEMORY := 1
const BALL_GUESTS := [&"pinkie_pie", &"rainbow_dash", &"fluttershy"]
const OUTFIT_COUNT := 12
const BALL_DECOR_COUNT := 3
# Four bars of waltz at 90 bpm, sampled at 30 poses per second.
const BALL_FRAMES := 240
const OPEN := -1
const ProgressStore := preload("res://core/progress_store.gd")
const WorldClock := preload("res://core/world_clock.gd")
const Birdhouses := preload("res://core/birdhouse_catalog.gd")
const Visits := preload("res://core/visits.gd")
const SCENES := preload("res://content/joint_scenes.tres")

var clock := WorldClock.new()
var _clock_checkpoint := 0.0
var friendship_shards := 780
var memory_shards := 86
var outfits: Dictionary[StringName, int] = {}
var photos: Array[Dictionary] = []

var _store: ProgressStore
var _last_save: Dictionary
var _visits := Visits.new()
var _round_number := 0
var _round_host: StringName
var _bag: Dictionary[StringName, int] = {}
var _placements: Dictionary[StringName, Array] = {}
var _birdhouse_sites: Dictionary[StringName, StringName] = {}
var _bird_postcard: Dictionary = {}
# Closed routes hold the number of unsuccessful trips, up to two.
var _routes: Dictionary[StringName, int] = {&"ponyville": OPEN}
var _trip_number := 0
var _pending: Dictionary = {}

var _catalog: Dictionary[StringName, PonyCard] = {}
var _levels: Dictionary[StringName, int] = {}
var _favorites: Dictionary[StringName, bool] = {}


func _init(cards: Array[PonyCard], save_path := "") -> void:
	for card in cards:
		if card == null or card.id.is_empty() or card.memories.is_empty():
			push_warning("Skipped a card with missing data.")
			continue
		if _catalog.has(card.id):
			push_warning("Skipped duplicate pony ID '%s'." % card.id)
			continue
		_catalog[card.id] = card
	_visits.changed.connect(world_changed.emit)
	if not save_path.is_empty():
		_store = ProgressStore.new(save_path)
		var data := _store.read()
		if not data.is_empty():
			_restore(data)
			clock.restore(data.get("world_hour"))
		_last_save = _snapshot()


func cards() -> Array[PonyCard]:
	return _catalog.values()


func card_available(id: StringName) -> bool:
	return _catalog.has(id) and is_unlocked(WorldCatalog.region(id))


func available_cards() -> Array[PonyCard]:
	return cards().filter(func(card: PonyCard) -> bool: return card_available(card.id))


func card_by_id(id: StringName) -> PonyCard:
	return _catalog.get(id)


func is_favorite(id: StringName) -> bool:
	return _favorites.has(id) and card_available(id)


func toggle_favorite(id: StringName) -> void:
	if level_of(id) == 0:
		return
	if is_favorite(id):
		_favorites.erase(id)
	else:
		_favorites[id] = true
	if _save():
		card_changed.emit(id)


func owned_count() -> int:
	var count := 0
	for id in _levels:
		if card_available(id):
			count += 1
	return count


func level_of(id: StringName) -> int:
	# Pre-exploration saves may have a leveled card on a road still hidden by clouds.
	return _levels.get(id, 0) if card_available(id) else 0


func scenes_for(id: StringName) -> Array[JointScene]:
	var result: Array[JointScene] = []
	for entry: JointScene in SCENES.entries:
		if id in entry.participants and entry.participants.all(card_available):
			result.append(entry)
	return result


func can_view_scene(entry: JointScene) -> bool:
	if not entry or entry not in SCENES.entries or entry.stars < 1 or entry.stars > MAX_STARS:
		return false
	for id in entry.participants:
		if level_of(id) < entry.stars + 1:
			return false
	return entry.participants.size() >= 2


func can_open_envelope() -> bool:
	return friendship_shards >= INVITE_COST and not _draw_pool().is_empty()


func _draw_pool() -> Array[PonyCard]:
	return available_cards().filter(func(card: PonyCard) -> bool: return not _levels.has(card.id))


func open_envelope() -> PonyCard:
	var pool := _draw_pool()
	if friendship_shards < INVITE_COST or pool.is_empty():
		return null
	var drawn: PonyCard = pool.pick_random()
	friendship_shards -= INVITE_COST
	_levels[drawn.id] = 1
	if not _save():
		return null
	card_changed.emit(drawn.id)
	wallet_changed.emit()
	world_changed.emit()
	return drawn


func can_upgrade(id: StringName) -> bool:
	var level := level_of(id)
	return level > 0 and level < mini(MAX_STARS + 1, _catalog[id].memories.size()) and memory_shards >= UPGRADE_COST


func upgrade(id: StringName) -> bool:
	if not can_upgrade(id):
		return false
	memory_shards -= UPGRADE_COST
	_levels[id] += 1
	if not _save():
		return false
	card_changed.emit(id)
	wallet_changed.emit()
	return true


func is_unlocked(region: StringName) -> bool:
	return _routes.get(region, 0) == OPEN


func attempts(region: StringName) -> int:
	return maxi(0, _routes.get(region, 0))


func open_regions() -> Array[StringName]:
	var result: Array[StringName] = []
	for region: StringName in WorldCatalog.MAPS:
		if is_unlocked(region):
			result.append(region)
	return result


func search_targets() -> Array[StringName]:
	# Continue a failed search, including separate progress on roads from older saves.
	var targets: Array[StringName] = []
	var best := 0
	for region: StringName in WorldCatalog.MAPS:
		if is_unlocked(region) or attempts(region) < best:
			continue
		if attempts(region) > best:
			best = attempts(region)
			targets.clear()
		targets.append(region)
	return targets


func can_enter(id: StringName) -> bool:
	if not _pending.is_empty() or not _round_host.is_empty():
		return false
	if id == &"table":
		return true
	return level_of(id) > 0 and not _visits.is_away(id)


func start_round(id: StringName) -> int:
	if not can_enter(id) or not WorldCatalog.REWARDS.has(id):
		return 0
	_round_number += 1
	_round_host = id
	if id != &"table":
		_visits.stay_home(id)
	return _round_number


func cancel_round(round_id: int) -> bool:
	if round_id != _round_number or _round_host.is_empty():
		return false
	_round_host = &""
	return true


func finish_round(round_id: int, pattern: int = 0) -> bool:
	if round_id != _round_number or _round_host.is_empty():
		return false
	var reward: Array = WorldCatalog.REWARDS[_round_host]
	var item: StringName = reward[0]
	var quantity: int = reward[1]
	if item == &"ribbon":
		item = WorldCatalog.ribbon_for(pattern)
		if item.is_empty():
			return false
	if item == &"birdhouse":
		item = Birdhouses.id_for(pattern)
		if item.is_empty():
			return false
	match item:
		&"friendship":
			friendship_shards += quantity
		&"memory":
			memory_shards += quantity
		_:
			_bag[item] = item_count(item) + quantity
	if not _save():
		return false
	if _round_host != &"table":
		_visits.stay_home(_round_host)
	_round_host = &""
	if item in [&"friendship", &"memory"]:
		wallet_changed.emit()
	else:
		bag_changed.emit()
	return true


func item_count(item: StringName) -> int:
	if item == &"ribbon":
		var total := 0
		for ribbon: StringName in WorldCatalog.RIBBONS:
			total += _bag.get(ribbon, 0)
		return total
	if item == &"birdhouse":
		var total := 0
		for design: StringName in _bag:
			if Birdhouses.is_design(design):
				total += _bag[design]
		return total
	return _bag.get(item, 0)


func birdhouse_designs() -> Array[StringName]:
	var result: Array[StringName] = []
	for item in Birdhouses.ids():
		if item_count(item) > 0:
			result.append(item)
	return result


func placed_birdhouse(region: StringName) -> StringName:
	for item: StringName in _placements.get(region, []):
		if Birdhouses.is_design(item):
			return item
	return &""


func birdhouse_site(region: StringName) -> StringName:
	return _birdhouse_sites.get(region, Birdhouses.default_site(region))


func place_birdhouse(item: StringName, region: StringName, site: StringName) -> bool:
	if not Birdhouses.is_design(item) or not is_unlocked(region) or not Birdhouses.sites(region).has(site):
		return false
	var previous := placed_birdhouse(region)
	if previous == item:
		if birdhouse_site(region) == site:
			return false
	else:
		if item_count(item) < 1:
			return false
		if not previous.is_empty():
			_return_to_bag(previous, region)
		_bag[item] -= 1
		if not _placements.has(region):
			_placements[region] = []
		_placements[region].append(item)
	_birdhouse_sites[region] = site
	return _save_placement()


func can_read_bird_story() -> bool:
	return level_of(&"apple_bloom") > 0 and not placed_birdhouse(&"school").is_empty()


func bird_postcard() -> Dictionary:
	return _bird_postcard.duplicate()


func can_view_bird_postcard() -> bool:
	return level_of(&"apple_bloom") > 0 and not _bird_postcard.is_empty()


func save_bird_postcard(snapshot: Dictionary = {}) -> bool:
	if not can_read_bird_story() or not _bird_postcard.is_empty():
		return false
	var design := placed_birdhouse(&"school")
	var site := birdhouse_site(&"school")
	var hour := clock.hour
	if not snapshot.is_empty():
		var shown_hour: Variant = snapshot.get("hour")
		if snapshot.get("design") != design or snapshot.get("site") != site or not (shown_hour is float or shown_hour is int) or not is_finite(float(shown_hour)):
			return false
		hour = fposmod(float(shown_hour), 24.0)
	_bird_postcard = {"design": design, "site": site, "hour": hour}
	if not _save():
		return false
	world_changed.emit()
	return true


func food_count() -> int:
	var total := 0
	for food: StringName in WorldCatalog.FOOD:
		total += item_count(food)
	return total


func placed_items(region: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(_placements.get(region, []))
	return result


func is_placed(item: StringName, region: StringName) -> bool:
	if item == &"ribbon":
		return region == &"basket" and not basket_ribbon().is_empty()
	if item == &"birdhouse":
		return not placed_birdhouse(region).is_empty()
	return item in _placements.get(region, [])


func basket_ribbon() -> StringName:
	for item: StringName in _placements.get(&"basket", []):
		if item in WorldCatalog.RIBBONS:
			return item
	return &""


func _valid_location(item: StringName, region: StringName) -> bool:
	if item in WorldCatalog.RIBBONS or item == &"bow":
		return region == &"basket"
	return is_unlocked(region) and (Birdhouses.is_design(item) or (item not in [&"ribbon", &"birdhouse"] and item in WorldCatalog.ITEMS))


func place_item(item: StringName, region: StringName) -> bool:
	# A generic placement must never guess between patterns or replace a tied ribbon.
	if item == &"ribbon":
		if is_placed(item, region) or item_count(item) != 1:
			return false
		for ribbon: StringName in WorldCatalog.RIBBONS:
			if item_count(ribbon):
				item = ribbon
				break
	if item == &"birdhouse":
		var designs := birdhouse_designs()
		if designs.size() != 1 or is_placed(item, region):
			return false
		item = designs[0]
	if Birdhouses.is_design(item):
		return place_birdhouse(item, region, birdhouse_site(region)) if not is_placed(item, region) else false
	if not _valid_location(item, region) or is_placed(item, region) or item_count(item) < 1:
		return false
	if item in WorldCatalog.RIBBONS:
		var previous := basket_ribbon()
		if not previous.is_empty():
			_return_to_bag(previous, region)
	_bag[item] -= 1
	if not _placements.has(region):
		_placements[region] = []
	_placements[region].append(item)
	return _save_placement()


func remove_item(item: StringName, region: StringName) -> bool:
	if not is_placed(item, region):
		return false
	if item == &"ribbon":
		item = basket_ribbon()
	elif item == &"birdhouse":
		item = placed_birdhouse(region)
	_return_to_bag(item, region)
	if Birdhouses.is_design(item):
		_birdhouse_sites.erase(region)
	return _save_placement()


func _return_to_bag(item: StringName, region: StringName) -> void:
	_placements[region].erase(item)
	_bag[item] = item_count(item) + 1


func _save_placement() -> bool:
	if not _save():
		return false
	bag_changed.emit()
	world_changed.emit()
	return true


func can_travel(region: StringName, food: Array) -> bool:
	if region not in WorldCatalog.MAPS or not _pending.is_empty() or not _round_host.is_empty():
		return false
	if food.size() != 2:
		return false
	for item in food:
		if item not in WorldCatalog.FOOD or item_count(item) < food.count(item):
			return false
	return true


func travel(region: StringName, food: Array) -> Dictionary:
	if not can_travel(region, food):
		return {}
	for item: StringName in food:
		_bag[item] -= 1
	friendship_shards += TRIP_FRIENDSHIP
	memory_shards += TRIP_MEMORY
	var unlocked := false
	var new_card := &""
	if not is_unlocked(region):
		if attempts(region) >= 2 or randi_range(0, 2) == 0:
			_routes[region] = OPEN
			unlocked = true
			var pool: Array[StringName] = []
			for id: StringName in WorldCatalog.HOSTS[region]:
				if _catalog.has(id) and level_of(id) == 0:
					pool.append(id)
			if not pool.is_empty():
				new_card = pool.pick_random()
				_levels[new_card] = 1
		else:
			_routes[region] = attempts(region) + 1
	_trip_number += 1
	_pending = {
		"id": _trip_number, "region": region, "unlocked": unlocked, "card": new_card,
		"friendship": TRIP_FRIENDSHIP, "memory": TRIP_MEMORY,
	}
	if not _save():
		return {}
	var result := pending_trip()
	if unlocked:
		region_unlocked.emit()
	if not new_card.is_empty():
		card_changed.emit(new_card)
	wallet_changed.emit()
	bag_changed.emit()
	world_changed.emit()
	return result


func pending_trip() -> Dictionary:
	return _pending.duplicate()


func acknowledge_trip(trip_id: int) -> bool:
	if _pending.is_empty() or _pending.id != trip_id:
		return false
	_pending.clear()
	if not _save():
		return false
	world_changed.emit()
	return true


func visit(region: StringName) -> Dictionary:
	return _visits.visit(region)


func tick_visits(delta: float) -> void:
	_visits.tick(delta, self)


func can_visit(guest: StringName, host: StringName) -> bool:
	var region := WorldCatalog.region(guest)
	return guest != host and guest != &"table" and host != &"table" and WorldCatalog.region(host) == region \
		and can_enter(guest) and can_enter(host) and _visits.visit(region).is_empty()


func visit_hosts(guest: StringName) -> Array[StringName]:
	var hosts: Array[StringName] = []
	for id: StringName in WorldCatalog.HOSTS.get(WorldCatalog.region(guest), []):
		if can_visit(guest, id):
			hosts.append(id)
	return hosts


func begin_visit(guest: StringName, host: StringName) -> bool:
	if not can_visit(guest, host):
		return false
	return _visits.begin(WorldCatalog.region(guest), guest, host)


func call_home(id: StringName) -> bool:
	return _visits.call_home(id)


func can_fit(id: StringName) -> bool:
	return id in BALL_GUESTS and level_of(id) > 0 and level_of(&"rarity") > 0


func dressed_count() -> int:
	var count := 0
	for id: StringName in BALL_GUESTS:
		if can_fit(id) and outfits.has(id):
			count += 1
	return count


func set_outfit(id: StringName, style: int) -> bool:
	if not can_fit(id) or style < 0 or style >= OUTFIT_COUNT:
		return false
	outfits[id] = style
	if not _save():
		return false
	world_changed.emit()
	return true


func can_hold_ball() -> bool:
	return dressed_count() == BALL_GUESTS.size()


func can_view_photos() -> bool:
	# Keep legacy photos in the save while a guest's district is still hidden.
	return not photos.is_empty() and BALL_GUESTS.all(func(id: StringName) -> bool: return level_of(id) > 0)


func save_photo(decor: int, frame := 0) -> bool:
	if not can_hold_ball() or decor < 0 or decor >= BALL_DECOR_COUNT or frame < 0 or frame >= BALL_FRAMES:
		return false
	var photo := outfits.duplicate()
	photo[&"decor"] = decor
	photo[&"frame"] = frame
	photos.append(photo)
	if not _save():
		return false
	world_changed.emit()
	return true


func advance_clock(delta: float) -> void:
	clock.advance(delta)
	_clock_checkpoint += delta
	if _clock_checkpoint >= 30.0:
		save_clock()


func save_clock() -> void:
	if _clock_checkpoint <= 0.0:
		return
	_clock_checkpoint = 0.0
	if _store:
		_save()


func _snapshot() -> Dictionary:
	return {
		"friendship": friendship_shards, "memory": memory_shards,
		"levels": _levels, "favorites": _favorites, "bag": _bag, "placements": _placements,
		"routes": _routes, "trip_number": _trip_number,
		"pending": _pending, "outfits": outfits, "photos": photos,
		"birdhouse_sites": _birdhouse_sites, "bird_postcard": _bird_postcard,
	}.duplicate(true)


func _save() -> bool:
	if not _store:
		return true
	var next := _snapshot()
	next["world_hour"] = clock.hour
	if not _store.write(next):
		_restore(_last_save)
		save_failed.emit()
		return false
	_last_save = next
	_clock_checkpoint = 0.0
	return true


static func _integer(value: Variant, fallback: int = 0) -> int:
	return int(value) if value is float or value is int else fallback


func _restore(data: Dictionary) -> void:
	_levels.clear()
	_favorites.clear()
	_bag.clear()
	_routes = {&"ponyville": OPEN}
	_placements.clear()
	_birdhouse_sites.clear()
	_bird_postcard.clear()
	outfits.clear()
	photos.clear()
	_pending.clear()
	friendship_shards = int(data.friendship)
	memory_shards = int(data.memory)
	_trip_number = int(data.trip_number)
	for id: StringName in _catalog:
		var level := _integer(data.levels.get(id))
		if level > 0:
			_levels[id] = mini(level, mini(MAX_STARS + 1, _catalog[id].memories.size()))
			if data.favorites.get(id) == true:
				_favorites[id] = true
	var decor := WorldCatalog.ITEMS.keys() + WorldCatalog.RIBBONS.keys() + Birdhouses.ids()
	decor.erase(&"ribbon")
	decor.erase(&"birdhouse")
	for item: StringName in WorldCatalog.FOOD.keys() + decor:
		var count := _integer(data.bag.get(item))
		if count > 0:
			_bag[item] = count
	for region: StringName in WorldCatalog.MAPS:
		if region != &"ponyville":
			_routes[region] = clampi(_integer(data.routes.get(region)), OPEN, 2)
	for region: StringName in WorldCatalog.MAPS.keys() + [&"basket"]:
		var stored: Variant = data.placements.get(region)
		if stored is Array:
			_placements[region] = []
			for item: StringName in decor:
				if item in WorldCatalog.RIBBONS and not basket_ribbon().is_empty():
					continue
				if Birdhouses.is_design(item) and not placed_birdhouse(region).is_empty():
					continue
				if item in stored and _valid_location(item, region):
					_placements[region].append(item)
	var sites: Variant = data.get("birdhouse_sites", {})
	if sites is Dictionary:
		for region: StringName in WorldCatalog.MAPS:
			var site: Variant = sites.get(region)
			if (site is String or site is StringName) and Birdhouses.sites(region).has(StringName(site)) and not placed_birdhouse(region).is_empty():
				_birdhouse_sites[region] = StringName(site)
	var postcard: Variant = data.get("bird_postcard", {})
	if postcard is Dictionary:
		var design: Variant = postcard.get("design")
		var site: Variant = postcard.get("site")
		var hour: Variant = postcard.get("hour")
		if (design is String or design is StringName) and Birdhouses.is_design(StringName(design)) and (site is String or site is StringName) and Birdhouses.SCHOOL_SITES.has(StringName(site)) and (hour is int or hour is float) and is_finite(float(hour)):
			_bird_postcard = {"design": StringName(design), "site": StringName(site), "hour": fposmod(float(hour), 24.0)}
	var trip: Dictionary = data.pending
	if _trip_number > 0 and _integer(trip.get("id")) == _trip_number and trip.get("region") in WorldCatalog.MAPS:
		var card := &""
		if trip.get("card") in _catalog and level_of(trip.card) > 0:
			card = trip.card
		_pending = {
			"id": _trip_number, "region": StringName(trip.region), "unlocked": trip.get("unlocked") == true,
			"card": card, "friendship": TRIP_FRIENDSHIP, "memory": TRIP_MEMORY,
		}
	for id: StringName in BALL_GUESTS:
		var style := _integer(data.outfits.get(id), -1)
		if _levels.has(id) and style >= 0 and style < OUTFIT_COUNT:
			outfits[id] = style
	for saved in data.photos:
		if not saved is Dictionary:
			continue
		var photo: Dictionary[StringName, int] = {}
		for key: StringName in BALL_GUESTS + [&"decor"]:
			var style := _integer(saved.get(key), -1)
			if style >= 0 and style < (BALL_DECOR_COUNT if key == &"decor" else OUTFIT_COUNT):
				photo[key] = style
		if photo.size() == BALL_GUESTS.size() + 1:
			photo[&"frame"] = clampi(_integer(saved.get("frame")), 0, BALL_FRAMES - 1)
			photos.append(photo)
