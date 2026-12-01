extends VBoxContainer
## Vertical list of options: arrows/WASD to move, action key or mouse to choose.
## Option: {"text": String, "call": Callable, "enabled": bool (optional),
## "adjust": Callable (optional; left/right call it with -1 or 1 and show the text it returns,
## a slider such as a volume)}
## "centered" and "mouse_only" are set before setup(). The selected line carries a lit bar
## that glides to it.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const INDENT := 14.0       # room for the marker left of an option
const PADDING := 5         # a row is this much higher than its letters

var options: Array = []
var index := 0
var rows: Array = []
var centered := false    # rows are centred in the width of the list
var mouse_only := false  # the keyboard belongs to somebody else (a text field)
var even := false        # every row on a plate of the full width (the main menu)
var _letters := 11
var _bar := Rect2()      # the lit bar as drawn now
var _time := 0.0
var _nudge := 0.0        # a short kick after a choice that cannot be made


## Height one option takes in a list "width" wide.
static func row_height(text: String, width: float, font_size: int = 11, padding: int = PADDING) -> float:
	var letters: int = Art.text_size(font_size)
	if Art.text_width(text, font_size) <= width - INDENT - 6.0:
		return letters + padding
	return UI.text_height(text, width - INDENT - 6.0, font_size) + padding


func setup(new_options: Array, font_size: int = 11, padding: int = PADDING, gap: int = 1) -> void:
	options = new_options
	_letters = Art.text_size(font_size)
	add_theme_constant_override("separation", gap)
	var width := size.x
	for i in options.size():
		var text := str(options[i]["text"])
		var height := row_height(text, width, font_size, padding)
		var wraps := height > _letters + padding
		var row := UI.label(self, "", Vector2.ZERO, Vector2.ZERO, font_size,
			UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT)
		if wraps:
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.custom_minimum_size = Vector2(width, height)
		var style := StyleBoxEmpty.new()
		if not centered:
			style.content_margin_left = INDENT
		row.add_theme_stylebox_override("normal", style)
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
		rows[i].text = str(options[i]["text"])
		var color := UITheme.TEXT
		if i == index:
			color = Color.WHITE
		if not _enabled(i):
			color = Color("6d6a82")
		rows[i].add_theme_color_override("font_color", color)
	queue_redraw()


## Where the bar of the selected row belongs.
func _target() -> Rect2:
	if index >= rows.size():
		return Rect2()
	var row: Label = rows[index]
	if not centered or even:
		return Rect2(row.position, row.size)
	var wide := minf(row.size.x, Art.text_width(row.text, _letters) + 44.0)
	return Rect2(row.position + Vector2(floorf((row.size.x - wide) / 2.0), 0), Vector2(wide, row.size.y))


func _process(delta: float) -> void:
	_time += delta
	_nudge = maxf(0.0, _nudge - delta * 4.0)
	var target := _target()
	if _bar.size == Vector2.ZERO or not Effects.on("ui_animations"):
		_bar = target
	else:
		var glide := 1.0 - exp(-delta * 24.0)
		_bar = Rect2(_bar.position.lerp(target.position, glide), _bar.size.lerp(target.size, glide))
	queue_redraw()


func _draw() -> void:
	if even:
		for row: Label in rows:
			UITheme.plate(self, Rect2(row.position, row.size), Color(UITheme.accent(), 0.4))
	if _bar.size.y <= 0.0 or index >= options.size() or not _enabled(index):
		return
	var box := Rect2(_bar.position.round(), _bar.size.round())
	box.position.x += roundf(sin(_nudge * TAU * 2.0) * 3.0)
	Art.patch(self, "ui/button_" + UITheme.theme_name(), box)
	var sway := roundf(absf(sin(_time * 4.0)) * 2.0) if Effects.on("ui_animations") else 0.0
	var middle := box.position.y + floorf(box.size.y / 2.0)
	_marker(Vector2(box.position.x + 4.0 + sway, middle), 1.0)
	if centered:
		_marker(Vector2(box.end.x - 4.0 - sway, middle), -1.0)


## A small triangle pointing right (way 1) or left (way -1).
func _marker(at: Vector2, way: float) -> void:
	# PNG: 4x7, frame 0 points right, frame 1 left
	Art.blit(self, "ui/marker_" + UITheme.theme_name(), at + Vector2(0.0 if way > 0.0 else -4.0, -3.0),
		0 if way > 0.0 else 1)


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
	if index >= options.size():
		return
	if not _enabled(index):
		_nudge = 1.0
		return
	Sound.play("click")
	var action: Variant = options[index].get("call")
	if action is Callable and action.is_valid():
		action.call()


func _hover(i: int) -> void:
	if _enabled(i) and i != index:
		index = i
		Sound.play("tick")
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
	elif (event.is_action("move_left") or event.is_action("move_right")) and index < options.size() 			and options[index].has("adjust") and _enabled(index):
		get_viewport().set_input_as_handled()
		var adjust: Callable = options[index]["adjust"]
		options[index]["text"] = str(adjust.call(1 if event.is_action("move_right") else -1))
		Sound.play("tick")
		_refresh()
