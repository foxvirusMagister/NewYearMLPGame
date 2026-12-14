extends ScrollContainer

const CARD := preload("res://modules/collection/card_row.tscn")

var selected: PonyCard
var session: GameSession
var preview: AlbumCard


func _ready() -> void:
	%FavoriteButton.pressed.connect(func(): session.toggle_favorite(selected.id))


func show_card(card: PonyCard, game: GameSession) -> void:
	selected = card
	session = game
	if preview:
		preview.free()
	preview = CARD.instantiate()
	preview.custom_minimum_size = Vector2(295, 537)
	preview.card = selected
	preview.session = session
	preview.focus_mode = Control.FOCUS_NONE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Preview.add_child(preview)
	scroll_vertical = 0
	refresh()


func refresh() -> void:
	var level := session.level_of(selected.id)
	%FavoriteButton.visible = level > 0
	%FavoriteButton.text = "♥  В любимых" if session.is_favorite(selected.id) else "♡  В любимые"
	%Personality.text = "Характер\n" + selected.character if level else "Откройте карточку, чтобы познакомиться с пони."
	# Only copy revealed chapters into the UI, including on the enlarged card.
	var chapters := PackedStringArray()
	for i in mini(level, selected.memories.size()):
		chapters.append(selected.memories[i])
	%History.text = "\n\n".join(chapters) if level else "История пока скрыта."
	for child in %Partners.get_children():
		child.free()
	for id in selected.partners:
		var partner := session.card_by_id(id)
		if partner == null:
			continue
		var cell := VBoxContainer.new()
		cell.custom_minimum_size.x = 110
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(105, 78)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var undiscovered := session.level_of(id) == 0
		AlbumCard.set_portrait(portrait, partner, undiscovered)
		cell.add_child(portrait)
		var caption := Label.new()
		caption.text = "Не открыта" if undiscovered else partner.display_name
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.add_theme_font_size_override("font_size", 14)
		cell.add_child(caption)
		%Partners.add_child(cell)
