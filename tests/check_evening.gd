extends Node
## The evening's rules and pictures: the last warning, medicines, dinner and tiredness, the
## pharmacy and the diner, the marks over thieves and targets, the scene in the alley.
## godot --headless --path . res://tests/check_evening.tscn --quit-after 20000
## godot --path . res://tests/check_evening.tscn --quit-after 20000 -- <folder>   also pictures

const DayEffects := preload("res://scripts/day_effects.gd")
const Shops := preload("res://scripts/shops.gd")
const Reprisal := preload("res://scripts/reprisal.gd")
const Suspicion := preload("res://scripts/suspicion.gd")

var failures := 0
var folder := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		folder = args[0]
		DirAccess.make_dir_recursive_absolute(folder)
	Config.path = "user://agent_evening_settings.json"
	SaveManager.path = "user://agent_evening_run.json"
	Stats.path = "user://agent_evening_stats.json"
	Stats.data = Stats.defaults()
	_warnings()
	_effects()
	_saves()
	await _office()
	await _street()
	for path in [Config.path, SaveManager.path, Stats.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("check_evening: ", "OK" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))


func _key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _warnings() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 2
	GameState.run["rep"] = 600
	SaveManager.save_run()
	GameState.warning_roll = 0.99
	for i in Balance.MAX_WARNINGS - 1:
		check(not GameState.give_warning() and GameState.last_penalty == "warning", "warning %d" % i)
	var demotions: int = Stats.data["demotions"]
	check(not GameState.give_warning(), "the last warning fired although the dice said no")
	check(GameState.last_penalty == "demoted" and GameState.level() == 1 and GameState.warnings() == 0
		and GameState.run["rep"] == GameState.threshold(1), "demotion: wrong state")
	check(int(Stats.data["demotions"]) == demotions + 1, "demotion: not counted")
	check(SaveManager.load_run() and GameState.level() == 1 and GameState.warnings() == 0
		and GameState.run["rep"] == GameState.threshold(1), "demotion: lost by quitting")
	check(GameState.run["news"].any(func(line): return str(line).contains(GameState.position_name())),
		"demotion: the saved morning does not tell")
	GameState.start_new_day()
	check(not GameState.run["news"].any(func(line): return str(line).contains(GameState.position_name())),
		"demotion: told twice after a replay")
	# without quitting, the next morning tells
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	GameState.give_warning()
	GameState.start_new_day()
	check(GameState.run["news"].any(func(line): return str(line).contains(GameState.position_name())),
		"demotion: no morning news")
	# the intern
	GameState.new_run("Test")
	GameState.run["rep"] = 100
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	SaveManager.save_run()
	demotions = Stats.data["demotions"]
	check(not GameState.give_warning() and GameState.last_penalty == "reset" and GameState.level() == 0
		and GameState.run["rep"] == 0 and GameState.warnings() == 0, "intern: no reset")
	check(int(Stats.data["demotions"]) == demotions, "intern: counted as demoted")
	# dismissal
	var fired: int = Stats.data["fired"]
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	GameState.warning_roll = 0.0
	check(GameState.give_warning() and GameState.last_penalty == "fired", "no dismissal")
	check(not SaveManager.has_save() and int(Stats.data["fired"]) == fired + 1, "dismissal: save or statistics")
	GameState.warning_roll = -1.0
	var dismissed := 0
	for i in 600:
		GameState.new_run("Test")
		GameState.run["level"] = 2
		GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
		if GameState.give_warning():
			dismissed += 1
	check(dismissed > 20 and dismissed < 120, "chance of dismissal looks wrong: %d of 600" % dismissed)


