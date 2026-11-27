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
	if alarm_y >= 0.0:
		Sound.play("fail")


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
	if Art.patch(ci, "screens/morning_banner", strip):
		Art.patch(ci, "screens/morning_banner", strip, 1, Color(1, 1, 1, 0.5 + 0.5 * pulse))
		return
	ci.draw_rect(Rect2(0, alarm_y - 3, width, _banner_height), Color("7a0d18", 0.97))
	ci.draw_rect(Rect2(0, alarm_y - 5, width, 2), Color("ff3040", 0.5 + 0.5 * pulse))
	ci.draw_rect(Rect2(0, alarm_y - 3 + _banner_height, width, 2), Color("ff3040", 0.5 + 0.5 * pulse))
	for i in int(width / 24.0):  # warning stripes at the edges
		if i < 1 or i > 25:
			ci.draw_rect(Rect2(i * 24 + 4, alarm_y - 1, 8, _banner_height - 4.0), Color("ff3040", 0.35))


func _draw() -> void:
	_draw_city()
	var arrival := minf(1.0, time / 2.0)
	var x := lerpf(-110.0, 400.0, arrival)
	var run: Dictionary = GameState.run
	if int(run["car"]) > 0:
		var rattle := Vector2(0, (int(time * 20.0) % 2) * 2) if int(run["car"]) == 1 else Vector2.ZERO
		if int(run["car"]) == 1 and Effects.on("particles"):  # smoke from the old Lada
			for i in 5:
				var age := fmod(time * 1.5 + i * 0.2, 1.0)
				var puff := roundf(4.0 + age * 10.0)
				var at := (Vector2(x - 4 - age * 40, 308 - age * 14) - Vector2(puff, puff) / 2.0).round()
				if Art.blit(self, "fx/smoke", at, int(puff) - 4, Color(1, 1, 1, 0.45 * (1 - age))):
					continue
				var grey := Color(0.7, 0.7, 0.75, 0.45 * (1 - age))
				draw_rect(Rect2(at + Vector2(1, 0), Vector2(puff - 2, puff)), grey)
				draw_rect(Rect2(at + Vector2(0, 1), Vector2(puff, puff - 2)), grey)
		Art.draw_car(self, Vector2(x, 316) + rattle, int(run["car"]), run["car_model"])
		if arrival >= 1.0:
			Art.draw_character(self, Vector2(500, 286), Art.hero_look(), "idle_right", int(time * 2.0))
	else:
		Art.draw_character(self, Vector2(x + 90, 286), Art.hero_look(),
			"walk_right" if arrival < 1.0 else "idle_right", int(time * 8.0))


## A morning sky over the city and the office tower with its entrance.
func _draw_city() -> void:
	if not Art.blit(self, "screens/morning_sky", Vector2.ZERO):
		_paint_sky()
	var drift := fmod(time * 3.0, 24.0)
	for i in CLOUDS.size():
		var cloud: Array = CLOUDS[i]
		var at := Vector2(roundf(cloud[0] + drift), cloud[1])
		if not Art.blit(self, "screens/morning_cloud", at, i):
			draw_rect(Rect2(at.x, at.y, cloud[2], 4), Color("ffc2a8", 0.28))
			draw_rect(Rect2(at.x + 14, at.y - 3, cloud[2] - 34, 3), Color("ffc2a8", 0.2))
	if not Art.blit(self, "screens/morning_city", Vector2.ZERO):
		_paint_street()
	if not Art.blit(self, "screens/morning_tower", Vector2(496, 160)):
		_draw_tower()


func _paint_sky() -> void:
	var dawn := [Color("14163a"), Color("1c1b44"), Color("28214e"), Color("382656"), Color("4c2d5c"),
		Color("653660"), Color("8a4562"), Color("b85c62"), Color("e08460"), Color("f6ac6a")]
	for i in dawn.size():
		draw_rect(Rect2(0, i * 27, 640, 27), dawn[i])
		if i > 0:  # a dithered step between two bands
			for column in 160:
				draw_rect(Rect2(column * 4 + (i % 2) * 2, i * 27 - 2, 2, 2), dawn[i])
	for i in 24:  # the last stars
		draw_rect(Rect2((i * 167) % 640, 8 + (i * 53) % 110, 1, 1), Color(1, 1, 1, 0.55))
	# the sun comes up behind the roofs
	draw_circle(Vector2(132, 232), 40, Color("ffd08a", 0.22))
	draw_circle(Vector2(132, 232), 27, Color("ffe2a0"))
	for stripe in 4:
		draw_rect(Rect2(102, 224 + stripe * 8, 60, 1 + stripe), Color("e08460"))


