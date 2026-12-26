extends Control
## One camera over the active district. Dragging and pinching never commit a tap.

signal selected(host_id: StringName)
signal resident_selected(id: StringName)
signal follow_changed
signal site_selected(site: StringName)

const Landscape := preload("res://modules/ponyville/map/landscape.gd")
const Walker := preload("walker.gd")
const Meeting := preload("meeting.gd")
const HOUSES := preload("res://modules/ponyville/map/houses.svg")
const LOCK := preload("res://modules/collection/art/lock.svg")
const HEART := preload("res://modules/collection/art/heart.svg")
const FRAME := Vector2(420, 600)
const DRAG_THRESHOLD := 8.0
const MAX_ZOOM := 2.5
# Clockwise door slot, façade tile and resident colour. Locked places never draw a portrait or dot.
const HOMES := {
	&"twilight_sparkle": [7, 0, "b183ed"], &"mayor_mare": [1, 1, "d99d68"],
	&"spike": [6, 2, "75bc5a"], &"pinkie_pie": [5, 4, "fa67aa"],
	&"rarity": [3, 3, "995bcd"], &"table": [4, 11, "ffde7f"],
	&"applejack": [7, 2, "ed9952"], &"big_macintosh": [1, 6, "d34b54"],
	&"granny_smith": [3, 5, "a5c453"], &"babs_seed": [5, 9, "c35863"],
	&"starlight_glimmer": [0, 7, "a967b6"], &"apple_bloom": [6, 0, "ef5954"],
	&"sweetie_belle": [5, 9, "e0b0ed"], &"diamond_tiara": [2, 3, "f899c0"],
	&"snails": [3, 5, "e3a124"], &"fluttershy": [5, 2, "f5d652"],
	&"zecora": [7, 0, "70607d"], &"maud_pie": [1, 8, "90849d"],
	&"discord": [3, 9, "964b4d"], &"rainbow_dash": [5, 9, "54bce4"],
	&"spitfire": [0, 10, "f89231"], &"soarin": [3, 3, "6893cf"],
	&"fleetfoot": [2, 7, "4cc4b9"], &"petunia_petals": [0, 1, "ce7dd6"],
	&"derpy": [5, 2, "b0b3ce"], &"daisy": [3, 5, "e57ca2"],
	&"daring_do": [7, 10, "cc9738"], &"sunset_shimmer": [1, 9, "f57341"],
	&"flash_sentry": [4, 7, "4c95ce"], &"sombra": [6, 8, "734667"],
	&"nightmare_moon": [0, 3, "544387"], &"chrysalis": [2, 7, "329d92"],
}

var _session: GameSession
var simulate_world := true
var _preview_design := &""
var _preview_site := &""
var _daylight_hour := -1.0
var _region: StringName
var _doors: Dictionary[StringName, Button] = {}
var _portraits: Dictionary[StringName, Walker] = {}
var _positions: Dictionary[StringName, Vector2] = {}
var _trail: Array[Vector2] = []
var _trail_color: Color
var _trail_timer := 0.0
var _zoom := 1.0
var _close_up := false
var _press := Vector2.ZERO
var _fingers: Dictionary[int, Vector2] = {}
var _dragged := false
var _elapsed := 0.0
var _visit: Dictionary = {}
var _path: Curve2D
var _focused_home := &""
var following := false:
	set(value):
		if following != value:
			following = value
			follow_changed.emit()

@onready var _daylight := $World/Daylight
@onready var _land: Landscape = %Landscape
@onready var _world: Node2D = $World
@onready var _meeting: Meeting = %Meeting
@onready var _sign: PanelContainer = $Sign
@onready var _resident: Label = %Resident


func _ready() -> void:
	%Visitors.draw.connect(_draw_visitors)
	$Zoom/Plus.pressed.connect(func(): _zoom_at(_zoom + 0.5, size / 2))
	$Zoom/Minus.pressed.connect(func(): _zoom_at(_zoom - 0.5, size / 2))
	$Zoom/Reset.pressed.connect(overview)
	resized.connect(_update_camera)
	visibility_changed.connect(_clear_gesture)
	_update_camera()


func setup(session: GameSession, area := &"ponyville") -> void:
	_session = session
	_session.world_changed.connect(_refresh)
	show_region(area)


