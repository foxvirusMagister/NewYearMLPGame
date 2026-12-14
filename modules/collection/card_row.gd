extends PanelContainer

var card: PonyCard
var session: GameSession


func _ready() -> void:
	%Portrait.texture = card.portrait
	%Name.text = card.display_name
	%Action.pressed.connect(_on_action)
	# Spending the last shard can affect buttons on the other cards as well.
	session.card_changed.connect(_refresh)
	_refresh()


func _refresh(_id: StringName = &"") -> void:
	var level := session.level_of(card.id)
	if level == 0:
		%Memory.text = "Home in Ponyville  ·  %s" % card.place
		%Action.text = "Invite for %d friendship shard" % GameSession.INVITE_COST
		%Action.disabled = not session.can_invite(card.id)
	else:
		%Memory.text = "Memory %d of %d\n%s" % [level, card.memories.size(), card.memories[level - 1]]
		%Action.text = "Unlock memory for %d memory shard" % GameSession.UPGRADE_COST
		if level == card.memories.size():
			%Action.text = "All memories unlocked"
		%Action.disabled = not session.can_upgrade(card.id)


func _on_action() -> void:
	if session.level_of(card.id) == 0:
		session.invite(card.id)
	else:
		session.upgrade(card.id)
