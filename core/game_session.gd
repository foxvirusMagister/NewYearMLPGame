class_name GameSession
extends RefCounted
## One running game's progress. Screens read the same session and submit actions here.

signal card_changed(card_id: StringName)

const MAX_STARS := 4
const INVITE_COST := 50
const UPGRADE_COST := 4

var friendship_shards := 240
var memory_shards := 86

var _catalog: Dictionary[StringName, PonyCard] = {}
var _levels: Dictionary[StringName, int] = {}
var _favorites: Dictionary[StringName, bool] = {}


func _init(cards: Array[PonyCard]) -> void:
	for card in cards:
		if card == null or card.id.is_empty() or card.memories.is_empty():
			push_warning("Skipped a card with missing data.")
			continue
		if _catalog.has(card.id):
			push_warning("Skipped duplicate pony ID '%s'." % card.id)
			continue
		_catalog[card.id] = card


func cards() -> Array[PonyCard]:
	return _catalog.values()


func card_by_id(id: StringName) -> PonyCard:
	return _catalog.get(id)


func is_favorite(id: StringName) -> bool:
	return _favorites.has(id)


func toggle_favorite(id: StringName) -> void:
	if level_of(id) == 0:
		return
	if is_favorite(id):
		_favorites.erase(id)
	else:
		_favorites[id] = true
	card_changed.emit(id)


func owned_count() -> int:
	return _levels.size()


func level_of(id: StringName) -> int:
	return _levels.get(id, 0)


func can_open_envelope() -> bool:
	return friendship_shards >= INVITE_COST and owned_count() < _catalog.size()


func open_envelope() -> PonyCard:
	if not can_open_envelope():
		return null
	# Draw from the full undiscovered roster, independently of the visible filter or sort.
	var pool: Array[PonyCard] = []
	for card: PonyCard in _catalog.values():
		if level_of(card.id) == 0:
			pool.append(card)
	var drawn: PonyCard = pool.pick_random()
	friendship_shards -= INVITE_COST
	_levels[drawn.id] = 1
	card_changed.emit(drawn.id)
	return drawn


func can_upgrade(id: StringName) -> bool:
	var level := level_of(id)
	return level > 0 and level < mini(MAX_STARS + 1, _catalog[id].memories.size()) and memory_shards >= UPGRADE_COST


func upgrade(id: StringName) -> bool:
	if not can_upgrade(id):
		return false
	memory_shards -= UPGRADE_COST
	_levels[id] += 1
	# Listeners may read the wallet and roster as soon as the signal fires.
	card_changed.emit(id)
	return true