func show_region(region: StringName) -> void:
	if not _session or not _session.is_unlocked(region) or region == _region:
		return
	_region = region
	_clear_gesture()
	_clear_focus()
	overview()
	_positions.clear()
	_trail.clear()
	_path = null
	for node in _doors.values() + _portraits.values():
		node.free()
	_doors.clear()
	_portraits.clear()
	var hosts: Array = WorldCatalog.HOSTS[region].duplicate()
	if region == &"ponyville":
		hosts.append(&"table")
	for id: StringName in hosts:
		var button := Button.new()
		# Node2D layers interrupt theme inheritance between the map and its doors.
		button.theme = theme
		button.flat = true
		# Pointer gestures belong to the camera. Buttons retain keyboard and accessibility actions.
		button.mouse_filter = MOUSE_FILTER_IGNORE
		button.size = Vector2(112, 112)
		button.pivot_offset = Vector2(56, 98)
		button.position = (Landscape.SchoolPaths.DOORS[HOMES[id][0]] if region == &"school" else Landscape.DOORS[HOMES[id][0]]) - button.pivot_offset
		if not _preview_design.is_empty():
			button.focus_mode = FOCUS_NONE
		button.focus_entered.connect(_reveal_focus.bind(id))
		button.focus_exited.connect(_clear_focus)
		button.pressed.connect(_select_house.bind(id))
		button.draw.connect(_draw_house.bind(id, button))
		%Houses.add_child(button)
		_doors[id] = button
	_refresh()


func _refresh() -> void:
	var previous: StringName = _visit.get("state", &"")
	_visit = _session.visit(_region)
	if _visit.get("state") in [&"going", &"returning"] and previous != _visit.state:
		_trail.clear()
	var slots: Array = []
	for id in _doors:
		slots.append(HOMES[id][0])
		var button := _doors[id]
		button.accessibility_name = "Здесь ещё предстоит познакомиться"
		if id == &"table":
			button.accessibility_name = "Стол для пикника"
		elif _session.level_of(id):
			var card := _session.card_by_id(id)
			button.accessibility_name = "%s · %s" % [card.place, card.display_name]
			if not _portraits.has(id):
				var art := Walker.new()
				art.setup(card)
				%Visitors.add_child(art)
				_portraits[id] = art
		button.queue_redraw()
	var site := _session.birdhouse_site(_region) if _preview_design.is_empty() else _preview_site
	_land.paint(_region, slots, _session.placed_items(_region), _session.dressed_count(), site, _preview_design)
	_land.update_bird(_session.clock.hour, _elapsed)
	_update_daylight(true)
	if _visit.is_empty():
		_path = null
	elif not _path:
		_path = _land.path_between(HOMES[_visit.guest][0], HOMES[_visit.host][0])
	_update_residents(0.0)
	_update_sign()


func _draw_house(id: StringName, button: Button) -> void:
	var cell: int = HOMES[id][1]
	var known := id == &"table" or _session.level_of(id) > 0
	var tint := Color.WHITE if known else Color("ccc0de")
	tint *= _daylight.tint
	var source := Rect2((cell % 4) * 360, floori(cell / 4.0) * 360, 360, 360)
	var sun_offset := cos((_session.clock.hour - 6.0) * TAU / 24.0) * 13.0
	button.draw_set_transform(Vector2(56 + sun_offset, 95), 0.0, Vector2(1.0, 0.28 + absf(sun_offset) / 40.0))
	button.draw_circle(Vector2.ZERO, 51, Color("693d683b"), true, -1, true)
	button.draw_set_transform(Vector2.ZERO)
	button.draw_texture_rect_region(HOUSES, Rect2(0, 0, 112, 112), source, tint)
	if known and id != &"table":
		_draw_windows(button, cell)
	if not known:
		button.draw_circle(Vector2(56, 85), 15, Color("734a7f"), true, -1, true)
		button.draw_circle(Vector2(56, 85), 15, Color("fff7ec"), false, 2, true)
		button.draw_texture_rect(LOCK, Rect2(45, 74, 22, 22), false)
	elif id == &"table":
		var font := get_theme_font("font", "Heading")
		button.draw_string_outline(font, Vector2(1, 115), "Пикник", HORIZONTAL_ALIGNMENT_CENTER, 110, 17, 5, Color("804065"))
		button.draw_string(font, Vector2(1, 115), "Пикник", HORIZONTAL_ALIGNMENT_CENTER, 110, 17, Color.WHITE)
	elif _visit.get("guest") == id:
		if _visit.state == &"returning":
			button.draw_circle(Vector2(56, 85), 22, Color("fff7a586"), true, -1, true)
			button.draw_circle(Vector2(56, 85), 18, Color("ffe6a1"), false, 2, true)
		button.draw_rect(Rect2(44, 77, 24, 16), Color("fff0d3"))
		button.draw_polyline([Vector2(45, 78), Vector2(56, 86), Vector2(67, 78)], Color("d36c83"), 2, true)
	else:
		var spot := Vector2(56, 83)
		button.draw_circle(spot, 21, Color("fff5974a"), true, -1, true)
		button.draw_circle(spot, 14, Color("fff2a1"), true, -1, true)
		button.draw_circle(spot, 11, Color(HOMES[id][2]), true, -1, true)
		button.draw_texture_rect(HEART, Rect2(49, 76, 14, 14), false)


