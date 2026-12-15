extends VBoxContainer

## Order in the Inspector is also the order of the navigation tabs.
@export var modules: Array[PackedScene]
@export var cards: Array[PonyCard]

@onready var tabs: TabContainer = %Modules
@onready var empty: Label = %Empty


func _ready() -> void:
	# iOS requires the sensor project setting to allow runtime orientation changes.
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	var session := GameSession.new(cards)
	var ids := {}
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
		if screen.module_id.is_empty() or ids.has(screen.module_id) or screen.tab_title.is_empty():
			push_warning("Missing module ID/title or duplicate ID in %s." % scene.resource_path)
			screen.free()
			continue
		ids[screen.module_id] = true
		screen.session = session
		screen.leave_requested.connect(_leave_screen.bind(screen))
		tabs.add_child(screen)
		tabs.set_tab_title(tabs.get_tab_idx_from_control(screen), screen.tab_title)
	empty.visible = tabs.get_tab_count() == 0
	tabs.visible = not empty.visible

	for screen: GameModule in tabs.get_children():
		screen.has_other_modules = tabs.get_tab_count() > 1
	_on_tab_changed(tabs.current_tab)


func _on_tab_changed(index: int) -> void:
	if index >= 0:
		tabs.tabs_visible = not tabs.get_tab_control(index).full_screen


func _leave_screen(screen: GameModule) -> void:
	if tabs.get_tab_count() > 1:
		tabs.current_tab = (tabs.get_tab_idx_from_control(screen) + 1) % tabs.get_tab_count()
