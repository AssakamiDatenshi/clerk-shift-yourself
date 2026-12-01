extends "res://tests/walkthrough.gd"
## A bot plays the whole game from a new run to the finale through the real screens, with key
## events only: menu, name, loading, every floor on foot and with every mini-game, thieves,
## the lunch queue, the commute, shopping on the street, letters of the boss, promotions and
## the ending. If the balance does not let the bot's careers get that far in MAX_DAYS, a second,
## clearly labelled section reaches the finale from a prepared top floor. Then every other way
## out of a run, and one evening on foot and with every car.
## godot --headless --path . res://tests/playthrough.tscn --fixed-fps 30 --quit-after 2000000
## With "-- <seed> [days]" the career is played with another run of luck and another limit.

const MAX_DAYS := 60      # over all the runs of the career (the second argument changes it);
                          # a third one names the difficulty ("employee")
const LATE_DAYS := 40     # attempts at the red chair from the prepared top floor
const CARS := [[0, ""], [1, ""], [2, ""], [3, "rossetti"], [3, "castellan"]]

var failures: Array = []
var days_per_level := [0, 0, 0, 0, 0]
var runs := 1
var letters: Array = []
var career_note := ""


func _ready() -> void:
	if OS.get_environment("CLERK_BOT_TUTORIAL") != "1":
		Engine.set_meta("bot", true)   # a bot is never offered the tutorial
	var own := OS.get_cmdline_user_args()   # runs of different difficulties may go side by side
	var tag: String = "" if own.size() < 3 else "_" + own[2]
	Stats.path = "user://play%s_stats.json" % tag
	SaveManager.path = "user://play%s_run.json" % tag
	Config.path = "user://play%s_settings.json" % tag
	_remove_files()
	Stats.load_stats()
	# the player's own settings were read at startup: start from the defaults
	Texts.load_language(Config.get_value("language"))
	Effects.load_choice()
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].is_valid_int():
		seed(int(args[0]))
	_start.call_deferred()


func _remove_files() -> void:
	remove_files()


func _start() -> void:
	# survive the scene changes
	reparent(get_tree().root)
	get_tree().current_scene = null
	await hurry()
	GameState.go("menu")
	await _play()
	if failures.is_empty() and not fatal:
		await _second_run()
	_remove_files()
	# nothing may be left playing at exit
	for player in Sound.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	Sound.set_process(false)
	await frames(2)
	OS.delay_msec(150)
	await frames(2)
	for failure in failures:
		printerr("FAIL: " + failure)
	var good := failures.is_empty() and not fatal
	print(career_note)
	if shark_bot:
		print("SHARK: in the mask %d%% of the working time" % roundi(100.0 * shark_frames / maxi(1, day_frames)))
	print("PLAYTHROUGH: %s, days per level %s" % ["OK" if good else "FAILED", days_per_level])
	Sound.quit_game(0 if good else 1)


func check(condition: bool, what: String) -> bool:
	if not condition:
		failures.append(what)
		printerr("check failed: " + what)
	return condition


func give_up(what: String) -> void:
	super(what)
	failures.append(what)


func frames(count: int = 3) -> void:
	for _i in count:
		await get_tree().process_frame


## Waits for a scene by file name and returns it.
func scene(wanted: String) -> Node:
	return await _scene(wanted)


