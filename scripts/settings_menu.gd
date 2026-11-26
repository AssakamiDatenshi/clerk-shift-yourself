extends RefCounted
## The "Settings" window of the main menu and the pause menus.

const Dialog := preload("res://scripts/dialog.gd")


## owner: the node that shows the window; if it has a "modal" variable (office, street) the
## window is stored there so that the game waits. back is called when the window is closed.
## The language can only be switched from the main menu (screens read texts when built).
static func open(owner: Node, back: Callable, with_language: bool = false, selected: int = 0) -> Control:
	var options: Array = [
		{"text": Effects.menu_text(), "call": func():
			Effects.toggle()
			_reopen(owner, back, with_language, 0)},
		{"text": Sound.mute_text(), "call": func():
			Sound.toggle_mute()
			_reopen(owner, back, with_language, 1)},
		{"text": Sound.volume_text(), "call": func():
			Sound.cycle_volume()
			_reopen(owner, back, with_language, 2)},
	]
	if with_language:
		options.append({"text": Texts.t("settings.language", {"name": Texts.t("settings.language_name")}),
			"call": func():
				Texts.set_language("ru" if Texts.language == "en" else "en")
				_reopen(owner, back, with_language, 3)})
	options.append({"text": Texts.t("common.back"), "call": back})
	var window := Dialog.open(owner, Texts.t("settings.title"), "", options)
	var menu := window.find_children("*", "VBoxContainer", true, false)[0]
	menu.index = clampi(selected, 0, options.size() - 1)
	menu._refresh()
	if "modal" in owner:
		owner.modal = window
	return window


static func _reopen(owner: Node, back: Callable, with_language: bool, selected: int) -> void:
	open(owner, back, with_language, selected)
