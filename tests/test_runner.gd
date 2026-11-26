extends Node
## Headless check: every script loads and every scene starts. Exit code 0 means OK.

const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Suspicion := preload("res://scripts/suspicion.gd")
const Roulette := preload("res://scripts/roulette_logic.gd")

var failures: Array = []


func _ready() -> void:
	# never touch the player's real save and statistics
	Stats.path = "user://test_stats.json"
	SaveManager.path = "user://test_run.json"
	Stats.load_stats()
	Effects.path = "user://test_settings.json"
	await _run()
	SaveManager.delete_run()
	if FileAccess.file_exists(Stats.path):
		DirAccess.remove_absolute(Stats.path)
	for failure in failures:
		printerr("FAIL: " + failure)
	print("TESTS: %s (%d failures)" % ["OK" if failures.is_empty() else "FAILED", failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)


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
	_check_sound()
	_check_tasks()
	_check_suspicion()
	_check_roulette()
	_check_career()
	await _check_scenes()
	await _check_office()
	await _check_street()
	await _check_floor_play()
	await _check_finale()
	await _check_firing()
	await _check_effects()
	await _check_life()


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


## Every floor: 30x21, and the hero can walk up to every person and object that matters.
func _check_floors() -> void:
	for level in GameState.positions.size():
		var map := FloorMap.new()
		map.load_floor(GameState.position_floor(level))
		var tag := "floor %d: " % (level + 1)
		check(map.width == 24 and map.height == 17, tag + "size")
		var people := Staff.list(level)
		check(people.size() >= 10, tag + "not enough people")
		for person in people:
			if person["spot"] != "walk":
				map.block(person["cell"])
		var targets: Array = []
		for person in people:
			targets.append(person["cell"])
		for object in ["my_desk", "elevator", "shelf", "sort_table", "cafeteria", "meeting_table", "red_chair"]:
			var cells := map.cells_of(object)
			var needed: bool = object in ["my_desk", "elevator"]
			if level == 0 and object in ["shelf", "sort_table"]:
				needed = true
			if level >= 1 and object == "cafeteria" or level >= 2 and object == "meeting_table":
				needed = true
			if level == 4 and object == "red_chair":
				needed = true
			if needed:
				var reachable := cells.filter(func(cell): return not map.path_to(map.spawn, cell).is_empty())
				check(not reachable.is_empty(), tag + "cannot reach " + object)
		for cell in targets:
			check(not map.path_to(map.spawn, cell).is_empty(), tag + "cannot reach person at " + str(cell))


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


## Plays inside a real office scene: interactions, a mini-game, the end of the day.
func _check_office() -> void:
	GameState.new_run("Test")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	var giver: Dictionary = office.tasks.offers[0]
	office.player.pos = office.people.filter(func(e): return e.info["id"] == giver["giver"])[0].pos + Vector2(0, 20)
	office.interact(office.nearest())
	check(office.busy(), "office: no talk dialog")
	office.modal.queue_free()
	await frames(2)
	office.tasks.active.clear()
	var sort: Dictionary = office.tasks.add_offer("sort", office.people[0].info["id"])
	office.tasks.take(sort)
	office.use_object("shelf")
	office.use_object("sort_table")
	check(is_instance_valid(office.minigame), "office: no sort mini-game")
	var game: Node = office.minigame
	for _i in int(Balance.SORT_DOCUMENTS[0]):
		game.press(game.SORT_KEYS[game.current])
	check(not office.tasks.active.has(sort), "office: sorting did not finish the task")
	await frames(2)
	for mode in ["report", "meeting"]:
		var play: Control = load("res://scripts/minigame.gd").new()
		office.add_child(play)
		play.setup(mode)
		for _i in play.total:
			if mode == "report":
				play.press(play.sequence[play.count])
			else:
				play.marker = play.zone + 0.01
				play.press("action")
		check(play.is_queued_for_deletion(), "mini-game does not finish: " + mode)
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


## Walks into every place of the street and buys something.
func _check_street() -> void:
	GameState.new_run("Test")
	GameState.run["level"] = 2
	GameState.run["money"] = 100000
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await frames(3)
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
			check(street.visited.has(id), "street: nothing bought at " + id)
		street.dim = 0.0
		if street.busy():
			street.modal.queue_free()
		await frames(2)
	check(GameState.run["watch"] and GameState.run["suit"] == 1 and GameState.run["car"] == 1, "street: shopping")
	check(GameState.card_points() == 1 and GameState.run["pending_kill"] != "", "street: card or target")
	street.queue_free()
	await frames(2)
	GameState.run["level"] = 0
	check(GameState.unlocked("bar") and not GameState.unlocked("alley"), "street: intern locks")


func _check_roulette() -> void:
	GameState.new_run("Test")
	var clean := Roulette.chances(GameState.run)
	check(is_equal_approx(clean["nothing"] + clean["demote"] + clean["fire"], 1.0), "roulette: sum")
	GameState.run["counters"]["kills"] = 3
	check(Roulette.chances(GameState.run)["fire"] > clean["fire"], "roulette: kills ignored")
	check(Roulette.pick(GameState.run, 0.0) == "nothing" and Roulette.pick(GameState.run, 0.999) == "fire", "roulette: pick")
	GameState.run["level"] = 2
	GameState.add_suspicion(500)
	check(GameState.after_morning() == "roulette", "roulette: not triggered at the maximum")
	GameState.apply_fate("demote")
	check(GameState.level() == 1 and GameState.run["rep"] == GameState.threshold(1), "roulette: demotion")
	check(GameState.after_morning() != "roulette" and SaveManager.has_save(), "roulette: not cleared or saved")
	var fired_before := int(Stats.data["fired"])
	GameState.apply_fate("fire")
	check(not SaveManager.has_save() and int(Stats.data["fired"]) == fired_before + 1, "roulette: firing")


func _check_career() -> void:
	GameState.new_run("Test")
	for level in range(1, GameState.positions.size()):
		check(not GameState.can_promote(), "career: promoted without reputation")
		GameState.run["rep"] = GameState.threshold(level)
		check(GameState.after_morning() == "promotion", "career: no promotion to " + str(level))
		GameState.promote()
		check(GameState.level() == level, "career: level")
	check(GameState.is_top() and not GameState.can_promote(), "career: above the top")
	check(int(Stats.data["best_level"]) == 4, "career: best level")
	# promotion depends on reputation only
	GameState.new_run("Test")
	GameState.run["money"] = 1000000
	GameState.run["day"] = 500
	GameState.run["rep"] = GameState.threshold(1) - 1
	check(not GameState.can_promote(), "career: promoted below the threshold")
	GameState.run["card"] = {"paper": 2, "font": 2, "emboss": 2}
	check(GameState.threshold(1) == int(Balance.PROMOTION_REP[1]), "career: threshold changed by a card")
	GameState.start_new_day()
	check(not GameState.can_promote(), "career: promoted by time or money")
	# but a card and a suit make earned reputation bigger
	GameState.run["rep"] = 0
	GameState.run["suit"] = 2
	check(GameState.add_rep(10) > 10, "career: no bonus for status")
	GameState.run["rep"] = 100
	check(GameState.add_rep(Balance.LATE_REP) == int(Balance.LATE_REP), "career: late penalty")
	GameState.new_run("Test")
	GameState.run["level"] = 1
	var meal: RefCounted = load("res://scripts/lunch.gd").new()
	meal.level = 1
	check(meal.eat("tea", Balance.LUNCH_END - 1) > 0, "career: no reputation for a lunch on time")


## On every floor: every kind of task is finished by walking the real scene, lunch and
## the assistant work.
func _check_floor_play() -> void:
	for level in GameState.positions.size():
		GameState.new_run("Test")
		GameState.run["level"] = level
		GameState.run["money"] = 1000
		GameState.run["watch"] = true
		var tag := "play %d: " % (level + 1)
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await frames(3)
		check((office.assistant != null) == (level >= Balance.ASSISTANT_FROM_LEVEL), tag + "assistant presence")
		for type in Balance.LEVEL_TASKS[level]:
			office.tasks.active.clear()
			var task: Dictionary = office.tasks.add_offer(type, office.people[0].info["id"])
			office.tasks.take(task)
			var guard := 0
			while office.tasks.active.has(task) and guard < 8:
				guard += 1
				var points: Array = office.target_points()
				check(points.size() == 1, tag + "no marker for " + type)
				var step: Dictionary = office.tasks.step_of(task)
				if step.has("person"):
					office.interact({"kind": "person", "person": office.people.filter(
						func(e): return e.info["id"] == step["person"])[0]})
				else:
					office.use_object(step["object"])
					if is_instance_valid(office.minigame) and not office.minigame.is_queued_for_deletion():
						var game: Node = office.minigame
						while not game.is_queued_for_deletion():
							if game.mode == "sort":
								game.press(game.SORT_KEYS[game.current])
							elif game.mode == "report":
								game.press(game.sequence[game.count])
							else:
								game.marker = game.zone + 0.01
								game.press("action")
					elif step.get("game", "") == "decision":
						choice_menu(office.modal).choose()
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
			office.use_object("cafeteria")
			choice_menu(office.modal).choose()
			check(office.lunch.eaten and GameState.run["counters"]["lunches"] == 1, tag + "lunch not eaten")
			await frames(2)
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
	ending.time = ending.CREDITS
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


## Both languages have the same keys and the same {placeholders}.
func _check_texts() -> void:
	var russian: Dictionary = _flat(JSON.parse_string(FileAccess.get_file_as_string("res://data/texts_ru.json")))
	var english: Dictionary = _flat(JSON.parse_string(FileAccess.get_file_as_string("res://data/texts_en.json")))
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


## Days below the quota give warnings; the last one fires the hero. No cheat keys remain.
func _check_firing() -> void:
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
		check(menu.options.size() == 4, "firing: no end-of-day option in the pause menu")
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


## Every character used by the texts has a picture in the pixel font.
func _check_font() -> void:
	var glyphs: Dictionary = load("res://scripts/pixel_font.gd").glyphs()
	var missing := {}
	for language in ["ru", "en"]:
		var text := FileAccess.get_file_as_string("res://data/texts_%s.json" % language)
		for value in _flat(JSON.parse_string(text)).values():
			var line := str(value)
			for i in line.length():
				var code := line.unicode_at(i)
				if code > 32 and not glyphs.has(code):
					missing[line[i]] = true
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
	check(Effects.presets["low"].has_all(names), "effects: presets differ")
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
	check(Effects.quality == "low", "effects: toggle")
	check(not lighting.modulate_node.visible and not lighting.lights[0]["node"].visible \
		and not lighting.occluders[0].visible, "effects: low keeps lights on")
	Effects.load_choice()
	check(Effects.quality == "low", "effects: choice not saved")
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
	Effects.set_quality("low")
	office.view.papers.update(0.1)
	check(office.view.papers.items.is_empty(), "life: paper flies on low quality")
	check(GameState.run == before, "life: activities changed the run")
	Effects.set_quality("high")
	office.queue_free()
	await frames(2)
