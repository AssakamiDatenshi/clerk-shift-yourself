extends "res://tests/walkthrough.gd"
## Records the takes of the release trailer from the real game: one run, one take. It stages a
## situation, lets the bot play it with real key presses and writes down the frames at which
## something worth cutting to happens. tools/trailer/make_trailer.py runs it and edits the takes.
## godot --path . res://tools/trailer/director.tscn --write-movie <folder>/f.png --fixed-fps 60 \
##     -- <take> <folder> <ru|en>
## Never touches the player's save, statistics or settings.

const Reach := preload("res://scripts/street_map.gd")
const TEXTS := "res://tools/trailer/texts.json"
const PACE := 0.28        # seconds between key presses in a mini-game: brisk, but readable
# take -> [day, money, reputation, suspicion]: they grow in the order the trailer shows them
const STORY := {
	"floor:0": [3, 0, 40, 0], "game:0:sort": [3, 0, 62, 0], "promotion:0": [7, 0, 185, 0],
	"game:1:copier": [7, 150, 200, 0], "game:1:report": [7, 175, 215, 0], "lunch:1": [7, 270, 230, 0],
	"thief:1": [8, 205, 290, 0], "game:2:meeting": [13, 420, 520, 0], "game:3:contract": [18, 760, 900, 0],
	"street:3": [19, 1200, 940, 5], "shops:3": [19, 1200, 940, 5], "alley:3": [19, 1200, 940, 5],
	"morning:3": [19, 1200, 940, 8], "suspect:3": [20, 1200, 975, 0], "wheel:3": [22, 1200, 975, 65],
	"chair": [28, 2600, 1340, 40],
	"shark:1": [7, 160, 205, 5],
	# the fourth trailer (make_trailer_v4.py)
	"game:0:archive": [4, 0, 80, 0], "game:1:phone": [8, 190, 240, 0], "game:2:sign": [12, 380, 500, 0],
	"rush:2": [14, 450, 560, 5], "walk:3": [19, 1200, 940, 5], "walk:4": [26, 2400, 1300, 30],
	"wheel:3:nothing": [22, 1200, 975, 65], "wheel:3:fire": [22, 1200, 975, 65], "rush:1": [8, 205, 260, 5],
}

var take := ""
var folder := ""
var hero_name := ""
var marks: Array = []     # [name, frame of the movie]
var _window_seen: Control
var _theft_seen := false
var _steps := 0


func _ready() -> void:
	Engine.set_meta("bot", true)   # a bot is never offered the tutorial
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("FAIL: expected -- <take> <folder> <language>")
		get_tree().quit(2)
		return
	take = args[0]
	folder = args[1]
	Stats.path = "user://agent_trailer_stats.json"
	SaveManager.path = "user://agent_trailer_run.json"
	Config.path = "user://agent_trailer_settings.json"
	remove_files()
	Stats.load_stats()
	Config.set_value("language", args[2])
	Texts.load_language(args[2])
	Effects.load_choice()
	Sound.muted = false
	Sound.set_volume(80)
	var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
	hero_name = texts[args[2]]["hero"]
	_run.call_deferred()


func _process(delta: float) -> void:
	super(delta)
	# the trailer has its own score: the radio of the evening street stays silent
	if Sound._loops.has("music"):
		Sound._loops["music"].volume_db = -80.0
	if not is_instance_valid(office):
		return
	if _window(office.minigame) and office.minigame != _window_seen:
		_window_seen = office.minigame
		_steps = office.minigame.count
		var mode := str(office.minigame.mode)
		mark("game_" + mode)
		office.minigame.finished.connect(func(success: bool):
			if success:
				mark("done_" + mode))
	if _window(office.minigame) and office.minigame.count != _steps:
		if office.minigame.count > _steps:
			mark("step_" + str(office.minigame.mode))
		_steps = office.minigame.count
	var stealing := not _thief_at_work().is_empty()
	if stealing and not _theft_seen:
		mark("theft")
	_theft_seen = stealing


