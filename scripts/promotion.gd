extends Control
## "Welcome, you are now ... We have heard about you." plus what is new.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")

var time := 0.0


func _ready() -> void:
	Sound.ambience("")
	GameState.promote()
	Sound.play("done")
	var level := GameState.level()
	UI.label(self, Texts.t("promotion.title"), Vector2(0, 24), Vector2(640, 40), 28, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("promotion.welcome", {"s": GameState.position_name()}), Vector2(40, 76),
		Vector2(560, 22), 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("promotion.floor", {"s": Texts.t("floors." + GameState.position_id())}),
		Vector2(0, 104), Vector2(640, 18), 11, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var news: Array = []
	for line in Texts.raw("promotion.news")[level]:
		news.append("• " + str(line).format({"from": _time(Balance.LUNCH_START), "to": _time(Balance.LUNCH_END)}))
	UI.label(self, Texts.t("promotion.news_title") + "\n" + "\n".join(news), Vector2(100, 142), Vector2(440, 140), 11)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(270, 306)
	menu.size = Vector2(120, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": func(): GameState.go(GameState.after_morning())}], 14)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _time(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Confetti made of paper.
func _draw() -> void:
	for i in 40:
		var x := fposmod(i * 157.0, 640.0)
		if x > 80 and x < 560:
			continue
		var y := fposmod(i * 61.0 + time * (30.0 + i % 5 * 12.0), 400.0) - 20.0
		draw_rect(Rect2(x, y, 6, 8), [UI.ACCENT, Color("ff3ea5"), Color("33e1ff")][i % 3])
