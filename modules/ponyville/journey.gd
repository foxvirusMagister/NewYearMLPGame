extends RefCounted
## The basket is a draft until the explicit departure. Only GameSession spends food.

const BirdhouseArt := preload("birdhouses/birdhouse_view.gd")
const MAP := preload("map/map.tscn")
const BASKET := preload("basket.tscn")
const RIBBON_CHOICE := preload("ribbon_choice.tscn")
const DISCOVERIES := preload("discoveries.tscn")
const UNKNOWN := "Новая дорога"
const ROAD_STOPS := ["У облаков", "На привале", "В облаках мелькнул солнечный зайчик.", "Из травы вспорхнули бабочки."]
const STOPS := {
	&"ponyville": ["У фонтана", "Под часами", "В фонтане отражаются облака.", "Часы отбили четверть. Пора в дорогу!"],
	&"orchard": ["У яблони", "На мостике", "В траве видны крохотные следы.", "Ветка качнулась над тихим ручьём."],
	&"school": ["Во дворе", "У качелей", "Мелом на земле нарисовано солнце.", "На сиденье остался бумажный змей."],
	&"forest": ["У ручья", "На поляне", "Светлячки зажглись над водой.", "От ветра зазвенели колокольчики."],
	&"clouds": ["На облаке", "У флажка", "На облаке осталась вмятинка от копыта.", "Ветер вдруг переменил направление."],
	&"hope": ["На станции", "У витрины", "Последний вагон скрылся за поворотом.", "В стекле промелькнули все цвета радуги."],
	&"crystal": ["Под аркой", "На льду", "В снежной арке слышится тихое эхо.", "В глубине льда сверкает звёздная пыль."],
}
const MARKS := {
	&"ponyville": &"cupcake", &"orchard": &"apple", &"school": &"kite", &"forest": &"tea",
	&"clouds": &"flags", &"hope": &"bouquet", &"crystal": &"lantern",
}

var town: GameModule
var page: TownPage
var session: GameSession
var _target: StringName
var _food: Array[StringName] = []
var _from_trip := false
var _exploring := false


func _init(screen: GameModule) -> void:
	town = screen
	page = town.get_node("%Page")
	session = town.session


func basket(height: float, preview := &"") -> void:
	var holder := BASKET.instantiate()
	holder.custom_minimum_size.y = height
	holder.get_node("Weave/Bow").visible = preview == &"bow" or session.is_placed(&"bow", &"basket")
	holder.get_node("Weave/Ribbon").pattern = preview if preview in WorldCatalog.RIBBONS else session.basket_ribbon()
	page.body.add_child(holder)


func bag(things := false, focus_ribbon := &"") -> void:
	town.open_page("Сумка", town.show_map)
	page.label("Дружба  ·  %d      Воспоминания  ·  %d" % [session.friendship_shards, session.memory_shards], 17, true)
	var tabs := page.row()
	page.button("Еда", bag, not things, tabs)
	page.button("Вещи", bag.bind(true), things, tabs)
	basket(120)
	var catalog := WorldCatalog.ITEMS if things else WorldCatalog.FOOD
	var empty := true
	for item: StringName in catalog:
		var count := session.item_count(item)
		var placed := session.is_placed(item, _location(item))
		if count == 0 and not placed:
			continue
		empty = false
		if item == &"ribbon":
			_ribbon_choices(focus_ribbon)
			continue
		if item == &"birdhouse":
			_birdhouse_choices()
			continue
		var suffix := "  ·  На месте" if placed else ""
		page.icon_button(item, "%s  × %d%s" % [catalog[item], count, suffix], _inspect.bind(item))
	if empty:
		page.label("Украшения можно сделать в домиках друзей." if things else "Еды пока нет. За общим столом можно получить булочку даже с пустым альбомом.")
	elif things and (session.item_count(&"ribbon") or not session.basket_ribbon().is_empty()):
		page.label("Коснись ленты, чтобы примерить её.")
	elif things:
		page.label("Украшения района можно снять на его карте через сумку.")
	if not things:
		page.label("Порций в сумке  ·  %d" % session.food_count(), 19, true)
		page.button("К столу на площади", town._door.bind(&"table"), session.food_count() < 2)
		page.button("В путь", atlas.bind(true), session.food_count() >= 2)


func _location(item: StringName) -> StringName:
	return &"basket" if item in [&"ribbon", &"bow"] else town.region


