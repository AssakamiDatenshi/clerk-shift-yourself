extends RefCounted
## A floor: collisions, objects, spots and pathfinding. During a run the plan is built from the
## run's seed (scripts/floor_gen.gd); the hand-made plans of data/floors/<id>.txt are used
## without a run and should the generator ever fail.

const Generator := preload("res://scripts/floor_gen.gd")
const Cabinet := preload("res://scripts/cabinet_plan.gd")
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
	"<": "side_window",   # a window in a side wall
}
# letters of data/floors/<floor>_ground.txt: what covers each cell
const GROUNDS := {".": "floor", ",": "carpet", "^": "roof_floor", ":": "parquet", ";": "marble", "=": "kitchen",
	"c": "concrete", "t": "tiles", "m": "meeting_carpet", "d": "deck", "l": "lino", "h": "herringbone"}
# drawn as parts of a wall
const WALLS := ["wall", "window", "board", "clock", "door", "sign", "side_window"]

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
var decor: Array = []          # rows of decoration letters (see office_view.gd)
var office := Rect2i()         # the inside of the hero's office
var cabinet_door := Vector2i(-1, -1)        # its one doorway
var cabinet_cells: Array[Vector2i] = []     # its inside, for the size the run has bought
var cabinet_slots: Array[Vector2i] = []     # places for work stations, in the order they are filled
var generated := false


func load_floor(id: String) -> void:
	var plan := {}
	var level := id.get_slice("_", 1).to_int() - 1
	if GameState.run.has("seed") and level >= 0 and level < Generator.Check.HEIGHTS.size():
		plan = Generator.layout(level, int(GameState.run["seed"]))
		if plan.is_empty():
			push_warning("No playable plan for %s, the hand-made one is used" % id)
	generated = not plan.is_empty()
	if plan.is_empty():
		plan = hand_made(id)
	plan = Cabinet.apply(plan, clampi(level, 0, Cabinet.WIDTHS.size() - 1), GameState.run.get("cabinet", {}))
	office = plan["office"]
	cabinet_door = plan["door"]
	cabinet_slots.assign(plan["slots"])
	cabinet_cells.clear()
	for y in range(office.position.y, office.end.y):
		for x in range(office.position.x, office.end.x):
			cabinet_cells.append(Vector2i(x, y))
	decor = plan["decor"]
	var lines: Array = plan["lines"]
	var covering: Array = plan["ground"]
	height = lines.size()
	width = lines[0].length()
	for y in height:
		for x in width:
			var symbol: String = lines[y][x] if x < lines[y].length() else "#"
			var cell := Vector2i(x, y)
			if OBJECTS.has(symbol):
				objects[cell] = OBJECTS[symbol]
			match symbol:
				"@": spawn = cell
				"s": seats.append(cell)
				"w": walker_spots.append(cell)
				"a", "b": key_spots[symbol] = cell
			var ground: String = covering[y][x] if y < covering.size() and x < covering[y].length() else "."
			grounds[cell] = GROUNDS.get(ground, "floor")
	astar.region = Rect2i(0, 0, width, height)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL, CELL) / 2.0
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for cell in objects:
		astar.set_point_solid(cell)


## A fixed plan of data/floors, with its room for the hero's office from cabinets.json.
static func hand_made(id: String) -> Dictionary:
	var plan := {"lines": _rows(id, ""), "ground": _rows(id, "_ground"), "decor": _rows(id, "_decor")}
	var rooms: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/floors/cabinets.json"))
	if rooms is Dictionary and rooms.has(id):
		var room: Dictionary = rooms[id]
		var area: Array = room["area"]
		plan["cabinet"] = {"area": Rect2i(area[0], area[1], area[2], area[3]),
			"door": Vector2i(room["door"][0], room["door"][1]), "anchor_left": room["anchor_left"], "top": room["top"],
			"seed": 1}
	return plan


## The rows of a hand-made plan file.
static func _rows(id: String, part: String) -> Array:
	var path := "res://data/floors/%s%s.txt" % [id, part]
	if not FileAccess.file_exists(path):
		return []
	return Array(FileAccess.get_file_as_string(path).replace("\r", "").strip_edges().split("\n"))


static func is_wall_letter(letter: String) -> bool:
	return WALLS.has(OBJECTS.get(letter, ""))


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
		if not is_solid(cell) and not office.has_point(cell) and cell != cabinet_door:  # nobody strolls in there
			return cell
	return spawn
