extends RefCounted
## The first optional town memory. The souvenir is written once, on confirmation.

const Postcard := preload("postcard.gd")
var town: GameModule
var page: TownPage
var session: GameSession
var _draft: Dictionary = {}


func _init(screen: GameModule) -> void:
	town = screen
	page = town.page
	session = town.session


func open() -> void:
	if session.can_view_bird_postcard():
		gallery()
	elif session.can_read_bird_story():
		_draft = {"design": session.placed_birdhouse(&"school"), "site": session.birdhouse_site(&"school"), "hour": session.clock.hour}
		_read(false)


func _read(second: bool) -> void:
	var saved := session.can_view_bird_postcard()
	if not saved and not session.can_read_bird_story():
		return
	var back: Callable = gallery if saved else town.show_map
	town.open_page("Домик для маленькой птички", _read.bind(false) if second else back)
	var picture := Postcard.new()
	picture.present(session.bird_postcard() if saved else _draft)
	page.body.add_child(picture)
	if not second:
		page.label("Тихий уголок", 23, true)
		page.label("Эппл Блум остановилась возле нового скворечника. На жёрдочке сидела птичка, а на крыше мягко дрожали тени листьев.")
		page.label("«Смотри, она уже нашла дорогу домой! Давай немного постоим здесь».")
		page.button("Побыть рядом", _read.bind(true), true)
	else:
		page.label("Первое знакомство", 23, true)
		page.label("Птичка удобно устроилась в новом домике. Эппл Блум улыбнулась и достала чистую открытку.")
		page.label("«Запомним этот день? Даже маленькое доброе дело может стать для кого-то целым домом».")
		if saved:
			page.button("К открытке", gallery, true)
		else:
			var hint := page.label("Открытка сохранится в личных воспоминаниях.")
			page.button("Сохранить открытку", _save.bind(hint), true)


func _save(hint: Label) -> void:
	if session.save_bird_postcard(_draft):
		gallery()
	elif is_instance_valid(hint):
		hint.text = "Не удалось сохранить открытку. Попробуй ещё раз."


func gallery() -> void:
	if not session.can_view_bird_postcard():
		return
	var snapshot := session.bird_postcard()
	town.open_page("Мои открытки", town.show_map)
	page.label("Домик для маленькой птички", 23, true)
	var picture := Postcard.new()
	picture.present(snapshot)
	page.body.add_child(picture)
	page.label("Школьный холм · " + BirdhouseCatalog.SCHOOL_SITES[snapshot.site], 18, true)
	page.label(BirdhouseCatalog.title(snapshot.design) + "\n" + BirdhouseCatalog.subtitle(snapshot.design))
	page.label("«Там, где тебя ждут, всегда есть место для маленького чуда».")
	page.button("Перечитать историю", _read.bind(false))
	page.button("На карту", town.show_map, true)
