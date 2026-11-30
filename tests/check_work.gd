extends Node
## Checks of the work activities: every kind of assignment is taken, played and finished in
## the real office with key events, as badly and as well as possible; Esc, expiry, theft,
## the copier left running, the assistant, offers on bare floors, rush assignments, texts.
## godot --headless --path . res://tests/check_work.tscn --quit-after 60000
## godot --path . res://tests/check_work.tscn --quit-after 60000 -- shots <folder>

const Staff := preload("res://scripts/staff.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Minigame := preload("res://scripts/minigame.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const PixelFont := preload("res://scripts/pixel_font.gd")
const KEYCODES := {"move_left": KEY_LEFT, "move_up": KEY_UP, "move_right": KEY_RIGHT, "move_down": KEY_DOWN,
	"action": KEY_E, "pause": KEY_ESCAPE}
## A floor of the check's own, used when a real floor lacks the things of an activity.
const TEST_FLOOR := "../../tests/check_work_floor"
const SPOILS := 9    # wrong presses of a sloppy worker before he starts to do it right

var failures: Array = []
var office: Node
var used_test_floor := {}
var _floors: Array = []
var _sections := 0    # a script error ends a section early: that must not pass as success
var _finished := 0    # assignments worked to the end


func _ready() -> void:
	Stats.path = "user://agent_work_stats.json"
	SaveManager.path = "user://agent_work_run.json"
	Config.path = "user://agent_work_settings.json"
	_remove_files()
	Stats.load_stats()
	Texts.load_language("ru")
	Effects.load_choice()
	for position in GameState.positions:
		_floors.append(position["floor"])
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "shots":
		await _shots(args[1])
	else:
		_check_texts()
		await _check_types()
		await _check_interruptions()
		_check_offers()
		_check_rush()
		check(_sections == 4, "only %d of 4 sections ran to the end (script error above?)" % _sections)
		check(_finished >= Balance.TASKS.size() * 2, "only %d assignments were finished" % _finished)
	_remove_files()
	for failure in failures:
		printerr("FAIL: " + failure)
	print("WORK CHECK: %s (%d failures), own test floor used for: %s" % [
		"OK" if failures.is_empty() else "FAILED", failures.size(), used_test_floor.keys()])
	Sound.quit_game(0 if failures.is_empty() else 1)


func _remove_files() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func check(condition: bool, what: String) -> bool:
	if not condition:
		failures.append(what)
	return condition


func frames(count: int = 2) -> void:
	for _i in count:
		await get_tree().process_frame


func key(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEYCODES[action]
		event.physical_keycode = KEYCODES[action]
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


func _open(node: Variant) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion()


# ---------------------------------------------------------------- the office

## Can the floor offer the type, with every object it needs within reach?
func _floor_has(floor_id: String, type: String) -> bool:
	var map := FloorMap.new()
	map.load_floor(floor_id)
	var wanted: Array = Balance.TASKS[type]["objects"].duplicate()
	return wanted.all(func(object): return not map.cells_of(object).is_empty())


## A fresh office of a floor, without thieves; the check's own floor if the real one lacks
## the things.
func _new_office(level: int, types: Array) -> void:
	await _close_office()
	GameState.new_run("Проверка")
	GameState.run["level"] = level
	GameState.run["money"] = 1000
	GameState.run["rep"] = 100
	GameState.run["suit"] = "suit_black"
	GameState.run["suits"] = ["suit_start", "suit_black"]
	GameState.run["watch"] = "watch_chrono"
	GameState.run["watches"] = ["watch_chrono"]
	var floor_id: String = _floors[level]
	if types.any(func(type): return not _floor_has(floor_id, type)):
		floor_id = TEST_FLOOR
		for type in types:
			used_test_floor["%s on floor %d" % [type, level + 1]] = true
	GameState.positions[level]["floor"] = floor_id
	office = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	office.thieves.crew = []
	office.tasks.offers.clear()


func _close_office() -> void:
	if _open(office):
		office.queue_free()
		await frames(2)
	for level in _floors.size():
		GameState.positions[level]["floor"] = _floors[level]


func _employee(id: String) -> RefCounted:
	for employee in office.people:
		if employee.info["id"] == id:
			return employee
	return null


## Puts the hero where the action button points at the wanted person or thing.
func _stand_at(wanted: Dictionary) -> bool:
	var spots: Array = []
	if wanted.has("person"):
		var at: Vector2 = _employee(wanted["person"]).pos
		for way in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			for reach in [32.0, 40.0, 24.0, 12.0]:
				spots.append(at + way * reach)
	else:
		for cell in office.map.cells_of(wanted["object"]):
			for free in office.map.free_neighbours(cell):
				var towards := Vector2(cell - free)
				for push in [0.0, 6.0, 12.0]:
					spots.append(office.map.center(free) + towards * push)
	var standing := spots.filter(func(spot): return not office.map.is_solid(office.map.cell_of(spot)))
	for spot in standing + spots:
		office.player.pos = spot
		var target: Dictionary = office.nearest()
		if target.is_empty():
			continue
		if wanted.has("person") and target["kind"] == "person" and target["person"].info["id"] == wanted["person"]:
			return true
		if wanted.has("object") and target["kind"] == "object" and target["object"] == wanted["object"]:
			return true
	return false


## What a sloppy worker presses instead of the right key, "" if he does the right thing.
func _wrong(window: Control) -> String:
	var game: RefCounted = window.game
	var right: String = game.hint()
	match window.mode:
		"sort", "phone":
			if window.mode == "phone" and not game.answered:
				return ""
			return "move_up" if right != "move_up" else "move_left"
		"file":
			if right != "action":
				return "action"
			return "move_left" if game.gap > 0 else "move_right"
		"copier":
			return "action" if game.state["phase"] in ["place", "count"] else ""
		"report":
			if not game.typing:
				return "action"
			return "move_up" if right != "move_up" else "move_left"
		"stamp", "paper":
			return "action"
		"coffee":
			return "action" if game.phase == "sugar" or game.pouring else ""
		"jam":
			return "move_down"
		"meeting":
			var inside: bool = game.marker >= game.zone - 0.03 and game.marker <= game.zone + game.zone_width() + 0.03
			return "" if inside else "action"
		"contract":
			if not game.signing:
				return "move_left" if right == "move_right" else "move_right"
			return "move_up" if right != "move_up" else "move_left"
	return ""


## Plays the open mini-game with keys until it closes. Sloppy: wrong keys first.
func _play(sloppy: bool) -> void:
	var window: Control = office.minigame
	var spoils := SPOILS if sloppy else 0
	var started := Time.get_ticks_msec()
	while _open(window):
		if Time.get_ticks_msec() - started > 30000:
			check(false, "mini-game hangs: " + window.mode)
			window.close(false)
			return
		var action := ""
		if spoils > 0:
			action = _wrong(window)
			if not action.is_empty():
				spoils -= 1
			elif window.mode != "meeting":
				action = window.hint()
		else:
			action = window.hint()
		if action.is_empty():
			await get_tree().process_frame
		else:
			await key(action)


## Takes an offer from its giver by talking to him and works it to the end.
func _work(type: String, sloppy: bool, tag: String) -> Dictionary:
	office.tasks.offers.clear()
	office.tasks.active.clear()
	office.tasks.done = 0
	office.elapsed = 0.0
	var task: Dictionary = office.tasks.add_offer(type, office.people[1].info["id"])
	if not check(_stand_at({"person": task["giver"]}), tag + "cannot reach the giver"):
		return task
	await key("action")
	if not check(_open(office.modal), tag + "no talk window"):
		return task
	await key("action")   # the first option takes the assignment
	if not check(office.tasks.active.has(task), tag + "not taken"):
		return task
	var guard := 0
	while office.tasks.active.has(task) and guard < 12:
		guard += 1
		var step: Dictionary = office.tasks.step_of(task)
		var title: String = office.tasks.title(task)
		check(title != "" and not title.contains("work."), tag + "no title")
		check(task["carry"] == (step["carry"] and office.tasks.copier_phase(task) in ["", "place"]),
			tag + "carry flag at " + str(step["text"]))
		if office.tasks.copier_phase(task) != "wait":
			check(office.target_points().size() == 1, tag + "no marker at " + str(step["text"]))
		var wanted := {"person": step["person"]} if step.has("person") else {"object": step["object"]}
		if not check(_stand_at(wanted), tag + "cannot reach " + str(wanted)):
			return task
		await key("action")
		if step.get("game", "") == "decision":
			if check(_open(office.modal), tag + "no decision window"):
				await key("action")
		elif step.has("game"):
			if not check(_open(office.minigame) and office.minigame.mode == step["game"], tag + "no mini-game "
					+ str(step["game"])):
				return task
			check(not task.is_empty() and office.busy(), tag + "office not busy")
			await _play(sloppy)
		await frames(2)
	check(not office.tasks.active.has(task), tag + "stuck")
	check(not _open(office.minigame), tag + "mini-game left open")
	_finished += int(not office.tasks.active.has(task))
	return task


func _check_types() -> void:
	var done := {}
	for level in GameState.positions.size():
		var types: Array = []
		for type in Balance.LEVEL_TASKS[level]:
			if not types.has(type):
				types.append(type)
		# every kind once on the lowest floor that has it, sloppy and careful
		var fresh := types.filter(func(type): return not done.has(type))
		for type in fresh:
			done[type] = true
			var pays := {}
			for sloppy in [true, false]:
				var tag := "%s (floor %d, %s): " % [type, level + 1, "sloppy" if sloppy else "careful"]
				await _new_office(level, [type])
				var base := roundi(Balance.TASKS[type]["pay"] * Balance.LEVEL_PAY_MULT[level])
				var money: int = GameState.run["money"]
				var task := await _work(type, sloppy, tag)
				if not office.tasks.done == 1:
					check(false, tag + "not counted")
					continue
				var grade: Dictionary = office.tasks.grade(task)
				var paid: int = task["pay"]
				pays[sloppy] = paid
				if level == 0:
					check(office.tasks.ledger == paid, tag + "ledger")
				else:
					var spent := money + paid - int(GameState.run["money"])
					check(spent == 0 or type == "decision", tag + "money %d" % spent)
				if grade.is_empty():
					check(paid == base, tag + "pay without a mini-game")
				else:
					var wanted := "poor" if sloppy else "great"
					check(grade["name"] == wanted, tag + "grade %s, scores %s" % [grade["name"], task["scores"]])
					check(paid == roundi(base * grade["mult"]), tag + "pay %d of %d" % [paid, base])
				print("  %-9s floor %d %-7s scores %s pay %d rep %d" % [type, level + 1,
					"sloppy" if sloppy else "careful", task["scores"].map(func(s): return snappedf(s, 0.01)), paid,
					task["rep"]])
			if pays.size() == 2 and not type in ["deliver", "decision"]:
				check(pays[false] > pays[true], type + ": quality does not change the pay")
		if level >= 2:
			# the same kinds on a higher floor, carefully
			await _new_office(level, types)
			for type in types:
				await _work(type, false, "%s again on floor %d: " % [type, level + 1])
	check(done.size() == Balance.TASKS.size(), "types never offered: %d of %d" % [done.size(), Balance.TASKS.size()])
	# both printer troubles
	await _new_office(1, ["printer"])
	var seen := {}
	for _i in 30:
		if seen.size() == 2:
			break
		var offer: Dictionary = office.tasks.make_task("printer", office.people[1].info["id"])
		var trouble: String = offer["steps"][0]["game"]
		if not seen.has(trouble):
			seen[trouble] = true
			for sloppy in [true, false]:
				office.tasks.offers.clear()
				office.tasks.active.clear()
				office.tasks.active.append(offer.duplicate(true))
				var task: Dictionary = office.tasks.active[0]
				check(_stand_at({"object": "printer"}), "printer: unreachable")
				await key("action")
				if check(_open(office.minigame), "printer: no mini-game " + trouble):
					await _play(sloppy)
				var score: float = task["scores"].back() if not task["scores"].is_empty() else -1.0
				print("  %-9s %s score %.2f" % [trouble, "sloppy" if sloppy else "careful", score])
				check(score >= 0.85 if not sloppy else score >= 0.0 and score < 0.5, "printer %s score %.2f" % [trouble, score])
	check(seen.size() == 2, "printer: only " + str(seen.keys()))
	_sections += 1


## Takes a task straight into work and opens its mini-game.
func _start(type: String) -> Dictionary:
	office.tasks.offers.clear()
	office.tasks.active.clear()
	office.elapsed = 0.0
	var task: Dictionary = office.tasks.add_offer(type, office.people[1].info["id"])
	office.tasks.take(task)
	var step: Dictionary = office.tasks.step_of(task)
	while step.has("person"):
		office.tasks.advance(task)
		step = office.tasks.step_of(task)
	check(_stand_at({"object": step["object"]}), type + ": unreachable")
	await key("action")
	return task


func _check_interruptions() -> void:
	await _new_office(2, ["report", "meeting", "copier", "phone"])
	GameState.run["money"] = 1000
	check(Cabinet.hire(), "assistant: cannot be hired")
	office.cabinet.sync_assistant()
	# Esc closes the window, the task stays and can be started again; the day goes on
	var task := await _start("report")
	var elapsed: float = office.elapsed
	var left: float = task["time_left"]
	var hero: Vector2 = office.player.pos
	await frames(5)
	await key("move_left")
	check(office.elapsed > elapsed and task["time_left"] < left, "report: the clock stops in a mini-game")
	check(office.player.pos == hero, "report: the hero walks in a mini-game")
	await key("pause")
	check(not _open(office.minigame) and office.tasks.active.has(task) and not _open(office.modal),
		"report: Esc does not just close the mini-game")
	await key("action")
	check(_open(office.minigame), "report: cannot start again")
	# the task expires behind the window
	var window: Control = office.minigame
	task["time_left"] = 0.01
	await frames(3)
	check(not _open(window) and not office.busy() and office.tasks.late == 1, "report: expiry")
	# a thief walks off with the task being played
	task = await _start("meeting")
	window = office.minigame
	office.tasks.active.erase(task)
	await frames(3)
	check(not _open(window) and not office.busy(), "meeting: stolen task keeps its mini-game")
	task = await _start("phone")
	await key("pause")
	office.tasks.active.assign([task])
	check(not office.tasks.steal_task().is_empty() and not task["carry"], "phone: steal")
	await frames(2)
	# the copier goes on while the hero is away
	task = await _start("copier")
	window = office.minigame
	while _open(window) and window.game.state["phase"] != "wait":
		await key(window.hint())
	check(not task["carry"], "copier: still carries the original")
	await key("pause")
	check(office.tasks.copier_phase(task) == "wait" and office.target_points().is_empty(), "copier: no waiting state")
	task["copier"]["wait"] = 0.05
	await get_tree().create_timer(0.2).timeout
	check(office.tasks.copier_phase(task) == "take" and office.target_points().size() == 1, "copier: never ready")
	check(_stand_at({"object": "copier"}), "copier: unreachable")
	await key("action")
	if check(_open(office.minigame), "copier: cannot take the copies"):
		await _play(false)
	check(task["step"] == 1 and task["carry"], "copier: copies not in hand")
	# the assistant takes the last leg
	office.give_to_assistant(task)
	check(office.assistant.is_busy() and not task["carry"], "assistant: carry stays with the hero")
	for _i in 900:
		office._update_assistant(0.1)
		if not office.assistant.is_busy():
			break
	var base := roundi(Balance.TASKS["copier"]["pay"] * Balance.LEVEL_PAY_MULT[2])
	check(office.tasks.done == 1 and task["pay"] == roundi(base * float(Balance.QUALITY_GRADES[0][2])),
		"assistant: copies not paid by quality")
	# a thief claims the credit of a chain: money and count are taken back
	var money: int = GameState.run["money"]
	var claimed: Dictionary = office.tasks.take_credit()
	check(is_same(claimed, task) and office.tasks.done == 0 and GameState.run["money"] == money - task["pay"],
		"credit: not taken back")
	# the day ends with a window open
	await _start("meeting")
	window = office.minigame
	office.advance_time(Balance.DAY_SECONDS)
	check(office.day_over and not _open(window), "day end: mini-game left open")
	await _close_office()
	_sections += 1


## Nothing is offered that the floor cannot do; a floor with everything offers all its kinds.
func _check_offers() -> void:
	GameState.new_run("Проверка")
	for level in GameState.positions.size():
		for floor_id in [_floors[level], TEST_FLOOR]:
			GameState.positions[level]["floor"] = floor_id
			var manager := TaskManager.new()
			manager.setup(level, Staff.alive(level))
			var seen := {}
			for _i in 600:
				var offer := manager.add_offer()
				if offer.is_empty():
					break
				seen[offer["type"]] = true
				for step in offer["steps"]:
					check(not step.has("object") or manager.objects.has(step["object"]),
						"offers: %s needs %s on %s" % [offer["type"], step.get("object"), floor_id])
				manager.offers.clear()
			var wanted := {}
			for type in Balance.LEVEL_TASKS[level]:
				wanted[type] = true
			if floor_id == TEST_FLOOR:
				check(seen.size() == wanted.size(), "offers: test floor %d offers %s" % [level + 1, seen.keys()])
			else:
				var missing := wanted.keys().filter(func(type): return not seen.has(type))
				print("floor %d offers %d kinds, not offered for lack of objects: %s" % [level + 1, seen.size(), missing])
		GameState.positions[level]["floor"] = _floors[level]
	_sections += 1


## Rush assignments: never below RUSH_FROM_LEVEL, never with a chance of 0, always with 1;
## a shorter deadline and a bigger reward; one at a time; heard and written in the offer;
## left alone it costs nothing, late it costs the usual LATE_REP.
func _check_rush() -> void:
	GameState.new_run("Проверка")
	var heard: Array = []
	var listen := func(sound: String): heard.append(sound)
	Sound.played.connect(listen)
	var below := Balance.RUSH_FROM_LEVEL - 1
	if below >= 0:
		var low := TaskManager.new()
		low.rush_chance = 1.0
		low.setup(below, Staff.alive(below))
		for _i in 50:
			check(not low.add_offer().get("rush", false), "rush: offered below level %d" % Balance.RUSH_FROM_LEVEL)
			low.offers.clear()
	var level := Balance.RUSH_FROM_LEVEL
	var never := TaskManager.new()
	never.rush_chance = 0.0
	never.setup(level, Staff.alive(level))
	for _i in 200:
		check(not never.add_offer().get("rush", false), "rush: offered with a chance of 0")
		never.offers.clear()
	var manager := TaskManager.new()
	manager.rush_chance = 1.0
	manager.setup(level, Staff.alive(level))
	check(heard.count("rush") == 0, "rush: the offers waiting in the morning make a sound")
	var rushes := manager.offers.filter(func(offer): return offer.get("rush", false))
	check(rushes.size() == 1, "rush: %d rush offers in the morning instead of 1" % rushes.size())
	manager.offers.clear()
	check(not manager.add_offer("deliver").get("rush", false), "rush: an offer of a given type is a rush")
	manager.offers.clear()
	var rush := manager.add_offer()
	if not check(rush.get("rush", false), "rush: not offered with a chance of 1"):
		Sound.played.disconnect(listen)
		return
	check(heard.count("rush") == 1, "rush: no sound when it comes")
	var plain := manager.make_task(rush["type"], rush["giver"])
	check(rush["time"] == roundf(plain["time"] * Balance.RUSH_TIME_MULT) and rush["time_left"] == rush["time"],
		"rush: deadline %s, plain %s" % [rush["time"], plain["time"]])
	check(rush["pay"] == roundi(plain["pay"] * Balance.RUSH_REWARD_MULT)
		and rush["rep"] == roundi(plain["rep"] * Balance.RUSH_REWARD_MULT),
		"rush: reward %s/%s, plain %s/%s" % [rush["pay"], rush["rep"], plain["pay"], plain["rep"]])
	check(manager.offer_text(rush).begins_with(Texts.t("work.rush_offer", {"n": Balance.RUSH_REWARD_MULT})),
		"rush: the offer does not say so")
	check(not manager.offer_text(plain).contains(Texts.t("work.rush_offer", {"n": Balance.RUSH_REWARD_MULT})),
		"rush: a plain offer says it is a rush")
	# one at a time: while it waits and while it is in work
	for _i in 5:
		check(not manager.add_offer().get("rush", false), "rush: a second one while one waits")
	manager.take(rush)
	for _i in 5:
		check(not manager.add_offer().get("rush", false), "rush: a second one while one is in work")
	# late: the usual penalty
	GameState.run["rep"] = 100
	rush["time_left"] = 0.01
	manager.update(0.1)
	check(not manager.active.has(rush), "rush: not failed when late")
	check(int(GameState.run["rep"]) == 100 + Balance.LATE_REP, "rush: late costs %d" % (int(GameState.run["rep"]) - 100))
	check(manager.rushes == [2, 0, 1], "rush: counted %s" % [manager.rushes])
	GameState.run["money"] = 0
	# done: the bigger reward is paid
	manager.offers.clear()
	var next := manager.add_offer()
	check(next.get("rush", false), "rush: no new one after the last was late")
	manager.take(next)
	var money := int(GameState.run["money"])
	var promised := roundi(manager.make_task(next["type"], next["giver"])["pay"] * Balance.RUSH_REWARD_MULT)
	for _i in 6:   # no mini-game is played, so nothing changes the pay
		manager.advance(next)
	check(not manager.active.has(next) and manager.rushes[1] == 1, "rush: not finished")
	check(int(GameState.run["money"]) - money == promised,
		"rush: paid %d of %d" % [int(GameState.run["money"]) - money, promised])
	# never taken: no penalty at the end of the day
	manager.offers.clear()
	check(manager.add_offer().get("rush", false), "rush: no new one after the last was done")
	var rep := int(GameState.run["rep"])
	manager.finish_day()
	check(int(GameState.run["rep"]) == rep, "rush: a rush offer left alone costs reputation")
	Sound.played.disconnect(listen)
	_sections += 1


## Both languages have the same work texts and every character has a glyph.
func _check_texts() -> void:
	var texts := {}
	for language in ["ru", "en"]:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(
			"res://data/text_parts/work_%s.json" % language))
		if not check(parsed is Dictionary, "texts: broken work_%s.json" % language):
			return
		texts[language] = _flat(parsed)
	check(texts["ru"].keys() == texts["en"].keys(), "texts: keys differ")
	var glyphs: Dictionary = PixelFont.glyphs()
	var pattern := RegEx.create_from_string("\\{[a-z_]+\\}")
	for language in texts:
		for name_of_key in texts[language]:
			var line := str(texts[language][name_of_key])
			for i in line.length():
				if line.unicode_at(i) > 32 and not glyphs.has(line.unicode_at(i)):
					check(false, "texts: no glyph for " + line[i])
			var other := str(texts["en"].get(name_of_key, ""))
			if language == "ru":
				var first := pattern.search_all(line).map(func(found): return found.get_string())
				var second := pattern.search_all(other).map(func(found): return found.get_string())
				first.sort()
				second.sort()
				check(first == second, "texts: placeholders differ in " + name_of_key)


func _flat(node: Variant, prefix: String = "") -> Dictionary:
	var result := {}
	var keys: Array = node.keys() if node is Dictionary else range(node.size())
	for name_of_key in keys:
		var value: Variant = node[name_of_key]
		if value is Dictionary or value is Array:
			result.merge(_flat(value, prefix + str(name_of_key) + "."))
		else:
			result[prefix + str(name_of_key)] = value
	return result


# ---------------------------------------------------------------- screenshots

func _shot(folder: String, file: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [folder, file])


## Presses the right keys until the condition holds.
func _play_until(condition: Callable) -> void:
	var window: Control = office.minigame
	for _i in 2000:
		if not _open(window) or condition.call(window.game):
			return
		if window.hint().is_empty():
			await get_tree().process_frame
		else:
			await key(window.hint())


func _snap(folder: String, file: String, wait: float = 0.12) -> void:
	await get_tree().create_timer(wait).timeout
	await _shot(folder, file)


func _shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for language in ["ru", "en"]:
		Texts.load_language(language)
		await _new_office(4, ["sort", "archive", "copier", "report", "phone", "coffee", "printer", "sign", "meeting",
			"contract"])
		var tag: String = language + "_"
		for mode in ["sort", "file", "copier", "report", "stamp", "phone", "coffee", "paper", "jam", "meeting",
				"contract"]:
			var type: String = {"file": "archive", "stamp": "sign", "paper": "printer", "jam": "printer"}.get(mode, mode)
			office.tasks.offers.clear()
			office.tasks.active.clear()
			office.elapsed = 10.0
			var task: Dictionary = office.tasks.make_task(type, office.people[1].info["id"])
			if mode == "paper" or mode == "jam":
				task["steps"][0]["game"] = mode
				task["steps"][0]["text"] = mode
			office.tasks.active.append(task)
			office.tasks.hold(task)
			while office.tasks.step_of(task).get("game", "") != mode:
				office.tasks.advance(task)
			task["time_left"] = task["time"] * 0.7
			_stand_at({"object": office.tasks.step_of(task)["object"]})
			await key("action")
			if not _open(office.minigame):
				check(false, "shots: no window for " + mode)
				continue
			await _snap(folder, tag + mode + "_1", 0.5)
			match mode:
				"sort", "meeting", "file", "stamp", "jam":
					await _play_until(func(game): return game.count >= 1)
					await _snap(folder, tag + mode + "_2", 0.05)
				"paper":
					await _play_until(func(game): return game.loaded >= 6)
					await _snap(folder, tag + mode + "_2")
				"copier":
					await _play_until(func(game): return game.state["phase"] == "count")
					await _snap(folder, tag + mode + "_2", 0.4)
					await _play_until(func(game): return game.state["phase"] == "wait")
					await _snap(folder, tag + mode + "_3", 1.2)
					await key("pause")
					await _snap(folder, tag + mode + "_office", 0.3)
					task["copier"]["wait"] = 0.01
					await get_tree().create_timer(0.2).timeout
					await key("action")
					await _snap(folder, tag + mode + "_4", 0.4)
				"report":
					await _play_until(func(game): return not game.typing)
					await _snap(folder, tag + mode + "_2", 0.4)
				"phone":
					await _snap(folder, tag + mode + "_ring", 0.2)
					await key("action")
					await _snap(folder, tag + mode + "_2", 0.4)
					await key("pause")
					await _snap(folder, tag + mode + "_office", 0.6)
				"coffee":
					await _play_until(func(game): return game.pouring and game.fill > 0.35)
					await _shot(folder, tag + mode + "_2")
					await _play_until(func(game): return game.phase == "sugar" and game.sugar >= 1)
					await _snap(folder, tag + mode + "_3", 0.4)
				"contract":
					await _play_until(func(game): return game.signing and game.count >= 6)
					await _snap(folder, tag + mode + "_2", 0.4)
			if _open(office.minigame):
				office.minigame.close(false)
			await frames(2)
		# an offer in the talk window, and the toast after a graded task
		office.tasks.offers.clear()
		office.tasks.active.clear()
		var offer: Dictionary = office.tasks.add_offer("contract", office.people[1].info["id"])
		_stand_at({"person": offer["giver"]})
		await key("action")
		await _snap(folder, tag + "offer", 0.6)
		await key("action")
		await _snap(folder, tag + "taken", 0.6)
		office.tasks.advance(offer, 1.0)
		await _snap(folder, tag + "toast", 0.4)
	Texts.load_language("ru")
	await _close_office()
