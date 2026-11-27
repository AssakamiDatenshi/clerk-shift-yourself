extends Control
## "Welcome, you are now ... We have heard about you." plus the instruction for the new
## position: the work, what opened, the daily quota and what has to be bought before the
## next one. With effects: a flash, turning rays, text sliding in and a rain of confetti.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const BOX_X := 100.0         # the instruction stands right of the hero
const BOX_TOP := 116.0
const BOX_SIZE := Vector2(532, 198)   # the tallest it can be
const TEXT_WIDTH := 512.0
const LEFT := 110.0

var time := 0.0
var confetti: Node2D
var _lines: Array = []      # [text, colour, gap below, icon or ""]


func _ready() -> void:
	Sound.ambience("")
	GameState.promote()  # also closes the welcome owed after a promotion by the wheel
	Sound.play("promotion")
	var level := GameState.level()
	var title := UI.label(self, Texts.t("promotion.title"), Vector2(0, 8), Vector2(640, 36), 28, UITheme.accent(),
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	UI.slide_in(title, 0.05, Vector2(0, -60))
	var welcome := UI.label(self, Texts.t("promotion.welcome", {"s": GameState.position_name()}), Vector2(20, 47),
		Vector2(600, 46), 14, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(welcome)
	UI.slide_in(welcome, 0.35)
	var floor_name := UI.label(self, Texts.t("promotion.floor", {"s": Texts.t("floors." + GameState.position_id())}),
		Vector2(0, 99), Vector2(640, 14), 11, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	UI.slide_in(floor_name, 0.55)
	_line(Texts.t("promotion.duty_title"), UITheme.accent(), 1.0)
	_line(str(Texts.raw("promotion.duty")[level]), UITheme.TEXT, 6.0)
	_line(Texts.t("promotion.news_title"), UITheme.accent(), 1.0)
	var values := {"from": _clock(Balance.LUNCH_START), "to": _clock(Balance.LUNCH_END)}
	values.merge(Texts.balance_args())
	for text in Texts.raw("promotion.news")[level]:
		_line("• " + str(text).format(values), UITheme.TEXT, 1.0)
	_lines.back()[2] = 6.0
	_line(Texts.t("promotion.quota", {"quota": Balance.DAY_QUOTA[level], "max": Balance.MAX_WARNINGS,
		"n": GameState.warnings()}), UITheme.GOOD, 0.0)
	var lacking := Wardrobe.lacking_text()
	if lacking != "":  # what the next promotion will ask for
		_lines.back()[2] = 4.0
		_line(lacking, UITheme.WARN, 0.0, "lock")
	_build_instruction()
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(220, 324)
	menu.size = Vector2(200, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": func(): GameState.go(GameState.after_morning())}], 15)
	UI.keys(self, Vector2(470, 329), 160, [[Texts.t("keys.action"), Texts.t("keys.choose")]])
	confetti = load("res://scripts/draw_node.gd").make(self, _draw_confetti)


func _line(text: String, color: Color, gap: float, icon: String = "") -> void:
	_lines.append([text, color, gap, icon])


func _width(item: Array) -> float:
	return TEXT_WIDTH - (14.0 if item[3] != "" else 0.0)


## A window as tall as the instruction; the lines slide in one after another.
func _build_instruction() -> void:
	var heights: Array = _lines.map(func(item): return UI.text_height(item[0], _width(item)))
	var total := 14.0
	for i in _lines.size():
		total += float(heights[i]) + float(_lines[i][2])
	# a long instruction closes up its gaps
	var squeeze := 1.0
	if total > BOX_SIZE.y:
		var gaps := 0.0
		for item in _lines:
			gaps += float(item[2])
		squeeze = clampf(1.0 - (total - BOX_SIZE.y) / maxf(1.0, gaps), 0.0, 1.0)
		total = minf(total, BOX_SIZE.y + 6.0)
	var top := BOX_TOP + floorf(maxf(0.0, BOX_SIZE.y - total) / 2.0)
	UI.window(self, Vector2(BOX_X, top), Vector2(BOX_SIZE.x, total))
	var y := top + 7.0
	for i in _lines.size():
		var left := LEFT
		if _lines[i][3] != "":
			var icon := UI.icon(self, _lines[i][3], Vector2(LEFT, y + 1), _lines[i][1])
			icon.modulate.a = 1.0
			left += 14.0
		var line := UI.label(self, _lines[i][0], Vector2(left, y), Vector2(_width(_lines[i]), heights[i]), 11,
			_lines[i][1])
		UI.slide_in(line, 0.7 + i * 0.09, Vector2(-30, 0))
		y += float(heights[i]) + floorf(float(_lines[i][2]) * squeeze)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	confetti.queue_redraw()


func _clock(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _draw() -> void:
	var colors := UITheme.colors()
	if not Art.blit(self, "screens/promotion_" + UITheme.theme_name(), Vector2.ZERO):
		draw_rect(Rect2(0, 0, 640, 360), colors["bg2"])
	var center := Vector2(320, 28)
	var turn := time * 0.25 if Effects.on("ui_animations") else 0.0
	var ray: RefCounted = Art.sprite("screens/promotion_ray")
	for i in 14:  # rays behind the title
		var angle := turn + i * TAU / 14.0
		if ray:
			draw_set_transform(center, angle)
			ray.draw(self, Vector2.ZERO, 0, Color(colors["accent"], 0.08))
		else:
			draw_colored_polygon(PackedVector2Array([center, center + Vector2.from_angle(angle) * 460,
				center + Vector2.from_angle(angle + 0.16) * 460]), Color(colors["accent"], 0.08))
	draw_set_transform(Vector2.ZERO)
	UITheme.stripes(self, Rect2(24, 20, 130, 10))
	UITheme.stripes(self, Rect2(486, 20, 130, 10))
	# the new look walks onto the stage
	var arrived := minf(1.0, time / 1.2)
	var hero_x := lerpf(-70.0, 20.0, arrived)
	if not Art.blit(self, "screens/promotion_stage", Vector2(4, 244)):
		draw_rect(Rect2(14, 252, 76, 6), Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2(hero_x, 190).round(), 0.0, Vector2(2, 2))
	Art.draw_character(self, Vector2.ZERO, Art.hero_look(), "walk_right" if arrived < 1.0 else "talk", int(time * 6.0))
	draw_set_transform(Vector2.ZERO)


func _draw_confetti(ci: CanvasItem) -> void:
	if Effects.on("particles"):
		var colors := [UITheme.accent(), Color("ff3ea5"), Color("33e1ff"), Color("7dff9a"), Color("f4f1e4")]
		for i in 70:
			var x := fposmod(i * 157.0 + sin(time * 2.0 + i) * 20.0, 640.0)
			var y := fposmod(i * 61.0 + time * (34.0 + i % 5 * 14.0), 420.0) - 30.0
			if x > 90 and x < 634 and y > 0:
				continue  # keep the text readable
			var turn := absf(sin(time * 5.0 + i))
			if not Art.blit(ci, "fx/confetti", Vector2(roundf(x), roundf(y)), 6 - clampi(roundi(6.0 * turn), 1, 6),
					colors[i % colors.size()]):
				ci.draw_rect(Rect2(roundf(x), roundf(y), maxf(1.0, 6.0 * turn), 7), colors[i % colors.size()])
	if Effects.on("transitions") and time < 0.5:
		ci.draw_rect(Rect2(0, 0, 640, 360), Color(1, 0.95, 0.8, 0.85 * (1.0 - time / 0.5)))
