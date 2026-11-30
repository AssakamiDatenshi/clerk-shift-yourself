extends Node
## The way out of the office after the day as one unbroken piece: from the summary the hero
## walks to the elevator by himself, the panels fade, the street comes up without a dark fade
## or a jump of the camera, he steps out of the office door and walks (or drives his car) to
## the evening block, then the keys are his again. On foot and with a car, from a far corner.
## Never touches the player's files.
## godot --headless --path . res://tests/check_exit.tscn --quit-after 20000
## godot --path . res://tests/check_exit.tscn --quit-after 20000 -- <folder>   frames of the way

const Map := preload("res://scripts/street_map.gd")
const PATHS := ["user://agent_exit_config.json", "user://agent_exit_run.json", "user://agent_exit_stats.json"]
const STEP := 1.0 / 30.0

var failures := 0
var folder := ""


func _ready() -> void:
	Config.path = PATHS[0]
	SaveManager.path = PATHS[1]
	Stats.path = PATHS[2]
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		folder = args[0]
		DirAccess.make_dir_recursive_absolute(folder)
	Texts.load_language("ru")
	_run.call_deferred()


func _run() -> void:
	# survive the scene changes
	reparent(get_tree().root)
	get_tree().current_scene = null
	for car in [0, 1]:
		await _way_out(1, car)
	for path in PATHS:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("check_exit: %s (%d failures)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(condition: bool, text: String) -> void:
	if not condition:
		failures += 1
		print("check failed: " + text)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _way_out(level: int, car: int) -> void:
	var tag := "car %d: " % car
	GameState.new_run("Test")
	GameState.run["level"] = level
	GameState.run["car"] = car
	get_tree().change_scene_to_file("res://scenes/office.tscn")
	await _frames(6)
	var office: Node = get_tree().current_scene
	# far from the elevator: the corner of the floor the furthest from where he started
	var start: Vector2 = office.player.pos
	var far := start
	for y in office.map.height:
		for x in office.map.width:
			var cell := Vector2i(x, y)
			if not office.map.is_solid(cell) and office.map.center(cell).distance_to(start) > far.distance_to(start) \
					and not office.map.path_to(office.map.cell_of(start), cell).is_empty():
				far = office.map.center(cell)
	office.player.pos = far
	office.end_day()
	await _frames(2)
	var menu: Node = office.modal.find_children("*", "VBoxContainer", true, false)[0]
	menu.index = 0
	menu.choose()
	await _frames(2)
	check(office.leaving, tag + "the hero does not walk out by himself")
	var walked := 0.0
	var before: Vector2 = office.player.pos
	var camera_before: Vector2 = office.camera
	var shots := 0
	var street: Node = null
	var last_delta := 0.0
	for frame in 1800:
		last_delta = get_process_delta_time()
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now and now.scene_file_path.ends_with("night_street.tscn"):
			street = now
			break
		if is_instance_valid(office) and now == office:
			# no more than his speed allows in this frame (a saved picture makes a frame long)
			# the move measured now was made in the frame before: take the longer of the two
			var allowed := Balance.PLAYER_SPEED * maxf(get_process_delta_time(), last_delta) * 1.6 + 2.0
			walked += before.distance_to(office.player.pos)
			check(before.distance_to(office.player.pos) < allowed, tag + "the hero jumps in the office: %.1f px in %.3f s" % [before.distance_to(office.player.pos), get_process_delta_time()])
			check(camera_before.distance_to(office.camera) < allowed, tag + "the office camera jumps")
			before = office.player.pos
			camera_before = office.camera
		shots = await _shot(shots, frame, "%d_office" % car)
	check(street != null, tag + "the street never came")
	if not street:
		return
	check(walked > 40.0, tag + "the hero did not walk to the elevator (%.0f px)" % walked)
	check(not Effects._fade or not Effects._fade.visible, tag + "the screen fades to dark")
	check(street.arriving, tag + "the street does not carry on the way")
	var camera: float = street.camera
	var seconds := 0.0
	while street.arriving and seconds < 20.0:
		last_delta = get_process_delta_time()
		await get_tree().process_frame
		seconds += get_process_delta_time()
		check(absf(street.camera - camera) < 160.0 * maxf(get_process_delta_time(), last_delta) * 1.6 + 2.0,
			tag + "the street camera jumps")
		camera = street.camera
		shots = await _shot(shots, int(seconds * 30.0), "%d_street" % car)
	check(not street.arriving, tag + "the way never ends")
	check(seconds > 1.0 and seconds < 12.0, tag + "the way on the street takes %.1f s" % seconds)
	if car == 0:
		check(street.pos.distance_to(Map.START) < 1.0, tag + "he does not end at the evening block")
	check(street.view.hero.visible and street.view.drop == 0.0, tag + "the street is not his at the end")
	if car > 0:
		check(street._car and street._car.position.x >= street.CAR_STOP - 1.0, tag + "the car was not driven to the block")
		check(street.camera > 100.0, tag + "the camera did not follow the car")
	print("%sOK, street part %.1f s, ends at %s" % [tag, seconds, street.pos])


## Every few frames a picture into the folder (windowed runs only).
func _shot(count: int, frame: int, name: String) -> int:
	if folder.is_empty() or frame % 8 != 0:
		return count
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s_%03d.png" % [folder, name, count])
	return count + 1