func _draw_windows(button: Button, cell: int) -> void:
	var strength: float = _daylight.lamplight
	if strength <= 0.0:
		return
	var windows: Array[Vector2] = []
	if cell in [1, 2, 3, 4, 5, 7]:
		windows.assign([Vector2(33, 77), Vector2(87, 77)])
	if cell == 0:
		windows.append(Vector2(60, 48))
	elif cell == 2:
		windows.append(Vector2(60, 44))
	elif cell == 10:
		windows.append(Vector2(60, 60))
	for i in windows.size():
		var point := windows[i]
		var color := Color("ffe0a2")
		if _region == &"hope":
			color = [Color("ffb8d5"), Color("bde8ff"), Color("e3cbff"), Color("fff0ac")][(cell + i) % 4]
		var centre := point * (112.0 / 120.0) + Vector2(0, 3)
		for radius in [14.0, 10.0, 7.0]:
			button.draw_circle(centre, radius, Color(color, strength * 0.075), true, -1, true)
		button.draw_rect(Rect2(centre - Vector2(4.5, 3), Vector2(9, 9)), Color(color, strength * 0.76))
		button.draw_line(centre + Vector2(0, -4), centre + Vector2(0, 6), Color(0.64, 0.35, 0.27, strength), 1.2, true)


func _update_daylight(force := false) -> void:
	var hour := _session.clock.hour
	if not force and absf(hour - _daylight_hour) < 0.005:
		return
	_daylight_hour = hour
	_daylight.update_time(hour, Color(Landscape.PALETTES[_region][0]))
	_land.modulate = _daylight.tint
	$World/NightDetails.present(_region, _daylight.lamplight, _elapsed)
	for button: Button in _doors.values():
		button.queue_redraw()
	for art: Walker in _portraits.values():
		art.modulate = _daylight.tint


func _process(delta: float) -> void:
	if not _session:
		return
	if simulate_world:
		if not is_visible_in_tree():
			_session.clock.fast = false
		_session.advance_clock(delta)
		_session.tick_visits(delta)
	if is_visible_in_tree():
		_update_daylight()
		_elapsed += delta
		_land.update_bird(_session.clock.hour, _elapsed)
		$World/NightDetails.present(_region, _daylight.lamplight, _elapsed)
		_visit = _session.visit(_region)
		_update_residents(delta)


func _walk_distance(progress: float) -> float:
	# Ease at each end. The same distance drives hoof placement on both legs.
	return _path.get_baked_length() * (progress - 0.7 * sin(progress * TAU) / TAU)


func _update_residents(delta: float) -> void:
	var guest: StringName = _visit.get("guest", &"")
	var host: StringName = _visit.get("host", &"")
	var together: bool = _visit.get("state") == &"visiting"
	var meeting_time: float = GameSession.Visits.STAY - _visit.time_left if together else 0.0
	for id in _portraits:
		var slot: int = HOMES[id][0]
		var at := _land.porch(slot)
		var facing := 1.0 if at.x < FRAME.x * 0.5 else -1.0
		var phase := 0.0
		var nod := 0.0
		if id == guest:
			var distance := _walk_distance(_visit.progress)
			at = _path.sample_baked(distance)
			# Cap cadence on long diagonal visits, which take the same seven seconds.
			phase = distance * TAU / maxf(21.0, _path.get_baked_length() / 11.0)
			if together:
				facing = signf(_land.porch(HOMES[host][0]).x - at.x)
				nod = _meeting.nod(meeting_time, _region, true)
			else:
				if _region == &"orchard":
					at = _land.crossing(at, phase)
				var tangent := _path.sample_baked(distance + 1) - _path.sample_baked(distance - 1)
				if absf(tangent.x) > 0.01:
					facing = signf(tangent.x)
				if _visit.state == &"returning":
					facing *= -1.0
					phase = -phase
		elif id == host and together:
			facing = signf(_path.sample_baked(_path.get_baked_length()).x - at.x)
			nod = _meeting.nod(meeting_time, _region, false)
		_positions[id] = at
		var art := _portraits[id]
		art.visible = _close_up
		if _close_up:
			art.pose(at, facing if facing else 1.0, phase, id == guest and not together, _elapsed + slot, nod)
	_update_trail(guest, together, delta)
	_meeting.visible = together
	if together:
		var middle := _positions[guest].lerp(_positions[host], 0.5)
		_meeting.show_visit(guest, host, middle, _close_up, meeting_time)
	if guest.is_empty():
		following = false
	elif following:
		_track_guest()
	%Visitors.queue_redraw()


