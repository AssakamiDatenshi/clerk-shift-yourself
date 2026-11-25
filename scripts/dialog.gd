extends Control
## Modal window with a title, a text and options. Closes itself before running an option.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const WIDTH := 460.0

signal closed


## options: see choice_menu.gd. An option without "call" just closes the window.
static func open(parent: Node, title: String, body: String, options: Array) -> Control:
	var dialog: Control = load("res://scripts/dialog.gd").new()
	parent.add_child(dialog)
	dialog._build(title, body, options)
	return dialog


func _build(title: String, body: String, options: Array) -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	UI.rect(self, Vector2.ZERO, size, Color(0, 0, 0, 0.6))
	var body_lines := 0
	if not body.is_empty():
		for line in body.split("\n"):
			body_lines += 1 + int(line.length() / 70.0)
	var body_height := body_lines * 15.0
	var height := 48.0 + body_height + options.size() * 17.0
	var origin := Vector2((640 - WIDTH) / 2.0, maxf(4.0, (360 - height) / 2.0))
	UI.rect(self, origin - Vector2(2, 2), Vector2(WIDTH + 4, height + 4), UI.ACCENT.darkened(0.35))
	UI.rect(self, origin, Vector2(WIDTH, height), Color(0.07, 0.07, 0.11))
	UI.label(self, title, origin + Vector2(12, 8), Vector2(WIDTH - 24, 18), 13, UI.ACCENT)
	UI.label(self, body, origin + Vector2(12, 30), Vector2(WIDTH - 24, body_height), 10)
	var wrapped: Array = []
	for option in options:
		var copy: Dictionary = option.duplicate()
		copy["call"] = _pick.bind(option.get("call", Callable()))
		wrapped.append(copy)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = origin + Vector2(12, 36 + body_height)
	menu.size = Vector2(WIDTH - 24, 0)
	menu.setup(wrapped, 11)


func _pick(callback: Callable) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	closed.emit()
	if callback.is_valid():
		callback.call()
