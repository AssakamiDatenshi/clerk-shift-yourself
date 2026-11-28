extends Node
## Checks of the hero's office: state and old saves, rent and wage, task filtering, the menu and
## the shut door in a real office, the confirmation of purchases. Never touches the player's files.
## godot --headless --path . res://tests/check_cabinet.tscn --quit-after 4000
## Windowed with a folder after "--": also saves screenshots there.

const Cabinet := preload("res://scripts/cabinet.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const PATHS := ["user://agent_cabinet_config.json", "user://agent_cabinet_run.json",
	"user://agent_cabinet_stats.json"]

var failures := 0
var folder := ""


func _ready() -> void:
	Config.path = PATHS[0]
	SaveManager.path = PATHS[1]
	Stats.path = PATHS[2]
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	Texts.load_language("ru")
	_check_state()
	_check_morning()
	_check_tasks()
	await _check_office()
	await _check_street()
	for path in PATHS:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("check_cabinet: OK" if failures == 0 else "check_cabinet: %d FAILED" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> bool:
	if not ok:
		failures += 1
		printerr("FAIL: " + what)
	return ok


func _fresh(level: int, money: int) -> void:
	GameState.new_run("Test")
	GameState.run["level"] = level
	GameState.run["money"] = money
	GameState.run["seed"] = 12345


func _check_state() -> void:
	_fresh(0, 0)
	check(not Cabinet.locked() and Cabinet.rent_in() == Balance.CABINET_RENT_DAYS, "first period not paid")
	check(Cabinet.slots() == 2 and Cabinet.stations().is_empty(), "new office")
	GameState.run["money"] = 10000
	check(Cabinet.install("phone") and Cabinet.install("coffee"), "stations not installed")
	check(not Cabinet.install("printer") and not Cabinet.install("phone"), "slots or doubles ignored")
	check(Cabinet.upgrade() and Cabinet.slots() == 4 and Cabinet.install("printer"), "upgrade")
	check(Cabinet.upgrade() and not Cabinet.upgrade() and Cabinet.slots() == 6, "top size")
	SaveManager.save_run()
	check(SaveManager.load_run() and Cabinet.level() == 2 and Cabinet.stations() == ["phone", "coffee", "printer"],
		"state lost in a save")
	var old: Dictionary = GameState.run.duplicate(true)
	old.erase("cabinet")
	GameState.run = GameState.repaired(old)
	check(GameState.run["cabinet"] == Cabinet.fresh(), "an old save does not get a paid office")
	old["cabinet"] = {"level": 9, "stations": ["phone", "phone", 3, "nonsense"], "rent_in": -4, "locked": "no"}
	GameState.run = GameState.repaired(old)
	check(Cabinet.level() == 2 and Cabinet.stations() == ["phone"] and Cabinet.rent_in() == 1
		and not Cabinet.locked(), "broken state not repaired")


func _news_has(key: String) -> bool:
	return GameState.run["news_data"].any(func(item): return item[0] == "cabinet.news." + key)


func _check_morning() -> void:
	_fresh(0, 1000)
	for i in Balance.CABINET_RENT_DAYS - 1:
		GameState.start_new_day()
	check(GameState.run["money"] == 1000 and not _news_has("rent_paid"), "rent too early")
	GameState.start_new_day()
	check(GameState.run["money"] == 1000 - Balance.CABINET_RENT[0] and _news_has("rent_paid"), "rent not charged")
	GameState.run["money"] = 0
	for i in Balance.CABINET_RENT_DAYS:
		GameState.start_new_day()
	check(Cabinet.locked() and _news_has("rent_failed"), "not locked without money")
	GameState.start_new_day()
	check(Cabinet.locked() and _news_has("still_locked"), "no second try")
	GameState.run["money"] = 100
	GameState.start_new_day()
	check(not Cabinet.locked() and _news_has("reopened") and GameState.run["money"] == 100 - Balance.CABINET_RENT[0],
		"the morning does not reopen")
	check(Cabinet.rent_in() == Balance.CABINET_RENT_DAYS, "no new period")
	# the wage
	_fresh(2, 1000)
	check(not Cabinet.assistant_works(2), "an assistant nobody hired")
	check(Cabinet.hire() and GameState.run["money"] == 1000 - Balance.ASSISTANT_WAGE, "hiring")
	check(Cabinet.assistant_works(2) and not Cabinet.assistant_works(1), "hired, not at work")
	Cabinet.dismiss()
	check(not Cabinet.assistant_works(2) and Cabinet.hire_price() == 0 and Cabinet.hire()
		and GameState.run["money"] == 1000 - Balance.ASSISTANT_WAGE, "the same day paid twice")
	GameState.start_new_day()
	check(Cabinet.assistant_works(2) and _news_has("wage_paid")
		and GameState.run["money"] == 1000 - 2 * Balance.ASSISTANT_WAGE, "morning wage")
	GameState.run["money"] = 0
	GameState.start_new_day()
	check(Cabinet.hired() and not Cabinet.assistant_works(2) and _news_has("wage_unpaid"), "unpaid helper works")
	GameState.run["news_language"] = ""
	GameState.write_news()
	check(not str(GameState.run["news"]).contains("cabinet."), "news without text")
	GameState.run["level"] = 1
	GameState.run["money"] = 500
	var left: int = GameState.run["money"]
	GameState.run["cabinet"]["rent_in"] = Balance.CABINET_RENT_DAYS
	GameState.start_new_day()
	check(GameState.run["money"] == left, "wage below the manager level")


func _manager(level: int) -> TaskManager:
	var tasks := TaskManager.new()
	tasks.setup(level, Staff.alive(level))
	return tasks


func _check_tasks() -> void:
	for seed_value in [1, 77, 12345, 999]:
		for level in 5:
			_fresh(level, 0)
			GameState.run["seed"] = seed_value
			GameState.run["cabinet"]["locked"] = true
			var tasks := _manager(level)
			var tag := "floor %d seed %d: " % [level + 1, seed_value]
			check(not tasks.objects.has("my_desk"), tag + "the desk counts behind the shut door")
			var pool: Array = (Balance.LEVEL_TASKS[level] as Array).filter(tasks.possible)
			check(not "report" in pool and not "decision" in pool, tag + "desk work offered")
			check("deliver" in pool and pool.size() >= 3, tag + "too little left to do: " + str(pool))
			for type in pool:
				for step in tasks.make_task(type, tasks.people[0]["id"])["steps"]:
					check(not step.has("object") or tasks.objects.has(step["object"]),
						tag + type + " needs " + str(step.get("object")))


func _open(node: Variant) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion()


func _menu(window: Node) -> Node:
	return window.find_children("*", "VBoxContainer", true, false)[0]


## Chooses an option of the open window by its number.
func _pick(owner_node: Node, number: int) -> void:
	var menu := _menu(owner_node.modal)
	menu.index = number
	menu.choose()
	await get_tree().process_frame


func _escape() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_ESCAPE
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame


func _office() -> Node:
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await get_tree().process_frame
	return office


func _shot(file: String) -> void:
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(file))


