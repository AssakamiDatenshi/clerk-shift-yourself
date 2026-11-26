extends Control
## Morning: the hero arrives at work and hears the news. News slides in line by line; the
## announcement of a disappearance comes as a red banner. Nothing violent is shown.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const LINE := 22.0

var time := 0.0
var alarm_y := -1.0       # where the announcement banner is, -1 if there is none
var alarm_delay := 0.0


func _ready() -> void:
	Sound.ambience("office")
	var run: Dictionary = GameState.run
	var title := UI.label(self, Texts.t("morning.title", {"n": run["day"]}), Vector2(0, 22), Vector2(640, 28), 20,
		UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.slide_in(title, 0.0, Vector2(0, -20))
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
	var y := 66.0
	for i in lines.size():
		var alarm: bool = lines[i] == run.get("alarm", "")
		if alarm:
			y += 6.0
			alarm_y = y
			alarm_delay = 0.15 + i * 0.22
		var line := UI.label(self, lines[i], Vector2(40, y), Vector2(560, 14), 11,
			Color.WHITE if alarm else UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		line.z_index = 1
		UI.slide_in(line, 0.15 + i * 0.22, Vector2(-60 if alarm else 0, 0 if alarm else 10))
		y += LINE + (6.0 if alarm else 0.0)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(270, 242)
	menu.size = Vector2(120, 0)
	menu.setup([{"text": Texts.t("morning.go"), "call": proceed}], 14)
	if alarm_y >= 0.0:
		Sound.play("fail")


func proceed() -> void:
	GameState.go(GameState.after_morning())


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	# a morning sky behind the office tower
	for i in 9:
		draw_rect(Rect2(0, i * 30, 640, 30), Color("1b1b3a").lerp(Color("5a3a52"), i / 8.0))
	for i in 12:
		var height := 30 + (i * 37) % 60
		draw_rect(Rect2(i * 56, 268 - height, 40, height), Color("1c1a30"))
	draw_rect(Rect2(0, 268, 640, 92), Color("2b2b35"))
	draw_rect(Rect2(0, 316, 640, 3), Color("c9c9d6"))
	draw_rect(Rect2(500, 180, 140, 136), Color("4a4f63"))
	for row in 3:
		for column in 4:
			draw_rect(Rect2(508 + column * 32, 188 + row * 24, 22, 16), Color("ffd98a" if (row + column) % 3 else "6a7492"))
	draw_rect(Rect2(540, 262, 34, 54), Color("12131a"))
	if alarm_y >= 0.0:
		var arrived := clampf((time - alarm_delay) * 3.0, 0.0, 1.0) if Effects.on("transitions") else 1.0
		var width := 640.0 * arrived
		var pulse := 0.5 + 0.5 * sin(time * 6.0) if Effects.on("ui_animations") else 1.0
		draw_rect(Rect2(0, alarm_y - 5, width, 24), Color("7a0d18", 0.95))
		draw_rect(Rect2(0, alarm_y - 7, width, 2), Color("ff3040", 0.5 + 0.5 * pulse))
		draw_rect(Rect2(0, alarm_y + 19, width, 2), Color("ff3040", 0.5 + 0.5 * pulse))
		for i in int(width / 24.0):  # warning stripes at the edges
			if i < 2 or i > 24:
				draw_rect(Rect2(i * 24 + 4, alarm_y - 2, 8, 18), Color("ff3040", 0.35))
	var arrival := minf(1.0, time / 2.0)
	var x := lerpf(-110.0, 400.0, arrival)
	var run: Dictionary = GameState.run
	if int(run["car"]) > 0:
		var rattle := Vector2(0, (int(time * 20.0) % 2) * 2) if int(run["car"]) == 1 else Vector2.ZERO
		if int(run["car"]) == 1 and Effects.on("particles"):  # smoke from the old Lada
			for i in 5:
				var age := fmod(time * 1.5 + i * 0.2, 1.0)
				draw_circle(Vector2(x - 6 - age * 40, 306 - age * 14), 3 + age * 6, Color(0.7, 0.7, 0.75, 0.5 * (1 - age)))
		Art.draw_car(self, Vector2(x, 316) + rattle, int(run["car"]), run["car_model"])
		if arrival >= 1.0:
			Art.draw_character(self, Vector2(500, 286), Art.hero_look(), "idle_right", int(time * 2.0))
	else:
		Art.draw_character(self, Vector2(x + 90, 286), Art.hero_look(),
			"walk_right" if arrival < 1.0 else "idle_right", int(time * 8.0))
