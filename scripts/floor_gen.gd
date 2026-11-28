extends RefCounted
## Builds the floors of a run. A floor is put together from rooms: which rooms stand where,
## how wide they are, what stands in them, where the hero's office is, the mirroring and the
## decorations all come from the seed of the run and the level, so one run always sees the
## same floor and a new run sees another one. Every plan is checked (scripts/floor_check.gd);
## a plan that cannot be played is thrown away and the next variation of the seed is tried.
## When none passes, scripts/floor_map.gd takes the hand-made plan of data/floors.
##
## A plan is {"lines", "ground", "decor": rows of letters as in data/floors, "cabinet": the free
## room for the hero's office (see scripts/cabinet_plan.gd), "attempts": int}. The office itself
## is put into it afterwards, so its size and stations change nothing else on the floor.

const Check := preload("res://scripts/floor_check.gd")
const Cabinet := preload("res://scripts/cabinet_plan.gd")
const ATTEMPTS := 80
const W := 20
const OFFICE_ROWS := [3, 3, 3, 4, 3]      # rows of it when it stands at the bottom
# what covers the floor of each room, per level (letters of FloorMap.GROUNDS)
const COVER := [
	{"lobby": "l", "archive": "c", "kitchen": "=", "copy": "t", "open": ".", "corridor": "c", "office": ":"},
	{"lobby": "l", "canteen": "=", "keyroom": ",", "service": "t", "open": ".", "corridor": ".", "office": ":"},
	{"lobby": ":", "canteen": "=", "meeting": "m", "service": "l", "open": ",", "corridor": ".", "office": "h"},
	{"lobby": ";", "canteen": ":", "meeting": "m", "service": "h", "open": ".", "corridor": ",", "office": "h"},
	{"lobby": ";", "canteen": ":", "boss": "h", "meeting": "m", "open": ".", "corridor": ";", "office": "h",
		"roof": "^", "deck": "d"},
]
# decorations (letters of office_view.gd): on walls that show a face, flat on the floor,
# hanging from the ceiling
const WALL_DECOR := ["pfgxhoknrjs", "ockmnsxjwre", "ctawkisjxo", "albdmkwoy", "albyzmdk"]
const FLOOR_DECOR := ["SSDQQUXCBBGJ", "QQCJMSB", "CCJMQ", "MMC", "MMC"]
const HANGING := ["1122", "2", "12", "33", "3"]
const HANGINGS := [6, 5, 5, 4, 4]
const WALL_ITEMS := [6, 7, 8, 9, 7]
const FLOOR_ITEMS := [16, 9, 7, 5, 4]
# letters that are asked about by the action button: they stand apart from each other
const PROMPTS := "SMRECKXhOFtTH"
const SOLID_WALLS := "#VNYIZ<G~"
const ONCE := "MEXFHhOtK"       # a floor never has two of these
const USED := "MESXnTCFHhORtWK" # pieces the hero must get to: two cells beside them stay free

static var _cache: Dictionary = {}

var level := 0
var rng := RandomNumberGenerator.new()
var height := 14
var grid: Array = []
var ground: Array = []
var decor: Array = []
var kept: Dictionary = {}      # cells that must stay free: doors and the ways to them
var office := Rect2i()          # the room kept free for the hero's office
var cabinet: Dictionary = {}
var office_top := false
var rooms: Array = []          # {"kind", "rect", "back": row of the wall the room leans on}
var seated := 0                # ordinary colleagues placed in a seat so far
var keys_left: Array = ["a", "b"]
var why := ""              # why this variation cannot be built
var failed := false


# ---------------------------------------------------------------- entry

## The plan of a floor for a run, remembered; {} when no variation could be played.
static func layout(at_level: int, run_seed: int) -> Dictionary:
	var id := "%d:%d" % [run_seed, at_level]
	if not _cache.has(id):
		if _cache.size() > 40:
			_cache.clear()
		_cache[id] = generate(at_level, run_seed)
	return _cache[id]


## The same without the memory (for checks). reasons collects why variations were refused.
static func generate(at_level: int, run_seed: int, reasons: Dictionary = {}) -> Dictionary:
	var script: GDScript = load("res://scripts/floor_gen.gd")
	for attempt in ATTEMPTS:
		var maker: RefCounted = script.new()
		var plan: Dictionary = maker.build(at_level, hash("floor %d %d %d" % [run_seed, at_level, attempt]))
		var trouble: String = maker.why
		if not plan.is_empty():
			var found := playable(at_level, plan)
			if found.is_empty():
				plan["attempts"] = attempt + 1
				return plan
			trouble = found[0]
		reasons[trouble.get_slice(" at ", 0)] = int(reasons.get(trouble.get_slice(" at ", 0), 0)) + 1
	return {}


## Is a plan good? Looked at with the largest office and every station: the office is a walled
## room with one door, so what is inside it changes nothing outside (tests/check_floorgen tries
## every size of it).
static func playable(at_level: int, plan: Dictionary) -> Array:
	var ready: Dictionary = Cabinet.apply(plan, at_level, {"level": 2, "stations": Cabinet.STATIONS.keys()})
	var found: Array = Check.problems(at_level, ready["lines"], ready["office"], ready["door"])
	if found.is_empty():
		# the same work must not take much longer on one layout than on another
		var walk := Check.walk_length(at_level, plan["lines"])
		if walk > float(Balance.FLOOR_WALK_LIMIT[at_level]):
			found.append("long walks at %.1f cells" % walk)
	return found


## One variation; {} when the rooms do not fit together.
func build(at_level: int, variation: int) -> Dictionary:
	level = at_level
	rng.seed = variation
	height = Check.HEIGHTS[level]
	for y in height:
		grid.append([])
		ground.append([])
		decor.append([])
		for x in W:
			var edge: bool = x == 0 or y == 0 or x == W - 1 or y == height - 1
			grid[y].append("#" if edge else ".")
			ground[y].append(COVER[level]["open"])
			decor[y].append(".")
	if level == 4:
		_roof_floor()
	else:
		_office_floor()
	if failed:
		return {}
	_fill_in()
	if failed:
		return {}
	_repair()
	_walkers()
	_windows()
	_decorate()
	if rng.randf() < 0.5:
		_mirror()
	var lines: Array = []
	var covering: Array = []
	var marks: Array = []
	for y in height:
		lines.append("".join(grid[y]))
		covering.append("".join(ground[y]))
		marks.append("".join(decor[y]))
	cabinet["seed"] = variation & 0x7fffffff
	return {"lines": lines, "ground": covering, "decor": marks, "cabinet": cabinet, "attempts": 1}