func _ribbon_choices(focus: StringName, fitting := false) -> void:
	var current := session.basket_ribbon()
	for ribbon: StringName in WorldCatalog.RIBBONS:
		var count := session.item_count(ribbon)
		var tied := ribbon == current
		if not count and not tied:
			continue
		var choice := RIBBON_CHOICE.instantiate() as Button
		choice.get_node("Ribbon").pattern = ribbon
		choice.text = "Лента «%s»" % WorldCatalog.RIBBONS[ribbon]
		if tied:
			choice.text += "\nНа корзинке"
			if count:
				choice.text += "  ·  В сумке %d" % count
		else:
			choice.text += "  × %d" % count
		choice.accessibility_name = choice.text
		if fitting:
			choice.toggle_mode = true
			choice.set_pressed_no_signal(ribbon == focus)
		choice.pressed.connect(_try_ribbon.bind(ribbon))
		page.body.add_child(choice)
		if ribbon == focus:
			choice.grab_focus()


func _try_ribbon(ribbon: StringName) -> void:
	town.open_page(WorldCatalog.ITEMS[&"ribbon"], bag.bind(true, ribbon))
	basket(260, ribbon)
	var tied := session.basket_ribbon()
	var remove := tied == ribbon
	var caption := "На корзинке" if remove else "Примерка"
	page.label("%s  ·  %s" % [caption, WorldCatalog.RIBBONS[ribbon]], 22, true)
	_source(&"ribbon")
	_ribbon_choices(ribbon, true)
	var action: String
	var hint: Label
	if remove:
		action = "Снять ленту"
		hint = page.label("Лента вернётся в сумку.")
	elif not tied.is_empty():
		action = "Заменить ленту"
		hint = page.label("Лента «%s» вернётся в сумку." % WorldCatalog.RIBBONS[tied])
	else:
		action = "Повязать ленту"
		hint = page.label("Лента украсит дорожную корзинку.")
	page.button(action, _place.bind(ribbon, &"basket", remove, hint), true)


func _birdhouse_picture(item: StringName, height: float, parent: Control = null) -> Control:
	var design := BirdhouseCatalog.design(item)
	var art := BirdhouseArt.new()
	art.configure(design.x, design.y, design.z)
	art.custom_minimum_size = Vector2(0, height)
	(parent if parent else page.body).add_child(art)
	return art


func _birdhouse_choices() -> void:
	var installed := session.placed_birdhouse(town.region)
	var designs := session.birdhouse_designs()
	if not installed.is_empty() and installed not in designs:
		designs.append(installed)
	for item in designs:
		var count := session.item_count(item)
		var status := "На месте" if item == installed else "В сумке × %d" % count
		if item == installed and count > 0:
			status += " · В сумке %d" % count
		var text := "%s\n%s\n%s" % [BirdhouseCatalog.title(item), BirdhouseCatalog.subtitle(item), status]
		var button := page.button(text, _inspect_birdhouse.bind(item))
		button.custom_minimum_size.y = 95
		button.add_theme_font_size_override("font_size", 15)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var style := button.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_left = 103
			button.add_theme_stylebox_override(state, style)
		button.accessibility_name = text
		var art := _birdhouse_picture(item, 76, button)
		art.position = Vector2(8, 8)
		art.size = Vector2(87, 79)


func _inspect_birdhouse(item: StringName) -> void:
	if not BirdhouseCatalog.is_design(item):
		return
	var location: StringName = town.region
	var current := session.placed_birdhouse(location)
	var placed := current == item
	town.open_page("Скворечник", bag.bind(true))
	_birdhouse_picture(item, 264)
	page.label(BirdhouseCatalog.title(item), 24, true)
	page.label(BirdhouseCatalog.subtitle(item), 18)
	page.label("В сумке · %d" % session.item_count(item), 19, true)
	_source(&"birdhouse")
	page.label(WorldCatalog.MAPS[location], 19, true)
	if placed:
		page.label("Стоит %s." % BirdhouseCatalog.sites(location)[session.birdhouse_site(location)].to_lower())
		if BirdhouseCatalog.sites(location).size() > 1:
			page.button("Переставить скворечник", _preview_birdhouse.bind(item), true)
		var hint := page.label("Домик можно снять бесплатно.")
		page.button("Снять скворечник", _place.bind(item, location, true, hint))
	else:
		var action := "Поставить скворечник" if current.is_empty() else "Заменить скворечник"
		page.button(action, _preview_birdhouse.bind(item), true).disabled = session.item_count(item) < 1


