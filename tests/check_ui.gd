extends Node
## Screenshots of the interface, four to a picture. Never touches the player's files.
## godot --path . res://tests/check_ui.tscn --quit-after 6000 -- <folder> <name> <lang> <shot>...

const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const DayEvents := preload("res://scripts/day_events.gd")

const HINTS := ["move", "action", "pause", "find_task", "follow_arrow", "deliver", "object", "sort", "report",
	"meeting", "lunch", "assistant", "quota_met", "deadline", "full_hands", "file", "copier", "phone", "coffee",
	"paper", "jam", "stamp", "contract", "thief", "quota_short", "lock"]

var files := ["user://agent_ui_stats.json", "user://agent_ui_run.json", "user://agent_ui_settings.json"]


func _ready() -> void:
	Stats.path = files[0]
	SaveManager.path = files[1]
	Config.path = files[2]
	_clean()
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		printerr("usage: -- <folder> <name> <lang> <shot>...")
		get_tree().quit(1)
		return
	Texts.load_language(args[2])
	Config.set_value("language", args[2])
	Effects.quality = "high"
	_fill_stats()
	var shots := args.slice(3)
	var sheet := Image.create_empty(1280, 360 * ceili(shots.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in shots.size():
		var parts := str(shots[i]).split(":")
		var image := await _shot(parts[0], int(parts[1]) if parts.size() > 1 else 1)
		image.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(image, Rect2i(0, 0, 640, 360), Vector2i((i % 2) * 640, (i / 2) * 360))
	sheet.fill_rect(Rect2i(639, 0, 2, sheet.get_height()), Color.MAGENTA)
	for row in range(1, ceili(shots.size() / 2.0)):
		sheet.fill_rect(Rect2i(0, row * 360 - 1, 1280, 2), Color.MAGENTA)
	sheet.save_png("%s/%s.png" % [args[0], args[1]])
	_clean()
	Sound.quit_game()


func _clean() -> void:
	for file in files:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _fill_stats() -> void:
	Stats.load_stats()
	for entry in [["Артур Артурович", 4, 31, "final"], ["Max", 1, 6, "fired"], ["Жанна", 2, 12, "abandoned"],
			["Константин", 3, 19, "fired"], ["Zed", 0, 3, "fired"]]:
		GameState.new_run(entry[0])
		for level in range(1, int(entry[1]) + 1):
			Stats.reached_level(level)
		GameState.run["level"] = entry[1]
		GameState.run["day"] = entry[2]
		GameState.run["counters"]["tasks"] = int(entry[2]) * 6
		Stats.run_ended(GameState.run, entry[3])


func _run_at(level: int) -> void:
	GameState.new_run("Артур" if Texts.language == "ru" else "Arthur")
	var run: Dictionary = GameState.run
	run["level"] = level
	run["day"] = 7
	run["money"] = 1240
	run["rep"] = GameState.threshold(level) + 60
	run["suspicion"] = 45


func _open(scene_name: String) -> Node:
	var scene: Node = load("res://scenes/%s.tscn" % scene_name).instantiate()
	add_child(scene)
	return scene


func _office(level: int, tasks: int) -> Node:
	var office := _open("office")
	await _frames(3)
	var types: Array = Balance.LEVEL_TASKS[level]
	var picked: Array = []
	for type in types:
		if not type in picked:
			picked.append(type)
	picked.reverse()
	for i in tasks:
		var task: Dictionary = office.tasks.add_offer(picked[i % picked.size()],
			office.people[(i * 3) % office.people.size()].info["id"])
		office.tasks.take(task)
		task["time_left"] = task["time"] * [0.85, 0.22, 0.55, 0.7][i % 4]
	return office


func _shot(kind: String, level: int) -> Image:
	# the number of "finale" is seconds, of "help_slide" a page, of "hired" tenths of a second
	_run_at(4 if kind == "finale" else 0 if kind in ["help_slide", "hired"] else level)
	var scene: Node
	match kind:
		"hud":  # a busy day with a watch
			GameState.run["watch"] = "watch_chrono"
			GameState.run["suit"] = "suit_black"
			scene = await _office(level, 4)
			scene.tasks.done = 2
			scene.elapsed = 52.0
			await _wait(0.3)
			scene.hud.toast_time = 0.0
			await _wait(1.2)
		"toast":
			scene = await _office(level, 2)
			await _wait(0.8)
		"lock":  # no watch: the ceiling is reached
			GameState.run["rep"] = GameState.threshold(level + 1) - 1
			scene = await _office(level, 1)
			await _wait(0.3)
			scene.hud.toast_time = 0.0
			scene.hud._note_due = false
			scene.hud.hints.learned = {}
			for key in HINTS:
				scene.hud.hints.learned[key] = true
			await _wait(1.2)
		"hint_thief", "hint_quota", "hint_lock":  # the one line that is not yet done
			var wanted := kind.trim_prefix("hint_")
			wanted = "quota_short" if wanted == "quota" else wanted
			if wanted == "lock":
				GameState.run["rep"] = GameState.threshold(level + 1) - 1
			scene = await _office(level, 1)
			for key in HINTS:
				if key != wanted:
					scene.hud.hints.learned[key] = true
				else:
					scene.hud.hints.learned.erase(key)
			if wanted == "quota_short":
				scene.elapsed = Balance.DAY_SECONDS * 0.76
			if wanted == "thief":
				scene.thieves.crew[0]["phase"] = "approach"
				scene.thieves.crew[0]["goal"] = scene.player.pos
			else:
				scene.thieves.crew = []
			await _wait(0.4)
			scene.hud.toast_time = 0.0
			scene.hud._note_due = false
			await _wait(1.2)
		"rush", "rush_work", "rush_talk":  # a rush offer from the nearest colleague, taken, talked about
			scene = await _office(level, 2)
			var near: RefCounted = scene.people[0]
			for person in scene.people:
				if person.pos.distance_to(scene.player.pos) < near.pos.distance_to(scene.player.pos):
					near = person
			var id: String = near.info["id"]
			scene.tasks.offers = scene.tasks.offers.filter(func(offer): return offer["giver"] != id)
			var rush: Dictionary = scene.tasks.add_offer("deliver", id)
			scene.tasks.make_rush(rush)
			await _wait(0.3)
			scene.hud.toast_time = 0.0
			scene.hud._note_due = false
			if kind == "rush":
				scene.hud.toast(Texts.t("work.rush_new", {"name": near.info["name"]}), true)
			elif kind == "rush_work":
				scene.tasks.take(rush)
				rush["time_left"] = rush["time"] * 0.8
			else:
				scene.modal = load("res://scripts/talk.gd").open(scene, near.info)
			await _wait(1.0)
		"alarm":  # a theft starts: the message names the key
			scene = await _office(level, 1)
			await _wait(0.3)
			scene.hud._note_due = false
			scene.hud.toast(Texts.t("thief.alarm_credit"), false)
			await _wait(0.6)
		"hint_street":
			scene = _open("night_street")
			await _wait(1.0)
		"help_menu":
			GameState.run = {}
			scene = _open("menu")
			await _wait(0.3)
			load("res://scripts/help_window.gd").open(scene)
			await _wait(1.0)
		"catalog_menu", "catalog_menu_hair":  # browsing from the title screen, no run
			GameState.run = {}
			scene = _open("menu")
			await _wait(0.3)
			var browse: Control = load("res://scripts/catalog.gd").open(scene,
				"hair" if kind.ends_with("hair") else "cars", Callable(), "", Callable(), true)
			browse.menu.index = 2
			await _wait(1.0)
		"catalog_shop", "catalog_shop_hair":  # in the shop, money short for the next model
			_run_at(level)
			GameState.run["money"] = 300 if kind.ends_with("hair") else 520
			scene = _open("night_street")
			await _wait(0.4)
			load("res://scripts/shops.gd")._catalog(scene, "barber" if kind.ends_with("hair") else "cars",
				"hair" if kind.ends_with("hair") else "cars")
			await _wait(1.0)
		"help_slide":  # the page of the given number
			GameState.run = {}
			scene = _open("menu")
			await _wait(0.3)
			load("res://scripts/help_slides.gd").open(scene, Callable(), level)
			await _wait(1.6)
		"help_office":
			scene = await _office(level, 1)
			await _wait(0.2)
			load("res://scripts/help_window.gd").open(scene, scene._pause_menu)
			await _wait(0.6)
		"leave":  # a task done and one failed
			scene = await _office(level, 3)
			await _wait(0.5)
			scene.hud.toast_time = 0.0
			var task: Dictionary = scene.tasks.active[0]
			while scene.tasks.active.has(task):
				scene.tasks.advance(task)
			scene.tasks.active[0]["time_left"] = 0.001
			await _wait(0.3)
		"talk":
			scene = await _office(level, 1)
			await _wait(0.2)
			scene.modal = load("res://scripts/talk.gd").open(scene, scene.people[0].info)
			await _wait(0.6)
		"debug":
			Config.set_value("debug_panel", true)
			scene = await _office(level, 1)
			await _wait(0.2)
			DebugPanel._open = true
			DebugPanel._show(0)
			await _wait(0.6)
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			DebugPanel.close()
			scene.queue_free()
			await _frames(3)
			return shot
		"shop":
			var street := _open("night_street")
			await _frames(3)
			street.modal = load("res://scripts/shops.gd").open(street,
				["", "atelier", "watch", "alley", "cars", "barber", "bar"][level])
			scene = street
			await _wait(0.8)
		"pause", "settings":
			scene = await _office(level, 1)
			await _wait(0.2)
			if kind == "pause":
				scene._pause_menu()
			else:
				SettingsMenu.open(scene, func(): pass)
			await _wait(0.6)
		"settings_menu":
			GameState.run = {}
			scene = _open("menu")
			await _wait(0.3)
			SettingsMenu.open(scene, func(): pass, true)
			await _wait(1.0)
		"menu":
			GameState.run["level"] = 0
			SaveManager.save_run()
			GameState.run = {}
			scene = _open("menu")
			await _wait(3.0)
		"hired":  # the new run's resume and its stamp, at the given moment
			Engine.time_scale = 1.0
			scene = _open("hired")
			await _wait(level / 10.0)
			scene.set_process(false)
		"name", "stats", "loading":
			scene = _open("name_input" if kind == "name" else kind)
			await _wait(1.6)
		"promotion":
			GameState.run["level"] = level - 1
			GameState.run["rep"] = GameState.threshold(level)
			var wardrobe: GDScript = load("res://scripts/wardrobe.gd")
			for item in ["suit", "watch"]:
				GameState.run[item] = wardrobe.cheapest(item, wardrobe.required(item, level - 1))
			scene = _open("promotion")
			await _wait(2.6)
		"event_morning":  # the announcement of the longest event among the usual news
			GameState.run["event"] = "audit"
			GameState.run["news_data"] = [["event.audit.news", DayEvents.args("audit")], ["morning.decay", {}],
				["morning.untidy", {"n": 6}], ["morning.warnings", {"n": 1, "max": 3}],
				["morning.need", {"kinds": ["suit", "watch"], "level": level}]]
			GameState.run["car"] = 1
			GameState.write_news()
			scene = _open("morning")
			await _wait(2.6)
		"event_bonus_day", "event_audit", "event_copier_broken", "event_crunch", "event_quiet_day":
			# the reminder of an event over the other lines of the side panel
			GameState.run["event"] = kind.trim_prefix("event_")
			GameState.run["watch"] = "watch_chrono"
			GameState.run["warnings"] = 1
			scene = await _office(level, 2)
			await _wait(0.3)
			scene.hud.toast_time = 0.0
			await _wait(1.2)
		"morning":
			GameState.run["news_data"] = [["morning.decay", {}],
				["morning.murder", {"person": load("res://scripts/staff.gd").alive(level)[0]["id"]}],
				["morning.kill_result", {"n": 41, "rep": 35}], ["morning.warnings", {"n": 1, "max": 3}],
				["morning.need", {"kinds": ["suit", "watch"], "level": level}]]
			GameState.run["car"] = 1
			GameState.run["letter"] = {"reason": "lunches"}
			GameState.write_news()
			scene = _open("morning")
			await _wait(2.6)
		"finale":  # the scene in the alley; the number is how many seconds into it
			scene = _open("ending")
			await _wait(float(level))
		"ending":  # the results of the run, without the scene in the alley before them
			var staff: GDScript = load("res://scripts/staff.gd")
			GameState.run["dead"] = staff.alive(level).slice(0, 10).map(func(info): return info["id"])
			GameState.run["counters"]["tasks"] = 140
			GameState.run["counters"]["kills"] = GameState.run["dead"].size()
			scene = _open("ending")
			await _frames(2)
			if is_instance_valid(scene.scene):
				scene.scene.queue_free()
			scene._show_results()
			await _wait(1.6)
		"letter", "wheel", "result":
			GameState.run["letter"] = {"reason": "deadlines"}
			scene = _open("roulette")
			await _wait(0.8)
			if kind == "wheel":
				scene.show_wheel()
				await _wait(1.0)
			elif kind == "result":
				scene.spin(0.0)
				scene.time = scene.SPIN_SECONDS - 0.01
				await _wait(1.0)
		_:
			scene = _open(kind)
			await _wait(1.0)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	scene.queue_free()
	await _frames(3)
	return image
