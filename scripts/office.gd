extends Node2D
## One working day on an office floor.

const UI := preload("res://scripts/ui.gd")
const Dialog := preload("res://scripts/dialog.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const Player := preload("res://scripts/player.gd")
const Employee := preload("res://scripts/employee.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Minigame := preload("res://scripts/minigame.gd")
const Talk := preload("res://scripts/talk.gd")
const Hud := preload("res://scripts/hud.gd")
const Markers := preload("res://scripts/markers.gd")
const GradeShader := preload("res://scripts/color_grade.gdshader")
const VIEW := Rect2(0, 24, 480, 336)  # part of the window that shows the floor
const OBJECT_PROMPTS := {"shelf": "prompt_shelf", "sort_table": "prompt_sort", "my_desk": "prompt_desk",
	"meeting_table": "prompt_meeting", "elevator": "prompt_exit"}

var level := 0
var map := FloorMap.new()
var player := Player.new()
var people: Array = []
var tasks := TaskManager.new()
var hud: Control
var camera := Vector2.ZERO
var modal: Control          # dialog window: the day clock stops
var minigame: Control       # work mini-game: the clock keeps running
var minigame_task: Dictionary = {}
var prompt: Label
var time := 0.0
var elapsed := 0.0          # seconds of the working day
var day_over := false


func _ready() -> void:
	level = GameState.level()
	map.load_floor(GameState.position_floor(level))
	player.pos = map.center(map.spawn)
	var present := Staff.alive(level)
	for person in present:
		var employee := Employee.new()
		employee.setup(person, map)
		people.append(employee)
	_add_grade()
	var markers := Markers.new()
	markers.name = "Markers"
	add_child(markers)
	prompt = UI.label(self, "", Vector2(0, 342), Vector2(480, 16), 10, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 4)
	UI.rect(self, Vector2.ZERO, Vector2(640, 24), Color(0.05, 0.05, 0.08))
	UI.rect(self, Vector2(480, 24), Vector2(160, 336), Color(0.07, 0.07, 0.11))
	tasks.setup(level, present)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	tasks.notify.connect(hud.toast)
	Sound.ambience("office")
	_update_camera()


func _add_grade() -> void:
	var grade := ColorRect.new()
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.position = VIEW.position
	grade.size = VIEW.size
	var material_grade := ShaderMaterial.new()
	material_grade.shader = GradeShader
	material_grade.set_shader_parameter("saturation", GameState.positions[level]["saturation"])
	material_grade.set_shader_parameter("brightness", GameState.positions[level]["brightness"])
	grade.material = material_grade
	add_child(grade)


func _alive(node: Variant) -> bool:  # may be a freed object
	return is_instance_valid(node) and not node.is_queued_for_deletion()


func busy() -> bool:
	return day_over or _alive(modal) or _alive(minigame)


# ---------------------------------------------------------------- time

func day_part() -> float:
	return clampf(elapsed / Balance.DAY_SECONDS, 0.0, 1.0)


## Current time in game minutes.
func clock() -> int:
	return int(lerpf(Balance.DAY_START, Balance.DAY_END, day_part()))


static func clock_string(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Exact time is visible only with a watch.
func time_text() -> String:
	if GameState.run["watch"]:
		return clock_string(clock())
	return Texts.t("hud.no_watch")


func status_text() -> String:
	return Texts.t("debug.hint") if OS.is_debug_build() else ""


func _process(delta: float) -> void:
	time += delta
	if day_over:
		queue_redraw()
		return
	if not _alive(modal):
		var input := Vector2.ZERO
		if not _alive(minigame):
			input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		player.update(delta, input, map)
		for employee in people:
			employee.update(delta, map, player.pos)
		advance_time(delta)
	var target := nearest()
	prompt.text = "" if target.is_empty() or busy() else "[E] " + str(target["label"])
	_update_camera()
	queue_redraw()


func advance_time(delta: float) -> void:
	elapsed += delta
	tasks.update(delta)
	# the task behind an open mini-game may have expired
	if _alive(minigame) and not tasks.active.has(minigame_task):
		minigame.close(false)
	if elapsed >= Balance.DAY_SECONDS:
		end_day()


func end_day() -> void:
	if day_over:
		return
	if _alive(minigame):
		minigame.close(false)
	if _alive(modal):
		modal.queue_free()
	var result := tasks.finish_day()
	day_over = true
	prompt.text = ""
	var lines: Array = [Texts.t("summary.done", {"n": result["done"]}),
		Texts.t("summary.late", {"n": result["late"]})]
	if level == 0:
		lines.append(Texts.t("summary.intern_ok") if result["quota_met"] \
			else Texts.t("summary.intern_fail", {"a": result["done"], "b": Balance.INTERN_QUOTA}))
	lines.append(Texts.t("summary.pay", {"n": result["pay"]}))
	lines.append_array(_summary_extra())
	modal = Dialog.open(self, Texts.t("summary.title", {"n": GameState.run["day"]}), "\n".join(lines),
		[{"text": Texts.t("summary.go"), "call": _leave_office}])


func _summary_extra() -> Array:
	return []


func _leave_office() -> void:
	GameState.start_new_day()
	SaveManager.save_run()
	GameState.go("office")


func _update_camera() -> void:
	var limit := (map.pixel_size() - VIEW.size).max(Vector2.ZERO)
	camera = (player.pos - VIEW.size / 2.0).clamp(Vector2.ZERO, limit).round()


# ---------------------------------------------------------------- interaction

func _object_distance(cell: Vector2i) -> float:
	return player.pos.distance_to(map.center(cell))


## The closest thing the action button would use: {"kind", "label", ...} or empty.
## People and objects that a task points at win over everything else.
func nearest() -> Dictionary:
	var best: Dictionary = {}
	var best_score := INF
	for employee in people:
		var distance: float = player.pos.distance_to(employee.pos)
		if distance > Balance.INTERACT_RADIUS:
			continue
		var wanted := not tasks.task_for_person(employee.info["id"]).is_empty()
		var offering := not tasks.offer_from(employee.info["id"]).is_empty()
		var score := distance - (1000.0 if wanted else 500.0 if offering else 0.0)
		if score < best_score:
			best_score = score
			var key := "office.prompt_offer" if offering and not wanted else "office.prompt_talk"
			best = {"kind": "person", "person": employee,
				"label": Texts.t(key, {"name": employee.info["name"]})}
	for cell in map.objects:
		var object: String = map.objects[cell]
		if not OBJECT_PROMPTS.has(object):
			continue
		var distance := _object_distance(cell)
		if distance > Balance.INTERACT_RADIUS:
			continue
		var score := distance - (1000.0 if not tasks.task_for_object(object).is_empty() else 0.0)
		if score < best_score:
			best_score = score
			best = {"kind": "object", "object": object, "label": Texts.t("office." + OBJECT_PROMPTS[object])}
	return best


func _unhandled_input(event: InputEvent) -> void:
	if busy() or not (event is InputEventKey) or event.echo or not event.pressed:
		return
	if event.is_action("pause"):
		_pause_menu()
	elif event.is_action("action"):
		interact(nearest())
	elif OS.is_debug_build():
		_debug_key(event.keycode)


func interact(target: Dictionary) -> void:
	if target.is_empty():
		return
	if target["kind"] == "person":
		var info: Dictionary = target["person"].info
		var task := tasks.task_for_person(info["id"])
		if task.is_empty():
			modal = Talk.open(self, info)
		else:
			tasks.advance(task)
	else:
		use_object(target["object"])


func use_object(object: String) -> void:
	if object == "elevator":
		modal = Dialog.open(self, Texts.t("office.exit_title"), Texts.t("office.exit_text"), [
			{"text": Texts.t("office.exit_no")},
			{"text": Texts.t("office.exit_yes"), "call": end_day}])
		return
	var task := tasks.task_for_object(object)
	if task.is_empty():
		var nothing := {"shelf": "shelf_nothing", "sort_table": "shelf_nothing",
			"my_desk": "desk_nothing", "meeting_table": "meeting_nothing"}
		hud.toast(Texts.t("office." + nothing.get(object, "desk_nothing")), false)
		return
	match tasks.step_of(task).get("game", ""):
		"":
			tasks.advance(task)
		"decision":
			_decide(task)
		var game:
			start_minigame(task, game)


func start_minigame(task: Dictionary, game: String) -> void:
	minigame_task = task
	minigame = Minigame.new()
	add_child(minigame)
	minigame.setup(game)
	minigame.finished.connect(func(success: bool):
		if success:
			tasks.advance(task))


func _decide(task: Dictionary) -> void:
	var subject: Dictionary = tasks.person(task["subject"])
	var options: Array = []
	for choice in Balance.DECISIONS:
		var cost: int = Balance.DECISIONS[choice]["money"]
		options.append({"text": Texts.t("decision." + choice),
			"enabled": cost >= 0 or GameState.run["money"] >= -cost,
			"call": func():
				GameState.decide(task["subject"], choice)
				tasks.advance(task)})
	options.append({"text": Texts.t("common.back")})
	modal = Dialog.open(self, Texts.t("decision.title", {"name": subject.get("name", "")}),
		Texts.t("decision.text"), options)


func _pause_menu() -> void:
	modal = Dialog.open(self, Texts.t("office.pause_title"), "", [
		{"text": Texts.t("office.pause_resume")},
		{"text": Texts.t("office.pause_quit"), "call": func(): GameState.go("menu")},
	])


## Shortcuts for the designer, only in debug builds.
func _debug_key(key: Key) -> void:
	match key:
		KEY_F1:
			if not GameState.is_top():
				GameState.run["rep"] = GameState.threshold(GameState.level() + 1)
		KEY_F2:
			GameState.add_money(500)
		KEY_F3:
			GameState.add_suspicion(30)
		KEY_F4:
			end_day()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var offset := VIEW.position - camera
	draw_set_transform(offset)
	var from := map.cell_of(camera)
	var to := map.cell_of(camera + VIEW.size) + Vector2i(1, 1)
	var visible_y := range(maxi(0, from.y - 1), mini(map.height, to.y + 1))
	var visible_x := range(maxi(0, from.x), mini(map.width, to.x))
	for y in visible_y:
		for x in visible_x:
			var cell := Vector2i(x, y)
			Art.draw_tile(self, map.grounds[cell], Vector2(cell * 32), level, (x * 7 + y * 3) % 8)
	var actors := _actors()
	var next_actor := 0
	for y in visible_y:
		for x in visible_x:
			var cell := Vector2i(x, y)
			if map.objects.has(cell):
				Art.draw_tile(self, map.objects[cell], Vector2(cell * 32), level, (x * 5 + y) % 8)
		# characters standing in this row are drawn over it and under the next one
		while next_actor < actors.size() and actors[next_actor]["y"] < (y + 1) * 32:
			var actor: Dictionary = actors[next_actor]
			Art.draw_character(self, actor["pos"] - Vector2(16, 22), actor["look"], actor["dir"], actor["frame"])
			next_actor += 1
	draw_set_transform(Vector2.ZERO)
	# markers are drawn after the world so the grey filter does not hide them
	$Markers.queue_redraw()


func _actors() -> Array:
	var actors: Array = [{"y": player.pos.y, "pos": player.pos, "look": Art.hero_look(),
		"dir": player.dir, "frame": player.frame()}]
	for employee in people:
		var sit: Vector2 = Vector2.ZERO if employee.walker else Vector2(0, 6)
		var bob: Vector2 = Vector2.ZERO if employee.walker else Vector2(0, employee.frame())
		actors.append({"y": employee.pos.y, "pos": employee.pos + sit + bob, "look": employee.look,
			"dir": employee.dir, "frame": employee.frame() if employee.walker else 0})
	actors.sort_custom(func(a, b): return a["y"] < b["y"])
	return actors


## Positions (in floor pixels) the player has to visit now.
func target_points() -> Array:
	var points: Array = []
	for task in tasks.active:
		if task.get("with_assistant", false):
			continue
		var step := tasks.step_of(task)
		if step.has("person"):
			for employee in people:
				if employee.info["id"] == step["person"]:
					points.append(employee.pos)
		else:
			var cells := map.cells_of(step["object"])
			if not cells.is_empty():
				cells.sort_custom(func(a, b): return _object_distance(a) < _object_distance(b))
				points.append(map.center(cells[0]))
	return points
