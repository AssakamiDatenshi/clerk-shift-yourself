extends Node2D
## One working day on an office floor.

const Tutorial := preload("res://scripts/tutorial.gd")
const UI := preload("res://scripts/ui.gd")
const Dialog := preload("res://scripts/dialog.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const Player := preload("res://scripts/player.gd")
const Employee := preload("res://scripts/employee.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Minigame := preload("res://scripts/minigame.gd")
const Talk := preload("res://scripts/talk.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const HelpWindow := preload("res://scripts/help_window.gd")
const Catalog := preload("res://scripts/catalog.gd")
const Hud := preload("res://scripts/hud.gd")
const Markers := preload("res://scripts/markers.gd")
const OfficeView := preload("res://scripts/office_view.gd")
const Assistant := preload("res://scripts/assistant.gd")
const AssistantPanel := preload("res://scripts/assistant_panel.gd")
const Lunch := preload("res://scripts/lunch.gd")
const OfficeLife := preload("res://scripts/office_life.gd")
const GradeShader := preload("res://scripts/color_grade.gdshader")
const Layout := preload("res://scripts/layout.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Thieves := preload("res://scripts/thieves.gd")
const Canteen := preload("res://scripts/canteen.gd")
const LunchQueue := preload("res://scripts/lunch_queue.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const DayEvents := preload("res://scripts/day_events.gd")
const Snack := preload("res://scripts/snack.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const CabinetOffice := preload("res://scripts/cabinet_office.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const Mask := preload("res://scripts/mask.gd")
const SharkBadge := preload("res://scripts/shark_badge.gd")
const VIEW := Layout.VIEW  # part of the window that shows the floor
const OBJECT_PROMPTS := {"shelf": "prompt_shelf", "sort_table": "prompt_sort", "my_desk": "prompt_desk",
	"meeting_table": "prompt_meeting", "elevator": "prompt_exit", "cafeteria": "prompt_lunch", "red_chair": "prompt_chair",
	"copier": "prompt_copier", "phone": "prompt_phone", "printer": "prompt_printer", "coffee": "prompt_coffee",
	"stamp_desk": "prompt_stamp", "cabinet_door": "prompt_desk", "cooler": "prompt_snack"}
# things that only matter with a task: without one a colleague nearby comes first
const WORK_OBJECTS := ["shelf", "sort_table", "my_desk", "meeting_table", "copier", "phone", "printer", "coffee",
	"stamp_desk", "cooler"]
const IDLE_OBJECT_PENALTY := 40.0
const SNACK_OBJECTS := ["cooler", "coffee"]   # something to eat when no task waits there
const RING_EVERY := 2.5   # seconds between the rings of a call nobody answers
# the Shark's entrance and stride (feel, not balance)
const SHARK_KICK_PIXELS := 3.0    # one short push of the camera
const SHARK_KICK_SECONDS := 0.16
const SHARK_ZOOM := 0.06          # the floor grows by this share for a moment
const SHARK_ZOOM_SECONDS := 0.4
const SHARK_STEP_SECONDS := 0.21  # sharp steps of the Shark

var level := 0
var map := FloorMap.new()
var player := Player.new()
var people: Array = []
var tasks := TaskManager.new()
var lunch := Lunch.new()
var life := OfficeLife.new()
var thieves := Thieves.new()
var lunch_queue := LunchQueue.new()
var cabinet := CabinetOffice.new()  # the hero's own office: its door, menu and assistant
var coffee_spots: Array = []
var assistant: Assistant
var hud: Control
var view: OfficeView          # the floor itself
var ui := CanvasLayer.new()   # panels and windows, above the floor and its effects
var tutorial: Control         # tutorial.gd: steps for a new player
var markers: Node2D
var grade: ColorRect
var camera := Vector2.ZERO
var zoom := float(Layout.ZOOM)   # floor pixels per screen pixel; grows a little as the Shark comes
var _zoom_kick := 0.0
var world := 1.0   # how fast everything but the hero goes (the Shark's slow motion)
var _step_left := 0.0
var modal: Control          # dialog window: the day clock stops
var minigame: Control       # work mini-game: the clock keeps running
var minigame_task: Dictionary = {}
var _ring := 0.0
var leaving := false        # the day is over and the hero walks to the elevator by himself
var _exit_path := PackedVector2Array()
var _exit_time := 0.0
const EXIT_FADE := 0.6      # the panels of the office fade out over this many seconds
const EXIT_WAIT := 0.25     # he stands in the elevator this long before the camera goes down
var prompt: Label
var time := 0.0
var elapsed := 0.0          # seconds of the working day
var day_over := false
var fired := false
var chair_announced := false


func _ready() -> void:
	Mask.reset()
	level = GameState.level()
	map.load_floor(GameState.position_floor(level))
	player.pos = map.center(map.spawn)
	cabinet.office = self
	coffee_spots = cabinet.outside(map.cells_of("coffee") + map.cells_of("cooler"))
	var present := Staff.alive(level)
	for person in present:
		var employee := Employee.new()
		employee.setup(person, map)
		people.append(employee)
	_add_grade()
	Art.frames(Art.hero_look({"shark": true}))   # built now, not on the first press of Shift
	ui.layer = 2
	add_child(ui)
	markers = Markers.new()
	markers.office = self
	ui.add_child(markers)
	ui.add_child(SharkBadge.new())
	prompt = UI.label(ui, "", Vector2(0, 342), Vector2(480, 16), 10, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(prompt)
	tasks.setup(level, present)
	hud = Hud.new()
	ui.add_child(hud)
	hud.setup(self)
	tasks.notify.connect(hud.toast)
	hud.toast(Texts.t("hud.norm_today", {"n": quota(), "max": Balance.MAX_WARNINGS}))
	lunch.level = level
	lunch.notify.connect(hud.toast)
	if Cabinet.assistant_works(level):   # only a hired and paid one
		assistant = Assistant.new()
		assistant.create(map.free_neighbours(map.spawn)[0], map, level)
	Sound.ambience("office")
	thieves.setup(self)
	lunch_queue.setup(self)
	_update_camera()
	view = OfficeView.new()
	add_child(view)
	move_child(view, 0)
	view.setup(self)
	cabinet.setup(self)   # an unpaid office: its door is shut
	tutorial = Tutorial.new()
	ui.add_child(tutorial)
	tutorial.setup(self, true)


func _add_grade() -> void:
	grade = ColorRect.new()
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.position = VIEW.position
	grade.size = VIEW.size
	var material_grade := ShaderMaterial.new()
	material_grade.shader = GradeShader
	material_grade.set_shader_parameter("saturation", Art.palettes[level]["saturation"])
	material_grade.set_shader_parameter("brightness", Art.palettes[level]["brightness"])
	grade.material = material_grade
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	layer.add_child(grade)
	Effects.changed.connect(_apply_effects)
	_apply_effects()


func _apply_effects() -> void:
	_shade_grade()


## The colours of the floor, and over them the Shark: the world brighter and a neon edge.
func _shade_grade() -> void:
	var colours := Effects.on("color_grade")
	var shark := Mask.shown if Effects.on("shark_tint") else 0.0
	grade.visible = colours or shark > 0.0
	var material_grade: ShaderMaterial = grade.material
	material_grade.set_shader_parameter("saturation", Art.palettes[level]["saturation"] if colours else 1.0)
	material_grade.set_shader_parameter("brightness", Art.palettes[level]["brightness"] if colours else 1.0)
	material_grade.set_shader_parameter("shark", shark)
	material_grade.set_shader_parameter("bright", 1.0 if Effects.shark_bright() else 0.0)


func _exit_tree() -> void:
	Mask.reset()
	Sound.shark_mode(false)


## What the mask did this frame, heard and seen (scripts/mask.gd update()).
func _mask_event(event: String) -> void:
	match event:
		"kick":
			Sound.play("shark")
			Effects.shake(SHARK_KICK_PIXELS, SHARK_KICK_SECONDS)
			if Effects.on("shake"):
				_zoom_kick = 1.0
			view.trail.shockwave()
		"on":
			Sound.play("shark")
		"off":
			Sound.play("shark_off")
		"starved":
			Sound.play("shark_off")
			Sound.play("stomach")
		"denied":
			Sound.play("shark_denied")
			Sound.play("stomach")
		"ready":
			Sound.play("shark_ready")


## Everything of the mask that follows its eased level: colours, zoom, the loops, the steps.
func _shade_mask(delta: float) -> void:
	_shade_grade()
	Sound.shark_mode(Mask.on)
	_zoom_kick = move_toward(_zoom_kick, 0.0, delta / SHARK_ZOOM_SECONDS)
	# out fast, back slowly: a short punch towards the hero
	var punch := sin(PI * pow(1.0 - _zoom_kick, 0.6)) if _zoom_kick > 0.0 else 0.0
	zoom = Layout.ZOOM * (1.0 + SHARK_ZOOM * punch)
	if Mask.on and player.anim > 0.0:
		_step_left -= delta
		if _step_left <= 0.0:
			_step_left = SHARK_STEP_SECONDS
			Sound.play("shark_step")
	else:
		_step_left = 0.0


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
	if Wardrobe.has_watch():
		return clock_string(clock())
	return Texts.t("hud.no_watch")


func status_text() -> String:
	var lines: Array = []
	if Mask.on:
		lines.append(Texts.t("hud.shark_on", {"n": roundi((Balance.SHARK_REP - 1.0) * 100.0)}))
	elif Mask.hungry and not day_over:
		lines.append(Texts.t("hud.shark_hungry"))
	elif not day_over:
		lines.append(Texts.t("hud.shark_off"))
	if not DayEvents.status_line().is_empty():
		lines.append(DayEvents.status_line())
	if lunch.applies() and Wardrobe.has_watch():
		if lunch.eaten:
			lines.append(Texts.t("hud.lunch_done"))
		elif lunch.is_open(clock()):
			lines.append(Texts.t("hud.lunch_now", {"t": clock_string(Balance.LUNCH_END)}))
		elif clock() < Balance.LUNCH_START:
			lines.append(Texts.t("hud.lunch_in", {"n": Balance.LUNCH_START - clock()}))
	if assistant:
		lines.append(Texts.t("assistant.hud", {"k": assistant.queue.size(), "n": assistant.capacity()}))
	if level == 0:
		lines.append(Texts.t("hud.ledger", {"n": tasks.ledger}))
	if GameState.warnings() > 0:
		lines.append(Texts.t("hud.warnings", {"n": GameState.warnings(), "max": Balance.MAX_WARNINGS}))
	if not cabinet.status().is_empty():
		lines.append(cabinet.status())
	return "\n".join(lines)


func _process(delta: float) -> void:
	time += delta
	if leaving or day_over:
		if Mask.stop():
			_mask_event("off")
		Mask.update(delta, false)
		_shade_mask(delta)
	if leaving:
		_walk_out(delta)
		return
	if day_over:
		return
	_mask_event(Mask.update(delta, not _alive(modal)))
	_shade_mask(delta)
	if _alive(modal):
		player.anim = 0.0  # the hero stands while a window is open
	else:
		var input := Vector2.ZERO
		if not _alive(minigame):
			input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not lunch_queue.has_hero():  # in the queue he is walked along it
			player.update(delta * DayEffects.speed_mult() * Mask.speed_mult(), input, map)
		# the Shark: everything but the hero sinks into slow motion, his stomach does not
		world = Mask.world_scale()
		var slow := delta * world
		for employee in people:
			if not thieves.controls(employee) and not lunch_queue.controls(employee):
				employee.update(slow, map, player.pos, [], coffee_spots)
		life.update(slow, people.filter(func(employee): return not lunch_queue.controls(employee)))
		lunch_queue.update(slow)
		_update_assistant(slow)
		advance_time(slow * DayEffects.time_mult(), delta * DayEffects.time_mult() * Mask.hunger_mult())
	var target := nearest()
	prompt.text = "" if busy() else lunch_queue.status() if target.is_empty() \
		else Texts.t("office.prompt", {"what": target["label"]})
	_update_camera()
	view.update(delta)
	markers.queue_redraw()


## hunger: the time that empties the stomach, if not the same (the Shark's world is slow, he is not).
func advance_time(delta: float, hunger: float = -1.0) -> void:
	elapsed += delta
	DayEffects.drain((delta if hunger < 0.0 else hunger) / Balance.DAY_SECONDS, level)
	tasks.update(delta)
	thieves.update(delta)
	lunch.update(clock())
	if chair_ready() and not chair_announced:
		chair_announced = true
		hud.toast(Texts.t("office.chair_ready"))
	# the task behind an open mini-game may have expired or been stolen
	if _alive(minigame) and not minigame.task.get("lunch", false) and not tasks.active.has(minigame_task):
		minigame.close(false)
	_ring -= delta
	if _ring <= 0.0 and tasks.ringing() and not _alive(minigame):
		_ring = RING_EVERY
		Sound.play("phone")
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
	Sound.play("day_end")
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
		var penalty := GameState.last_penalty
		lines.append(Texts.t("summary.warning", {"max": Balance.MAX_WARNINGS,
			"n": GameState.warnings() if penalty == "warning" else Balance.MAX_WARNINGS}))
		if penalty == "demoted" or penalty == "reset":
			title = Texts.t("summary.%s_title" % penalty)
			lines.append(Texts.t("summary." + penalty, {"position": GameState.position_name(),
				"rep": GameState.run["rep"]}))
		if fired:
			title = Texts.t("summary.fired_title")
			lines.append(Texts.t("summary.fired"))
			options = [{"text": Texts.t("roulette.again"), "call": _restart},
				{"text": Texts.t("common.to_menu"), "call": func(): GameState.go("menu")}]
	modal = Dialog.open(self, title, "\n".join(lines), options)


## A new run from the very bottom with the same name.
func _restart() -> void:
	GameState.new_run(GameState.run["name"], Difficulty.current())
	SaveManager.save_run()
	GameState.go("loading")


## The boss has done enough business to take the red chair.
func chair_ready() -> bool:
	# the level of this floor, not of the run: the chair only exists up here
	return level >= GameState.positions.size() - 1 and tasks.done >= Balance.BOSS_TASKS \
		and not map.cells_of("red_chair").is_empty()


func _summary_extra() -> Array:
	return [Texts.t("summary.lunch_missed", {"n": lunch.lost})] if lunch.missed else []


func person_position(id: String) -> Vector2:
	for employee in people:
		if employee.info["id"] == id:
			return employee.pos
	return Vector2.ZERO


func _update_assistant(delta: float) -> void:
	if assistant:
		assistant.work(delta, self)


## Hands an assignment (the hero's own, or an offer still waiting) to the assistant.
func give_to_assistant(task: Dictionary) -> bool:
	if not assistant or assistant.is_full() or not task["type"] in Balance.ASSISTANT_TYPES:
		return false
	var from := "hero" if tasks.active.has(task) else str(task["giver"])
	if from != "hero" and not tasks.offers.has(task):
		return false
	tasks.delegate(task)
	assistant.accept(task, from)
	Sound.play("paper")
	hud.toast(Texts.t("assistant.given"))
	return true


## The hero takes an assignment back, if his own hands are not full.
func take_from_assistant(task: Dictionary) -> bool:
	if not assistant or not assistant.queue.has(task) or tasks.hero_count() >= Balance.MAX_ACTIVE:
		hud.toast(Texts.t("tasks.too_many"), false)
		return false
	assistant.give_back(task)
	tasks.hold(task)
	return true


## The window of delegation; also what talking to the assistant opens.
func _assistant_dialog() -> void:
	modal = AssistantPanel.open(self)


## Where somebody goes to use a thing of the floor: its nearest cell within reach.
func object_point(object: String, from: Vector2) -> Vector2:
	var best := from
	var distance := INF
	for cell in map.cells_of(object):
		if not cabinet.hidden(cell) and from.distance_to(map.center(cell)) < distance:
			best = map.center(cell)
			distance = from.distance_to(best)
	return best


## After the summary the hero goes to the elevator by himself, the camera with him, while the
## panels fade; the street then carries on the same picture (scripts/night_street.gd).
func _leave_office() -> void:
	leaving = true
	_exit_time = 0.0
	_exit_path = _route_out()
	prompt.text = ""
	for part: CanvasItem in [hud, prompt, markers]:
		if is_instance_valid(part):
			part.create_tween().tween_property(part, "modulate:a", 0.0, EXIT_FADE)


## From where he stands to the place before the elevator, then into its doorway.
func _route_out() -> PackedVector2Array:
	var from := map.cell_of(player.pos)
	var before: Vector2i = map.spawn
	map.astar.set_point_solid(from, false)
	var points := map.astar.get_point_path(from, before)
	map.astar.set_point_solid(from, map.is_solid(from))
	if points.is_empty():
		points.append(map.center(before))
	var doors := map.cells_of("elevator")
	if not doors.is_empty():
		var door: Vector2i = doors[0]
		# into the doorway: half a cell towards the elevator from the place before it
		points.append(map.center(before).lerp(map.center(door), 0.5))
	return points


func _walk_out(delta: float) -> void:
	_exit_time += delta
	var left := Balance.PLAYER_SPEED * delta
	while left > 0.0 and not _exit_path.is_empty():
		var offset := _exit_path[0] - player.pos
		if offset.length() <= left:
			player.pos = _exit_path[0]
			left -= offset.length()
			_exit_path.remove_at(0)
		else:
			player.pos += offset.normalized() * left
			left = 0.0
		if offset.length() > 0.5:
			player.dir = (Art.DIR_RIGHT if offset.x > 0 else Art.DIR_LEFT) if absf(offset.x) > absf(offset.y) \
				else (Art.DIR_DOWN if offset.y > 0 else Art.DIR_UP)
	player.anim = player.anim + delta if not _exit_path.is_empty() else 0.0
	for employee in people:
		if not thieves.controls(employee) and not lunch_queue.controls(employee):
			employee.update(delta, map, player.pos, [], coffee_spots)
	_update_camera()
	view.update(delta)
	if _exit_path.is_empty():
		player.dir = Art.DIR_UP
		if _exit_time >= EXIT_FADE + EXIT_WAIT and not GameState.leaving:
			# the last picture of the office goes on, the street comes up under it
			var shot: Image = null
			if DisplayServer.get_name() != "headless":
				shot = get_viewport().get_texture().get_image()
			GameState.handover = {"from_office": true, "picture": shot}
			GameState.go("night_street", false)


func _update_camera() -> void:
	var seen := VIEW.size / Layout.ZOOM
	var limit := (map.pixel_size() - seen).max(Vector2.ZERO)
	# snapped to whole pixels of the screen
	camera = ((player.pos - seen / 2.0).clamp(Vector2.ZERO, limit) * Layout.ZOOM).round() / Layout.ZOOM


## Where a point of the floor (in floor pixels) is on the screen.
## During the short zoom of the Shark's entrance the floor grows round the hero.
func to_screen(point: Vector2) -> Vector2:
	var anchor := VIEW.position + (player.pos - camera) * Layout.ZOOM
	return anchor + (point - player.pos) * zoom


# ---------------------------------------------------------------- interaction

func _object_distance(cell: Vector2i) -> float:
	return player.pos.distance_to(map.center(cell))


## The closest thing the action button would use: {"kind", "label", ...} or empty.
## People and objects that a task points at win over everything else; during lunch the
## canteen comes next: colleagues crowd round it and would otherwise take every press.
func nearest() -> Dictionary:
	if lunch_queue.has_hero():
		return lunch_queue.nearest()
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
		if not OBJECT_PROMPTS.has(object) or cabinet.hidden(cell):
			continue
		var distance := _object_distance(cell)
		if distance > Balance.INTERACT_RADIUS:
			continue
		var score := distance
		if object == "cabinet_door":
			score -= 4.0   # standing at it: it wins a tie with the furniture beside the doorway
		if tasks.object_wanted(object):
			score -= 1000.0
		elif object in WORK_OBJECTS:
			score += IDLE_OBJECT_PENALTY
		if object == "cafeteria" and lunch.is_open(clock()) and not lunch.eaten:
			score = distance - 700.0
		if score < best_score:
			best_score = score
			best = {"kind": "object", "object": object, "label": Texts.t("office." + OBJECT_PROMPTS[object])}
			if object in SNACK_OBJECTS and not tasks.object_wanted(object):
				best["label"] = Texts.t("office.prompt_snack")
			if object == "cabinet_door" or object == "my_desk" and not tasks.object_wanted(object):
				best["label"] = Texts.t("cabinet.prompt")
			if object == "cafeteria" and lunch_queue.can_join():
				best["label"] = Texts.t("lunch.queue_prompt")
	var tail := lunch_queue.tail_target()  # the end of a long queue is as good as the counter
	if not tail.is_empty() and tail["score"] < best_score:
		best_score = tail["score"]
		best = tail
	var thief := thieves.nearest(player.pos)
	if not thief.is_empty() and thief["score"] < best_score:
		best = thief
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not day_over and lunch_queue.take_escape(event):
		return
	if busy() or not (event is InputEventKey) or event.echo or not event.pressed:
		return
	if event.is_action("pause"):
		_pause_menu()
	elif event.is_action("assistant") and assistant:
		_assistant_dialog()
	elif event.is_action("action"):
		interact(nearest())


func interact(target: Dictionary) -> void:
	if target.is_empty():
		return
	if target["kind"] == "thief":
		thieves.stop(target)
	elif target["kind"] == "assistant":
		_assistant_dialog()
	elif target["kind"] == "queue":
		_canteen()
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
	if task.is_empty() and object in SNACK_OBJECTS:
		modal = Snack.open(self)   # no work waiting there: a bite and a drink
		return
	if task.is_empty() and object in ["my_desk", "cabinet_door"]:
		cabinet.open_menu()   # no work waiting: the office itself (or the rent at its door)
		return
	if task.is_empty():
		var nothing := {"my_desk": "desk_nothing", "meeting_table": "meeting_nothing"}
		hud.toast(Texts.t("office." + nothing.get(object, object + "_nothing")), false)
		return
	match tasks.step_of(task).get("game", ""):
		"":
			tasks.advance(task)
		"decision":
			_decide(task)
		var game:
			start_minigame(task, game)


## At lunch time the action key puts the hero in the queue; otherwise the counter says why not.
func _canteen() -> void:
	if lunch_queue.can_join():
		lunch_queue.join()
	elif not lunch_queue.has_hero():
		modal = Canteen.open(self)


func start_minigame(task: Dictionary, game: String) -> void:
	minigame_task = task
	var window := Minigame.new()
	minigame = window
	ui.add_child(window)
	window.setup(game, task)
	window.finished.connect(func(success: bool):
		if success:
			tasks.advance(task, window.quality())
		else:
			tasks.hold(task))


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
		{"text": Texts.t("menu.help"), "call": func(): HelpWindow.open(self, _pause_menu)},
		{"text": Texts.t("tutorial.menu"), "call": Tutorial.start},
		{"text": Texts.t("catalog.open"), "call": func(): Catalog.open(self, "cars", _pause_menu)},
		{"text": Texts.t("menu.settings"), "call": func(): SettingsMenu.open(self, _pause_menu)},
		{"text": Texts.t("office.pause_quit"), "call": func(): GameState.go("menu")},
	])


## Today's quota of finished tasks.
func quota() -> int:
	return Difficulty.quota(level)


## Leaving early (elevator or the Esc menu): warns what it will cost.
func confirm_end_day() -> void:
	var text := Texts.t("office.end_text")
	var counted: int = tasks.done
	if counted < quota() and not chair_ready():
		var last: bool = GameState.warnings() + 1 >= Balance.MAX_WARNINGS
		var key := "office.end_warning"
		if last:   # the last warning: a demotion, now and then a dismissal
			key = "office.end_last" if level > 0 else "office.end_last_intern"
		text += "\n" + Texts.t(key, {"a": counted, "b": quota(),
			"p": roundi(Balance.WARNING_FIRE_CHANCE * 100.0)})
	modal = Dialog.open(self, Texts.t("office.end_title"), text, [
		{"text": Texts.t("office.end_no")},
		{"text": Texts.t("office.end_yes"), "call": end_day}])


# ---------------------------------------------------------------- markers

## Positions (in floor pixels) the player has to visit now.
func target_points() -> Array:
	var points: Array = []
	if chair_ready():
		points.append(map.center(map.cells_of("red_chair")[0]))
	for task in tasks.active:
		if task.get("with_assistant", false):
			continue
		var step := tasks.step_of(task)
		if tasks.copier_phase(task) == "wait":
			continue  # nothing to do there until the copies are ready
		if step.has("person"):
			for employee in people:
				if employee.info["id"] == step["person"]:
					points.append(employee.pos)
		else:
			var cells := map.cells_of(step["object"]).filter(func(cell): return not cabinet.hidden(cell))
			if not cells.is_empty():
				cells.sort_custom(func(a, b): return _object_distance(a) < _object_distance(b))
				points.append(map.center(cells[0]))
	return points


## Is the hero busy with a work mini-game (shown by the working animation)?
func working() -> bool:
	return _alive(minigame) and not minigame.task.get("lunch", false)  # the counter is no desk work
