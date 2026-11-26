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
const Assistant := preload("res://scripts/assistant.gd")
const Lunch := preload("res://scripts/lunch.gd")
const GradeShader := preload("res://scripts/color_grade.gdshader")
const VIEW := Rect2(0, 24, 480, 336)  # part of the window that shows the floor
const OBJECT_PROMPTS := {"shelf": "prompt_shelf", "sort_table": "prompt_sort", "my_desk": "prompt_desk",
	"meeting_table": "prompt_meeting", "elevator": "prompt_exit", "cafeteria": "prompt_lunch", "red_chair": "prompt_chair"}

var level := 0
var map := FloorMap.new()
var player := Player.new()
var people: Array = []
var tasks := TaskManager.new()
var lunch := Lunch.new()
var assistant: Assistant
var hud: Control
var camera := Vector2.ZERO
var modal: Control          # dialog window: the day clock stops
var minigame: Control       # work mini-game: the clock keeps running
var minigame_task: Dictionary = {}
var prompt: Label
var time := 0.0
var elapsed := 0.0          # seconds of the working day
var day_over := false
var fired := false
var chair_announced := false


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
	hud.toast(Texts.t("hud.norm_today", {"n": quota(), "max": Balance.MAX_WARNINGS}))
	lunch.level = level
	lunch.notify.connect(hud.toast)
	if level >= Balance.ASSISTANT_FROM_LEVEL:
		assistant = Assistant.new()
		assistant.create(map.free_neighbours(map.spawn)[0], map)
	Sound.ambience("office")
	_update_camera()


func _add_grade() -> void:
	var grade := ColorRect.new()
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.position = VIEW.position
	grade.size = VIEW.size
	var material_grade := ShaderMaterial.new()
	material_grade.shader = GradeShader
	material_grade.set_shader_parameter("saturation", Art.palettes[level]["saturation"])
	material_grade.set_shader_parameter("brightness", Art.palettes[level]["brightness"])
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
	var lines: Array = []
	if lunch.applies() and GameState.run["watch"]:
		if lunch.eaten:
			lines.append(Texts.t("hud.lunch_done"))
		elif lunch.is_open(clock()):
			lines.append(Texts.t("hud.lunch_now", {"t": clock_string(Balance.LUNCH_END)}))
		elif clock() < Balance.LUNCH_START:
			lines.append(Texts.t("hud.lunch_in", {"n": Balance.LUNCH_START - clock()}))
	if assistant:
		lines.append(Texts.t("hud.assistant_busy" if assistant.is_busy() else "hud.assistant_free"))
	if level == 0:
		lines.append(Texts.t("hud.ledger", {"n": tasks.ledger}))
	if GameState.warnings() > 0:
		lines.append(Texts.t("hud.warnings", {"n": GameState.warnings(), "max": Balance.MAX_WARNINGS}))
	return "\n".join(lines)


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
		var gathering: Array = map.cells_of("cafeteria") if lunch.is_open(clock()) else []
		for employee in people:
			employee.update(delta, map, player.pos, gathering)
		_update_assistant(delta)
		advance_time(delta)
	var target := nearest()
	prompt.text = "" if target.is_empty() or busy() \
		else Texts.t("office.prompt", {"what": target["label"]})
	_update_camera()
	queue_redraw()


func advance_time(delta: float) -> void:
	elapsed += delta
	tasks.update(delta)
	lunch.update(clock())
	if chair_ready() and not chair_announced:
		chair_announced = true
		hud.toast(Texts.t("office.chair_ready"))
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
	lunch.miss()
	var result := tasks.finish_day()
	day_over = true
	prompt.text = ""
	var lines: Array = [Texts.t("summary.done", {"n": result["done"]}),
		Texts.t("summary.late", {"n": result["late"]})]
	if level == 0:
		lines.append(Texts.t("summary.intern_ok") if result["quota_met"] \
			else Texts.t("summary.intern_fail", {"a": result["done"], "b": quota()}))
	elif not result["quota_met"]:
		lines.append(Texts.t("summary.quota_fail", {"a": result["done"], "b": quota()}))
	lines.append(Texts.t("summary.pay", {"n": result["pay"]}))
	lines.append_array(_summary_extra())
	var title := Texts.t("summary.title", {"n": GameState.run["day"]})
	var options: Array = [{"text": Texts.t("summary.go"), "call": _leave_office}]
	if chair_ready():
		options = [{"text": Texts.t("tasks.chair"), "call": func(): GameState.go("ending")}]
	elif not result["quota_met"]:
		fired = GameState.give_warning()
		lines.append(Texts.t("summary.warning", {"n": GameState.warnings(), "max": Balance.MAX_WARNINGS}))
		if fired:
			title = Texts.t("summary.fired_title")
			lines.append(Texts.t("summary.fired"))
			options = [{"text": Texts.t("roulette.again"), "call": _restart},
				{"text": Texts.t("common.to_menu"), "call": func(): GameState.go("menu")}]
	modal = Dialog.open(self, title, "\n".join(lines), options)


## A new run from the very bottom with the same name.
func _restart() -> void:
	GameState.new_run(GameState.run["name"])
	SaveManager.save_run()
	GameState.go("loading")


## The boss has done enough business to take the red chair.
func chair_ready() -> bool:
	return GameState.is_top() and tasks.done >= Balance.BOSS_TASKS


