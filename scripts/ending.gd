extends Control
## The only ending. After the day in the red chair the finale in the alley is played
## (scripts/finale_scene.gd), then the results of the run: difficulty, days, the position
## reached and the colleagues who disappeared. The run goes to the statistics and its save is
## removed at once; the way leads to the main menu, and a new run starts at the bottom.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Finale := preload("res://scripts/finale_scene.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const Staff := preload("res://scripts/staff.gd")
const NAMES := 8      # so many of the vanished are named, the rest are counted

var scene: Control            # the scene in the alley while it plays
var credits_shown := false    # the results are on screen
var summary: Dictionary = {}  # what the results tell, taken before the save goes


func _ready() -> void:
	Sound.ambience("")
	var run: Dictionary = GameState.run
	var gone: Array = []
	for id in run.get("dead", []):
		var info := Staff.find(str(id))
		if not info.is_empty():
			gone.append(str(info["name"]))
	summary = {"name": str(run.get("name", "")), "difficulty": Difficulty.title(),
		"days": int(run.get("day", 0)), "position": GameState.position_name(),
		"tasks": int((run.get("counters", {}) as Dictionary).get("tasks", 0)),
		"gone": gone, "kills": int((run.get("counters", {}) as Dictionary).get("kills", gone.size()))}
	# the finished run goes to the statistics; there is nothing left to continue
	Stats.run_ended(run, "final")
	SaveManager.delete_run()
	scene = Finale.play(self, _show_results)


func _show_results() -> void:
	if credits_shown:
		return
	credits_shown = true
	scene = null
	# the office with the empty red chair behind the figures of the run
	DrawNode.make(self, func(ci: CanvasItem):
		Art.blit(ci, "screens/ending_room", Vector2.ZERO)
		Art.blit(ci, "screens/ending_chair", Vector2(210, 86))
		Art.blit(ci, "screens/ending_desk", Vector2(108, 196))
		ci.draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.0, 0.05, 0.62)))
	var title := UI.label(self, Texts.t("finale.title"), Vector2(0, 14), Vector2(640, 40), 28, Color("ff3b4e"),
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	var names: Array = summary["gone"]
	var who: String = Texts.t("finale.nobody")
	if not names.is_empty():
		who = ", ".join(names.slice(0, NAMES))
		if names.size() > NAMES:
			who += Texts.t("finale.more", {"n": names.size() - NAMES})
	var who_height := UI.text_height(who, 380.0)
	var height := 128.0 + who_height
	var top := 62.0
	UI.window(self, Vector2(112, top), Vector2(416, height))
	var rows := [["finale.name", summary["name"]], ["finale.difficulty", summary["difficulty"]],
		["finale.days", str(summary["days"])], ["finale.position", summary["position"]],
		["finale.tasks", str(summary["tasks"])], ["finale.kills", str(summary["kills"])]]
	for i in rows.size():
		var y := top + 12.0 + i * 16.0
		var key := UI.label(self, Texts.t(rows[i][0]), Vector2(130, y), Vector2(200, 12), 11, UITheme.DIM)
		var value := UI.label(self, str(rows[i][1]), Vector2(330, y), Vector2(180, 12), 11,
			UITheme.GOLD if rows[i][0] in ["finale.difficulty", "finale.days"] else UITheme.TEXT,
			HORIZONTAL_ALIGNMENT_RIGHT)
		UI.slide_in(key, 0.1 + i * 0.08, Vector2(-16, 0))
		UI.slide_in(value, 0.1 + i * 0.08, Vector2(16, 0))
	UI.label(self, who, Vector2(130, top + 114), Vector2(380, who_height), 11, Color("ff9a9a"),
		HORIZONTAL_ALIGNMENT_CENTER)
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(220, minf(318.0, top + height + 14.0))
	menu.size = Vector2(200, 0)
	menu.setup([{"text": Texts.t("common.to_menu"), "call": func(): GameState.go("menu")}], 14)
	Sound.play("done")