func _preview_birdhouse(item: StringName) -> void:
	var location: StringName = town.region
	var current := session.placed_birdhouse(location)
	if current != item and session.item_count(item) < 1:
		return
	town.open_page("Место для скворечника", _inspect_birdhouse.bind(item))
	page.label("Примерь домик на карте", 21, true)
	var preview := MAP.instantiate()
	preview.custom_minimum_size.y = 510
	preview.simulate_world = false
	preview.preview_birdhouse(item, session.birdhouse_site(location))
	page.body.add_child(preview)
	preview.setup(session, location)
	var caption := page.label("", 19, true)
	var choices := page.row()
	var buttons: Dictionary[StringName, Button] = {}
	var names := {&"tree": "Дерево", &"garden": "Клумба", &"fence": "Ограда", &"path": "Дорожка"}
	var action := page.button("Подтвердить место", Callable(), true)
	var hint := page.label("Предыдущий домик вернётся в сумку." if not current.is_empty() and current != item else "Примерка и размещение бесплатны.")
	var select_site := func(site: StringName):
		preview.preview_birdhouse(item, site)
		caption.text = BirdhouseCatalog.sites(location)[site]
		for key in buttons:
			buttons[key].set_pressed_no_signal(key == site)
		action.disabled = current == item and site == session.birdhouse_site(location)
	for site: StringName in BirdhouseCatalog.sites(location):
		var button := page.button(names[site], select_site.bind(site), false, choices)
		button.toggle_mode = true
		buttons[site] = button
	preview.site_selected.connect(select_site)
	select_site.call(session.birdhouse_site(location))
	action.pressed.connect(func():
		if session.place_birdhouse(item, location, preview._preview_site):
			town.show_map()
		else:
			hint.text = "Не удалось сохранить. Попробуй ещё раз."
	)


func _inspect(item: StringName) -> void:
	var things := item in WorldCatalog.ITEMS
	var catalog := WorldCatalog.ITEMS if things else WorldCatalog.FOOD
	town.open_page(catalog[item], bag.bind(things))
	var location := _location(item)
	if location == &"basket":
		basket(244, item)
	else:
		page.picture(item, 198)
	page.label("В сумке  ·  %d" % session.item_count(item), 21, true)
	_source(item)
	if not things:
		page.label("Одна порция для путешествия")
		page.button("Выбрать дорогу", atlas.bind(true), true)
		return
	page.label("Дорожная корзинка" if location == &"basket" else WorldCatalog.MAPS[location])
	var placed := session.is_placed(item, location)
	page.button("Снять" if placed else "Поставить", _place.bind(item, location, placed), true)


func _source(item: StringName) -> void:
	for id: StringName in WorldCatalog.REWARDS:
		if WorldCatalog.REWARDS[id][0] == item:
			if id == &"table":
				page.label("Общий стол на площади")
			elif session.level_of(id) > 0:
				var card := session.card_by_id(id)
				page.label("%s  ·  %s" % [card.place, card.display_name])


func _place(item: StringName, location: StringName, remove: bool, hint: Label = null) -> void:
	var done := session.remove_item(item, location) if remove else session.place_item(item, location)
	if not done:
		if hint:
			hint.text = "Не удалось сохранить. Попробуй ещё раз."
		return
	if location == &"basket":
		bag(true, item)
	else:
		town.show_map()


func discoveries() -> void:
	var header := DISCOVERIES.instantiate()
	header.show_totals(session)
	page.body.add_child(header)


func atlas(trip := false) -> void:
	if not session.pending_trip().is_empty():
		result()
		return
	_from_trip = trip
	town.open_page("В путь" if trip else "Атлас", town.show_map)
	discoveries()
	page.label("В поездку нужны две порции еды." if trip else "В открытые районы можно перейти бесплатно.")
	for area: StringName in session.open_regions():
		var info := "Только осколки" if trip else "Перейти"
		var action: Callable = pack.bind(area) if trip else town.visit_region.bind(area)
		page.icon_button(MARKS[area], "%s  ·  %s" % [WorldCatalog.MAPS[area], info], action)
	var targets := session.search_targets()
	if not targets.is_empty():
		var attempt := session.attempts(targets.front()) + 1
		page.label("На поиски нужны две порции еды.\nТретья попытка откроет дорогу." if not trip else "Третья попытка откроет дорогу.")
		var action := "Найти новый район" if attempt == 1 else "Продолжить поиск"
		page.button("%s  ·  %d/3" % [action, attempt], _search, true)
	page.label("Порций в сумке  ·  %d" % session.food_count(), 18, true)


func _search() -> void:
	var targets := session.search_targets()
	if not targets.is_empty():
		pack(targets.pick_random())