func key(code: Key, pressed: bool, unicode: int = 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	event.pressed = pressed
	Input.parse_input_event(event)


func tap(code: Key, unicode: int = 0) -> void:
	key(code, true, unicode)
	await frames(2)
	key(code, false)
	await frames(2)


## Chooses the option with this text in the topmost menu of the current screen, by key.
func pick(text_key: String) -> bool:
	var node := get_tree().current_scene
	var menu := menu_of(node)
	var wanted := Texts.t(text_key)
	if menu:
		for i in menu.options.size():
			if str(menu.options[i]["text"]) == wanted:
				await choose_line(node, i)
				await frames(2)
				return true
	failures.append("no option %s on %s" % [text_key, node.scene_file_path])
	return false


## Two keys of the action button in the same frame, as hurried players press them.
func mash() -> void:
	key(KEY_ENTER, true)
	key(KEY_SPACE, true)
	await frames(2)
	key(KEY_ENTER, false)
	key(KEY_SPACE, false)
	await frames(2)


## The screen that follows the given one.
func next_screen(old: Variant) -> Node:
	var since := clock
	while clock - since < 30.0:
		var current := get_tree().current_scene
		if current and current != old and current.is_node_ready() and not GameState.leaving:
			await _wait(0.3)
			return get_tree().current_scene
		await get_tree().process_frame
	give_up("the screen %s stays" % current_file())
	return null


## The difficulty screen between "New game" and the name: the one asked for ("--" third
## argument, otherwise the base one) is chosen with the keys.
func _through_difficulty() -> Node:
	var screen := await scene("difficulty")
	if not screen:
		return null
	var args := OS.get_cmdline_user_args()
	var wanted := maxi(0, Balance.DIFFICULTIES.find(args[2] if args.size() > 2 else "intern"))
	for _i in Balance.DIFFICULTIES.size():
		if screen.index == wanted:
			break
		await tap(KEY_RIGHT if screen.index < wanted else KEY_LEFT)
	await tap(KEY_ENTER)
	return await scene("name_input")


# ---------------------------------------------------------------- the career

func _play() -> void:
	# menu -> new game -> name -> loading, all by keyboard
	if not await scene("menu"):
		return
	await tap(KEY_ENTER)
	if not await _through_difficulty():
		return
	for letter in "Max":
		await tap(KEY_A, letter.unicode_at(0))
	await tap(KEY_ENTER)
	# the resume is stamped "HIRED", then the loading screen comes by itself
	var hired := await scene("hired")
	check(hired != null and hired.hero_name == "Max", "no stamped resume after the name")
	var loading := await scene("loading")
	if not loading:
		return
	check(GameState.run["name"] == "Max", "typed name not stored: " + str(GameState.run["name"]))
	check(SaveManager.has_save(), "new run not saved")
	var first := await _skip_loading(loading)
	if not first:
		return
	await _check_controls(first)
	var args := OS.get_cmdline_user_args()
	var limit := int(args[1]) if args.size() > 1 else MAX_DAYS
	var finished := await _days(limit, false)
	if fatal:
		return
	if finished:
		career_note = "CAREER FROM A NEW RUN: reached the red chair"
	else:
		var counters: Dictionary = GameState.run["counters"]
		career_note = "CAREER FROM A NEW RUN: no finale in %d days (best floor %d, %d runs)" % [limit,
			int(Stats.data["best_level"]) + 1, runs]
		print(career_note)
		print("===== SECTION 2: THE FINALE FROM A PREPARED TOP FLOOR =====")
		finished = await _days(LATE_DAYS, true)
		if not check(finished, "no finale from the prepared floor in %d days" % LATE_DAYS):
			return
		career_note += "; FINALE REACHED FROM THE PREPARED TOP FLOOR"
	await _ending()


## Working days from the office on, until the red chair is taken or the days run out. With
## "prepared" every day is a fresh attempt on the top floor.
func _days(limit: int, prepared: bool) -> bool:
	var day := 0
	var finished := false
	while day < limit and not fatal and not finished:
		if prepared and not await _to_top_floor():
			return false
		office = await scene("office")
		if not office:
			return false
		day += 1
		var level := GameState.level()
		days_per_level[level] += 1
		plan = {}
		# the upper floors cannot be done alone: the assistant is hired at the own desk
		if level >= Balance.ASSISTANT_FROM_LEVEL and not Cabinet.hired() and not Cabinet.locked() \
				and GameState.can_pay(Cabinet.wage()):
			await _hire_at_the_desk()
		wants_kill = int(GameState.run["counters"]["kills"]) == 0
		var money: int = GameState.run["money"]
		await _play_day()
		if fatal:
			return false
		await _wait(0.4)
		if current_file() == "ending":
			finished = true
			break
		if not check(office.day_over and office.busy(), "no summary at the end of the day"):
			return false
		var counters: Dictionary = GameState.run["counters"]
		print("run %d day %2d floor %d: done %d/%d quota %d, rep %d, $%d (%+d), suspicion %d, warnings %d, lunches %d/%d missed" % [
			runs, GameState.run["day"], level + 1, office.tasks.done, office.tasks.appeared, office.quota(),
			GameState.run["rep"], GameState.run["money"], int(GameState.run["money"]) - money,
			GameState.run["suspicion"], GameState.warnings(), counters["lunches"], counters["missed_lunch"]])
		if GameState.last_penalty == "demoted" and GameState.level() < level and not office.fired:
			tally["demoted"] += 1
			print("  demoted for the warnings to floor %d" % (GameState.level() + 1))
		if prepared:
			if office.chair_ready():
				await pick("tasks.chair")
				finished = true
			continue
		if office.fired:
			print("  run %d: dismissed for the quota" % runs)
			runs += 1
			await pick("roulette.again")
			if not await _skip_loading():
				return false
			continue
		if office.chair_ready():
			await pick("tasks.chair")
			finished = true
			break
		await pick("summary.go")
		# the first walk out is watched to the end, the others are skipped
		var street := await to_street(day > 1)
		if not street:
			return false
		var had: int = tally["bought"].size()
		await _evening(street)
		if fatal:
			return false
		if tally["bought"].size() > had:
			print("  bought: %s" % ", ".join(tally["bought"].slice(had)))
		# ---- the morning and what follows it
		var screen := await scene("morning")
		if not screen:
			return false
		_check_morning_save()
		await tap(KEY_ENTER)
		for _i in 6:
			screen = await next_screen(screen)
			if not screen:
				return false
			match current_file():
				"roulette":
					var reason: String = screen.reason
					await tap(KEY_ENTER)   # from the letter to the wheel
					check(screen.at_wheel and screen.outcome == "", "the letter does not lead to the wheel")
					await tap(KEY_ENTER)   # spin
					await _wait(screen.SPIN_SECONDS + 0.5)
					var fate: String = screen.outcome
					letters.append("%s>%s" % [reason, fate])
					print("  letter (%s): %s" % [reason, fate])
					await tap(KEY_ENTER)
					if fate == "fire":
						runs += 1
						screen = await next_screen(screen)
						if not await _skip_loading():
							return false
						break
				"promotion":
					print("  promoted to floor %d" % (GameState.level() + 1))
					await tap(KEY_ENTER)
				"office":
					break
				"loading":
					break
				_:
					give_up("unexpected screen after the morning: " + current_file())
					return false
	return finished


## A prepared top floor: a clean record, the clothes of the position and money; saved as a
## morning, then entered through the menu like any other run.
func _to_top_floor() -> bool:
	if current_file() == "office":
		await tap(KEY_ESCAPE)
		await pick("office.pause_quit")
	elif current_file() != "menu":
		GameState.go("menu")
	if not await scene("menu"):
		return false
	GameState.new_run("Max")
	equip_for(4)
	GameState.run["rep"] = GameState.threshold(4) + 50
	GameState.run["money"] = 2000
	GameState.run["day"] = 2
	GameState.run["letter"] = {}   # a pending letter would lead to the wheel
	SaveManager.save_run()
	GameState.go("menu")
	await _wait(0.8)
	if not await scene("menu"):
		return false
	await pick("menu.continue")
	if not await scene("morning"):
		return false
	await tap(KEY_ENTER)
	return await scene("office") != null


## The assistant is hired with the keys: the own desk, the menu, the question.
func _hire_at_the_desk() -> void:
	if not await walk_to("my_desk"):
		return
	var line := line_of(office, Texts.t("cabinet.hire", {"n": Cabinet.wage(), "wage": Cabinet.wage()}))
	if not check(line >= 0, "the cabinet menu does not offer the assistant"):
		return
	await choose_line(office, line)
	await _wait(0.2)
	check(_window(office.modal) and office.modal.has_meta("confirm"), "hiring is not asked about")
	await choose_line(office, 1)
	await _wait(0.2)
	check(office.assistant != null, "the hired assistant is not at work")
	await tap(KEY_ESCAPE)
	check(not office.busy(), "the cabinet menu does not close")


## The red chair has been chosen: the ending, the statistics, the way back to the menu.
func _ending() -> void:
	var ending := await scene("ending")
	if not ending:
		return
	var days: int = GameState.run["day"]
	while not ending.credits_shown:
		await get_tree().process_frame
	check(ending.credits_shown, "finale: no credits")
	check(int(Stats.data["finals"]) == 1, "finale not in statistics")
	check(not SaveManager.has_save(), "save left after the finale")
	print("helped %d times by the assistant's window, %d snacks, %d haircuts" % [int(tally.get("delegated", 0)),
		int(tally.get("snacks", 0)), int(tally.get("haircuts", 0))])
	print("FINALE in run %d (day %d of it); letters %s; mini-games %d, thieves stopped %d, lunches good %d cheap %d tea %d, dinners %d, medicines %d, demotions %d, kills %d, stuck %d" % [
		runs, days, letters, tally["games"], tally["thieves"], tally["good_lunch"], tally["cheap_lunch"],
		tally["tea"], tally["dinners"], tally["meds"], tally["demoted"], GameState.run["counters"]["kills"], stuck])
	await tap(KEY_ENTER)
	await scene("menu")


func _check_walk(office_scene: Node, keys: Array, what: String) -> void:
	for entry in keys:
		await _clear_tutorial(office_scene)
		var start: Vector2 = office_scene.player.pos
		var ahead: Rect2 = Rect2(start + Vector2(-9, 0) + entry[1] * 14.0, Vector2(18, 12))
		if not office_scene.map.rect_free(ahead):
			continue
		key(entry[0], true)
		await _wait(0.25)
		key(entry[0], false)
		await frames()
		check((office_scene.player.pos - start).dot(entry[1]) > 10.0, what)
		return
	check(false, "no free way from the start: " + what)


func _check_morning_save() -> void:
	var saved: Dictionary = GameState.run.duplicate(true)
	var loaded := SaveManager.load_run()
	for key in ["day", "money", "level", "counters", "suit", "watch", "letter"]:
		if GameState.run.get(key) != saved.get(key):   # tells which one if the check below fails
			print("MORNING SAVE: %s was %s, loaded %s" % [key, saved.get(key), GameState.run.get(key)])
	check(loaded and GameState.run["day"] == saved["day"] and GameState.run["money"] == saved["money"] \
		and GameState.run["level"] == saved["level"] and GameState.run["counters"] == saved["counters"] \
		and GameState.run["suit"] == saved["suit"] and GameState.run["watch"] == saved["watch"] \
		and GameState.run["letter"] == saved["letter"], "the morning save differs from the run")


## With the tutorial on (CLERK_BOT_TUTORIAL=1): waits until no question or callout of the
## tutorial stands over the floor, answering "Yes" to the question.
func _clear_tutorial(office_scene: Node) -> void:
	var began := clock
	while office_scene.busy() and clock - began < 15.0:
		var menu := menu_of(office_scene.modal) if _window(office_scene.modal) else null
		if menu != null and str(menu.options[0]["text"]) == Texts.t("tutorial.yes"):
			await choose_line(office_scene.modal, 0)
		await get_tree().process_frame


## The second run checks the menus: the question of the tutorial, if it comes, is answered
## "Skip" (also a check that saying no works).
func _decline_tutorial(office_scene: Node) -> void:
	var began := clock
	while clock - began < 3.0:
		var menu := menu_of(office_scene.modal) if _window(office_scene.modal) else null
		if menu != null and str(menu.options[0]["text"]) == Texts.t("tutorial.yes"):
			await choose_line(office_scene.modal, 1)
			await frames()
			check(not office_scene.get("tutorial").is_on(), "the tutorial is on after Skip")
			return
		await get_tree().process_frame


## Walking and the pause menu with real keys. The floors differ from run to run: each time
## a key whose way is free is pressed.
func _check_controls(office_scene: Node) -> void:
	await _check_walk(office_scene, [[KEY_RIGHT, Vector2.RIGHT], [KEY_LEFT, Vector2.LEFT],
		[KEY_DOWN, Vector2.DOWN], [KEY_UP, Vector2.UP]], "arrow keys do not move the hero")
	await _check_walk(office_scene, [[KEY_S, Vector2.DOWN], [KEY_W, Vector2.UP], [KEY_D, Vector2.RIGHT],
		[KEY_A, Vector2.LEFT]], "WASD does not move the hero")
	await _clear_tutorial(office_scene)
	await tap(KEY_ESCAPE)
	check(office_scene.busy(), "no pause menu")
	await tap(KEY_ENTER)
	var guide: Variant = office_scene.get("tutorial")
	var callout_up: bool = is_instance_valid(guide) and is_instance_valid(guide.callout) and office_scene.modal == guide.callout
	check(not office_scene.busy() or callout_up, "pause menu does not close")


## From the loading screen into the office.
func _skip_loading(loading: Node = null) -> Node:
	if loading == null:
		loading = await scene("loading")
	if not loading:
		return null
	await _wait(0.6)
	if is_instance_valid(loading) and current_file() == "loading":
		await tap(KEY_SPACE)
	return await scene("office")


## Ends the day through the pause menu and waits for the summary.
func _end_day(office_scene: Node) -> void:
	await _clear_tutorial(office_scene)
	await tap(KEY_ESCAPE)
	await pick("office.pause_end_day")
	await pick("office.end_yes")
	check(office_scene.day_over and office_scene.busy(), "no summary after ending the day")


## Home to bed from the street (put there at once: these are checks, not the career), then
## the morning screen.
func _sleep(street: Node) -> Node:
	street.pos.x = street.PLACES.back()[1]
	await frames()
	await tap(KEY_E)
	await mash()
	return await scene("morning")


func _select(node: Node, text_key: String) -> void:
	var menu := menu_of(node)
	for i in menu.options.size():
		if str(menu.options[i]["text"]) == Texts.t(text_key):
			menu.index = i


# ---------------------------------------------------------------- every other way out

## After the finale, in the same process: a second run with every way out of it - the menu by
## day and by night, "continue", the wheel of fate, dismissals and "start over". Then the
## evenings on foot and by car.
func _second_run() -> void:
	var menu := await scene("menu")
	if not menu:
		return
	check(not SaveManager.has_save(), "second run: something to continue after the finale")
	var runs := int(Stats.data["runs"])
	# settings open and close in the main menu
	await pick("menu.settings")
	await pick("common.back")
	menu = await scene("menu")
	await pick("menu.new_game")
	if not await _through_difficulty():
		return
	for letter in "Zed":
		await tap(KEY_A, letter.unicode_at(0))
	await tap(KEY_ENTER)
	var room := await _skip_loading()
	if not room:
		return
	await _decline_tutorial(room)
	check(GameState.run["name"] == "Zed" and GameState.level() == 0 and GameState.run["day"] == 1
		and GameState.run["counters"]["tasks"] == 0 and GameState.run["dead"].is_empty(), "second run: old state left")
	check(int(Stats.data["runs"]) == runs + 1, "second run: counted wrongly")
	# settings from the pause menu of the office, then quit in the middle of the day
	await tap(KEY_ESCAPE)
	await pick("menu.settings")
	await pick("common.back")
	await pick("office.pause_resume")
	check(not room.busy(), "pause menu stays after the settings")
	GameState.run["money"] = 77
	await tap(KEY_ESCAPE)
	await pick("office.pause_quit")
	if not await scene("menu"):
		return
	await pick("menu.continue")
	if not await scene("morning"):
		return
	check(GameState.run["money"] == 0 and GameState.run["name"] == "Zed", "continue: not the morning save")
	await tap(KEY_ENTER)
	room = await scene("office")
	if not room:
		return
	# a day below the norm, quit in the middle of the night: the warning stays
	await _end_day(room)
	await tap(KEY_ENTER)
	var street := await to_street()
	if not street:
		return
	await tap(KEY_ESCAPE)
	await pick("menu.settings")
	await pick("common.back")
	check(not street.busy(), "street: the settings do not close")
	await tap(KEY_ESCAPE)
	await pick("office.pause_quit")
	if not await scene("menu"):
		return
	await pick("menu.continue")
	if not await scene("morning"):
		return
	check(GameState.warnings() == 1 and GameState.run["day"] == 1, "continue after the night: warning or day")
	# the wheel for an intern: nothing, demotion at the bottom, dismissal
	for outcome in ["nothing", "demote", "fire"]:
		await tap(KEY_ENTER)
		room = await scene("office")
		if not room:
			return
		room.tasks.done = room.quota()
		await _end_day(room)
		await tap(KEY_ENTER)
		street = await to_street()
		if not street:
			return
		GameState.add_suspicion(40)
		GameState.run["letter"] = {"reason": "rumors"}
		var day: int = GameState.run["day"]
		if not await _sleep(street):
			return
		check(GameState.run["day"] == day + 1, "going home twice skips a day")
		await tap(KEY_ENTER)
		var roulette := await scene("roulette")
		if not roulette:
			return
		var share: Dictionary = roulette.share
		var rolls := {"nothing": 0.0, "demote": share["nothing"] + share["demote"] * 0.5,
			"fire": share["nothing"] + share["demote"] + share["fire"] * 0.5}
		await tap(KEY_ENTER)
		roulette.spin(rolls[outcome])
		await tap(KEY_ESCAPE)
		await _wait(roulette.SPIN_SECONDS + 0.5)
		check(roulette.outcome == outcome, "roulette: wanted " + outcome)
		if outcome != "fire":
			await tap(KEY_ENTER)
			room = await scene("office")
			if not room:
				return
			check(GameState.level() == 0, "roulette: intern left the basement")
			await tap(KEY_ESCAPE)
			await pick("office.pause_quit")
			if not await scene("menu"):
				return
			await pick("menu.continue")
			if not await scene("morning"):
				return
			check(GameState.run["letter"].is_empty(), "the letter comes again after continue")
	# "start over" after the wheel fired the hero, pressed twice at once
	check(not SaveManager.has_save(), "save left after the roulette dismissal")
	runs = int(Stats.data["runs"])
	var fired := int(Stats.data["fired"])
	_select(get_tree().current_scene, "roulette.again")
	await mash()
	room = await _skip_loading()
	if not room:
		return
	check(int(Stats.data["runs"]) == runs + 1, "start over counted %d runs" % (int(Stats.data["runs"]) - runs))
	check(GameState.run["name"] == "Zed" and GameState.level() == 0 and GameState.warnings() == 0
		and SaveManager.has_save(), "start over after the roulette")
	# the last warning usually only demotes (an intern starts clean); the rare dismissal
	# is forced here
	# dismissal for warnings, "start over"
	GameState.warning_roll = 0.0
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	await _end_day(room)
	check(room.fired and not SaveManager.has_save() and int(Stats.data["fired"]) == fired + 1, "not fired")
	await tap(KEY_ESCAPE)
	_select(room, "roulette.again")
	await mash()
	room = await _skip_loading()
	if not room:
		return
	check(int(Stats.data["runs"]) == runs + 2 and GameState.run["name"] == "Zed" and GameState.warnings() == 0,
		"start over after the warnings")
	# dismissal again, to the menu: nothing to continue, a new game works
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	await _end_day(room)
	await pick("common.to_menu")
	menu = await scene("menu")
	if not menu:
		return
	check(not menu_of(menu).options.any(func(o): return o["text"] == Texts.t("menu.continue")),
		"continue offered after a dismissal")
	await pick("menu.stats")
	if not await scene("stats"):
		return
	await tap(KEY_ESCAPE)
	if not await scene("menu"):
		return
	check(Stats.data["history"][0]["name"] == "Zed" and Stats.data["history"][0]["result"] == "fired", "history")
	Stats.load_stats()
	check(int(Stats.data["runs"]) == runs + 2 and int(Stats.data["finals"]) == 1, "statistics not kept in the file")
	await pick("menu.new_game")
	if not await _through_difficulty():
		return
	await mash()
	room = await _skip_loading()
	if not room:
		return
	GameState.warning_roll = -1.0
	check(GameState.run["name"] == Texts.t("name.placeholder"), "empty name not replaced")
	check(int(Stats.data["runs"]) == runs + 3, "a new game pressed twice counted twice")
	await _evenings(room)


## One evening on foot and one with every car: from the end of the day along the unbroken way
## out (the hero walks to the elevator, the street carries on, on foot or in his car) to the
## bar and home, then the morning.
func _evenings(room: Node) -> void:
	for car in CARS:
		var tag := "evening %s: " % ("on foot" if car[0] == 0 else "car %d %s" % [car[0], car[1]])
		GameState.run["car"] = car[0]
		GameState.run["car_model"] = car[1]
		GameState.run["money"] = 100
		GameState.run["letter_day"] = GameState.run["day"]   # no letter tonight: this is about the way home
		room.tasks.done = room.quota()
		await _end_day(room)
		await pick("summary.go")
		var began := clock
		var street := await scene("night_street")
		if not street:
			return
		check(street.arriving and (street._car != null) == (car[0] > 0), tag + "wrong way home")
		street = await to_street(false)
		if not street:
			return
		var seconds := clock - began
		check(seconds > 1.5 and seconds < 20.0, tag + "the way out lasts %.1f s" % seconds)
		var money: int = GameState.run["money"]
		if not await street_enter(street, "bar"):
			return
		await choose_line(street, 0)
		await say_yes(street)
		await _wait(0.3)
		check(int(GameState.run["money"]) == money - Difficulty.price(Balance.BAR_COST), tag + "the bar is not paid")
		var day: int = GameState.run["day"]
		await go_to_bed(street)
		var morning := await scene("morning")
		if not morning:
			return
		check(GameState.run["day"] == day + 1 and GameState.run["car"] == car[0], tag + "no next morning")
		var arrive := Texts.t("morning.arrive_walk") if car[0] == 0 \
			else Texts.t("morning.arrive", {"car": GameState.car_name()})
		var shown: Array = morning.find_children("*", "Label", true, false).map(func(label): return label.text)
		check(shown.has(arrive), tag + "the morning does not say how the hero came")
		print("%sOK, way out %.1f s, car '%s'" % [tag, seconds, GameState.car_name()])
		await tap(KEY_ENTER)
		room = await scene("office")
		if not room:
			return
	# keys pressed on the way out change nothing: the way is one piece to its end
	room.tasks.done = room.quota()
	await _end_day(room)
	await pick("summary.go")
	await tap(KEY_E)
	await tap(KEY_ESCAPE)
	var street := await scene("night_street")
	if not street:
		return
	check(street.arriving and not street.busy(), "a key on the way out opened something")
	street = await to_street(false)
