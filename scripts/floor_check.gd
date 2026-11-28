extends RefCounted
## Can a floor plan be played? Looks at the text rows of a plan (see scripts/floor_map.gd) and
## says what is wrong with it. Used by the floor generator on every plan it builds.
##
## The hero's collision box is smaller than a cell, so he can walk wherever free cells touch
## side by side. A seated colleague takes his cell; walking ones block nothing.

const FloorMap := preload("res://scripts/floor_map.gd")
const SIDES := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const RING := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1),
	Vector2i(-1, 1), Vector2i(-1, 0)]
const SEATS := [9, 10, 9, 9, 6]     # ordinary colleagues who sit, per floor
const WALKERS := 3                  # ordinary colleagues who walk
const HEIGHTS := [14, 14, 14, 14, 16]
const WIDTH := 20
# letters that must be there, from which floor (0..4)
const NEEDED := {"M": 0, "E": 0, "S": 0, "X": 0, "n": 0, "T": 0, "C": 1, "F": 1, "H": 1, "h": 1, "O": 1,
	"R": 2, "t": 2, "W": 4, "K": 4}
const ONLY := {"T": [0], "W": [4], "K": [4]}
const SINGLE := ["M", "E", "X", "F", "H", "h", "O", "t", "K"]   # never more than one
const ONE_PIECE := ["C", "R", "W", "T"]                          # at most one joined piece
# letters the action button asks about; the second list yields to a colleague beside them
const PROMPTS := "SMRECKXhOFtTH"
const IDLE := "SMRXhOFtTH"
const IDLE_PENALTY := 40.0
const WALKED_TO := "SXOFhtRTCM"   # things assignments and lunch send the hero to


## How far the work of a floor is, in cells: the mean walk between a thing an assignment may
## send somebody to and the colleagues who give and take assignments. The floor generator
## throws away plans that are much longer than usual (Balance.FLOOR_WALK_LIMIT), so the
## layout of a run does not change how hard it is. 0 for a plan without targets.
static func walk_length(level: int, lines: Array) -> float:
	var height: int = HEIGHTS[level]
	var free := PackedByteArray()
	free.resize(WIDTH * height)
	var targets := {}     # letter -> cells
	var people: Array = []
	for y in height:
		for x in WIDTH:
			var letter: String = lines[y][x]
			if WALKED_TO.contains(letter):
				if not targets.has(letter):
					targets[letter] = []
				targets[letter].append(Vector2i(x, y))
			if letter in ["s", "a", "b", "w"]:
				people.append(Vector2i(x, y))
			if letter in [".", "w", "@"]:
				free[y * WIDTH + x] = 1
	var sum := 0.0
	var count := 0
	for letter in targets:
		var distance := PackedInt32Array()
		distance.resize(free.size())
		distance.fill(-1)
		var queue: Array = []
		for cell: Vector2i in targets[letter]:
			for side: Vector2i in SIDES:
				var next := cell + side
				var at := next.y * WIDTH + next.x
				if at >= 0 and at < free.size() and free[at] == 1 and distance[at] < 0:
					distance[at] = 0
					queue.append(next)
		var head := 0
		while head < queue.size():
			var cell: Vector2i = queue[head]
			head += 1
			for side: Vector2i in SIDES:
				var next := cell + side
				var at := next.y * WIDTH + next.x
				if at >= 0 and at < free.size() and free[at] == 1 and distance[at] < 0:
					distance[at] = distance[cell.y * WIDTH + cell.x] + 1
					queue.append(next)
		for person: Vector2i in people:
			var best := -1
			for side: Vector2i in SIDES + [Vector2i.ZERO]:
				var next := person + side
				var at := next.y * WIDTH + next.x
				if at >= 0 and at < free.size() and distance[at] >= 0 and (best < 0 or distance[at] < best):
					best = distance[at]
			if best >= 0:
				sum += best
				count += 1
	return 0.0 if count == 0 else sum / count


