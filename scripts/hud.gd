extends Control
## The scales: reputation (with progress to the next position), money, working day,
## suspicion; the list of assignments on the right and short messages. With the
## "ui_animations" effect the bars glide, changes float up as numbers, gains flash and
## shortage of time blinks. Also owns the reactions to events and the hints for a new player.

const UI := preload("res://scripts/ui.gd")
const Feedback := preload("res://scripts/feedback.gd")
const Hints := preload("res://scripts/feedback_hints.gd")
const DAY_WARNING := 0.2    # share of the day left when the clock starts blinking
const TASK_WARNING := 0.35  # share of a deadline left when a task bar turns red and blinks
const ROW_TOP := 78         # first line of the task list, the lines below it every ROW_STEP
const ROW_STEP := 44
const TOAST_Y := 44.0       # messages stand below the floating numbers
const ROW_LIGHT := 0.7      # seconds a task line stays lit after a change
const MONEY := Color("7dff9a")
const GOLD := Color("ffe45c")
const REP_POS := Vector2(160, 0)
const MONEY_POS := Vector2(344, 4)
const QUOTA_POS := Vector2(486, 42)

var office: Node
var rep_label: Label
var next_label: Label
var money_label: Label
var time_label: Label
var suspicion_label: Label
var quota_label: Label
var status_label: Label
var task_rows: Array = []
var toast_label: Label
var toast_time := 0.0
var time := 0.0
var shown := {}             # values as drawn, gliding towards the real ones
var flash := {}             # name -> seconds left of the highlight after a change
var feedback: Control       # frames, shakes, sparks and floating numbers
var hints: Control          # what to do next
var _last := {}
var _row_light := {}        # line number -> [seconds left, colour, is it a new task]
var _tasks_seen: Array = [] # [task, step] a frame ago
var _quota_hop := 0.0
var _done_seen := 0


