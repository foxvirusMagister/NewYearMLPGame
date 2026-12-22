extends RefCounted
## The basket is a draft until the explicit departure. Only GameSession spends food.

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


func _init(screen: GameModule) -> void:
	town = screen
	page = town.get_node("%Page")
	session = town.session


func basket(height: float, preview := &"") -> void:
	var holder := page.picture(&"basket", height)
	for item: StringName in [&"bow", &"ribbon"]:
		if item != preview and not session.is_placed(item, &"basket"):
			continue
		var bow := TextureRect.new()
		bow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bow.texture = page.texture_for(item)
		bow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bow.size = Vector2.ONE * height * 0.44
		var right := item == &"ribbon"
		bow.position = Vector2(198 + (0.05 if right else -0.49) * height, height * 0.14)
		holder.add_child(bow)
		if right:
			var pattern := Label.new()
			pattern.text = ["•••", "★", "♥"][session.ribbon_pattern]
			pattern.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pattern.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			pattern.size = bow.size
			pattern.add_theme_font_size_override("font_size", maxi(11, int(height * 0.09)))
			bow.add_child(pattern)


func bag(things := false) -> void:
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
		var suffix := "  ·  На месте" if placed else ""
		page.icon_button(item, "%s  × %d%s" % [catalog[item], count, suffix], _inspect.bind(item))
	if empty:
		page.label("Украшения можно сделать в домиках друзей." if things else "Еды пока нет. За общим столом можно получить булочку даже с пустым альбомом.")
	if things:
		page.label("Украшения района можно снять на его карте через сумку.")
	else:
		page.label("Порций в сумке  ·  %d" % session.food_count(), 19, true)
		page.button("К столу на площади", town._door.bind(&"table"), session.food_count() < 2)
		page.button("В путь", atlas.bind(true), session.food_count() >= 2)


func _location(item: StringName) -> StringName:
	return &"basket" if item in [&"ribbon", &"bow"] else town.region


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
	for id: StringName in WorldCatalog.REWARDS:
		if WorldCatalog.REWARDS[id][0] == item:
			if id == &"table":
				page.label("Общий стол на площади")
			elif session.level_of(id) > 0:
				var card := session.card_by_id(id)
				page.label("%s  ·  %s" % [card.place, card.display_name])
	if not things:
		page.label("Одна порция для путешествия")
		page.button("Выбрать дорогу", atlas.bind(true), true)
		return
	page.label("Дорожная корзинка" if location == &"basket" else WorldCatalog.MAPS[location])
	var placed := session.is_placed(item, location)
	page.button("Снять" if placed else "Поставить", _place.bind(item, location, placed), true)


func _place(item: StringName, location: StringName, remove: bool) -> void:
	var done := session.remove_item(item, location) if remove else session.place_item(item, location)
	if done:
		if location == &"basket":
			bag(true)
		else:
			town.show_map()


func atlas(trip := false) -> void:
	if not session.pending_trip().is_empty():
		result()
		return
	_from_trip = trip
	town.open_page("В путь" if trip else "Атлас", town.show_map)
	page.label("Выбери направление", 23, true)
	page.label("За две порции можно найти новую дорогу или привезти осколки." if trip else "По знакомым дорогам можно ходить бесплатно. Для разведки нужны две порции еды.")
	for area: StringName in WorldCatalog.MAPS:
		var known := session.is_unlocked(area)
		var info := "Только осколки" if trip else "Перейти"
		if not known:
			info = "Поиск %d/3" % (session.attempts(area) + 1)
		var action: Callable = pack.bind(area) if trip or not known else town.visit_region.bind(area)
		page.icon_button(MARKS[area], "%s  ·  %s" % [WorldCatalog.MAPS[area], info], action)
	page.label("Порций в сумке  ·  %d" % session.food_count(), 18, true)


func pack(area: StringName) -> void:
	_target = area
	_food.clear()
	_supplies()


func _supplies() -> void:
	town.open_page(WorldCatalog.MAPS[_target], atlas.bind(_from_trip))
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
	town.open_page(WorldCatalog.MAPS[_target], result)
	page.label("Где остановимся?", 25, true)
	_panorama(_target)
	for i in 2:
		page.button(STOPS[_target][i], result.bind(STOPS[_target][i + 2]))
	page.button("Пропустить", result, true)


func _panorama(area: StringName) -> void:
	var scene := TextureRect.new()
	scene.texture = preload("window.svg")
	scene.custom_minimum_size.y = 312
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.body.add_child(scene)
	var mark := TextureRect.new()
	mark.texture = page.texture_for(MARKS[area])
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
	page.label(WorldCatalog.MAPS[area], 25, true)
	if not memory.is_empty():
		page.label(memory)
	if trip.card != &"":
		var card := session.card_by_id(trip.card)
		var actor := page.portrait(card)
		actor.custom_minimum_size.y = 245
		page.body.add_child(actor)
		page.label("В альбоме новая карточка!\n" + card.display_name, 20, true)
	else:
		page.picture(MARKS[area], 160)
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
