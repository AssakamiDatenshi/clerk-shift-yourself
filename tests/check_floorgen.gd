extends Node
## Checks of the floor generator over many seeds.
## godot --headless --path . res://tests/check_floorgen.tscn --quit-after 40000            1000 seeds a level
## godot --headless --path . res://tests/check_floorgen.tscn --quit-after 400000 -- 5000   as many as asked
##
## Verifies: every plan passes scripts/floor_check.gd with the hero's office at every level, with
## no stations and with all its places filled; the office changes nothing outside of itself, has
## one doorway and shutting it cuts off the office only; the same run gives the same floor, also
## after saving and loading; the staff is the same as in the hand-made plans. Every N-th plan is
## also walked with the hero's real collision box. Prints repeats, refused variations, uses of
## the hand-made plan, walking times and the time one floor takes.

const FloorMap := preload("res://scripts/floor_map.gd")
const Gen := preload("res://scripts/floor_gen.gd")
const Check := preload("res://scripts/floor_check.gd")
const Cabinet := preload("res://scripts/cabinet_plan.gd")
const Staff := preload("res://scripts/staff.gd")
const OfficeCheck := preload("res://tests/check_office.gd")
const LunchQueue := preload("res://scripts/lunch_queue.gd")
const QUEUE_CELLS := 4        # the shortest lunch line a canteen must have room for
const SEEDS := 1000
const WALK_EVERY := 100       # every so many seeds the floor is also walked pixel by pixel
const GOALS := ["copier", "printer", "coffee", "shelf", "cafeteria", "elevator"]

var failures := 0
var shortest_line := 999


