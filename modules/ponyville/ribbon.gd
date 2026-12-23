extends Control
## The same fabric and stitched motifs appear in the bag and on the basket.

const FABRIC := preload("items/ribbon.svg")
const STAR := preload("res://modules/collection/art/star.svg")
const HEART := preload("res://modules/collection/art/heart.svg")

var pattern: StringName:
	set(value):
		pattern = value
		queue_redraw()


func _draw() -> void:
	if pattern.is_empty():
		return
	var unit := size.x / 100.0
	draw_texture_rect(FABRIC, Rect2(Vector2.ZERO, size), false)
	for center in [Vector2(24, 42), Vector2(76, 42), Vector2(40, 67), Vector2(67, 67)]:
		var width := 24.0 if center.y < 50 else 16.0
		if pattern == &"ribbon_dots":
			for offset in [Vector2(0, -0.21), Vector2(-0.2, 0.16), Vector2(0.2, 0.16)]:
				draw_circle((center + offset * width) * unit, width * unit * 0.15, Color.WHITE, true, -1.0, true)
		else:
			var motif := HEART if pattern == &"ribbon_hearts" else STAR
			draw_texture_rect(motif, Rect2((center - Vector2.ONE * width / 2) * unit, Vector2.ONE * width * unit), false)
