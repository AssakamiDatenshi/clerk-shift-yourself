extends Node2D
## The shut door of an unpaid office, drawn over its doorway. The node position is the
## bottom-left corner of the cell (for depth sorting). assets/sprites/tiles/cabinet_door.png
## replaces the drawing.


func _draw() -> void:
	var custom: RefCounted = Art.sprite("tiles/cabinet_door")
	if custom:
		custom.draw(self, Vector2.ZERO, 0, Color.WHITE, Vector2(0, custom.size.y))
		return
	draw_rect(Rect2(0, -32, 32, 32), Color("1a0f14"))     # the frame
	draw_rect(Rect2(2, -30, 28, 30), Color("7a4a2c"))     # the leaf
	for panel in [Rect2(5, -27, 22, 9), Rect2(5, -13, 22, 10)]:
		draw_rect(panel, Color("5c351f"))
		draw_rect(Rect2(panel.position, Vector2(panel.size.x, 1)), Color("a06a40"))
	# a padlock in the middle
	draw_rect(Rect2(12, -21, 8, 2), Color("d8d8e0"))
	draw_rect(Rect2(12, -21, 2, 6), Color("d8d8e0"))
	draw_rect(Rect2(18, -21, 2, 6), Color("d8d8e0"))
	draw_rect(Rect2(10, -17, 12, 9), Color("1a0f14"))
	draw_rect(Rect2(11, -16, 10, 7), Color("ffc93c"))
	draw_rect(Rect2(15, -14, 2, 3), Color("1a0f14"))
