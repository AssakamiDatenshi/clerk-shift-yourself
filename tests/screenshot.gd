extends Node
## Developer tool: renders a scene and saves a PNG.
## godot --path . res://tests/screenshot.tscn -- <scene> <level 0..4> <out.png> [frames]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("usage: -- <scene> <level> <out.png> [frames]")
		get_tree().quit(1)
		return
	Stats.path = "user://test_stats.json"
	SaveManager.path = "user://test_run.json"
	Stats.load_stats()
	Effects.path = "user://test_settings.json"
	GameState.new_run("Артур")
	GameState.run["level"] = int(args[1])
	GameState.run["money"] = 500
	GameState.run["suspicion"] = 35
	if args.size() > 4:
		Effects.quality = args[4]
	var scene: Node = load("res://scenes/%s.tscn" % args[0]).instantiate()
	add_child(scene)
	var frames := int(args[3]) if args.size() > 3 else 90
	for _i in frames:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
	image.save_png(args[2])
	SaveManager.delete_run()
	get_tree().quit()
