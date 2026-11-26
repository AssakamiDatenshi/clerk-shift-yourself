extends RefCounted
## The clock of the top bar: the face of the watch the hero wears, or a plain gauge of the
## working day while he has none. Stub: plain text until the models are drawn.

const SIZE := Vector2(96, 22)


## area: where to draw; id: watch model ("" for no watch); minutes: game time;
## day_left: share of the working day that remains, 0..1.
static func draw(ci: CanvasItem, area: Rect2, id: String, minutes: int, day_left: float) -> void:
	if id.is_empty():
		ci.draw_rect(Rect2(area.position + Vector2(0, 12), Vector2(area.size.x, 4)), Color(0.2, 0.2, 0.28))
		ci.draw_rect(Rect2(area.position + Vector2(0, 12), Vector2(area.size.x * day_left, 4)), Color("59d0ff"))
		return
	Art.draw_text(ci, area.position + Vector2(0, 14), "%02d:%02d" % [minutes / 60, minutes % 60], area.size.x,
		Color.WHITE)