# ---------------------------------------------------------------- small helpers

func _give_up(reason: String) -> void:
	if not failed:
		why = reason
	failed = true


func _chance(share: float) -> bool:
	return rng.randf() < share


func _pick(list: Variant) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]


func _shuffled(list: Array) -> Array:
	var result := list.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: Variant = result[i]
		result[i] = result[j]
		result[j] = held
	return result


func _inside(cell: Vector2i) -> bool:
	return cell.x > 0 and cell.y > 0 and cell.x < W - 1 and cell.y < height - 1


func _letter(cell: Vector2i) -> String:
	if cell.x < 0 or cell.y < 0 or cell.x >= W or cell.y >= height:
		return "#"
	return grid[cell.y][cell.x]


func _put(cell: Vector2i, letter: String) -> void:
	grid[cell.y][cell.x] = letter


func _can(cell: Vector2i) -> bool:
	return _inside(cell) and grid[cell.y][cell.x] == "." and not kept.has(cell)


func _keep(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			kept[Vector2i(x, y)] = true


func _paint(rect: Rect2i, cover: String) -> void:
	for y in range(maxi(0, rect.position.y), mini(height, rect.end.y)):
		for x in range(maxi(0, rect.position.x), mini(W, rect.end.x)):
			ground[y][x] = cover


func _cells(rect: Rect2i) -> Array:
	var result: Array = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			result.append(Vector2i(x, y))
	return result


func _open(cell: Vector2i) -> bool:
	return _letter(cell) in [".", "w", "@"]


## Is there an object of the given letters, or a seated person, right around a cell?
func _crowded(cell: Vector2i, letter: String) -> bool:
	var prompt := PROMPTS.contains(letter)
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			var other: String = _letter(cell + Vector2i(x, y))
			if other == letter:
				continue
			if prompt and (ONCE.contains(other) or (ONCE.contains(letter) and (PROMPTS.contains(other) 					or other in ["s", "a", "b"]))):
				return true
	return false


## Would a piece here leave the room walkable? Its free side neighbours must stay joined
## around it, so that nothing is closed off and no single gap becomes the only way.
func _harmless(cell: Vector2i) -> bool:
	var ring: Array = []
	for way in Check.RING:
		ring.append(_open(cell + way))
	var runs := 0
	for start in 8:
		if not ring[start] or ring[(start + 7) % 8]:
			continue
		var side := false
		var i: int = start
		while ring[i % 8] and i < start + 8:
			side = side or i % 2 == 1
			i += 1
		if side:
			runs += 1
	return runs <= 1


## Puts one piece into the first suitable cell of the list.
func _place(letter: String, cells: Array) -> bool:
	if ONCE.contains(letter) and _has(letter):
		return true
	for cell in cells:
		if not _can(cell) or _crowded(cell, letter) or not _harmless(cell):
			continue
		var sides := 0
		for way in Check.SIDES:
			sides += int(_open(cell + way))
		if sides < (2 if USED.contains(letter) or PROMPTS.contains(letter) else 1):
			continue
		_put(cell, letter)
		if USED.contains(letter):
			_keep_beside(cell)
		return true
	return false


func _keep_beside(cell: Vector2i) -> void:
	var count := 0
	for way in Check.SIDES:
		if count < 2 and _open(cell + way):
			kept[cell + way] = true
			count += 1


## A straight run of equal pieces, anywhere in the given rows of a rectangle.
func _place_run(letter: String, rect: Rect2i, length: int, rows: Array, vertical: bool = false) -> bool:
	var step := Vector2i.DOWN if vertical else Vector2i.RIGHT
	var starts: Array = []
	for y in rows:
		var row: Array = []
		for x in range(rect.position.x, rect.end.x):
			row.append(Vector2i(x, y))
		starts.append_array(_shuffled(row))
	for start in starts:
		var run: Array = []
		for i in length:
			var cell: Vector2i = start + step * i
			if rect.has_point(cell) and _can(cell) and not _crowded(cell, letter):
				run.append(cell)
		if run.size() < length:
			continue
		for cell in run:
			_put(cell, letter)
		if USED.contains(letter):
			for cell in [run[0], run[-1]]:
				_keep_beside(cell)
		return true
	return false


## The cells of a room along its walls: the wall it leans on first, then the sides.
func _walls(room: Dictionary) -> Array:
	var rect: Rect2i = room["rect"]
	var back: Array = []
	var sides: Array = []
	for x in range(rect.position.x, rect.end.x):
		back.append(Vector2i(x, room["back"]))
	for y in range(rect.position.y, rect.end.y):
		if y != room["back"]:
			sides.append(Vector2i(rect.position.x, y))
			sides.append(Vector2i(rect.end.x - 1, y))
	return _shuffled(back) + _shuffled(sides)


func _anywhere(rect: Rect2i) -> Array:
	return _shuffled(_cells(rect))


## A person at a desk. who: "s" for an ordinary colleague, "a" or "b" for a key person.
func _seat(cell: Vector2i, who: String, desk: String, open_air: bool = false) -> bool:
	var below := cell + Vector2i.DOWN
	if not _can(cell) or not _can(below):
		return false
	for part in [cell, below]:
		for y in [-1, 0, 1]:
			for x in [-1, 0, 1]:
				var other := _letter(part + Vector2i(x, y))
				if ONCE.contains(other):
					return false
	_put(below, desk)
	if not open_air and not _harmless(cell):
		_put(below, ".")
		return false
	_put(cell, who)
	if who == "s":
		seated += 1
	else:
		keys_left.erase(who)
	return true


func _seat_somewhere(rect: Rect2i, who: String, desk: String = "D") -> bool:
	for cell in _anywhere(Rect2i(rect.position, rect.size - Vector2i(0, 1))):
		if _seat(cell, who, desk):
			return true
	return false


# ---------------------------------------------------------------- floors one to four

func _office_floor() -> void:
	var divider: int = _pick([5, 6])
	var corridor := divider + 1
	var mains: Array = [["archive", "kitchen"], ["canteen", "keyroom"], ["canteen", "meeting"], ["canteen", "meeting"]][level]
	var service: String = "copy" if level == 0 else "service"
	var ow: int = Cabinet.room_width(level)
	office_top = _chance(0.55)
	var top: Array = ["lobby"]
	var below: Array = []
	if office_top:
		var chosen: String = _pick(mains)
		top.append("office")
		top.append(chosen)
		below = [mains[0] if chosen == mains[1] else mains[1], service]
	else:
		top.append_array(mains)
		below = [service]
	top = _shuffled(top)
	# widths of the three upper rooms: 18 cells less two walls
	var widths := {}
	if office_top:
		var other: String = top.filter(func(kind): return kind != "lobby" and kind != "office")[0]
		var least := 5 if other in ["canteen", "meeting", "kitchen", "archive"] else 4
		var lobby := rng.randi_range(4, maxi(4, mini(7, 16 - ow - least)))
		widths = {"office": ow, "lobby": lobby, other: 16 - ow - lobby}
	else:
		var lobby := rng.randi_range(4, 6)
		var first := rng.randi_range(5, 16 - lobby - 5)
		widths = {"lobby": lobby, mains[0]: first, mains[1]: 16 - lobby - first}
	_paint(Rect2i(0, 0, W, height), COVER[level]["open"])
	_paint(Rect2i(0, corridor - 1, W, 2), COVER[level]["corridor"])
	_keep(Rect2i(1, corridor, 18, 1))
	var x := 1
	for i in top.size():
		var kind: String = top[i]
		var rect := Rect2i(x, 1, widths[kind], divider - 1)
		x = rect.end.x
		if i < top.size() - 1:
			var glass: bool = level > 0 and _chance(0.35)
			for y in range(1, divider):
				_put(Vector2i(x, y), "G" if glass else "#")
			_put(Vector2i(x, divider), "#")
			_paint(Rect2i(x, 0, 1, divider + 1), COVER[level][kind])
			x += 1
		_top_room(kind, rect, divider)
	_bottom(below, divider, corridor)


## One room of the upper band with its doorway in the dividing wall.
func _top_room(kind: String, rect: Rect2i, divider: int) -> void:
	_paint(Rect2i(rect.position.x, 0, rect.size.x, divider), COVER[level][kind])
	var glass: bool = level > 0 and _chance(0.55 if kind == "office" else 0.2)
	if kind == "office":
		for x in range(rect.position.x, rect.end.x):
			_put(Vector2i(x, divider), "G" if glass else "#")
		_office_room(rect, true, _chance(0.5), Vector2i(-1, divider))
		return
	for x in range(rect.position.x, rect.end.x):
		_put(Vector2i(x, divider), "G" if glass else "#")
	var door := 2
	if kind == "lobby":
		door = rng.randi_range(2, rect.size.x)
	elif rect.size.x > 4:
		door = _pick([2, 2, 3])
	var from := rng.randi_range(rect.position.x, rect.end.x - door)
	for x in range(from, from + door):
		_put(Vector2i(x, divider), ".")
		_paint(Rect2i(x, divider, 1, 1), COVER[level]["corridor"])
	_keep(Rect2i(from, divider, door, 2))
	var room := {"kind": kind, "rect": rect, "back": 1}
	# the way in stays clear up to the second row
	var aisle_from := clampi(from + rng.randi_range(0, door - 2), rect.position.x, rect.end.x - 2)
	if kind != "lobby" and kind != "meeting":
		_keep(Rect2i(aisle_from, 2, 2, divider - 2))
	else:
		_keep(Rect2i(aisle_from, divider - 1, 2, 1))
	rooms.append(room)
	_furnish(room)


## The lower band: the open space with the side rooms and, when it is not upstairs, the
## hero's office in a corner.
func _bottom(below: Array, divider: int, corridor: int) -> void:
	var last := height - 2
	var first := corridor + 1
	var with_office := not office_top
	# side blocks: one room over the whole depth, or two small ones one above the other
	var blocks: Array = []
	for kind in below:
		blocks.append([kind])
	if blocks.size() == 2 and not below.any(func(kind): return kind in ["canteen", "meeting"]) and _chance(0.4):
		blocks = [_shuffled(below)]
	var order: Array = _shuffled(blocks + [["open"]])
	var ow: int = Cabinet.room_width(level)
	if with_office:
		if _chance(0.5):
			order.push_front(["office"])
		else:
			order.push_back(["office"])
	var widths: Array = []
	var walls: Array = []     # 1 when a partition stands after the block
	var used := 0
	for i in order.size():
		var kind: String = order[i][0]
		var wide := 0
		if kind == "office":
			wide = ow
		elif kind != "open":
			wide = rng.randi_range(5, 6)
		widths.append(wide)
		var wall := 0
		if i < order.size() - 1:
			if kind == "office" or order[i + 1][0] == "office":
				wall = 1
			elif _chance(0.45):
				wall = 1
		walls.append(wall)
		used += wide + wall
	# make room for the desks: first narrower side rooms, then fewer partitions
	var open_at := 0
	for i in order.size():
		if order[i][0] == "open":
			open_at = i
	for i in order.size():
		if 18 - used >= 8:
			break
		if widths[i] == 6 and order[i][0] != "office":
			widths[i] = 5
			used -= 1
	for i in order.size():
		if 18 - used >= 8:
			break
		if walls[i] == 1 and order[i][0] != "office" and order[mini(i + 1, order.size() - 1)][0] != "office":
			walls[i] = 0
			used -= 1
	if 18 - used < 7:
		_give_up("does not fit: _bottom 1")
		return
	widths[open_at] = 18 - used
	var x := 1
	var open_rect := Rect2i()
	for i in order.size():
		var kind: String = order[i][0]
		var rect := Rect2i(x, first, widths[i], last - first + 1)
		x = rect.end.x
		var wall_x := -1
		if walls[i] == 1:
			wall_x = x
			x += 1
		if kind == "office":
			_bottom_office(rect, wall_x, order.size() - 1 == i)
			continue
		if wall_x >= 0 and order[i + 1][0] != "office":
			_partition(wall_x, first + 1, last)
		if wall_x >= 0:
			_paint(Rect2i(wall_x, first, 1, rect.size.y + 1), COVER[level][kind])
		if kind == "open":
			open_rect = rect
			continue
		_paint(Rect2i(rect.position.x, first, rect.size.x, rect.size.y + 1), COVER[level][kind])
		if order[i].size() == 1:
			var room := {"kind": kind, "rect": rect, "back": last}
			if kind in ["canteen", "meeting"]:
				room["back"] = last if _chance(0.4) else first
			rooms.append(room)
		else:
			var middle := first + rng.randi_range(2, rect.size.y - 3)
			var material: String = "G" if level > 0 and _chance(0.6) else "#"
			var gap := rng.randi_range(rect.position.x, rect.end.x - 2)
			gap = rect.position.x if _chance(0.5) else gap
			for column in range(rect.position.x, rect.end.x):
				if column < gap or column > gap + 1:
					_put(Vector2i(column, middle), material)
			_keep(Rect2i(gap, middle - 1, 2, 3))
			var second: String = order[i][1]
			_paint(Rect2i(rect.position.x, middle, rect.size.x, last - middle + 2), COVER[level][second])
			rooms.append({"kind": kind, "rect": Rect2i(rect.position.x, first, rect.size.x, middle - first),
				"back": middle - 1})
			rooms.append({"kind": second, "rect": Rect2i(rect.position.x, middle + 1, rect.size.x, last - middle),
				"back": last})
	for room in rooms:
		if room["rect"].position.y > divider:
			_furnish(room)
	_open_space(open_rect, true)


## A low wall or a glass partition between two parts of the lower band.
func _partition(x: int, from: int, to: int) -> void:
	var material: String = "G" if level > 0 or _chance(0.3) else "#"
	var gap := rng.randi_range(from, to - 2)
	var short := _chance(0.5)
	for y in range(from + (1 if short else 0), to + 1):
		if y < gap or y > gap + 2:
			_put(Vector2i(x, y), material)
	_keep(Rect2i(x - 1, gap, 3, 3))


## The hero's office in a lower corner. wall_x is the partition after it (-1: it is the last
## block, and the partition of the block before it closes it).
func _bottom_office(rect: Rect2i, wall_x: int, at_right: bool) -> void:
	var rows: int = mini(OFFICE_ROWS[level], rect.size.y - 2)
	var inner := Rect2i(rect.position.x, height - 1 - rows, rect.size.x, rows)
	var side_x := rect.position.x - 1 if at_right else wall_x
	var glass: bool = level > 0 and _chance(0.65)
	var material := "G" if glass else "#"
	for x in range(inner.position.x, inner.end.x):
		_put(Vector2i(x, inner.position.y - 1), material)
	for y in range(inner.position.y - 1, height - 1):
		_put(Vector2i(side_x, y), material)
	_paint(Rect2i(rect.position.x, rect.position.y, rect.size.x, inner.position.y - 1 - rect.position.y),
		COVER[level]["corridor"])
	var door := Vector2i(side_x, inner.position.y + 1)
	if _chance(0.5):  # the door in the wall above
		door = Vector2i(inner.position.x if at_right else inner.end.x - 1, inner.position.y - 1)
	_office_room(inner, false, at_right, door)
	# the corner left above the office
	var above := Rect2i(rect.position.x, rect.position.y, rect.size.x, inner.position.y - 1 - rect.position.y)
	if above.size.y > 0:
		for letter in _shuffled(["P", "n", "m", "P"]).slice(0, 2):
			_place(letter, _walls({"rect": above, "back": above.end.y - 1}))


## Keeps a walled room free for the hero's office and opens its one doorway. In a room against
## the upper wall the doorway is in the wall below (door.y), on the side it grows from.
func _office_room(area: Rect2i, against_top: bool, anchor_left: bool, door: Vector2i) -> void:
	office = area
	if against_top:
		door.x = area.position.x if anchor_left else area.end.x - 1
	_paint(Rect2i(area.position.x - 1, area.position.y - 1, area.size.x + 2, area.size.y + 2), COVER[level]["office"])
	var outward := Vector2i.DOWN
	if not against_top:
		outward = Vector2i.UP if door.y < area.position.y else (Vector2i.LEFT if door.x < area.position.x else Vector2i.RIGHT)
	_put(door, ".")
	_paint(Rect2i(door, Vector2i.ONE), COVER[level]["corridor"])
	var along := Vector2i(outward.y, outward.x).abs()
	for step in [-1, 0, 1]:
		var cell: Vector2i = door + outward + along * step
		if _inside(cell) and not area.grow(1).has_point(cell):
			kept[cell] = true
	kept[door] = true
	for cell in _cells(area):  # nothing of the floor stands in the office
		kept[cell] = true
	cabinet = {"area": area, "door": door, "anchor_left": anchor_left, "top": against_top}


# ---------------------------------------------------------------- rooms

func _furnish(room: Dictionary) -> void:
	var rect: Rect2i = room["rect"]
	var slots := _walls(room)
	match room["kind"]:
		"lobby":
			_lobby(room)
		"canteen", "kitchen":
			_kitchen(room)
		"meeting":
			_meeting(room)
		"keyroom":
			_seat_somewhere(rect, keys_left[0] if not keys_left.is_empty() else "s")
			for letter in ["h"] + _shuffled(["U", "P", "j", "g", "u"]).slice(0, 3):
				_place(letter, _walls(room))
		"archive":
			_archive(room)
			if _chance(0.6):
				_clerk(room)
		"copy":
			for letter in ["X", "y"]:
				_place(letter, _walls(room))
			if not _has("S"):
				_place_run("S", rect, 3, [room["back"]])
			for letter in _shuffled(["y", "B", "n", "l", "B"]).slice(0, 3):
				_place(letter, _walls(room))
			if _chance(0.4):
				_clerk(room)
		"service":
			var needed: Array = ["X", "O"]
			if not _has("h"):
				needed.append("h")
			if level >= 2:
				needed.append("t")
			for letter in _shuffled(needed):
				_place(letter, _walls(room))
			_shelves(room, 2 if rect.size.y > 3 else 1)
			for letter in _shuffled(["y", "B", "n", "l", "P", "e" if level >= 2 else "y"]).slice(0, 3):
				_place(letter, _walls(room))
			if _chance(0.6):
				_clerk(room)
	if slots.is_empty():
		_give_up("does not fit: _furnish 3")


## Somebody who works in one of the side rooms.
func _clerk(room: Dictionary) -> void:
	if seated < Check.SEATS[level] - 5:
		_seat_somewhere(room["rect"], "s")


func _lobby(room: Dictionary) -> void:
	var rect: Rect2i = room["rect"]
	# the elevator in the back wall, the hero starts in front of it
	var columns: Array = _shuffled(range(rect.position.x, rect.end.x))
	var done := false
	for x in columns:
		var at := Vector2i(x, 1)
		var start := Vector2i(x, 2)
		if _can(at) and _inside(start) and _letter(start) == ".":
			_put(at, "E")
			_put(start, "@")
			_keep(Rect2i(x, 2, 1, 2))
			_keep_beside(at)
			done = true
			break
	if not done:
		_give_up("does not fit: _lobby 4")
		return
	# the reception desk, usually somebody behind it
	if level > 0 or _chance(0.6):
		var who := "s"
		if level > 0 and _chance(0.4) and not keys_left.is_empty():
			who = keys_left[0]
		_seat_somewhere(Rect2i(rect.position.x, 2, rect.size.x, rect.size.y - 1), who, "r" if _chance(0.75) else "D")
	var things: Array = [["u", "n", "P", "n", "B"], ["u", "n", "P", "J", "J", "p"], ["n", "P", "J", "u", "i", "P"],
		["n", "p", "J", "J", "L", "j", "g"]][level]
	for letter in _shuffled(things).slice(0, rng.randi_range(3, 5)):
		_place(letter, _walls(room))
	if not _has("n"):
		_place("n", _walls(room))


## Canteens and kitchens: the counter with room for a queue before it, the machines, tables.
func _kitchen(room: Dictionary) -> void:
	var rect: Rect2i = room["rect"]
	var back: int = room["back"]
	if room["kind"] == "canteen":
		var ahead := 1 if back == rect.position.y else -1
		if not _place_run("C", rect, 3, [back]):
			if not _place_run("C", Rect2i(rect.position.x, rect.position.y, 1, rect.size.y), 3,
					[rect.position.y, rect.position.y + 1], true) and not _place_run("C",
					Rect2i(rect.end.x - 1, rect.position.y, 1, rect.size.y), 3, [rect.position.y, rect.position.y + 1], true):
				_give_up("does not fit: _kitchen 5")
				return
		for cell in _cells(rect):  # the queue stands here
			if _letter(cell) == "C":
				var row := Vector2i(cell.x, cell.y + ahead)
				if row.y == back or not rect.has_point(row):
					continue
				_keep(Rect2i(row, Vector2i.ONE))
	var machines: Array = ["F", "H", "f", "k"]
	for letter in _shuffled(machines):
		_place(letter, _walls(room))
	var middle := Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 2))
	for i in rng.randi_range(1, 2):
		_place("o", _anywhere(middle))
	for letter in _shuffled(["P", "v", "n", "m", "P"]).slice(0, rng.randi_range(1, 3)):
		_place(letter, _walls(room))


