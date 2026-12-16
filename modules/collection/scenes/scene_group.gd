extends PanelContainer
## A pair or group shares a strip of portraits and one next requirement.

signal requested(entry: JointScene, source: Button)

const PARTNER := preload("res://modules/collection/scenes/partner.tscn")

var _partners: Array[StringName]
var _entries: Array[JointScene] = []


func setup(partners: Array[StringName]) -> void:
	_partners = partners
	for i in partners.size():
		var cell := PARTNER.instantiate()
		%Cast.add_child(cell)
		for j in GameSession.MAX_STARS:
			var star := TextureRect.new()
			star.custom_minimum_size = Vector2(15, 15)
			star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.get_node("Stars").add_child(star)


func add_scene(entry: JointScene) -> void:
	_entries.append(entry)
	var button := Button.new()
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.custom_minimum_size.y = 44
	button.theme_type_variation = &"SceneButton"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(requested.emit.bind(entry, button))
	%Available.add_child(button)


func refresh(session: GameSession) -> bool:
	var any_known := false
	for i in _partners.size():
		var id := _partners[i]
		var partner := session.card_by_id(id)
		var level := session.level_of(id)
		var cell: Control = %Cast.get_child(i)
		var portrait: TextureRect = cell.get_node("Portrait")
		if not portrait.material:
			AlbumCard.set_portrait(portrait, partner, level == 0)
			portrait.material.set_shader_parameter("thumbnail", true)
		else:
			portrait.material.set_shader_parameter("silhouette", level == 0)
		cell.get_node("Name").text = partner.display_name if level else "Не открыта"
		var stars: HBoxContainer = cell.get_node("Stars")
		stars.visible = level > 0
		any_known = any_known or level > 0
		for j in stars.get_child_count():
			stars.get_child(j).texture = AlbumCard.STAR if j < level - 1 else AlbumCard.EMPTY_STAR

	var needed := 0
	var available := false
	for i in _entries.size():
		var entry := _entries[i]
		var button: Button = %Available.get_child(i)
		var unlocked := session.can_view_scene(entry)
		button.visible = unlocked
		button.disabled = not unlocked
		button.text = entry.title if unlocked else ""
		if unlocked:
			available = true
		elif needed == 0:
			needed = entry.stars
	%Available.visible = available
	%Requirement.visible = any_known and needed > 0
	if %Requirement.visible:
		%Needed.text = "По 1 звезде" if needed == 1 else "По %d звезды" % needed
	%Options.visible = any_known
	# Make room for longer titles without repeating the portrait for each scene.
	var side_by_side := available and _partners.size() == 1
	$Content.vertical = not side_by_side
	%Options.custom_minimum_size.x = 210 if side_by_side else 0
	custom_minimum_size.x = 364 if available or _partners.size() > 1 else 176
	return available
