extends GameModule

const Places := preload("places.gd")
const Activity := preload("activities/activity.gd")
const GAME := preload("activities/activity.tscn")
const HEADING := preload("activities/heading.tscn")
const Journey := preload("journey.gd")
const SpringBall := preload("ball/spring_ball.gd")

@onready var page: TownPage = %Page
@onready var map: Control = %Map
@onready var music := $Music
@onready var journey := Journey.new(self)
@onready var ball := SpringBall.new(self)

var region := &"ponyville"
var _residents: Dictionary[StringName, Button] = {}
var _note_id := &""
var _host := &""
var _round_id := 0
var _activity: Control
var _origin: Control


func _ready() -> void:
	system_back = _back
	map.setup(session)
	map.selected.connect(_door)
	map.resident_selected.connect(resident)
	%Atlas.pressed.connect(journey.atlas)
	%Travel.pressed.connect(journey.atlas.bind(true))
	%Roster.pressed.connect(_roster)
	%Bag.pressed.connect(journey.bag)
	%Table.pressed.connect(_door.bind(&"table"))
	%Photos.pressed.connect(ball.gallery.bind(show_map))
	%Sound.pressed.connect(_sound)
	%Album.pressed.connect(leave_requested.emit)
	%Return.pressed.connect(_back)
	for card in session.cards():
		_residents[card.id] = page.button("", resident.bind(card.id), false, %Residents)
		_residents[card.id].custom_minimum_size.y = 76
	session.card_changed.connect(_refresh)
	session.world_changed.connect(_changed)
	visibility_changed.connect(_visibility)
	_refresh()
	show_map()
	_visibility.call_deferred()


func _visibility() -> void:
	music.active = is_visible_in_tree()
	%Album.visible = has_other_modules
	if is_visible_in_tree():
		if not session.pending_trip().is_empty():
			journey.result()
		elif %World.visible:
			%Atlas.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	if %Clouds.visible:
		return
	if page.visible:
		page.back.call()
	elif has_other_modules:
		leave_requested.emit()


func _refresh(_id: StringName = &"") -> void:
	%Photos.visible = session.can_view_photos()
	for id in _residents:
		_residents[id].visible = session.level_of(id) > 0
		if _residents[id].visible:
			var card := session.card_by_id(id)
			_residents[id].text = "%s · %s\n%s" % [card.display_name, _status(id), card.place]
	%Welcome.text = "Коснись домика или загляни за общий стол.\nДля поездки нужны две порции еды."
	if session.owned_count() == 0:
		%Welcome.text = "За общим столом можно собрать еду.\nНовые друзья ждут в конвертах альбома."
	elif session.level_of(&"rarity") and not session.can_view_photos():
		%Welcome.text = "В бутике Рарити готовятся к балу.\nГотово нарядов  ·  %d из 3" % session.dressed_count()


func _changed() -> void:
	_refresh()
	if _note_id != &"":
		resident(_note_id)


func _status(id: StringName) -> String:
	var area := WorldCatalog.region(id)
	var visit := session.visit(area)
	if visit.get("guest") == id:
		return {&"going": "Идёт в гости", &"visiting": "В гостях", &"returning": "Уже в пути"}[visit.state]
	return "Дома"


func open_page(title: String, back: Callable) -> void:
	if %World.visible:
		_origin = get_viewport().gui_get_focus_owner()
	%World.hide()
	_note_id = &""
	page.open(title, back)


func show_map(area: StringName = &"") -> void:
	if area != &"" and session.is_unlocked(area):
		region = area
	_note_id = &""
	page.hide()
	%World.show()
	%Area.text = WorldCatalog.MAPS[region]
	map.show_region(region)
	music.set_region(region)
	if not %Clouds.visible and is_instance_valid(_origin) and _origin.is_visible_in_tree():
		_origin.grab_focus()


func visit_region(area: StringName) -> void:
	if %Clouds.visible or not session.is_unlocked(area):
		return
	if area == region:
		show_map()
	else:
		_clouds(show_map.bind(area))


func _roster() -> void:
	open_page("Знакомые жители", show_map)
	journey.discoveries()
	if not session.owned_count():
		page.label("Открой первый конверт в альбоме или отправься на поиски новой дороги.")
		if has_other_modules:
			page.button("К альбому", _album, true)
	else:
		%Residents.show()
		page.body.move_child(%Residents, -1)


func _album() -> void:
	show_map()
	leave_requested.emit()


func resident(id: StringName) -> void:
	if session.level_of(id) == 0:
		return
	var card := session.card_by_id(id)
	var area := WorldCatalog.region(id)
	open_page(card.display_name, show_map)
	_note_id = id
	var actor := page.portrait(card)
	actor.custom_minimum_size.y = 268
	page.body.add_child(actor)
	page.label(card.place, 23, true)
	page.label(WorldCatalog.MAPS[area])
	var visit := session.visit(area)
	if visit.get("guest") == id:
		page.label(_status(id) + "  ·  " + session.card_by_id(visit.host).display_name, 18, true)
		if visit.state != &"returning":
			page.button("Позвать домой", session.call_home.bind(id), true)
		page.button("Показать на карте", _focus.bind(id, true))
	else:
		page.button("Войти", _door.bind(id), true)
	page.button("Показать дом", _focus.bind(id, false))


