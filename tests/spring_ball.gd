extends SceneTree
## Use real touch areas from the map to the boutique and back. Keep the player's save isolated.

const MAIN := preload("res://app/main.tscn")
const Gesture := preload("gesture.gd")
const Exploration := preload("exploration.gd")
const Guest := preload("res://modules/ponyville/ball/guest.gd")

var _slot := "user://test-ball-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var _game: Node
var _town: GameModule
var _page: TownPage
var _session: GameSession
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr(message)


func _start() -> void:
	_game = MAIN.instantiate()
	_game.save_path = _slot
	root.add_child(_game)
	_town = _game.tabs.get_tab_control(1)
	_page = _town.page
	_session = _town.session
	_town.map.set_process(false)
	_game.tabs.current_tab = 1
	await process_frame


func _find(caption: String) -> Button:
	for button: Button in _page.body.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and (button.text == caption or button.accessibility_name.begins_with(caption + " ·")):
			return button
	return null


func _tap(control: Control) -> void:
	await process_frame
	var bounds := control.get_global_rect()
	_check(control.is_visible_in_tree() and root.get_visible_rect().encloses(bounds)
		and bounds.size.x >= 44 and bounds.size.y >= 44, "Clipped control " + str(bounds))
	Gesture.swipe(root, bounds.get_center(), Vector2.ZERO)
	await process_frame


func _choose(caption: String) -> void:
	var button := _find(caption)
	if not button or button.disabled:
		_check(false, "Missing " + caption)
		return
	await _tap(button)


func _back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	await process_frame


func _visit() -> void:
	_town._door(&"rarity")
	await _town.get_node("%Clouds").visibility_changed
	await _choose("Весенний бал")


func _take_photo() -> Dictionary:
	var hall := _page.body.get_node("Hall")
	var previous: int = hall.frame
	await create_timer(0.13).timeout
	_check(hall.frame != previous and hall.is_processing(), "No dance.")
	var count := _session.photos.size()
	var shutter := _find("Сделать снимок")
	# Duplicate release on the outgoing control must not produce an extra photo.
	var pressed_at: int = hall.frame
	Gesture.swipe(root, shutter.get_global_rect().get_center(), Vector2.ZERO)
	shutter.pressed.emit()
	await process_frame
	_check(_session.photos.size() == count + 1 and _session.photos.back().frame == pressed_at, "Snapshot not taken exactly once at the shutter.")
	var result: Dictionary = _session.photos.back().duplicate()
	_check_still(result)
	return result


func _check_still(photo: Dictionary) -> void:
	var hall := _page.body.get_node("Hall")
	_check(not hall.is_processing() and hall.decor == photo.decor and hall.frame == photo.frame, "Wrong still.")
	for i in GameSession.BALL_GUESTS.size():
		var guest := hall.get_node("Guests").get_child(i)
		var style: int = photo[GameSession.BALL_GUESTS[i]]
		var material: ShaderMaterial = guest.get_node("Outfit").material
		_check(material.get_shader_parameter("motif") == style % Guest.MOTIFS, "Lost pattern.")
		_check(material.get_shader_parameter("dye") == Guest.DYES[style / Guest.MOTIFS], "Costumes shared their dye.")


func _run() -> void:
	await _start()
	while _session.can_open_envelope():
		_session.open_envelope()
	_session.finish_round(_session.start_round(&"rarity"), 2)
	_session.place_item(&"ribbon_hearts", &"basket")
	await _visit()
	_check(not _find("Флаттершай") and not _find("Радуга Дэш") and not _find("Украсить зал"), "Premature guest list.")
	_check(not _town.get_node("%Photos").visible, "Empty gallery on the map.")
	await _choose("Пинки Пай")
	_check(_find("Сердца").button_pressed, "Basket pattern not tried on.")
	await _choose("Сирень")
	await _choose("Звёзды")
	await _back()
	_check(_session.outfits.is_empty() and _find("Пинки Пай").has_focus(), "Back saved a draft or lost focus.")
	await _choose("Пинки Пай")
	await _choose("Сирень")
	await _choose("Горошек")
	await _choose("Сохранить наряд")
	_check(_session.dressed_count() == 1 and not _session.can_hold_ball(), "Order finished early.")
	await _back()
	await _back()
	if _town.get_node("%Clouds").visible:
		await _town.get_node("%Clouds").visibility_changed
	await process_frame
	_check(_session.can_enter(&"rarity"), "Leaving the boutique kept the host busy.")
	for area in [&"forest", &"clouds"]:
		Exploration.unlock(_session, area)
		while _session.can_open_envelope():
			_session.open_envelope()
	_game.free()
	await _start()
	var friendship := _session.friendship_shards
	var memories := _session.memory_shards
	await _visit()
	_check(_session.outfits.pinkie_pie == 9, "Partial order lost on restart.")
	for outfit in [["Радуга Дэш", "Мята", "Звёзды"], ["Флаттершай", "Небо", "Сердца"]]:
		for choice in outfit:
			await _choose(choice)
		await _choose("Сохранить наряд")
	await _choose("Украсить зал")
	await _choose("Фонарики")
	await _choose("Начать бал")
	await _choose("Флаттершай")
	_check(_town.music.host == &"ball" and _town.ball._speaker == 2, "Music or dialogue did not switch.")
	var first := await _take_photo()
	_check(first.decor == 2 and first.pinkie_pie == 9 and first.rainbow_dash == 7 and first.fluttershy == 5, "Outfit mix-up.")
	await _choose("Вернуться на бал")
	await _back()
	await _back()
	await _choose("Пинки Пай")
	await _choose("Роза")
	await _choose("Сердца")
	await _choose("Сохранить наряд")
	await _choose("Украсить зал")
	await _choose("Цветы")
	await _choose("Начать бал")
	var second := await _take_photo()
	_check(second.pinkie_pie == 2 and second.decor == 0, "New outfit missing.")
	await _choose("Вернуться на бал")
	var dance := _page.body.get_node("Hall")
	await _choose("Завершить бал")
	await _town.get_node("%Clouds").visibility_changed
	await process_frame
	_check(not dance.is_processing(), "Hidden dance kept running behind the map.")
	_check(_session.can_enter(&"rarity") and _town.music.host.is_empty(), "Party outlived its visit.")
	_game.free()
	await _start()
	await _tap(_town.get_node("%Photos"))
	_check_still(second)
	await _choose("Раньше")
	_check_still(first)
	_check(_find("Раньше").disabled, "Gallery moved before the first shot.")
	await _choose("Позже")
	_check_still(second)
	await _back()
	_check(not _page.visible and _session.photos.size() == 2, "Back did not close the gallery.")
	_check(_session.friendship_shards == friendship and _session.memory_shards == memories
		and _session.basket_ribbon() == &"ribbon_hearts", "The event spent resources.")
	_game.free()
	DirAccess.remove_absolute(_slot)
	if DisplayServer.get_name() != "headless":
		await create_timer(0.2).timeout
	if not _failed:
		print("Spring ball checks passed.")
	quit(1 if _failed else 0)
