extends RefCounted
## The "How to play" window of the main menu and the office pause: the keys and the rules in
## a few lines.

const Dialog := preload("res://scripts/dialog.gd")
const Confirm := preload("res://scripts/cabinet_confirm.gd")


## owner: the node that shows the window; if it has a "modal" variable (office) the window is
## stored there so that the game waits. back (may be empty) is called on "Back" or Esc.
static func open(owner: Node, back: Callable = Callable()) -> Control:
	var window := Dialog.open(owner, Texts.t("help.title"), Texts.t("help.text", {
		"max": Balance.MAX_WARNINGS, "a": _time(Balance.LUNCH_START), "b": _time(Balance.LUNCH_END)}),
		[{"text": Texts.t("common.back"), "call": back}])
	Confirm.escape(window, back)
	if "modal" in owner:
		owner.modal = window
	return window


## Game minutes as "13:00".
static func _time(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]
