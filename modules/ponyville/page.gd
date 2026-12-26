class_name TownPage
extends Control
## Shared paper layout. The roster stays connected while other pages are rebuilt.


@onready var body: VBoxContainer = $Paper/Inset/Scroll/Body
var back: Callable


func open(title: String, go_back: Callable) -> void:
	back = go_back
	$Title.text = title
	for child in body.get_children():
		if child == %Residents:
			child.hide()
		else:
			body.remove_child(child)
			child.queue_free()
	$Paper/Inset/Scroll.scroll_vertical = 0
	show()
	if is_visible_in_tree() and focus_behavior_recursive != FOCUS_BEHAVIOR_DISABLED:
		$Return.grab_focus()


func label(caption: String, font_size := 17, heading := false) -> Label:
	var text := Label.new()
	text.text = caption
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if heading:
		text.theme_type_variation = &"Heading"
	text.add_theme_font_size_override("font_size", font_size)
	body.add_child(text)
	return text


func row() -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", 8)
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(group)
	return group


func button(caption: String, action: Callable, primary := false, parent: Control = null) -> Button:
	var choice := Button.new()
	choice.text = caption
	choice.theme_type_variation = &"FooterButton" if primary else &"AlbumTab"
	choice.custom_minimum_size.y = 55 if primary else 49
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.mouse_filter = Control.MOUSE_FILTER_PASS
	if action.is_valid():
		choice.pressed.connect(action)
	(parent if parent else body).add_child(choice)
	return choice


func icon_button(item: StringName, caption: String, action: Callable) -> Button:
	var choice := button(caption, action)
	choice.custom_minimum_size.y = 62
	choice.icon = texture_for(item)
	choice.add_theme_constant_override("icon_max_width", 48)
	choice.add_theme_color_override("icon_normal_color", Color.WHITE)
	choice.add_theme_color_override("icon_hover_color", Color.WHITE)
	choice.add_theme_color_override("icon_focus_color", Color.WHITE)
	return choice


func picture(item: StringName, height: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture_for(item)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size.y = height
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(image)
	return image


func texture_for(item: StringName) -> Texture2D:
	if item == &"birdhouse":
		var art := preload("birdhouses/birdhouse_view.gd")
		return art.texture_region(art.MODELS, art.RECTS[0])
	if item in [&"friendship", &"memory"]:
		return load("res://modules/collection/art/%s.svg" % item)
	return load("res://modules/ponyville/items/%s.svg" % item)


func portrait(card: PonyCard) -> TextureRect:
	var actor := TextureRect.new()
	AlbumCard.set_portrait(actor, card, false)
	actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actor.material.set_shader_parameter("thumbnail", true)
	return actor