## Everything wrong with a plan; empty when it can be played. With all = false the first
## trouble ends the check.
static func problems(level: int, lines: Array, office: Rect2i, door: Vector2i, all: bool = false) -> Array:
	var found: Array = []
	var height: int = HEIGHTS[level]
	if lines.size() != height or lines.any(func(line): return line.length() != WIDTH):
		return ["wrong size"]
	var objects := {}     # cell -> letter
	var seats: Array = []
	var walkers: Array = []
	var keys := {}
	var spawn := Vector2i(-1, -1)
	var spawns := 0
	var free := PackedByteArray()
	free.resize(WIDTH * height)
	var cells_of := {}    # letter -> cells
	for y in height:
		var line: String = lines[y]
		for x in WIDTH:
			var letter := line[x]
			var cell := Vector2i(x, y)
			if FloorMap.OBJECTS.has(letter):
				objects[cell] = letter
				if not cells_of.has(letter):
					cells_of[letter] = []
				cells_of[letter].append(cell)
				continue
			match letter:
				"s":
					seats.append(cell)
					continue
				"a", "b":
					keys[letter] = cell
					seats.append(cell)
					continue
				"w":
					walkers.append(cell)
				"@":
					spawn = cell
					spawns += 1
				".":
					pass
				_:
					return ["unknown letter " + letter]
			if x == 0 or y == 0 or x == WIDTH - 1 or y == height - 1:
				return ["hole in the outer wall at %s" % cell]
			free[y * WIDTH + x] = 1
	# the things a floor must have
	# the hero's desk stands in his office; everything else the floor needs stands outside,
	# whatever the office holds besides
	var desks: Array = cells_of.get("M", [])
	if desks.size() != 1 or not office.has_point(desks[0]):
		return ["the hero's desk is not in his office"]
	for letter in cells_of.keys():
		if letter != "M":
			cells_of[letter] = cells_of[letter].filter(func(cell): return not office.has_point(cell))
	for letter in NEEDED:
		var count: int = cells_of.get(letter, []).size()
		var wanted: bool = level >= NEEDED[letter] and (not ONLY.has(letter) or level in ONLY[letter])
		if wanted and count == 0:
			found.append("no %s" % FloorMap.OBJECTS[letter])
		if ONLY.has(letter) and not level in ONLY[letter] and count > 0:
			found.append("%s on the wrong floor" % FloorMap.OBJECTS[letter])
		if letter in SINGLE and count > 1:
			found.append("%d x %s" % [count, FloorMap.OBJECTS[letter]])
		if letter in ONE_PIECE and count > 0 and _group(objects, cells_of[letter][0]).size() != count:
			found.append("%s is in pieces" % FloorMap.OBJECTS[letter])
	if keys.size() != 2 or seats.size() != SEATS[level] + 2:
		found.append("seats %d, key people %d" % [seats.size(), keys.size()])
	if walkers.size() != WALKERS:
		found.append("walkers %d" % walkers.size())
	if spawns != 1:
		found.append("start cells %d" % spawns)
	if not found.is_empty():
		return found
	var elevator: Vector2i = cells_of["E"][0]
	if (spawn - elevator).length_squared() != 1:
		found.append("the start is not beside the elevator")
	for seat in seats:
		var below: String = objects.get(seat + Vector2i.DOWN, "")
		if below != "D" and below != "r":
			found.append("no desk before the person at %s" % seat)
	# no closed pockets
	var reach := _walk(free, spawn, Vector2i(-1, -1))
	for i in free.size():
		if free[i] == 1 and reach[i] == 0:
			found.append("closed pocket at %s" % Vector2i(i % WIDTH, i / WIDTH))
			if not all:
				return found
	_check_office(found, objects, free, seats + walkers + [spawn], office, door)
	if not found.is_empty() and not all:
		return found
	# targets: lists of cells from which one thing is used; each needs two of them, so that one
	# colleague standing there changes nothing
	var targets: Array = []
	var names: Array = []
	var done := {}
	for letter in ["M", "E", "S", "X", "n", "T", "C", "F", "H", "h", "O", "R", "t", "W", "K"]:
		for start in cells_of.get(letter, []):
			if done.has(start):
				continue
			var group := _group(objects, start)
			var around := {}
			for cell in group:
				done[cell] = true
				for way in SIDES:
					if _at(reach, cell + way):
						around[cell + way] = true
			if office.has_point(start):  # used from inside the office, through its one door
				continue
			targets.append(around.keys())
			names.append("%s at %s" % [FloorMap.OBJECTS[letter], start])
	for cell in objects:   # the desk and the stations of the office
		if office.has_point(cell) and PROMPTS.contains(objects[cell]) \
				and not SIDES.any(func(way): return _at(reach, cell + way)):
			found.append("no way to the %s in the office" % FloorMap.OBJECTS[objects[cell]])
	for seat in seats:
		var around: Array = []
		for way in RING:
			if _at(reach, seat + way):
				around.append(seat + way)
		targets.append(around)
		names.append("person at %s" % seat)
	for i in targets.size():
		if targets[i].size() < 2:
			found.append("too little room beside %s" % names[i])
			if not all:
				return found
	_check_prompts(found, objects, seats, free, all)
	if not found.is_empty() and not all:
		return found
	# nobody standing anywhere may cut the only way to something
	for closed in _cuts(free, spawn):
		if closed == spawn or closed == door or office.has_point(closed):
			continue
		var open := _walk(free, spawn, closed)
		for t in targets.size():
			if not targets[t].any(func(cell): return _at(open, cell)):
				found.append("somebody at %s cuts off %s" % [closed, names[t]])
				if not all:
					return found
				break
	return found