func _effects() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 2
	GameState.run["money"] = 1000
	check(DayEffects.speed_mult() == 1.0 and DayEffects.time_mult() == 1.0 and DayEffects.work_mult() == 1.0,
		"a fresh run has effects")
	check(DayEffects.next_strength() == 1.0, "the first evening is already boosted")
	check(DayEffects.buy_med("energizer") and not DayEffects.buy_med("energizer"), "one pack of each")
	check(GameState.run["money"] == 1000 - Balance.MED_PRICES["energizer"], "price")
	check(DayEffects.speed_mult() == 1.0, "medicine works at once")
	GameState.start_new_day()
	check(is_equal_approx(DayEffects.speed_mult(), 1.0 + Balance.ENERGIZER_SPEED), "energizer")
	GameState.start_new_day()
	check(DayEffects.speed_mult() == 1.0, "medicine lasts two days")
	check(DayEffects.next_strength() == 1.0, "boosted after one day without")
	GameState.start_new_day()
	check(DayEffects.next_strength() == Balance.MED_BOOST, "no boost after two days without")
	DayEffects.buy_med("sedative")
	DayEffects.buy_med("vitamins")
	GameState.start_new_day()
	check(is_equal_approx(DayEffects.time_mult(), 1.0 - Balance.SEDATIVE_SLOW * Balance.MED_BOOST), "sedative")
	check(is_equal_approx(DayEffects.work_mult(), 1.0 - Balance.VITAMINS_WORK * Balance.MED_BOOST), "vitamins")
	check(DayEffects.next_strength() == 1.0, "boost the day after a dose")
	# hunger
	for day in 3:
		DayEffects.lunch_missed()
		GameState.start_new_day()
		check(DayEffects.fatigue() == mini(day + 1, 2), "fatigue after %d days" % (day + 1))
	check(is_equal_approx(DayEffects.speed_mult(), Balance.TIRED_SPEED[2]), "strongly tired speed")
	DayEffects.lunch_missed()
	DayEffects.buy_dinner()
	GameState.start_new_day()
	check(DayEffects.fatigue() == 1 and not DayEffects.fed(), "dinner takes one step")
	DayEffects.lunch_eaten()
	GameState.start_new_day()
	check(DayEffects.fatigue() == 0 and not DayEffects.fed(), "lunch ends the tiredness")
	DayEffects.lunch_missed()
	DayEffects.buy_dinner()
	GameState.start_new_day()
	check(DayEffects.fatigue() == 0 and not DayEffects.fed(), "one day without lunch and a dinner")
	DayEffects.lunch_eaten()
	DayEffects.buy_dinner()
	GameState.start_new_day()
	check(DayEffects.fed() and is_equal_approx(DayEffects.speed_mult(), Balance.DINNER_SPEED), "fed bonus")
	GameState.start_new_day()
	check(DayEffects.speed_mult() == 1.0 and DayEffects.fatigue() == 0, "a floor without lunch")