func setup(owner_office: Node) -> void:
	office = owner_office
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.rect(self, Vector2.ZERO, Vector2(640, 24), Color(0.05, 0.05, 0.08))
	UI.rect(self, Vector2(480, 24), Vector2(160, 336), Color(0.07, 0.07, 0.11))
	UI.label(self, "%s — %s" % [GameState.run["name"], GameState.position_name()],
		Vector2(6, 0), Vector2(0, 0), 10, UI.ACCENT)
	UI.label(self, Texts.t("hud.day", {"n": GameState.run["day"]}), Vector2(6, 11), Vector2(0, 0), 9, UI.DIM)
	rep_label = UI.label(self, "", REP_POS, Vector2(0, 0), 10)
	next_label = UI.label(self, "", Vector2(160, 11), Vector2(0, 0), 8, UI.DIM)
	money_label = UI.label(self, "", MONEY_POS, Vector2(0, 0), 12, MONEY)
	time_label = UI.label(self, "", Vector2(412, 0), Vector2(0, 0), 9)
	suspicion_label = UI.label(self, Texts.t("hud.suspicion"), Vector2(548, 0), Vector2(0, 0), 9, Color("ff8a8a"))
	UI.label(self, Texts.t("floors." + GameState.position_id()), Vector2(486, 28), Vector2(150, 14), 9, UI.DIM)
	quota_label = UI.label(self, "", QUOTA_POS, Vector2(150, 14), 9, MONEY)
	UI.label(self, Texts.t("hud.tasks"), Vector2(486, 62), Vector2(150, 14), 10, UI.ACCENT)
	for i in Balance.MAX_ACTIVE:
		var row := UI.label(self, "", Vector2(486, ROW_TOP + i * ROW_STEP), Vector2(150, 36), 9)
		row.max_lines_visible = 3
		task_rows.append(row)
	status_label = UI.label(self, "", Vector2(486, 296), Vector2(150, 62), 8, UI.DIM)
	toast_label = UI.label(self, "", Vector2(10, TOAST_Y), Vector2(460, 20), 11, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(toast_label)
	hints = Hints.new()
	add_child(hints)
	hints.setup(office)
	feedback = Feedback.new()
	add_child(feedback)
	feedback.setup(office)
	shown = _real()


func toast(text: String, good: bool = true) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", Color("9dffb0") if good else Color("ff9d9d"))
	toast_time = 3.0


func _real() -> Dictionary:
	return {"rep": float(GameState.run["rep"]), "money": float(GameState.run["money"]),
		"progress": GameState.progress(), "day": 1.0 - office.day_part(),
		"suspicion": float(GameState.run["suspicion"]) / Balance.SUSPICION_MAX}


func _blink() -> bool:
	return Effects.on("ui_animations") and int(time * 5.0) % 2 == 0


func _process(delta: float) -> void:
	time += delta
	toast_time -= delta
	toast_label.visible = toast_time > 0.0
	# the message drops in from above
	toast_label.position.y = TOAST_Y - (clampf((toast_time - 2.8) * 5.0, 0.0, 1.0) * 6.0
		if Effects.on("ui_animations") else 0.0)
	var real := _real()
	var glide := 1.0 - exp(-delta * 7.0)
	for key in real:
		if not Effects.on("ui_animations"):
			shown[key] = real[key]
		else:
			shown[key] = lerpf(shown[key], real[key], glide)
			if absf(shown[key] - real[key]) < (0.5 if key in ["rep", "money"] else 0.002):
				shown[key] = real[key]
	for key in ["rep", "money", "suspicion"]:
		if _last.has(key) and _last[key] != real[key]:
			flash[key] = [0.8, real[key] > _last[key]]
			_float_change(key, real[key] - _last[key])
		_last[key] = real[key]
		if flash.has(key):
			flash[key][0] -= delta
	_tint(rep_label, "rep", UI.TEXT)
	_tint(money_label, "money", MONEY)
	_tint(suspicion_label, "suspicion", Color("ff8a8a"))
	rep_label.position = REP_POS + _hop("rep")
	money_label.position = MONEY_POS + _hop("money")
	var tasks = office.tasks
	rep_label.text = Texts.t("hud.rep", {"n": roundi(shown["rep"])})
	var ready := false
	if GameState.is_top():
		next_label.text = Texts.t("hud.top")
	elif GameState.can_promote():
		ready = true
		next_label.text = Texts.t("hud.promotion_ready")
	else:
		next_label.text = Texts.t("hud.to_next", {"s": GameState.position_name(GameState.level() + 1),
			"left": GameState.threshold(GameState.level() + 1) - int(GameState.run["rep"])})
	next_label.add_theme_color_override("font_color", (UI.TEXT if _blink() else GOLD) if ready else UI.DIM)
	money_label.text = Texts.t("hud.money", {"n": roundi(shown["money"])})
	time_label.text = office.time_text()
	var late: bool = real["day"] < DAY_WARNING and _blink()
	time_label.add_theme_color_override("font_color", Color("ff6b6b") if late else UI.TEXT)
	quota_label.text = Texts.t("hud.quota", {"a": tasks.done, "b": office.quota()})
	if tasks.done > _done_seen:
		_quota_hop = 0.5
	_done_seen = tasks.done
	_quota_hop = maxf(0.0, _quota_hop - delta)
	var animated := Effects.on("ui_animations")
	quota_label.position = QUOTA_POS + (Vector2(0, -roundf(absf(sin(_quota_hop * TAU * 2.0)) * 3.0))
		if animated else Vector2.ZERO)
	quota_label.add_theme_color_override("font_color", GOLD if tasks.done >= office.quota() \
		else Color.WHITE if animated and _quota_hop > 0.0 else MONEY)
	_light_rows(delta, tasks.active)
	for i in task_rows.size():
		var row: Label = task_rows[i]
		row.text = ""
		var color := UI.TEXT
		var slide := 0.0
		if i < tasks.active.size():
			var task: Dictionary = tasks.active[i]
			row.text = "%d. %s" % [i + 1, tasks.title(task)]
			if task["time_left"] / task["time"] <= TASK_WARNING and not task.get("with_assistant", false):
				color = Color("ffb0a0")
			if animated and _row_light.has(i) and _row_light[i][2]:
				slide = roundf(14.0 * pow(_row_light[i][0] / ROW_LIGHT, 3.0))
		elif i == 0:
			row.text = Texts.t("hud.no_tasks")
		row.position.x = 486.0 + slide
		row.add_theme_color_override("font_color", color)
	status_label.text = office.status_text()
	queue_redraw()


## "+9" under the reputation, "+$12" under the money, "+15" next to the suspicion bar.
func _float_change(key: String, change: float) -> void:
	var up := change > 0.0
	var sign_text := "+" if up else "-"
	match key:
		"rep":
			feedback.float_number("%+d" % roundi(change), Vector2(196, 27), GOLD if up else Color("ff6b6b"))
		"money":
			feedback.float_number(sign_text + Texts.t("hud.money", {"n": absi(roundi(change))}),
				Vector2(348, 27), MONEY if up else Color("ff6b6b"))
		"suspicion":
			# more suspicion is bad news
			feedback.float_number("%+d" % roundi(change * Balance.SUSPICION_MAX), Vector2(610, 27),
				Color("ff6b6b") if up else MONEY)


## A gain makes the number jump, a loss makes it tremble.
func _hop(key: String) -> Vector2:
	if not Effects.on("ui_animations") or not flash.has(key) or flash[key][0] <= 0.5:
		return Vector2.ZERO
	var part: float = (flash[key][0] - 0.5) / 0.3
	if flash[key][1]:
		return Vector2(0, -roundf(sin(part * PI) * 2.0))
	return Vector2(roundf(sin(part * TAU * 3.0) * 2.0), 0)


## Lights the line of a task that has just been taken or moved to its next step.
func _light_rows(delta: float, active: Array) -> void:
	for i in _row_light.keys():
		_row_light[i][0] -= delta
		if _row_light[i][0] <= 0.0:
			_row_light.erase(i)
	for i in active.size():
		var task: Dictionary = active[i]
		var before := _tasks_seen.filter(func(entry): return is_same(entry[0], task))
		if before.is_empty():
			_row_light[i] = [ROW_LIGHT, UI.TEXT, true]
		elif before[0][1] != task["step"]:
			_row_light[i] = [ROW_LIGHT, GOLD, false]
	_tasks_seen = active.map(func(task): return [task, task["step"]])


func _tint(label_node: Label, key: String, base: Color) -> void:
	var color := base
	if Effects.on("ui_animations") and flash.has(key) and flash[key][0] > 0.0:
		var good: bool = flash[key][1] != (key == "suspicion")
		color = base.lerp(Color("ffe45c") if good else Color("ff4d4d"), flash[key][0] / 0.8)
	label_node.add_theme_color_override("font_color", color)


func _bar(pos: Vector2, width: float, part: float, color: Color, height: float = 4.0) -> void:
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(width + 2, height + 2)), Color(0.02, 0.01, 0.05))
	draw_rect(Rect2(pos, Vector2(width, height)), Color(0.18, 0.18, 0.24))
	var filled := roundf(width * clampf(part, 0.0, 1.0))
	draw_rect(Rect2(pos, Vector2(filled, height)), color)
	if filled > 1.0:
		draw_rect(Rect2(pos, Vector2(filled, 1)), color.lightened(0.45))