func _ready() -> void:
	Config.path = "user://agent_floors_settings.json"
	SaveManager.path = "user://agent_floors_run.json"
	Stats.path = "user://agent_floors_stats.json"
	Stats.load_stats()
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds: int = int(args[0]) if args.size() > 0 else SEEDS
	_check_same_run()
	var walker := OfficeCheck.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = 20260727
	for level in 5:
		var tag := "floor %d: " % (level + 1)
		var plans := {}
		var rooms := {}     # the same walls and furniture, mirrored plans counted as one
		var offices := {}
		var reasons := {}
		var fallbacks := 0
		var attempts := 0
		var worst := 0
		var total := 0
		var longest := 0
		var walked := 0
		var times := {}
		shortest_line = 999
		for i in seeds:
			var run_seed := chance.randi()
			var from := Time.get_ticks_usec()
			var plan: Dictionary = Gen.generate(level, run_seed, reasons)
			var spent := Time.get_ticks_usec() - from
			total += spent
			longest = maxi(longest, spent)
			if plan.is_empty():
				fallbacks += 1
				continue
			if Check.walk_length(level, plan["lines"]) > float(Balance.FLOOR_WALK_LIMIT[level]):
				_fail(tag + "seed %d: the walks are too long" % run_seed)
			attempts += plan["attempts"]
			worst = maxi(worst, plan["attempts"])
			_check_cabinet(level, plan, chance, tag + "seed %d: " % run_seed)
			var signature := "".join(plan["lines"])
			plans[signature] = int(plans.get(signature, 0)) + 1
			var mirrored: Array = plan["lines"].map(func(line): return line.reverse())
			var shape := signature if signature < "".join(mirrored) else "".join(mirrored)
			rooms[shape.replace("w", ".")] = true
			offices[str(plan["cabinet"]["area"])] = true
			if i % WALK_EVERY == 0:
				walked += 1
				var upgrade := (i / WALK_EVERY) % 3
				GameState.run = {"seed": run_seed, "dead": [], "cabinet": {"level": upgrade,
					"stations": Cabinet.STATIONS.keys().slice(0, Balance.CABINET_SLOTS[upgrade] if i % 2 == 0 else 0)}}
				_walk_floor(walker, level, tag + "seed %d: " % run_seed, times)
				GameState.run = {}
			if i % 20 == 19:
				await get_tree().process_frame
		var made := seeds - fallbacks
		var repeated := 0
		for count in plans.values():
			repeated += count - 1
		print("%s%d seeds, %d different plans (%d repeats = %.3f%%), %d without mirror and walkers, %d office places" % [
			tag, seeds, plans.size(), repeated, 100.0 * repeated / maxi(1, made), rooms.size(), offices.size()])
		print("  hand-made fallback %d times; variations tried: %.2f on average, %d at most; %.1f ms on average, %.0f ms at most" % [
			fallbacks, float(attempts) / maxi(1, made), worst, total / 1000.0 / seeds, longest / 1000.0])
		var order: Array = reasons.keys()
		order.sort_custom(func(a, b): return reasons[a] > reasons[b])
		print("  refused: " + ", ".join(order.slice(0, 7).map(func(key): return "%s %d" % [key, reasons[key]])))
		var report: Array = []
		for goal in GOALS:
			if times.has(goal):
				var list: Array = times[goal]
				report.append("%s %.1f/%.1f" % [goal, list.reduce(func(sum, v): return sum + v, 0.0) / list.size(), list.max()])
		print("  walked %d floors; from my desk, seconds average/longest: %s" % [walked, ", ".join(report)])
		if shortest_line < 999:
			print("  shortest lunch line found: %d cells" % shortest_line)
			if shortest_line < QUEUE_CELLS:
				_fail(tag + "no room for the lunch line")
		if fallbacks > maxi(0, seeds / 500):
			_fail(tag + "the hand-made plan is needed too often")
		if repeated > maxi(2, seeds / 100):
			_fail(tag + "plans repeat too often")
	walker.free()
	_check_fixed(chance)
	print("check_floorgen: %s" % ("OK" if failures == 0 else "%d FAILURES" % failures))
	for file in [Config.path, SaveManager.path, Stats.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	get_tree().quit(mini(failures, 1))


func _fail(text: String) -> void:
	failures += 1
	if failures <= 30:
		printerr("FAIL " + text)


## The office of every level, bare and full, in one plan.
func _check_cabinet(level: int, plan: Dictionary, chance: RandomNumberGenerator, tag: String) -> void:
	var area: Rect2i = plan["cabinet"]["area"]
	var outside := ""
	var kept: Array = []    # places of the level below
	var width := 0
	for upgrade in Balance.CABINET_SLOTS.size():
		var all: Array = Cabinet.STATIONS.keys()
		for i in range(all.size() - 1, 0, -1):
			var j := chance.randi_range(0, i)
			var held: Variant = all[i]
			all[i] = all[j]
			all[j] = held
		var capacity: int = Balance.CABINET_SLOTS[upgrade]
		for installed in [[], all.slice(0, capacity)]:
			var ready: Dictionary = Cabinet.apply(plan, level, {"level": upgrade, "stations": installed})
			var office: Rect2i = ready["office"]
			var label := tag + "office %d with %d stations: " % [upgrade, installed.size()]
			var found: Array = Check.problems(level, ready["lines"], office, ready["door"], true)
			if not found.is_empty():
				_fail(label + str(found[0]))
				continue
			if ready["slots"].size() != capacity or not ready["slots"].all(func(cell): return office.has_point(cell)):
				_fail(label + "%d places" % ready["slots"].size())
			for i in installed.size():
				var cell: Vector2i = ready["slots"][i]
				if ready["lines"][cell.y][cell.x] != Cabinet.STATIONS[installed[i]]:
					_fail(label + "no %s in its place" % installed[i])
			var rest := _outside(ready["lines"], area)
			if outside == "":
				outside = rest
			elif rest != outside:
				_fail(label + "the floor outside changed")
		var places: Array = Cabinet.apply(plan, level, {"level": upgrade})["slots"]
		if places.slice(0, kept.size()) != kept:
			_fail(tag + "office %d: the earlier places moved" % upgrade)
		kept = places
		var wide: int = Cabinet.apply(plan, level, {"level": upgrade})["office"].size.x
		if wide <= width:
			_fail(tag + "office %d is not bigger" % upgrade)
		width = wide


## Every cell that belongs neither to the room of the office nor to its walls (the windows of
## the building's own walls come with the office).
func _outside(lines: Array, area: Rect2i) -> String:
	var result := ""
	var room := area.grow(1)
	for y in lines.size():
		for x in lines[y].length():
			if not room.has_point(Vector2i(x, y)):
				result += lines[y][x]
	return result


## The fixed plans of data/floors, used without a run, keep the same promises.
func _check_fixed(chance: RandomNumberGenerator) -> void:
	for level in 5:
		var plan := FloorMap.hand_made(GameState.position_floor(level))
		if not plan.has("cabinet"):
			_fail("floor %d: the fixed plan has no office" % (level + 1))
			continue
		_check_cabinet(level, plan, chance, "floor %d, fixed plan: " % (level + 1))


## One run keeps its floors, also through a save; another run gets other ones.
func _check_same_run() -> void:
	GameState.new_run("Test")
	var before := _picture()
	SaveManager.save_run()
	Gen._cache.clear()
	if _picture() != before:
		_fail("the floors changed without a reason")
	GameState.run = {}
	Gen._cache.clear()
	if not SaveManager.load_run() or _picture() != before:
		_fail("the floors changed after loading the save")
	GameState.run["day"] = 7
	Gen._cache.clear()
	if _picture() != before:
		_fail("the floors changed on another day")
	GameState.new_run("Test")
	if _picture() == before:
		_fail("a new run has the same floors")
	# without a run the hand-made plans are used, and the staff is the same either way
	var made: Array = []
	for level in 5:
		made.append(Staff.list(level).map(func(person): return [person["id"], person["name"], person["type"]]))
	GameState.run = {}
	for level in 5:
		var plain := Staff.list(level)
		if plain.map(func(person): return [person["id"], person["name"], person["type"]]) != made[level]:
			_fail("floor %d: the staff differs from the hand-made plan" % (level + 1))


func _picture() -> String:
	var result := ""
	for level in 5:
		var map := FloorMap.new()
		map.load_floor(GameState.position_floor(level))
		if not map.generated:
			_fail("floor %d: no generated plan" % (level + 1))
		result += str(map.objects) + str(map.spawn) + str(map.seats) + str(map.key_spots) + str(map.decor)
	return result


## The same walk as tests/check_office does: the real collision box, pixel by pixel.
func _walk_floor(walker: Node, level: int, tag: String, times: Dictionary) -> void:
	var before: int = walker.failures
	walker.check_floor(level, tag, false)
	if level > 0:
		var map := FloorMap.new()
		map.load_floor(GameState.position_floor(level))
		for cell in map.seats + map.key_spots.values():
			map.block(cell)
		var need := ceili((map.seats.size() + 6) * 20.0 / FloorMap.CELL) + 1
		var line: Dictionary = LunchQueue.find_line(map, need)
		shortest_line = mini(shortest_line, line.get("cells", []).size())
	failures += walker.failures - before
	for goal in walker.times:
		if not times.has(goal):
			times[goal] = []
		times[goal].append(walker.times[goal])