func _update_trail(guest: StringName, together: bool, delta: float) -> void:
	_trail_timer += delta
	if _trail_timer < 0.08:
		return
	_trail_timer = 0.0
	if not guest.is_empty() and not together:
		var p := _positions[guest]
		if _trail.is_empty() or _trail.back().distance_to(p) >= 6:
			_trail_color = Color(HOMES[guest][2])
			_trail.append(p)
			if _trail.size() > 7:
				_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front()


func _draw_visitors() -> void:
	var layer: Node2D = %Visitors
	if not _close_up:
		for i in _trail.size():
			var r := 1.45 + i * 0.21
			layer.draw_circle(_trail[i], r + 0.65, Color.WHITE, true, -1, true)
			layer.draw_circle(_trail[i], r, _trail_color, true, -1, true)
	for id in _positions:
		var p := _positions[id]
		var color := Color(HOMES[id][2])
		if _close_up:
			layer.draw_set_transform(p, 0, Vector2(1.0, 0.24))
			layer.draw_circle(Vector2.ZERO, 15, Color("652f6c43"), true, -1, true)
			layer.draw_set_transform(Vector2.ZERO)
			continue
		layer.draw_circle(p + Vector2(0, 2), 11, Color("652f6c55"), true, -1, true)
		layer.draw_circle(p, 11, Color.WHITE, true, -1, true)
		layer.draw_circle(p, 8.4, color, true, -1, true)
		layer.draw_circle(p - Vector2(2.4, 2.6), 2.6, Color("ffffffa6"), true, -1, true)


func _update_camera() -> void:
	if not is_node_ready() or not size.x or not size.y:
		return
	_world.scale = size / FRAME * _zoom
	_world.position = _world.position.clamp(size * (1.0 - _zoom), Vector2.ZERO)
	$Zoom/Minus.disabled = _zoom <= 1.0
	$Zoom/Plus.disabled = _zoom >= MAX_ZOOM
	_position_sign()


func _zoom_at(value: float, point: Vector2) -> void:
	following = false
	var old := _zoom
	_zoom = clampf(value, 1.0, MAX_ZOOM)
	_close_up = _zoom >= (1.35 if _close_up else 1.5)
	_world.position = point - (point - _world.position) * (_zoom / old)
	_update_camera()


func overview() -> void:
	_zoom_at(1, size / 2)


func _reveal_focus(id: StringName) -> void:
	following = false
	var button := _doors[id]
	if not get_global_rect().encloses(button.get_global_rect()):
		_center(button.position + button.size / 2)
	_focused_home = id
	_update_sign()


func _clear_focus() -> void:
	_focused_home = &""
	if is_instance_valid(_resident):
		_sign.hide()
		_resident.text = ""


func _update_sign() -> void:
	if not _session.level_of(_focused_home):
		return
	var status := "Дома"
	if _visit.get("guest") == _focused_home:
		status = {&"going": "Идёт в гости", &"visiting": "В гостях", &"returning": "Идёт домой"}[_visit.state]
	_resident.text = "%s · %s" % [_session.card_by_id(_focused_home).display_name, status]
	_sign.reset_size()
	_position_sign()


func _position_sign() -> void:
	if not _doors.has(_focused_home) or _resident.text.is_empty():
		return
	var door := _doors[_focused_home]
	var top := _world.transform * (door.position + Vector2(door.size.x * 0.5, 0))
	var y := maxf(4.0, top.y - _sign.size.y - 6)
	_sign.visible = top.y >= 0 and top.y < size.y - 58 and top.x > 0 and top.x < size.x
	_sign.position = Vector2(clampf(top.x - _sign.size.x * 0.5, 6, size.x - _sign.size.x - 6), y).round()


