extends Control
## Main menu.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")

var time := 0.0


func _ready() -> void:
	Sound.ambience("")
	UI.label(self, Texts.t("menu.title"), Vector2(0, 40), Vector2(640, 60), 48, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("menu.subtitle"), Vector2(0, 106), Vector2(640, 20), 12, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("menu.hint"), Vector2(0, 340), Vector2(640, 16), 9, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var options: Array = []
	if SaveManager.has_save():
		options.append({"text": Texts.t("menu.continue"), "call": _continue})
	options.append({"text": Texts.t("menu.new_game"), "call": func(): GameState.go("name_input")})
	options.append({"text": Texts.t("menu.stats"), "call": func(): GameState.go("stats")})
	options.append({"text": Texts.t("menu.settings"), "call": func():
		SettingsMenu.open(self, func(): GameState.go("menu"), true)})
	options.append({"text": Texts.t("menu.quit"), "call": func(): get_tree().quit()})
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(190, 150)
	menu.size = Vector2(300, 0)
	menu.setup(options, 15)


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
		draw_rect(Rect2(i * 40, 330 - height, 36, height), Color(0.09, 0.07, 0.18))
		for w in 12:
			var lit := (i * 7 + w * 3 + int(time * 0.7)) % 5 == 0
			var y := 330 - height + 6 + int(w / 3.0) * 12
			if y < 322:
				draw_rect(Rect2(i * 40 + 5 + (w % 3) * 10, y, 5, 6),
					Color(1, 0.8, 0.4, 0.5) if lit else Color(0.2, 0.15, 0.3))
	draw_rect(Rect2(0, 330, 640, 2), Color(1.0, 0.2, 0.7))
