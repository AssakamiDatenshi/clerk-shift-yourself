extends Node
## Headless check: every script loads and every scene starts. Exit code 0 means OK.

const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Suspicion := preload("res://scripts/suspicion.gd")
const Roulette := preload("res://scripts/roulette_logic.gd")
const BossLetter := preload("res://scripts/boss_letter.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Minigame := preload("res://scripts/minigame.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Difficulty := preload("res://scripts/difficulty.gd")

var failures: Array = []


func _ready() -> void:
	# never touch the player's real save and statistics
	Engine.set_meta("bot", true)   # no tutorial questions
	Stats.path = "user://test_stats.json"
	SaveManager.path = "user://test_run.json"
	Config.path = "user://test_settings.json"
	_remove([Stats.path, SaveManager.path, Config.path])
	Stats.load_stats()
	# the player's own settings were read at startup: start from the defaults
	Texts.load_language(Config.get_value("language"))
	Effects.load_choice()
	await _run()
	_remove([Stats.path, SaveManager.path, Config.path])
	await _silence()
	for failure in failures:
		printerr("FAIL: " + failure)
	print("TESTS: %s (%d failures)" % ["OK" if failures.is_empty() else "FAILED", failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)


func _remove(files: Array) -> void:
	for file in files:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## Stops every sound and gives the audio thread a moment: nothing is left playing at exit.
func _silence() -> void:
	for player in Sound.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	Sound.set_process(false)
	await frames(2)
	OS.delay_msec(150)
	await frames(2)


func check(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _run() -> void:
	_check_scripts()
	_check_texts()
	_check_palettes()
	await _check_font()
	_check_floors()
	_check_walls()
	_check_sound()
	_check_tasks()
	_check_suspicion()
	_check_roulette()
	_check_career()
	await _check_scenes()
	await _check_office()
	await _check_street()
	await _check_catalog()
	await _check_floor_play()
	await _check_finale()
	await _check_firing()
	await _check_effects()
	await _check_life()
	await _check_damaged_files()
	_check_names()
	_check_news()
	await _check_day_end()
	await _check_fates()
	await _check_settings()
	await _check_hints()
	await _check_shark()


## Shift Yourself: holding Shift keeps the hero walking and acting, puts the Shark mask on
## (shades, speed, reputation, suspicion, colours of the floor) and letting go takes it off.
func _check_shark() -> void:
	var mask: GDScript = load("res://scripts/mask.gd")
	# Shift held must not stop the keys of walking and of the action from matching
	# the right Shift is not the mask: Windows opens Filter Keys when it is held for 8 s
	var right := InputEventKey.new()
	right.physical_keycode = KEY_SHIFT
	right.keycode = KEY_SHIFT
	right.location = KEY_LOCATION_RIGHT
	right.shift_pressed = true
	right.pressed = true
	Input.parse_input_event(right)
	Input.flush_buffered_events()
	check(not Input.is_action_pressed("shift"), "shark: the right Shift puts the mask on")
	right = right.duplicate()
	right.pressed = false
	Input.parse_input_event(right)
	Input.flush_buffered_events()
	for pair: Array in [[KEY_SHIFT, "shift"], [KEY_W, "move_up"], [KEY_E, "action"]]:
		var event := InputEventKey.new()
		event.physical_keycode = pair[0]
		event.keycode = pair[0]
		if pair[0] == KEY_SHIFT:
			event.location = KEY_LOCATION_LEFT
		event.shift_pressed = true
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		check(Input.is_action_pressed(pair[1]), "shark: %s does not work with the left Shift held" % pair[1])
	for key in [KEY_E, KEY_W, KEY_SHIFT]:
		var up := InputEventKey.new()
		up.physical_keycode = key
		up.keycode = key
		if key == KEY_SHIFT:
			up.location = KEY_LOCATION_LEFT
		up.pressed = false
		Input.parse_input_event(up)
	Input.flush_buffered_events()
	check(not Input.is_action_pressed("shift"), "shark: Shift stays pressed after release")
	GameState.new_run("Test")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	check(not mask.on and int(Art.hero_look()["glasses"]) != 3, "shark: the day starts in the mask")
	var before := int(GameState.run["suspicion"])
	Input.action_press("shift")
	await frames(20)
	check(mask.on, "shark: Shift does not put the mask on")
	check(int(Art.hero_look()["glasses"]) == 3, "shark: no black shades on the Shark")
	check(is_equal_approx(mask.speed_mult(), Balance.SHARK_SPEED), "shark: no speed")
	check(is_equal_approx(mask.rep_mult(), Balance.SHARK_REP), "shark: no reputation bonus")
	check(office.world < 1.0 and office.world >= Balance.SHARK_WORLD, "shark: the world does not slow down")
	check(is_equal_approx(mask.hunger_mult(), Balance.SHARK_HUNGER), "shark: hunger is not faster")
	var clock_before: float = office.elapsed
	var hunger_before := float(GameState.run["satiety"])
	office.advance_time(1.0 * office.world, 1.0 * mask.hunger_mult())
	check(office.elapsed - clock_before < 1.0, "shark: the clock of the day is not slowed")
	var plain_drain: float = load("res://scripts/day_effects.gd").day_drain(GameState.level()) / Balance.DAY_SECONDS
	check(hunger_before - float(GameState.run["satiety"]) > plain_drain * 1.01, "shark: the stomach is slowed too")
	check(float(office.grade.material.get_shader_parameter("shark")) > 0.0, "shark: the floor keeps its colours")
	check(office.status_text().contains(Texts.t("hud.shark_on", {"n": roundi((Balance.SHARK_REP - 1.0) * 100.0)})),
		"shark: the side panel does not say so")
	mask.grow(10.0)
	check(int(GameState.run["suspicion"]) > before, "shark: suspicion does not grow")
	# a window over the floor takes the mask off
	mask.update(0.1, false)
	check(not mask.on, "shark: the mask stays on under a window")
	Input.action_release("shift")
	await frames(3)
	check(not mask.on, "shark: letting go keeps the mask on")
	# a window over the floor: the mask waits under it and comes back with no new entrance
	Input.action_press("shift")
	await frames(3)
	var window := Control.new()
	office.add_child(window)
	office.modal = window
	await frames(3)
	check(not mask.on and mask.worn(), "shark: the mask does not wait under a window")
	window.queue_free()
	await frames(3)
	check(mask.on, "shark: the mask does not come back after a window")
	# let go under a window: off when it closes, nothing sticks
	window = Control.new()
	office.add_child(window)
	office.modal = window
	await frames(2)
	Input.action_release("shift")
	await frames(2)
	window.queue_free()
	await frames(3)
	check(not mask.worn(), "shark: the mask sticks after a window")
	# the rest is driven by hand, frame by frame
	office.process_mode = Node.PROCESS_MODE_DISABLED
	Input.action_press("shift")
	mask.update(0.016, true)
	check(mask.on, "shark: no mask before hunger")
	GameState.run["satiety"] = 10.0
	check(mask.update(0.016, true) == "starved" and not mask.on and mask.hungry and mask.note == "hungry",
		"shark: hunger does not take the mask off at once")
	check(mask.shown > 0.0, "shark: hunger snaps the picture off instead of fading it")
	check(office.status_text().contains(Texts.t("hud.shark_hungry")), "shark: the side panel says nothing of hunger")
	# held while hungry: nothing; quick presses: one refusal, not a storm of them
	var refused := 0
	for i in 20:
		refused += 1 if mask.update(0.016, true) == "denied" else 0
	for i in 6:
		Input.action_release("shift")
		refused += 1 if mask.update(0.016, true) == "denied" else 0
		Input.action_press("shift")
		refused += 1 if mask.update(0.016, true) == "denied" else 0
	check(refused == 1 and not mask.on, "shark: %d refusals for one hungry spell" % refused)
	check(mask.speed_mult() == 1.0 and mask.rep_mult() == 1.0, "shark: a hungry hero keeps the bonuses")
	# fed again: a signal first, then the mask (the key is still held)
	GameState.run["satiety"] = 90.0
	check(mask.update(0.016, true) == "ready" and mask.note == "ready" and not mask.on, "shark: no signal after a meal")
	check(mask.update(0.016, true) in ["kick", "on"] and mask.on, "shark: the mask does not come back after a meal")
	check(mask.stop() and not mask.worn(), "shark: the end of the day does not take the mask off")
	for i in 60:
		mask.update(0.05, false)
	check(mask.shown == 0.0, "shark: the picture does not fade after the day")
	Input.action_release("shift")
	office.queue_free()
	await frames(2)
	check(not mask.on and mask.shown == 0.0 and mask.note == "", "shark: the mask outlives the office")
	check(not Sound.shark_wanted, "shark: its sound outlives the office")
	# the player's switches
	Effects.toggle_setting("screen_shake")
	check(not Effects.on("shake"), "shark: Screen shake off does not stop the shake")
	Effects.toggle_setting("screen_shake")
	Effects.toggle_setting("bright_effects")
	check(not Effects.on("flash") and not Effects.shark_bright(), "shark: Bright effects off leaves them on")
	Effects.toggle_setting("bright_effects")
	check(Effects.on("shake") and Effects.shark_bright(), "shark: the switches do not come back on")
	GameState.run = {}


## The lines for a new player: the thief, a short quota, the lock of the reputation and the
## evening street; "Show the hints again" of the settings brings all of them back.
func _check_hints() -> void:
	var hints_script: GDScript = load("res://scripts/feedback_hints.gd")
	var thieves: GDScript = load("res://scripts/thieves.gd")
	hints_script.forget_all()
	GameState.new_run("Test")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	office.process_mode = Node.PROCESS_MODE_DISABLED   # only the questions below move it
	var hints: Control = office.hud.hints
	var crew: Array = office.thieves.crew
	office.thieves.crew = []
	check(hints._wanted() == "move", "hints: the first line is not about walking")
	# the day runs out with the quota not met
	office.elapsed = Balance.DAY_SECONDS * (1.0 - hints.QUOTA_LEFT + 0.05)
	check(hints._wanted() == "quota_short", "hints: nothing about a short quota")
	check(hints.text_of("quota_short").contains(str(office.quota())), "hints: the tasks left are not named")
	office.tasks.done = office.quota()
	check(hints._wanted() != "quota_short", "hints: short quota although it is met")
	hints.current = "quota_short"
	hints._watch()
	check(hints.learned.has("quota_short"), "hints: a met quota does not close its line")
	office.tasks.done = 0
	office.elapsed = 0.0
	# the reputation at its ceiling: what to buy and under which sign
	GameState.run["rep"] = Wardrobe.rep_cap()
	check(hints._wanted() == "lock", "hints: nothing about the lock")
	check(hints.text_of("lock").contains(Texts.t("street.places.watch")), "hints: the watch shop is not named")
	hints.current = "lock"
	hints.shown_for = hints.REMINDER
	hints._watch()
	check(hints.learned.has("lock") and hints_script.memory().has("lock"), "hints: the lock line stays")
	GameState.run["level"] = 1
	GameState.run["watch"] = "watch_digital"
	GameState.run["rep"] = Wardrobe.rep_cap()
	check(hints.text_of("lock").contains(Texts.t("street.places.atelier")), "hints: the tailor is not named")
	GameState.run["level"] = 0
	GameState.run["rep"] = 0
	hints.current = ""
	# a thief: first of all, and learned by catching one with the action key
	office.thieves.crew = crew
	var thief: Dictionary = crew[0]
	thief["phase"] = thieves.APPROACH
	check(hints._wanted() == "thief", "hints: nothing about the thief")
	thief["phase"] = thieves.STEAL
	office.player.pos = thief["who"].pos
	var press := InputEventKey.new()
	press.keycode = KEY_E
	press.physical_keycode = KEY_E
	press.pressed = true
	hints._input(press)
	check(hints.learned.has("thief") and hints._wanted() != "thief", "hints: catching a thief teaches nothing")
	# forgotten: in the running office, in the file and for the rest of the game
	var window: Control = load("res://scripts/settings_menu.gd").open(office, func(): pass)
	var menu := choice_menu(window)
	var line := -1
	for i in menu.options.size():
		if menu.options[i]["text"] == Texts.t("settings.hints_reset"):
			line = i
	check(line >= 0, "hints: no line to show them again")
	if line >= 0:
		menu.index = line
		menu.choose()
		await frames(2)
	check(hints.learned.is_empty() and Config.get_value("hints_done") == [] \
		and hints_script.memory().is_empty(), "hints: not forgotten")
	check(choice_menu(office.modal).options.any(func(option):
		return option["text"] == Texts.t("settings.hints_fresh")), "hints: the line does not answer")
	office.queue_free()
	await frames(2)
	# the street says its rule until the hero has been home once
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await frames(3)
	check(street.guide.visible and street.guide.text == Texts.t("hints.street"), "hints: no line on the street")
	street.show_toast("x")
	await frames(2)
	check(not street.guide.visible, "hints: the line covers a message")
	street.toast_time = 0.0
	GameState.leaving = true   # the screen must not change under the check
	street.go_home()
	GameState.leaving = false
	await frames(2)
	check(hints_script.memory().has("street") and not street.guide.visible, "hints: the street line stays")
	hints_script.forget_all()
	await frames(2)
	check(street.guide.visible, "hints: the street line does not come back")
	street.queue_free()
	await frames(2)
	SaveManager.delete_run()


func _check_scripts() -> void:
	for folder in ["res://scripts", "res://autoload", "res://data"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				var script: GDScript = load(folder + "/" + file)
				check(script != null and script.can_instantiate(), "script " + file)


func _check_scenes() -> void:
	GameState.new_run("Test")
	for file in DirAccess.get_files_at("res://scenes"):
		if not file.ends_with(".tscn"):
			continue
		var scene: Node = load("res://scenes/" + file).instantiate()
		check(scene.get_script() != null, "scene without script " + file)
		add_child(scene)
		await frames(5)
		scene.queue_free()
		await frames(1)


## The walls one sees are the walls one bumps into: every wall cell is solid, and a hero
## walking about at the usual speed and at the speed of the Shark (also on long, slow frames)
## never has his feet inside a solid cell.
func _check_walls() -> void:
	const Player := preload("res://scripts/player.gd")
	var ways := [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	for level in GameState.positions.size():
		var map := FloorMap.new()
		map.load_floor(GameState.position_floor(level))
		var tag := "floor %d walls: " % (level + 1)
		var hollow := 0
		for y in map.height:
			for x in map.width:
				if map.is_wall(Vector2i(x, y)) and not map.is_solid(Vector2i(x, y)):
					hollow += 1
		check(hollow == 0, tag + "%d wall cells can be walked through" % hollow)
		for speed in [1.0, Balance.SHARK_SPEED]:
			for delta in [1.0 / 60.0, 1.0 / 20.0, 0.1]:
				seed(level * 31 + int(delta * 100))
				var hero := Player.new()
				hero.pos = map.center(map.spawn)
				var way: Vector2 = ways[0]
				var inside := 0
				for i in 1500:
					if i % 12 == 0:
						way = ways[randi() % 4]
					hero.update(delta * speed, way, map)
					if not map.rect_free(Rect2(hero.pos + Player.BOX.position, Player.BOX.size)):
						inside += 1
				check(inside == 0, tag + "the hero stood in a wall %d times (speed %.2f, frame %.3f s)" % [
					inside, speed, delta])


## Every floor: its size, the things it must have, and the hero can walk up to everybody and
## everything from which the action button works.
func _check_floors() -> void:
	for level in GameState.positions.size():
		var map := FloorMap.new()
		map.load_floor(GameState.position_floor(level))
		var tag := "floor %d: " % (level + 1)
		check(map.width == 20 and map.height == (16 if level == 4 else 14), tag + "size")
		var people := Staff.list(level)
		check(people.size() >= Balance.MIN_STAFF_ALIVE + 2, tag + "not enough people")
		for person in people:
			if person["spot"] != "walk":
				map.block(person["cell"])
		var wanted: Array = ["my_desk", "elevator", "shelf", "copier", "bin"]
		if level == 0:
			wanted.append("sort_table")
		if level >= 1:
			wanted.append_array(["cafeteria", "coffee", "cooler", "phone", "printer"])
		if level >= 2:
			wanted.append_array(["meeting_table", "stamp_desk"])
		if level == 4:
			wanted.append_array(["boss_desk", "red_chair"])
		for object in wanted:
			var usable := map.cells_of(object).filter(func(cell): return map.free_neighbours(cell).any(
				func(free): return not map.path_to(map.spawn, free).is_empty() \
					and map.center(free).distance_to(map.center(cell)) <= Balance.INTERACT_RADIUS))
			check(not usable.is_empty(), tag + "cannot reach " + object)
		for person in people:
			check(not map.path_to(map.spawn, person["cell"]).is_empty(),
				tag + "cannot reach person at " + str(person["cell"]))
		check(map.cells_of("elevator").any(func(cell): return Vector2(cell - map.spawn).length() <= 2.0),
			tag + "the hero does not start beside the elevator")


## Every task type of every level can be completed; deadlines and the intern quota work.
func _check_tasks() -> void:
	for level in GameState.positions.size():
		GameState.new_run("Test")
		GameState.run["level"] = level
		var manager := TaskManager.new()
		manager.setup(level, Staff.alive(level))
		var tag := "tasks %d: " % (level + 1)
		check(manager.offers.size() > 0, tag + "no offers")
		for type in Balance.LEVEL_TASKS[level]:
			var task := manager.add_offer(type, manager.people[0]["id"])
			check(manager.take(task), tag + "cannot take " + type)
			var guard := 0
			while manager.active.has(task) and guard < 10:
				check(manager.title(task) != "", tag + "empty title")
				check(manager.offer_text(task) != "", tag + "empty offer text")
				manager.advance(task)
				guard += 1
			check(not manager.active.has(task), tag + "cannot finish " + type)
		check(GameState.run["rep"] > 0, tag + "no reputation")
		if level == 0:
			check(GameState.run["money"] == 0, tag + "intern paid before the quota")
		else:
			check(GameState.run["money"] > 0, tag + "no pay")
		var slow := manager.add_offer("deliver", manager.people[1]["id"])
		manager.take(slow)
		manager.update(999.0)
		check(manager.late == 1, tag + "deadline ignored")
		while level == 0 and manager.done < int(Balance.DAY_QUOTA[0]):
			var more := manager.add_offer("deliver", manager.people[2]["id"])
			manager.take(more)
			manager.advance(more)
		var summary := manager.finish_day()
		if level == 0:
			check(summary["pay"] > 0 and GameState.run["money"] > 0, tag + "quota not paid")


## Plays an open mini-game with the keys it asks for, without waiting for real frames.
func solve(window: Control) -> void:
	for _i in 6000:
		if window.is_queued_for_deletion():
			return
		var action: String = window.hint()
		if action.is_empty():
			window._process(1.0 / 60.0)
		else:
			window.press(action)


## Does the step a task stands at, whatever it is.
func do_step(office: Node, task: Dictionary) -> void:
	var step: Dictionary = office.tasks.step_of(task)
	if step.has("person"):
		office.interact({"kind": "person", "person": office.people.filter(
			func(e): return e.info["id"] == step["person"])[0]})
		return
	if office.tasks.copier_phase(task) == "wait":
		office.tasks.update(float(task["copier"]["wait"]) + 0.1)
	office.use_object(step["object"])
	if is_instance_valid(office.minigame) and not office.minigame.is_queued_for_deletion():
		var window: Control = office.minigame
		solve(window)
		if not window.is_queued_for_deletion():
			window.close(false)
	elif step.get("game", "") == "decision":
		choice_menu(office.modal).choose()


## Plays inside a real office scene: interactions, every mini-game, the end of the day.
func _check_office() -> void:
	GameState.new_run("Test")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	office.thieves.crew = []
	var giver: Dictionary = office.tasks.offers[0]
	office.player.pos = office.people.filter(func(e): return e.info["id"] == giver["giver"])[0].pos + Vector2(0, 20)
	office.interact(office.nearest())
	check(office.busy(), "office: no talk dialog")
	office.modal.queue_free()
	await frames(2)
	office.tasks.active.clear()
	var sort: Dictionary = office.tasks.add_offer("sort", office.people[0].info["id"])
	office.tasks.take(sort)
	office.use_object("sort_table")
	check(is_instance_valid(office.minigame), "office: no sort mini-game")
	solve(office.minigame)
	await frames(2)
	check(office.tasks.step_of(sort).get("object", "") == "shelf", "office: sorting does not lead to the archive")
	do_step(office, sort)
	do_step(office, sort)
	check(not office.tasks.active.has(sort), "office: the sorting chain did not finish")
	await frames(2)
	for mode in Minigame.ACTIVITIES:
		var play: Control = Minigame.new()
		office.add_child(play)
		play.setup(mode)
		solve(play)
		check(play.is_queued_for_deletion(), "mini-game does not finish: " + mode)
		check(play.quality() >= 0.99, "mini-game: a flawless play is not flawless: " + mode)
		await frames(1)
	office.advance_time(Balance.DAY_SECONDS)
	check(office.day_over and office.busy(), "office: the day does not end")
	office.queue_free()
	await frames(2)


func _check_suspicion() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 1
	var target: Dictionary = Suspicion.targets(1)[0]
	check(target["key"], "suspicion: key characters are not first")
	var neutral := Suspicion.gain(target)
	GameState.change_relation(target["id"], -4)
	check(Suspicion.gain(target) > neutral, "suspicion: bad relations do not add")
	GameState.change_relation(target["id"], 8)
	check(Suspicion.gain(target) < neutral, "suspicion: good relations do not help")
	var before := Staff.alive(1).size()
	Suspicion.plan(target)
	check(GameState.run["suspicion"] == 0, "suspicion: applied before the morning")
	GameState.start_new_day()
	check(GameState.run["suspicion"] > 0, "suspicion: not applied")
	check(Staff.alive(1).size() == before - 1, "suspicion: target still alive")
	check(str(GameState.run["news"]).contains(target["name"]), "suspicion: no announcement")
	var high: int = GameState.run["suspicion"]
	GameState.start_new_day()
	check(GameState.run["suspicion"] == high - Balance.SUSPICION_DAILY_DECAY, "suspicion: no daily decay")
	while Suspicion.can_eliminate(1):
		Suspicion.plan(Suspicion.targets(1)[0])
		GameState.start_new_day()
	check(Staff.alive(1).size() == Balance.MIN_STAFF_ALIVE, "suspicion: staff limit")


func choice_menu(window: Node) -> Node:
	return window.find_children("*", "VBoxContainer", true, false)[0]


## The catalogue shows every model at any money; it buys only in its shop, after a question.
func _check_catalog() -> void:
	const Catalog := preload("res://scripts/catalog.gd")
	GameState.new_run("Test")
	GameState.run["level"] = 2
	GameState.run["money"] = 100
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await frames(3)
	var window: Control = Catalog.open(street, "cars")
	await frames(2)
	check(window.entries.size() == Balance.CAR_PRICES.size(), "catalog: every car is listed")
	check(window.entries.all(func(entry): return not window.can_buy(entry)), "catalog: buys outside the shop")
	window.queue_free()
	await frames(2)
	load("res://scripts/shops.gd")._catalog(street, "cars", "cars")
	await frames(2)
	window = street.modal
	check(window.menu.index == 0 and not window.can_buy(window.entries[0]), "catalog: buys without money")
	window.menu.choose()
	await frames(2)
	check(street.modal == window and GameState.run["car"] == 0, "catalog: a purchase without money went on")
	GameState.run["money"] = 100000
	window.menu.choose()
	await frames(2)
	check(is_instance_valid(street.modal) and street.modal.has_meta("confirm"), "catalog: a purchase does not ask")
	if is_instance_valid(street.modal) and street.modal.has_meta("confirm"):
		var ask := choice_menu(street.modal)
		ask.index = 1
		ask.choose()
		await frames(2)
		check(GameState.run["car"] == 1 and street.visited.has("cars"), "catalog: the car was not bought")
	window = Catalog.open(street, "hair", Callable(), "", Callable(), true)
	await frames(2)
	check(window.entries.size() == (Balance.LOOK_PRICES["hair"] as Array).size() and window.owned(window.entries[0])
		and not window.owned(window.entries[1]), "catalog: browsing from the menu sees the run")
	street.queue_free()
	await frames(2)


## Walks into every place of the street and buys something; every purchase asks first.
func _check_street() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 2
	GameState.run["money"] = 100000
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await frames(3)
	# "No" is selected first, takes no money and reopens the shop
	street.pos.x = street.PLACES.filter(func(place): return place[0] == "bar")[0][1]
	street.enter("bar")
	choice_menu(street.modal).choose()
	await frames(2)
	check(street.busy() and street.modal.has_meta("confirm"), "street: the bar does not ask")
	if street.busy() and street.modal.has_meta("confirm"):
		check(choice_menu(street.modal).index == 0, "street: yes is selected first")
		choice_menu(street.modal).choose()
		await frames(2)
		check(street.busy() and not street.modal.has_meta("confirm") and not street.visited.has("bar")
			and GameState.run["money"] == 100000, "street: no does not lead back to the bar")
		if street.busy():
			street.modal.queue_free()
			await frames(2)
	for place in street.PLACES:
		var id: String = place[0]
		street.pos.x = place[1]
		check(street.nearby() == id, "street: cannot reach " + id)
		street.enter(id)
		check(street.busy(), "street: nothing happens at " + id)
		if id != "home" and street.busy():
			choice_menu(street.modal).choose()
			await frames(2)
			if id == "alley":
				var menu := choice_menu(street.modal)
				menu.index = 1
				menu.choose()
				await frames(2)
				check(street.busy() and street.modal.has_method("finish"), "street: no scene in the alley")
				if street.busy() and street.modal.has_method("finish"):
					street.modal.finish()
			else:
				check(street.busy() and street.modal.has_meta("confirm"), "street: no question at " + id)
				if street.busy() and street.modal.has_meta("confirm"):
					var ask := choice_menu(street.modal)
					ask.index = 1
					ask.choose()
			await frames(2)
			check(street.visited.has(id), "street: nothing bought at " + id)
		street.dim = 0.0
		if street.busy():
			street.modal.queue_free()
		await frames(2)
	check(GameState.run["watch"] != "" and GameState.run["suit"] != "suit_start" and GameState.run["car"] == 1,
		"street: shopping")
	check(GameState.card_points() >= 1 and GameState.run["pending_kill"] != "", "street: card or target")
	check(GameState.run["dinner"] and not GameState.run["meds_bought"].is_empty(), "street: dinner or medicine")
	street.queue_free()
	await frames(2)
	GameState.run["level"] = 0
	check(GameState.unlocked("bar") and not GameState.unlocked("alley"), "street: intern locks")


## The letter from the boss and the wheel behind it.
func _check_roulette() -> void:
	GameState.new_run("Test")
	var clean := Roulette.chances(GameState.run)
	var sum := 0.0
	for sector in Roulette.SECTORS:
		sum += clean[sector]
	check(is_equal_approx(sum, 1.0), "roulette: sum")
	GameState.run["counters"]["kills"] = 3
	check(Roulette.chances(GameState.run)["fire"] > clean["fire"], "roulette: kills ignored")
	check(Roulette.pick(GameState.run, 0.0) == "nothing" and Roulette.pick(GameState.run, 0.9999999) == "promote",
		"roulette: pick")
	var odd := Roulette.percents({"nothing": 0.304, "demote": 0.404, "fire": 0.282, "promote": 0.01})
	check(odd["nothing"] + odd["demote"] + odd["fire"] + odd["promote"] == 100, "roulette: percents")
	GameState.run["level"] = GameState.positions.size() - 1
	check(Roulette.chances(GameState.run)["promote"] == 0.0, "roulette: the boss can be promoted")
	GameState.new_run("Test")
	GameState.add_suspicion(500)
	check(BossLetter.chance(GameState.run) == 0.0, "letter: it may come before the first day for letters")
	GameState.run["day"] = Balance.LETTER_FIRST_DAY
	var loud := BossLetter.chance(GameState.run)
	GameState.run["suspicion"] = 0
	check(loud > BossLetter.chance(GameState.run) and loud < 1.0, "letter: suspicion does not matter, or it is sure")
	GameState.run["level"] = 2
	GameState.run["letter"] = {"reason": "rumors"}
	SaveManager.save_run()
	check(GameState.after_morning() == "roulette", "letter: no wheel")
	# quitting in the middle of the day does not escape it
	check(SaveManager.load_run() and GameState.after_morning() == "roulette", "letter: dodged by loading the morning")
	GameState.apply_fate("demote")
	check(GameState.level() == 1 and GameState.run["rep"] == GameState.threshold(1), "roulette: demotion")
	check(GameState.after_morning() != "roulette" and SaveManager.has_save(), "roulette: not cleared or saved")
	var fired_before := int(Stats.data["fired"])
	GameState.apply_fate("fire")
	check(not SaveManager.has_save() and int(Stats.data["fired"]) == fired_before + 1, "roulette: firing")


## Buys and puts on what a position asks for.
func dress(level: int) -> void:
	for kind in Wardrobe.KINDS:
		var tier := Wardrobe.required(kind, level)
		if Wardrobe.tier(kind) < tier:
			var id := Wardrobe.cheapest(kind, tier)
			GameState.add_money(Wardrobe.price_of(kind, id))
			check(Wardrobe.wear(kind, id), "career: cannot wear " + id)


func _check_career() -> void:
	GameState.new_run("Test")
	for level in range(1, GameState.positions.size()):
		check(not GameState.can_promote(), "career: promoted without reputation")
		GameState.run["rep"] = GameState.threshold(level - 1)
		check(not Wardrobe.missing().is_empty(), "career: nothing to buy for " + str(level))
		GameState.add_rep(100000)
		check(int(GameState.run["rep"]) == Wardrobe.rep_cap() and Wardrobe.capped(), "career: no cap")
		check(not GameState.can_promote(), "career: promoted without the clothes")
		dress(level - 1)
		GameState.add_rep(1)
		check(int(GameState.run["rep"]) >= GameState.threshold(level), "career: the cap stays after buying")
		check(GameState.after_morning() == "promotion", "career: no promotion to " + str(level))
		GameState.run["rep"] = GameState.threshold(level)
		GameState.promote()
		check(GameState.level() == level, "career: level")
	check(GameState.is_top() and not GameState.can_promote(), "career: above the top")
	check(int(Stats.data["best_level"]) == 4, "career: best level")
	# promotion depends on reputation and clothes only
	GameState.new_run("Test")
	GameState.run["money"] = 1000000
	GameState.run["day"] = 500
	dress(0)
	GameState.run["rep"] = GameState.threshold(1) - 1
	check(not GameState.can_promote(), "career: promoted below the threshold")
	GameState.run["cards"].append("card_platinum")
	GameState.run["card"] = "card_platinum"
	check(GameState.threshold(1) == int(Balance.PROMOTION_REP[1]), "career: threshold changed by a card")
	GameState.start_new_day()
	check(not GameState.can_promote(), "career: promoted by time or money")
	# but a card and a better suit make earned reputation bigger
	GameState.run["rep"] = 0
	GameState.run["suit"] = "suit_black"
	check(GameState.add_rep(10) > 10, "career: no bonus for status")
	GameState.run["rep"] = 100
	check(GameState.add_rep(Balance.LATE_REP) == int(Balance.LATE_REP), "career: late penalty")
	GameState.new_run("Test")
	GameState.run["level"] = 1
	var meal: RefCounted = load("res://scripts/lunch.gd").new()
	meal.level = 1
	check(meal.eat("tea", Balance.LUNCH_END - 1) > 0, "career: no reputation for a lunch on time")


## On every floor: every kind of task is finished on the real floor, lunch and the assistant
## work.
func _check_floor_play() -> void:
	for level in GameState.positions.size():
		GameState.new_run("Test")
		GameState.run["level"] = level
		GameState.run["money"] = 1000
		GameState.run["watch"] = "watch_digital"
		GameState.run["watches"] = ["watch_digital"]
		var tag := "play %d: " % (level + 1)
		if level >= Balance.ASSISTANT_FROM_LEVEL:
			check(Cabinet.hire(), tag + "cannot hire the assistant")
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await frames(3)
		office.thieves.crew = []
		check((office.assistant != null) == (level >= Balance.ASSISTANT_FROM_LEVEL), tag + "assistant presence")
		check(not office.chair_ready(), tag + "chair open at the start")
		var done := {}
		for type in Balance.LEVEL_TASKS[level]:
			if done.has(type):
				continue
			done[type] = true
			check(office.tasks.possible(type), tag + "the floor cannot offer " + type)
			office.tasks.active.clear()
			var task: Dictionary = office.tasks.add_offer(type, office.people[0].info["id"])
			office.tasks.take(task)
			var guard := 0
			while office.tasks.active.has(task) and guard < 8:
				guard += 1
				var points: Array = office.target_points()
				var markers := int(office.tasks.copier_phase(task) != "wait") + int(office.chair_ready())
				check(points.size() == markers, tag + "wrong markers for " + type)
				do_step(office, task)
				await frames(2)
			check(not office.tasks.active.has(task), tag + "stuck on " + type)
		if office.assistant:
			office.tasks.active.clear()
			var errand: Dictionary = office.tasks.add_offer("deliver", office.people[0].info["id"])
			office.tasks.take(errand)
			var done_before: int = office.tasks.done
			office.give_to_assistant(errand)
			check(office.assistant.is_busy(), tag + "assistant did not take the papers")
			for _i in 600:
				office._update_assistant(0.1)
				if not office.assistant.is_busy():
					break
			check(office.tasks.done == done_before + 1, tag + "assistant did not deliver")
		if level >= Balance.LUNCH_FROM_LEVEL:
			office.elapsed = Balance.DAY_SECONDS * float(Balance.LUNCH_START + 5 - Balance.DAY_START) \
				/ (Balance.DAY_END - Balance.DAY_START)
			check(office.lunch.is_open(office.clock()), tag + "lunch closed at lunch time")
			# a colleague with an assignment in the way does not hide the open canteen
			var counter: Vector2i = office.map.cells_of("cafeteria")[0]
			var beside: Array = office.map.free_neighbours(counter).filter(func(cell):
				return office.map.center(cell).distance_to(office.map.center(counter)) <= Balance.INTERACT_RADIUS)
			office.tasks.active.clear()
			office.tasks.offers.clear()
			office.tasks.add_offer("deliver", office.people[0].info["id"])
			var home: Vector2 = office.people[0].pos
			office.player.pos = office.map.center(beside[0])
			office.people[0].pos = office.player.pos + Vector2(10, 0)
			check(office.nearest().get("object", "") == "cafeteria", tag + "canteen hidden by a colleague")
			office.people[0].pos = home
			await eat_lunch(office, tag)
		office.queue_free()
		await frames(2)
	GameState.new_run("Test")
	GameState.run["level"] = 1
	GameState.run["rep"] = 100
	var lunch: RefCounted = load("res://scripts/lunch.gd").new()
	lunch.level = 1
	lunch.update(Balance.LUNCH_END + 1)
	lunch.update(Balance.LUNCH_END + 2)
	check(GameState.run["counters"]["missed_lunch"] == 1 and GameState.run["rep"] < 100, "lunch: miss")


## Joins the queue at the counter, waits for the turn, takes the first meal and plays the
## counter game.
func eat_lunch(office: Node, tag: String) -> void:
	office.use_object("cafeteria")
	check(office.lunch_queue.has_hero() and not office.busy(), tag + "the hero is not in the queue")
	for _i in 900:
		if office.busy() or not office.lunch_queue.has_hero():
			break
		office._process(0.1)
	check(office.busy() and is_instance_valid(office.modal), tag + "the queue never offers the menu")
	if not office.busy():
		return
	choice_menu(office.modal).choose()
	check(office.lunch.eaten and GameState.run["counters"]["lunches"] == 1, tag + "lunch not eaten")
	await frames(2)
	check(is_instance_valid(office.minigame), tag + "no game at the counter")
	if is_instance_valid(office.minigame):
		solve(office.minigame)
	await frames(2)
	check(not office.lunch_queue.has_hero(), tag + "the hero stays in the queue")


## The chair opens after enough business; the ending records the run and removes the save.
func _check_finale() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 4
	SaveManager.save_run()
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	office.use_object("red_chair")
	check(not office.day_over, "finale: the chair is open too early")
	office.tasks.done = Balance.BOSS_TASKS
	check(office.chair_ready() and office.target_points().size() == 1, "finale: no chair marker")
	office.advance_time(Balance.DAY_SECONDS)
	check(office.day_over, "finale: day end")
	office.queue_free()
	await frames(2)
	var finals := int(Stats.data["finals"])
	var ending: Node = load("res://scenes/ending.tscn").instantiate()
	add_child(ending)
	await frames(2)
	check(int(Stats.data["finals"]) == finals + 1 and not SaveManager.has_save(), "finale: run not recorded")
	ending.scene.finish()   # one key skips the scene
	await frames(3)
	check(ending.credits_shown, "finale: no credits")
	ending.queue_free()
	await frames(2)


func _check_sound() -> void:
	for sound in Sound.VOLUME:
		var stream: AudioStream = Sound.stream(sound)
		check(stream != null and stream.get_length() > 0.0, "sound: " + sound)
	for kind in ["office", "street", ""]:
		Sound.ambience(kind)
		Sound._process(20.0)
	# the Shark's own track rises over the office and stops with the Shark
	Sound.ambience("office")
	Sound.shark_mode(true)
	Sound._process(1.0)
	check(Sound.shark_music.playing and Sound.shark_music.stream != null, "sound: the Shark's track does not play")
	Sound.shark_mode(false)
	Sound._process(5.0)
	check(not Sound.shark_music.playing, "sound: the Shark's track outlives the Shark")
	Sound.ambience("")
	Sound._process(20.0)


## Both languages have the same keys and the same {placeholders}, with the area files laid
## over the main ones.
func _check_texts() -> void:
	var language: String = Texts.language
	var russian: Dictionary = _texts_of("ru")
	var english: Dictionary = _texts_of("en")
	Texts.load_language(language)
	check(russian.size() == english.size(), "texts: different number of keys")
	var pattern := RegEx.create_from_string("\\{[a-z_]+\\}")
	for key in russian:
		if not english.has(key):
			check(false, "texts: no English text " + key)
			continue
		var first := pattern.search_all(str(russian[key])).map(func(found): return found.get_string())
		var second := pattern.search_all(str(english[key])).map(func(found): return found.get_string())
		first.sort()
		second.sort()
		check(first == second, "texts: placeholders differ in " + key)


func _texts_of(language: String) -> Dictionary:
	Texts.load_language(language)
	return _flat(Texts.data)


func _flat(node: Dictionary, prefix: String = "") -> Dictionary:
	var result := {}
	for key in node:
		if node[key] is Dictionary:
			result.merge(_flat(node[key], prefix + key + "."))
		else:
			result[prefix + key] = node[key]
	return result


## Every floor lists every colour; the colourfulness grows with the floor.
func _check_palettes() -> void:
	check(Art.palettes.size() == GameState.positions.size(), "palettes: one per floor")
	var keys: Array = Art.palettes[0]["colors"].keys()
	for level in Art.palettes.size():
		var colors: Dictionary = Art.palettes[level]["colors"]
		check(colors.keys().size() == keys.size() and colors.has_all(keys), "palettes: keys of floor %d" % (level + 1))
		for key in colors:
			check(Color.html_is_valid(str(colors[key])), "palettes: bad colour %s on floor %d" % [key, level + 1])
		if level > 0:
			check(Art.palettes[level]["saturation"] > Art.palettes[level - 1]["saturation"], "palettes: saturation order")


## Days below the quota give warnings; the last one usually demotes and now and then fires.
## No cheat keys remain.
func _check_firing() -> void:
	GameState.warning_roll = 0.99   # the demotion
	GameState.new_run("Test")
	GameState.run["level"] = 2
	SaveManager.save_run()
	for attempt in range(1, Balance.MAX_WARNINGS + 1):
		var fired: bool = GameState.give_warning()
		check(not fired and GameState.last_penalty == ("demoted" if attempt == Balance.MAX_WARNINGS
			else "warning"), "firing: wrong penalty %d" % attempt)
	check(SaveManager.load_run() and GameState.level() == 1 and GameState.warnings() == 0,
		"firing: the demotion is not on disk")
	GameState.warning_roll = 0.0    # the dismissal
	GameState.new_run("Test")
	GameState.run["level"] = 1
	SaveManager.save_run()
	var fired_before := int(Stats.data["fired"])
	for attempt in range(1, Balance.MAX_WARNINGS + 1):
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await frames(3)
		var rep: int = GameState.run["rep"]
		var key := InputEventKey.new()
		key.keycode = KEY_F1
		key.physical_keycode = KEY_F1
		key.pressed = true
		office._unhandled_input(key)
		check(GameState.run["rep"] == rep, "firing: a cheat key still works")
		office._pause_menu()
		var menu := choice_menu(office.modal)
		check(menu.options.size() == 7, "firing: the pause menu changed")
		menu.index = 1
		menu.choose()
		await frames(2)
		check(not office.day_over, "firing: the day ended without a confirmation")
		menu = choice_menu(office.modal)
		menu.index = 1
		menu.choose()
		await frames(2)
		check(office.day_over and GameState.warnings() == attempt, "firing: no warning %d" % attempt)
		check(office.fired == (attempt == Balance.MAX_WARNINGS), "firing: wrong moment %d" % attempt)
		if attempt < Balance.MAX_WARNINGS:
			var kept := GameState.warnings()
			check(SaveManager.load_run() and GameState.warnings() == kept, "firing: warning lost on reload")
		office.queue_free()
		await frames(2)
	check(not SaveManager.has_save() and int(Stats.data["fired"]) == fired_before + 1, "firing: run not closed")
	check(GameState.last_penalty == "fired", "firing: penalty not named")
	GameState.warning_roll = -1.0
	# a day that meets the quota costs nothing
	GameState.new_run("Test")
	var good: Node = load("res://scenes/office.tscn").instantiate()
	add_child(good)
	await frames(3)
	good.tasks.done = good.quota()
	good.end_day()
	check(GameState.warnings() == 0 and not good.fired, "firing: punished a good day")
	good.queue_free()
	await frames(2)
	# the welcome screen names the quota of the run's difficulty, not the base one
	GameState.new_run("Test", "shark")
	GameState.run["level"] = 4
	var welcome: Node = load("res://scenes/promotion.tscn").instantiate()
	add_child(welcome)
	await frames(3)
	var quota_line := Texts.t("promotion.quota", {"quota": Difficulty.quota(4), "max": Balance.MAX_WARNINGS, "n": 0})
	check(Difficulty.quota(4) != int(Balance.DAY_QUOTA[4]), "firing: the shark quota equals the base one")
	check(welcome._lines.any(func(line): return line[0] == quota_line), "firing: the welcome shows another quota")
	welcome.queue_free()
	await frames(2)


## Every character used by the texts has a picture in the pixel font.
func _check_font() -> void:
	var glyphs: Dictionary = load("res://scripts/pixel_font.gd").glyphs()
	var missing := {}
	var chosen: String = Texts.language
	for language in ["ru", "en"]:
		for value in _texts_of(language).values():
			var line := str(value)
			for i in line.length():
				var code := line.unicode_at(i)
				if code > 32 and not glyphs.has(code):
					missing[line[i]] = true
	Texts.load_language(chosen)
	check(missing.is_empty(), "font: no glyph for " + " ".join(missing.keys()))
	for code in glyphs:
		var glyph: Dictionary = glyphs[code]
		check(int(glyph["top"]) + glyph["rows"].size() <= 11, "font: glyph too tall " + String.chr(code))
	check(Art.font().get_string_size("Клерк", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > 20, "font: not built")
	check(is_equal_approx(Art.font().get_height(11), 11.0), "font: lines are %.1f px high" % Art.font().get_height(11))
	# a window's text must not run into its options
	var window: Control = load("res://scripts/dialog.gd").open(self, "Заголовок", "один\nдва\nтри\nчетыре\nпять",
		[{"text": "ok"}])
	await frames(2)  # a wrapped label measures itself after its width is known
	var labels := window.find_children("*", "Label", false, false)
	var body: Label = labels[1]
	var menu := window.find_children("*", "VBoxContainer", false, false)[0] as Control
	# the lines really laid out, not the cached minimum size (stale right after a fresh clone)
	var text_height := body.get_line_count() * (body.get_line_height() + body.get_theme_constant("line_spacing"))
	check(body.get_line_count() == 5 and body.position.y + text_height <= menu.position.y,
		"font: window text overlaps the options")
	window.queue_free()


## Low quality switches the lights and shadows off in a running office, high brings them back.
func _check_effects() -> void:
	var names: Array = Effects.presets["high"].keys()
	check(Effects.presets["medium"].has_all(names), "effects: presets differ")
	GameState.new_run("Test")
	Effects.set_quality("high")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	var lighting: Node = office.view.lighting
	check(lighting.lights.size() > 10 and lighting.occluders.size() > 20, "effects: no lights")
	check(lighting.modulate_node.visible and lighting.lights[0]["node"].shadow_enabled, "effects: high is dark")
	var casting: Array = lighting.lights.filter(func(item): return item["node"].shadow_enabled)
	check(casting.size() >= 3 and casting.size() <= 16, "effects: %d lights cast shadows" % casting.size())
	Effects.toggle()
	check(Effects.quality == "medium", "effects: toggle")
	check(not lighting.modulate_node.visible and not lighting.lights[0]["node"].visible \
		and not lighting.occluders[0].visible, "effects: low keeps lights on")
	Effects.load_choice()
	check(Effects.quality == "medium", "effects: choice not saved")
	Effects.set_quality("high")
	check(lighting.modulate_node.visible, "effects: high does not return")
	office.queue_free()
	await frames(2)


## Colleagues drink, talk and type; papers fly only with particles; activities change nothing.
func _check_life() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 1
	Effects.set_quality("high")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	var before: Dictionary = GameState.run.duplicate(true)
	var seen := {}
	for _i in 1200:
		office.life.update(0.1, office.people)
		for employee in office.people:
			employee.update(0.1, office.map, Vector2(-500, -500), [], office.coffee_spots)
			if employee.activity != "":
				seen[employee.activity] = true
		office.view.update(0.1)
	check(seen.has("drink") and seen.has("talk"), "life: nobody drinks or talks " + str(seen.keys()))
	office.view.papers.burst(Vector2(100, 100), 3)
	check(office.view.papers.items.size() >= 3, "life: no flying paper")
	Effects.set_quality("medium")
	office.view.papers.update(0.1)
	check(office.view.papers.items.is_empty(), "life: paper flies on low quality")
	check(GameState.run == before, "life: activities changed the run")
	Effects.set_quality("high")
	office.queue_free()
	await frames(2)


func _store(file: String, content: String) -> void:
	FileAccess.open(file, FileAccess.WRITE).store_string(content)


## Opens a scene for a few frames: a damaged value would raise errors or leave it empty.
func _show(scene_name: String) -> void:
	var scene: Node = load("res://scenes/%s.tscn" % scene_name).instantiate()
	add_child(scene)
	await frames(4)
	check(scene.get_child_count() > 0, "damaged: nothing on screen " + scene_name)
	scene.queue_free()
	await frames(2)


## Broken, empty and old save, statistics and settings files never crash the game.
func _check_damaged_files() -> void:
	for content in ["", "{", "not json", "[1, 2]", "null", "{}", "{\"name\": 5}"]:
		_store(SaveManager.path, content)
		check(not SaveManager.has_save() and not SaveManager.load_run(), "damaged save accepted: " + content)
	SaveManager.delete_run()
	check(not FileAccess.file_exists(SaveManager.path), "damaged save not deleted")
	# an old save with most keys missing
	_store(SaveManager.path, "{\"name\": \"Old\", \"level\": 2, \"roulette\": true, \"counters\": {\"tasks\": 7}}")
	check(SaveManager.load_run(), "old save refused")
	var run: Dictionary = GameState.run
	check(run.has_all(GameState.fresh_run("x").keys()), "old save: keys missing")
	check(run["level"] == 2 and run["counters"]["tasks"] == 7 and run["counters"]["kills"] == 0, "old save: values")
	check(not run.has("roulette") and run["letter"].get("reason", "") == "rumors", "old save: pending roulette")
	var seed_value: int = run["seed"]
	check(SaveManager.load_run() and GameState.run["seed"] == seed_value, "old save: the floors change on reload")
	run = GameState.run
	for scene_name in ["morning", "office", "night_street"]:
		await _show(scene_name)
	# values of the wrong kind or out of range
	_store(SaveManager.path, JSON.stringify({"name": "Bad", "level": 99, "day": -3, "money": "much", "rep": null,
		"suspicion": 900, "relations": {"max": "x"}, "dead": "max", "talked": [1], "watch": "yes",
		"card": {"paper": 50}, "suit": -1, "look": [], "car": 12, "car_model": "boat", "pending_kill": "nobody",
		"news": [3, null], "counters": {"tasks": "x", "late": -4}, "news_data": ["x", [1, 2]]}))
	check(SaveManager.load_run(), "damaged values: save refused")
	run = GameState.run
	check(run["level"] == 4 and run["day"] == 1 and run["money"] == 0 and run["suspicion"] == Balance.SUSPICION_MAX,
		"damaged values: numbers not repaired")
	check(run["card"] == "card_platinum" and run["suit"] == "suit_start" and run["car"] == 3 and run["dead"] == [] and run["news"] == []
		and run["relations"] == {}, "damaged values: parts not repaired")
	for scene_name in ["morning", "office", "night_street", "roulette"]:
		await _show(scene_name)
	GameState.start_new_day()
	check(run["pending_kill"] == "" and run["dead"].is_empty(), "damaged values: unknown target")
	SaveManager.delete_run()
	# saves from before the made-up makes keep their top car: a 7-letter id was the red one,
	# a 5-letter id starting with "l" the yellow one
	for old: Array in [["lemon", "castellan"], ["falcon7", "rossetti"]]:
		_store(SaveManager.path, JSON.stringify({"name": "Old", "level": 4, "car": 3, "car_model": old[0]}))
		check(SaveManager.load_run() and GameState.run["car_model"] == old[1], "old car id %s kept as %s" % old)
		SaveManager.delete_run()
	# statistics
	for content in ["", "garbage", "[]", "{\"runs\": \"x\", \"history\": 5, \"best_level\": 40}",
			"{\"history\": [1, {}, {\"name\": \"A\", \"level\": 9, \"result\": \"?\"}]}"]:
		_store(Stats.path, content)
		Stats.load_stats()
		check(Stats.data.has_all(Stats.defaults().keys()) and Stats.data["best_level"] <= 4,
			"damaged statistics: " + content)
		await _show("stats")
		GameState.new_run("Test")
		Stats.run_ended(GameState.run, "fired")
		check(Stats.data["fired"] == 1, "damaged statistics: cannot record after " + content)
	_remove([Stats.path, SaveManager.path])
	Stats.load_stats()
	# settings
	for content in ["", "{", "[]", "{\"language\": \"fr\", \"volume\": \"loud\", \"muted\": 3, \"quality\": 1}"]:
		_store(Config.path, content)
		for key in ["language", "volume", "music_volume", "muted", "quality", "debug_panel", "fullscreen", "hints_done"]:
			check(typeof(Config.get_value(key)) == typeof(Config.defaults[key]) or key.ends_with("volume"),
				"damaged settings: %s after %s" % [key, content])
		# no choice saved: the language of a first start; an unknown one: the fallback of the defaults
		var language_wanted: String = Config.defaults["language"] if content.contains("language") \
			else Config.first_language()
		check(Config.get_value("language") == language_wanted, "damaged settings: language")
	_store(Config.path, "{\"hints_done\": \"all\"}")
	check(Config.get_value("hints_done") == [], "damaged settings: list of hints")
	Config.get_value("hints_done").append("x")
	check(Config.get_value("hints_done") == [], "settings: a default list can be changed from outside")
	Config.set_value("hints_done", ["move"])
	check(Config.get_value("hints_done") == ["move"], "settings: list not remembered")
	_store(Config.path, "{\"volume\": -40}")
	check(Config.get_value("volume") == 0, "damaged settings: volume range")
	_remove([Config.path])


## Empty, long and unusual names; a name survives saving and loading.
func _check_names() -> void:
	var placeholder := Texts.t("name.placeholder")
	for blank in ["", "   ", "\n\t", "{}"]:
		check(GameState.clean_name(blank) == placeholder, "name: blank not replaced")
	check(GameState.clean_name("A".repeat(300)).length() == GameState.NAME_LENGTH, "name: too long")
	check(load("res://scripts/name_input.gd").MAX_LENGTH == GameState.NAME_LENGTH, "name: limits differ")
	check(GameState.clean_name(" {name}\tZoë 漢 ") == "nameZoë 漢", "name: " + GameState.clean_name(" {name}\tZoë 漢 "))
	GameState.new_run("Zoë Ёж 100%")
	SaveManager.save_run()
	GameState.run = {}
	check(SaveManager.load_run() and GameState.run["name"] == "Zoë Ёж 100%", "name: lost in the save")
	SaveManager.delete_run()


## The morning news follow the language chosen in the menu after the save was made.
func _check_news() -> void:
	var language: String = Texts.language
	Texts.load_language("en")
	GameState.new_run("Test")
	GameState.run["level"] = 1
	var target: Dictionary = Suspicion.targets(1)[0]
	Suspicion.plan(target)
	GameState.start_new_day()
	var english: Array = GameState.run["news"].duplicate()
	SaveManager.save_run()
	Texts.load_language("ru")
	check(SaveManager.load_run(), "news: no save")
	check(GameState.run["news"].size() == english.size() and GameState.run["news"] != english
		and GameState.run["news"].has(GameState.run["alarm"]), "news: not rewritten in the new language")
	Texts.load_language("en")
	check(SaveManager.load_run() and GameState.run["news"] == english, "news: not restored")
	Texts.load_language(language)
	SaveManager.delete_run()


## The day ends with a mini-game open, after the assistant has finished his errand; a task
## behind a mini-game runs out.
func _check_day_end() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 2
	GameState.run["money"] = 1000
	Cabinet.hire()
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	office.thieves.crew = []
	office.tasks.active.clear()
	var meeting: Dictionary = office.tasks.add_offer("meeting", office.people[0].info["id"])
	office.tasks.take(meeting)
	office.tasks.advance(meeting)  # the colleague is invited
	office.use_object("meeting_table")
	var game: Node = office.minigame
	meeting["time_left"] = 0.01
	office.advance_time(0.1)
	check(game.is_queued_for_deletion() and not office.busy(), "day end: a late task keeps its mini-game")
	await frames(2)
	office.player.anim = 1.0
	office.confirm_end_day()
	await frames(2)
	check(office.player.anim == 0.0, "day end: the hero walks on under a window")
	office.modal.queue_free()
	await frames(2)
	var errand: Dictionary = office.tasks.add_offer("deliver", office.people[0].info["id"])
	office.tasks.take(errand)
	office.give_to_assistant(errand)
	office.tasks.done = office.quota() - 1
	for _i in 600:
		office._update_assistant(0.1)
		if not office.assistant.is_busy():
			break
	office.confirm_end_day()
	var texts: Array = office.modal.find_children("*", "Label", true, false).map(func(label): return label.text)
	check(texts.has(Texts.t("office.end_text")), "day end: the assistant's errand does not count")
	office.modal.queue_free()
	await frames(2)
	meeting = office.tasks.add_offer("meeting", office.people[1].info["id"])
	office.tasks.take(meeting)
	office.tasks.advance(meeting)
	office.use_object("meeting_table")
	game = office.minigame
	office.advance_time(Balance.DAY_SECONDS)
	check(office.day_over and game.is_queued_for_deletion(), "day end: mini-game left open")
	check(office.tasks.done == office.quota() and GameState.warnings() == 0, "day end: assistant's task lost")
	office.queue_free()
	await frames(2)


## All outcomes of the wheel on its real screen, also for an intern.
func _check_fates() -> void:
	for level in [0, 3]:
		for outcome in Roulette.SECTORS:
			GameState.new_run("Test")
			GameState.run["level"] = level
			GameState.add_suspicion(Balance.SUSPICION_MAX / 2)
			GameState.run["letter"] = {"reason": "rumors"}
			SaveManager.save_run()
			var fired := int(Stats.data["fired"])
			var share := Roulette.chances(GameState.run)
			var roll := 0.0
			for sector in Roulette.SECTORS:
				if sector == outcome:
					break
				roll += share[sector]
			var screen: Node = load("res://scenes/roulette.tscn").instantiate()
			add_child(screen)
			await frames(2)
			screen.spin(roll + share[outcome] * 0.5)
			screen.time = screen.SPIN_SECONDS - 0.001
			await get_tree().create_timer(0.1).timeout
			var tag := "fate %s at %d: " % [outcome, level]
			check(screen.outcome == outcome and screen.result_label.text != "", tag + "no result")
			check(screen.menu.visible and not screen.menu.options.is_empty(), tag + "no way on")
			check(SaveManager.has_save() == (outcome != "fire"), tag + "save")
			check(int(Stats.data["fired"]) == fired + int(outcome == "fire"), tag + "statistics")
			check(outcome == "fire" or GameState.run["letter"].is_empty(), tag + "the letter stays")
			if outcome == "demote":
				check(GameState.level() == maxi(0, level - 1), tag + "level")
			if outcome == "promote":
				check(GameState.level() == level + 1 and GameState.after_morning() == "promotion", tag + "level")
			screen.queue_free()
			await frames(2)
	SaveManager.delete_run()


func _escape() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(2)


## Esc closes the settings like "Back": the pause menu returns once, the street goes on.
## The full screen choice is remembered.
func _check_settings() -> void:
	var settings: GDScript = load("res://scripts/settings_menu.gd")
	GameState.new_run("Test")
	for scene_name in ["office", "night_street"]:
		var screen: Node = load("res://scenes/%s.tscn" % scene_name).instantiate()
		add_child(screen)
		await frames(3)
		await _escape()
		check(screen.busy(), "settings: no pause menu in " + scene_name)
		var menu := choice_menu(screen.modal)
		for i in menu.options.size():
			if menu.options[i]["text"] == Texts.t("menu.settings"):
				menu.index = i
		menu.choose()
		await frames(2)
		var window: Node = screen.modal
		check(choice_menu(window).options.size() == 11, "settings: options in " + scene_name)
		await _escape()
		check(not is_instance_valid(window), "settings: Esc does not close in " + scene_name)
		var windows := screen.find_children("*", "VBoxContainer", true, false).filter(
			func(list): return list.get_parent().has_method("_pick"))
		var wanted := 1 if scene_name == "office" else 0
		check(windows.size() == wanted and screen.busy() == (wanted == 1),
			"settings: %d windows after Esc in %s" % [windows.size(), scene_name])
		screen.queue_free()
		await frames(2)
	var holder := Node.new()
	add_child(holder)
	var window: Control = settings.open(holder, Callable(), true)
	check(choice_menu(window).options.size() == 12, "settings: main menu options")
	var heard: Array = []
	var listen := func(key: String): heard.append(Config.get_value(key))
	Config.changed.connect(listen)
	choice_menu(window).index = 4   # full screen
	choice_menu(window).choose()
	Config.changed.disconnect(listen)
	check(heard == [true], "settings: the new value is not readable when the change is announced")
	check(Config.get_value("fullscreen") == true, "settings: full screen not remembered")
	await frames(2)
	Config.set_value("fullscreen", false)
	holder.queue_free()
	await frames(2)
