extends GameModule

const CARD_ROW := preload("res://modules/collection/card_row.tscn")


func _ready() -> void:
	for card in session.cards():
		var row := CARD_ROW.instantiate()
		row.card = card
		row.session = session
		%Cards.add_child(row)
	session.card_changed.connect(_refresh_balance)
	_refresh_balance()


func _refresh_balance(_id: StringName = &"") -> void:
	%Balance.text = "Friendship shards  %d     ·     Memory shards  %d" % [
		session.friendship_shards, session.memory_shards
	]