func _meeting(room: Dictionary) -> void:
	var rect: Rect2i = room["rect"]
	var rows: Array = []
	for y in range(rect.position.y + 1, rect.end.y - 1):
		rows.append(y)
	if rows.is_empty():
		rows.append(rect.position.y)
	# a free column stays on each side of the table when the room is wide enough
	var inner := Rect2i(rect.position.x + 1, rect.position.y, rect.size.x - 2, rect.size.y)
	var long := 4
	if not _place_run("R", inner, 4, _shuffled(rows)) and not _place_run("R", rect, long, _shuffled(rows)) \
			and not _place_run("R", rect, 3, _shuffled(rows)):
		_give_up("does not fit: _meeting 6")
		return
	if level == 2 and _chance(0.3) and not _has("t"):
		_place("t", _walls(room))
	for letter in _shuffled(["z", "P", "i" if level >= 2 else "z", "j", "q", "P"]).slice(0, rng.randi_range(2, 4)):
		_place(letter, _walls(room))


func _archive(room: Dictionary) -> void:
	var rect: Rect2i = room["rect"]
	if level == 0:
		var rows: Array = range(rect.position.y + 1, rect.end.y)
		if not _place_run("T", rect, 3, _shuffled(rows)):
			_place_run("T", rect, 2, _shuffled(rows))
	_shelves(room, rng.randi_range(2, 3))
	for letter in _shuffled(["B", "A", "x", "B", "l", "B"]).slice(0, rng.randi_range(3, 4)):
		_place(letter, _walls(room))


