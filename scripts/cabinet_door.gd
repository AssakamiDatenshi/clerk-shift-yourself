extends Node2D
## The shut door of an unpaid office, drawn over its doorway. The node position is the
## bottom-left corner of the cell (for depth sorting). Picture: tiles/cabinet_door.


func _draw() -> void:
	var picture: RefCounted = Art.sprite("tiles/cabinet_door")
	if picture:
		picture.draw(self, Vector2.ZERO, 0, Color.WHITE, Vector2(0, picture.size.y))
