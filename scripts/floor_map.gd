extends RefCounted
## Floor loaded from data/floors/<id>.txt: collisions, objects, spots and pathfinding.

const CELL := 32
const OBJECTS := {
	"#": "wall", "G": "glass", "D": "desk", "M": "my_desk", "S": "shelf", "T": "sort_table",
	"P": "plant", "E": "elevator", "C": "cafeteria", "R": "meeting_table", "W": "boss_desk",
	"K": "red_chair", "~": "roof_edge", "O": "printer", "H": "cooler", "F": "coffee", "B": "boxes",
	"Q": "paper_stack", "L": "lamp", "U": "cabinet", "J": "sofa", "V": "window", "N": "board", "Y": "clock",
	"Z": "door", "I": "sign", "X": "copier", "h": "phone", "t": "stamp_desk", "r": "reception", "n": "bin",
	# furniture that only decorates the rooms
	"k": "sink", "f": "fridge", "v": "vending", "o": "round_table", "j": "armchair", "u": "coat_rack",
	"q": "side_table", "z": "flipchart", "e": "server", "i": "aquarium", "g": "globe", "x": "safe",
	"y": "stationery", "l": "file_cart", "m": "bench", "p": "ficus", "A": "boiler",
}
# letters of data/floors/<floor>_ground.txt: what covers each cell
const GROUNDS := {".": "floor", ",": "carpet", "^": "roof_floor", ":": "parquet", ";": "marble", "=": "kitchen",
	"c": "concrete", "t": "tiles", "m": "meeting_carpet", "d": "deck", "l": "lino", "h": "herringbone"}
const WALLS := ["wall", "window", "board", "clock", "door", "sign"]  # drawn as parts of a wall

var width := 0
var height := 0
var objects: Dictionary = {}   # cell -> object name (all objects are solid)
var grounds: Dictionary = {}   # cell -> ground tile name
var blocked: Dictionary = {}   # cells taken by seated people
var spawn := Vector2i(1, 1)
var seats: Array = []          # cells of seated staff
var walker_spots: Array = []   # cells where walking staff start
var key_spots: Dictionary = {} # "a"/"b" -> cell
var astar := AStarGrid2D.new()


func load_floor(id: String) -> void:
	var text := FileAccess.get_file_as_string("res://data/floors/%s.txt" % id)
	var lines := text.replace("\r", "").strip_edges().split("\n")
	height = lines.size()
	width = lines[0].length()
	var covering := FileAccess.get_file_as_string("res://data/floors/%s_ground.txt" % id) \
		.replace("\r", "").strip_edges().split("\n")
	for y in height:
		for x in width:
			var symbol := lines[y][x] if x < lines[y].length() else "#"
			var cell := Vector2i(x, y)
			if OBJECTS.has(symbol):
				objects[cell] = OBJECTS[symbol]
			match symbol:
				"@": spawn = cell
				"s": seats.append(cell)
				"w": walker_spots.append(cell)
				"a", "b": key_spots[symbol] = cell
			var ground := covering[y][x] if y < covering.size() and x < covering[y].length() else "."
			grounds[cell] = GROUNDS.get(ground, "floor")
	astar.region = Rect2i(0, 0, width, height)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL, CELL) / 2.0
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for cell in objects:
		astar.set_point_solid(cell)


func block(cell: Vector2i) -> void:
	blocked[cell] = true
	astar.set_point_solid(cell)


func unblock(cell: Vector2i) -> void:
	blocked.erase(cell)
	astar.set_point_solid(cell, objects.has(cell))


func is_solid(cell: Vector2i) -> bool:
	return cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height \
		or objects.has(cell) or blocked.has(cell)


func rect_free(rect: Rect2) -> bool:
	var from := Vector2i((rect.position / CELL).floor())
	var to := Vector2i(((rect.end - Vector2(0.01, 0.01)) / CELL).floor())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if is_solid(Vector2i(x, y)):
				return false
	return true


func center(cell: Vector2i) -> Vector2:
	return Vector2(cell * CELL) + Vector2(CELL, CELL) / 2.0


func cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor())


func pixel_size() -> Vector2:
	return Vector2(width, height) * CELL


## Is there a wall (with or without something hanging on it) in this cell?
func is_wall(cell: Vector2i) -> bool:
	return cell.y >= height or WALLS.has(objects.get(cell, ""))


## All cells with the given object.
func cells_of(object: String) -> Array:
	var result: Array = []
	for cell in objects:
		if objects[cell] == object:
			result.append(cell)
	return result


## Free cells next to a cell.
func free_neighbours(cell: Vector2i) -> Array:
	var result: Array = []
	for step in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		if not is_solid(cell + step):
			result.append(cell + step)
	return result


## Path (list of pixel points) from one free cell to the target cell or next to it.
func path_to(from: Vector2i, target: Vector2i) -> PackedVector2Array:
	var goals: Array = [target] if not is_solid(target) else free_neighbours(target)
	var best := PackedVector2Array()
	for goal in goals:
		var path := astar.get_point_path(from, goal)
		if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
			best = path
	return best


func random_free_cell() -> Vector2i:
	for _i in 100:
		var cell := Vector2i(randi_range(1, width - 2), randi_range(1, height - 2))
		if not is_solid(cell):
			return cell
	return spawn
