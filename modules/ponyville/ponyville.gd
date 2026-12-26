extends GameModule

const Places := preload("places.gd")
const Activity := preload("activities/activity.gd")
const GAME := preload("activities/activity.tscn")
const HEADING := preload("activities/heading.tscn")
const Journey := preload("journey.gd")
const BirdStory := preload("birdhouses/story.gd")
const SpringBall := preload("ball/spring_ball.gd")

@onready var page: TownPage = %Page
@onready var map: Control = %Map
@onready var music := $Music
@onready var journey := Journey.new(self)
@onready var ball := SpringBall.new(self)
@onready var bird_story := BirdStory.new(self)

var region := &"ponyville"
var _residents: Dictionary[StringName, Button] = {}
var _note_id := &""
var _choosing := &""
var _host := &""
var _round_id := 0
var _activity: Control
var _origin: Control


func _ready() -> void:
	system_back = _back
	map.setup(session)
	map.selected.connect(_door)
	map.resident_selected.connect(resident)
	map.follow_changed.connect(_hint)
	%Watch.pressed.connect(_watch)
	%Atlas.pressed.connect(journey.atlas)
	%Travel.pressed.connect(journey.atlas.bind(true))
	%Roster.pressed.connect(_roster)
	%Bag.pressed.connect(journey.bag)
	%Table.pressed.connect(_door.bind(&"table"))
	%Photos.pressed.connect(ball.gallery.bind(show_map))
	%Postcard.pressed.connect(bird_story.open)
	%Sound.pressed.connect(_sound)
	%Time.toggled.connect(_toggle_time)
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


func _toggle_time(fast: bool) -> void:
	session.clock.fast = fast
	_update_time_button()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and %World.visible:
		_update_time_button()


func _update_time_button() -> void:
	var clock := session.clock
	var caption: String = clock.caption() + (" »" if clock.fast else "")
	var button: Button = %Time
	if button.text != caption:
		button.text = caption
	if button.button_pressed != clock.fast:
		button.set_pressed_no_signal(clock.fast)
	var hint := "Обычная скорость времени" if clock.fast else "Ускорить смену дня и ночи"
	if button.tooltip_text != hint:
		button.tooltip_text = hint
		button.accessibility_name = hint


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
	_hint()


func _hint() -> void:
	%Postcard.visible = session.can_view_bird_postcard() or (region == &"school" and session.can_read_bird_story())
	%Postcard.text = "Открытки" if session.can_view_bird_postcard() else "История"
	var visit := session.visit(region)
	%Watch.visible = not visit.is_empty()
	if not visit.is_empty():
		var guest := session.card_by_id(visit.guest).display_name
		var host := session.card_by_id(visit.host).display_name
		var action := "В гости → " + host
		if visit.state == &"visiting":
			action = "В гостях  ·  " + host
			if visit.guest == &"pinkie_pie" and visit.host == &"rarity":
				guest = "Пинки Пай и Рарити"
				action = "Выбирают бант для кексов"
			elif region == &"school":
				guest = "Рисуют меловое солнце"
				action = "Вместе дорисовывают лучики"
			elif region == &"orchard":
				guest = "Ловят яблоки вдвоём"
				action = "Еда в сумке не тратится"
		elif visit.state == &"returning":
			action = "Возвращается домой"
		%Welcome.text = guest + "\n" + action
		%Watch.text = "К гостю" if map.following else "Смотреть"
		return
	%Welcome.text = "Коснись домика или загляни за общий стол.\nДля поездки нужны две порции еды."
	if session.owned_count() == 0:
		%Welcome.text = "За общим столом можно собрать еду.\nНовые друзья ждут в конвертах альбома."
	elif region == &"ponyville" and session.level_of(&"rarity") and not session.can_view_photos():
		%Welcome.text = "В бутике Рарити готовятся к балу.\nГотово нарядов  ·  %d из 3" % session.dressed_count()
	elif region == &"school" and session.can_read_bird_story() and not session.can_view_bird_postcard():
		%Welcome.text = "У скворечника ждёт Эппл Блум.
Коснись кнопки «История»."
	elif WorldCatalog.HOSTS[region].filter(func(id): return session.level_of(id) > 0).size() >= 2:
		%Welcome.text = "Выбери друга в разделе «Жители»,\nчтобы сходить в гости к соседям."


