extends Control
## Statistics of all runs.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")


func _ready() -> void:
	var data: Dictionary = Stats.data
	UI.label(self, Texts.t("stats.title"), Vector2(0, 20), Vector2(640, 30), 20, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	var lines: Array = []
	for key in ["runs", "finals", "fired", "demotions", "days", "tasks", "kills"]:
		lines.append(Texts.t("stats." + key, {"n": int(data[key])}))
	lines.append(Texts.t("stats.best", {"s": GameState.position_name(int(data["best_level"]))}))
	UI.label(self, "\n".join(lines), Vector2(40, 66), Vector2(280, 220), 11)
	var history: Array = []
	for item in data["history"]:
		history.append(Texts.t("stats.history_line", {"name": item["name"],
			"position": GameState.position_name(int(item["level"])), "days": int(item["days"]),
			"result": Texts.t("stats.result_" + str(item["result"]))}))
	if history.is_empty():
		history.append(Texts.t("stats.none"))
	UI.label(self, Texts.t("stats.history") + "\n" + "\n".join(history), Vector2(330, 66), Vector2(290, 220), 10)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(290, 310)
	menu.size = Vector2(100, 0)
	menu.setup([{"text": Texts.t("common.back"), "call": func(): GameState.go("menu")}], 13)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		GameState.go("menu")
