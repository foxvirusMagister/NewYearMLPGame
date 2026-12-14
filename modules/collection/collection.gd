extends GameModule

const CARD := preload("res://modules/collection/card_row.tscn")
const FRIENDSHIP := preload("res://modules/collection/art/friendship.svg")
const MEMORY := preload("res://modules/collection/art/memory.svg")

enum Filter { ALL, FAVORITES, LOCKED }
enum Order { ALBUM, NAME, STARS }

var _filter := Filter.ALL
var _order := Order.ALBUM
var _tiles: Array[AlbumCard] = []


func _ready() -> void:
	for card in session.cards():
		var tile: AlbumCard = CARD.instantiate()
		tile.card = card
		tile.session = session
		tile.pressed.connect(_open.bind(card))
		%Cards.add_child(tile)
		_tiles.append(tile)
	%All.pressed.connect(_set_filter.bind(Filter.ALL))
	%Favorites.pressed.connect(_set_filter.bind(Filter.FAVORITES))
	%Locked.pressed.connect(_set_filter.bind(Filter.LOCKED))
	%SortMenu.add_radio_check_item("По альбому", Order.ALBUM)
	%SortMenu.add_radio_check_item("По имени", Order.NAME)
	%SortMenu.add_radio_check_item("По звёздам", Order.STARS)
	%SortMenu.id_pressed.connect(_set_order)
	%Sort.pressed.connect(_show_order)
	%Back.pressed.connect(_back)
	%Action.pressed.connect(_act)
	session.card_changed.connect(_refresh)
	_refresh()
	# The host knows which other screens survived registration after tree entry.
	_update_back.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		if %Detail.visible or has_other_modules:
			_back()
			get_viewport().set_input_as_handled()


func _update_back() -> void:
	%Back.visible = %Detail.visible or has_other_modules


func _set_filter(value: Filter) -> void:
	_filter = value
	%Library.scroll_vertical = 0
	_refresh()


func _show_order() -> void:
	for i in %SortMenu.item_count:
		%SortMenu.set_item_checked(i, i == _order)
	var rect := Rect2i(%Sort.get_screen_position(), %Sort.size)
	%SortMenu.position = Vector2i(rect.end.x - %SortMenu.size.x, rect.end.y)
	%SortMenu.popup()


func _set_order(value: int) -> void:
	_order = value as Order
	%Library.scroll_vertical = 0
	_refresh()


func _sort_tiles(a: AlbumCard, b: AlbumCard) -> bool:
	if _order == Order.STARS and session.level_of(a.card.id) != session.level_of(b.card.id):
		return session.level_of(a.card.id) > session.level_of(b.card.id)
	return a.card.display_name.naturalnocasecmp_to(b.card.display_name) < 0


func _refresh(_changed: StringName = &"") -> void:
	%FriendshipAmount.text = str(session.friendship_shards)
	%MemoryAmount.text = str(session.memory_shards)
	%Counter.text = "%d / %d" % [session.owned_count(), _tiles.size()]
	%Progress.max_value = maxi(_tiles.size(), 1)
	%Progress.value = session.owned_count()
	var shown := 0
	var ordered: Array[AlbumCard] = _tiles.duplicate()
	if _order != Order.ALBUM:
		ordered.sort_custom(_sort_tiles)
	for i in ordered.size():
		var tile := ordered[i]
		var id := tile.card.id
		match _filter:
			Filter.ALL:
				tile.show()
			Filter.LOCKED:
				tile.visible = session.level_of(id) == 0
			Filter.FAVORITES:
				tile.visible = session.is_favorite(id)
		if tile.get_index() != i:
			%Cards.move_child(tile, i)
		if tile.visible:
			shown += 1
	var filters := [%All, %Favorites, %Locked]
	for i in filters.size():
		filters[i].theme_type_variation = &"Selected" if i == _filter else &"Button"
	%Empty.visible = shown == 0 and not %Detail.visible
	%Empty.text = "Любимых карточек пока нет" if _filter == Filter.FAVORITES else "Карточек пока нет"
	if %Detail.visible:
		%Detail.refresh()
	_update_action()


func _first_locked() -> PonyCard:
	for tile in _tiles:
		if session.level_of(tile.card.id) == 0:
			return tile.card
	return null


func _open(card: PonyCard) -> void:
	%Detail.show_card(card, session)
	%Detail.show()
	%Library.hide()
	%Empty.hide()
	%Filters.hide()
	%Counter.hide()
	%Progress.hide()
	%Header.custom_minimum_size.y = 137
	%Title.text = "Карточка"
	_update_back()
	_update_action()
	%Back.grab_focus()


func _back() -> void:
	if not %Detail.visible:
		leave_requested.emit()
		return
	var last_card: PonyCard = %Detail.selected
	%Detail.hide()
	%Library.show()
	%Filters.show()
	%Counter.show()
	%Progress.show()
	%Header.custom_minimum_size.y = 206
	%Title.text = "Коллекция"
	_update_back()
	_refresh()
	for tile in _tiles:
		if tile.card == last_card and tile.visible:
			tile.grab_focus()
			break


func _update_action() -> void:
	var detail: bool = %Detail.visible
	var card: PonyCard = %Detail.selected if detail else _first_locked()
	var upgrading := detail and session.level_of(card.id) > 0
	%CostIcon.texture = MEMORY if upgrading else FRIENDSHIP
	%Cost.text = str(GameSession.UPGRADE_COST if upgrading else GameSession.INVITE_COST)
	%Caption.text = "Улучшить карточку" if upgrading else "Открыть конверт"
	%ActionIcon.visible = not upgrading
	var complete := card == null or (upgrading and session.level_of(card.id) >= mini(card.memories.size(), GameSession.MAX_STARS + 1))
	%Space.visible = not complete
	%CostIcon.visible = not complete
	%Cost.visible = not complete
	if complete:
		%Caption.text = "Все звёзды открыты" if detail else "Коллекция собрана"
		%ActionIcon.hide()
	if complete:
		%Action.disabled = true
	elif upgrading:
		%Action.disabled = not session.can_upgrade(card.id)
	else:
		%Action.disabled = not session.can_invite(card.id)
	%Action.tooltip_text = %Caption.text
	if %Action.disabled and not complete:
		%Action.tooltip_text = "Недостаточно осколков"


func _act() -> void:
	if %Detail.visible and session.level_of(%Detail.selected.id) > 0:
		session.upgrade(%Detail.selected.id)
		return
	var card: PonyCard = %Detail.selected if %Detail.visible else _first_locked()
	if card and session.invite(card.id):
		_open(card)
