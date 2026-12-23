extends GameModule

signal place_requested(id: StringName)
signal exploration_requested

const CARD := preload("res://modules/collection/card_row.tscn")
const FRIENDSHIP := preload("res://modules/collection/art/friendship.svg")
const MEMORY := preload("res://modules/collection/art/memory.svg")

enum Filter { ALL, FAVORITES, LOCKED }
enum Order { ALBUM, NAME, STARS }

var _filter := Filter.ALL
var _order := Order.ALBUM
var _tiles: Array[AlbumCard] = []
var _scene_source: Button
var _detail_scroll := 0
var _return_to_place := false
var _library_scroll_tween: Tween

@onready var _collection_title_x: float = %TitleFrame.position.x


func _ready() -> void:
	%Library.gui_input.connect(_on_library_gui_input)
	session.region_unlocked.connect(_build_library)
	%All.pressed.connect(_set_filter.bind(Filter.ALL))
	%Favorites.pressed.connect(_set_filter.bind(Filter.FAVORITES))
	%Locked.pressed.connect(_set_filter.bind(Filter.LOCKED))
	%ShowAll.pressed.connect(_show_all)
	%SortMenu.add_radio_check_item("По альбому", Order.ALBUM)
	%SortMenu.add_radio_check_item("По имени", Order.NAME)
	%SortMenu.add_radio_check_item("По звёздам", Order.STARS)
	%SortMenu.id_pressed.connect(_set_order)
	%Sort.pressed.connect(_show_order)
	%SortMenu.visibility_changed.connect(_update_system_back)
	%Detail.visibility_changed.connect(_update_system_back)
	%Envelope.visibility_changed.connect(_update_system_back)
	%Back.pressed.connect(_back)
	%Action.pressed.connect(_act)
	%Envelope.reveal.connect(_reveal_card)
	%Envelope.closed.connect(_finish_envelope)
	%Detail.scene_requested.connect(_view_scene)
	%Detail.place_requested.connect(_show_place)
	visibility_changed.connect(_restore_place)
	%Viewer.covered.connect(_swap_scene)
	%Viewer.closed.connect(_finish_scene)
	session.card_changed.connect(_refresh)
	session.wallet_changed.connect(_refresh)
	_build_library()
	# The host knows which other screens survived registration after tree entry.
	_update_back.call_deferred()
	_update_action.call_deferred()


func _build_library() -> void:
	for tile in _tiles:
		tile.free()
	_tiles.clear()
	for card in session.available_cards():
		var tile: AlbumCard = CARD.instantiate()
		tile.card = card
		tile.session = session
		tile.pressed.connect(_open.bind(card))
		%Cards.add_child(tile)
		_tiles.append(tile)
	if %Detail.visible:
		%Detail.rebuild_groups()
	_refresh()


