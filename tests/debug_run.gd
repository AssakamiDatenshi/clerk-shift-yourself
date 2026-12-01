extends "res://tests/walkthrough.gd"
## A bot drives the hidden debug panel with real key events. First run: from the menu through
## the office, the night street and the morning screen, jumping floors with the panel, then an
## honestly played boss day up to the finale. Second run: suspicion, the roulette of fate,
## dismissal and "start over". Saves and statistics are checked after every step.
## godot --headless --path . res://tests/debug_run.tscn --fixed-fps 60 --quit-after 200000

const BOSS_ATTEMPTS := 6  # the record of warnings is cleared between them
# lines of the panel from the top
const SKIP := 0
const REP := 1
const MONEY := 2
const SUSPICION := 3
const FLOOR := 4          # first of the five floors
const CLOSE := 10          # the line before it sets the seed of the floors

var failures: Array = []


func _ready() -> void:
	Engine.set_meta("bot", true)   # a bot is never offered the tutorial
	process_mode = Node.PROCESS_MODE_ALWAYS
	Stats.path = "user://agent_bot_debug_stats.json"
	SaveManager.path = "user://agent_bot_debug_run.json"
	Config.path = "user://agent_bot_debug_settings.json"
	_clean()
	Stats.load_stats()
	_start.call_deferred()


func _start() -> void:
	# survive the scene changes
	reparent(get_tree().root)
	get_tree().current_scene = null
	await hurry()
	GameState.go("menu")
	await _finale_path()
	if failures.is_empty():
		await _dismissal_path()
	_clean()
	for failure in failures:
		printerr("FAIL: " + failure)
	print("DEBUG RUN: %s" % ("OK" if failures.is_empty() else "FAILED"))
	Sound.quit_game(0 if failures.is_empty() else 1)


func _clean() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _check(condition: bool, what: String) -> bool:
	if not condition:
		failures.append(what)
	return condition


func _frames(count: int = 4) -> void:
	for _i in count:
		await get_tree().process_frame


func _press(code: Key) -> void:
	await _tap(code)
	await _frames(2)


func _type(letter: String) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_A
	event.physical_keycode = KEY_A
	event.unicode = letter.unicode_at(0)
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	_send(KEY_A, false)
	await _frames(2)


## Waits for a scene by file name; null (and a failure) if it never comes.
func _expect(wanted: String) -> Node:
	for _i in 6000:
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/%s.tscn" % wanted) and current.is_node_ready():
			await _frames()
			return current
		await get_tree().process_frame
	var now := get_tree().current_scene.scene_file_path if get_tree().current_scene else "nothing"
	failures.append("scene %s never appeared, now: %s" % [wanted, now])
	return null


## The list of options of the newest window inside a node.
func _menu(node: Node) -> Node:
	var menus := node.find_children("*", "VBoxContainer", true, false).filter(
		func(menu): return not menu.get_parent().is_queued_for_deletion() and menu.is_visible_in_tree())
	return null if menus.is_empty() else menus.back()


## Moves to a line of a list with the arrow key and presses Enter.
func _pick(node: Node, line: int) -> bool:
	var menu := _menu(node)
	if not _check(menu != null, "no list to choose from"):
		return false
	for _i in 20:
		if menu.index == line:
			break
		await _press(KEY_DOWN)
	if not _check(menu.index == line, "cannot reach line %d of the list" % line):
		return false
	await _press(KEY_ENTER)
	return true


func _open_panel(code: Key = KEY_F12) -> bool:
	await _press(code)
	return _check(DebugPanel.is_open() and get_tree().paused and _menu(DebugPanel) != null,
		"the panel did not open on " + get_tree().current_scene.scene_file_path.get_file())


func _check_closed(what: String) -> void:
	_check(not DebugPanel.is_open() and not get_tree().paused and _menu(DebugPanel) == null,
		"the panel or the pause stayed " + what)


## Neither key does anything here.
func _check_no_panel(where: String) -> void:
	for code in [KEY_F12, KEY_QUOTELEFT]:
		await _press(code)
		_check(not DebugPanel.is_open() and not get_tree().paused and DebugPanel.get_child_count() == 0,
			"the panel reacts " + where)


