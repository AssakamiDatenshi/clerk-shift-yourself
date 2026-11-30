extends Control
## Morning: the hero arrives at work and hears the news on the notice board. News slides in
## line by line; the announcement of a disappearance comes as a red banner. What has to be
## bought and a letter from the boss stand out by themselves. Nothing violent is shown.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const LINE := 21.0          # step between two pieces of news when there is room
const BOARD := Rect2(30, 54, 580, 180)   # the room for the board with the news
const TEXT_LEFT := 62.0
const TEXT_WIDTH := 530.0
const CLOUDS := [[40, 196, 90], [250, 150, 70], [390, 206, 110]]   # x, y, width

var time := 0.0
var alarm_y := -1.0       # where the announcement banner is, -1 if there is none
var alarm_delay := 0.0
var _banner: Node2D
var _banner_height := 20.0


func _ready() -> void:
	Sound.ambience("office")
	var run: Dictionary = GameState.run
	var title := UI.label(self, Texts.t("morning.title", {"n": run["day"]}), Vector2(0, 18), Vector2(640, 28), 20,
		UITheme.accent(), HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	UI.slide_in(title, 0.0, Vector2(0, -20))
	var lines: Array = _news_lines()
	var heights: Array = lines.map(func(item): return UI.text_height(item[0], TEXT_WIDTH))
	var total := 0.0
	for height in heights:
		total += float(height)
	var step := clampf(floorf((BOARD.size.y - 12.0 - total) / maxi(1, lines.size())), 1.0, LINE - 11.0)
	var tall := total + step * lines.size() + 10.0
	var top := BOARD.position.y + floorf(maxf(0.0, BOARD.size.y - tall) / 2.0)
	UI.window(self, Vector2(BOARD.position.x, top), Vector2(BOARD.size.x, tall))
	# the red banner of an announcement lies on the board, under the words
	_banner = DrawNode.make(self, _draw_banner)
	var y := top + 5.0 + floorf(step / 2.0)
	for i in lines.size():
		var alarm: bool = lines[i][1] == "warn"
		if alarm:
			alarm_y = y
			alarm_delay = 0.15 + i * 0.22
			_banner_height = float(heights[i]) + 6.0
		var strip := Control.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(strip)
		var tone: Color = lines[i][2]
		var mark := UITheme.accent() if tone == UITheme.TEXT else tone
		UI.icon(strip, lines[i][1], Vector2(TEXT_LEFT - 18.0, y + 1), Color("ff9aa4") if alarm else mark)
		UI.label(strip, lines[i][0], Vector2(TEXT_LEFT, y), Vector2(TEXT_WIDTH, heights[i]), 11, tone)
		UI.slide_in(strip, 0.15 + i * 0.22, Vector2(-60 if alarm else 0, 0 if alarm else 10))
		y += float(heights[i]) + step
	var width := maxf(160.0, 2.0 * ceilf(Art.text_width(Texts.t("morning.go"), 14) / 2.0) + 56.0)
	UI.window(self, Vector2(320.0 - width / 2.0 - 6.0, 236), Vector2(width + 12.0, 37))
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(320.0 - width / 2.0, 241)
	menu.size = Vector2(width, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": proceed}], 14)
	# a new day; a disappearance on the board sounds instead
	Sound.play("fail" if alarm_y >= 0.0 else "morning")


## Today's pieces of news: [text, icon, colour].
func _news_lines() -> Array:
	var run: Dictionary = GameState.run
	var lines: Array = []
	if int(run["car"]) > 0:
		lines.append([Texts.t("morning.arrive", {"car": GameState.car_name()}), "arrow", UITheme.TEXT])
	else:
		lines.append([Texts.t("morning.arrive_walk"), "arrow", UITheme.TEXT])
	var need := Texts.t("morning.need").get_slice("{", 0)   # how the line about buying begins
	for news in run["news"]:
		if news == run.get("alarm", ""):
			lines.append([news, "warn", Color.WHITE])
		elif need.length() > 3 and str(news).begins_with(need):
			lines.append([news, "lock", UITheme.WARN])
		else:
			lines.append([news, "star", UITheme.TEXT])
	if GameState.after_morning() == "roulette":
		lines.append([Texts.t("morning.roulette_soon"), "mail", UITheme.BAD])
	elif GameState.after_morning() == "promotion":
		lines.append([Texts.t("morning.promotion_soon"), "trophy", UITheme.GOLD])
	return lines


func proceed() -> void:
	GameState.go(GameState.after_morning())


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	_banner.queue_redraw()


func _draw_banner(ci: CanvasItem) -> void:
	if alarm_y < 0.0:
		return
	var arrived := clampf((time - alarm_delay) * 3.0, 0.0, 1.0) if Effects.on("transitions") else 1.0
	var width := 640.0 * arrived
	var pulse := 0.5 + 0.5 * sin(time * 6.0) if Effects.on("ui_animations") else 1.0
	var strip := Rect2(0, alarm_y - 5, width, _banner_height + 4)
	Art.patch(ci, "screens/morning_banner", strip)
	Art.patch(ci, "screens/morning_banner", strip, 1, Color(1, 1, 1, 0.5 + 0.5 * pulse))


func _draw() -> void:
	_draw_city()
	var arrival := minf(1.0, time / 2.0)
	var x := lerpf(-110.0, 400.0, arrival)
	var run: Dictionary = GameState.run
	if int(run["car"]) > 0:
		var rattle := Vector2(0, (int(time * 20.0) % 2) * 2) if int(run["car"]) == 1 else Vector2.ZERO
		if int(run["car"]) == 1 and Effects.on("particles"):  # smoke from the worn first car
			for i in 5:
				var age := fmod(time * 1.5 + i * 0.2, 1.0)
				var puff := roundf(4.0 + age * 10.0)
				var at := (Vector2(x - 4 - age * 40, 308 - age * 14) - Vector2(puff, puff) / 2.0).round()
				Art.blit(self, "fx/smoke", at, int(puff) - 4, Color(1, 1, 1, 0.45 * (1 - age)))
		Art.draw_car(self, Vector2(x, 316) + rattle, int(run["car"]), run["car_model"])
		if arrival >= 1.0:
			Art.draw_character(self, Vector2(500, 286), Art.hero_look(), "idle_right", int(time * 2.0))
	else:
		Art.draw_character(self, Vector2(x + 90, 286), Art.hero_look(),
			"walk_right" if arrival < 1.0 else "idle_right", int(time * 8.0))


## A morning sky over the city and the office tower with its entrance.
func _draw_city() -> void:
	Art.blit(self, "screens/morning_sky", Vector2.ZERO)
	var drift := fmod(time * 3.0, 24.0)
	for i in CLOUDS.size():
		var cloud: Array = CLOUDS[i]
		Art.blit(self, "screens/morning_cloud", Vector2(roundf(cloud[0] + drift), cloud[1]), i)
	Art.blit(self, "screens/morning_city", Vector2.ZERO)
	Art.blit(self, "screens/morning_tower", Vector2(496, 160))
