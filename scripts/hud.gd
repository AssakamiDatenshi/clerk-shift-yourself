extends Control
## The scales: reputation (with progress to the next position), money, working day,
## suspicion; the list of assignments on the right and short messages. With the
## "ui_animations" effect the bars glide, gains flash and shortage of time blinks.

const UI := preload("res://scripts/ui.gd")
const DAY_WARNING := 0.2    # share of the day left when the clock starts blinking
const TASK_WARNING := 0.35  # share of a deadline left when a task bar turns red and blinks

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
var _last := {}


func setup(owner_office: Node) -> void:
	office = owner_office
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.label(self, "%s — %s" % [GameState.run["name"], GameState.position_name()],
		Vector2(6, -1), Vector2(0, 0), 10, UI.ACCENT)
	UI.label(self, Texts.t("hud.day", {"n": GameState.run["day"]}), Vector2(6, 11), Vector2(0, 0), 9, UI.DIM)
	rep_label = UI.label(self, "", Vector2(160, -1), Vector2(0, 0), 10)
	next_label = UI.label(self, "", Vector2(160, 11), Vector2(0, 0), 8, UI.DIM)
	money_label = UI.label(self, "", Vector2(344, 4), Vector2(0, 0), 12, Color("7dff9a"))
	time_label = UI.label(self, "", Vector2(412, -1), Vector2(0, 0), 9)
	suspicion_label = UI.label(self, Texts.t("hud.suspicion"), Vector2(548, -1), Vector2(0, 0), 9, Color("ff8a8a"))
	UI.label(self, Texts.t("floors." + GameState.position_id()), Vector2(486, 28), Vector2(150, 14), 9, UI.DIM)
	quota_label = UI.label(self, "", Vector2(486, 42), Vector2(150, 14), 9, Color("7dff9a"))
	UI.label(self, Texts.t("hud.tasks"), Vector2(486, 62), Vector2(150, 14), 10, UI.ACCENT)
	for i in Balance.MAX_ACTIVE:
		var row := UI.label(self, "", Vector2(486, 80 + i * 50), Vector2(150, 40), 9)
		row.max_lines_visible = 3
		task_rows.append(row)
	status_label = UI.label(self, "", Vector2(486, 288), Vector2(150, 70), 8, UI.DIM)
	toast_label = UI.label(self, "", Vector2(10, 30), Vector2(460, 20), 11, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(toast_label)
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
	toast_label.position.y = 30.0 - (clampf((toast_time - 2.8) * 5.0, 0.0, 1.0) * 14.0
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
	for key in ["rep", "money"]:
		if _last.has(key) and _last[key] != real[key]:
			flash[key] = [0.8, real[key] > _last[key]]
		_last[key] = real[key]
		if flash.has(key):
			flash[key][0] -= delta
	_tint(rep_label, "rep", UI.TEXT)
	_tint(money_label, "money", Color("7dff9a"))
	var tasks = office.tasks
	rep_label.text = Texts.t("hud.rep", {"n": roundi(shown["rep"])})
	if GameState.is_top():
		next_label.text = Texts.t("hud.top")
	elif GameState.can_promote():
		next_label.text = Texts.t("hud.promotion_ready")
	else:
		next_label.text = Texts.t("hud.to_next", {"s": GameState.position_name(GameState.level() + 1),
			"left": GameState.threshold(GameState.level() + 1) - int(GameState.run["rep"])})
	money_label.text = Texts.t("hud.money", {"n": roundi(shown["money"])})
	time_label.text = office.time_text()
	var late: bool = real["day"] < DAY_WARNING and _blink()
	time_label.add_theme_color_override("font_color", Color("ff6b6b") if late else UI.TEXT)
	quota_label.text = Texts.t("hud.quota", {"a": tasks.done, "b": office.quota()})
	for i in task_rows.size():
		var row: Label = task_rows[i]
		row.text = ""
		if i < tasks.active.size():
			var task: Dictionary = tasks.active[i]
			row.text = "%d. %s" % [i + 1, tasks.title(task)]
		elif i == 0:
			row.text = Texts.t("hud.no_tasks")
	status_label.text = office.status_text()
	queue_redraw()


func _tint(label_node: Label, key: String, base: Color) -> void:
	var color := base
	if Effects.on("ui_animations") and flash.has(key) and flash[key][0] > 0.0:
		color = base.lerp(Color("ffe45c") if flash[key][1] else Color("ff4d4d"), flash[key][0] / 0.8)
	label_node.add_theme_color_override("font_color", color)


func _bar(pos: Vector2, width: float, part: float, color: Color, height: float = 4.0) -> void:
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(width + 2, height + 2)), Color(0.02, 0.01, 0.05))
	draw_rect(Rect2(pos, Vector2(width, height)), Color(0.18, 0.18, 0.24))
	var filled := roundf(width * clampf(part, 0.0, 1.0))
	draw_rect(Rect2(pos, Vector2(filled, height)), color)
	if filled > 1.0:
		draw_rect(Rect2(pos, Vector2(filled, 1)), color.lightened(0.45))


func _draw() -> void:
	# promotion progress next to reputation
	_bar(Vector2(240, 4), 90, shown["progress"], UI.ACCENT, 6)
	# the working day runs out
	var late: bool = shown["day"] < DAY_WARNING
	_bar(Vector2(412, 14), 120, shown["day"], Color("ff5252") if late and _blink() else Color("ffb347") if late
		else Color("5ac8fa"), 6)
	var heat: bool = shown["suspicion"] > 0.7 and _blink()
	_bar(Vector2(548, 14), 84, shown["suspicion"], Color("ff9a3c") if heat else Color("e63946"), 6)
	var tasks = office.tasks
	for i in mini(tasks.active.size(), task_rows.size()):
		var task: Dictionary = tasks.active[i]
		var part: float = task["time_left"] / task["time"]
		var color := Color("7dff9a")
		if part <= TASK_WARNING:
			color = Color("ffe45c") if _blink() else Color("ff6b6b")
		_bar(Vector2(486, 122 + i * 50), 146, part, color, 3)
