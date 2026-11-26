extends Control
## Main menu.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const STREET_Y := 286.0     # the skyline stands here; the how-to-play strip is below
const WIDTH := 220.0        # width of the list of options
const ROW := 26.0           # height of one option

var time := 0.0


func _ready() -> void:
	Sound.ambience("")
	# below this size an integer-scaled picture would not fit into the window
	get_window().min_size = Vector2i(640, 360)
	var title := UI.label(self, Texts.t("menu.title"), Vector2(0, 26), Vector2(640, 56), 48, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	var subtitle := UI.label(self, Texts.t("menu.subtitle"), Vector2(0, 88), Vector2(640, 14), 11, UI.DIM,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(subtitle)
	var options: Array = []
	if SaveManager.has_save():
		options.append({"text": Texts.t("menu.continue"), "call": _continue})
	options.append({"text": Texts.t("menu.new_game"), "call": func(): GameState.go("name_input")})
	options.append({"text": Texts.t("menu.stats"), "call": func(): GameState.go("stats")})
	options.append({"text": Texts.t("menu.settings"), "call": func():
		SettingsMenu.open(self, func(): GameState.go("menu"), true)})
	options.append({"text": Texts.t("menu.quit"), "call": Sound.quit_game})
	var left := (640.0 - WIDTH) / 2.0
	UI.panel(self, Vector2(left, 114), Vector2(WIDTH, options.size() * ROW + 10.0))
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(left, 119)
	menu.size = Vector2(WIDTH, 0)
	menu.setup(options, 15)
	# how to play, as short as it gets
	UI.rect(self, Vector2(0, STREET_Y + 2), Vector2(640, 360 - STREET_Y - 2), Color(0.04, 0.04, 0.07))
	UI.label(self, Texts.t("menu.howto"), Vector2(10, STREET_Y + 10), Vector2(620, 26), 11, UI.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("menu.hint"), Vector2(10, 340), Vector2(620, 14), 11, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)


func _continue() -> void:
	if SaveManager.load_run():
		GameState.go("morning")


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	# night skyline placeholder
	for i in 16:
		var height := 40 + (i * 53) % 90
		draw_rect(Rect2(i * 40, STREET_Y - height, 36, height), Color(0.09, 0.07, 0.18))
		for w in 12:
			var lit := (i * 7 + w * 3 + int(time * 0.7)) % 5 == 0
			var y := STREET_Y - height + 6 + int(w / 3.0) * 12
			if y < STREET_Y - 8:
				draw_rect(Rect2(i * 40 + 5 + (w % 3) * 10, y, 5, 6),
					Color(1, 0.8, 0.4, 0.5) if lit else Color(0.2, 0.15, 0.3))
	draw_rect(Rect2(0, STREET_Y, 640, 2), Color(1.0, 0.2, 0.7))
