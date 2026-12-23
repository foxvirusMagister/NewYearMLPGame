extends Control
## Both layers use the same portrait crop, including during a step or a turn.

const CUTS := {
	&"pinkie_pie": preload("flounce.svg"),
	&"rainbow_dash": preload("jacket.svg"),
	&"fluttershy": preload("train.svg"),
}
const DYES := [Color("ed4883"), Color("3886e0"), Color("19b89c"), Color("9560de")]
const COLORS := ["Роза", "Небо", "Мята", "Сирень"]
const MOTIFS := 3


func fit(card: PonyCard, style: int, height: float) -> void:
	AlbumCard.set_portrait($Portrait, card, false)
	$Portrait.material.set_shader_parameter("thumbnail", true)
	size = Vector2(height * $Portrait.texture.get_size().aspect(), height)
	pivot_offset = Vector2(size.x * 0.5, height)
	$Outfit.texture = CUTS[card.id]
	wear(style)


func wear(style: int) -> void:
	$Outfit.visible = style >= 0
	if style >= 0:
		$Outfit.material.set_shader_parameter("dye", DYES[style / MOTIFS])
		$Outfit.material.set_shader_parameter("motif", style % MOTIFS)


static func description(style: int) -> String:
	return "%s · %s" % [COLORS[style / MOTIFS], WorldCatalog.RIBBONS.values()[style % MOTIFS]]
