extends Control
## "Welcome, you are now ... We have heard about you." plus what is new. With effects: a
## flash, turning rays, text sliding in and a rain of confetti.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")

var time := 0.0
var confetti: Node2D


func _ready() -> void:
	Sound.ambience("")
	GameState.promote()
	Sound.play("done")
	var level := GameState.level()
	var title := UI.label(self, Texts.t("promotion.title"), Vector2(0, 26), Vector2(640, 36), 28, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	UI.slide_in(title, 0.05, Vector2(0, -60))
	var welcome := UI.label(self, Texts.t("promotion.welcome", {"s": GameState.position_name()}), Vector2(30, 74),
		Vector2(580, 40), 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.slide_in(welcome, 0.35)
	var floor_name := UI.label(self, Texts.t("promotion.floor", {"s": Texts.t("floors." + GameState.position_id())}),
		Vector2(0, 122), Vector2(640, 14), 11, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	UI.slide_in(floor_name, 0.55)
	var heading := UI.label(self, Texts.t("promotion.news_title"), Vector2(120, 150), Vector2(400, 14), 11, UI.ACCENT)
	UI.slide_in(heading, 0.7)
	var y := 168.0
	var delay := 0.85
	for text in Texts.raw("promotion.news")[level]:
		var full := "• " + str(text).format({"from": _clock(Balance.LUNCH_START), "to": _clock(Balance.LUNCH_END)})
		var height := Art.font().get_multiline_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, 410, 11).y
		var line := UI.label(self, full, Vector2(120, y), Vector2(410, height), 11)
		UI.slide_in(line, delay, Vector2(-30, 0))
		y += height + 8.0
		delay += 0.18
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(270, 312)
	menu.size = Vector2(120, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": func(): GameState.go(GameState.after_morning())}], 14)
	confetti = load("res://scripts/draw_node.gd").make(self, _draw_confetti)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	confetti.queue_redraw()


func _clock(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("120c24"))
	if Effects.on("ui_animations"):  # rays turning behind the title
		var center := Vector2(320, 46)
		for i in 14:
			var angle := time * 0.25 + i * TAU / 14.0
			draw_colored_polygon(PackedVector2Array([center, center + Vector2.from_angle(angle) * 460,
				center + Vector2.from_angle(angle + 0.16) * 460]), Color(1.0, 0.75, 0.3, 0.07))
	# the new look walks onto the stage
	var arrived := minf(1.0, time / 1.2)
	var hero_x := lerpf(-70.0, 30.0, arrived)
	draw_set_transform(Vector2(hero_x, 210).round(), 0.0, Vector2(2, 2))
	Art.draw_character(self, Vector2.ZERO, Art.hero_look(), "walk_right" if arrived < 1.0 else "talk", int(time * 6.0))
	draw_set_transform(Vector2.ZERO)


func _draw_confetti(ci: CanvasItem) -> void:
	if Effects.on("particles"):
		var colors := [UI.ACCENT, Color("ff3ea5"), Color("33e1ff"), Color("7dff9a"), Color("f4f1e4")]
		for i in 70:
			var x := fposmod(i * 157.0 + sin(time * 2.0 + i) * 20.0, 640.0)
			var y := fposmod(i * 61.0 + time * (34.0 + i % 5 * 14.0), 420.0) - 30.0
			if x > 100 and x < 540 and y > 20:
				continue  # keep the text readable
			var turn := absf(sin(time * 5.0 + i))
			ci.draw_rect(Rect2(roundf(x), roundf(y), maxf(1.0, 6.0 * turn), 7), colors[i % colors.size()])
	if Effects.on("transitions") and time < 0.5:
		ci.draw_rect(Rect2(0, 0, 640, 360), Color(1, 0.95, 0.8, 0.85 * (1.0 - time / 0.5)))
