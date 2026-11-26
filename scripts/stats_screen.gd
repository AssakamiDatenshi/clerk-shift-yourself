extends Control
## Statistics of all runs: totals on the left, the latest runs on the right.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const TOP := 56.0
const HEIGHT := 244.0


func _ready() -> void:
	var data: Dictionary = Stats.data
	UI.label(self, Texts.t("stats.title"), Vector2(0, 18), Vector2(640, 26), 20, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.panel(self, Vector2(16, TOP), Vector2(296, HEIGHT))
	UI.panel(self, Vector2(328, TOP), Vector2(296, HEIGHT))
	var lines: Array = []
	for key in ["runs", "finals", "fired", "demotions", "days", "tasks", "kills"]:
		lines.append(Texts.t("stats." + key, {"n": int(data[key])}))
	lines.append(Texts.t("stats.best", {"s": GameState.position_name(int(data["best_level"]))}))
	var y := TOP + 14.0
	for line in lines:
		var height := UI.text_height(line, 272.0)
		UI.label(self, line, Vector2(28, y), Vector2(272, height))
		y += height + 14.0
	UI.label(self, Texts.t("stats.history"), Vector2(340, TOP + 14.0), Vector2(272, 12), 11, UI.ACCENT)
	var history: Array = []
	for item in data["history"]:
		history.append(Texts.t("stats.history_line", {"name": item["name"],
			"position": GameState.position_name(int(item["level"])), "days": int(item["days"]),
			"result": Texts.t("stats.result_" + str(item["result"]))}))
	if history.is_empty():
		history.append(Texts.t("stats.none"))
	y = TOP + 40.0
	for line in history:
		var height := UI.text_height(line, 272.0)
		UI.label(self, line, Vector2(340, y), Vector2(272, height))
		y += height + 14.0
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(250, 322)
	menu.size = Vector2(140, 0)
	menu.setup([{"text": Texts.t("common.back"), "call": func(): GameState.go("menu")}], 15)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		GameState.go("menu")