func _watch() -> void:
	var visit := session.visit(region)
	if map.following and not visit.is_empty():
		resident(visit.guest)
	elif not visit.is_empty():
		map.focus_resident(visit.guest)


func _changed() -> void:
	_refresh()
	if _note_id != &"":
		resident(_note_id)
	elif _choosing != &"":
		_choose_host(_choosing)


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
	_choosing = &""
	page.open(title, back)


func show_map(area: StringName = &"") -> void:
	if area != &"" and session.is_unlocked(area):
		region = area
	_note_id = &""
	_choosing = &""
	page.hide()
	%World.show()
	%Area.text = WorldCatalog.MAPS[region]
	map.show_region(region)
	_update_time_button()
	_hint()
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
		if visit.state == &"returning":
			page.label("Возвращается домой", 18, true)
		else:
			page.label(_status(id) + "  ·  " + session.card_by_id(visit.host).display_name, 18, true)
			page.button("Позвать домой", session.call_home.bind(id), true)
		page.button("Показать на карте", _focus.bind(id, true))
	else:
		page.button("Войти", _door.bind(id), true)
		if visit.get("host") == id and visit.state != &"returning":
			page.label("Гость  ·  " + session.card_by_id(visit.guest).display_name)
			page.button("Посмотреть встречу", _focus.bind(visit.guest, true))
		elif not session.visit_hosts(id).is_empty():
			page.button("Сходить в гости", _choose_host.bind(id))
	page.button("Показать дом", _focus.bind(id, false))


func _choose_host(guest: StringName) -> void:
	var hosts := session.visit_hosts(guest)
	open_page("К кому в гости?", resident.bind(guest))
	_choosing = guest
	if hosts.is_empty():
		var visit := session.visit(WorldCatalog.region(guest))
		if not visit.is_empty():
			page.label("Соседи уже отправились на прогулку.")
			page.button("Смотреть прогулку", _focus.bind(visit.guest, true), true)
		return
	var card := session.card_by_id(guest)
	var actor := page.portrait(card)
	actor.custom_minimum_size.y = 175
	page.body.add_child(actor)
	page.label(card.display_name, 22, true)
	page.label("Выбери соседа, чтобы начать прогулку.\nЭто бесплатно. Гостя можно позвать домой в любой момент.")
	for id in hosts:
		page.button(session.card_by_id(id).display_name, _go_visit.bind(guest, id))


func _go_visit(guest: StringName, host: StringName) -> void:
	if _choosing != guest:
		return
	_choosing = &""
	if session.begin_visit(guest, host):
		_focus(guest, true)
	else:
		resident(guest)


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
		page.label("Не удалось сохранить награду.").name = "RewardError"
		page.button("Повторить сохранение", _retry_reward.bind(token), true).name = "RetryReward"
		return
	var prize: String = Places.PRIZES[_host]
	if _host == &"rarity":
		prize = "1 лента «%s»" % WorldCatalog.RIBBONS[WorldCatalog.ribbon_for(_activity.pattern)]
	elif _host == &"apple_bloom":
		var design := BirdhouseCatalog.id_for(_activity.pattern)
		prize = "%s · %s" % [BirdhouseCatalog.title(design), BirdhouseCatalog.subtitle(design)]
	_round_id = 0
	_activity.reward_saved()
	_activity.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_activity.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_activity.size_flags_vertical = Control.SIZE_FILL
	_activity = null
	page.body.get_child(-1).hide()
	page.label("Получено  ·  " + prize, 20, true)
	if _host == &"apple_bloom":
		page.button("Найти место в городке", _birdhouse_bag, true)
	page.button("Ещё раз", _play, _host != &"apple_bloom")
	page.button("На карту", _leave_house)


func _retry_reward(token: int) -> void:
	for node_name in ["RewardError", "RetryReward"]:
		var node := page.body.get_node_or_null(node_name)
		if node:
			page.body.remove_child(node)
			node.queue_free()
	_complete(token)


func _birdhouse_bag() -> void:
	_host = &""
	music.set_region(region)
	journey.bag(true)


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
