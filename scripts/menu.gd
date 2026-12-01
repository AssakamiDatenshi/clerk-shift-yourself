extends Control
## The title screen: the neon lettering over the living night city, the main menu in a window
## on the left (the layout of the first title screen), the hero's window on the right and how
## to play in a line at the bottom.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const HelpWindow := preload("res://scripts/help_window.gd")
const Backdrop := preload("res://scripts/menu_backdrop.gd")
const Logo := preload("res://scripts/logo.gd")
const Catalog := preload("res://scripts/catalog.gd")
const LEFT := 52.0
const WIDTH := 248.0        # width of the list of options
const TOP := 126.0
const BOTTOM := 304.0       # the window ends above the line of how to play


func _ready() -> void:
	Sound.ambience("")      # the music of the menu screens starts by itself (Sound)
	# below this size an integer-scaled picture would not fit into the window
	get_window().min_size = Vector2i(640, 360)
	add_child(Backdrop.new())
	var logo: Control = Logo.new()
	add_child(logo)
	logo.position = Vector2(floorf((640.0 - logo.size.x) / 2.0), 8)
	UI.slide_in(logo, 0.05, Vector2(0, -110))
	var subtitle := UI.label(self, Texts.t("menu.subtitle"), Vector2(0, 106), Vector2(640, 12), 11,
		Color("a8f0ff"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(subtitle)
	UI.slide_in(subtitle, 0.35)
	var options: Array = [{"text": Texts.t("menu.new_game"), "call": func(): GameState.go("difficulty")}]
	var saved := SaveManager.has_save()
	if saved:
		options.append({"text": Texts.t("menu.continue"), "call": _continue})
	options.append({"text": Texts.t("menu.help"), "call": func(): HelpWindow.open(self)})
	options.append({"text": Texts.t("tutorial.menu"), "call": _tutorial})
	options.append({"text": Texts.t("catalog.open"), "call": func():
		Catalog.open(self, "cars", Callable(), "", Callable(), true)})
	options.append({"text": Texts.t("menu.stats"), "call": func(): GameState.go("stats")})
	options.append({"text": Texts.t("menu.settings"), "call": func():
		SettingsMenu.open(self, func(): GameState.go("menu"), true)})
	if not OS.has_feature("web"):   # a browser tab cannot be closed by the game: it would freeze
		options.append({"text": Texts.t("menu.quit"), "call": Sound.quit_game})
	var menu := ChoiceMenu.new()
	menu.centered = true
	menu.position = Vector2(LEFT, TOP + 8)
	menu.size = Vector2(WIDTH, 0)
	# the largest letters that let every option fit into the window
	# (a row is its letters plus "pad", one pixel between rows; tighter rows before smaller letters)
	var letters := 15
	var pad := 5
	while options.size() * (Art.text_size(letters) + pad + 1) > BOTTOM - TOP - 16:
		if pad > 0:
			pad -= 1
		elif letters > 11:
			letters -= 1
		else:
			break
	var window := UI.window(self, Vector2(LEFT - 9, TOP),
		Vector2(WIDTH + 18, options.size() * (Art.text_size(letters) + pad + 1) + 14))
	add_child(menu)
	menu.setup(options, letters, pad, 1)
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


## The tutorial from the main menu: it starts in the game played next, the saved one if there
## is one, a new one otherwise.
func _tutorial() -> void:
	Config.set_value("tutorial_next", true)
	if SaveManager.has_save():
		_continue()
	else:
		GameState.go("difficulty")
