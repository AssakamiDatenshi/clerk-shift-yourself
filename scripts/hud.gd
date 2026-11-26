extends Control
## The scales: reputation (with progress to the next position), money, working day,
## suspicion; the list of assignments on the right and short messages.

const UI := preload("res://scripts/ui.gd")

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
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.add_theme_constant_override("outline_size", 5)


func toast(text: String, good: bool = true) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", Color("9dffb0") if good else Color("ff9d9d"))
	toast_time = 3.0


func _process(delta: float) -> void:
	toast_time -= delta
	toast_label.visible = toast_time > 0.0
	var run: Dictionary = GameState.run
	var tasks = office.tasks
	rep_label.text = Texts.t("hud.rep", {"n": run["rep"]})
	if GameState.is_top():
		next_label.text = Texts.t("hud.top")
	elif GameState.can_promote():
		next_label.text = Texts.t("hud.promotion_ready")
	else:
		next_label.text = Texts.t("hud.to_next", {"s": GameState.position_name(GameState.level() + 1),
			"left": GameState.threshold(GameState.level() + 1) - int(run["rep"])})
	money_label.text = Texts.t("hud.money", {"n": run["money"]})
	time_label.text = office.time_text()
	if GameState.level() == 0:
		quota_label.text = Texts.t("hud.quota", {"a": tasks.done, "b": Balance.INTERN_QUOTA}) \
			+ "   " + Texts.t("hud.ledger", {"n": tasks.ledger})
	elif GameState.is_top():
		quota_label.text = Texts.t("hud.boss", {"a": mini(tasks.done, Balance.BOSS_TASKS), "b": Balance.BOSS_TASKS})
	else:
		quota_label.text = ""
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


func _bar(pos: Vector2, width: float, part: float, color: Color, height: float = 4.0) -> void:
	draw_rect(Rect2(pos, Vector2(width, height)), Color(0.18, 0.18, 0.24))
	draw_rect(Rect2(pos, Vector2(width * clampf(part, 0.0, 1.0), height)), color)


func _draw() -> void:
	# promotion progress next to reputation
	_bar(Vector2(240, 4), 90, GameState.progress(), UI.ACCENT, 6)
	# the working day runs out
	_bar(Vector2(412, 14), 120, 1.0 - office.day_part(), Color("5ac8fa"), 6)
	_bar(Vector2(548, 14), 84, float(GameState.run["suspicion"]) / Balance.SUSPICION_MAX, Color("e63946"), 6)
	var tasks = office.tasks
	for i in mini(tasks.active.size(), task_rows.size()):
		var task: Dictionary = tasks.active[i]
		var part: float = task["time_left"] / task["time"]
		_bar(Vector2(486, 122 + i * 50), 146, part, Color("7dff9a") if part > 0.35 else Color("ff6b6b"), 3)