func _on_library_gui_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed:
		return
	var wheel := 0.0
	if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		wheel = 1.0
	elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
		wheel = -1.0
	if is_zero_approx(wheel):
		return
	var library: ScrollContainer = %Library
	var bar := library.get_v_scroll_bar()
	var target := clampf(library.scroll_vertical + wheel * 96.0, 0.0, bar.max_value - bar.page)
	if _library_scroll_tween and _library_scroll_tween.is_running():
		_library_scroll_tween.kill()
	_library_scroll_tween = create_tween()
	_library_scroll_tween.tween_property(library, "scroll_vertical", int(target), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	library.accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		if %Envelope.visible or %Detail.visible or has_other_modules:
			_back()
			get_viewport().set_input_as_handled()


func _update_back() -> void:
	%Back.visible = %Detail.visible or has_other_modules
	%Back.accessibility_name = "К коллекции" if %Detail.visible else "Назад"


func _update_system_back() -> void:
	if %SortMenu.visible:
		system_back = %SortMenu.hide
	elif %Envelope.visible or %Detail.visible:
		system_back = _back
	else:
		system_back = Callable()


func _show_all() -> void:
	_set_filter(Filter.ALL)
	%All.grab_focus()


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
	var left := session.level_of(a.card.id)
	var right := session.level_of(b.card.id)
	# Sorting by a hidden name would give away which number belongs to whom.
	if left == 0 and right == 0:
		return a.number < b.number
	if left == 0 or right == 0 or (_order == Order.STARS and left != right):
		return left > right
	return a.card.display_name.naturalnocasecmp_to(b.card.display_name) < 0


func _refresh(_changed: StringName = &"") -> void:
	%FriendshipAmount.text = str(session.friendship_shards)
	%MemoryAmount.text = str(session.memory_shards)
	var total := session.cards().size()
	%Counter.text = "%d / %d" % [session.owned_count(), total]
	%Progress.max_value = maxi(total, 1)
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
		filters[i].set_pressed_no_signal(i == _filter)
	%Empty.visible = shown == 0 and not %Detail.visible
	if %Empty.visible:
		_update_empty()
	if %Detail.visible:
		%Detail.refresh()
	_update_action()


func _update_empty() -> void:
	%ShowAll.visible = not _tiles.is_empty()
	if session.cards().is_empty():
		%EmptyTitle.text = "В альбоме пока нет карточек"
		%EmptyHint.text = "Здесь появятся новые истории."
	elif _filter == Filter.FAVORITES and not _tiles.is_empty():
		%EmptyTitle.text = "Любимых пока нет"
		%EmptyHint.text = "Выбери знакомую пони и нажми\n«В любимые» под портретом."
	elif _tiles.size() < session.cards().size():
		%EmptyTitle.text = "Пора в путь!"
		%EmptyHint.text = "Новые карточки появятся, когда откроешь следующий район."
	else:
		%EmptyTitle.text = "Все карточки открыты!"
		%EmptyHint.text = "Теперь можно собирать звёзды и открывать совместные сценки."


func _open(card: PonyCard) -> void:
	if not session.card_available(card.id):
		return
	%Detail.show_card(card, session, place_requested.has_connections())
	%Detail.show()
	%Library.hide()
	%Empty.hide()
	%Filters.hide()
	%Counter.hide()
	%Progress.hide()
	%Header.custom_minimum_size.y = 137
	%TitleFrame.position.x = (%Header.size.x - %TitleFrame.size.x) / 2.0
	%Title.text = "Карточка"
	_update_back()
	_update_action()
	if not %Envelope.visible:
		%Back.grab_focus()


func _show_place() -> void:
	if not %Detail.is_visible_in_tree() or %Envelope.visible or %Viewer.visible:
		return
	var id: StringName = %Detail.selected.id
	if not place_requested.has_connections() or session.level_of(id) == 0 or not session.pending_trip().is_empty():
		return
	_detail_scroll = %Detail.scroll_vertical
	_return_to_place = true
	place_requested.emit(id)


func _restore_place() -> void:
	if _return_to_place and is_visible_in_tree():
		_return_to_place = false
		%Detail.restore_place(_detail_scroll)


func _back() -> void:
	if %Viewer.visible:
		%Viewer.cancel()
		return
	if %Envelope.visible:
		%Envelope.cancel()
		return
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
	%TitleFrame.position.x = _collection_title_x
	%Title.text = "Коллекция"
	_update_back()
	_refresh()
	for tile in _tiles:
		if tile.card == last_card and tile.visible:
			tile.grab_focus()
			return
	# A new card or a removed favorite may no longer fit the current filter.
	[%All, %Favorites, %Locked][_filter].grab_focus()


func _update_action() -> void:
	var detail: bool = %Detail.visible
	var show_cost := true
	%Action.disabled = false
	if detail:
		var card: PonyCard = %Detail.selected
		var level := session.level_of(card.id)
		if level == 0:
			%Caption.text = "К коллекции"
			show_cost = false
		elif level >= mini(card.memories.size(), GameSession.MAX_STARS + 1):
			%Caption.text = "Все звёзды открыты"
			%Action.disabled = true
			show_cost = false
		else:
			%Caption.text = "Улучшить карточку"
			%Action.disabled = not session.can_upgrade(card.id)
	else:
		show_cost = session.owned_count() < _tiles.size()
		%Caption.text = "Открыть конверт" if show_cost else "Коллекция собрана"
		if session.cards().is_empty():
			%Caption.text = "Нет карточек"
		%Action.disabled = not session.can_open_envelope()
		if _needs_road():
			%Caption.text = "Найти новый район"
			%Action.disabled = not exploration_requested.has_connections()
	%Space.visible = show_cost
	%CostIcon.visible = show_cost
	%Cost.visible = show_cost
	%ActionIcon.visible = not detail and show_cost
	%CostIcon.texture = MEMORY if detail else FRIENDSHIP
	%Cost.text = str(GameSession.UPGRADE_COST if detail else GameSession.INVITE_COST)
	%Action.tooltip_text = "Недостаточно осколков" if show_cost and %Action.disabled else %Caption.text
	%Action.accessibility_name = %Caption.text
	if show_cost:
		var currency := "осколка воспоминаний" if detail else "осколков дружбы"
		%Action.accessibility_name += " за %s %s" % [%Cost.text, currency]
		if %Action.disabled:
			%Action.accessibility_name += ". Недостаточно осколков"


func _needs_road() -> bool:
	return session.owned_count() == _tiles.size() and _tiles.size() < session.cards().size()


func _act() -> void:
	if %Envelope.visible or %Viewer.visible:
		return
	if %Detail.visible:
		if session.level_of(%Detail.selected.id) == 0:
			_back()
		else:
			session.upgrade(%Detail.selected.id)
		return
	if _needs_road():
		exploration_requested.emit()
	elif session.can_open_envelope():
		$Page.hide()
		%Envelope.present()


func _reveal_card() -> void:
	# Keep keyboard input off the detail page until the white overlay has faded.
	$Page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	$Page.show()
	var drawn := session.open_envelope()
	if drawn:
		_open(drawn)
	else:
		_refresh()


func _finish_envelope() -> void:
	$Page.show()
	$Page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if %Detail.visible:
		%Back.grab_focus()
	elif not %Action.disabled:
		%Action.grab_focus()


func _view_scene(entry: JointScene, source: Button) -> void:
	if %Envelope.visible or not %Detail.visible:
		return
	if %Viewer.present(session, %Detail.selected.id, entry):
		_scene_source = source
		_detail_scroll = %Detail.scroll_vertical
		$Page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED


func _swap_scene(opening: bool) -> void:
	$Page.visible = not opening
	if not opening:
		%Detail.set_deferred("scroll_vertical", _detail_scroll)


func _finish_scene() -> void:
	$Page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if is_instance_valid(_scene_source):
		_scene_source.grab_focus()
	%Detail.scroll_vertical = _detail_scroll