func _check_save(what: String) -> void:
	var live: Dictionary = GameState.run
	if not _check(SaveManager.load_run(), "no save " + what):
		return
	var saved: Dictionary = GameState.run
	GameState.run = live
	for field in ["name", "day", "level", "rep", "money", "suspicion", "letter", "warnings", "counters", "pending_kill"]:
		_check(saved[field] == live[field],
			"save differs %s in %s: %s, run: %s" % [what, field, saved[field], live[field]])


## Menu -> new game -> name -> loading -> office, all by keyboard.
func _new_game() -> Node:
	var menu := await _expect("menu")
	if not menu:
		return null
	await _check_no_panel("in the menu")
	var lines: Array = _menu(menu).options.map(func(option): return option["text"])
	await _pick(menu, lines.find(Texts.t("menu.new_game")))
	if not await _expect("difficulty"):
		return null
	await _press(KEY_ENTER)
	if not await _expect("name_input"):
		return null
	for letter in "Max":
		await _type(letter)
	await _press(KEY_ENTER)
	if not await _expect("loading"):
		return null
	await _check_no_panel("on the loading screen")
	await _wait(0.8)
	if get_tree().current_scene.scene_file_path.ends_with("/loading.tscn"):
		await _press(KEY_SPACE)
	return await _expect("office")


## From the morning screen into the office. A letter that came by chance is put aside: the
## panel is what is checked here.
func _to_office() -> Node:
	GameState.run["letter"] = {}
	await _press(KEY_ENTER)
	return await _expect("office")


# ---------------------------------------------------------------- first run

func _finale_path() -> void:
	# the flag is off by default: no trace of the panel anywhere
	_check(not DebugPanel.enabled(), "the panel is enabled by default")
	office = await _new_game()
	if not office:
		return
	await _check_no_panel("without the flag")
	Config.set_value("debug_panel", true)  # read live, no restart
	await _check_office()
	if not failures.is_empty():
		return
	await _check_street()
	if not failures.is_empty():
		return
	await _check_morning()
	if not failures.is_empty():
		return
	await _jump_floors()
	if not failures.is_empty():
		return
	await _boss_day()


func _check_office() -> void:
	if not await _open_panel():
		return
	var elapsed: float = office.elapsed
	var at: Vector2 = office.player.pos
	_send(KEY_UP, true)
	await _wait(0.8)
	_send(KEY_UP, false)
	await _frames()
	_check(office.elapsed == elapsed and office.player.pos == at, "the office goes on under the panel")
	_menu(DebugPanel).index = 0  # the held key moved the selection
	await _press(KEY_F12)
	_check_closed("after F12")
	await _wait(0.5)
	_check(office.elapsed > elapsed and not office.busy(), "the office did not resume")
	# the second key, closed with Esc: the pause menu of the office must not open
	if not await _open_panel(KEY_QUOTELEFT):
		return
	await _press(KEY_ESCAPE)
	_check_closed("after Esc")
	_check(not office.busy(), "Esc on the panel reached the office")
	# amounts; the morning save is not touched during the day
	await _open_panel()
	await _pick(DebugPanel, REP)
	await _pick(DebugPanel, MONEY)
	await _pick(DebugPanel, SUSPICION)
	_check(GameState.run["rep"] == Balance.DEBUG_REP, "reputation was not added: " + str(GameState.run["rep"]))
	_check(GameState.run["money"] == Balance.DEBUG_MONEY, "money was not added")
	_check(GameState.run["suspicion"] == Balance.DEBUG_SUSPICION, "suspicion was not added")
	_check(DebugPanel.is_open() and get_tree().paused, "the panel closed after adding")
	var live: Dictionary = GameState.run
	SaveManager.load_run()
	_check(GameState.run["money"] == 0, "the office changes were saved in the middle of the day")
	GameState.run = live
	await _pick(DebugPanel, CLOSE)
	_check_closed("after the close line")
	# skip the day
	await _open_panel()
	await _pick(DebugPanel, SKIP)
	if not await _expect("morning"):
		return
	_check_closed("after skipping the day")
	_check(GameState.run["day"] == 2 and GameState.warnings() == 0, "skipping the day: wrong day or a warning")
	_check(GameState.run["suspicion"] == Balance.DEBUG_SUSPICION - Balance.SUSPICION_DAILY_DECAY,
		"suspicion did not decay overnight")
	_check_save("after skipping from the office")