func _saves() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 1
	GameState.run["money"] = 500
	DayEffects.next_day()
	DayEffects.buy_med("sedative")
	GameState.start_new_day()
	DayEffects.buy_med("vitamins")
	SaveManager.save_run()
	var meds: Dictionary = GameState.run["meds"].duplicate()
	check(SaveManager.load_run(), "load")
	check(float(GameState.run["meds"]["sedative"]) == float(meds["sedative"]), "active medicine lost")
	check(GameState.run["meds_bought"] == ["vitamins"], "bought medicine lost")
	# a save of the version before: none of the new keys
	var old: Dictionary = GameState.fresh_run("Old")
	for key in ["meds_bought", "meds", "med_gap", "dinner", "lunch_today", "hunger", "fatigue", "fed",
			"warning_news"]:
		old.erase(key)
	var file := FileAccess.open(SaveManager.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(SaveManager.load_run() and DayEffects.speed_mult() == 1.0 and GameState.run["meds"] == {}, "old save")
	var broken := GameState.repaired({"name": "x", "meds": {"poison": 3, "sedative": "a", "vitamins": 99},
		"meds_bought": [1, "vitamins", "vitamins"], "fatigue": 9, "lunch_today": "maybe"})
	check(broken["meds"] == {"vitamins": Balance.MED_BOOST} and broken["meds_bought"] == ["vitamins"]
		and broken["fatigue"] == 2 and broken["lunch_today"] == "", "broken fields")


func _office() -> void:
	for level in [1, 4]:
		GameState.new_run("Артур")
		GameState.run["level"] = level
		GameState.run["watch"] = "watch_digital"
		GameState.run["watches"] = ["watch_digital"]
		GameState.run["meds"] = {"sedative": 1.5, "energizer": 1.0, "vitamins": 1.0}
		GameState.run["fatigue"] = 2 if level == 1 else 1
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await _frames(5)
		var thief: Dictionary = office.thieves.crew[0]
		var who: RefCounted = thief["who"]
		who.pos = office.player.pos + Vector2(70, -10)
		thief["phase"] = "steal"
		thief["kind"] = "credit"
		office.tasks.last_done = {"type": "deliver"}
		office.tasks.done = 1
		thief["time"] = 2.0
		# targets: one in view, the rest wherever they are
		for offer in office.tasks.offers.duplicate():
			office.tasks.take(offer)
		check(office.thieves.threats().size() == 1, "no mark over the thief")
		await _frames(20)
		await _shot("office_%d_a" % level)
		thief["phase"] = "approach"
		thief["goal"] = who.pos + Vector2(200, 0)
		check(office.thieves.threats().size() == 1 and office.thieves.alerts().is_empty(), "approach is not marked")
		office.player.pos = office.map.center(office.map.free_neighbours(office.map.cells_of("elevator")[0])[0])
		await _frames(60)
		await _shot("office_%d_b" % level)
		thief["phase"] = "flee"
		check(office.thieves.threats().is_empty(), "the mark stays after the attempt")
		office.hud.toast_time = 0.0
		await _frames(40)
		await _shot("office_%d_c" % level)
		office.queue_free()
		await _frames(3)
	# the copier waits shorter with vitamins
	GameState.new_run("Test")
	var tasks: RefCounted = load("res://scripts/task_manager.gd").new()
	var task := {"type": "copier", "step": 0, "steps": [{"object": "copier", "game": "copier"}],
		"copier": {"phase": "wait", "wait": 3.0}}
	GameState.run["meds"] = {"vitamins": 1.0}
	tasks._run_copier(task, 3.0 * DayEffects.work_mult() + 0.01)
	check(task["copier"]["phase"] == "take", "vitamins do not speed the copier")
	# the end of a day below the quota: demotion shown in the summary
	GameState.new_run("Артур")
	GameState.run["level"] = 2
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	GameState.warning_roll = 0.99
	SaveManager.save_run()
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await _frames(5)
	office.confirm_end_day()
	await _frames(30)
	await _shot("end_confirm")
	office.modal.queue_free()
	await _frames(2)
	office.end_day()
	await _frames(60)
	check(GameState.level() == 1 and not office.fired, "office: no demotion at the end of the day")
	check(DayEffects.hunger_after_today() == 1, "office: the missed lunch is not remembered")
	await _shot("end_summary")
	office.queue_free()
	GameState.warning_roll = -1.0
	await _frames(3)


## Every purchase asks first, with "no" selected.
func _say_yes(street: Node) -> void:
	await _frames(5)
	check(street.busy() and street.modal.has_meta("confirm"), "no question before the purchase")
	await _key(KEY_S)
	await _key(KEY_E)
	await _frames(5)


func _street() -> void:
	GameState.new_run("Артур")
	GameState.run["level"] = 2
	GameState.run["money"] = 400
	GameState.run["med_gap"] = 3
	GameState.run["lunch_today"] = "missed"
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await _frames(10)
	await _shot("street_start")
	for place in ["food", "pharmacy"]:
		street.pos.x = float(load("res://scripts/street_map.gd").place(place)[1])
		await _frames(30)
		check(street.nearby() == place, "cannot reach " + place)
		await _shot("street_" + place)
		street.enter(place)
		await _frames(30)
		check(street.busy(), "nothing opens: " + place)
		await _shot("shop_" + place)
		if place == "food":
			await _key(KEY_E)
			await _say_yes(street)
			check(GameState.run["dinner"] and street.visited.has("food") and not street.busy(), "dinner")
		else:
			await _key(KEY_E)
			await _say_yes(street)
			check(DayEffects.bought("sedative") and street.busy(), "pharmacy: first purchase")
			await _frames(30)
			await _shot("shop_pharmacy_after")
			await _key(KEY_ESCAPE)
			check(not street.busy() and street.visited.has("pharmacy"), "pharmacy: Esc")
	# the alley: the whole scene, then the evening goes on
	street.visited = []
	street.pos.x = float(load("res://scripts/street_map.gd").place("alley")[1])
	var target: Dictionary = Suspicion.targets(2)[0]
	Shops._confirm(street, target)
	await _frames(5)
	await _key(KEY_S)
	await _key(KEY_E)
	check(street.busy() and street.modal.get_script() == Reprisal, "no scene in the alley")
	check(GameState.run["pending_kill"] == target["id"], "the target is not planned")
	var scene: Control = street.modal
	if not folder.is_empty():
		scene.set_process(false)
		for moment in [1.0, 2.4, 3.15, 4.1, 4.52, 4.66, 5.6]:
			scene.time = moment - 0.001
			scene._process(0.001)
			await _frames(3)
			await _shot("alley_%03d" % roundi(moment * 100))
		scene.time = 0.0
		scene.set_process(true)
	var started := 0.0
	while is_instance_valid(scene) and not scene.done and started < 9.0:
		await get_tree().process_frame
		started += get_process_delta_time()
		if DisplayServer.get_name() == "headless":
			scene._process(0.1)
	await _frames(3)
	check(not street.busy() and street.dim > 0.0, "the scene does not end by itself")
	street.dim = 0.0
	street.modal = Reprisal.open(street, func(): street.show_toast("x"))
	await _frames(3)
	await _key(KEY_E)
	check(street.busy(), "the first moment skips")
	street.modal.time = 1.0
	await _key(KEY_E)
	check(not street.busy() and street.toast.text == "x", "one key does not skip")
	street.queue_free()
	await _frames(3)