## Rows of archive shelves.
func _shelves(room: Dictionary, count: int) -> void:
	var rect: Rect2i = room["rect"]
	var back: int = room["back"]
	var placed := 0
	var longest := mini(rect.size.x, rng.randi_range(3, 5))
	for length in range(longest, 1, -1):
		if _place_run("S", rect, length, [back]):
			placed = 1
			break
	var rows: Array = _shuffled(range(rect.position.y, rect.end.y))
	for y in rows:
		if placed >= count:
			break
		if absi(y - back) < 2:
			continue
		if _place_run("S", rect, rng.randi_range(2, 3), [y]):
			placed += 1


## Desks in the given rows, each with a chair held behind it.
func _desks(rect: Rect2i, pairs: Array, style: int, shift: int) -> Array:
	var desks: Array = []
	for i in pairs.size():
		for column in rect.size.x:
			var take := false
			match style:
				0:
					take = (column + shift) % 2 == 0
				1:
					take = (column + shift) % 3 != 2
				2:
					take = (column + shift) % 4 != 3
				3:
					take = (column + i + shift) % 2 == 0
				_:
					take = (column + shift) % 6 != 5
			if not take:
				continue
			var cell := Vector2i(rect.position.x + column, pairs[i])
			var below := cell + Vector2i.DOWN
			if not _can(cell) or not _can(below):
				continue
			var near := false
			for part in [cell, below]:
				for y in [-1, 0, 1]:
					for x in [-1, 0, 1]:
						near = near or ONCE.contains(_letter(part + Vector2i(x, y)))
			if near or not _harmless(below):
				continue
			_put(below, "D")
			if _harmless(cell):
				_put(cell, "_")     # a chair held for somebody
				desks.append(cell)
			else:
				_put(below, ".")
	return desks