func _center(point: Vector2) -> void:
	_zoom_at(maxf(_zoom, 1.7), size / 2)
	_world.position = size / 2 - point * _world.scale
	_update_camera()


func focus_home(id: StringName) -> void:
	if _doors.has(id):
		var button := _doors[id]
		_center(button.position + button.size / 2)
		button.grab_focus()


func focus_resident(id: StringName) -> void:
	if _positions.has(id):
		if _visit.get("guest") == id:
			_clear_focus()
			_zoom_at(2.25, size / 2)
			following = true
			_track_guest()
		else:
			_center(_positions[id])


func _track_guest() -> void:
	# Widen the composition to include the host as the two neighbours meet.
	var guest := _positions[_visit.guest]
	var host := _positions[_visit.host]
	var near := smoothstep(0.72, 1.0, _visit.progress)
	var centre := guest.lerp(host, 0.5 * near) - Vector2(0, 26 + 10 * near)
	_world.position = size / 2 - centre * _world.scale
	_update_camera()


func _select_house(id: StringName) -> void:
	var button := _doors[id]
	button.grab_focus()
	var tween := create_tween().bind_node(button)
	tween.tween_property(button, "scale", Vector2(1.04, 0.94), 0.09)
	tween.tween_property(button, "scale", Vector2.ONE, 0.19).set_trans(Tween.TRANS_BACK)
	selected.emit(id)


func _tap(screen_point: Vector2) -> void:
	if not _preview_design.is_empty():
		var world_point := _world.transform.affine_inverse() * screen_point
		for site: StringName in BirdhouseCatalog.sites(_region):
			if world_point.distance_to(_land.site_point(site)) <= 35:
				site_selected.emit(site)
				return
		return
	var matches: Array[StringName] = []
	for id in _positions:
		var p := _positions[id] - Vector2(0, 22 if _close_up else 0)
		if screen_point.distance_to(_world.transform * p) <= maxf(22, 23 * _zoom):
			matches.append(id)
	if matches.size() == 1:
		resident_selected.emit(matches.front())
	elif matches.size() > 1:
		_show_group(matches, screen_point)
	else:
		for id in _doors:
			var button := _doors[id]
			if button.get_rect().has_point(_world.transform.affine_inverse() * screen_point):
				_select_house(id)
				return


func _show_group(ids: Array[StringName], point: Vector2) -> void:
	for node in $Group.get_children():
		node.free()
	for id in ids:
		var button := Button.new()
		button.text = _session.card_by_id(id).display_name
		button.theme_type_variation = &"AlbumTab"
		button.custom_minimum_size = Vector2(210, 46)
		button.pressed.connect(func():
			$Group.hide()
			resident_selected.emit(id)
		)
		$Group.add_child(button)
	$Group.show()
	$Group.reset_size()
	$Group.position = (point - $Group.size / 2).clamp(Vector2.ZERO, size - $Group.size)


func _clear_gesture() -> void:
	_fingers.clear()
	$Group.hide()


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_contact(-1, event.position, event.pressed, event.canceled)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_at(_zoom + (0.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.25), event.position)
	elif event is InputEventMouseMotion:
		_drag(-1, event.position)
	elif event is InputEventScreenTouch:
		_contact(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMagnifyGesture:
		_dragged = true
		_zoom_at(_zoom * event.factor, event.position)
	accept_event()


func _contact(index: int, point: Vector2, down: bool, canceled: bool) -> void:
	if down:
		if _fingers.is_empty():
			_press = point
			_dragged = $Group.visible
			$Group.hide()
		else:
			_dragged = true
		_fingers[index] = point
	elif _fingers.has(index):
		_fingers.erase(index)
		if not _dragged and not canceled and point.distance_to(_press) < DRAG_THRESHOLD:
			_tap(point)


func _drag(index: int, point: Vector2) -> void:
	if not _fingers.has(index):
		return
	var before := _fingers[index]
	_fingers[index] = point
	if _fingers.size() == 2:
		var other: Vector2 = _fingers.values()[1] if _fingers.keys()[0] == index else _fingers.values()[0]
		var distance := maxf(1, before.distance_to(other))
		_zoom_at(_zoom * point.distance_to(other) / distance, other)
	elif _dragged or point.distance_to(_press) > DRAG_THRESHOLD:
		following = false
		_dragged = true
		_world.position += point - before
		_update_camera()


func preview_birdhouse(item: StringName, site: StringName) -> void:
	_preview_design = item
	_preview_site = site
	if _session:
		_refresh()
