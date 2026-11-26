extends Control
## "Welcome, you are now ... We have heard about you." plus the instruction for the new
## position: the work, what opened and the daily quota. With effects: a flash, turning rays,
## text sliding in and a rain of confetti.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const BOX_X := 108.0         # the instruction stands right of the hero
const BOX_TOP := 120.0
const BOX_SIZE := Vector2(520, 190)   # the tallest it can be
const TEXT_WIDTH := 496.0
const LEFT := 120.0

var time := 0.0
var confetti: Node2D
var _lines: Array = []      # [text, colour, gap below]


func _ready() -> void:
	Sound.ambience("")
	GameState.promote()
	Sound.play("promotion")
	var level := GameState.level()
	var title := UI.label(self, Texts.t("promotion.title"), Vector2(0, 8), Vector2(640, 36), 28, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	UI.slide_in(title, 0.05, Vector2(0, -60))
	var welcome := UI.label(self, Texts.t("promotion.welcome", {"s": GameState.position_name()}), Vector2(20, 46),
		Vector2(600, 46), 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.slide_in(welcome, 0.35)
	var floor_name := UI.label(self, Texts.t("promotion.floor", {"s": Texts.t("floors." + GameState.position_id())}),
		Vector2(0, 100), Vector2(640, 14), 11, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	UI.slide_in(floor_name, 0.55)
	_line(Texts.t("promotion.duty_title"), UI.ACCENT, 1.0)
	_line(str(Texts.raw("promotion.duty")[level]), UI.TEXT, 8.0)
	_line(Texts.t("promotion.news_title"), UI.ACCENT, 2.0)
	var values := {"from": _clock(Balance.LUNCH_START), "to": _clock(Balance.LUNCH_END)}
	values.merge(Texts.balance_args())
	for text in Texts.raw("promotion.news")[level]:
		_line("• " + str(text).format(values), UI.TEXT, 2.0)
	_lines.back()[2] = 8.0
	_line(Texts.t("promotion.quota", {"quota": Balance.DAY_QUOTA[level], "max": Balance.MAX_WARNINGS,
		"n": GameState.warnings()}), Color("7dff9a"), 0.0)
	_build_instruction()
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(250, 322)
	menu.size = Vector2(140, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": func(): GameState.go(GameState.after_morning())}], 15)
	confetti = load("res://scripts/draw_node.gd").make(self, _draw_confetti)


func _line(text: String, color: Color, gap: float) -> void:
	_lines.append([text, color, gap])


## A box as tall as the instruction; the lines slide in one after another.
func _build_instruction() -> void:
	var heights: Array = _lines.map(func(item): return UI.text_height(item[0], TEXT_WIDTH))
	var total := 16.0
	for i in _lines.size():
		total += float(heights[i]) + float(_lines[i][2])
	var top := BOX_TOP + floorf(maxf(0.0, BOX_SIZE.y - total) / 2.0)
	UI.panel(self, Vector2(BOX_X, top), Vector2(BOX_SIZE.x, total))
	var y := top + 8.0
	for i in _lines.size():
		var line := UI.label(self, _lines[i][0], Vector2(LEFT, y), Vector2(TEXT_WIDTH, heights[i]), 11, _lines[i][1])
		UI.slide_in(line, 0.7 + i * 0.1, Vector2(-30, 0))
		y += float(heights[i]) + float(_lines[i][2])


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	confetti.queue_redraw()


func _clock(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("120c24"))
	if Effects.on("ui_animations"):  # rays turning behind the title
		var center := Vector2(320, 28)
		for i in 14:
			var angle := time * 0.25 + i * TAU / 14.0
			draw_colored_polygon(PackedVector2Array([center, center + Vector2.from_angle(angle) * 460,
				center + Vector2.from_angle(angle + 0.16) * 460]), Color(1.0, 0.75, 0.3, 0.07))
	# the new look walks onto the stage
	var arrived := minf(1.0, time / 1.2)
	var hero_x := lerpf(-70.0, 24.0, arrived)
	draw_set_transform(Vector2(hero_x, 190).round(), 0.0, Vector2(2, 2))
	Art.draw_character(self, Vector2.ZERO, Art.hero_look(), "walk_right" if arrived < 1.0 else "talk", int(time * 6.0))
	draw_set_transform(Vector2.ZERO)


func _draw_confetti(ci: CanvasItem) -> void:
	if Effects.on("particles"):
		var colors := [UI.ACCENT, Color("ff3ea5"), Color("33e1ff"), Color("7dff9a"), Color("f4f1e4")]
		for i in 70:
			var x := fposmod(i * 157.0 + sin(time * 2.0 + i) * 20.0, 640.0)
			var y := fposmod(i * 61.0 + time * (34.0 + i % 5 * 14.0), 420.0) - 30.0
			if x > 90 and x < 634 and y > 0:
				continue  # keep the text readable
			var turn := absf(sin(time * 5.0 + i))
			ci.draw_rect(Rect2(roundf(x), roundf(y), maxf(1.0, 6.0 * turn), 7), colors[i % colors.size()])
	if Effects.on("transitions") and time < 0.5:
		ci.draw_rect(Rect2(0, 0, 640, 360), Color(1, 0.95, 0.8, 0.85 * (1.0 - time / 0.5)))
