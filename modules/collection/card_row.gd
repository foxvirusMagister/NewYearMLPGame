class_name AlbumCard
extends Button
## The grid and detail page use the same artwork at different display sizes.

const FRAME_SHEET := preload("res://modules/collection/art/royal_frames.webp")
const FRAME_SHADER := preload("res://modules/collection/art/frame.gdshader")
const SKIES := preload("res://modules/collection/art/celestial_skies.webp")
# Start just under each crest so it doesn't cover the sun or crescent.
const SKY_TOP := [0.13, 0.15, 0.15, 0.155, 0.165]
const KEY := preload("res://modules/collection/art/portrait.gdshader")
const STAR := preload("res://modules/collection/art/star.svg")
const EMPTY_STAR := preload("res://modules/collection/art/star_empty.svg")
const STAGES := ["Первая встреча", "Знакомство", "Дружба", "Воспоминание", "Особая связь"]

var card: PonyCard
var session: GameSession
var number: int


static func set_portrait(view: TextureRect, pony: PonyCard, hidden_pony: bool) -> void:
	var cropped := AtlasTexture.new()
	cropped.atlas = pony.portrait
	cropped.region = pony.portrait_region
	cropped.filter_clip = true
	view.texture = cropped if pony.portrait_region.has_area() else pony.portrait
	var key := ShaderMaterial.new()
	key.shader = KEY
	key.set_shader_parameter("green_screen", pony.green_screen)
	key.set_shader_parameter("silhouette", hidden_pony)
	view.material = key


func _ready() -> void:
	number = session.cards().find(card) + 1
	%Number.text = "№ %02d" % number
	var sky := AtlasTexture.new()
	sky.atlas = SKIES
	var width := SKIES.get_width() / 2.0
	sky.region = Rect2(width if card.moonlit else 0.0, 0.0, width, SKIES.get_height())
	sky.filter_clip = true
	%Backdrop.texture = sky
	var frame_material := ShaderMaterial.new()
	frame_material.shader = FRAME_SHADER
	%Frame.material = frame_material
	%Frame.texture = FRAME_SHEET
	for i in GameSession.MAX_STARS:
		var star := TextureRect.new()
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%Stars.add_child(star)
	resized.connect(_size_caption)
	session.card_changed.connect(_on_change)
	_refresh()


func _on_change(id: StringName) -> void:
	if id == card.id:
		_refresh()


func _refresh() -> void:
	var level := session.level_of(card.id)
	var stars := maxi(0, level - 1)
	%Frame.material.set_shader_parameter("stars", stars)
	%Backdrop.anchor_top = SKY_TOP[stars]
	set_portrait(%Portrait, card, level == 0)
	%Window.ratio = %Portrait.texture.get_width() / float(%Portrait.texture.get_height())
	%Lock.visible = level == 0
	%Number.visible = level == 0
	%Stars.visible = level > 0
	%Favorite.visible = session.is_favorite(card.id)
	%Name.text = card.display_name if level else "Не открыта"
	%Stage.text = STAGES[stars] if level else "Скрытая пони"
	for i in GameSession.MAX_STARS:
		%Stars.get_child(i).texture = STAR if i < stars else EMPTY_STAR
	tooltip_text = "%s · %s" % [%Name.text, %Stage.text]
	accessibility_name = tooltip_text if level else "Карточка %d, не открыта" % number
	_size_caption()


func _size_caption() -> void:
	var ratio := size.x / 195.0
	var font: Font = %Name.get_theme_font("font")
	var font_size := roundi(16 * ratio)
	var available_width := size.x * 0.81
	while font_size > roundi(10 * ratio) and font.get_string_size(%Name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available_width:
		font_size -= 1
	%Name.add_theme_font_size_override("font_size", font_size)
	%Stage.add_theme_font_size_override("font_size", roundi(11 * ratio))
	%Number.add_theme_font_size_override("font_size", roundi(15 * ratio))
	for star in %Stars.get_children():
		star.custom_minimum_size = Vector2(15, 15) * ratio