func mark(what: String) -> void:
	marks.append([what, Engine.get_process_frames()])


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var parts := take.split(":")
	var level := int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 0
	match parts[0]:
		"hire": await _hire()
		"floor": await _floor(level)
		"game": await _game(level, parts[2])
		"lunch": await _lunch(level)
		"thief": await _thief(level)
		"promotion": await _promotion(level)
		"commute": await _commute(level)
		"street": await _street(level)
		"shops": await _shops(level)
		"alley": await _alley(level)
		"morning": await _morning(level)
		"wheel": await _wheel(level, parts[2] if parts.size() > 2 else "")
		"chair": await _chair()
		"suspect": await _suspect(level)
		"shark": await _shark(level)
		"rush": await _rush(level)
		"tutorial": await _tutorial(level)
		"tutorialstreet": await _tutorial_street(level)
		"walk": await _walk(level)
		"amb": await _ambience(parts[1])
		_: give_up("unknown take " + take)
	mark("end")
	var file := FileAccess.open(folder + "/marks.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(marks))
	file.close()
	remove_files()
	print("TAKE %s %s" % [take, "FAILED" if fatal else "OK"])
	Sound.quit_game(1 if fatal else 0)


# ---------------------------------------------------------------- staging

## A run of a hero who has come this far: clothes, looks, car and money of the position.
func _stage_run(level: int) -> void:
	GameState.new_run(hero_name)
	GameState.run["seed"] = 1984 + level
	seed(1984 + level)
	equip_for(level)
	GameState.run["rep"] = GameState.threshold(level) + 40
	GameState.run["money"] = 640
	GameState.run["day"] = 1 + level * 4
	var step := clampi(level - 1, 0, 2)
	GameState.run["look"] = {"hair": step, "glasses": step, "care": step}
	GameState.run["car"] = [0, 0, 1, 2, 3][level]
	GameState.run["car_model"] = "rossetti" if level == 4 else ""
	if level == 3:   # the director of the trailer drives the red one already
		GameState.run["car"] = 3
		GameState.run["car_model"] = "rossetti"
	if STORY.has(take):
		var now: Array = STORY[take]
		GameState.run["day"] = now[0]
		GameState.run["money"] = now[1]
		GameState.run["rep"] = now[2]
		GameState.run["suspicion"] = now[3]


## Changes the screen and returns it on its first frame.
func _goto(scene: String) -> Node:
	GameState.go(scene)
	var since := clock
	while clock - since < 20.0:
		await get_tree().process_frame
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/%s.tscn" % scene) and current.is_node_ready():
			mark(scene)
			return current
	give_up("scene never appeared: " + scene)
	return null


func _open_office(level: int, thieves: bool = false) -> void:
	_stage_run(level)
	office = await _goto("office")
	office.hud.hints.visible = false   # the lines for a new player are not part of the show
	if not thieves:
		office.thieves.crew = []
	await _wait(0.5)


## Puts the hero where the action button points at a thing.
func _stand_at(object: String) -> bool:
	for cell in office.map.cells_of(object):
		for free in office.map.free_neighbours(cell):
			for push in [6.0, 0.0, 12.0]:
				var spot: Vector2 = office.map.center(free) + Vector2(cell - free) * push
				if office.map.is_solid(office.map.cell_of(spot)):
					continue
				office.player.pos = spot
				var target: Dictionary = office.nearest()
				if not target.is_empty() and target["kind"] == "object" and target["object"] == object:
					office.player.dir = _towards(Vector2(cell - free))
					return true
	return false


func _towards(way: Vector2) -> int:
	if absf(way.x) > absf(way.y):
		return Art.DIR_LEFT if way.x < 0 else Art.DIR_RIGHT
	return Art.DIR_UP if way.y < 0 else Art.DIR_DOWN


## The open mini-game, played well and quickly.
func _play_briskly() -> void:
	var window: Control = office.minigame
	var began := clock
	var waited := false
	while _window(window) and clock - began < 30.0:
		var action: String = window.hint()
		if action.is_empty():
			waited = true
			await get_tree().process_frame
			continue
		if not waited:
			await _wait(PACE)
			if not _window(window):
				return
			action = window.hint()
			if action.is_empty():
				continue
		waited = false
		if window.mode == "copier" and window.game.state["phase"] == "take":
			await _wait(0.9)   # the copies lie ready long enough to be seen
		await _tap(ARROW_KEYS[action])


# ---------------------------------------------------------------- the takes

func _hire() -> void:
	var screen := await _goto("name_input")
	await _wait(1.2)
	mark("typing")
	for i in range(1, hero_name.length() + 1):
		screen.edit.text = hero_name.left(i)
		screen.edit.caret_column = i
		screen._typed(screen.edit.text)
		await _wait(0.09)
	await _wait(2.5)


## An ordinary working day on a floor, played by the bot.
func _floor(level: int) -> void:
	await _open_office(level)
	_play_day()
	await _wait(30.0)


## The Shark: the bot works the floor, the left Shift goes down and the office sinks into slow
## motion round him; then he lets go.
func _shark(level: int) -> void:
	await _open_office(level)
	_play_day()
	await _wait(4.0)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_SHIFT
	press.keycode = KEY_SHIFT
	press.location = KEY_LOCATION_LEFT
	press.pressed = true
	Input.parse_input_event(press)
	mark("shark")
	await _wait(7.0)
	var release: InputEventKey = press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	mark("shark_off")
	await _wait(2.5)


## The Shark in the lunch rush: the colleagues hurry to the counter while the hero walks a
## fixed way through the floor (nobody is talked to, no window opens); the left Shift goes
## down halfway and the rush sinks into slow motion round him. The notepad on the right is
## hidden, so that nothing of the screen is cut in the edit.
func _rush(level: int) -> void:
	await _open_office(level)
	office.hud.notepad.hide()
	for node in office.ui.get_children():   # the Shark badge would be cut by the edge of the shot
		if node.get_script() == office.SharkBadge:
			node.hide()
	office.tasks.offers.clear()
	office.tasks.offer_timer = 1000.0
	GameState.run["satiety"] = Balance.SATIETY_MAX
	office.elapsed = (Balance.LUNCH_START - Balance.DAY_START) * Balance.DAY_SECONDS 		/ float(Balance.DAY_END - Balance.DAY_START) - 0.3
	# the hero starts far from the counter, so that the colleagues and he go the same way
	var counter: Dictionary = _step_goal({"step": 0, "steps": [{"object": "cafeteria"}]},
		office.map.cell_of(office.player.pos))
	var start: Vector2i = office.map.cell_of(office.player.pos)
	var miss := 1000
	for y in range(1, 14):
		for x in range(1, 20):
			var cell := Vector2i(x, y)
			if office.map.is_solid(cell):
				continue
			var length: int = office.map.path_to(cell, counter["cell"]).size()
			if length > 0 and absi(length - 24) < miss:
				miss = absi(length - 24)
				start = cell
	office.player.pos = office.map.center(start) - Vector2(0, 4)
	var way := _long_way(["cafeteria", "elevator", "copier"], 44)
	if way.size() < 2:
		give_up("floor %d: no way for the rush" % [office.level + 1])
		return
	office.player.pos = way[0]
	await _wait(0.6)
	mark("rush")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_SHIFT
	press.keycode = KEY_SHIFT
	press.location = KEY_LOCATION_LEFT
	press.pressed = true
	var began := clock
	var down := false
	var i := 1
	while clock - began < 9.0 and not fatal:
		if not down and clock - began >= 2.8:
			Input.parse_input_event(press)
			mark("shark")
			down = true
		if i < way.size():
			var offset: Vector2 = way[i] - office.player.pos
			if offset.length() < 5.0:
				i += 1
				continue
			if absf(offset.x) > absf(offset.y):
				_hold(KEY_RIGHT if offset.x > 0 else KEY_LEFT)
			else:
				_hold(KEY_DOWN if offset.y > 0 else KEY_UP)
		else:
			_hold(KEY_NONE)
		await get_tree().process_frame
	_hold(KEY_NONE)
	var release: InputEventKey = press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	mark("shark_off")
	await _wait(1.5)


## The tutorial on a floor, played by the bot: every callout is left on the screen for a
## moment (marked "tut_<step>"), then Enter goes on. For checking the tutorial, not the trailer.
func _tutorial(level: int) -> void:
	_stage_run(level)
	GameState.run["tutorial"] = {"on": true, "done": []}
	office = await _goto("office")
	var seen := {}
	var began := clock
	_watch_tutorial(seen)
	_play_day()
	while clock - began < 70.0 and not fatal and seen.size() < 9:
		await get_tree().process_frame
	mark("tut_end")


## The step of the evening street, shown on arrival.
func _tutorial_street(level: int) -> void:
	_stage_run(level)
	GameState.run["tutorial"] = {"on": true, "done": []}
	var street := await _goto("night_street")
	await _wait(1.6)
	mark("tut_evening")
	await _wait(1.6)
	if is_instance_valid(street.tutorial) and street.tutorial.step != "":
		street.tutorial._next()
	await _wait(1.0)


func _watch_tutorial(seen: Dictionary) -> void:
	while is_instance_valid(office) and not fatal:
		var guide: Control = office.tutorial
		if is_instance_valid(guide) and guide.step != "" and not guide.trying and is_instance_valid(guide.callout):
			var id: String = guide.step
			if not seen.has(id):
				seen[id] = true
				mark("tut_" + id)
			await _wait(1.5)
			if is_instance_valid(guide) and guide.step == id and not guide.trying:
				guide._next()
		await get_tree().process_frame


## The points of a walk from the hero to the given objects in turn (next to each, never into
## it), at least "cells" long if the floor allows.
func _long_way(objects: Array, cells: int) -> PackedVector2Array:
	var way := PackedVector2Array([office.player.pos])
	var here: Vector2i = office.map.cell_of(office.player.pos)
	for object in objects:
		if way.size() > cells:
			break
		if office.map.cells_of(object).is_empty():
			continue
		var goal: Dictionary = _step_goal({"step": 0, "steps": [{"object": object}]}, here)
		var path: PackedVector2Array = office.map.path_to(here, goal["cell"])
		if path.size() < 3:
			continue
		path.remove_at(path.size() - 1)     # the object itself
		for i in range(1, path.size()):
			way.append(path[i] - Vector2(0, 4))
		here = office.map.cell_of(path[path.size() - 1])
	return way


## A walk across a higher floor in the clothes of its position: the way to its meeting table
## (or its copier), without anything being used on the way.
func _walk(level: int) -> void:
	await _open_office(level)
	office.tasks.offers.clear()
	office.tasks.offer_timer = 1000.0
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var target: Dictionary = {}
	for object in ["meeting_table", "copier", "cafeteria"]:
		if not office.map.cells_of(object).is_empty():
			target = _step_goal({"step": 0, "steps": [{"object": object}]}, here)
			break
	var path: PackedVector2Array = office.map.path_to(here, _beside(here, target["cell"]))
	mark("walk")
	var began := clock
	var i := 1
	while i < path.size() and clock - began < 8.0 and not fatal:
		var offset: Vector2 = path[i] - Vector2(0, 4) - office.player.pos
		if offset.length() < 5.0:
			i += 1
			continue
		if absf(offset.x) > absf(offset.y):
			_hold(KEY_RIGHT if offset.x > 0 else KEY_LEFT)
		else:
			_hold(KEY_DOWN if offset.y > 0 else KEY_UP)
		await get_tree().process_frame
	_hold(KEY_NONE)
	mark("there")
	await _wait(1.0)


func _game(level: int, type: String) -> void:
	await _open_office(level)
	var rules: Dictionary = Balance.TASKS[type]
	var task: Dictionary = office.tasks.make_task(type, str(office.tasks.people[0]["id"]))
	# straight to the step that has the mini-game
	for i in task["steps"].size():
		if task["steps"][i].has("game"):
			task["step"] = i
			break
	office.tasks.offers.clear()
	office.tasks.active.append(task)
	office.tasks.hold(task)
	var object: String = office.tasks.step_of(task).get("object", "")
	if object.is_empty() or not _stand_at(object):
		give_up("floor %d cannot stage %s (%s)" % [level + 1, type, rules["objects"]])
		return
	await _wait(1.0)
	office.use_object(object)
	await _wait(0.5)
	await _play_briskly()
	await _wait(1.5)


## The lunch rush: the colleagues hurry to the counter, the hero queues and catches dishes.
func _lunch(level: int) -> void:
	await _open_office(level)
	office.elapsed = (Balance.LUNCH_START - Balance.DAY_START) * Balance.DAY_SECONDS \
		/ float(Balance.DAY_END - Balance.DAY_START) - 0.6
	office.tasks.offers.clear()
	var spot := _step_goal({"step": 0, "steps": [{"object": "cafeteria"}]}, office.map.cell_of(office.player.pos))
	await _wait(0.7)
	mark("rush")
	var began := clock
	while not office.lunch_queue.has_hero() and clock - began < 25.0 and not fatal:
		await _go(spot)
	_hold(KEY_NONE)
	mark("queued")
	began = clock
	while clock - began < 40.0 and not fatal:
		if _window(office.minigame):
			await _play_minigame(office.minigame)
			break
		elif _window(office.modal):
			mark("menu")
			await _answer_window()
		else:
			await get_tree().process_frame
	await _wait(2.0)


## A thief goes for the papers on the hero's desk and is caught in the act.
func _thief(level: int) -> void:
	await _open_office(level, true)
	var task: Dictionary = office.tasks.make_task("report", str(office.tasks.people[0]["id"]))
	office.tasks.offers.clear()
	office.tasks.active.append(task)
	office.tasks.hold(task)
	for thief in office.thieves.crew:
		thief["due"] = 0.0
	# the hero stands a few steps away from his desk, so that there is a short run
	var desk: Vector2i = office.map.cells_of("my_desk")[0]
	var best: Vector2i = office.map.spawn
	var wanted := 9
	var miss := 1000
	for y in range(-12, 13):
		for x in range(-12, 13):
			var cell := desk + Vector2i(x, y)
			if office.map.is_solid(cell):
				continue
			var length: int = office.map.path_to(desk, cell).size()
			if length > 0 and absi(length - wanted) < miss:
				miss = absi(length - wanted)
				best = cell
	office.player.pos = office.map.center(best)
	var began := clock
	while _thief_at_work().is_empty() and clock - began < 40.0:
		await get_tree().process_frame
	if _thief_at_work().is_empty():
		give_up("no theft on floor %d" % [level + 1])
		return
	await _wait(0.9)
	var id := _thief_at_work()
	var goal := {"cell": office.map.cell_of(_employee(id).pos), "thief": id}
	began = clock
	while not _thief_at_work().is_empty() and clock - began < 12.0:
		goal["cell"] = office.map.cell_of(_employee(id).pos)
		await _go(goal)
	_hold(KEY_NONE)
	mark("caught")
	await _wait(2.5)


## The welcome to the next position.
func _promotion(level: int) -> void:
	_stage_run(level)
	GameState.run["rep"] = GameState.threshold(level + 1) + 5
	equip_for(level + 1)
	GameState.run["level"] = level
	var screen := await _goto("promotion")
	# only the stage and the confetti: the edit writes the title, the rules are not shown
	for child in screen.get_children():
		if child != screen.confetti:
			child.hide()
	await _wait(4.0)


func _commute(level: int) -> void:
	_stage_run(level)
	await _goto("commute")
	await _wait(3.8)


func _enter_street(level: int, from: float) -> Node:
	_stage_run(level)
	load("res://scripts/feedback_hints.gd").remember("street")   # no lines for a new player
	var street := await _goto("night_street")
	street.pos = Vector2(from, Reach.START.y)
	await _wait(1.0)
	return street


func _street(level: int) -> void:
	var street := await _enter_street(level, 300.0)
	mark("walk")
	await street_walk(street, "cars")
	await _wait(1.0)


## The windows of the atelier, the watch shop and the car showroom.
func _shops(level: int) -> void:
	var street := await _enter_street(level, 960.0)
	for place in ["atelier", "watch", "cars", "bar"]:
		var x: float = Reach.place(place)[1]
		street.pos = Vector2(x, Reach.START.y)
		await _wait(0.4)
		if not await street_enter(street, place):
			return
		mark(place)
		await _wait(0.8)
		if place in ["atelier", "watch"]:
			for _i in 4:
				await _tap(KEY_RIGHT)
				await _wait(0.45)
		await _wait(1.2)
		await street_leave(street)


## The scene in the alley from its first frame to its last.
func _alley(level: int) -> void:
	var street := await _enter_street(level, 1400.0)
	mark("approach")
	await street_walk(street, "alley")
	await _wait(0.4)
	if not await street_enter(street, "alley"):
		return
	mark("choose")
	await _wait(1.2)
	await choose_line(street, 0)
	await _wait(0.8)
	var menu := menu_of(street)
	if menu == null:
		give_up("alley: no question")
		return
	await _tap(KEY_DOWN)
	await _wait(0.2)
	mark("scene")
	await _tap(KEY_ENTER)
	await _wait(15.0)


## The morning after: the board announces who did not come to work.
func _morning(level: int) -> void:
	_stage_run(level)
	GameState.run["pending_kill"] = Suspicion.targets(level)[0]["id"]
	GameState.start_new_day()
	GameState.run["letter"] = {}
	# the board holds the announcement alone, so that it can be read at a glance
	GameState.run["news"] = [GameState.run["alarm"]]
	await _goto("morning")
	await _wait(5.0)


## The wheel of fate. With an outcome named (wheel:3:nothing) it comes to rest on that sector
## and stays there; without one it heads for the dismissal and the edit cuts away earlier.
func _wheel(level: int, outcome: String = "") -> void:
	_stage_run(level)
	GameState.run["letter"] = {"reason": "rumors"}
	var screen := await _goto("roulette")
	await _wait(2.0)
	screen.show_wheel()
	for child in screen.get_children():   # the wheel alone: no columns of small print
		child.hide()
	mark("wheel")
	await _wait(1.4)
	mark("spin")
	if outcome.is_empty():
		# the wheel will come to rest on the dismissal; the trailer cuts away before it does
		screen.spin(screen.share["nothing"] + screen.share["demote"] + screen.share["fire"] * 0.5)
		await _wait(5.5)
		return
	var roll := 0.0
	for sector in screen.Logic.SECTORS:
		if sector == outcome:
			break
		roll += screen.share[sector]
	screen.spin(roll + screen.share[outcome] * 0.5)
	await _wait(screen.SPIN_SECONDS)
	mark("stop")
	await _wait(2.0)


## On the top floor, towards the red chair. The button is never pressed.
func _chair() -> void:
	await _open_office(4)
	office.tasks.offers.clear()
	office.tasks.offer_timer = 1000.0   # nobody gets a "!" over the head
	office.tasks.done = Balance.BOSS_TASKS
	var chair: Vector2i = office.map.cells_of("red_chair")[0]
	var goal := _step_goal({"step": 0, "steps": [{"object": "red_chair"}]}, office.map.cell_of(office.player.pos))
	var path: PackedVector2Array = office.map.path_to(office.map.cell_of(office.player.pos), goal["cell"])
	if path.size() > 14:   # the last stretch of the way is enough
		office.player.pos = path[path.size() - 14] - Vector2(0, 4)
	await _wait(0.6)
	mark("walk")
	var began := clock
	while office.player.pos.distance_to(office.map.center(chair)) > 62.0 and clock - began < 15.0:
		await _go(goal)
	_hold(KEY_NONE)
	mark("there")
	await _wait(3.0)


## The morning after in the office: the scale of suspicion jumps.
func _suspect(level: int) -> void:
	await _open_office(level)
	office.tasks.offers.clear()
	office.tasks.offer_timer = 1000.0
	# the same number the morning board names: it is counted before the reward comes
	var rep: int = GameState.run["rep"]
	GameState.run["rep"] = STORY["morning:3"][2]
	var amount := Suspicion.gain(Suspicion.targets(level)[0])
	GameState.run["rep"] = rep
	for child in office.hud.get_children():   # nothing under the number that pops up
		if child is Label and child.position.x > 480 and child.position.y > 24 and child.position.y < 66:
			child.hide()
	office.hud.notepad.hide()
	await _wait(0.8)
	mark("rise")
	GameState.add_suspicion(amount)
	await _wait(2.0)


## The sound of a place alone, over a black screen, as a bed for the mix.
func _ambience(kind: String) -> void:
	GameState.new_run(hero_name)
	await _wait(0.5)
	Sound.ambience(kind)
	mark("sound")
	for i in 14:
		await _wait(1.0)
		if kind == "office" and i % 4 == 1:
			Sound.play("phone")
		if kind == "office" and i % 3 == 2:
			Sound.play("paper")
