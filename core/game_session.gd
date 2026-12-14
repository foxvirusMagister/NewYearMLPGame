class_name GameSession
extends RefCounted
## One running game's progress. Screens read the same session and submit actions here.

signal card_changed(card_id: StringName)

const INVITE_COST := 1
const UPGRADE_COST := 1

var friendship_shards := 2
var memory_shards := 2

var _catalog: Dictionary[StringName, PonyCard] = {}
var _levels: Dictionary[StringName, int] = {}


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


func level_of(id: StringName) -> int:
	return _levels.get(id, 0)


func can_invite(id: StringName) -> bool:
	return _catalog.has(id) and level_of(id) == 0 and friendship_shards >= INVITE_COST


func invite(id: StringName) -> bool:
	if not can_invite(id):
		return false
	friendship_shards -= INVITE_COST
	_levels[id] = 1
	card_changed.emit(id)
	return true


func can_upgrade(id: StringName) -> bool:
	var level := level_of(id)
	return level > 0 and level < _catalog[id].memories.size() and memory_shards >= UPGRADE_COST


func upgrade(id: StringName) -> bool:
	if not can_upgrade(id):
		return false
	memory_shards -= UPGRADE_COST
	_levels[id] += 1
	# Listeners may read the wallet and roster as soon as the signal fires.
	card_changed.emit(id)
	return true
