extends Node2D
## One floor object as its own canvas item (needed for depth sorting and lighting).
## The node position is the bottom-left corner of the cell, so y sorting works.

var tile := "floor"
var level := 0
var variant := 0


func setup(name_of_tile: String, at_level: int, cell: Vector2i, tile_variant: int, sort_offset: int = 0) -> void:
	tile = name_of_tile
	level = at_level
	variant = tile_variant
	# sort_offset moves the sorting line up without moving the picture
	position = Vector2(cell.x * 32, (cell.y + 1) * 32 - sort_offset)
	set_meta("sort_offset", sort_offset)


func _ready() -> void:
	Effects.changed.connect(queue_redraw)


func _draw() -> void:
	Art.draw_tile(self, tile, Vector2(0, -32 + int(get_meta("sort_offset", 0))), level, variant)