## The hero's office: walls or glass all round, one doorway, and closing it shuts away the
## office and nothing else.
static func _check_office(found: Array, objects: Dictionary, free: PackedByteArray, people: Array, office: Rect2i,
		door: Vector2i) -> void:
	if people.any(func(cell): return office.has_point(cell) or cell == door):
		found.append("somebody starts inside the office")
	var open: Array = []
	var ring := office.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var edge_x := x == ring.position.x or x == ring.end.x - 1
			var edge_y := y == ring.position.y or y == ring.end.y - 1
			if edge_x == edge_y:
				if not edge_x and (objects.get(cell, "") in ["#", "G"]):
					found.append("a wall inside the office")
				continue
			if _at(free, cell):
				open.append(cell)
			elif not FloorMap.is_wall_letter(objects.get(cell, "")) and objects.get(cell, "") != "G":
				found.append("the office is not walled at %s" % cell)
	if open != [door]:
		found.append("the office has not exactly its one doorway")
		return
	var spawn: Vector2i = people[-1]
	var shut := _walk(free, spawn, door)
	for i in free.size():
		var cell := Vector2i(i % WIDTH, i / WIDTH)
		if free[i] == 1 and (shut[i] == 1) == (office.has_point(cell) or cell == door):
			found.append("the office door shuts off the wrong cells at %s" % cell)
			return


## Every thing the action button asks about, and every seated colleague, has a place where
## the button can only mean it.
static func _check_prompts(found: Array, objects: Dictionary, seats: Array, free: PackedByteArray, all: bool) -> void:
	var prompts: Array = []   # [centre, letter, cell]
	for cell in objects:
		if PROMPTS.contains(objects[cell]):
			prompts.append([Vector2(cell * 32) + Vector2(16, 16), objects[cell], cell])
	var people: Array = seats.map(func(cell): return Vector2(cell * 32) + Vector2(16, 16))
	var radius: float = Balance.INTERACT_RADIUS
	# at lunch time an open canteen within reach wins the button: everything keeps a place
	# out of its reach
	var counters: Array = prompts.filter(func(entry): return entry[1] == "C").map(func(entry): return entry[0])
	var done := {}
	for entry in prompts:
		var start: Vector2i = entry[2]
		if done.has(start):
			continue
		var letter: String = entry[1]
		var clean := false
		for cell in _group(objects, start):
			done[cell] = true
			if clean:
				continue
			var mine_at: Vector2 = Vector2(cell * 32) + Vector2(16, 16)
			var rivals: Array = prompts.filter(func(other): return other[1] != letter \
				and other[0].distance_squared_to(mine_at) < 9216.0).map(func(other): return other[0])
			var close: Array = people.filter(func(other): return other.distance_squared_to(mine_at) < 9216.0)
			for here in _stands(free, cell, radius):
				var mine: float = here.distance_to(mine_at)
				if rivals.any(func(other): return here.distance_to(other) <= mine):
					continue
				if close.any(func(other): return here.distance_to(other) <= radius):
					continue
				if letter != "C" and counters.any(func(other): return here.distance_to(other) <= radius):
					continue
				clean = true
				break
		if not clean:
			found.append("no sure place for %s at %s" % [FloorMap.OBJECTS[letter], start])
			if not all:
				return
	for i in seats.size():
		var at: Vector2 = people[i]
		var rivals: Array = prompts.filter(func(other): return other[0].distance_squared_to(at) < 9216.0)
		var close: Array = people.filter(func(other): return other != at and other.distance_squared_to(at) < 9216.0)
		var clean := false
		for here in _stands(free, seats[i], radius):
			var mine: float = here.distance_to(at)
			if close.any(func(other): return here.distance_to(other) <= mine):
				continue
			if counters.any(func(other): return here.distance_to(other) <= radius):
				continue
			if rivals.any(func(other): return here.distance_to(other[0]) + (IDLE_PENALTY if IDLE.contains(other[1]) else 0.0) <= mine):
				continue
			clean = true
			break
		if not clean:
			found.append("cannot surely talk to the person at %s" % seats[i])
			if not all:
				return