func _check_office() -> void:
	_fresh(2, 1000)
	var office: Node = await _office()
	check(office.assistant == null, "the assistant came unhired")
	office.tasks.active.clear()
	office.use_object("my_desk")
	if not check(_open(office.modal), "no menu at the desk"):
		return
	await _shot("menu.png")
	await _escape()
	check(not _open(office.modal), "Esc does not close the menu")
	office.use_object("my_desk")
	await _pick(office, 0)   # enlarge
	check(office.modal.has_meta("confirm") and _menu(office.modal).index == 0, "no question, or not on «No»")
	await _shot("confirm.png")
	await _escape()
	check(Cabinet.level() == 0 and GameState.run["money"] == 1000 and _open(office.modal), "Esc bought")
	await _pick(office, 0)
	await _pick(office, 1)
	check(Cabinet.level() == 1 and GameState.run["money"] == 1000 - Balance.CABINET_UPGRADE_PRICES[1], "no upgrade")
	await _pick(office, 1)   # stations
	await _shot("stations.png")
	await _pick(office, 0)
	await _pick(office, 0)   # «No»
	check(Cabinet.stations().is_empty(), "«No» installed a station")
	await _pick(office, 0)
	await _pick(office, 1)
	check(Cabinet.stations() == ["phone"], "no station")
	await _escape()          # back to the main window
	await _pick(office, 2)   # hire
	await _pick(office, 1)
	check(Cabinet.hired() and office.assistant != null and office.view.assistant_actor != null, "no assistant")
	office.modal.queue_free()
	await get_tree().process_frame
	var carried: Dictionary = office.tasks.make_task("deliver", office.people[0].info["id"])
	office.tasks.active.append(carried)
	office.give_to_assistant(carried)
	await get_tree().process_frame
	office.use_object("my_desk")
	await _pick(office, 2)   # dismiss
	await _pick(office, 1)
	await get_tree().process_frame
	check(office.assistant == null and not carried["with_assistant"] and office.tasks.active.has(carried),
		"dismissing loses the papers")
	office.queue_free()
	await get_tree().process_frame
	# the shut door on every floor, with a few different plans
	for level in 5:
		for seed_value in [1, 12345]:
			_fresh(level, 1000)
			GameState.run["seed"] = seed_value
			GameState.run["cabinet"]["locked"] = true
			var shut: Node = await _office()
			var tag := "floor %d seed %d: " % [level + 1, seed_value]
			var door: Vector2i = shut.cabinet.door
			var desk: Array = shut.map.cells_of("my_desk")
			if Cabinet.door(shut.map).x < 0:
				print(tag + "the plan has no cabinet_door")
				shut.use_object("my_desk")
				check(_open(shut.modal), tag + "no word at the desk")
			elif check(door.x >= 0, tag + "the door is open"):
				var spawn: Vector2i = shut.map.spawn
				check(shut.map.is_solid(door), tag + "the door can be walked through")
				check(desk.all(func(cell): return shut.map.path_to(spawn, cell).is_empty()),
					tag + "the desk is reachable past the shut door")
				for employee in shut.people:
					check(not Cabinet.inside(shut.map, shut.map.cell_of(employee.pos)), tag + "somebody inside")
				var near: Array = shut.map.free_neighbours(door).filter(
					func(cell): return not Cabinet.inside(shut.map, cell) and not shut.map.path_to(spawn, cell).is_empty())
				if check(not near.is_empty(), tag + "no way to the door"):
					shut.player.pos = shut.map.center(near[0])
					for employee in shut.people:   # nobody in the way
						employee.pos = shut.map.center(shut.map.spawn)
					shut.tasks.active.clear()
					shut.tasks.offers.clear()
					var target: Dictionary = shut.nearest()
					check(target.get("object", "") == "cabinet_door", tag + "the button misses the door: " + str(target.get("label")))
					if level == 2 and seed_value == 1:
						await _shot("door.png")
					shut.interact(target)
					await _pick(shut, 1)   # pay
					check(shut.modal.has_meta("confirm"), tag + "rent without a question")
					await _pick(shut, 1)
					check(not Cabinet.locked() and not shut.map.is_solid(door)
						and shut.tasks.objects.has("my_desk"), tag + "paying does not open")
					check(desk.any(func(cell): return not shut.map.path_to(spawn, cell).is_empty()),
						tag + "the desk stays out of reach")
			shut.queue_free()
			await get_tree().process_frame


