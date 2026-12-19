extends ScrollContainer

signal scene_requested(entry: JointScene, source: Button)
signal place_requested

const CARD := preload("res://modules/collection/card_row.tscn")
const SCENE_GROUP := preload("res://modules/collection/scenes/scene_group.tscn")

var selected: PonyCard
var session: GameSession
var preview: AlbumCard
var _scroll_tween: Tween
var _has_town := false


func _ready() -> void:
	gui_input.connect(_on_gui_input)
	%FavoriteButton.pressed.connect(func(): session.toggle_favorite(selected.id))
	%Route.pressed.connect(place_requested.emit)


func _on_gui_input(event: InputEvent) -> void:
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
	var bar := get_v_scroll_bar()
	var target := clampf(scroll_vertical + wheel * 96.0, 0.0, bar.max_value - bar.page)
	if _scroll_tween and _scroll_tween.is_running():
		_scroll_tween.kill()
	_scroll_tween = create_tween()
	_scroll_tween.tween_property(self, "scroll_vertical", int(target), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	accept_event()


func show_card(card: PonyCard, game: GameSession, has_town: bool) -> void:
	selected = card
	session = game
	_has_town = has_town
	if preview:
		preview.free()
	preview = CARD.instantiate()
	preview.custom_minimum_size = Vector2(295, 537)
	preview.card = selected
	preview.session = session
	preview.focus_mode = Control.FOCUS_NONE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Preview.add_child(preview)
	_build_groups()
	scroll_vertical = 0
	refresh()


func _build_groups() -> void:
	for child in %Partners.get_children():
		child.free()
	var groups := {}
	for entry in session.scenes_for(selected.id):
		var partners := entry.participants.duplicate()
		partners.erase(selected.id)
		partners.sort()
		if not groups.has(partners):
			var group := SCENE_GROUP.instantiate()
			%Partners.add_child(group)
			group.setup(partners)
			group.requested.connect(scene_requested.emit)
			groups[partners] = group
		groups[partners].add_scene(entry)
	# Keep the half-width pairs together before the full-width groups.
	for partners: Array in groups:
		if partners.size() > 1:
			%Partners.move_child(groups[partners], -1)
	%Scenes.visible = not groups.is_empty()


func refresh() -> void:
	var level := session.level_of(selected.id)
	%FavoriteButton.visible = level > 0
	%FavoriteButton.text = "♥  В любимых" if session.is_favorite(selected.id) else "♡  В любимые"
	%FavoriteButton.accessibility_name = "Убрать из любимых" if session.is_favorite(selected.id) else "В любимые"
	_refresh_place()
	%Personality.text = " ".join(selected.character.slice(0, level)) if level else "Эта пони может встретиться в случайном конверте."
	%History.text = "\n\n".join(selected.memories.slice(0, level)) if level else "История пока скрыта."
	var unlocked := 0
	for group in %Partners.get_children():
		if group.refresh(session):
			%Partners.move_child(group, unlocked)
			unlocked += 1


func _refresh_place() -> void:
	var area := WorldCatalog.region(selected.id)
	%Place.visible = _has_town and session.level_of(selected.id) > 0 and not area.is_empty()
	if not %Place.visible:
		%PlaceName.text = ""
		%District.text = ""
		%Route.text = ""
		%Route.accessibility_name = ""
		return
	%PlaceName.text = selected.place
	%District.text = WorldCatalog.MAPS[area]
	%Route.text = "Показать дом" if session.is_unlocked(area) else "Найти дорогу"
	%Route.accessibility_name = "%s · %s · %s" % [%Route.text, selected.place, %District.text]


func restore_place(scroll: int) -> void:
	_refresh_place()
	%Route.grab_focus()
	scroll_vertical = scroll