func _focus(id: StringName, guest: bool) -> void:
	show_map(WorldCatalog.region(id))
	if guest:
		map.focus_resident(id)
	else:
		map.focus_home(id)


func _door(id: StringName) -> void:
	if %Clouds.visible or _round_id or not session.pending_trip().is_empty():
		return
	if id != &"table" and session.level_of(id) == 0:
		open_page("Тихий домик", show_map)
		page.picture(&"basket", 168)
		page.label("Здесь ещё предстоит познакомиться.", 20, true)
		page.label("В конвертах встречаются жители открытых районов.")
		if has_other_modules:
			page.button("К альбому", _album, true)
		page.button("На карту", show_map)
		return
	_note_id = &""
	_round_id = session.start_round(id)
	if not _round_id:
		resident(id)
		return
	_host = id
	var area := WorldCatalog.region(id)
	if area != region:
		show_map(area)
	_clouds(_greet)


func _clouds(swap: Callable) -> void:
	%World.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	%Clouds.play(swap, _clear_clouds)


func _clear_clouds() -> void:
	%World.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if page.visible:
		%Return.grab_focus()
	elif is_instance_valid(_origin) and _origin.is_visible_in_tree():
		_origin.grab_focus()
	else:
		%Roster.grab_focus()


func _place() -> String:
	return "Общий стол" if _host == &"table" else session.card_by_id(_host).place


func _greet() -> void:
	open_page(_place(), _leave_house)
	music.host = _host
	page.label(Places.TITLES[_host], 25, true)
	if _host == &"table":
		journey.basket(226)
	else:
		var card := session.card_by_id(_host)
		var stage := TextureRect.new()
		stage.texture = preload("window.svg")
		stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stage.custom_minimum_size.y = 312
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.body.add_child(stage)
		var actor := page.portrait(card)
		stage.add_child(actor)
		actor.size = Vector2(286, 248)
		actor.position = Vector2(55, 39)
		actor.pivot_offset = Vector2(143, 248)
		var pose := actor.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		for x in [61, 49, 55]:
			pose.tween_property(actor, "position:x", x, 1.4)
			pose.parallel().tween_property(actor, "scale:y", 1.02 if x == 49 else 1.0, 1.4)
		page.label(card.display_name, 20, true)
	page.label(Places.GREETINGS[_host], 19)
	page.label(Activity.goal(_host))
	var item: StringName = WorldCatalog.REWARDS[_host][0]
	var prize := page.icon_button(item, "Награда  ·  " + Places.PRIZES[_host], Callable())
	prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prize.focus_mode = Control.FOCUS_NONE
	var caption: String = {&"pinkie_pie": "Украсить кексы", &"table": "Покатить булочку", &"maud_pie": "Коснуться камня"}.get(_host, "Начать занятие")
	page.button(caption, _play, true)
	if _host == &"rarity":
		page.button("Весенний бал", ball.order)


func _play() -> void:
	if %Clouds.visible or is_instance_valid(_activity):
		return
	if not _round_id:
		_round_id = session.start_round(_host)
		if not _round_id:
			_leave_house()
			return
	open_page(_place(), _leave_house)
	if _host == &"table":
		page.label(Places.TITLES[_host], 22, true)
	else:
		var heading := HEADING.instantiate()
		var card := session.card_by_id(_host)
		heading.get_node("Caption/Host").text = card.display_name
		heading.get_node("Caption/Title").text = Places.TITLES[_host]
		AlbumCard.set_portrait(heading.get_node("Portrait"), card, false)
		heading.get_node("Portrait").material.set_shader_parameter("thumbnail", true)
		page.body.add_child(heading)
	_activity = GAME.instantiate()
	_activity.setup(_host)
	_activity.note.connect(music.note)
	_activity.completed.connect(_complete.bind(_round_id), CONNECT_ONE_SHOT)
	page.body.add_child(_activity)
	page.button("На карту", _leave_house)


func _complete(token: int) -> void:
	if token != _round_id or not is_instance_valid(_activity):
		return
	if not session.finish_round(token, _activity.pattern):
		page.label("Не удалось сохранить награду.")
		return
	var prize: String = Places.PRIZES[_host]
	if _host == &"rarity":
		prize = "1 лента «%s»" % WorldCatalog.RIBBONS[WorldCatalog.ribbon_for(_activity.pattern)]
	_round_id = 0
	_activity.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_activity.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_activity.size_flags_vertical = Control.SIZE_FILL
	_activity = null
	page.body.get_child(-1).hide()
	page.label("Получено  ·  " + prize, 20, true)
	page.button("Ещё раз", _play, true)
	page.button("На карту", _leave_house)


func _leave_house() -> void:
	if %Clouds.visible:
		return
	session.cancel_round(_round_id)
	_round_id = 0
	_activity = null
	_host = &""
	_clouds(show_map)


func _sound() -> void:
	open_page("Звук", show_map)
	for key in ["music", "sounds"]:
		page.label("Музыка" if key == "music" else "Звуки действий", 21, true)
		var slider := HSlider.new()
		slider.custom_minimum_size.y = 52
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = music.get(key)
		slider.value_changed.connect(_volume.bind(key))
		page.body.add_child(slider)
	page.button("Готово", show_map, true)


func _volume(value: float, key: String) -> void:
	music.set(key, value)
	if key == "sounds":
		music.note(72)
