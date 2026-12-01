extends RefCounted
## The "Settings" window of the main menu and the pause menus.

const Dialog := preload("res://scripts/dialog.gd")
const Hints := preload("res://scripts/feedback_hints.gd")
const VOLUME_STEP := 10   # percent per press of left or right on a volume line


## owner: the node that shows the window; if it has a "modal" variable (office, street) the
## window is stored there so that the game waits. back is called when the window is closed
## with "Back" or Esc. The language can only be switched from the main menu (screens read
## texts when built).
static func open(owner: Node, back: Callable, with_language: bool = false, selected: int = 0) -> Control:
	var rows: Array = [   # [text, what it switches, what left/right do (optional)]
		[Effects.menu_text(), Effects.toggle],
		[Sound.mute_text(), Sound.toggle_mute],
		[Sound.volume_text(), Sound.cycle_volume, func(step: int) -> String:
			Sound.set_volume(Sound.volume + VOLUME_STEP * step)
			return Sound.volume_text()],
		[Sound.music_text(), Sound.cycle_music, func(step: int) -> String:
			Sound.set_music_volume(Sound.music_volume + VOLUME_STEP * step)
			return Sound.music_text()],
		[Texts.t("settings.fullscreen_on" if Config.get_value("fullscreen") else "settings.fullscreen_off"),
			func(): Config.set_value("fullscreen", not Config.get_value("fullscreen"))],
		[Texts.t("settings.blood_on" if Config.get_value("blood") else "settings.blood_off"),
			func(): Config.set_value("blood", not Config.get_value("blood"))],
		[Texts.t("settings.shake_on" if Config.get_value("screen_shake") else "settings.shake_off"),
			Effects.toggle_setting.bind("screen_shake")],
		[Texts.t("settings.bright_on" if Config.get_value("bright_effects") else "settings.bright_off"),
			Effects.toggle_setting.bind("bright_effects")],
		[Texts.t("settings.debug_on" if Config.get_value("debug_panel") else "settings.debug_off"),
			func(): Config.set_value("debug_panel", not Config.get_value("debug_panel"))],
		[Texts.t("settings.hints_fresh" if Hints.memory().is_empty() else "settings.hints_reset"),
			Hints.forget_all],
	]
	if with_language:
		rows.append([Texts.t("settings.language", {"name": Texts.t("settings.language_name")}),
			func(): Texts.set_language("ru" if Texts.language == "en" else "en")])
	var options: Array = []
	for i in rows.size():
		var switch: Callable = rows[i][1]
		options.append({"text": rows[i][0], "call": func():
			switch.call()
			open(owner, back, with_language, i)})
		if rows[i].size() > 2:
			options[-1]["adjust"] = rows[i][2]
	options.append({"text": Texts.t("common.back"), "call": back})
	var window := Dialog.open(owner, Texts.t("settings.title"), "", options)
	var menu: Node = window.find_children("*", "VBoxContainer", true, false)[0]
	menu.index = clampi(selected, 0, options.size() - 1)
	menu._refresh()
	var escape := Escape.new()
	escape.menu = menu
	window.add_child(escape)
	if "modal" in owner:
		owner.modal = window
	return window


## Esc in the window is "Back". The key goes no further, so it cannot open the pause menu
## a second time.
class Escape extends Node:
	var menu: Node

	## The M key works while the window is open: the line about the sound follows it.
	func _process(_delta: float) -> void:
		if menu.options[1]["text"] != Sound.mute_text():
			menu.options[1]["text"] = Sound.mute_text()
			menu._refresh()

	func _input(event: InputEvent) -> void:
		if not (event is InputEventKey) or not event.pressed or event.echo or not event.is_action("pause") \
				or menu.get_parent().is_queued_for_deletion():
			return
		get_viewport().set_input_as_handled()
		menu.index = menu.options.size() - 1
		menu.choose()