## A gliding bar that also shows the piece being won (white) or lost (red).
func _scale(pos: Vector2, width: float, key: String, real: float, color: Color) -> void:
	var drawn: float = shown[key]
	_bar(pos, width, drawn, color, 6)
	var from := roundf(width * clampf(minf(drawn, real), 0.0, 1.0))
	var to := roundf(width * clampf(maxf(drawn, real), 0.0, 1.0))
	if to > from:
		draw_rect(Rect2(pos + Vector2(from, 0), Vector2(to - from, 6)),
			Color.WHITE if real > drawn else Color("ff4d4d"))


func _draw() -> void:
	for i in _row_light:
		draw_rect(Rect2(483, ROW_TOP - 1 + i * ROW_STEP, 154, 37),
			Color(_row_light[i][1], 0.28 * _row_light[i][0] / ROW_LIGHT if Effects.on("ui_animations") else 0.0))
	var real := _real()
	# promotion progress next to reputation
	_scale(Vector2(252, 4), 80, "progress", real["progress"], UI.ACCENT)
	if GameState.can_promote() and _blink():
		draw_rect(Rect2(250, 2, 84, 10), GOLD, false, 1.0)
	# the working day runs out
	var late: bool = shown["day"] < DAY_WARNING
	_bar(Vector2(412, 14), 120, shown["day"], Color("ff5252") if late and _blink() else Color("ffb347") if late
		else Color("5ac8fa"), 6)
	if Effects.on("ui_animations") and shown["day"] > 0.01:
		# the moving end of the day twinkles
		draw_rect(Rect2(411.0 + roundf(120.0 * shown["day"]), 13, 2, 8),
			Color(1, 1, 1, 0.55 + 0.45 * sin(time * 5.0)))
	var heat: bool = shown["suspicion"] > 0.7 and _blink()
	_scale(Vector2(548, 14), 84, "suspicion", real["suspicion"], Color("ff9a3c") if heat else Color("e63946"))
	var tasks = office.tasks
	for i in mini(tasks.active.size(), task_rows.size()):
		var task: Dictionary = tasks.active[i]
		var part: float = task["time_left"] / task["time"]
		var color := Color("7dff9a")
		if part <= TASK_WARNING:
			color = Color("ffe45c") if _blink() else Color("ff6b6b")
		_bar(Vector2(486, ROW_TOP + 38 + i * ROW_STEP), 146, part, color, 3)
