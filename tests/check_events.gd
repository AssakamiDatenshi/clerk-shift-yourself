extends Node
## Checks of the events of the day (scripts/day_events.gd): when a morning brings one and
## which, never two mornings in a row, the save and old saves, the announcement and the
## reminder in both languages, and every effect on the assignments and the thieves, also in
## a real office. Never touches the player's files.
## godot --headless --path . res://tests/check_events.tscn --quit-after 20000

const DayEvents := preload("res://scripts/day_events.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Staff := preload("res://scripts/staff.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const Hud := preload("res://scripts/hud.gd")
const PATHS := ["user://agent_events_config.json", "user://agent_events_run.json",
	"user://agent_events_stats.json"]

var failures := 0


func _ready() -> void:
	Config.path = PATHS[0]
	SaveManager.path = PATHS[1]
	Stats.path = PATHS[2]
	Texts.load_language("ru")
	_check_choose()
	_check_mornings()
	_check_save()
	_check_texts()
	_check_tasks()
	await _check_office()
	for path in PATHS:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("check_events: OK" if failures == 0 else "check_events: %d FAILED" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> bool:
	if not ok:
		failures += 1
		printerr("FAIL: " + what)
	return ok


func _fresh(level: int, event: String = "") -> void:
	GameState.new_run("Test")
	GameState.run["level"] = level
	GameState.run["seed"] = 12345
	GameState.run["event"] = event


func _manager(level: int) -> TaskManager:
	var tasks := TaskManager.new()
	tasks.setup(level, Staff.alive(level))
	return tasks


## The rules of the choice itself, with the random numbers given.
func _check_choose() -> void:
	var day := Balance.DAY_EVENT_FROM_DAY
	var below := Balance.DAY_EVENT_CHANCE - 0.01
	check(DayEvents.choose(Balance.DAY_EVENT_FROM_LEVEL - 1, day + 5, "", 0.0, 0.5) == "", "an event below its level")
	check(DayEvents.choose(1, day - 1, "", 0.0, 0.5) == "", "an event before its day")
	check(DayEvents.choose(1, day, "", below, 0.5) != "", "no event under the chance")
	check(DayEvents.choose(1, day, "", Balance.DAY_EVENT_CHANCE, 0.5) == "", "an event over the chance")
	for id in Balance.DAY_EVENTS:
		check(DayEvents.choose(1, day, id, 0.0, 0.5) == "", "two mornings in a row: " + id)
	check(DayEvents.choose(1, day, "nonsense", 0.0, 0.5) != "", "an unknown yesterday blocks today")
	for level in range(Balance.DAY_EVENT_FROM_LEVEL, GameState.positions.size()):
		var seen := {}
		for i in 100:
			seen[DayEvents.choose(level, day, "", 0.0, (i + 0.5) / 100.0)] = true
		for id in Balance.DAY_EVENTS:
			check(seen.has(id) == DayEvents.possible(id, level), "level %d: %s chosen %s, possible %s" % [
				level, id, seen.has(id), DayEvents.possible(id, level)])
		check(not seen.has(""), "level %d: a roll under the chance gave nothing" % level)
	# the copier breaks only where copies are given out
	for level in GameState.positions.size():
		check(DayEvents.possible("copier_broken", level) == ("copier" in Balance.LEVEL_TASKS[level]),
			"copier_broken on level %d" % level)


## Real mornings: how often, never two in a row, the announcement first among the news.
func _check_mornings() -> void:
	_fresh(1)
	GameState.run["money"] = 100000
	var days := 0
	var with_event := 0
	var counts := {}
	var previous := ""
	for i in 1500:
		GameState.run["level"] = 1 + i % 2   # clerk and manager: both have all five
		GameState.run["suspicion"] = 0
		GameState.run["letter"] = {}
		GameState.start_new_day()
		var today: String = GameState.run["event"]
		var day := int(GameState.run["day"])
		if day < Balance.DAY_EVENT_FROM_DAY:
			check(today == "", "an event on day %d" % day)
			continue
		days += 1
		check(today == "" or previous == "", "two mornings in a row: %s, %s" % [previous, today])
		var news: Array = GameState.run["news_data"]
		if today != "":
			with_event += 1
			counts[today] = int(counts.get(today, 0)) + 1
			check(not news.is_empty() and news[0][0] == "event.%s.news" % today, "the announcement is not first")
			check(GameState.run["news"][0] == Texts.t("event.%s.news" % today, DayEvents.args(today)),
				"the announcement is not written")
		else:
			check(not news.any(func(item): return str(item[0]).begins_with("event.")), "an announcement without an event")
		previous = today
	# never two in a row: the share of days is chance / (1 + chance)
	var share := float(with_event) / days
	var expected := Balance.DAY_EVENT_CHANCE / (1.0 + Balance.DAY_EVENT_CHANCE)
	check(absf(share - expected) < 0.05, "share of event days %.2f, expected %.2f" % [share, expected])
	for id in Balance.DAY_EVENTS:
		check(int(counts.get(id, 0)) > with_event / 10, "%s too rare: %s" % [id, counts])
	print("check_events: %d of %d mornings with an event (%.0f%%), %s" % [with_event, days, share * 100.0, counts])


## The event lives in the morning save; old and broken saves load without one.
func _check_save() -> void:
	_fresh(1, "audit")
	SaveManager.save_run()
	GameState.run["event"] = ""
	check(SaveManager.load_run() and GameState.run["event"] == "audit", "the event is lost in the save")
	# the morning save holds the announcement: loading it again does not roll a new morning
	_fresh(1)
	GameState.run["day"] = 20
	for i in 200:
		GameState.start_new_day()
		if GameState.run["event"] != "":
			break
	var event: String = GameState.run["event"]
	check(event != "", "no event in 200 mornings")
	SaveManager.save_run()
	for i in 5:
		check(SaveManager.load_run() and GameState.run["event"] == event
			and GameState.run["news"][0] == Texts.t("event.%s.news" % event, DayEvents.args(event)), "reloading changes the morning")
	var old: Dictionary = GameState.run.duplicate(true)
	old.erase("event")
	check(GameState.repaired(old)["event"] == "", "an old save gets an event")
	for broken in ["nonsense", 3, null, ["audit"]]:
		old["event"] = broken
		check(GameState.repaired(old)["event"] == "", "a broken event kept: %s" % str(broken))
	old.erase("event")
	SaveManager.save_run()
	var file := FileAccess.open(SaveManager.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(SaveManager.load_run() and GameState.run["event"] == "", "an old save file does not load")
	check(GameState.fresh_run("")["event"] == "", "a new run starts with an event")


## Both languages: the announcement, the reminder that fits the side panel, and a save in
## one language read in the other.
func _check_texts() -> void:
	for language in ["ru", "en"]:
		Texts.load_language(language)
		for id in Balance.DAY_EVENTS:
			for part in ["news", "hud"]:
				var text := Texts.t("event.%s.%s" % [id, part], DayEvents.args(id))
				check(not text.contains("{") and not text.begins_with("event."), "%s %s %s: %s" % [language, id, part, text])
			_fresh(1, id)
			var line := DayEvents.status_line()
			check(Art.text_width(line, 11) <= Hud.PANEL_WIDTH - 10, "%s %s: the reminder is too wide: %s" % [language, id, line])
	check(not str(DayEvents.args("audit").get("k", "")).contains("."), "the fine reads with a point: %s" % DayEvents.args("audit"))
	_fresh(1, "bonus_day")
	GameState.run["news_data"] = [["event.bonus_day.news", DayEvents.args("bonus_day")]]
	Texts.load_language("ru")
	GameState.write_news()
	SaveManager.save_run()
	Texts.load_language("en")
	check(SaveManager.load_run() and GameState.run["news"][0].begins_with("BONUS DAY"), "the news are not written again in English")
	Texts.load_language("ru")
	_fresh(0, "bonus_day")
	check(DayEvents.current() == "" and DayEvents.status_line() == "", "an event works for the intern")
	_fresh(1)
	check(DayEvents.status_line() == "" and DayEvents.pay_mult() == 1.0 and DayEvents.thieves_out(), "an ordinary day changes something")


## The effects on the assignments of a floor.
func _check_tasks() -> void:
	for level in [1, 2]:
		var tag := "level %d: " % level
		_fresh(level)
		var plain := _manager(level)
		var giver: String = plain.people[0]["id"]
		var rules: Dictionary = Balance.TASKS["deliver"]
		var pay := roundi(rules["pay"] * Balance.LEVEL_PAY_MULT[level] * Difficulty.value("pay"))
		var rep := roundi(rules["rep"] * Balance.LEVEL_REP_MULT[level])
		var base := plain.make_task("deliver", giver)
		check(base["pay"] == pay and base["rep"] == rep, tag + "ordinary reward")
		var interval := plain.offer_interval()
		# bonus day: money only, also for a rush assignment
		GameState.run["event"] = "bonus_day"
		var tasks := _manager(level)
		var task := tasks.make_task("deliver", giver)
		var bonus_pay := roundi(rules["pay"] * Balance.LEVEL_PAY_MULT[level] * Difficulty.value("pay") * Balance.DAY_EVENTS["bonus_day"]["pay"])
		check(task["pay"] == bonus_pay and task["rep"] == rep, tag + "bonus day: %d, %d" % [task["pay"], task["rep"]])
		tasks.make_rush(task)
		check(task["pay"] == roundi(bonus_pay * Balance.RUSH_REWARD_MULT) and task["pay"] > roundi(pay * Balance.RUSH_REWARD_MULT),
			tag + "bonus day does not raise a rush one")
		# inspection: reputation up, a late one costs more
		GameState.run["event"] = "audit"
		tasks = _manager(level)
		task = tasks.make_task("deliver", giver)
		var audit_rep := roundi(rules["rep"] * Balance.LEVEL_REP_MULT[level] * Balance.DAY_EVENTS["audit"]["rep"])
		check(task["pay"] == pay and task["rep"] == audit_rep and audit_rep > rep, tag + "audit reward")
		tasks.make_rush(task)
		check(task["rep"] == roundi(audit_rep * Balance.RUSH_REWARD_MULT), tag + "audit does not raise a rush one")
		for event: String in ["audit", ""]:
			GameState.run["event"] = event
			tasks = _manager(level)
			task = tasks.make_task("deliver", giver)
			tasks.active.append(task)
			GameState.run["rep"] = 100
			task["time_left"] = 0.0
			tasks.update(0.01)
			var fine := roundi(Balance.LATE_REP * (Balance.DAY_EVENTS["audit"]["late"] if event == "audit" else 1.0))
			check(int(GameState.run["rep"]) == 100 + fine and tasks.late == 1, tag + "%s: late costs %d" % [
				event, int(GameState.run["rep"]) - 100])
		# crunch: offers come more often
		GameState.run["event"] = "crunch"
		check(is_equal_approx(_manager(level).offer_interval(), interval / Balance.DAY_EVENTS["crunch"]["offers"]),
			tag + "crunch interval")
		# the copier: no copies are offered, other work goes on
		for event: String in ["copier_broken", ""]:
			GameState.run["event"] = event
			tasks = _manager(level)
			if not tasks.possible("copier"):
				continue
			var types := {}
			for i in 300:
				tasks.offers.clear()
				var offer := tasks.add_offer()
				if not offer.is_empty():
					types[offer["type"]] = true
			check(types.has("copier") == (event == ""), tag + "%s: copies offered %s" % [event, types.has("copier")])
			check(types.size() >= 3, tag + "%s: too little work: %s" % [event, types.keys()])
		# none of these change anything below the level of events
		GameState.run["event"] = "bonus_day"
		GameState.run["level"] = 0
		check(_manager(0).make_task("deliver", Staff.alive(0)[0]["id"])["pay"]
			== roundi(rules["pay"] * Balance.LEVEL_PAY_MULT[0] * Difficulty.value("pay")), "the intern gets the bonus")


## A real office: the reminder in the side panel and the thieves on a quiet day.
func _check_office() -> void:
	for event: String in ["quiet_day", ""]:
		_fresh(1, event)
		GameState.run["money"] = 1000
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await get_tree().process_frame
		await get_tree().process_frame
		office.set_process(false)
		var tag := "office %s: " % (event if event != "" else "ordinary")
		var text: String = office.status_text()
		check(text.contains(Texts.t("event.quiet_day.hud")) == (event != ""), tag + "status: " + text)
		check(not office.thieves.crew.is_empty(), tag + "no thieves on the floor")
		var quiet := event == "quiet_day"
		for thief in office.thieves.crew:
			check(thief["done"] == quiet, tag + "a thief is out")
		# give them something to take and a whole day to try
		var offer: Dictionary = office.tasks.add_offer("deliver", office.people[0].info["id"])
		office.tasks.take(offer)
		offer["carry"] = false   # the papers lie on the desk
		office.player.pos = Vector2(-1000, -1000)
		var went := false
		for i in 3000:
			office.elapsed = float(i) * 0.1
			office.thieves.update(0.1)
			went = went or office.thieves.crew.any(func(thief): return thief["phase"] != "loiter")
		check(went != quiet, tag + "thieves set out: %s" % went)
		office.queue_free()
		await get_tree().process_frame
