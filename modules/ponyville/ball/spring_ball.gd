extends RefCounted
## An order inside the boutique. The active house visit stays open until the map returns.

const INVITATION := preload("invitation.tscn")
const CHOICE := preload("guest_choice.tscn")
const HALL := preload("hall.tscn")
const Guest := preload("guest.gd")
const DECOR := ["Цветы", "Звёзды", "Фонарики"]
const WISHES := {
	&"pinkie_pie": "«Хочу, чтобы на каждом повороте\nюбка рассыпалась конфетти!»",
	&"rainbow_dash": "«Можно мне звёзды на мундир?\nЯ покажу вираж под самым куполом!»",
	&"fluttershy": "«Мне бы что-нибудь нежное…\nМожет, маленькие сердечки?»",
}
const LINES := {
	&"pinkie_pie": ["«Горошинки подпрыгивают вместе со мной!»", "«Ой, у меня на юбке целый салют!»", "«По сердечку для каждой подруги!»"],
	&"rainbow_dash": ["«Смотри, как горошинки сливаются в полоски на вираже!»", "«Одна звезда за каждый мой вираж. Хватит до утра!»", "«Вот так выглядит петля в форме сердца!»"],
	&"fluttershy": ["«Кажется, божьи коровки приняли меня за свою…»", "«Каждая звёздочка как маленький светлячок…»", "«Я загадала желание на каждое сердечко. И одно для тебя…»"],
}

var town: GameModule
var page: TownPage
var session: GameSession
var _decor := 0
var _style := 0
var _speaker := 0


func _init(screen: GameModule) -> void:
	town = screen
	session = screen.session
	page = screen.get_node("%Page")


func order(focus := &"") -> void:
	if not session.level_of(&"rarity") or town._host != &"rarity":
		return
	town.music.host = &"rarity"
	town.open_page("Весенний бал", town._greet)
	page.body.add_child(INVITATION.instantiate())
	page.label("Заказ Рарити", 24, true)
	page.label("«Сошьём три наряда к балу?\nЯ уже приготовила ткани!»")
	var count := session.dressed_count()
	page.label("Наряды  ·  %d из %d" % [count, GameSession.BALL_GUESTS.size()], 19, true)
	var known := 0
	for id: StringName in GameSession.BALL_GUESTS:
		if not session.can_fit(id):
			continue
		known += 1
		var card := session.card_by_id(id)
		var style: int = session.outfits.get(id, -1)
		var button := CHOICE.instantiate() as Button
		button.get_node("Guest").fit(card, style, 76)
		button.get_node("Name").text = card.display_name
		var detail := Guest.description(style) if style >= 0 else "Примерить наряд"
		button.get_node("Style").text = detail
		button.accessibility_name = card.display_name + " · " + detail
		button.pressed.connect(_fit.bind(id))
		page.body.add_child(button)
		if id == focus:
			button.grab_focus()
	if known < GameSession.BALL_GUESTS.size():
		page.label("Знакомых гостей  ·  %d из 3\nОткрывай районы и конверты. Новые подруги появятся здесь." % known)
	elif session.can_hold_ball():
		page.button("Украсить зал", _prepare, true)
	if session.can_view_photos():
		page.button("Мои фотографии", gallery.bind(order))


func _choices(labels: Array, selected: int, choose: Callable, colors := false) -> void:
	var row := page.row()
	var group := ButtonGroup.new()
	for i in labels.size():
		var button := page.button(labels[i], choose.bind(i), false, row)
		button.theme_type_variation = &"ActivityTab"
		button.add_theme_font_size_override("font_size", 15)
		if colors:
			button.icon = preload("swatch.svg")
			button.add_theme_constant_override("h_separation", 3)
			for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
				button.add_theme_color_override("icon_" + state + "_color", Guest.DYES[i])
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(i == selected)