func _paint_street() -> void:
	for i in 17:  # far towers
		var height := 22 + (i * 29) % 46
		draw_rect(Rect2(i * 39 - 6, 268 - height, 30, height), Color("3d2a52"))
	for i in 12:  # near towers with a few lit windows
		var height := 30 + (i * 37) % 52
		var at := Vector2(i * 56, 268 - height)
		draw_rect(Rect2(at, Vector2(40, height)), Color("1c1a30"))
		draw_rect(Rect2(at, Vector2(40, 2)), Color("4a3a62"))
		draw_rect(Rect2(at + Vector2(18, -6), Vector2(3, 6)), Color("1c1a30"))
		for row in height / 12:
			for column in 4:
				if (i * 3 + row * 5 + column * 7) % 6 == 0:
					draw_rect(Rect2(at + Vector2(5 + column * 9, 7 + row * 11), Vector2(4, 5)), Color("ffcf7a", 0.75))
	# pavement, kerb and road
	draw_rect(Rect2(0, 268, 640, 48), Color("37344a"))
	for i in 21:
		draw_rect(Rect2(i * 32, 268, 1, 48), Color("2a2840"))
	draw_rect(Rect2(0, 268, 640, 2), Color("5a5474"))
	draw_rect(Rect2(0, 292, 640, 1), Color("2a2840"))
	draw_rect(Rect2(0, 316, 640, 3), Color("c9c9d6"))
	draw_rect(Rect2(0, 319, 640, 41), Color("1f1e2a"))
	for i in 11:
		draw_rect(Rect2(i * 64 + 10, 340, 30, 3), Color("d8d0a0", 0.8))
	# a street lamp and a bush in a tub
	draw_rect(Rect2(200, 214, 3, 78), Color("15131f"))
	draw_rect(Rect2(192, 210, 19, 6), Color("15131f"))
	draw_rect(Rect2(195, 216, 13, 3), Color("fff0c0"))
	draw_rect(Rect2(195, 292, 13, 4), Color("15131f"))
	draw_rect(Rect2(236, 300, 22, 14), Color("7a4a34"))
	for leaf in [[233, 290, 16, 11], [244, 286, 15, 15], [240, 296, 20, 6]]:
		draw_rect(Rect2(leaf[0], leaf[1], leaf[2], leaf[3]), Color("2f6a4c"))
		draw_rect(Rect2(leaf[0] + 2, leaf[1] + 2, 5, 2), Color("58a272"))


func _draw_tower() -> void:
	draw_rect(Rect2(498, 176, 142, 140), Color("15131f"))
	draw_rect(Rect2(500, 180, 140, 136), Color("4a4f63"))
	draw_rect(Rect2(496, 176, 144, 6), Color("7a819c"))
	draw_rect(Rect2(560, 164, 3, 12), Color("15131f"))
	draw_rect(Rect2(558, 160, 7, 5), Color("e63946"))
	for row in 3:
		for column in 4:
			var at := Vector2(508 + column * 32, 188 + row * 22)
			var lit: bool = (row + column) % 3 != 0
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(26, 18)), Color("23233a"))
			draw_rect(Rect2(at, Vector2(24, 16)), Color("ffd98a") if lit else Color("6a7492"))
			if lit and (row * 5 + column) % 4 == 1:  # somebody is already at the desk
				draw_rect(Rect2(at + Vector2(4, 9), Vector2(7, 7)), Color("4a3a52"))
				draw_rect(Rect2(at + Vector2(5, 5), Vector2(5, 4)), Color("4a3a52"))
			draw_rect(Rect2(at + Vector2(11, 0), Vector2(2, 16)), Color("23233a"))
			draw_rect(Rect2(at + Vector2(0, 3), Vector2(24, 1)), Color(1, 1, 1, 0.25))
	draw_rect(Rect2(528, 252, 60, 8), Color("8c1c30"))  # the canopy over the door
	for stripe in 6:
		draw_rect(Rect2(528 + stripe * 10, 260, 8, 3), Color("b8324a"))
	draw_rect(Rect2(536, 263, 44, 53), Color("15131f"))
	for door in [539, 560]:
		draw_rect(Rect2(door, 266, 17, 50), Color("40607a"))
		draw_rect(Rect2(door + 3, 269, 3, 40), Color(1, 1, 1, 0.22))
	draw_rect(Rect2(554, 290, 3, 6), Color("ffd23f"))
	draw_rect(Rect2(561, 290, 3, 6), Color("ffd23f"))
	draw_rect(Rect2(526, 314, 64, 4), Color("8d8d99"))