## Ends the day with the Esc menu and walks into the evening, then checks the panel there.
func _check_street() -> void:
	office = await _to_office()
	if not office:
		return
	await _press(KEY_ESCAPE)
	await _pick(office, 1)  # end the day
	await _pick(office, 1)  # yes
	await _press(KEY_ENTER)  # step outside
	var street := await to_street()
	if not street:
		return
	if not await _open_panel():
		return
	var at: Vector2 = street.pos
	_send(KEY_RIGHT, true)
	await _wait(0.6)
	_check(street.pos == at, "the hero walks under the panel")
	await _press(KEY_F12)
	_check_closed("on the street")
	_send(KEY_RIGHT, true)
	await _wait(0.6)
	_send(KEY_RIGHT, false)
	_check(street.pos.x > at.x, "the street did not resume")
	await _open_panel()
	await _pick(DebugPanel, SKIP)
	if not await _expect("morning"):
		return
	_check(GameState.run["day"] == 3 and GameState.warnings() == 1, "skipping from the street: wrong day or warnings")
	_check_save("after skipping from the street")


## Reputation added on the morning screen leads to the usual promotion.
func _check_morning() -> void:
	if not await _open_panel():
		return
	var needed := ceili(float(GameState.threshold(1) - int(GameState.run["rep"])) / Balance.DEBUG_REP)
	for _i in needed:
		await _pick(DebugPanel, REP)
	await _pick(DebugPanel, CLOSE)
	equip_for(1)
	GameState.run["level"] = 0
	GameState.run["letter"] = {}
	SaveManager.save_run()
	_check_closed("on the morning screen")
	_check_save("after adding reputation in the morning")
	await _press(KEY_ENTER)
	if not await _expect("promotion"):
		return
	await _check_no_panel("on the promotion screen")
	_check(GameState.level() == 1, "no promotion after adding reputation")
	_check_save("after the promotion")
	_check(int(Stats.data["best_level"]) == 1, "promotion not in statistics")
	office = await _to_office()


## Floor 3 from the office, the others from the morning screen, also one step down.
func _jump_floors() -> void:
	var first := true
	for level in [2, 1, 3, 4]:
		if first:
			if not await _open_panel():
				return
		elif not await _open_panel(KEY_QUOTELEFT):
			return
		await _pick(DebugPanel, FLOOR + level)
		if not await _expect("morning"):
			return
		# the morning screen may be the same scene as before: wait for the new one
		await _frames()
		_check_closed("after a floor jump")
		_check(GameState.level() == level and GameState.run["rep"] == GameState.threshold(level),
			"floor %d: wrong level or reputation" % (level + 1))
		_check_save("after jumping to floor %d" % (level + 1))
		office = await _to_office()
		if not office:
			return
		_check(office.level == level, "the office of floor %d did not load" % (level + 1))
		_check((office.assistant != null) == Cabinet.assistant_works(level),
			"floor %d: wrong assistant" % (level + 1))
		if level != 4:
			# next jump starts on the morning screen
			if not await _open_panel():
				return
			await _pick(DebugPanel, SKIP)
			if not await _expect("morning"):
				return
		first = false
	_check(int(Stats.data["best_level"]) == 4, "the top floor is not in statistics")


func _enough() -> bool:
	return office.level == 4 and office.chair_ready()


func give_up(what: String) -> void:
	super(what)
	failures.append(what)