func _summary_extra() -> Array:
	return [Texts.t("summary.lunch_missed", {"n": Balance.LUNCH_MISS_REP})] if lunch.missed else []


func person_position(id: String) -> Vector2:
	for employee in people:
		if employee.info["id"] == id:
			return employee.pos
	return Vector2.ZERO


func _update_assistant(delta: float) -> void:
	if not assistant:
		return
	var finished := assistant.work(delta, map, player.pos, person_position(assistant.target_id))
	if not finished.is_empty() and tasks.active.has(finished):
		finished["with_assistant"] = false
		hud.toast(Texts.t("tasks.assistant_done"))
		tasks.advance(finished)


func give_to_assistant(task: Dictionary) -> void:
	if not assistant or assistant.is_busy():
		return
	var id: String = tasks.step_of(task)["person"]
	assistant.carry(task, id, person_position(id), map)
	hud.toast(Texts.t("tasks.given_assistant"))


## The assistant comes second: anything else within reach wins over him.
func _assistant_dialog() -> void:
	var options: Array = []
	var line := Texts.t("talk.assistant_wait")
	if not assistant.is_busy():
		var carryable := tasks.carryable()
		line = Texts.t("talk.assistant_none" if carryable.is_empty() else "talk.assistant")
		for task in carryable:
			options.append({"text": Texts.t("talk.give", {"title": tasks.title(task)}),
				"call": give_to_assistant.bind(task)})
	options.append({"text": Texts.t("talk.leave")})
	modal = Dialog.open(self, assistant.info["name"], line, options)


func _leave_office() -> void:
	GameState.go("night_street")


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
	if assistant:
		var reach: float = player.pos.distance_to(assistant.pos)
		if reach <= Balance.INTERACT_RADIUS and reach + 200.0 < best_score:
			best_score = reach + 200.0
			best = {"kind": "assistant", "label": Texts.t("office.prompt_talk", {"name": assistant.info["name"]})}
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


func interact(target: Dictionary) -> void:
	if target.is_empty():
		return
	if target["kind"] == "assistant":
		_assistant_dialog()
	elif target["kind"] == "person":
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
		confirm_end_day()
		return
	if object == "red_chair":
		if chair_ready():
			day_over = true
			GameState.go("ending")
		else:
			hud.toast(Texts.t("office.chair_locked"), false)
		return
	if object == "cafeteria":
		_canteen()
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


func _canteen() -> void:
	var title := Texts.t("lunch.title")
	var text := ""
	if not lunch.applies():
		text = Texts.t("lunch.intern")
	elif lunch.eaten:
		text = Texts.t("lunch.eaten")
	elif not lunch.is_open(clock()):
		text = Texts.t("lunch.closed", {"a": clock_string(Balance.LUNCH_START),
			"b": clock_string(Balance.LUNCH_END)}) if GameState.run["watch"] else Texts.t("lunch.closed_nowatch")
	if text != "":
		modal = Dialog.open(self, title, text, [{"text": Texts.t("common.ok")}])
		return
	var good_allowed: bool = GameState.run["watch"] and lunch.punctual(clock())
	var options: Array = [
		{"text": Texts.t("lunch.good", {"n": Balance.LUNCH_GOOD_COST}),
			"enabled": good_allowed and GameState.can_pay(Balance.LUNCH_GOOD_COST), "call": _eat.bind("good")},
		{"text": Texts.t("lunch.cheap", {"n": Balance.LUNCH_CHEAP_COST}),
			"enabled": GameState.can_pay(Balance.LUNCH_CHEAP_COST), "call": _eat.bind("cheap")},
		{"text": Texts.t("lunch.tea"), "call": _eat.bind("tea")},
		{"text": Texts.t("common.back")}]
	modal = Dialog.open(self, title, Texts.t("lunch.open"), options)


func _eat(meal: String) -> void:
	var rep := lunch.eat(meal, clock())
	Sound.play("done")
	hud.toast(Texts.t("lunch.result", {"rep": "%+d" % rep}))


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
		{"text": Texts.t("office.pause_end_day"), "call": confirm_end_day},
		{"text": Texts.t("office.pause_quit"), "call": func(): GameState.go("menu")},
	])


## Today's quota of finished tasks.
func quota() -> int:
	return int(Balance.DAY_QUOTA[level])


## Leaving early (elevator or the Esc menu): warns what it will cost.
func confirm_end_day() -> void:
	var text := Texts.t("office.end_text")
	if tasks.done < quota() and not chair_ready():
		var last: bool = GameState.warnings() + 1 >= Balance.MAX_WARNINGS
		text += "\n" + Texts.t("office.end_fired" if last else "office.end_warning",
			{"a": tasks.done, "b": quota()})
	modal = Dialog.open(self, Texts.t("office.end_title"), text, [
		{"text": Texts.t("office.end_no")},
		{"text": Texts.t("office.end_yes"), "call": end_day}])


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
	if assistant:
		actors.append({"y": assistant.pos.y, "pos": assistant.pos, "look": assistant.look,
			"dir": assistant.dir, "frame": int(assistant.anim * 7.0) % 2})
	actors.sort_custom(func(a, b): return a["y"] < b["y"])
	return actors


## Positions (in floor pixels) the player has to visit now.
func target_points() -> Array:
	var points: Array = []
	if chair_ready():
		points.append(map.center(map.cells_of("red_chair")[0]))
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
