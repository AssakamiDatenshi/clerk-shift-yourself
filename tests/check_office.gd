extends Node
## Checks of the office floors: the hand-made plans and generated ones, walked with the hero's
## real collision box (many more seeds: tests/check_floorgen).
## godot --headless --path . res://tests/check_office.tscn --quit-after 20000            reachability
## godot --path . res://tests/check_office.tscn --quit-after 20000 -- fps [quality]      frame rate
## godot --path . res://tests/check_office.tscn --quit-after 20000 -- shots <dir> [floor] [quality] [seed] [day part]
## godot --path . res://tests/check_office.tscn --quit-after 20000 -- seeds <dir> [count] [quality]   whole maps
## godot --path . res://tests/check_office.tscn --quit-after 20000 -- spot <dir> floor x y [carry type] [seed]
## floor is 0..4 (-1: all), seed fixes the run, day part 0..1 is the time of day; a seventh
## argument of shots buys the hero's office of that level (0..2) with every station it holds.

const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const Player := preload("res://scripts/player.gd")
const STEP := 2                       # pixels between two probed positions of the hero
const MAX_SIZE := Vector2i(22, 16)    # compact floors
const MIN_PEOPLE := 10
# what the action button can be used on, and from which floor (0..4) each must be there
const NEEDED := {
	"my_desk": 0, "elevator": 0, "shelf": 0, "copier": 0, "bin": 0, "sort_table": 0,
	"cafeteria": 1, "coffee": 1, "cooler": 1, "phone": 1, "printer": 1,
	"meeting_table": 2, "stamp_desk": 2, "boss_desk": 4, "red_chair": 4,
}
const ONLY := {"sort_table": [0], "boss_desk": [4], "red_chair": [4]}

const CHECKED_SEEDS := [1, 2, 3, 42, 777, 2024]

var failures := 0
var times: Dictionary = {}     # object -> walking seconds from the hero's desk, last checked floor
var run_seed := -1
var moment := -1.0
var upgrade := -1


