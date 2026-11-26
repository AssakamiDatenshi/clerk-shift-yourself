extends VBoxContainer
## Vertical list of options: arrows/WASD to move, action key or mouse to choose.
## Option: {"text": String, "call": Callable, "enabled": bool (optional)}
## "centered" and "mouse_only" are set before setup().

const UI := preload("res://scripts/ui.gd")

var options: Array = []
var index := 0
var rows: Array = []
var centered := false    # rows are centred in the width of the list
var mouse_only := false  # the keyboard belongs to somebody else (a text field)


func setup(new_options: Array, font_size: int = 11) -> void:
	options = new_options
	add_theme_constant_override("separation", 1)
	var width := size.x
	for i in options.size():
		var row := UI.label(self, "", Vector2.ZERO, Vector2.ZERO, font_size,
			UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT)
		row.custom_minimum_size = Vector2(width, Art.text_size(font_size) + 3)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_entered.connect(_hover.bind(i))
		row.gui_input.connect(_clicked.bind(i))
		rows.append(row)
	index = 0
	while index < options.size() - 1 and not _enabled(index):
		index += 1
	_refresh()


func _enabled(i: int) -> bool:
	return options[i].get("enabled", true)


func _refresh() -> void:
	for i in rows.size():
		var selected: bool = i == index
		if centered:
			rows[i].text = ("> %s <" if selected else "%s") % str(options[i]["text"])
		else:
			rows[i].text = ("> " if selected else "   ") + str(options[i]["text"])
		var color := UI.ACCENT if selected else UI.TEXT
		if not _enabled(i):
			color = UI.DIM.darkened(0.2)
		rows[i].add_theme_color_override("font_color", color)


func _move(step: int) -> void:
	if options.is_empty():
		return
	for _i in options.size():
		index = wrapi(index + step, 0, options.size())
		if _enabled(index):
			break
	Sound.play("click")
	_refresh()


func choose() -> void:
	if index < options.size() and _enabled(index):
		Sound.play("click")
		options[index]["call"].call()


func _hover(i: int) -> void:
	if _enabled(i):
		index = i
		_refresh()


func _clicked(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		rows[i].accept_event()
		if _enabled(i):
			index = i
			_refresh()
			choose()


func _input(event: InputEvent) -> void:
	if mouse_only or not (event is InputEventKey) or not event.pressed or event.echo or not is_visible_in_tree():
		return
	if event.is_action("move_up"):
		get_viewport().set_input_as_handled()
		_move(-1)
	elif event.is_action("move_down"):
		get_viewport().set_input_as_handled()
		_move(1)
	elif event.is_action("action"):
		get_viewport().set_input_as_handled()
		choose()
