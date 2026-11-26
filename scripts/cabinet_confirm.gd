extends Node
## "Are you sure?" before anything that takes money: «No» comes first and is selected, Esc
## means no. The same node lets Esc leave any dialog.

const Dialog := preload("res://scripts/dialog.gd")

var dialog: Control
var back: Callable


## "Buy <item> for <price>?" Returns the window (it carries the meta "confirm").
static func buy(parent: Node, item: String, price: int, yes: Callable, no: Callable = Callable()) -> Control:
	return ask(parent, Texts.t("cabinet.confirm.buy", {"item": item, "n": price}),
		Texts.t("cabinet.confirm.yes"), yes, no)


## The same with a question of its own.
static func ask(parent: Node, question: String, yes_text: String, yes: Callable,
		no: Callable = Callable()) -> Control:
	var window := Dialog.open(parent, Texts.t("cabinet.confirm.title"), question, [
		{"text": Texts.t("cabinet.confirm.no"), "call": no},
		{"text": yes_text, "call": yes}])
	window.set_meta("confirm", true)
	escape(window, no)
	return window


## Esc closes the dialog and calls "action" (which may be empty).
static func escape(window: Control, action: Callable = Callable()) -> void:
	var listener: Node = load("res://scripts/cabinet_confirm.gd").new()
	listener.dialog = window
	listener.back = action
	window.add_child(listener)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action("pause") \
			and not dialog.is_queued_for_deletion() and dialog.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		Sound.play("click")
		dialog._pick(back)
