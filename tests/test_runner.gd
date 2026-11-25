extends Node
## Headless check: every script loads and every scene starts. Exit code 0 means OK.

const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")

var failures: Array = []


func _ready() -> void:
	# never touch the player's real save and statistics
	Stats.path = "user://test_stats.json"
	SaveManager.path = "user://test_run.json"
	Stats.load_stats()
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
	_check_floors()
	await _check_scenes()


func _check_scripts() -> void:
	for folder in ["res://scripts", "res://autoload", "res://data"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				var script: GDScript = load(folder + "/" + file)
				check(script != null and script.can_instantiate(), "script " + file)


func _check_scenes() -> void:
	GameState.new_run("Тест")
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
		check(map.width == 30 and map.height == 21, tag + "size")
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
