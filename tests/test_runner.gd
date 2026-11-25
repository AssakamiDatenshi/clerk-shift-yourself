extends Node
## Headless check: every script loads and every scene starts. Exit code 0 means OK.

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
