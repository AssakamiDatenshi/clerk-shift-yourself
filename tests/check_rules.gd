extends Node
## Checks of the rules: the reputation cap, lunch, work thieves, rewards for disappearances,
## the letter from the boss and the wheel of fate. Prints the measured frequencies.
## godot --headless --path . res://tests/check_rules.tscn --quit-after 20000
## With "-- <folder>" and without --headless it also saves a few screenshots there.

const Staff := preload("res://scripts/staff.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Suspicion := preload("res://scripts/suspicion.gd")
const Thieves := preload("res://scripts/thieves.gd")
const Grooming := preload("res://scripts/grooming.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Lunch := preload("res://scripts/lunch.gd")
const BossLetter := preload("res://scripts/boss_letter.gd")
const Roulette := preload("res://scripts/roulette_logic.gd")
const SAMPLES := 100000

var failures: Array = []
var _finished := false     # a script error must not pass as success


func _ready() -> void:
	Stats.path = "user://agent_rules_stats.json"
	SaveManager.path = "user://agent_rules_run.json"
	Config.path = "user://agent_rules_settings.json"
	_remove()
	Stats.load_stats()
	Texts.load_language("ru")
	seed(2468)
	_check_cap()
	_check_soft_lock()
	_check_lunch()
	_check_kills()
	_check_letter()
	_check_wheel()
	_check_grooming()
	_check_saves()
	await _check_thieves()
	_check(_finished, "the thief checks did not run to the end")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await _screenshots(args[0])
	_remove()
	for player in Sound.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	Sound.set_process(false)
	await _frames(2)
	OS.delay_msec(150)
	for failure in failures:
		printerr("FAIL: " + failure)
	print("RULES: %s (%d failures)" % ["OK" if failures.is_empty() else "FAILED", failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)


func _remove() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _check(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _run_at(level: int) -> void:
	GameState.new_run("Проверка")
	GameState.run["level"] = level
	GameState.run["rep"] = GameState.threshold(level)


## Gives the hero what the position asks for.
func _dress() -> void:
	GameState.run["money"] += 100000
	for kind in Wardrobe.KINDS:
		if Wardrobe.missing().has(kind):
			var id := Wardrobe.cheapest(kind, Wardrobe.required(kind))
			var price := Wardrobe.price_of(kind, id)
			_check(Wardrobe.wear(kind, id), "cap: cannot wear " + id)
			GameState.run["money"] += price
	GameState.run["money"] -= 100000


# ---------------------------------------------------------------- the ceiling

func _check_cap() -> void:
	for level in GameState.positions.size() - 1:
		_run_at(level)
		if level > 0:  # as promoted: what the floor below asked for
			for kind in Wardrobe.KINDS:
				var id := Wardrobe.cheapest(kind, Wardrobe.required(kind, level - 1))
				if id != "" and Wardrobe.required(kind, level - 1) > 0:
					GameState.run[Wardrobe.OWNED[kind]].append(id)
					GameState.run[kind] = id
		var tag := "cap %d: " % level
		var lacking := not Wardrobe.missing().is_empty()
		for _i in 400:
			GameState.add_rep(20)
		if lacking:
			_check(GameState.run["rep"] == GameState.threshold(level + 1) - 1, tag + "not at the ceiling")
			_check(Wardrobe.capped() and not GameState.can_promote(), tag + "promoted without the clothes")
			_check(Wardrobe.lacking_text() != "", tag + "no explanation")
			GameState.start_new_day()
			_check(str(GameState.run["news"]).contains(Wardrobe.title(Wardrobe.missing()[0],
				Wardrobe.cheapest(Wardrobe.missing()[0], Wardrobe.required(Wardrobe.missing()[0])))),
				tag + "the morning does not say what to buy")
			var before: int = GameState.run["rep"]
			_check(GameState.add_rep(-5) == -5, tag + "penalties must still count")
			GameState.run["rep"] = before
		print("cap floor %d: needs suit tier %d, watch tier %d; newly missing %s" % [level + 1,
			Wardrobe.required("suit"), Wardrobe.required("watch"), Wardrobe.missing()])
		_dress()
		_check(Wardrobe.missing().is_empty(), tag + "still missing after buying")
		GameState.add_rep(2000)
		_check(GameState.can_promote(), tag + "no promotion with everything")


## Every requirement can be bought where it is asked for, and the pay of a few good days is
## enough for it.
func _check_soft_lock() -> void:
	var spent := 0
	var owned := {"suit": 0, "watch": 0, "card": 0}
	for level in GameState.positions.size() - 1:
		for kind in Wardrobe.KINDS:
			var tier := Wardrobe.required(kind, level)
			if tier == 0:
				continue
			var place: String = {"suit": "atelier", "watch": "watch", "card": "cards"}[kind]
			_check(int(Balance.UNLOCK_LEVEL[place]) <= level, "soft lock: %s closed on floor %d" % [place, level + 1])
			_check(Wardrobe.models(kind).any(func(model): return model["tier"] >= tier),
				"soft lock: no %s of tier %d" % [kind, tier])
			if tier > owned[kind]:
				owned[kind] = tier
				spent += int(Wardrobe.prices(kind)[tier])
	print("required purchases on the way to the top: $%d" % spent)
	# a capped intern keeps being paid for a met quota
	_run_at(0)
	GameState.run["rep"] = GameState.threshold(1) - 1
	var manager := TaskManager.new()
	manager.setup(0, Staff.alive(0))
	for i in int(Balance.DAY_QUOTA[0]):
		var task := manager.add_offer("deliver", manager.people[i % 4]["id"])
		manager.take(task)
		manager.advance(task)
	manager.finish_day()
	var price := Wardrobe.price_of("watch", Wardrobe.cheapest("watch", Wardrobe.required("watch")))
	print("capped intern: one day at the quota pays $%d, the first watch costs $%d" % [GameState.run["money"], price])
	_check(GameState.run["money"] * 2 >= price, "soft lock: two days at the quota do not buy the first watch")
	_check(GameState.unlocked("watch"), "soft lock: the watch shop is closed to the intern")


# ---------------------------------------------------------------- the barber

## The haircut, the letter about an untidy look and its own wheel.
func _check_grooming() -> void:
	_run_at(2)
	GameState.run["money"] = 500
	_check(Grooming.stage() == 0 and BossLetter.weights(GameState.run)["untidy"] == 0.0, "hair: untidy on day 1")
	var chances: Array = []
	var stages: Array = []
	for day in range(2, Balance.HAIRCUT_EVERY + Balance.SHAGGY_DAYS + 4):
		GameState.run["day"] = day
		chances.append(BossLetter.weights(GameState.run)["untidy"])
		stages.append(Grooming.stage())
	print("hair: stages by day from 2: %s, chance of an untidy letter %s" % [stages, chances])
	_check(chances[Balance.HAIRCUT_EVERY - 1] == 0.0 and chances[Balance.HAIRCUT_EVERY] > 0.0,
		"hair: the letter comes too early or too late")
	for i in range(Balance.HAIRCUT_EVERY, chances.size() - 1):
		_check(chances[i + 1] >= chances[i], "hair: the chance falls with the days")
	_check(1 in stages and 2 in stages, "hair: a stage never shows")
	GameState.run["letter"] = {"reason": "untidy"}
	var share := Roulette.chances(GameState.run)
	_check(share["promote"] == 0.0 and share["fire"] > 0.0 and share["fire"] < share["demote"]
		and share["demote"] < share["nothing"], "hair: wrong wheel %s" % str(share))
	GameState.run["day"] = int(GameState.run["day"]) + 3
	_check(Roulette.chances(GameState.run)["demote"] > share["demote"], "hair: the wheel does not grow worse")
	var money: int = GameState.run["money"]
	_check(Grooming.cut() and Grooming.stage() == 0 and GameState.run["money"] == money - Grooming.price(),
		"hair: the haircut")
	_check(not Grooming.cut(), "hair: cut twice a day")
	_check(BossLetter.weights(GameState.run)["untidy"] == 0.0, "hair: still untidy after the cut")
	SaveManager.save_run()
	_check(SaveManager.load_run() and Grooming.days_since() == 0, "hair: lost by saving")


# ---------------------------------------------------------------- lunch

func _check_lunch() -> void:
	var gains := {}
	for meal in ["tea", "cheap", "good"]:
		_run_at(1)
		_dress()
		GameState.run["money"] = 500
		GameState.run["suspicion"] = 30
		var lunch := Lunch.new()
		lunch.level = 1
		_check(lunch.eat(meal, Balance.LUNCH_START - 1) == 0, "lunch: eaten before the window")
		gains[meal] = lunch.eat(meal, Balance.LUNCH_START + 1)
		_check(gains[meal] > 0 and GameState.run["suspicion"] == 30 + Balance.LUNCH_SUSPICION, "lunch: " + meal)
		_check(GameState.run["money"] == 500 - Lunch.cost(meal), "lunch: price of " + meal)
		lunch.miss()
		_check(not lunch.missed, "lunch: eaten and missed")
	_check(gains["good"] > gains["cheap"] and gains["cheap"] > gains["tea"], "lunch: order of meals")
	_run_at(1)
	var late := Lunch.new()
	late.level = 1
	var before: int = GameState.run["rep"]
	late.update(Balance.LUNCH_END)
	late.update(Balance.LUNCH_END + 1)
	_check(late.missed and GameState.run["counters"]["missed_lunch"] == 1, "lunch: not missed")
	_check(GameState.run["rep"] - before == Balance.LUNCH_MISS_REP, "lunch: penalty")
	_check(late.eat("tea", Balance.LUNCH_END + 1) == 0 and not late.eaten, "lunch: eaten after the window")
	var intern := Lunch.new()
	intern.update(Balance.LUNCH_END + 1)
	_check(not intern.missed, "lunch: the intern has none")
	var said: Array = []
	_run_at(1)
	_dress()
	var reminded := Lunch.new()
	reminded.level = 1
	reminded.notify.connect(func(text, _good): said.append(text))
	for minute in range(Balance.DAY_START, Balance.LUNCH_END):
		reminded.update(minute)
	_check(said.size() == 2, "lunch: the watch reminds twice, said %d" % said.size())
	print("lunch reputation on time: %s, missed: %d" % [gains, Balance.LUNCH_MISS_REP])


# ---------------------------------------------------------------- disappearances

func _check_kills() -> void:
	for level in GameState.positions.size():
		_run_at(level)
		_dress()
		var thieves := Thieves.ids(level)
		var tag := "kills %d: " % level
		_check(thieves.size() == Balance.THIEF_COUNT[level], tag + "number of thieves")
		_check(thieves == Thieves.ids(level), tag + "thieves change")
		var people := Staff.list(level)
		var key: Dictionary = people[0]
		var thief: Dictionary = people.filter(func(p): return p["id"] == thieves[0])[0]
		var other: Dictionary = people.filter(func(p): return not p["key"] and not thieves.has(p["id"]))[0]
		_check(Suspicion.reward(key) == Balance.KILL_REWARD_REP_KEY, tag + "rival reward")
		_check(Suspicion.reward(thief) == Balance.KILL_REWARD_REP_THIEF, tag + "thief reward")
		_check(Suspicion.reward(other) == 0, tag + "random colleague rewarded")
		_check(Suspicion.note(thief) == "" and Suspicion.note(other) == "", tag + "unseen thief named")
		_check(not Suspicion.targets(level).is_empty(), tag + "no targets")
		GameState.run["known_thieves"] = thieves.duplicate()
		_check(Suspicion.note(thief) == Texts.t("alley.note_thief"), tag + "no note")
		var offered: Array = Suspicion.targets(level).map(func(p): return p["id"])
		_check(thieves.all(func(id): return offered.has(id)), tag + "a known thief is not offered")
		_check(Suspicion.targets(level)[0]["key"], tag + "keys not first")
		for victim in [key, thief, other]:
			GameState.run["suspicion"] = 0
			var rep: int = GameState.run["rep"]
			Suspicion.plan(victim)
			GameState.start_new_day()
			var grown: bool = GameState.run["rep"] > rep
			_check(GameState.run["suspicion"] > 0, tag + "no suspicion after " + victim["id"])
			_check(grown == (victim != other), tag + "reputation after " + victim["id"])
			_check(str(GameState.run["news"]).contains(victim["name"]), tag + "no announcement")
		_check(Thieves.ids(level) == thieves, tag + "somebody took over from the thief")
	_run_at(1)
	var someone: Dictionary = Staff.list(1)[3]
	var neutral := Suspicion.gain(someone)
	GameState.change_relation(someone["id"], -3)
	_check(Suspicion.gain(someone) > neutral, "kills: past quarrels ignored")
	GameState.change_relation(someone["id"], 3)
	GameState.run["rep"] = GameState.threshold(2) - 1
	_check(Suspicion.gain(someone) < neutral, "kills: reputation ignored")


# ---------------------------------------------------------------- the letter

func _state(level: int, suspicion: int, part: float, counters: Dictionary) -> Dictionary:
	GameState.new_run("Проверка")
	var run: Dictionary = GameState.run
	run["level"] = level
	run["day"] = 10
	run["haircut_day"] = 10   # tidy: the look has a check of its own
	run["suspicion"] = suspicion
	if level < 4:
		run["rep"] = roundi(lerpf(GameState.threshold(level), GameState.threshold(level + 1), part))
	for counter in counters:
		run["counters"][counter] = counters[counter]
	return run


func _scenarios() -> Array:
	return [
		["clean, early run", _state(1, 0, 0.0, {})],
		["good worker", _state(1, 0, 0.9, {"ontime": 40, "lunches": 5})],
		["late and no lunches", _state(1, 0, 0.2, {"late": 12, "failed": 3, "missed_lunch": 3})],
		["suspicion 50, one kill", _state(2, 50, 0.4, {"kills": 1, "ontime": 40, "late": 4})],
		["suspicion 80, two kills", _state(2, 80, 0.4, {"kills": 2, "ontime": 40, "late": 6})],
		["suspicion 100, no kills", _state(2, 100, 0.4, {"ontime": 40})],
		["worst case", _state(3, 100, 0.0, {"kills": 5, "late": 30, "failed": 10, "missed_lunch": 8})],
		["boss", _state(4, 30, 1.0, {"ontime": 90, "lunches": 8, "kills": 1})],
	]


func _check_letter() -> void:
	print("letters per morning, %d samples each (chance | reasons)" % SAMPLES)
	var chances := {}
	for scenario in _scenarios():
		var run: Dictionary = scenario[1]
		var counts := {}
		var arrived := 0
		for _i in SAMPLES:
			var reason := BossLetter.pick(run, randf(), randf())
			if reason != "":
				arrived += 1
				counts[reason] = counts.get(reason, 0) + 1
		var chance := BossLetter.chance(run)
		chances[scenario[0]] = chance
		_check(absf(float(arrived) / SAMPLES - chance) < 0.01, "letter: frequency of " + str(scenario[0]))
		var shares: Array = []
		for reason in BossLetter.REASONS:
			if counts.has(reason):
				shares.append("%s %.0f%%" % [reason, 100.0 * counts[reason] / arrived])
		print("  %-24s %5.1f%% | %s" % [scenario[0], 100.0 * arrived / SAMPLES, ", ".join(shares)])
		for reason in BossLetter.REASONS:
			_check(Texts.t("letter.reasons." + reason, {"name": "A", "position": "B"}).contains("A"),
				"letter: text of " + reason)
	_check(chances["clean, early run"] > 0.0 and chances["clean, early run"] < 0.1, "letter: clean hero")
	_check(chances["suspicion 100, no kills"] > chances["suspicion 50, one kill"], "letter: suspicion ignored")
	_check(chances["worst case"] < 1.0, "letter: certain at the maximum")
	_check(chances["late and no lunches"] > chances["clean, early run"], "letter: late work ignored")
	var run := _state(1, 100, 0.0, {})
	run["day"] = Balance.LETTER_FIRST_DAY - 1
	_check(BossLetter.chance(run) == 0.0, "letter: on the first days")
	run["day"] = 10
	run["letter_day"] = 9
	_check(BossLetter.chance(run) == 0.0 or Balance.LETTER_PAUSE_DAYS <= 1, "letter: no pause")
	run = _state(1, 0, 0.0, {"late": 9, "missed_lunch": 4})
	BossLetter.close(run)
	_check(BossLetter.weights(run)["deadlines"] == 0.0 and BossLetter.weights(run)["lunches"] == 0.0,
		"letter: old misdeeds count again")
	# how often a letter comes during a calm and a dark career of 14 days
	for scenario in [["calm", 0, 1, 0], ["dark", 45, 2, 3]]:
		var letters := 0
		var fired := 0
		var runs := 4000
		for _career in runs:
			var career := _state(1, 0, 0.3, {})
			for day in range(1, 15):
				career["day"] = day
				career["suspicion"] = scenario[1]
				career["counters"]["late"] += scenario[2]
				career["counters"]["ontime"] += 6
				if scenario[3] > 0 and day % 4 == 0:
					career["counters"]["kills"] += 1
				BossLetter.deliver(career)
				if not career["letter"].is_empty():
					letters += 1
					var sector := Roulette.pick(career, randf())
					BossLetter.close(career)
					if sector == "fire":
						fired += 1
						break
		print("  career of 14 days, %s: %.2f letters per run, dismissed in %.1f%% of runs" % [scenario[0],
			float(letters) / runs, 100.0 * fired / runs])


func _check_wheel() -> void:
	print("wheel of fate, %d spins each: nothing / demote / fire / promote" % SAMPLES)
	var all: Array = []
	for scenario in _scenarios():
		for reason in ["routine", "praise", "rumors"]:
			var run: Dictionary = scenario[1]
			run["letter"] = {"reason": reason}
			var share := Roulette.chances(run)
			var counts := {"nothing": 0, "demote": 0, "fire": 0, "promote": 0}
			for _i in SAMPLES:
				counts[Roulette.pick(run, randf())] += 1
			var line: Array = []
			for sector in Roulette.SECTORS:
				line.append("%5.1f%%" % (100.0 * counts[sector] / SAMPLES))
				_check(absf(float(counts[sector]) / SAMPLES - share[sector]) < 0.01, "wheel: frequency " + sector)
			print("  %-24s %-8s %s" % [scenario[0], reason, " / ".join(line)])
			_check(share["promote"] < 0.08, "wheel: promotion is not rare")
			var percent := Roulette.percents(share)
			var total := 0
			for sector in Roulette.SECTORS:
				total += percent[sector]
			_check(total == 100, "wheel: percents")
			all.append(share)
	var boss := _state(4, 0, 1.0, {})
	_check(Roulette.chances(boss)["promote"] == 0.0 and Roulette.pick(boss, 0.999999) != "promote",
		"wheel: the boss promoted")
	var calm := Roulette.chances(_state(2, 0, 0.5, {}))
	var dark := Roulette.chances(_state(2, 100, 0.5, {"kills": 3}))
	_check(dark["fire"] > calm["fire"] * 3.0 and dark["nothing"] < calm["nothing"], "wheel: suspicion")
	for key in ["sectors.", "legend.", "reasons.", "result_"]:
		for sector in Roulette.SECTORS:
			_check(Texts.t("roulette." + key + sector, GameState.run["counters"].merged(
				{"p": 1, "n": 1, "card": 0, "suit": 0})) != "", "wheel: text " + key + sector)


# ---------------------------------------------------------------- saving

func _check_saves() -> void:
	# a letter decided in the morning comes back after quitting, and is not drawn again
	var found := false
	for _i in 400:
		_state(1, 100, 0.0, {})
		GameState.start_new_day()
		if not GameState.run["letter"].is_empty():
			found = true
			break
	_check(found, "save: no letter in 400 mornings at full suspicion")
	SaveManager.save_run()
	var letter: Dictionary = GameState.run["letter"].duplicate()
	for _i in 5:
		GameState.run = {}
		_check(SaveManager.load_run() and GameState.run["letter"] == letter
			and GameState.after_morning() == "roulette", "save: the letter changed")
	_check(GameState.run["news_data"] != null, "save: news")
	GameState.apply_fate("nothing")
	_check(SaveManager.load_run() and GameState.run["letter"].is_empty()
		and GameState.after_morning() != "roulette", "save: the letter was not consumed")
	# suspicion alone summons nobody
	GameState.add_suspicion(500)
	_check(GameState.after_morning() != "roulette", "save: suspicion calls the wheel by itself")
	# promotion by the wheel: welcome shown once, also after quitting before it
	_run_at(1)
	GameState.run["letter"] = {"reason": "praise"}
	GameState.apply_fate("promote")
	_check(GameState.level() == 2 and GameState.run["rep"] >= GameState.threshold(2), "wheel: no promotion")
	_check(SaveManager.load_run() and GameState.after_morning() == "promotion", "wheel: welcome lost")
	GameState.promote()
	_check(GameState.level() == 2 and GameState.after_morning() == "office", "wheel: promoted twice")
	GameState.run["letter"] = {"reason": "rumors"}
	GameState.apply_fate("demote")
	_check(GameState.level() == 1 and GameState.run["rep"] == GameState.threshold(1), "wheel: demotion")
	SaveManager.save_run()
	var fired := int(Stats.data["fired"])
	GameState.apply_fate("fire")
	_check(not SaveManager.has_save() and int(Stats.data["fired"]) == fired + 1, "wheel: dismissal")
	# old saves
	var old := {"name": "Old", "level": 2, "roulette": true, "suspicion": 100, "watch": true, "suit": 2}
	FileAccess.open(SaveManager.path, FileAccess.WRITE).store_string(JSON.stringify(old))
	_check(SaveManager.load_run() and GameState.after_morning() == "roulette"
		and not GameState.run.has("roulette") and GameState.run["watch"] == "watch_digital", "save: old roulette")
	old = {"name": "Old", "level": 1, "roulette": false, "letter": {"reason": "nonsense"}}
	FileAccess.open(SaveManager.path, FileAccess.WRITE).store_string(JSON.stringify(old))
	_check(SaveManager.load_run() and GameState.run["letter"].is_empty()
		and GameState.run["letter_mark"].has("late"), "save: damaged letter")
	SaveManager.save_run()
	var first := Thieves.ids(1)
	_check(SaveManager.load_run() and Thieves.ids(1) == first, "save: thieves change after loading")
	SaveManager.delete_run()


# ---------------------------------------------------------------- thieves in the office

func _open_office(level: int) -> Node:
	_run_at(level)
	_dress()
	GameState.run["money"] = 1000
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await _frames(2)
	office.set_process(false)  # the check moves the time itself
	return office


## Some work to steal: a finished task and one in the works.
func _give_work(office: Node) -> void:
	var tasks: RefCounted = office.tasks
	var done: Dictionary = tasks.add_offer("deliver", office.people[0].info["id"])
	tasks.take(done)
	tasks.advance(done)
	var open: Dictionary = tasks.add_offer("deliver", office.people[1].info["id"])
	tasks.take(open)
	open["carry"] = false


func _steal_phase(office: Node) -> Dictionary:
	for thief in office.thieves.crew:
		if thief["phase"] == "steal":
			return thief
	return {}


## Walks the thieves (only them) until one starts to steal. Returns the seconds it took.
func _until_theft(office: Node, limit: float) -> float:
	var passed := 0.0
	while passed < limit and _steal_phase(office).is_empty():
		office.elapsed += 0.1
		passed += 0.1
		office.thieves.update(0.1)
	return passed


func _sound_tasks(office: Node, tag: String) -> void:
	for task in office.tasks.active:
		_check(task["step"] < task["steps"].size() and office.tasks.title(task) != "", tag + "broken task")
	_check(office.tasks.done >= 0 and office.tasks.earned >= 0 and office.tasks.ledger >= 0, tag + "negative day")
	office.target_points()
	office.status_text()


## The hero stands next to a free cell beside the thief, as a player would.
func _beside(office: Node, thief: Dictionary) -> Vector2:
	var map: RefCounted = office.map
	var cell: Vector2i = map.cell_of(thief["who"].pos)
	for near in map.free_neighbours(cell):
		if map.center(near).distance_to(thief["who"].pos) <= Balance.INTERACT_RADIUS:
			return map.center(near)
	return map.center(cell)


func _check_thieves() -> void:
	var stolen := {"thief.stole_papers": 0, "thief.stole_credit": 0}
	for level in GameState.positions.size():
		var tag := "thieves %d: " % level
		# ignored: every attempt succeeds and costs money and reputation
		var office: Node = await _open_office(level)
		_check(office.thieves.crew.size() == Balance.THIEF_COUNT[level], tag + "crew")
		for thief in office.thieves.crew:
			_check(office.thieves.controls(thief["who"]), tag + "not controlled")
		_check(office.thieves.nearest(office.thieves.crew[0]["who"].pos).is_empty(), tag + "caught before the act")
		office.player.pos = Vector2(-1000, -1000)
		var thefts := 0
		var longest := 0.0
		for attempt in office.thieves.crew.size():
			_give_work(office)
			longest = maxf(longest, _until_theft(office, 150.0))
			var thief := _steal_phase(office)
			if thief.is_empty():
				_check(false, tag + "no theft attempt")
				break
			_check(office.thieves.alerts().size() == 1, tag + "no bar")
			var rep: int = GameState.run["rep"]
			var money: int = GameState.run["money"] + office.tasks.ledger
			var done: int = office.tasks.done
			var open: int = office.tasks.active.size()
			var kind: String = thief["kind"]
			var seconds := 0.0
			while thief["phase"] == "steal" and seconds < 20.0:
				seconds += 0.1
				office.thieves.update(0.1)
			_check(absf(seconds - Balance.THIEF_STEAL_TIME[level]) < 0.25, tag + "time to react %.1f" % seconds)
			_check(GameState.run["rep"] == maxi(0, rep - Balance.THIEF_REP_LOSS[level]), tag + "reputation not lost")
			_check(GameState.run["money"] + office.tasks.ledger < money, tag + "money not lost by " + kind)
			if kind == "papers":
				_check(office.tasks.active.size() == open - 1 and office.tasks.done == done, tag + "papers")
				stolen["thief.stole_papers"] += 1
			else:
				_check(office.tasks.done == done - 1 and office.tasks.active.size() == open, tag + "credit")
				stolen["thief.stole_credit"] += 1
			_check(Suspicion.known_thief(thief["who"].info["id"]), tag + "robber unknown")
			_sound_tasks(office, tag)
			thefts += 1
		_check(thefts == Balance.THIEF_COUNT[level], tag + "attempts")
		office.elapsed += 100.0
		for _i in 600:
			office.thieves.update(0.1)
		_check(_steal_phase(office).is_empty(), tag + "a second attempt on the same day")
		office.queue_free()
		await _frames(2)
		# stopped: walking up and pressing the action button saves everything
		office = await _open_office(level)
		for attempt in office.thieves.crew.size():
			_give_work(office)
			office.player.pos = office.map.center(office.map.spawn) + Vector2(-2000, 0)
			_until_theft(office, 150.0)
			var thief := _steal_phase(office)
			if thief.is_empty():
				_check(false, tag + "no theft attempt to stop")
				break
			office.player.pos = _beside(office, thief)
			var target: Dictionary = office.nearest()
			_check(target.get("kind", "") == "thief", tag + "the button does not pick the thief: " + str(target.get("label")))
			var rep: int = GameState.run["rep"]
			var money: int = GameState.run["money"]
			var done: int = office.tasks.done
			var open: Array = office.tasks.active.duplicate()
			office.interact(target)
			for _i in 100:
				office.thieves.update(0.1)
			_check(GameState.run["rep"] == rep and GameState.run["money"] == money and office.tasks.done == done
				and office.tasks.active == open, tag + "theft not prevented")
			_check(thief["done"] and office.thieves.alerts().is_empty(), tag + "he goes on")
			_check(GameState.relation(thief["who"].info["id"]) == Balance.THIEF_CAUGHT_RELATION, tag + "no grudge")
		office.queue_free()
		await _frames(2)
		# nothing to take: nobody steals, nothing breaks
		office = await _open_office(level)
		_until_theft(office, 90.0)
		_check(_steal_phase(office).is_empty(), tag + "stole from an empty desk")
		# papers in the hands or with the assistant are safe
		var held: Dictionary = office.tasks.add_offer("deliver", office.people[0].info["id"])
		office.tasks.take(held)
		held["carry"] = true
		_until_theft(office, 40.0)
		_check(_steal_phase(office).is_empty() and office.tasks.active == [held], tag + "stole from the hands")
		held["carry"] = false
		_until_theft(office, 40.0)
		var late := _steal_phase(office)
		_check(not late.is_empty(), tag + "left the desk alone")
		# the task is finished while the thief is at it: he gives up without harm
		office.tasks.active.clear()
		var rep: int = GameState.run["rep"]
		office.thieves.update(0.1)
		_check(_steal_phase(office).is_empty() and GameState.run["rep"] == rep, tag + "stole a finished task")
		office.queue_free()
		await _frames(2)
		# whole days with everything running: every attempt ends, tasks stay sound
		var attempts := 0
		for day in 4:
			office = await _open_office(level)
			var active_before := false
			while not office.day_over:
				if is_instance_valid(office.modal):
					office.modal.queue_free()
					await _frames(1)
				if office.tasks.active.size() < 2 and not office.tasks.offers.is_empty():
					office.tasks.take(office.tasks.offers[0])
				if not office.tasks.active.is_empty() and randf() < 0.03:
					office.tasks.advance(office.tasks.active[0])
				office.life.update(0.1, office.people)
				for employee in office.people:
					if not office.thieves.controls(employee):
						employee.update(0.1, office.map, office.player.pos, [], office.coffee_spots)
				office.advance_time(0.1)
				var now := not _steal_phase(office).is_empty()
				if now and not active_before:
					attempts += 1
				active_before = now
				_sound_tasks(office, tag)
			office.queue_free()
			await _frames(2)
		print("thieves floor %d: %d, %.1f s to react, %.1f attempts a day, longest wait %.0f s" % [level + 1,
			Balance.THIEF_COUNT[level], Balance.THIEF_STEAL_TIME[level], attempts / 4.0, longest])
		_check(attempts >= 2, tag + "thieves hardly ever act")
	print("thefts by kind: %s" % stolen)
	_finished = true


# ---------------------------------------------------------------- screenshots

func _shot(folder: String, file: String) -> void:
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(file + ".png"))


func _screenshots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var office: Node = await _open_office(1)
	_give_work(office)
	_until_theft(office, 150.0)
	var thief := _steal_phase(office)
	if not thief.is_empty():
		office.player.pos = _beside(office, thief)
		thief["time"] = 3.0
	office.set_process(true)
	await _shot(folder, "thief")
	office.set_process(false)
	office.elapsed = Balance.DAY_SECONDS * float(Balance.LUNCH_START + 5 - Balance.DAY_START) \
		/ (Balance.DAY_END - Balance.DAY_START)
	GameState.run["watch"] = ""
	GameState.run["rep"] = GameState.threshold(2) - 1
	office.use_object("cafeteria")
	await _shot(folder, "canteen")
	office.queue_free()
	await _frames(2)
	# the fullest morning: news, a disappearance, a warning, a purchase and a letter
	_state(2, 40, 0.5, {})
	GameState.run["warnings"] = 1
	GameState.run["pending_kill"] = Staff.list(2)[0]["id"]
	GameState.start_new_day()
	GameState.run["letter"] = {"reason": "rumors"}
	var morning: Node = load("res://scenes/morning.tscn").instantiate()
	add_child(morning)
	await get_tree().create_timer(2.5).timeout
	await _shot(folder, "morning")
	morning.queue_free()
	await _frames(2)
	GameState.new_run("Артур")
	GameState.run["level"] = 1
	var promotion: Node = load("res://scenes/promotion.tscn").instantiate()
	add_child(promotion)
	await get_tree().create_timer(3.0).timeout
	await _shot(folder, "promotion")
	promotion.queue_free()
	await _frames(2)
