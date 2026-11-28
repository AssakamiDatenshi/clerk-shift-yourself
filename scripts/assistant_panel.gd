extends Control
## The window of delegation (Q, or talk to the assistant): what he is doing now, how many
## assignments he can hold, and what the hero may hand over - his own papers, the errands
## colleagues are waiting to give - or take back. The day stands still while it is open.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const WIDTH := 452.0
const ROWS := 12        # the most options shown, "back" included

var office: Node
var menu: VBoxContainer


static func open(owner_office: Node) -> Control:
	var window: Control = load("res://scripts/assistant_panel.gd").new()
	window.office = owner_office
	owner_office.ui.add_child(window)
	window._build()
	return window


func _build() -> void:
	size = Vector2(640, 360)
	var helper: RefCounted = office.assistant
	var options := _options()
	var doing := _doing()
	var doing_height := UI.text_height(doing, WIDTH - 24)
	var list_height := options.size() * 16.0 + options.size()
	var height := 46.0 + doing_height + list_height + 22.0
	var at := Vector2(floorf((640.0 - WIDTH) / 2.0), floorf(maxf(4.0, (360.0 - height) / 2.0)))
	UI.rect(self, Vector2.ZERO, size, Color(0, 0, 0, 0.45))
	UI.window(self, at, Vector2(WIDTH, height))
	UI.label(self, Texts.t("assistant.title", {"name": helper.info["name"]}), at + Vector2(12, 8),
		Vector2(WIDTH - 24, 12), 11, UITheme.accent())
	UI.label(self, Texts.t("assistant.load", {"k": helper.queue.size(), "n": helper.capacity()}),
		at + Vector2(12, 8), Vector2(WIDTH - 24, 12), 11,
		UITheme.BAD if helper.is_full() else UITheme.GOOD, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.label(self, doing, at + Vector2(12, 24), Vector2(WIDTH - 24, doing_height), 11, UITheme.TEXT)
	menu = ChoiceMenu.new()
	add_child(menu)
	menu.position = at + Vector2(8, 32 + doing_height)
	menu.size = Vector2(WIDTH - 16, 0)
	menu.setup(options, 11, 5)
	UI.keys(self, Vector2(at.x, at.y + height - 17), WIDTH, [[Texts.t("keys.updown"), Texts.t("keys.select")],
		[Texts.t("keys.action"), Texts.t("keys.choose")], [Texts.t("keys.esc"), Texts.t("keys.back")]])


## What he is doing right now, in a line.
func _doing() -> String:
	var helper: RefCounted = office.assistant
	if helper.queue.is_empty():
		return Texts.t("assistant.idle")
	var task: Dictionary = helper.queue[0]
	var key := "assistant.fetching" if task.has("pickup") else "assistant.working" if helper.working \
		else "assistant.walking"
	return Texts.t(key, {"title": office.tasks.title(task), "left": roundi(task["time_left"])})


func _options() -> Array:
	var helper: RefCounted = office.assistant
	var tasks: RefCounted = office.tasks
	var result: Array = []
	for task in helper.queue:
		var need: float = helper.backlog(office, task)[0] + helper.estimate(task, helper.backlog(office, task)[1],
			"", office)[0]
		result.append({"text": _line("assistant.take_back", task, need), "call": _take_back.bind(task)})
	var free: Array = helper.backlog(office)
	var candidates: Array = []
	for task in tasks.delegatable():
		var from := "hero" if tasks.active.has(task) else str(task["giver"])
		var need: float = free[0] + helper.estimate(task, free[1], from, office)[0]
		candidates.append([task, from, need])
	# the hero's own papers first, then the errands he can still make in time
	candidates.sort_custom(func(a, b):
		if (a[1] == "hero") != (b[1] == "hero"):
			return a[1] == "hero"
		return a[2] - float(a[0]["time_left"]) < b[2] - float(b[0]["time_left"]))
	for entry in candidates:
		if result.size() >= ROWS - 1:
			break
		var key := "assistant.hand" if entry[1] == "hero" else "assistant.send"
		result.append({"text": _line(key, entry[0], entry[2]), "enabled": not helper.is_full(),
			"call": _give.bind(entry[0])})
	result.append({"text": Texts.t("common.back"), "call": _close})
	return result


func _line(key: String, task: Dictionary, need: float) -> String:
	var seconds := roundi(task["time_left"])
	var verdict := Texts.t("assistant.in_time" if need <= float(task["time_left"]) else "assistant.late_risk",
		{"need": roundi(need), "left": seconds})
	return Texts.t(key, {"type": Texts.t("assistant.types." + str(task["type"])),
		"who": office.tasks.person(task["giver"]).get("name", ""), "verdict": verdict})


func _give(task: Dictionary) -> void:
	office.give_to_assistant(task)
	_again()


func _take_back(task: Dictionary) -> void:
	if not office.take_from_assistant(task):
		Sound.play("fail")
	_again()


## The window is built anew with what has changed.
func _again() -> void:
	var window: Control = load("res://scripts/assistant_panel.gd").open(office)
	if menu:
		window.menu.index = clampi(menu.index, 0, window.menu.options.size() - 1)
		window.menu._refresh()
	office.modal = window
	_close()


func _close() -> void:
	hide()
	queue_free()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.is_action("pause") or event.is_action("assistant")):
		get_viewport().set_input_as_handled()
		_close()