func pack(area: StringName) -> void:
	_target = area
	_exploring = not session.is_unlocked(area)
	_food.clear()
	_supplies()


func _supplies() -> void:
	town.open_page(UNKNOWN if _exploring else WorldCatalog.MAPS[_target], atlas.bind(_from_trip))
	var known := session.is_unlocked(_target)
	if known:
		page.label("Знакомая дорога · только осколки", 19, true)
	elif session.attempts(_target) == 2:
		page.label("Третья поездка откроет дорогу!", 19, true)
	else:
		page.label("Попытка %d из 3  ·  шанс 1 из 3" % (session.attempts(_target) + 1), 19, true)
		page.label("Если путь не найдётся, третья поездка обязательно откроет район.")
	page.label("За поездку  ·  +%d дружбы и +%d воспоминаний" % [GameSession.TRIP_FRIENDSHIP, GameSession.TRIP_MEMORY])
	basket(100)
	var names: PackedStringArray = []
	for item in _food:
		names.append(WorldCatalog.FOOD[item])
	page.label("Выбери две порции" if names.is_empty() else " + ".join(names), 20, true)
	var count := session.food_count()
	if count < 2:
		page.label("Не хватает еды. В сумке %d из 2 порций." % count)
		page.button("К столу на площади", town._door.bind(&"table"), true)
		return
	for item: StringName in WorldCatalog.FOOD:
		if session.item_count(item) > _food.count(item) and _food.size() < 2:
			var left := session.item_count(item) - _food.count(item)
			page.icon_button(item, "%s  × %d" % [WorldCatalog.FOOD[item], left], _add.bind(item))
	if not _food.is_empty():
		page.button("Убрать последнюю порцию", _undo)
	page.label("Всего порций  ·  %d     После поездки  ·  %d" % [count, count - 2])
	page.button("Отправиться в путь · 2 порции", _depart, true).disabled = not session.can_travel(_target, _food)


func _add(item: StringName) -> void:
	if _food.size() < 2 and session.item_count(item) > _food.count(item):
		_food.append(item)
		_supplies()


func _undo() -> void:
	_food.pop_back()
	_supplies()


func _depart() -> void:
	var trip := session.travel(_target, _food)
	if trip.is_empty():
		return
	_food.clear()
	town.music.host = &"road"
	town.open_page(UNKNOWN if _exploring else WorldCatalog.MAPS[_target], result)
	page.label("Где остановимся?", 25, true)
	var stops: Array = ROAD_STOPS if _exploring else STOPS[_target]
	_panorama(&"basket" if _exploring else MARKS[_target])
	for i in 2:
		page.button(stops[i], result.bind(stops[i + 2]))
	page.button("Пропустить", result, true)


func _panorama(item: StringName) -> void:
	var scene := TextureRect.new()
	scene.texture = preload("window.svg")
	scene.custom_minimum_size.y = 312
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.body.add_child(scene)
	var mark := TextureRect.new()
	mark.texture = page.texture_for(item)
	mark.position = Vector2(102, 60)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(mark)
	var tween := mark.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(mark, "position:y", 72, 1.8)
	tween.tween_property(mark, "position:y", 60, 1.8)


func result(memory := "") -> void:
	var trip := session.pending_trip()
	if trip.is_empty():
		return
	var area: StringName = trip.region
	town.open_page("Находки в пути", _finish.bind(trip.id, town.region))
	var known := session.is_unlocked(area)
	page.label(WorldCatalog.MAPS[area] if known else UNKNOWN, 25, true)
	if not memory.is_empty():
		page.label(memory)
	if known and trip.card != &"":
		var card := session.card_by_id(trip.card)
		var actor := page.portrait(card)
		actor.custom_minimum_size.y = 245
		page.body.add_child(actor)
		page.label("В альбоме новая карточка!\n" + card.display_name, 20, true)
	elif known:
		page.picture(MARKS[area], 160)
	else:
		basket(160)
	if trip.unlocked:
		page.label("Дорога открыта!", 23, true)
	elif not session.is_unlocked(area):
		page.label("Тропа скрылась в облаках.\nОсталось попыток до открытия · %d" % (3 - session.attempts(area)))
	page.label("+%d осколка дружбы и +%d осколок воспоминаний" % [trip.friendship, trip.memory], 18, true)
	if session.is_unlocked(area):
		page.button("Осмотреть район", _finish.bind(trip.id, area), true)
	page.button("Домой", _finish.bind(trip.id, town.region))


func _finish(id: int, area: StringName) -> void:
	if session.acknowledge_trip(id):
		town.visit_region(area)