## Rows of desks. The people the rooms have not taken sit here, the other desks stand empty.
func _open_space(rect: Rect2i, with_extras: bool) -> void:
	if rect.size.x < 3:
		_give_up("does not fit: _open_space 7")
		return
	var top := rect.position.y
	var pairs: Array = []      # rows of the seats
	if rect.size.y >= 6:
		pairs = [top + 1, top + 4] if _chance(0.5) else [top, top + 3]
	elif rect.size.y >= 5:
		pairs = [top, top + 3]
	else:
		pairs = [top + rect.size.y - 2]
	var wanted: Array = keys_left.duplicate()
	for i in Check.SEATS[level] - seated:
		wanted.append("s")
	# the airy rows of desks first, then ever denser ones until everybody has a place
	var styles := _shuffled([0, 1, 2, 3]) + [1, 2, 4]
	var shift := rng.randi_range(0, 3)
	var desks: Array = []
	for style in styles:
		desks = _desks(rect, pairs, style, shift)
		if desks.size() >= wanted.size():
			break
		for cell in desks:
			_put(cell, ".")
			_put(cell + Vector2i.DOWN, ".")
		desks = []
	if desks.size() < wanted.size():
		_give_up("does not fit: desks")
		return
	var order := _shuffled(desks)
	for i in order.size():
		if i < wanted.size():
			_put(order[i], wanted[i])
		else:
			_put(order[i], ".")
			if _chance(0.25):  # a free place may go without a desk
				_put(order[i] + Vector2i.DOWN, ".")
	seated = Check.SEATS[level]
	keys_left = []
	if not with_extras:
		return
	var extras: Array = [["n", "U", "P", "b"], ["n", "P", "o", "z"], ["n", "P", "e", "U"], ["n", "p", "U", "L", "e"],
		["n", "P"]][level]
	for letter in _shuffled(extras).slice(0, rng.randi_range(2, 3)):
		if letter != "b":
			_place(letter, _walls({"rect": rect, "back": rect.end.y - 1}))