func _fit(id: StringName) -> void:
	if not session.can_fit(id):
		return
	var card := session.card_by_id(id)
	town.open_page(card.display_name, order.bind(id))
	var index := GameSession.BALL_GUESTS.find(id)
	var ribbon := WorldCatalog.RIBBONS.keys().find(session.basket_ribbon())
	_style = session.outfits.get(id, index * Guest.MOTIFS + (ribbon if ribbon >= 0 else index))
	var request := page.label(WISHES[id], 18, true)
	var hall := HALL.instantiate()
	page.body.add_child(hall)
	var guest: Control = hall.fitting(card, _style)
	page.label("Цвет ткани", 18, true)
	_choices(Guest.COLORS, _style / Guest.MOTIFS, _change.bind(true, guest), true)
	page.label("Узор", 18, true)
	_choices(WorldCatalog.RIBBONS.values(), _style % Guest.MOTIFS, _change.bind(false, guest))
	page.button("Сохранить наряд", _save_outfit.bind(id, request), true)


func _change(index: int, color: bool, guest: Control) -> void:
	if color:
		_style = index * Guest.MOTIFS + _style % Guest.MOTIFS
	else:
		_style = _style - _style % Guest.MOTIFS + index
	guest.wear(_style)
	town.music.note(64 + index * 2)


func _save_outfit(id: StringName, request: Label) -> void:
	if not session.set_outfit(id, _style):
		request.text = "Не удалось сохранить наряд. Попробуй ещё раз."
		return
	town.music.note(76)
	order(id)


func _stage() -> Control:
	var hall := HALL.instantiate()
	page.body.add_child(hall)
	hall.present(session, session.outfits, _decor)
	return hall


func _prepare() -> void:
	if not session.can_hold_ball():
		return
	town.music.host = &"rarity"
	town.open_page("Украшение зала", order)
	var hall := _stage()
	page.label("Что повесим над танцполом?", 21, true)
	_choices(DECOR, _decor, _decorate.bind(hall))
	page.label("Все гостьи готовы. Украшения можно менять бесплатно.")
	page.button("Начать бал", _dance, true)


func _decorate(index: int, hall: Control) -> void:
	_decor = index
	hall.decorate(index)
	town.music.note(72)


func _dance() -> void:
	if not session.can_hold_ball():
		return
	town.open_page("Весенний бал", _prepare)
	town.music.host = &"ball"
	var hall := _stage()
	hall.dance()
	var names := []
	for id: StringName in GameSession.BALL_GUESTS:
		names.append(session.card_by_id(id).display_name)
	var quote := page.label("", 18, true)
	quote.custom_minimum_size.y = 62
	quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_choices(names, _speaker, _talk.bind(quote))
	_talk(_speaker, quote)
	var hint := page.label("Выбери гостью, чтобы поговорить.")
	page.button("Сделать снимок", _capture.bind(hall, hint), true)
	page.button("Завершить бал", town._leave_house)


func _talk(index: int, quote: Label) -> void:
	_speaker = index
	var id: StringName = GameSession.BALL_GUESTS[index]
	quote.text = LINES[id][session.outfits[id] % Guest.MOTIFS]
	town.music.note(67 + index * 2)


func _capture(hall: Control, hint: Label) -> void:
	if not is_instance_valid(hall) or not hall.is_visible_in_tree() or not hall.is_processing():
		return
	if not session.save_photo(_decor, hall.frame):
		hint.text = "Снимок не сохранён. Попробуй ещё раз."
		return
	hall.set_process(false)
	town.music.note(79)
	gallery(_dance, -1, true)


func gallery(back: Callable, index := -1, fresh := false) -> void:
	if not session.can_view_photos():
		return
	if index == -1:
		index = session.photos.size() - 1
	var photo := session.photos[index]
	town.open_page("Мои фотографии", back)
	page.label("Снимок в альбоме!" if fresh else "Весенний бал", 23, true)
	var hall := HALL.instantiate()
	page.body.add_child(hall)
	hall.present(session, photo, photo.decor, photo.frame)
	page.label("%s  ·  %d из %d" % [DECOR[photo.decor], index + 1, session.photos.size()], 18, true)
	if session.photos.size() > 1:
		var row := page.row()
		for direction in [-1, 1]:
			var target: int = index + direction
			var label := "Раньше" if direction < 0 else "Позже"
			var arrow := page.button(label, gallery.bind(back, target), false, row)
			arrow.theme_type_variation = &"ActivityTab"
			arrow.disabled = target < 0 or target >= session.photos.size()
	if back == _dance:
		page.button("Вернуться на бал", _dance, true)
		page.button("Завершить бал", town._leave_house)
	else:
		page.button("Готово", back, true)
