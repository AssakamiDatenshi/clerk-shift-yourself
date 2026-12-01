extends Node
## A bot that plays the game by pressing keys: it walks the real floors, talks, takes
## assignments, plays every mini-game, stops thieves, eats lunch, shops on the night street
## and answers the morning screens. playthrough.gd and debug_run.gd build on it.
## godot --headless --path . res://tests/walkthrough.tscn --fixed-fps 60 --quit-after 400000 -- [level 0..4] [days]
## With a folder as the third argument (run without --headless and --fixed-fps) it plays one
## day on that floor through the real scenes - office, commute, evening street, home, next morning - and
## saves screenshots there.
## Without --fixed-fps the game and the bot run SPEED times faster than real time.

const PLACE_OF := {"suit": "atelier", "watch": "watch", "card": "cards"}   # where each kind is sold
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Thieves := preload("res://scripts/thieves.gd")
const Suspicion := preload("res://scripts/suspicion.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const Grooming := preload("res://scripts/grooming.gd")
const Lunch := preload("res://scripts/lunch.gd")
const Mask := preload("res://scripts/mask.gd")

# an attentive person, not a machine: looks around before going, hesitates before pressing,
# goes to lunch when the queue is short and plans the round of assignments
const ORIENT := 0.9       # seconds to choose where to go next and find the arrow
const REACT := 0.5        # pause before pressing the action button
const KEY_PAUSE := 0.45   # seconds per press in a mini-game
const HOLD := 3           # tasks carried at once
# what the bot expects a mini-game to take it, seconds (decisions stop the clock)
const GAME_SECONDS := {"sort": 3.5, "file": 4.0, "copier": 6.5, "report": 5.0, "stamp": 3.0, "phone": 3.5,
	"coffee": 4.0, "paper": 3.0, "jam": 3.5, "meeting": 4.0, "contract": 5.5}
const SHORT_QUEUE := 2    # colleagues still to be served at which the bot joins the line
const SPEED := 4.0
const ARROW_KEYS := {"move_left": KEY_LEFT, "move_up": KEY_UP, "move_down": KEY_DOWN, "move_right": KEY_RIGHT,
	"action": KEY_E}

var office: Node
var held: Dictionary = {}
var plan: Dictionary = {}  # the goal the bot is walking to; kept until it is reached or lost
var _asked := -10.0       # when the window of the assistant was last opened (second of the day)
var _snacked := -10.0     # and when the hero last went for a bite
var _last_pos := Vector2.ZERO
var _last_move := 0.0
var stuck := 0
var shots := ""            # folder for screenshots in the full-day mode
var clock := 0.0           # game seconds the bot has lived: the watchdog of a day
var fatal := false         # a day or a screen hangs: the bot gives up
var wants_kill := false    # one elimination in the alley, as soon as it opens
var alone := false         # measuring one floor: the red chair is only noted
var chair_reached := false
# CLERK_BOT_SHARK=1: the bot holds Shift (the Shark) while a task of its own is short of time
# and it is not too hungry - for measuring what the Shark does to the balance
var shark_bot := OS.get_environment("CLERK_BOT_SHARK") == "1"
var shark_frames := 0      # frames of the working days spent in the mask, and all of them
var day_frames := 0
const SHARK_URGENT := 0.6  # share of a deadline left when the bot puts the mask on
const SHARK_SATIETY := 40.0  # and not below this satiety
var spent: Dictionary = {}   # seconds of the working days by what the bot was doing
var avoided: Dictionary = {}  # colleague id -> until when the bot does not go to him for work
# what the bot did, for the reports
var tally := {"games": 0, "thieves": 0, "theft": 0, "good_lunch": 0, "cheap_lunch": 0, "tea": 0, "bought": [],
	"queued": 0, "dinners": 0, "meds": 0, "demoted": 0}


func _ready() -> void:
	# one set of files per floor: several floors can be measured at the same time
	var args := OS.get_cmdline_user_args()
	var suffix := args[0] if args.size() > 0 else "0"
	# a bot is never offered the tutorial, unless CLERK_BOT_TUTORIAL=1 asks it to take it
	if OS.get_environment("CLERK_BOT_TUTORIAL") != "1":
		Engine.set_meta("bot", true)
	Stats.path = "user://agent_bot_walk%s_stats.json" % suffix
	SaveManager.path = "user://agent_bot_walk%s_run.json" % suffix
	Config.path = "user://agent_bot_walk%s_settings.json" % suffix
	remove_files()
	Stats.load_stats()
	Texts.load_language(Config.get_value("language"))
	Effects.load_choice()
	_run.call_deferred()


func _process(delta: float) -> void:
	clock += delta
	_read_tutorial(delta)
	# "trace" among the user arguments: where the bot is, every twenty game seconds
	if int(clock / 20.0) != int((clock - delta) / 20.0) and OS.get_cmdline_user_args().has("trace"):
		var state := ""
		if is_instance_valid(office):
			state = "t=%.1f done %d plan %s modal %s mini %s pos %s over %s" % [office.elapsed, office.tasks.done,
				plan.get("object", plan.get("person", plan.get("thief", "-"))), _window(office.modal),
				office.minigame.mode if _window(office.minigame) else "-", office.player.pos.round(), office.day_over]
		if is_instance_valid(office):
			state += " nearest '%s' spot %s cell %s" % [office.nearest().get("label", "-"), plan.get("spot"),
				plan.get("cell")]
		printerr("clock %.0f %s %s" % [clock, current_file(), state])


func remove_files() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## Runs the game faster than real time, unless the engine already runs fixed frames (they
## all have exactly the same length).
func hurry() -> void:
	# the first frames are uneven even with --fixed-fps
	for _i in 20:
		await get_tree().process_frame
	var deltas: Array = []
	for _i in 8:
		await get_tree().process_frame
		deltas.append(get_process_delta_time())
	if deltas.any(func(delta): return not is_equal_approx(delta, deltas[0])):
		Engine.time_scale = SPEED


## A run on a floor as a player would arrive there: with what the floors below asked for.
func equip_for(level: int) -> void:
	GameState.run["level"] = level
	for kind in Wardrobe.KINDS:
		var tier := Wardrobe.required(kind, level - 1) if level > 0 else 0
		if tier > 0:
			var id := Wardrobe.cheapest(kind, tier)
			if not Wardrobe.owns(kind, id):
				GameState.run[Wardrobe.OWNED[kind]].append(id)
			GameState.run[kind] = id


func _run() -> void:
	Engine.max_fps = 0
	await hurry()
	var args := OS.get_cmdline_user_args()
	var level := int(args[0]) if args.size() > 0 else 0
	var days := int(args[1]) if args.size() > 1 else 2
	if args.size() > 2 and not args[2] in ["trace"]:
		shots = args[2]
		await _full_day(level)
		return
	alone = true
	var total := {"done": 0, "appeared": 0, "pay": 0, "rep": 0, "quota": 0, "lunches": 0, "rush": [0, 0, 0]}
	for day in days:
		GameState.new_run("Bot")
		# the same floors on every run of the bot, a different one each day
		GameState.run["seed"] = 1000 * (level + 1) + day
		seed(GameState.run["seed"])
		equip_for(level)
		# the quota from the manager up counts on the assistant, as a player would have him
		GameState.run["money"] = 1000
		if level >= Balance.ASSISTANT_FROM_LEVEL:
			Cabinet.hire()
		# enough reputation and pocket money that penalties and lunch are not cut off at zero
		GameState.run["rep"] = GameState.threshold(level) + 20
		GameState.run["money"] = 1000
		var rep: int = GameState.run["rep"]
		office = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await _wait(0.2)
		# measuring only: the floor is not redrawn, so the days run several times faster
		office.view.visible = false
		office.markers.visible = false
		office.hud.visible = false
		chair_reached = false
		await _play_day()
		if fatal:
			break
		var tasks: RefCounted = office.tasks
		# the intern is paid at the end of the day and only for a full quota
		var pay: int = tasks.earned if level > 0 else maxi(0, int(GameState.run["money"]) - 1000)
		var gained: int = int(GameState.run["rep"]) - rep
		var met: bool = tasks.done >= office.quota()
		total["done"] += tasks.done
		total["appeared"] += tasks.appeared
		total["pay"] += pay
		total["rep"] += gained
		total["quota"] += int(met)
		total["lunches"] += int(GameState.run["counters"]["lunches"])
		for i in 3:
			total["rush"][i] += int(tasks.rushes[i])
		print("day %d: appeared %d, done %d, late or unfinished %d, share %d%%, salary %d, reputation %+d, quota %d %s, rush offered %d done %d late %d" % [
			day + 1, tasks.appeared, tasks.done,
			GameState.run["counters"]["late"] + GameState.run["counters"]["failed"],
			roundi(100.0 * tasks.done / maxi(1, tasks.appeared)), pay, gained, office.quota(),
			"met" if met else "MISSED", tasks.rushes[0], tasks.rushes[1], tasks.rushes[2]])
		office.queue_free()
		plan = {}
		await _wait(0.2)
	print("WALKTHROUGH floor %d: done %d of %d (%d%%), %.1f a day, salary %.0f a day, reputation %+.0f a day, quota met %d of %d days, mini-games %d, thieves stopped %d, thefts %d, stuck %d times%s" % [
		level + 1, total["done"], total["appeared"], roundi(100.0 * total["done"] / maxi(1, total["appeared"])),
		float(total["done"]) / days, float(total["pay"]) / days, float(total["rep"]) / days, total["quota"], days,
		tally["games"], tally["thieves"], tally["theft"], stuck, " HUNG" if fatal else ""])
	var parts: Array = spent.keys().map(func(what): return "%s %.1f" % [what, spent[what] / days])
	print("TIME floor %d, seconds a day: %s; lunches %d of %d days" % [level + 1, ", ".join(parts),
		total["lunches"], days])
	print("RUSH floor %d: offered %d, done %d, late %d" % [level + 1, total["rush"][0], total["rush"][1],
		total["rush"][2]])
	remove_files()
	Sound.quit_game(1 if fatal else 0)


# ---------------------------------------------------------------- input

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _send(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_send(code, true)
	await get_tree().process_frame
	_send(code, false)
	await get_tree().process_frame


func _hold(code: Key) -> void:
	for other in held.keys():
		if other != code:
			_send(other, false)
			held.erase(other)
	if code != KEY_NONE and not held.has(code):
		_send(code, true)
		held[code] = true


func _window(node: Variant) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion()


## The list of options of the newest window inside a node, or null.
func menu_of(node: Node) -> Node:
	var menus := node.find_children("*", "VBoxContainer", true, false).filter(func(menu):
		return menu.has_method("choose") and not menu.is_queued_for_deletion() \
			and not menu.get_parent().is_queued_for_deletion() and menu.is_visible_in_tree())
	return null if menus.is_empty() else menus.back()


## Moves to a line of the newest list with the arrow keys and presses Enter.
func choose_line(node: Node, line: int) -> bool:
	var menu := menu_of(node)
	if menu == null or line < 0 or line >= menu.options.size():
		return false
	for _i in 30:
		if menu.index == line:
			break
		await _tap(KEY_DOWN)
	if menu.index != line:
		return false
	await _tap(KEY_ENTER)
	return true


## The line of the newest list whose text begins like this, or -1.
func line_of(node: Node, text: String) -> int:
	var menu := menu_of(node)
	if menu:
		for i in menu.options.size():
			if str(menu.options[i]["text"]).begins_with(text):
				return i
	return -1


## Waits for a scene by file name; null (and fatal) if it never comes.
func _scene(wanted: String) -> Node:
	var since := clock
	while clock - since < 30.0:
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/%s.tscn" % wanted) and current.is_node_ready():
			await _wait(0.3)
			return current
		await get_tree().process_frame
	var now := get_tree().current_scene.scene_file_path if get_tree().current_scene else "nothing"
	give_up("scene %s never appeared, now: %s" % [wanted, now])
	return null


func current_file() -> String:
	var current := get_tree().current_scene
	return current.scene_file_path.get_file().get_basename() if current else ""


func give_up(what: String) -> void:
	fatal = true
	printerr("FAIL: " + what)


# ---------------------------------------------------------------- the working day

## The Shark bot: Shift down while a task of its own runs short of time, up otherwise.
func _shark_decide() -> void:
	if not shark_bot:
		return
	var urgent := false
	for task in office.tasks.active:
		if not task.get("with_assistant", false) and task["time_left"] / task["time"] <= SHARK_URGENT:
			urgent = true
	var want: bool = urgent and DayEffects.satiety() > SHARK_SATIETY and not office.day_over
	if want and not Input.is_action_pressed("shift"):
		Input.action_press("shift")
	elif not want and Input.is_action_pressed("shift"):
		Input.action_release("shift")
	day_frames += 1
	if Mask.on:
		shark_frames += 1


func _play_day() -> void:
	var began := clock
	var report := 25.0
	plan = {}
	avoided = {}
	_last_move = 0.0
	_asked = -10.0
	_snacked = -10.0
	while is_instance_valid(office) and not office.day_over and not _enough() and not fatal:
		_shark_decide()
		if shots != "" and office.elapsed >= report:
			await _shot("day_%d" % int(report))
			report += 25.0
		# watchdog: a day must not take much longer than its own length
		if clock - began > Balance.DAY_SECONDS * 4.0:
			var window := "none"
			if _window(office.modal) and menu_of(office.modal):
				window = str(menu_of(office.modal).options.map(func(option): return option["text"]))
			give_up("the day hangs at t=%.1f, dialog %s, mini-game %s, goal %s, nearest %s" % [office.elapsed,
				window, office.minigame.mode if _window(office.minigame) else "-", _goal(),
				office.nearest().get("label", "-")])
			break
		var from: float = office.elapsed
		if _window(office.minigame):
			var what: String = "counter" if office.lunch_queue.has_hero() else "games"
			_hold(KEY_NONE)
			await _play_minigame(office.minigame)
			_last_move = office.elapsed
			_spend(what, from)
			continue
		if _window(office.modal):
			await _answer_window()
			_last_move = office.elapsed
			continue
		if office.lunch_queue.has_hero():
			await _stand_in_queue()
			_spend("queue", from)
			continue
		if await _delegate():
			plan = {}
			continue
		if await _bite():
			plan = {}
			if is_instance_valid(office):
				_last_move = office.elapsed
				_spend("snack", from)
			continue
		if not _still_valid():
			plan = _goal()
			_last_move = office.elapsed
			if not plan.is_empty():
				_hold(KEY_NONE)
				await _wait(0.2 if plan.has("thief") else ORIENT)
				_spend("thinking", from)
				continue
		if plan.is_empty():   # nothing to do right now: always let a frame pass
			_hold(KEY_NONE)
			await _wait(0.25)
			_spend("idle", from)
			continue
		if plan.has("person"):
			var walker := _employee(plan["person"])
			plan["cell"] = office.map.cell_of(walker.pos)  # walkers move
		if plan.has("thief"):
			plan["cell"] = office.map.cell_of(_employee(plan["thief"]).pos)
		if office.player.pos.distance_to(_last_pos) > 6.0:
			_last_pos = office.player.pos
			_last_move = office.elapsed
		elif office.elapsed - _last_move > 3.0:
			stuck += 1
			print("  stuck on floor %d at t=%.0f cell %s goal %s spot %s nearest %s" % [office.level + 1,
				office.elapsed, office.map.cell_of(office.player.pos),
				plan.get("object", plan.get("person", plan.get("thief"))), plan.get("spot"),
				office.nearest().get("label", "-")])
			_last_move = office.elapsed
			if plan.has("offer"):   # somebody else is in the way: leave that colleague for a while
				avoided[plan["person"]] = office.elapsed + 8.0
			plan = {}
			continue
		var what: String = "lunch walk" if plan.has("lunch") else "thief" if plan.has("thief") else "walking"
		await _go(plan)
		_spend(what, from)
	_hold(KEY_NONE)


## What the bot would hand to the assistant now: something he makes in time and that would
## cost the hero the most, or nothing.
func _candidate() -> Dictionary:
	var helper: RefCounted = office.assistant
	if not helper or helper.is_full():
		return {}
	var back: Array = helper.backlog(office)
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var best: Dictionary = {}
	var best_gain := -INF
	for task in office.tasks.delegatable():
		var from := "hero" if office.tasks.active.has(task) else str(task["giver"])
		var need: float = back[0] + helper.estimate(task, back[1], from, office)[0]
		if need * 1.1 > float(task["time_left"]):
			continue
		var mine := _need(task, here)
		if from == "hero" and mine < need * 0.6:
			continue
		var gain := mine - need * 0.5 + (4.0 if from != "hero" else 0.0)
		if gain > best_gain:
			best_gain = gain
			best = task
	return best


## Opens the window of the assistant with Q and hands him work with the arrows.
func _delegate() -> bool:
	if office.elapsed - _asked < 2.0 or _candidate().is_empty():
		return false
	_asked = office.elapsed
	_hold(KEY_NONE)
	await _wait(REACT)
	await _tap(KEY_Q)
	for _i in 3:
		if not is_instance_valid(office) or not _window(office.modal):
			break
		var task := _candidate()
		var menu := menu_of(office.modal)
		if task.is_empty() or menu == null:
			break
		var line := -1
		for i in menu.options.size():
			var action: Callable = menu.options[i].get("call", Callable())
			if action.is_valid() and action.get_method() == "_give" and is_same(action.get_bound_arguments()[0], task):
				line = i
		if line < 0:
			break
		if await choose_line(office, line):
			tally["delegated"] = int(tally.get("delegated", 0)) + 1
		await _wait(0.15)
	if is_instance_valid(office) and _window(office.modal):
		await _tap(KEY_ESCAPE)
	return true


## A hungry hero goes to the kitchen corner for a snack or a glass of water.
func _bite() -> bool:
	if DayEffects.satiety() >= 42.0 or office.elapsed - _snacked < 12.0:
		return false
	var snack := DayEffects.snacks_left() > 0 and GameState.can_pay(DayEffects.snack_price())
	if not snack and bool(GameState.run.get("water", false)):
		return false
	var corner := ""
	for object in ["cooler", "coffee"]:
		if corner == "" and not office.map.cells_of(object).is_empty() and office.tasks.task_for_object(object).is_empty():
			corner = object
	if corner == "":
		return false
	_snacked = office.elapsed
	# a walk that gives up after a while: a crowded corner is no reason to stop playing
	var goal := _step_goal({"step": 0, "steps": [{"object": corner}]}, office.map.cell_of(office.player.pos))
	var began := clock
	while is_instance_valid(office) and not office.busy() and clock - began < 12.0:
		await _go(goal)
	_hold(KEY_NONE)
	if not is_instance_valid(office) or office.day_over:
		return true
	await _wait(REACT)
	if is_instance_valid(office) and not office.day_over and _window(office.modal) \
			and line_of(office, Texts.t("food.snack", {"n": DayEffects.snack_price(),
				"s": int(Balance.FOOD["snack"])})) == 0:
		await _tap(KEY_ENTER)   # the first line that can be chosen
		await _wait(0.2)
		tally["snacks"] = int(tally.get("snacks", 0)) + 1
		if is_instance_valid(office) and _window(office.modal):
			await _tap(KEY_ESCAPE)
	return true


func _spend(what: String, from: float) -> void:
	if is_instance_valid(office):
		spent[what] = float(spent.get(what, 0.0)) + office.elapsed - from


## In the lunch queue the hero is walked along the line: no movement keys. The action button
## still catches a thief or serves a colleague a task points at.
func _stand_in_queue() -> void:
	_hold(KEY_NONE)
	plan = {}
	var kind: String = office.nearest().get("kind", "")
	if kind == "thief" or kind == "person":
		await _wait(0.15 if kind == "thief" else REACT)
		if is_instance_valid(office) and office.lunch_queue.has_hero() and not office.busy() \
				and office.nearest().get("kind", "") == kind:
			await _tap(KEY_E)
			tally["thieves"] += int(kind == "thief")
	await get_tree().process_frame
	_last_move = office.elapsed


## Plays the open mini-game with real keys at a human pace. A key whose moment has just come
## (a moving marker, a filling cup) is pressed at once.
func _play_minigame(window: Control) -> void:
	tally["games"] += 1
	var waited := false
	var began := clock
	while _window(window):
		if clock - began > 40.0:
			give_up("mini-game hangs: " + window.mode)
			return
		if window.mode == "copier" and window.game.state["phase"] == "wait":
			await _tap(KEY_ESCAPE)  # the machine works alone: come back later
			return
		var action: String = window.hint()
		if action.is_empty():
			waited = true
			await get_tree().process_frame
			continue
		if not waited:
			await _wait(KEY_PAUSE)
			if not _window(window):
				return
			action = window.hint()
			if action.is_empty():
				continue
		waited = false
		await _tap(ARROW_KEYS[action])


## Which meal the bot orders: money for the next required purchase is kept.
func _meal() -> String:
	if Wardrobe.has_watch() and int(GameState.run["money"]) - Lunch.cost("good") >= reserve():
		return "good"
	return "cheap" if GameState.can_pay(Lunch.cost("cheap")) else "tea"


func _answer_window() -> void:
	_hold(KEY_NONE)
	await _wait(0.3)
	if not _window(office.modal) or office.day_over:
		return
	var menu := menu_of(office.modal)
	if menu == null:
		return
	var first := str(menu.options[0]["text"])
	var line: int = menu.options.size() - 1   # leave
	if first == Texts.t("lunch.good", {"n": Lunch.cost("good"), "s": int(Balance.FOOD["good"])}):
		var meal := _meal()
		line = ["good", "cheap", "tea"].find(meal)
		tally["tea" if meal == "tea" else meal + "_lunch"] += 1
	elif first == Texts.t("decision.bonus"):
		line = 1
	elif first == Texts.t("talk.take"):
		line = 0
	elif first == Texts.t("tutorial.yes"):
		line = 0
	await choose_line(office.modal, line)


func _employee(id: String) -> RefCounted:
	for employee in office.people:
		if employee.info["id"] == id:
			return employee
	return null


## A subclass can stop the day before it ends (see debug_run.gd).
func _enough() -> bool:
	return false


## The thief who is stealing right now, or "".
func _thief_at_work() -> String:
	for thief in office.thieves.crew:
		if thief["phase"] == Thieves.STEAL:
			return thief["who"].info["id"]
	return ""


## Walks to a thing and presses the action button; true once a window has opened.
func walk_to(object: String) -> bool:
	var goal := _step_goal({"step": 0, "steps": [{"object": object}]}, office.map.cell_of(office.player.pos))
	var began := clock
	while not office.busy():
		if clock - began > 30.0:
			give_up("cannot walk to " + object)
			return false
		await _go(goal)
	_hold(KEY_NONE)
	await _wait(0.2)
	return true


## Seconds the rest of a task takes, walking from a cell.
func _need(task: Dictionary, from: Vector2i) -> float:
	var total := 0.0
	for i in range(task["step"], task["steps"].size()):
		var step: Dictionary = task["steps"][i]
		var goal := _step_goal({"step": 0, "steps": [step]}, from)
		var end := _beside(from, goal["cell"])
		total += _seconds(from, end) + ORIENT + REACT + float(GAME_SECONDS.get(step.get("game", ""), 0.0))
		from = end
	return total


## Where to go now: {"cell"} plus what the action button should hit there. The most urgent
## assignment that can still be made, a step on the way first if it costs the urgent one
## nothing, or one more assignment if it fits.
func _goal() -> Dictionary:
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var thief := _thief_at_work()
	if not thief.is_empty():
		return {"cell": office.map.cell_of(_employee(thief).pos), "thief": thief}
	# measuring one floor the day is worked to its end: the chair is only noted
	if office.chair_ready() and alone and not chair_reached:
		chair_reached = true
		print("  the red chair is open at t=%.0f" % office.elapsed)
	if office.chair_ready() and not alone:
		return _step_goal({"step": 0, "steps": [{"object": "red_chair"}]}, here).merged({"chair": true})
	# lunch comes first as soon as the line is short enough
	if _lunch_waits():
		return _step_goal({"step": 0, "steps": [{"object": "cafeteria"}]}, here).merged({"lunch": true})
	var urgent: Dictionary = {}
	var urgent_slack := INF
	var near: Dictionary = {}
	var near_seconds := 2.0
	var fallback: Dictionary = {}
	var queued := 0.0
	for task in office.tasks.active:
		if task.get("with_assistant", false) or office.tasks.copier_phase(task) == "wait":
			continue
		var goal := _step_goal(task, here)
		goal["task"] = task
		goal["step"] = task["step"]
		fallback = goal
		var need := _need(task, here)
		var slack: float = task["time_left"] - need
		if slack < -1.0:
			continue
		queued += need
		if slack < urgent_slack:
			urgent_slack = slack
			urgent = goal
		var walk := _seconds(here, _beside(here, goal["cell"]))
		if walk < near_seconds:
			near_seconds = walk
			near = goal
	if office.tasks.hero_count() < HOLD:
		var best_score := INF
		var offer_goal: Dictionary = {}
		for offer in office.tasks.offers:
			if float(avoided.get(offer["giver"], 0.0)) > office.elapsed:
				continue
			var cell: Vector2i = office.map.cell_of(_employee(offer["giver"]).pos)
			# people sit on blocked cells: estimate from the free cell next to them
			var beside := _beside(here, cell)
			var walk := _seconds(here, beside) + REACT + ORIENT
			var need := _need(offer, beside)
			if walk * 0.3 + need + queued * 0.6 > offer["time"] * 0.95 					or office.elapsed + walk + need > Balance.DAY_SECONDS + 1.0:
				continue
			if not urgent.is_empty() and walk > urgent_slack * 0.7:
				continue
			var score := walk + need * 0.5
			if offer.get("rush", false):   # the same work pays more: worth a longer walk
				score /= Balance.RUSH_REWARD_MULT
			if score < best_score:
				best_score = score
				offer_goal = {"cell": cell, "person": offer["giver"], "offer": offer}
		if not offer_goal.is_empty() and (urgent.is_empty() or best_score < 9.0):
			return offer_goal
	if not near.is_empty() and urgent_slack > near_seconds + 5.0:
		return near
	return fallback if urgent.is_empty() else urgent


## Time to go and join the queue (not while standing in it).
func _lunch_waits() -> bool:
	if office.lunch.is_open(office.clock()) and office.lunch_queue.line.is_empty() and not fatal:
		give_up("floor %d: the canteen has no place for a queue" % [office.level + 1])
	if not office.lunch_queue.can_join():
		return false
	# an attentive player works on while the colleagues crowd at the counter
	var waiting: int = office.lunch_queue.members.filter(
		func(member): return member["state"] != office.lunch_queue.BACK).size()
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var walk := maxf(_seconds(here, _beside(here, office.map.cells_of("cafeteria")[0])),
		_seconds(here, office.map.cell_of(office.lunch_queue.tail_point())))
	var left: float = (Balance.LUNCH_END - office.clock()) * Balance.DAY_SECONDS / (Balance.DAY_END - Balance.DAY_START)
	return waiting <= SHORT_QUEUE or left / DayEffects.time_mult() < walk * 1.3 + 4.0


func _still_valid() -> bool:
	if plan.is_empty():
		return false
	if plan.has("thief"):
		return _thief_at_work() == plan["thief"]
	# a theft and lunch interrupt whatever the bot was doing
	if not _thief_at_work().is_empty():
		return false
	if plan.has("chair"):
		return true
	if plan.has("lunch"):
		return _lunch_waits()
	if _lunch_waits():
		return false
	if plan.has("offer"):
		return office.tasks.offers.has(plan["offer"]) and office.tasks.hero_count() < Balance.MAX_ACTIVE
	return office.tasks.active.has(plan["task"]) and plan["task"]["step"] == plan["step"] \
		and office.tasks.copier_phase(plan["task"]) != "wait"


func _step_goal(task: Dictionary, from: Vector2i) -> Dictionary:
	var step: Dictionary = task["steps"][task["step"]]
	if step.has("person"):
		return {"cell": office.map.cell_of(_employee(step["person"]).pos), "person": step["person"]}
	var cells: Array = office.map.cells_of(step["object"]).filter(
		func(cell): return not office.cabinet.hidden(cell) and not office.map.path_to(from, cell).is_empty())
	if cells.is_empty():
		give_up("floor %d: no way from %s to %s" % [office.level + 1, from, step["object"]])
		return {"cell": from, "object": step["object"]}
	cells.sort_custom(func(a, b): return office.map.path_to(from, a).size() < office.map.path_to(from, b).size())
	return {"cell": cells[0], "object": step["object"]}


## The cell where a walk to the target ends.
func _beside(from: Vector2i, target: Vector2i) -> Vector2i:
	var path: PackedVector2Array = office.map.path_to(from, target)
	return from if path.is_empty() else office.map.cell_of(path[path.size() - 1])


func _seconds(from: Vector2i, to: Vector2i) -> float:
	# a hungry hero is slower: the bot knows it, as a player feels it
	return maxi(0, office.map.path_to(from, to).size() - 1) * 32.0 / (Balance.PLAYER_SPEED * DayEffects.speed_mult())


func _in_reach(goal: Dictionary) -> bool:
	var target: Dictionary = office.nearest()
	if target.is_empty():
		return false
	if goal.has("thief"):
		return target["kind"] == "thief" and target["person"].info["id"] == goal["thief"]
	if goal.has("person"):
		return target["kind"] == "person" and target["person"].info["id"] == goal["person"]
	if goal["object"] == "cafeteria" and target["kind"] == "queue":
		return true   # the end of the line is as good as the counter
	return target["kind"] == "object" and target["object"] == goal["object"]


## Computed once for a place of the goal: the search tries every side of the target.
func _spot_for(goal: Dictionary) -> Dictionary:
	if not goal.has("spot") or goal["spot_of"] != goal["cell"]:
		goal["spot"] = _spot(goal)
		goal["spot_of"] = goal["cell"]
	return goal["spot"]


## Where to stand: {"cell", "point"} of the shortest walk from which the button picks the
## goal. Every free point within reach of the target is a candidate: a seated colleague next
## to another one, or next to furniture that a task is waiting at, has to be approached from a
## side where the button picks the right one.
func _spot(goal: Dictionary) -> Dictionary:
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var centers: Array = []
	if goal.has("object"):   # any cell of the thing will do: another piece may have the better side
		# the few nearest pieces are enough (an archive has dozens of shelves)
		var near: Array = []
		for cell in office.map.cells_of(goal["object"]):
			var length: int = office.map.path_to(here, cell).size()
			if length > 0 and not office.cabinet.hidden(cell):
				near.append([length, office.map.center(cell)])
		near.sort_custom(func(a, b): return a[0] < b[0])
		centers = near.slice(0, 4).map(func(entry): return entry[1])
	else:
		centers.append(_employee(goal.get("person", goal.get("thief", ""))).pos)
	var lengths := {}
	var candidates: Array = []   # [cost, point, cell]
	for center in centers:
		for y in range(-7, 8):
			for x in range(-7, 8):
				var point: Vector2 = center + Vector2(x, y) * 6.0
				if point.distance_to(center) > Balance.INTERACT_RADIUS - 1.0 \
						or not office.map.rect_free(Rect2(point + Vector2(-9, 0), Vector2(18, 12))):
					continue
				var cell: Vector2i = office.map.cell_of(point)
				if not lengths.has(cell):
					lengths[cell] = office.map.path_to(here, cell).size()
				if lengths[cell] == 0:
					continue
				candidates.append([lengths[cell] * 100.0 + point.distance_to(office.map.center(cell)), point, cell])
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	var fallback := {}
	for candidate in candidates:
		if not _would_reach(goal, candidate[1]):
			continue
		var found := {"cell": candidate[2], "point": candidate[1]}
		# best a point that still works when the walk ends a few pixels beside it
		if _reaches_around(goal, candidate[1], 6.0):
			return found
		if fallback.is_empty():
			fallback = found
	if not fallback.is_empty():
		return fallback
	# nowhere right now: walk up to the target and look again as people move
	return {"cell": goal["cell"], "point": office.map.center(goal["cell"])}


## Does the button pick the goal at the point and a few pixels around it? A walk made of key
## presses does not end on an exact pixel.
func _reaches_around(goal: Dictionary, at: Vector2, margin: float) -> bool:
	return [Vector2.ZERO, Vector2(margin, 0), Vector2(-margin, 0), Vector2(0, margin), Vector2(0, -margin)].all(
		func(shift): return _would_reach(goal, at + shift))


func _would_reach(goal: Dictionary, at: Vector2) -> bool:
	var real: Vector2 = office.player.pos
	office.player.pos = at
	var result := _in_reach(goal)
	office.player.pos = real
	return result


## Walks towards the goal one waypoint and presses the action button on arrival: only when
## the button really points at the goal, as a person would (furniture with a task and
## colleagues at lunch can stand closer than the one the bot came for).
func _go(goal: Dictionary) -> void:
	if _in_reach(goal):
		_hold(KEY_NONE)
		await _wait(0.15 if goal.has("thief") else REACT)
		if is_instance_valid(office) and _in_reach(goal) and not office.day_over:
			var caught: bool = goal.has("thief")
			await _tap(KEY_E)
			tally["thieves"] += int(caught)
		return
	var spot := _spot_for(goal)
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var point: Vector2 = spot["point"]
	if here != spot["cell"]:
		var path: PackedVector2Array = office.map.path_to(here, spot["cell"])
		if path.is_empty():
			_hold(KEY_NONE)
			await get_tree().process_frame
			return
		if path.size() > 1:
			# stand slightly above the centre so the feet stay inside the cell
			point = path[1] - Vector2(0, 4)
	var offset: Vector2 = point - office.player.pos
	# one frame of walking: nothing closer than that can be aimed at
	var step: float = maxf(4.0, Balance.PLAYER_SPEED * get_process_delta_time() + 1.0)
	if here == spot["cell"] and offset.length() < step:
		# arrived and still out of reach (somebody moved): look again
		goal.erase("spot")
		_hold(KEY_NONE)
		await get_tree().process_frame
		return
	var sideways := absf(offset.x) > absf(offset.y)
	if here != spot["cell"]:
		# first get into line with the way, so that no corner of the furniture is in it
		var way: Vector2i = office.map.cell_of(point + Vector2(0, 4)) - here
		if way.x != 0 and absf(offset.y) > step:
			sideways = false
		elif way.y != 0 and absf(offset.x) > step:
			sideways = true
	if absf(offset.y) < step * 0.5:
		sideways = true
	elif absf(offset.x) < step * 0.5:
		sideways = false
	# a corner in the way: the other direction first
	if not _step_free(sideways, offset, step) and _step_free(not sideways, offset, step):
		sideways = not sideways
	if sideways:
		_hold(KEY_RIGHT if offset.x > 0 else KEY_LEFT)
	else:
		_hold(KEY_DOWN if offset.y > 0 else KEY_UP)
	await get_tree().process_frame


## Is there room for one step of the hero along the given axis?
func _step_free(sideways: bool, offset: Vector2, step: float) -> bool:
	var way := Vector2(signf(offset.x), 0) if sideways else Vector2(0, signf(offset.y))
	if way == Vector2.ZERO:
		return false
	return office.map.rect_free(Rect2(office.player.pos + way * (step - 1.0) + Vector2(-9, 0), Vector2(18, 12)))


# ---------------------------------------------------------------- the evening

## Money the bot does not spend on pleasures: what the next required suit and watch cost.
func reserve() -> int:
	var total := 0
	if GameState.is_top():
		return 0
	for level in [GameState.level(), mini(GameState.level() + 1, GameState.positions.size() - 2)]:
		for kind in Wardrobe.KINDS:
			var tier := Wardrobe.required(kind, level)
			if Wardrobe.tier(kind) < tier:
				total = maxi(total, Wardrobe.price_of(kind, Wardrobe.cheapest(kind, tier)))
	return total


## Holds the arrow until the hero stands at a place of the street.
func street_walk(street: Node, place: String) -> bool:
	var target := 0.0
	for entry in street.PLACES:
		if entry[0] == place:
			target = entry[1]
	var since := clock
	while street.nearby() != place or absf(street.pos.x - target) > 14.0:
		_hold(KEY_RIGHT if target > street.pos.x else KEY_LEFT)
		await get_tree().process_frame
		if clock - since > 40.0 or street.busy():
			_hold(KEY_NONE)
			give_up("street: cannot walk to %s, hero at %s, window %s" % [place, street.pos, street.busy()])
			return false
	_hold(KEY_NONE)
	await get_tree().process_frame
	return true


## Answers "yes" if a purchase asks for it: "no" is selected first.
func say_yes(street: Node) -> void:
	await _wait(0.2)
	if _window(street.modal) and street.modal.has_meta("confirm"):
		await choose_line(street, 1)


## Walks to a place and opens its window.
func street_enter(street: Node, place: String) -> bool:
	if not await street_walk(street, place):
		return false
	await _tap(KEY_E)
	await _wait(0.2)
	if not street.busy():
		give_up("street: nothing happens at " + place)
		return false
	return true


func street_leave(street: Node) -> void:
	for _i in 3:
		if not street.busy():
			return
		await _tap(KEY_ESCAPE)
		await _wait(0.15)
	if street.busy():
		give_up("street: the window does not close")


## Buys (or puts on) a suit or a watch in its shop, flipping the models with the arrows.
func buy_model(street: Node, kind: String, id: String) -> bool:
	var place: String = PLACE_OF[kind]
	if not await street_enter(street, place):
		return false
	var window: Control = street.modal
	for _i in window.models.size() + 1:
		if window.models[window.picked]["id"] == id:
			break
		await _tap(KEY_RIGHT)
	var money: int = GameState.run["money"]
	await choose_line(street, 0)
	await say_yes(street)
	await _wait(0.2)
	await street_leave(street)
	if Wardrobe.equipped(kind) != id:
		give_up("shop: %s not bought with $%d" % [id, money])
		return false
	tally["bought"].append("d%d %s $%d" % [GameState.run["day"], id, money - int(GameState.run["money"])])
	return true


## One evening: what the position asks for first, the bar against suspicion, then whatever
## the money left over allows; at the end home to bed.
func _evening(street: Node) -> void:
	var errands: Array = []   # [x, place, what]
	var money: int = GameState.run["money"]
	for kind in Wardrobe.missing():
		var place: String = PLACE_OF[kind]
		var id := Wardrobe.cheapest(kind, Wardrobe.required(kind))
		var price := Wardrobe.price_of(kind, id)
		if price <= money and street.is_open(place):
			money -= price
			errands.append([place, kind, id])
	var spare := money - reserve()
	# the barber when the hair is due
	if Grooming.days_since() + 1 >= Balance.HAIRCUT_EVERY and street.is_open("barber") and money >= Grooming.price():
		spare -= Grooming.price()
		errands.append(["barber", "haircut", 0])
	var bar := Difficulty.price(Balance.BAR_COST)
	if int(GameState.run["suspicion"]) >= 25 and money >= bar:
		spare -= bar
		errands.append(["bar", "pay", 0])
	# a better card than the position asks for, when the money is to spare
	if street.is_open("cards") and not Wardrobe.missing().has("card") and Wardrobe.tier("card") < Balance.CARD_MAX:
		var id := Wardrobe.cheapest("card", Wardrobe.tier("card") + 1)
		var price := Wardrobe.price_of("card", id)
		if price <= spare / 2:
			spare -= price
			errands.append(["cards", "card", id])
	var car: int = int(GameState.run["car"]) + 1
	if street.is_open("cars") and car < Balance.CAR_PRICES.size() and Difficulty.price(Balance.CAR_PRICES[car]) <= spare:
		errands.append(["cars", "option", 0])
	if wants_kill and street.is_open("alley") and Suspicion.can_eliminate(GameState.level()):
		errands.append(["alley", "kill", 0])
	if street.is_open("food") and DayEffects.morning_satiety() < 75.0 and money >= DayEffects.dinner_price():
		spare -= DayEffects.dinner_price()
		errands.append(["food", "dinner", 0])
	if int(tally["meds"]) == 0 and street.is_open("pharmacy") and spare >= DayEffects.med_price("vitamins"):
		spare -= DayEffects.med_price("vitamins")
		errands.append(["pharmacy", "med", 2])
	var order := {}
	for entry in street.PLACES:
		order[entry[0]] = entry[1]
	errands.sort_custom(func(a, b): return order[a[0]] < order[b[0]])
	for errand in errands:
		if fatal or not street.is_open(errand[0]):
			continue
		match errand[1]:
			"watch", "suit", "card":
				await buy_model(street, errand[1], errand[2])
			"haircut":
				if await street_enter(street, errand[0]):
					await choose_line(street, 0)
					await say_yes(street)
					await _wait(0.2)
					tally["haircuts"] = int(tally.get("haircuts", 0)) + 1
					await street_leave(street)
			"pay", "option", "dinner", "med":
				if await street_enter(street, errand[0]):
					var before: int = GameState.run["money"]
					await choose_line(street, errand[2])
					await say_yes(street)
					await _wait(0.2)
					await street_leave(street)
					var paid := int(GameState.run["money"]) < before
					if errand[1] == "dinner":
						tally["dinners"] += int(paid)
					elif errand[1] == "med":
						tally["meds"] += int(paid)
			"kill":
				if await street_enter(street, "alley"):
					var targets: Array = Suspicion.targets(GameState.level())
					var line := 0
					for i in targets.size():
						if Suspicion.known_thief(targets[i]["id"]):
							line = i
							break
					await choose_line(street, line)
					await _wait(0.2)
					await choose_line(street, 1)   # yes
					await _wait(1.0)
					await _tap(KEY_E)              # the scene is skipped
					await _wait(1.0)
					await street_leave(street)
					if str(GameState.run["pending_kill"]).is_empty():
						give_up("alley: the target was not chosen")
					wants_kill = false
	await go_to_bed(street)


func go_to_bed(street: Node) -> void:
	if fatal or not await street_enter(street, "home"):
		return
	await choose_line(street, 0)


## From the summary of the day to the street: the hero walks out of the office by himself, the
## street carries the way on, and the keys are his again once he stands at the evening block.
## Keys pressed on the way change nothing (skip only presses one, as a hurried player would).
func to_street(skip: bool = true) -> Node:
	var street := await _scene("night_street")
	if street == null:
		return null
	if skip:
		await _tap(KEY_E)
	for _i in 1200:
		if not street.arriving:
			break
		await get_tree().process_frame
	if street.arriving:
		give_up("the way out of the office")
		return null
	return street


# ---------------------------------------------------------------- screenshots

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [shots, file])


func _full_day(level: int) -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	GameState.new_run("Артур")
	equip_for(level)
	GameState.run["rep"] = GameState.threshold(level) + 20
	GameState.run["money"] = 400
	SaveManager.save_run()
	GameState.go("office")
	office = await _scene("office")
	await _shot("day_start")
	await _play_day()
	print("FULL DAY office: done %d of %d, quota %d, money %d, reputation %d" % [office.tasks.done,
		office.tasks.appeared, office.quota(), GameState.run["money"], GameState.run["rep"]])
	await _wait(1.0)
	await _shot("summary")
	await _tap(KEY_E)  # step outside
	await _scene("commute")
	await _wait(1.5)
	await _shot("commute")
	var street := await _scene("night_street")
	await _shot("street_start")
	if await street_enter(street, "atelier"):
		await _shot("shop_suits")
		await street_leave(street)
	await street_walk(street, "bar")
	await _shot("street_bar")
	await _evening(street)
	await _scene("morning")
	await _wait(2.0)
	await _shot("morning_after")
	await _tap(KEY_E)
	await _wait(1.5)
	await _shot("next_screen")
	print("FULL DAY %s: day %d began on %s, bought %s, save exists %s" % ["FAILED" if fatal else "OK",
		GameState.run["day"], current_file(), tally["bought"], SaveManager.has_save()])
	remove_files()
	Sound.quit_game(1 if fatal else 0)


var _tutorial_read := 0.0


## With the tutorial on, a callout is read for a moment and then Next is pressed.
func _read_tutorial(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or not ("tutorial" in scene):
		return
	var guide: Variant = scene.get("tutorial")
	if not is_instance_valid(guide) or guide.step == "" or guide.trying or not is_instance_valid(guide.callout):
		_tutorial_read = 0.0
		return
	_tutorial_read += delta
	if _tutorial_read > 0.6:
		_tutorial_read = 0.0
		tally["tutorial_steps"] = tally.get("tutorial_steps", 0) + 1
		guide._next()
