extends GameModule

var _residents: Dictionary[StringName, Label] = {}


func _ready() -> void:
	for card in session.cards():
		var resident := Label.new()
		resident.text = "%s   ·   %s" % [card.place, card.display_name]
		resident.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		%Residents.add_child(resident)
		_residents[card.id] = resident
		resident.visible = session.level_of(card.id) > 0
	session.card_changed.connect(_on_card_changed)
	_refresh_empty()


func _on_card_changed(id: StringName) -> void:
	_residents[id].visible = session.level_of(id) > 0
	_refresh_empty()


func _refresh_empty() -> void:
	for resident in _residents.values():
		if resident.visible:
			%Welcome.hide()
			return
	%Welcome.show()
