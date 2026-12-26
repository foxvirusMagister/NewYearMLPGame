extends VBoxContainer

## Order in the Inspector is also the order of the navigation tabs.
@export var modules: Array[PackedScene]
@export var cards: Array[PonyCard]

## Embedded shells (e.g. tests) are isolated unless given a dedicated slot.
var save_path := ""
var _quit_on_back: bool
var _session: GameSession

@onready var tabs: TabContainer = %Modules
@onready var empty: Label = %Empty


func _ready() -> void:
	_quit_on_back = get_tree().quit_on_go_back
	# iOS requires the sensor project setting to allow runtime orientation changes.
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	if get_tree().current_scene == self and save_path.is_empty():
		save_path = "user://progress.json"
	var session := GameSession.new(cards, save_path)
	_session = session
	var screens: Dictionary[StringName, GameModule] = {}
	tabs.tab_changed.connect(_on_tab_changed)
	for scene in modules:
		if scene == null:
			continue
		var root := scene.instantiate()
		if not root is GameModule:
			push_warning("Expected a GameModule root in %s." % scene.resource_path)
			root.free()
			continue
		var screen := root as GameModule
		if screen.module_id.is_empty() or screens.has(screen.module_id) or screen.tab_title.is_empty():
			push_warning("Missing module ID/title or duplicate ID in %s." % scene.resource_path)
			screen.free()
			continue
		screens[screen.module_id] = screen
		screen.session = session
		screen.leave_requested.connect(_leave_screen.bind(screen))
		tabs.add_child(screen)
		screen.system_back_changed.connect(_update_system_back)
		tabs.set_tab_title(tabs.get_tab_idx_from_control(screen), screen.tab_title)
	var album: GameModule = screens.get(&"collection")
	var town: GameModule = screens.get(&"ponyville")
	if album and town and town.has_method("show_map"):
		album.place_requested.connect(_show_place.bind(album, town))
		album.exploration_requested.connect(_explore.bind(album, town))
	empty.visible = tabs.get_tab_count() == 0
	tabs.visible = not empty.visible

	for screen: GameModule in tabs.get_children():
		screen.has_other_modules = tabs.get_tab_count() > 1
	if not session.pending_trip().is_empty():
		for screen: GameModule in tabs.get_children():
			if screen.module_id == &"ponyville":
				tabs.current_tab = tabs.get_tab_idx_from_control(screen)
	_on_tab_changed(tabs.current_tab)


func _on_tab_changed(index: int) -> void:
	if index >= 0:
		tabs.tabs_visible = not tabs.get_tab_control(index).full_screen
	_update_system_back()


func _update_system_back() -> void:
	# Tab visibility signals can arrive in either order. Only the active tab decides.
	var screen := tabs.get_current_tab_control() as GameModule
	get_tree().quit_on_go_back = _quit_on_back and (not screen or not screen.system_back.is_valid())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and _session:
		_session.clock.fast = false
		_session.save_clock()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		var screen := tabs.get_current_tab_control() as GameModule
		if screen and screen.system_back.is_valid():
			screen.system_back.call_deferred()


func _exit_tree() -> void:
	if _session:
		_session.save_clock()
	get_tree().quit_on_go_back = _quit_on_back


func _show_place(id: StringName, album: GameModule, town: GameModule) -> void:
	if tabs.get_current_tab_control() != album or album.session.level_of(id) == 0:
		return
	var area := WorldCatalog.region(id)
	if area.is_empty() or not album.session.pending_trip().is_empty():
		return
	tabs.current_tab = tabs.get_tab_idx_from_control(town)
	town.show_map(area)
	town.map.focus_home(id)


func _explore(album: GameModule, town: GameModule) -> void:
	if tabs.get_current_tab_control() == album:
		tabs.current_tab = tabs.get_tab_idx_from_control(town)
		town.journey.atlas(true)


func _leave_screen(screen: GameModule) -> void:
	if tabs.get_tab_count() > 1:
		tabs.current_tab = (tabs.get_tab_idx_from_control(screen) + 1) % tabs.get_tab_count()