func _has(letter: String) -> bool:
	return grid.any(func(row): return row.has(letter))


## Whatever a floor must have and no room took gets a place along some wall.
func _fill_in() -> void:
	var needed: Array = ["X", "S", "n"]
	if level >= 1:
		needed.append_array(["F", "H", "h", "O"])
	if level >= 2:
		needed.append("t")
	for letter in needed:
		if _has(letter):
			continue
		var cells: Array = []
		for y in range(1, height - 1):
			for x in range(1, W - 1):
				var cell := Vector2i(x, y)
				if office.has_point(cell):
					continue
				if SOLID_WALLS.contains(_letter(cell + Vector2i.LEFT)) or SOLID_WALLS.contains(_letter(cell + Vector2i.RIGHT)) \
						or SOLID_WALLS.contains(_letter(cell + Vector2i.UP)) or y == height - 2:
					cells.append(cell)
		var rest: Array = []
		for y in range(2, height - 1):
			for x in range(1, W - 1):
				if not office.has_point(Vector2i(x, y)):
					rest.append(Vector2i(x, y))
		if not _place(letter, _shuffled(cells)) and not _place(letter, _shuffled(rest)):
			_give_up("does not fit: _fill_in 9")
			return


## Takes spare furniture away where it closes something in, or leaves it behind a single gap
## that one colleague could fill.
func _repair() -> void:
	for attempt in 40:
		var around := _tight_spot()
		if around.is_empty():
			return
		var spare: Array = []
		for cell in around:
			for way in Check.SIDES:
				var other: Vector2i = cell + way
				if _inside(other) and _spare(other) and not spare.has(other):
					spare.append(other)
		if spare.is_empty():
			return
		_put(_pick(spare), ".")


func _spare(cell: Vector2i) -> bool:
	var letter := _letter(cell)
	if "PBujoqzieglmpAvUJLyfk".contains(letter):
		return true
	if letter == "D":
		return not _letter(cell + Vector2i.UP) in ["s", "a", "b"]
	if letter == "n" or letter == "S":
		var count := 0
		for row in grid:
			count += row.count(letter)
		return count > 1
	return false


## The open cells around the first place that is not right; empty when all is well.
func _tight_spot() -> Array:
	var free := PackedByteArray()
	free.resize(W * height)
	var start := Vector2i.ZERO
	var objects := {}
	var seats: Array = []
	for y in height:
		for x in W:
			var letter: String = grid[y][x]
			if letter == "." or letter == "@" or letter == "w":
				free[y * W + x] = 1
				if letter == "@":
					start = Vector2i(x, y)
			elif letter in ["s", "a", "b"]:
				seats.append(Vector2i(x, y))
			elif USED.contains(letter):
				objects[Vector2i(x, y)] = letter
	var reach := Check._walk(free, start, Vector2i(-1, -1))
	var lost: Array = []
	for i in free.size():
		if free[i] == 1 and reach[i] == 0:
			lost.append(Vector2i(i % W, i / W))
	if not lost.is_empty():
		return lost
	var targets: Array = []
	var done := {}
	for cell in objects:
		if done.has(cell):
			continue
		var beside: Array = []
		var around: Array = []
		for part in Check._group(objects, cell):
			done[part] = true
			for way in Check.SIDES:
				around.append(part + way)
				if Check._at(free, part + way) and not beside.has(part + way):
					beside.append(part + way)
		if beside.size() < 2:
			return around
		targets.append(beside)
	for seat in seats:
		var beside: Array = []
		var around: Array = []
		for way in Check.RING:
			around.append(seat + way)
			if Check._at(free, seat + way):
				beside.append(seat + way)
		if beside.size() < 2:
			return around
		targets.append(beside)
	for closed in Check._cuts(free, start):
		if closed == start:
			continue
		var open := Check._walk(free, start, closed)
		for beside in targets:
			if not beside.any(func(cell): return Check._at(open, cell)):
				var area: Array = [closed]
				for j in free.size():
					if free[j] == 1 and open[j] == 0:
						area.append(Vector2i(j % W, j / W))
				return area
	return []


# ---------------------------------------------------------------- the top floor

func _roof_floor() -> void:
	office_top = false
	_paint(Rect2i(0, 0, W, 4), COVER[4]["roof"])
	for x in W:
		grid[0][x] = "~"
	for y in range(1, 4):
		grid[y][0] = "~"
		grid[y][W - 1] = "~"
	# the three rooms under the terrace
	var order: Array = _shuffled(["lobby", "boss", "canteen"])
	var widths := {"lobby": 5, "boss": 6, "canteen": 5}
	if _chance(0.35):
		widths = {"lobby": 4, "boss": 7, "canteen": 5}
	var x := 1
	var spans := {}
	for i in order.size():
		var kind: String = order[i]
		var rect := Rect2i(x, 5, widths[kind], 4)
		spans[kind] = rect
		x = rect.end.x
		_paint(Rect2i(rect.position.x, 4, rect.size.x, 5), COVER[4][kind])
		if i < order.size() - 1:
			var glass: bool = kind == "boss" or order[i + 1] == "boss"
			for y in range(5, 9):
				_put(Vector2i(x, y), "G" if glass else "#")
			_put(Vector2i(x, 4), "#")
			_put(Vector2i(x, 9), "#")
			_paint(Rect2i(x, 4, 1, 6), COVER[4][kind])
			x += 1
	# the walls to the terrace and to the corridor
	for kind in order:
		var rect: Rect2i = spans[kind]
		for row in [4, 9]:
			var glass: bool = kind == "boss" or (row == 4 and _chance(0.4))
			# every room opens both to the terrace and to the corridor, so there is always a way round
			for column in range(rect.position.x, rect.end.x):
				_put(Vector2i(column, row), "G" if glass else "#")
			var door := 2 if row == 4 or kind == "boss" else rng.randi_range(2, 3)
			var from := rng.randi_range(rect.position.x, rect.end.x - door)
			if kind == "boss":
				from = rect.position.x + (rect.size.x - door) / 2 + (rng.randi_range(-1, 1))
			for column in range(from, from + door):
				_put(Vector2i(column, row), ".")
			_keep(Rect2i(from, row - 1, door, 3))
	_keep(Rect2i(1, 3, 18, 1))
	_keep(Rect2i(1, 10, 18, 1))
	_boss_room(spans["boss"])
	var lobby := {"kind": "lobby", "rect": spans["lobby"], "back": 5}
	_roof_lobby(lobby)
	var kitchen := {"kind": "canteen", "rect": spans["canteen"], "back": 5}
	rooms.append(kitchen)
	_kitchen(kitchen)
	_terrace()
	_roof_bottom()


