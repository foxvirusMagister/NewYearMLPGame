extends Control
## Rotate only while both cloud banks overlap across the whole screen.

signal covered(opening: bool)
signal opened
signal closed

const STORIES := preload("res://content/scene_stories.json")

var _entries: Array[JointScene] = []
var _index := 0
var _busy := false
var _portrait_size: Vector2i
var _window_size: Vector2i
var _window_position: Vector2i
var _quit_on_back: bool
var _resize_window: bool


func _ready() -> void:
	resized.connect(_fit_clouds)
	%Close.pressed.connect(cancel)
	%ReadStory.pressed.connect(_read_story)
	%Dismiss.pressed.connect(cancel)
	%Previous.pressed.connect(_step.bind(-1))
	%Next.pressed.connect(_step.bind(1))
	for i in GameSession.MAX_STARS:
		var star := TextureRect.new()
		star.custom_minimum_size = Vector2(17, 17)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%Rating.add_child(star)


func present(session: GameSession, card_id: StringName, entry: JointScene) -> bool:
	if visible or not session.can_view_scene(entry) or card_id not in entry.participants:
		return false
	_entries = session.scenes_for(card_id).filter(session.can_view_scene)
	_index = _entries.find(entry)
	var window := get_window()
	_portrait_size = window.content_scale_size
	_window_size = window.size
	_window_position = window.position
	_resize_window = not OS.has_feature("mobile") and DisplayServer.get_name() != "headless" \
			and not Engine.is_embedded_in_editor() and window.mode == Window.MODE_WINDOWED
	_quit_on_back = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	show()
	_transition(true)
	return true


func cancel() -> void:
	if $Story.visible:
		$Story.hide()
		$Landscape.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		%ReadStory.grab_focus()
	elif visible and not _busy:
		_transition(false)


func _read_story() -> void:
	if _busy or not visible or $Story.visible or _entries.is_empty():
		return
	var title := _entries[_index].title
	%StoryTitle.text = title
	%FullStory.text = STORIES.data.get(title, _entries[_index].description)
	%Reading.scroll_vertical = 0
	$Landscape.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	$Story.show()
	%Dismiss.grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree():
		cancel()


func _exit_tree() -> void:
	if visible and not _entries.is_empty():
		_orient(false)
		get_tree().quit_on_go_back = _quit_on_back


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _busy or $Story.visible:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_step(-1 if event.is_action_pressed("ui_left") else 1)
		get_viewport().set_input_as_handled()


func _step(direction: int) -> void:
	if not visible or _busy or $Story.visible or _entries.size() < 2:
		return
	_index = wrapi(_index + direction, 0, _entries.size())
	_show_entry()


func _show_entry() -> void:
	var entry := _entries[_index]
	%SceneTitle.text = entry.title
	%SceneTitle.visible = entry.description.is_empty()
	%Description.text = entry.description
	%StoryScroll.visible = not entry.description.is_empty()
	%StoryScroll.scroll_vertical = 0
	%Photo.texture = load(entry.photo_path) if not entry.photo_path.is_empty() else null
	%Photo.accessibility_name = entry.title
	%ReadStory.visible = STORIES.data.has(entry.title) or not entry.description.is_empty()
	%ReadStory.accessibility_name = "Прочитать историю «%s»" % entry.title
	%EmptyPhoto.visible = %Photo.texture == null
	%Index.text = "%d / %d" % [_index + 1, _entries.size()]
	for i in GameSession.MAX_STARS:
		%Rating.get_child(i).texture = AlbumCard.STAR if i < entry.stars else AlbumCard.EMPTY_STAR
	for button: Button in [%Previous, %Next]:
		button.disabled = _entries.size() == 1
		button.modulate.a = 0.55 if button.disabled else 1.0


func _transition(opening: bool) -> void:
	_busy = true
	$Landscape.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	$Clouds.show()
	_fit_clouds()
	_move_clouds(0.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_move_clouds, 0.0, 1.0, 0.42)
	tween.tween_callback(_swap.bind(opening))
	tween.tween_interval(0.16)
	tween.tween_method(_move_clouds, 1.0, 0.0, 0.5)
	tween.tween_callback(_finish.bind(opening))


func _fit_clouds() -> void:
	var portrait := size.y > size.x
	$Clouds.rotation = PI / 2.0 if portrait else 0.0
	$Clouds.position = Vector2(size.x, 0) if portrait else Vector2.ZERO
	$Clouds.scale = (Vector2(size.y, size.x) if portrait else size) / $Clouds.size


func _move_clouds(amount: float) -> void:
	var distance: float = $Clouds/Left.size.x
	$Clouds/Left.position.x = (amount - 1.0) * distance
	$Clouds/Right.position.x = $Clouds.size.x - amount * distance


func _swap(opening: bool) -> void:
	_orient(opening)
	if opening:
		_show_entry()
	$Landscape.visible = opening
	covered.emit(opening)


func _orient(landscape: bool) -> void:
	var window := get_window()
	window.content_scale_size = Vector2i(_portrait_size.y, _portrait_size.x) if landscape else _portrait_size
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE if landscape else DisplayServer.SCREEN_PORTRAIT)
	elif _resize_window:
		var target := Vector2i(_window_size.y, _window_size.x) if landscape else _window_size
		var center := _window_position + _window_size / 2
		var area := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = target
		window.position = (center - target / 2).clamp(area.position, area.end - target) if landscape else _window_position


func _finish(opening: bool) -> void:
	_busy = false
	$Clouds.hide()
	if opening:
		$Landscape.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		%Close.grab_focus()
		opened.emit()
	else:
		hide()
		_entries.clear()
		%Photo.texture = null
		get_tree().quit_on_go_back = _quit_on_back
		closed.emit()
