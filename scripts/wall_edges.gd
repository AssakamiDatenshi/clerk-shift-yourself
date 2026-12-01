extends Node2D
## Makes the walls of an office floor read against the floor, in colour and in grey: the floor
## pattern is calmed (calm_floor.gdshader), the floor next to a wall gets a dark contact line and
## a short shadow, the tops of the walls are darker than the floor and every wall run gets a
## dark outline with a light top edge. Only shading over the existing pictures: no sprite is
## changed. The walls shown are exactly the wall cells of the map, which are the solid ones
## (floor_map.gd is_wall / is_solid). Effect "wall_edges".
##
## This node draws the floor part (between the floor and the furniture); edge_node() makes the
## pieces drawn over each wall cell, sorted by depth like the wall itself.

const TileLoader := preload("res://scripts/tile_loader.gd")
const CALM := preload("res://scripts/calm_floor.gdshader")
const CELL := 32
const SHADOW_DEEP := 13.0        # pixels of shadow cast on the floor below a wall
const SIDE_DEEP := 5.0           # and beside it
const SHADOW_ALPHA := 0.42
const LINE_ALPHA := 0.6
const EDGE_DARK := Color(0.05, 0.04, 0.09, 0.62)
const EDGE_LIGHT := Color(1.0, 1.0, 1.0, 0.32)
const TOP_SHADE := 0.74          # the tops of walls, darker than the floor
const FLOOR_CALM := 0.5          # how much of the floor pattern goes

static var _materials := {}      # "tile/level" -> ShaderMaterial

var map: RefCounted


## The quieter material of a floor covering on a floor, or null when the effect is off.
static func floor_material(tile: String, level: int) -> ShaderMaterial:
	if not Effects.on("wall_edges"):
		return null
	var key := "%s/%d" % [tile, level]
	if _materials.has(key):
		return _materials[key]
	var material: ShaderMaterial = null
	var found: RefCounted = TileLoader.find(tile, level, 0)
	if found and found.texture:
		var picture: Image = found.texture.get_image()
		if picture:
			if picture.is_compressed():
				picture.decompress()
			var sum := Color(0, 0, 0, 0)
			var count := 0
			for y in range(0, picture.get_height(), 2):
				for x in range(0, picture.get_width(), 2):
					var c := picture.get_pixel(x, y)
					if c.a > 0.5:
						sum += c
						count += 1
			if count > 0:
				material = ShaderMaterial.new()
				material.shader = CALM
				material.set_shader_parameter("mean", Color(sum.r / count, sum.g / count, sum.b / count, 1.0))
				material.set_shader_parameter("calm", FLOOR_CALM)
				material.set_shader_parameter("shade", 1.0)
	_materials[key] = material
	return material


## How a wall cell is tinted: the top of a wall (a wall in front of it) is darker.
static func wall_modulate(map_of_floor: RefCounted, cell: Vector2i) -> Color:
	if not Effects.on("wall_edges"):
		return Color.WHITE
	if map_of_floor.is_wall(cell) and map_of_floor.is_wall(cell + Vector2i.DOWN):
		return Color(TOP_SHADE, TOP_SHADE, TOP_SHADE + 0.03)
	return Color.WHITE


## The outline and the light top edge of one wall cell, as a node sorted like the wall tile.
static func edge_node(map_of_floor: RefCounted, cell: Vector2i) -> Node2D:
	var node := EdgeNode.new()
	node.map = map_of_floor
	node.cell = cell
	node.position = Vector2(cell.x * CELL, (cell.y + 1) * CELL)
	return node


func setup(map_of_floor: RefCounted) -> void:
	map = map_of_floor
	Effects.changed.connect(queue_redraw)


func _floor_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < map.width and cell.y < map.height and not map.is_wall(cell)


func _draw() -> void:
	if not Effects.on("wall_edges"):
		return
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			if not _floor_cell(cell):
				continue
			var corner := Vector2(cell * CELL)
			# a wall above: its foot meets the floor here
			if map.is_wall(cell + Vector2i.UP) and cell.y > 0:
				for i in int(SHADOW_DEEP):
					var share := 1.0 - float(i) / SHADOW_DEEP
					draw_rect(Rect2(corner + Vector2(0, i), Vector2(CELL, 1)), Color(0, 0, 0.04, SHADOW_ALPHA * share * share))
				draw_rect(Rect2(corner, Vector2(CELL, 2)), Color(0.02, 0.01, 0.05, LINE_ALPHA))
			# walls beside: a narrower shadow and a line
			for side in [Vector2i.LEFT, Vector2i.RIGHT]:
				var other: Vector2i = cell + side
				if other.x < 0 or other.x >= map.width or not map.is_wall(other):
					continue
				for i in int(SIDE_DEEP):
					var share := 1.0 - float(i) / SIDE_DEEP
					var x0: float = corner.x + i if side == Vector2i.LEFT else corner.x + CELL - 1 - i
					draw_rect(Rect2(Vector2(x0, corner.y), Vector2(1, CELL)), Color(0, 0, 0.04, SHADOW_ALPHA * 0.7 * share * share))
				var line_x: float = corner.x if side == Vector2i.LEFT else corner.x + CELL - 1
				draw_rect(Rect2(Vector2(line_x, corner.y), Vector2(1, CELL)), Color(0.02, 0.01, 0.05, LINE_ALPHA))


class EdgeNode extends Node2D:
	var map: RefCounted
	var cell := Vector2i.ZERO

	func _ready() -> void:
		Effects.changed.connect(queue_redraw)

	func _is_wall(at: Vector2i) -> bool:
		return at.x >= 0 and at.x < map.width and at.y >= 0 and map.is_wall(at)

	func _draw() -> void:
		if not Effects.on("wall_edges"):
			return
		var top := Vector2(0, -CELL)
		# the top of a wall run: a dark line on its edge and a light one just inside
		if not _is_wall(cell + Vector2i.UP):
			draw_rect(Rect2(top, Vector2(CELL, 1)), EDGE_DARK)
			draw_rect(Rect2(top + Vector2(0, 1), Vector2(CELL, 1)), EDGE_LIGHT)
		# the sides of a run, where floor lies beside it
		for side in [Vector2i.LEFT, Vector2i.RIGHT]:
			var other: Vector2i = cell + side
			if other.x < 0 or other.x >= map.width or _is_wall(other):
				continue
			var x: float = 0.0 if side == Vector2i.LEFT else CELL - 1.0
			draw_rect(Rect2(top + Vector2(x, 0), Vector2(1, CELL)), EDGE_DARK)