## Every place asks before it takes money; «No» and Esc cost nothing.
func _check_street() -> void:
	_fresh(2, 100000)
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await get_tree().process_frame
	var Shops: GDScript = load("res://scripts/shops.gd")
	for place in ["bar", "watch", "cards", "atelier", "barber", "cars", "pharmacy", "food"]:
		_fresh(2, 100000)
		GameState.run["day"] = int(GameState.run["day"]) + 3   # time for a haircut
		street.visited = []
		street.modal = Shops.open(street, place)
		await get_tree().process_frame
		await _pick(street, 0)
		if not check(_open(street.modal) and street.modal.has_meta("confirm"), place + ": no question"):
			continue
		check(_menu(street.modal).index == 0, place + ": «No» is not selected")
		if place == "watch":
			await _shot("confirm_street.png")
		await _escape()
		check(GameState.run["money"] == 100000 and street.visited.is_empty() and _open(street.modal)
			and not street.modal.has_meta("confirm"), place + ": Esc does not lead back")
		await _pick(street, 0)
		await _pick(street, 0)
		check(GameState.run["money"] == 100000 and _open(street.modal), place + ": «No» bought")
		await _pick(street, 0)
		await _pick(street, 1)
		if place == "barber":   # a haircut keeps the shop open for the rest
			check(GameState.run["money"] < 100000 and GameState.run["haircut_day"] == GameState.run["day"]
				and _open(street.modal) and street.visited.is_empty(), place + ": «Yes» cut nothing")
		else:
			check(GameState.run["money"] < 100000 and street.visited.has(place), place + ": «Yes» bought nothing")
		if _open(street.modal):
			street.modal.queue_free()
		await get_tree().process_frame
	# putting on something owned asks nothing
	_fresh(2, 100000)
	GameState.run["suits"] = ["suit_start", "suit_navy"]
	GameState.run["suit"] = "suit_navy"
	street.visited = []
	var window: Control = Shops.open(street, "atelier")
	street.modal = window
	var ids: Array = window.models.map(func(model): return model["id"])
	window.flip(ids.find("suit_start") - int(window.picked))
	await get_tree().process_frame
	window.menu.index = 0
	window.menu.choose()
	await get_tree().process_frame
	check(GameState.run["suit"] == "suit_start" and not _open(street.modal), "wearing an owned suit asks")
	street.queue_free()
	await get_tree().process_frame
