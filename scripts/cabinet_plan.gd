extends RefCounted
## The hero's own office inside a floor plan. A plan keeps free room for the largest office; here
## the office of the bought size is put into it, with its work stations. Only cells of that room
## and its walls change, so a bigger office or a new station never moves anything else.
##
## The room is read from plan["cabinet"]:
##   "area": Rect2i, the inside of the largest office; "door": Vector2i, its one doorway;
##   "anchor_left": the office grows away from this side, which holds the door;
##   "top": it stands against the upper wall of the building (windows behind the desk).
## Stations stand along the upper and lower wall of the room, the rows between stay free. The
## places are counted from the door's side, so what is installed stays put when the room grows.

const WIDTH := 20
# the station ids (object names of floor_map) and their letters in a plan
const STATIONS := {"phone": "h", "sort_table": "T", "printer": "O", "copier": "X", "coffee": "F", "stamp_desk": "t"}
# columns of the room per floor and office level
const WIDTHS := [[3, 4, 5], [3, 4, 5], [3, 4, 5], [3, 4, 5], [4, 5, 6]]
# what the hero keeps there: of the floor, then what a better office adds
const OWN := [["n", "B", "u"], ["n", "P", "u"], ["n", "U", "P"], ["n", "p", "U", "g"], ["n", "p", "i", "g"]]
const BETTER := [["j", "q"], ["J", "x", "L"]]
const ART := ["knom", "knom", "dwam", "dabm", "abdm"]
# what is stored in the part of the room a smaller office does not use
const STORED := ["BBByU", "BBUyP", "BUUyP", "UUBpP", "UppPB"]


## The widest office a floor can ever have.
static func room_width(floor_level: int) -> int:
	return WIDTHS[floor_level][-1]


## A copy of the plan with the office furnished. config: {"level": 0..2, "stations": [ids]},
## both may be missing. Adds "office" (Rect2i of the inside), "door" and "slots" (the places for
## stations at this level, in the order they are filled).
static func apply(plan: Dictionary, floor_level: int, config: Dictionary) -> Dictionary:
	var result := plan.duplicate()
	if not plan.has("cabinet"):
		result.merge({"office": Rect2i(), "door": Vector2i(-1, -1), "slots": []}, true)
		return result
	var room: Dictionary = plan["cabinet"]
	var area: Rect2i = room["area"]
	var door: Vector2i = room["door"]
	var level: int = clampi(int(config.get("level", 0)), 0, Balance.CABINET_SLOTS.size() - 1)
	var wide: int = mini(WIDTHS[floor_level][level], area.size.x)
	var grid: Array = plan["lines"].map(func(line): return Array(line.split("")))
	var marks: Array = plan["decor"].map(func(line): return Array(line.split("")))
	var column := func(i: int) -> int:
		return area.position.x + i if room["anchor_left"] else area.end.x - 1 - i
	var against_top: bool = room["top"]
	var back: int = area.position.y if against_top else area.end.y - 1
	var front: int = area.end.y - 1 if against_top else area.position.y
	# the part of the room this size does not use is walled off; things are stored behind the
	# wall, out of anybody's way
	var chance := RandomNumberGenerator.new()
	chance.seed = int(room.get("seed", 1))
	for i in range(wide, area.size.x):
		var x: int = column.call(i)
		for y in range(area.position.y - 1, area.end.y + 1):
			var stored: bool = i > wide and area.has_point(Vector2i(x, y))
			grid[y][x] = STORED[floor_level][chance.randi_range(0, 4)] if stored else "#"
			marks[y][x] = "."
	var left: int = column.call(0) if room["anchor_left"] else column.call(wide - 1)
	var office := Rect2i(left, area.position.y, wide, area.size.y)
	# places along the two walls; the one before the door stays free
	var desk := Vector2i(column.call(1), back)
	var places: Array = []
	for i in area.size.x:
		for y in [back, front]:
			var cell := Vector2i(column.call(i), y)
			if cell != desk and (cell - door).length_squared() != 1:
				places.append(cell)
	var capacity: int = Balance.CABINET_SLOTS[level]
	var slots: Array = places.slice(0, capacity)
	grid[desk.y][desk.x] = "M"
	var installed: Array = []
	for id in config.get("stations", []):
		if STATIONS.has(id) and not id in installed and installed.size() < slots.size():
			var cell: Vector2i = slots[installed.size()]
			grid[cell.y][cell.x] = STATIONS[id]
			installed.append(id)
	chance.seed = int(room.get("seed", 1)) + 1
	for i in range(installed.size(), slots.size()):  # a free place is marked on the floor
		marks[slots[i].y][slots[i].x] = "E"
	# the hero's own things on whatever is left
	var rest: Array = places.slice(capacity).filter(func(cell): return office.has_point(cell))
	var things: Array = OWN[floor_level].duplicate()
	for step in level:
		things.append_array(BETTER[step])
	for cell in rest:
		if things.is_empty():
			break
		grid[cell.y][cell.x] = things.pop_front()
	_light_and_walls(grid, marks, office, room, floor_level, level, chance)
	result["lines"] = grid.map(func(row): return "".join(row))
	result["decor"] = marks.map(func(row): return "".join(row))
	result["office"] = office
	result["door"] = door
	result["slots"] = slots
	return result


## Windows, the rug, pictures and the hero's name by the door.
static func _light_and_walls(grid: Array, marks: Array, office: Rect2i, room: Dictionary, floor_level: int,
		level: int, chance: RandomNumberGenerator) -> void:
	var height := grid.size()
	var door: Vector2i = room["door"]
	if room["top"] and floor_level < 4:
		for i in [1, 3]:
			if i < office.size.x:
				grid[0][office.position.x + i] = "V"
	# a window in the side wall when the room reaches the side of the building
	for side in [[office.position.x - 1, 0], [office.end.x, WIDTH - 1]]:
		if side[0] == side[1] and side[0] != door.x:
			var y := office.position.y + 1
			if y < height - 1:
				grid[y][side[0]] = "<"
	var middle := office.position + office.size / 2
	marks[middle.y][middle.x] = "I" if level == 0 else "V"
	if level == 2:
		var lamp := Vector2i(office.position.x + 1, middle.y)
		if lamp != middle:
			marks[lamp.y][lamp.x] = "3" if floor_level >= 3 else "1"
	# pictures on the wall behind, where it shows its face
	var faces: Array = []
	var wall_row := office.position.y - 1
	for x in range(office.position.x, office.end.x):
		if grid[wall_row][x] == "#" and grid[wall_row + 1][x] != "#":
			faces.append(x)
	var count := 1 + level + int(floor_level >= 2)
	var art: String = ART[floor_level]
	var from := chance.randi_range(0, 3)
	for i in mini(count, faces.size()):
		var at := chance.randi_range(0, faces.size() - 1)
		marks[wall_row][faces[at]] = art[(from + i) % art.length()]
		faces.remove_at(at)
	for way in [-1, 1]:  # the name plate beside the door
		var x: int = door.x + way
		if x > 0 and x < WIDTH - 1 and grid[door.y][x] == "#" and door.y + 1 < height and grid[door.y + 1][x] != "#":
			marks[door.y][x] = "q"
			break