## Places beside a thing or a seated person where one naturally stands to use it: in a free
## cell next to its side, facing it, a little to the left or right.
static func _stands(free: PackedByteArray, target: Vector2i, radius: float) -> Array:
	var result: Array = []
	var middle := Vector2(target * 32) + Vector2(16, 16)
	for way in SIDES:
		var cell: Vector2i = target + way
		if not _at(free, cell):
			continue
		var lean := Vector2(-way)
		var aside := Vector2(lean.y, lean.x) * 6.0
		for shift in [lean * 7.0, Vector2.ZERO, lean * 7.0 + aside, lean * 7.0 - aside, aside, -aside]:
			var here: Vector2 = Vector2(cell * 32) + Vector2(16, 12) + shift
			if here.distance_squared_to(middle) <= radius * radius:
				result.append(here)
	return result


static func _at(grid: PackedByteArray, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= WIDTH or cell.y < 0:
		return false
	var i := cell.y * WIDTH + cell.x
	return i < grid.size() and grid[i] == 1


## Connected cells holding the same letter.
static func _group(objects: Dictionary, start: Vector2i) -> Array:
	var letter: String = objects[start]
	var group: Array = [start]
	var next := 0
	while next < group.size():
		for way in SIDES:
			var other: Vector2i = group[next] + way
			if not group.has(other) and objects.get(other, "") == letter:
				group.append(other)
		next += 1
	return group


## The free cells the hero reaches from the start when one cell is closed.
static func _walk(free: PackedByteArray, from: Vector2i, closed: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(free.size())
	var queue := PackedInt32Array([from.y * WIDTH + from.x])
	seen[queue[0]] = 1
	var skip := closed.y * WIDTH + closed.x if closed.x >= 0 else -1
	var next := 0
	while next < queue.size():
		var at := queue[next]
		next += 1
		# the outer wall is closed all round, so the four neighbours never leave the plan
		for to in [at + WIDTH, at - 1, at + 1, at - WIDTH]:
			if free[to] == 1 and seen[to] == 0 and to != skip:
				seen[to] = 1
				queue.append(to)
	return seen


## The cells whose closing splits the way (the articulation points of the free cells that can
## be reached from the start), found in one walk.
static func _cuts(free: PackedByteArray, from: Vector2i) -> Array:
	var order := PackedInt32Array()   # when a cell was first seen, 0 = never
	order.resize(free.size())
	var low := PackedInt32Array()     # the earliest cell its branch leads back to
	low.resize(free.size())
	var tried := PackedByteArray()
	tried.resize(free.size())
	var cut := {}
	var root := from.y * WIDTH + from.x
	var steps := [WIDTH, -1, 1, -WIDTH]
	var stack := PackedInt32Array([root])
	var above := PackedInt32Array([-1])
	var count := 1
	var branches := 0
	order[root] = 1
	low[root] = 1
	while not stack.is_empty():
		var at := stack[stack.size() - 1]
		var parent := above[above.size() - 1]
		if tried[at] < 4:
			var to: int = at + steps[tried[at]]
			tried[at] += 1
			if free[to] == 0 or to == parent:
				continue
			if order[to] > 0:
				low[at] = mini(low[at], order[to])
				continue
			count += 1
			order[to] = count
			low[to] = count
			stack.append(to)
			above.append(at)
			if at == root:
				branches += 1
			continue
		stack.resize(stack.size() - 1)
		above.resize(above.size() - 1)
		if parent < 0:
			continue
		low[parent] = mini(low[parent], low[at])
		if parent != root and low[at] >= order[parent]:
			cut[parent] = true
	if branches > 1:
		cut[root] = true
	return cut.keys().map(func(i): return Vector2i(i % WIDTH, i / WIDTH))
