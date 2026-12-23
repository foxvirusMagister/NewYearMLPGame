extends Control
## The trail counts discoveries without mapping a marker to a particular destination.

const STAR := preload("res://modules/collection/art/star.svg")
var _open := 0


func show_totals(session: GameSession) -> void:
	_open = session.open_regions().size()
	$Totals/Areas/Count.text = "%d / %d" % [_open, WorldCatalog.MAPS.size()]
	$Totals/Residents/Count.text = "%d / %d" % [session.owned_count(), session.cards().size()]
	queue_redraw()


func _draw() -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("ffe9f0")
	paper.set_corner_radius_all(26)
	draw_style_box(paper, Rect2(Vector2.ZERO, size))
	draw_line(Vector2(size.x / 2, 20), Vector2(size.x / 2, 70), Color("eab8ce"), 2)
	var trail := PackedVector2Array()
	for i in 121:
		var t := i / 120.0
		trail.append(Vector2(32 + t * (size.x - 64), 117 + 13 * cos(t * TAU * 1.5)))
	draw_polyline(trail, Color.WHITE, 8, true)
	draw_polyline(trail, Color("df91ae"), 3, true)
	for i in WorldCatalog.MAPS.size():
		var pos := trail[roundi(i * 120.0 / (WorldCatalog.MAPS.size() - 1))]
		if i < _open:
			draw_circle(pos, 21, Color.WHITE, true, -1.0, true)
			draw_texture_rect(STAR, Rect2(pos - Vector2.ONE * 18, Vector2.ONE * 36), false)
		else:
			for border in [3, 0]:
				var color := Color.WHITE if border else Color("d0b8ea")
				draw_circle(pos + Vector2(-11, 3), 8 + border, color, true, -1, true)
				draw_circle(pos + Vector2(-1, -2), 12 + border, color, true, -1, true)
				draw_circle(pos + Vector2(10, 2), 9 + border, color, true, -1, true)
