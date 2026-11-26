extends Control
## Morning: the hero arrives at work and hears the news.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")

var time := 0.0


func _ready() -> void:
	Sound.ambience("office")
	var run: Dictionary = GameState.run
	UI.label(self, Texts.t("morning.title", {"n": run["day"]}), Vector2(0, 22), Vector2(640, 28), 20,
		UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	var lines: Array = []
	if int(run["car"]) > 0:
		lines.append(Texts.t("morning.arrive", {"car": GameState.car_name()}))
	else:
		lines.append(Texts.t("morning.arrive_walk"))
	lines.append_array(run["news"])
	if GameState.after_morning() == "roulette":
		lines.append(Texts.t("morning.roulette_soon"))
	elif GameState.can_promote():
		lines.append(Texts.t("morning.promotion_soon"))
	UI.label(self, "\n".join(lines), Vector2(70, 66), Vector2(500, 170), 12, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(270, 246)
	menu.size = Vector2(120, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": proceed}], 14)


func proceed() -> void:
	GameState.go(GameState.after_morning())


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 268, 640, 92), Color("2b2b35"))
	draw_rect(Rect2(0, 316, 640, 3), Color("c9c9d6"))
	draw_rect(Rect2(500, 180, 140, 136), Color("4a4f63"))
	draw_rect(Rect2(540, 262, 34, 54), Color("12131a"))
	var arrival := minf(1.0, time / 2.0)
	var x := lerpf(-110.0, 400.0, arrival)
	var run: Dictionary = GameState.run
	if int(run["car"]) > 0:
		var rattle := Vector2(0, (int(time * 20.0) % 2) * 2) if int(run["car"]) == 1 else Vector2.ZERO
		Art.draw_car(self, Vector2(x, 316) + rattle, int(run["car"]), run["car_model"])
		if arrival >= 1.0:
			Art.draw_character(self, Vector2(500, 286), Art.hero_look(), "idle_right", int(time * 2.0))
	else:
		Art.draw_character(self, Vector2(x + 90, 286), Art.hero_look(),
			"walk_right" if arrival < 1.0 else "idle_right", int(time * 8.0))