func _boss_room(rect: Rect2i) -> void:
	var from := rect.position.x + (rect.size.x - 4) / 2
	for i in 4:
		_put(Vector2i(from + i, 7), "W")
	_put(Vector2i(from + 1 + rng.randi_range(0, 1), 6), "K")
	for corner in [Vector2i(rect.position.x, 5), Vector2i(rect.end.x - 1, 5), Vector2i(rect.position.x, 8),
			Vector2i(rect.end.x - 1, 8)]:
		if _chance(0.6):
			_place(_pick(["L", "L", "p", "g"]), [corner])


func _roof_lobby(room: Dictionary) -> void:
	var rect: Rect2i = room["rect"]
	var done := false
	for x in _shuffled(range(rect.position.x, rect.end.x)):
		if _can(Vector2i(x, 5)) and _letter(Vector2i(x, 6)) == ".":
			_put(Vector2i(x, 5), "E")
			_put(Vector2i(x, 6), "@")
			_keep(Rect2i(x, 6, 1, 2))
			_keep_beside(Vector2i(x, 5))
			done = true
			break
	if not done:
		_give_up("does not fit: _roof_lobby 10")
		return
	var who := "s"
	if _chance(0.5) and not keys_left.is_empty():
		who = keys_left[0]
	_seat_somewhere(Rect2i(rect.position.x, 6, rect.size.x, 3), who, "r" if _chance(0.7) else "D")
	for letter in _shuffled(["n", "J", "L", "p", "J", "u"]).slice(0, rng.randi_range(3, 4)):
		_place(letter, _walls(room))


## The terrace: desks in the open air, the lounge, plants. The desks stand well apart, with
## room on both sides.
func _terrace() -> void:
	var people: Array = ["s", "s", "s"]
	if not keys_left.is_empty():
		people.push_front(keys_left[0])
	var places := _shuffled([2, 6, 10, 14])
	for i in mini(people.size(), places.size()):
		var column: int = places[i] + rng.randi_range(0, 2)
		if _seat(Vector2i(column, 1), people[i], "D", true):
			_keep(Rect2i(column - 1, 1, 1, 2))
			_keep(Rect2i(column + 1, 1, 1, 2))
	var deck := rng.randi_range(1, 13)
	_paint(Rect2i(deck, 1, rng.randi_range(5, 6), 3), COVER[4]["deck"])
	var lounge := Rect2i(deck, 1, 6, 1)
	for letter in ["J", "J", "o"]:
		_place(letter, _anywhere(lounge))
	var cells: Array = []
	for column in range(1, W - 1):
		cells.append(Vector2i(column, 1))
	cells = _shuffled(cells)
	for i in rng.randi_range(3, 5):
		_place(_pick(["P", "P", "P", "L", "B", "m"]), _shuffled(cells))


## Corridor with the machines, then the hero's office, the meeting room and the desks.
func _roof_bottom() -> void:
	var ow: int = Cabinet.room_width(4)
	var at_left := _chance(0.5)
	var rows: int = OFFICE_ROWS[4]
	var office_rect := Rect2i(1 if at_left else W - 1 - ow, height - 1 - rows, ow, rows)
	var side_x := office_rect.end.x if at_left else office_rect.position.x - 1
	var rest := 18 - ow - 1
	var meet := 5
	var start := side_x + 1 if at_left else 1
	var meet_first := _chance(0.5)
	var meet_rect := Rect2i(start if meet_first else start + rest - meet, 11, meet, 4)
	var open_rect := Rect2i(start + meet if meet_first else start, 12, rest - meet, 3)
	_paint(Rect2i(0, 10, W, 6), COVER[4]["corridor"])
	_paint(Rect2i(meet_rect.position.x, 11, meet, 5), COVER[4]["meeting"])
	_paint(Rect2i(open_rect.position.x, 12, open_rect.size.x, 4), COVER[4]["open"])
	var glass := _chance(0.75)
	var material := "G" if glass else "#"
	for x in range(office_rect.position.x, office_rect.end.x):
		_put(Vector2i(x, office_rect.position.y - 1), material)
	for y in range(office_rect.position.y - 1, height - 1):
		_put(Vector2i(side_x, y), material)
	var door := Vector2i(side_x, office_rect.position.y + 1)
	if _chance(0.6):
		door = Vector2i(office_rect.end.x - 1 if at_left else office_rect.position.x, office_rect.position.y - 1)
	_office_room(office_rect, false, not at_left, door)
	var meeting := {"kind": "meeting", "rect": meet_rect, "back": height - 2}
	# the table leaves a free column on both sides
	for i in 3:
		_put(Vector2i(meet_rect.position.x + 1 + i, 13), "R")
	# the archive and the machines stand along the corridor
	var lower: Array = []
	for x in range(1, W - 1):
		if _letter(Vector2i(x, 9)) != ".":
			lower.append(Vector2i(x, 11))
	if not _place_run("S", Rect2i(meet_rect.position.x, 11, meet, 1), rng.randi_range(2, 3), [11]):
		_place_run("S", Rect2i(1, 11, 18, 1), 2, [11])
	var ends: Array = [Vector2i(1, 10), Vector2i(18, 10), Vector2i(1, 11), Vector2i(18, 11)]
	for letter in _shuffled(["X", "O", "h", "t"]):
		if not _place(letter, _shuffled(ends)):
			_place(letter, _shuffled(lower))
	_open_space(open_rect, true)
	_place(_pick(["x", "P", "z"]), _walls(meeting))


# ---------------------------------------------------------------- finishing