func _ready() -> void:
	Config.path = "user://agent_office_settings.json"
	SaveManager.path = "user://agent_office_run.json"
	Stats.path = "user://agent_office_stats.json"
	Stats.load_stats()
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "fps":
		if args.size() > 1:
			Effects.quality = args[1]
		await _fps()
	elif args.size() > 1 and args[0] == "shots":
		if args.size() > 3:
			Effects.quality = args[3]
		run_seed = int(args[4]) if args.size() > 4 else -1
		moment = float(args[5]) if args.size() > 5 else -1.0
		upgrade = int(args[6]) if args.size() > 6 else -1
		await _shots(args[1], int(args[2]) if args.size() > 2 else -1)
	elif args.size() > 1 and args[0] == "seeds":
		if args.size() > 3:
			Effects.quality = args[3]
		for i in (int(args[2]) if args.size() > 2 else 4):
			run_seed = 100 + i
			await _shots(args[1], -1, "_%d" % i, false)
	elif args.size() > 4 and args[0] == "spot":
		run_seed = int(args[6]) if args.size() > 6 else -1
		await _spot(args[1], int(args[2]), Vector2i(int(args[3]), int(args[4])), args[5] if args.size() > 5 else "")
	else:
		for level in 5:
			GameState.run = {}
			check_floor(level, "floor %d, hand-made: " % (level + 1), false)
			for chosen in CHECKED_SEEDS:
				GameState.run = {"seed": chosen, "dead": []}
				check_floor(level, "floor %d, seed %d: " % [level + 1, chosen], chosen == CHECKED_SEEDS[0])
		print("check_office: %s" % ("OK" if failures == 0 else "%d FAILURES" % failures))
	for file in [Config.path, SaveManager.path, Stats.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	get_tree().quit(mini(failures, 1))


func _fail(text: String) -> void:
	failures += 1
	printerr("FAIL " + text)


# ---------------------------------------------------------------- reachability

## Every position (on a grid of STEP pixels) the hero's collision box can walk to.
func _flood(map: RefCounted) -> Dictionary:
	var start := Vector2i(map.center(map.spawn))
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var next := 0
	while next < queue.size():
		var at: Vector2i = queue[next]
		next += 1
		for way in [Vector2i(STEP, 0), Vector2i(-STEP, 0), Vector2i(0, STEP), Vector2i(0, -STEP)]:
			var to: Vector2i = at + way
			if not seen.has(to) and map.rect_free(Rect2(Vector2(to) + Player.BOX.position, Player.BOX.size)):
				seen[to] = true
				queue.append(to)
	return seen


## Reachable positions within the interaction radius of a point.
func _near(reach: Dictionary, point: Vector2) -> Array:
	var result: Array = []
	var span := int(Balance.INTERACT_RADIUS / STEP) + 1
	var base := Vector2i((point / STEP).round()) * STEP
	for y in range(-span, span + 1):
		for x in range(-span, span + 1):
			var at := base + Vector2i(x, y) * STEP
			if reach.has(at) and Vector2(at).distance_to(point) <= Balance.INTERACT_RADIUS:
				result.append(at)
	return result


## Connected cells holding the same object.
func _groups(map: RefCounted, object: String) -> Array:
	var left: Array = map.cells_of(object)
	var result: Array = []
	while not left.is_empty():
		var group: Array = [left.pop_back()]
		var next := 0
		while next < group.size():
			for way in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var other: Vector2i = group[next] + way
				if left.has(other):
					left.erase(other)
					group.append(other)
			next += 1
		result.append(group)
	return result


func _walk(map: RefCounted, closed: Vector2i) -> Dictionary:
	var seen := {map.spawn: true}
	var queue: Array = [map.spawn]
	var next := 0
	while next < queue.size():
		for cell in map.free_neighbours(queue[next]):
			if cell != closed and not seen.has(cell):
				seen[cell] = true
				queue.append(cell)
		next += 1
	return seen


func check_floor(level: int, tag: String, verbose: bool) -> void:
	var map := FloorMap.new()
	map.load_floor(GameState.position_floor(level))
	if GameState.run.has("seed") and not map.generated:
		_fail(tag + "no generated plan")
	if map.generated and not map.cells_of("my_desk").all(func(cell): return map.office.has_point(cell)):
		_fail(tag + "the hero's desk is not in his office")
	if map.width > MAX_SIZE.x or map.height > MAX_SIZE.y:
		_fail(tag + "not compact: %dx%d" % [map.width, map.height])
	var people := Staff.list(level)
	if people.size() < MIN_PEOPLE:
		_fail(tag + "only %d people" % people.size())
	var walkers := 0
	for person in people:
		if person["spot"] == "walk":
			walkers += 1
		else:
			map.block(person["cell"])
	if map.blocked.size() != people.size() - walkers:
		_fail(tag + "two people share a seat")
	var reach := _flood(map)
	# no closed pockets: the middle of every free cell can be walked to
	var free: Array = []
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			if not map.is_solid(cell):
				free.append(cell)
				if not reach.has(Vector2i(map.center(cell))):
					_fail(tag + "closed pocket at " + str(cell))
	# targets: name -> cells from which they are used
	var targets: Dictionary = {}
	for object in NEEDED:
		var wanted: bool = level >= NEEDED[object] and (not ONLY.has(object) or level in ONLY[object])
		var groups := _groups(map, object)
		if wanted and groups.is_empty():
			_fail(tag + "no " + object)
	var used: Array = NEEDED.keys()
	var prompts: Array = []
	for object in used:
		prompts.append_array(map.cells_of(object))
	for object in used:
		for group in _groups(map, object):
			var clean := false     # somewhere the button can only mean this piece
			var cells: Array = []
			for cell in group:
				for at in _near(reach, map.center(cell)):
					var here: Vector2 = Vector2(at)
					var mine: float = here.distance_to(map.center(cell))
					var rival: bool = prompts.any(func(other): return map.objects[other] != object \
						and here.distance_to(map.center(other)) <= mine)
					var person: bool = people.any(func(p): return p["spot"] != "walk" \
						and here.distance_to(map.center(p["cell"])) <= Balance.INTERACT_RADIUS)
					if not rival and not person:
						clean = true
						break
				cells.append_array(map.free_neighbours(cell))
			if not clean:
				_fail(tag + "%s at %s: no place where the button surely means it" % [object, group[0]])
			targets["%s %s" % [object, group[0]]] = cells
	for person in people:
		var cell: Vector2i = person["cell"]
		if person["spot"] == "walk":
			if not reach.has(Vector2i(map.center(cell))):
				_fail(tag + "walker spot unreachable " + str(cell))
			continue
		if _near(reach, map.center(cell)).is_empty():
			_fail(tag + "cannot talk to the person at " + str(cell))
		var around: Array = []
		for y in [-1, 0, 1]:
			for x in [-1, 0, 1]:
				var other := cell + Vector2i(x, y)
				if other != cell and not map.is_solid(other):
					around.append(other)
		targets["seat " + str(cell)] = around
	# nobody standing anywhere may cut the only way to something
	var sealed := 0
	# (the hero's office has one door by design: shutting it takes away the office only)
	for target in targets.keys():
		if targets[target].all(func(cell): return map.office.has_point(cell)):
			targets.erase(target)
	for closed in free:
		if closed == map.spawn or closed == map.cabinet_door or map.office.has_point(closed):
			continue
		var open := _walk(map, closed)
		for target in targets:
			if not targets[target].any(func(cell): return open.has(cell)):
				sealed += 1
				if sealed <= 6:
					_fail(tag + "somebody at %s cuts off %s" % [closed, target])
	if sealed > 6:
		_fail(tag + "%d sealed cases in all" % sealed)
	# walking time from the hero's desk to the printer, copier and coffee
	var desk: Array = map.cells_of("my_desk")
	times = {}
	for object in ["copier", "printer", "coffee", "shelf", "cafeteria", "elevator"]:
		var best := INF
		for from in (map.free_neighbours(desk[0]) if not desk.is_empty() else []):
			for cell in map.cells_of(object):
				var path: PackedVector2Array = map.path_to(from, cell)
				if not path.is_empty():
					best = minf(best, (path.size() - 1) * 32.0 / Balance.PLAYER_SPEED)
		if best < INF:
			times[object] = best
	if verbose:
		var report: Array = times.keys().map(func(object): return "%s %.1f s" % [object, times[object]])
		print("%s%dx%d, people %d (%d walk), free cells %d; from my desk: %s" % [tag, map.width, map.height,
			people.size(), walkers, free.size(), ", ".join(report)])


# ---------------------------------------------------------------- pictures and speed

func _office(level: int, parent: Node) -> Node:
	GameState.new_run("Артур")
	GameState.run["level"] = level
	GameState.run["money"] = 500
	if run_seed >= 0:
		GameState.run["seed"] = run_seed
	if upgrade >= 0:
		var stations := ["copier", "coffee", "printer", "phone", "stamp_desk", "sort_table"]
		GameState.run["cabinet"]["level"] = upgrade
		GameState.run["cabinet"]["stations"] = stations.slice(0, Balance.CABINET_SLOTS[upgrade])
	var office: Node = load("res://scenes/office.tscn").instantiate()
	parent.add_child(office)
	if moment >= 0.0:
		office.elapsed = moment * Balance.DAY_SECONDS
	return office


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _fps() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for level in 5:
		var office := _office(level, self)
		await _frames(60)
		var from := Time.get_ticks_usec()
		var count := 0
		while Time.get_ticks_usec() - from < 3000000:
			await get_tree().process_frame
			count += 1
		print("fps floor %d (%s): %.0f, draw calls %d" % [level + 1, Effects.quality,
			count * 1000000.0 / (Time.get_ticks_usec() - from),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		office.queue_free()
		await _frames(2)


func _save(viewport: Viewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(path)


## For every floor: the in-game view at the start (view_N.png) and the whole map (map_N.png).
func _shots(folder: String, only: int, suffix: String = "", views: bool = true) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for level in 5:
		if only >= 0 and level != only:
			continue
		var office: Node
		if views:
			office = _office(level, self)
			await _frames(30)
			await _save(get_viewport(), "%s/view_%d%s.png" % [folder, level + 1, suffix])
			office.queue_free()
			await _frames(2)
		var stage := SubViewport.new()
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		stage.size = Vector2i(640, 512 if level == 4 else 448)
		stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(stage)
		office = _office(level, stage)
		await _frames(10)
		office.set_process(false)
		office.ui.hide()
		office.view.scale = Vector2.ONE
		office.view.position = Vector2.ZERO
		office.grade.position = Vector2.ZERO
		office.grade.size = Vector2(stage.size)
		await _frames(10)
		await _save(stage, "%s/map_%d%s.png" % [folder, level + 1, suffix])
		stage.queue_free()
		await _frames(2)


## The in-game view with the hero standing in a cell; optionally with papers or a cup in hand.
func _spot(folder: String, level: int, cell: Vector2i, carry: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var office := _office(level, self)
	await _frames(5)
	office.player.pos = office.map.center(cell)
	if carry != "":
		await _frames(5)
		office.tasks.active.append({"type": carry, "carry": true, "uid": 999, "giver": office.people[0].info["id"],
			"steps": [{"person": office.people[0].info["id"], "text": "deliver", "carry": true}], "step": 0,
			"time": 99.0, "time_left": 99.0, "pay": 0, "rep": 0, "scores": [], "subject": ""})
	await _frames(40)
	await _save(get_viewport(), "%s/spot_%d_%d_%d.png" % [folder, level + 1, cell.x, cell.y])
	office.queue_free()
	await _frames(2)
