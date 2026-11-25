extends Node2D
## Names of key people, "!" over people with assignments and arrows to task targets.
## Child of the office, drawn above the colour filter.

const UI := preload("res://scripts/ui.gd")
const VIEW := Rect2(0, 24, 480, 336)


func _draw() -> void:
	var office := get_parent()
	var offset: Vector2 = VIEW.position - office.camera
	var font := ThemeDB.fallback_font
	for employee in office.people:
		var at: Vector2 = employee.pos + offset
		if not VIEW.grow(-6).has_point(at):
			continue
		if employee.info["key"]:
			draw_string_outline(font, at + Vector2(-60, -24), str(employee.info["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, 120, 8, 4, Color.BLACK)
			draw_string(font, at + Vector2(-60, -24), str(employee.info["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, 120, 8, UI.ACCENT)
		if not office.tasks.offer_from(employee.info["id"]).is_empty():
			var bob := roundf(sin(office.time * 5.0) * 2.0)
			var top: Vector2 = at + Vector2(10, -34 + bob)
			draw_rect(Rect2(top - Vector2(4, 1), Vector2(10, 16)), Color.BLACK)
			draw_rect(Rect2(top, Vector2(2, 8)), Color("ff9f1c"))
			draw_rect(Rect2(top + Vector2(0, 11), Vector2(2, 2)), Color("ff9f1c"))
	if office.assistant:
		var at: Vector2 = office.assistant.pos + offset
		if VIEW.grow(-6).has_point(at):
			draw_string_outline(font, at + Vector2(-60, -24), str(office.assistant.info["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, 120, 8, 4, Color.BLACK)
			draw_string(font, at + Vector2(-60, -24), str(office.assistant.info["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color("7dffcf"))
	var inner := VIEW.grow(-10)
	for point in office.target_points():
		var at: Vector2 = point + offset
		var bounce := sin(office.time * 6.0) * 3.0
		if inner.has_point(at):
			_arrow(at + Vector2(0, -30 + bounce), Vector2.DOWN)
		else:
			var edge := at.clamp(inner.position, inner.end)
			_arrow(edge, (at - edge).normalized())


func _arrow(tip: Vector2, way: Vector2) -> void:
	var side := way.orthogonal() * 6.0
	var back := tip - way * 10.0
	var shape := PackedVector2Array([tip + way * 2.0, back + side * 1.35, back - side * 1.35])
	draw_colored_polygon(shape, Color.BLACK)
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), UI.ACCENT)
