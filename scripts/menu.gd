extends Control
## The title screen: the logo over the living night city and the main menu.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const Backdrop := preload("res://scripts/title_backdrop.gd")
const Logo := preload("res://scripts/logo.gd")
const LEFT := 52.0
const WIDTH := 248.0        # width of the list of options
const TOP := 128.0


func _ready() -> void:
	Sound.ambience("")
	# below this size an integer-scaled picture would not fit into the window
	get_window().min_size = Vector2i(640, 360)
	var backdrop := Backdrop.new()
	backdrop.office = true
	add_child(backdrop)
	var logo: Control = Logo.new()
	add_child(logo)
	logo.position = Vector2(floorf((640.0 - logo.size.x) / 2.0), 16)
	UI.slide_in(logo, 0.05, Vector2(0, -90))
	var subtitle := UI.label(self, Texts.t("menu.subtitle"), Vector2(0, 92), Vector2(640, 12), 11,
		Color("8fe8ff"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(subtitle)
	UI.slide_in(subtitle, 0.35)
	var options: Array = [{"text": Texts.t("menu.new_game"), "call": func(): GameState.go("difficulty")}]
	var saved := SaveManager.has_save()
	if saved:
		options.append({"text": Texts.t("menu.continue"), "call": _continue})
	options.append({"text": Texts.t("menu.stats"), "call": func(): GameState.go("stats")})
	options.append({"text": Texts.t("menu.settings"), "call": func():
		SettingsMenu.open(self, func(): GameState.go("menu"), true)})
	options.append({"text": Texts.t("menu.quit"), "call": Sound.quit_game})
	var height := options.size() * 28.0 + 12.0
	var window := UI.window(self, Vector2(LEFT - 9, TOP), Vector2(WIDTH + 18, height + 4))
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(LEFT, TOP + 8)
	menu.size = Vector2(WIDTH, 0)
	menu.setup(options, 15)
	if saved:  # going on with the run is the likeliest wish
		menu.index = 1
		menu._refresh()
	for part in [window, menu]:
		if Effects.on("transitions"):
			var home: Vector2 = part.position
			part.position = home + Vector2(-320, 0)
			var tween := create_tween()
			tween.tween_interval(0.12)
			tween.tween_property(part, "position", home, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# how to play, as short as it gets, and the keys
	UI.plate(self, Vector2(40, 309), Vector2(560, 30))
	UI.label(self, Texts.t("menu.howto"), Vector2(48, 312), Vector2(544, 26), 11, UITheme.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.keys(self, Vector2(0, 343), 640, [[Texts.t("keys.updown"), Texts.t("keys.select")],
		[Texts.t("keys.action"), Texts.t("keys.choose")], [Texts.t("keys.move"), Texts.t("keys.walk")],
		[Texts.t("keys.esc"), Texts.t("keys.pause")], [Texts.t("keys.sound"), Texts.t("keys.mute")]])


func _continue() -> void:
	if SaveManager.load_run():
		GameState.go("morning")