## Three colleagues on their feet, away from doors, the start and the hero's office.
func _walkers() -> void:
	var cells: Array = []
	for y in range(2, height - 1):
		for x in range(1, W - 1):
			var cell := Vector2i(x, y)
			if _letter(cell) == "." and not office.grow(1).has_point(cell):
				cells.append(cell)
	var taken: Array = []
	for apart in [7, 3, 1]:
		for cell in _shuffled(cells):
			if taken.size() >= Check.WALKERS:
				break
			if taken.all(func(other): return absi(other.x - cell.x) + absi(other.y - cell.y) >= apart):
				taken.append(cell)
	for cell in taken:
		_put(cell, "w")
	if taken.size() < Check.WALKERS:
		_give_up("does not fit: _walkers 12")


## Windows in the outer walls (the top floor has glass and the open sky instead), a clock, a
## board and the like between them.
func _windows() -> void:
	if level < 4:
		var extras: Array = _shuffled(["Y", "N", "I"])
		var step := 3 if level == 0 else 2
		var x := rng.randi_range(1, 2)
		while x < W - 1:
			if grid[0][x] == "#" and not SOLID_WALLS.contains(_letter(Vector2i(x, 1))) \
					and not (office_top and x >= office.position.x and x < office.end.x):
				if not extras.is_empty() and _chance(0.22):
					grid[0][x] = extras.pop_back()
				else:
					grid[0][x] = "V"
				x += step + int(_chance(0.25))
			else:
				x += 1
	# windows in the side walls
	var from_row := 5 if level == 4 else 2
	for x in [0, W - 1]:
		var rows: Array = []
		for y in range(from_row, height - 1):
			var inward := Vector2i(1 if x == 0 else W - 2, y)
			if _open(inward) and grid[y][x] == "#" and not office.grow(1).has_point(inward):
				rows.append(y)
		rows = _shuffled(rows)
		var taken: Array = []
		var most: int = rng.randi_range(0, 1) if level == 0 else rng.randi_range(1, 3)
		for y in rows:
			if taken.size() >= most:
				break
			if taken.all(func(other): return absi(other - y) >= 2):
				taken.append(y)
				grid[y][x] = "<"
	# a few things hung on the walls between the rooms
	var faces: Array = _shuffled(_faces().filter(func(cell): return cell.y > 0))
	var hung: Array = ["N", "Y", "Z" if level < 4 else "N"]
	for i in mini(hung.size(), faces.size()):
		if _chance(0.6):
			_put(faces[i], hung[i])


## Wall cells that show their face: something other than a wall stands in front.
func _faces() -> Array:
	var result: Array = []
	for y in height - 1:
		for x in range(1, W - 1):
			if grid[y][x] == "#" and not SOLID_WALLS.contains(grid[y + 1][x]):
				result.append(Vector2i(x, y))
	return result


func _mark(cell: Vector2i, letter: String) -> bool:
	if decor[cell.y][cell.x] != ".":
		return false
	decor[cell.y][cell.x] = letter
	return true


func _decorate() -> void:
	var faces := _shuffled(_faces())
	var count := 0
	for cell in faces:
		if count >= WALL_ITEMS[level]:
			break
		if not office.grow(1).has_point(cell) and _mark(cell, _pick_letter(WALL_DECOR[level])):
			count += 1
	var floor_cells: Array = []
	var open_cells: Array = []
	for y in range(4 if level == 4 else 1, height - 1):
		for x in range(1, W - 1):
			var cell := Vector2i(x, y)
			if _open(cell) and not office.has_point(cell):
				floor_cells.append(cell)
				open_cells.append(cell)
	floor_cells = _shuffled(floor_cells)
	for i in mini(FLOOR_ITEMS[level], floor_cells.size()):
		_mark(floor_cells[i], _pick_letter(FLOOR_DECOR[level]))
	# lamps hang spread over the floor
	var lamps: Array = []
	for cell in _shuffled(open_cells):
		if lamps.size() >= HANGINGS[level]:
			break
		if cell.y > 2 and lamps.all(func(other): return absi(other.x - cell.x) + absi(other.y - cell.y) >= 6):
			if _mark(cell, _pick_letter(HANGING[level])):
				lamps.append(cell)
	var corridor: int = 10 if level == 4 else -1
	for y in height:
		for x in W:
			if grid[y][x] == "@" and level >= 3:  # the company logo before the elevator
				var logo := Vector2i(x, y + 1)
				if _open(logo):
					decor[logo.y][logo.x] = "L"
	if level == 2 or level == 3:  # a runner along the corridor
		for y in range(5, 9):
			if ground[y][1] == COVER[level]["corridor"] and _chance(0.9) and y >= 6:
				corridor = y
				break
		if corridor >= 0:
			for x in range(2, W - 2):
				if _open(Vector2i(x, corridor)):
					_mark(Vector2i(x, corridor), "N")
	if level == 0:  # pipes run along the dark walls
		var runs := 0
		for cell in faces:
			if runs < 3 and _mark(cell, "p"):
				runs += 1
	if level == 4:
		_roof_decor()


func _pick_letter(letters: String) -> String:
	return letters[rng.randi_range(0, letters.length() - 1)]


func _roof_decor() -> void:
	var middle := rng.randi_range(4, 15)
	decor[2][middle] = "H"
	for item in _shuffled(["A", "K", "A", "K"]).slice(0, 3):
		var x := rng.randi_range(1, 18)
		_mark(Vector2i(x, 0), item)
	for y in [1, 2]:
		_mark(Vector2i(0 if _chance(0.5) else W - 1, y), _pick_letter("AK"))
	for item in ["W", "T", "R"]:
		if item == "R":  # the grand rug under the boss's desk
			for y in [7]:
				for x in range(1, W - 1):
					if grid[y][x] == "W" and grid[y][x + 1] == "W" and grid[y][x - 1] != "W":
						decor[y][x + 1] = "R"
		elif _chance(0.7):
			for attempt in 8:
				var cell := Vector2i(rng.randi_range(2, 17), rng.randi_range(1, 2))
				if _open(cell) and absi(cell.x - middle) > 4 and _mark(cell, item):
					break


## The whole plan seen in a mirror.
func _mirror() -> void:
	for rows in [grid, ground, decor]:
		for row in rows:
			row.reverse()
	office.position.x = W - office.end.x
	cabinet["area"] = office
	cabinet["door"] = Vector2i(W - 1 - cabinet["door"].x, cabinet["door"].y)
	cabinet["anchor_left"] = not cabinet["anchor_left"]
