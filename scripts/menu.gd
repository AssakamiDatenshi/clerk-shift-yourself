extends Control
## The title screen: the neon lettering over the living night city and the main menu, in the
## middle of the picture, every option on a plate of the same size.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const HelpWindow := preload("res://scripts/help_window.gd")
const Backdrop := preload("res://scripts/menu_backdrop.gd")
const Logo := preload("res://scripts/logo.gd")
const WIDTH := 208.0        # every option is this wide,
const ROW := 22.0           # this high
const GAP := 5              # and this far from the next one
const TOP := 134.0
const LETTERS := 13


func _ready() -> void:
	Sound.ambience("")      # the music of the menu screens starts by itself (Sound)
	# below this size an integer-scaled picture would not fit into the window
	get_window().min_size = Vector2i(640, 360)
	add_child(Backdrop.new())
	var logo: Control = Logo.new()
	add_child(logo)
	logo.position = Vector2(floorf((640.0 - logo.size.x) / 2.0), 12)
	UI.slide_in(logo, 0.05, Vector2(0, -110))
	var subtitle := UI.label(self, Texts.t("menu.subtitle"), Vector2(0, 108), Vector2(640, 12), 11,
		Color("a8f0ff"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(subtitle)
	UI.slide_in(subtitle, 0.35)
	var options: Array = [{"text": Texts.t("menu.new_game"), "call": func(): GameState.go("difficulty")}]
	var saved := SaveManager.has_save()
	if saved:
		options.append({"text": Texts.t("menu.continue"), "call": _continue})
	options.append({"text": Texts.t("menu.help"), "call": func(): HelpWindow.open(self)})
	options.append({"text": Texts.t("menu.stats"), "call": func(): GameState.go("stats")})
	options.append({"text": Texts.t("menu.settings"), "call": func():
		SettingsMenu.open(self, func(): GameState.go("menu"), true)})
	options.append({"text": Texts.t("menu.quit"), "call": Sound.quit_game})
	var menu := ChoiceMenu.new()
	menu.centered = true
	menu.even = true
	add_child(menu)
	menu.position = Vector2(floorf((640.0 - WIDTH) / 2.0), TOP)
	menu.size = Vector2(WIDTH, 0)
	menu.setup(options, LETTERS, int(ROW) - Art.text_size(LETTERS), GAP)
	if saved:  # going on with the run is the likeliest wish
		menu.index = 1
		menu._refresh()
	UI.slide_in(menu, 0.2, Vector2(0, 40))
	UI.keys(self, Vector2(0, 343), 640, [[Texts.t("keys.updown"), Texts.t("keys.select")],
		[Texts.t("keys.action"), Texts.t("keys.choose")], [Texts.t("keys.move"), Texts.t("keys.walk")],
		[Texts.t("keys.esc"), Texts.t("keys.pause")], [Texts.t("keys.sound"), Texts.t("keys.mute")]])


func _continue() -> void:
	if SaveManager.load_run():
		GameState.go("morning")