func _boss_day() -> void:
	var attempt := 1
	while attempt <= BOSS_ATTEMPTS:
		plan = {}
		# the quota of the roof is out of reach without the assistant
		GameState.run["money"] = maxi(int(GameState.run["money"]), 500)
		if Cabinet.hire():
			office.cabinet.sync_assistant()
		await _play_day()
		if office.chair_ready():
			break
		print("boss day %d: only %d tasks, trying again" % [attempt, office.tasks.done])
		attempt += 1
		GameState.run["warnings"] = 0
		GameState.run["letter"] = {}
		await _open_panel()
		await _pick(DebugPanel, SKIP)
		await _expect("morning")
		office = await _to_office()
		if not office:
			return
	if not _check(office.chair_ready(), "the boss day was not completed"):
		return
	print("boss day %d: %d tasks done at second %.0f of %.0f" % [attempt, office.tasks.done, office.elapsed,
		Balance.DAY_SECONDS])
	var days: int = GameState.run["day"]
	# to the red chair
	var chair := _step_goal({"step": 0, "steps": [{"object": "red_chair"}]}, office.map.cell_of(office.player.pos))
	var deadline := Time.get_ticks_msec() + 60000
	while is_instance_valid(office) and office == get_tree().current_scene and Time.get_ticks_msec() < deadline:
		if office.day_over and not _window(office.modal):
			break  # already on the way to the ending
		if _window(office.modal):
			# the summary of the day offers the chair first; any other window is closed
			_hold(KEY_NONE)
			if not office.day_over:
				_menu(office).index = _menu(office).options.size() - 1
			await _press(KEY_E)
		else:
			await _go(chair)
	_hold(KEY_NONE)
	var ending := await _expect("ending")
	if not ending:
		return
	await _check_no_panel("during the finale")
	while not ending.credits_shown:
		await get_tree().process_frame
	await _frames()
	_check(int(Stats.data["finals"]) == 1 and int(Stats.data["runs"]) == 1, "finale not in statistics: " + str(Stats.data))
	_check(Stats.data["history"][0]["result"] == "final" and int(Stats.data["history"][0]["days"]) == days,
		"wrong history after the finale")
	_check(not SaveManager.has_save(), "save left after the finale")
	await _press(KEY_ENTER)


# ---------------------------------------------------------------- second run

func _dismissal_path() -> void:
	office = await _new_game()
	if not office:
		return
	_check(int(Stats.data["runs"]) == 2 and SaveManager.has_save(), "second run not recorded")
	if not await _open_panel():
		return
	for _i in ceili(float(Balance.SUSPICION_MAX) / Balance.DEBUG_SUSPICION):
		await _pick(DebugPanel, SUSPICION)
	_check(GameState.run["suspicion"] == Balance.SUSPICION_MAX, "suspicion is not at the maximum")
	GameState.run["letter"] = {"reason": "rumors"}
	await _pick(DebugPanel, SKIP)
	if not await _expect("morning"):
		return
	_check(not GameState.run["letter"].is_empty(), "the letter was lost overnight")
	_check_save("before the roulette")
	await _press(KEY_ENTER)
	var roulette := await _expect("roulette")
	if not roulette:
		return
	await _check_no_panel("on the roulette screen")
	var share: Dictionary = roulette.share
	roulette.spin(share["nothing"] + share["demote"] + share["fire"] * 0.5)
	_check(roulette.outcome == "fire", "the forced result is not dismissal: " + roulette.outcome)
	_check(not SaveManager.has_save(), "save left after dismissal")
	_check(int(Stats.data["fired"]) == 1 and int(Stats.data["finals"]) == 1, "dismissal not in statistics")
	_check(Stats.data["history"][0]["result"] == "fired" and Stats.data["history"].size() == 2,
		"wrong history after dismissal")
	while roulette.time < roulette.SPIN_SECONDS:
		await get_tree().process_frame
	await _frames(10)
	await _press(KEY_ENTER)  # start over
	if not await _expect("loading"):
		return
	_check(int(Stats.data["runs"]) == 3 and SaveManager.has_save(), "start over: no new run")
	_check(GameState.level() == 0 and GameState.run["suspicion"] == 0 and GameState.run["day"] == 1
		and GameState.run["name"] == "Max" and GameState.run["letter"].is_empty(), "start over: the run was not reset")
	_check_save("after starting over")
	# the statistics survive a restart of the game
	Stats.load_stats()
	_check(int(Stats.data["runs"]) == 3 and int(Stats.data["fired"]) == 1, "statistics not on disk")
	await _wait(0.8)
	if get_tree().current_scene.scene_file_path.ends_with("/loading.tscn"):
		await _press(KEY_SPACE)
	office = await _expect("office")
	if not office:
		return
	# a hero fired for a poor day has nothing left to change
	GameState.run["warnings"] = Balance.MAX_WARNINGS
	await _open_panel()
	var options: Array = _menu(DebugPanel).options
	_check(options.slice(0, CLOSE).all(func(option): return not option.get("enabled", true)),
		"the panel can change a finished run")
	await _press(KEY_ENTER)  # the only enabled line closes it
	_check_closed("after a finished run")
