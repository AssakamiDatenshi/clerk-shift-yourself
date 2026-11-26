extends RefCounted
## Small helpers for building the interface from code. The shapes and colours come from
## ui_theme.gd (they follow the floor), the pictures from icons.gd.

const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const KeyHints := preload("res://scripts/key_hints.gd")
const ACCENT := Color(1.0, 0.82, 0.3)
const TEXT := Color(0.92, 0.92, 0.95)
const DIM := Color(0.66, 0.65, 0.74)
const PANEL := Color(0.07, 0.07, 0.11)


static func label(parent: Node, text: String, pos: Vector2, size: Vector2, font_size: int = 10,
		color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", Art.text_size(font_size))
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_override("font", Art.font())
	node.add_theme_constant_override("line_spacing", 1)
	node.horizontal_alignment = align as HorizontalAlignment
	if size.x > 0:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = pos
	node.size = size
	return node


## Slides and fades a control into its place ("transitions" effect).
static func slide_in(control: Control, delay: float = 0.0, offset: Vector2 = Vector2(0, 12)) -> void:
	if not Effects.on("transitions"):
		return
	var target := control.position
	control.position = target + offset
	control.modulate.a = 0.0
	var tween := control.create_tween()
	tween.tween_interval(delay + 0.001)
	tween.tween_property(control, "position", target, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(control, "modulate:a", 1.0, 0.25)


## Dark outline for text drawn over the game world.
static func outline(label_node: Label) -> void:
	label_node.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	label_node.add_theme_constant_override("outline_size", 2)


## A framed window; pos and size are the inside of the frame. Returns the inside.
static func panel(parent: Node, pos: Vector2, size: Vector2, frame: Color = ACCENT.darkened(0.35)) -> ColorRect:
	var line := Color.TRANSPARENT if frame == ACCENT.darkened(0.35) else frame
	window(parent, pos - Vector2(3, 3), size + Vector2(6, 6), line)
	return rect(parent, pos, size, Color.TRANSPARENT)


## A framed window drawn as one node; pos and size include the frame.
static func window(parent: Node, pos: Vector2, size: Vector2, frame: Color = Color.TRANSPARENT) -> Node2D:
	var node: Node2D = DrawNode.make(parent, func(ci: CanvasItem):
		UITheme.window(ci, Rect2(Vector2.ZERO, size), frame))
	node.position = pos
	return node


## A dark plate behind something that has to stay readable.
static func plate(parent: Node, pos: Vector2, size: Vector2, edge: Color = Color.TRANSPARENT) -> Node2D:
	var node: Node2D = DrawNode.make(parent, func(ci: CanvasItem):
		UITheme.plate(ci, Rect2(Vector2.ZERO, size), edge))
	node.position = pos
	return node


## A 9x9 icon of icons.gd, "scale_by" times bigger.
static func icon(parent: Node, name_of_icon: String, pos: Vector2, color: Color, scale_by: int = 1) -> Node2D:
	var node: Node2D = DrawNode.make(parent, func(ci: CanvasItem):
		Icons.draw(ci, name_of_icon, Vector2.ZERO, color, scale_by))
	node.position = pos
	return node


## A line of key hints centred between pos.x and pos.x + width; see key_hints.gd.
static func keys(parent: Node, pos: Vector2, width: float, pairs: Array) -> Control:
	var node: Control = KeyHints.new()
	node.pairs = pairs
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = pos
	node.size = Vector2(width, 13)
	return node


## Height a wrapped label of the game font needs for this text.
static func text_height(text: String, width: float, font_size: int = 11) -> float:
	var actual: int = Art.text_size(font_size)
	var measured := Art.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, actual)
	var lines := roundi(measured.y / actual)
	return measured.y + maxi(0, lines - 1)  # plus line spacing


static func rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = pos
	node.size = size
	return node
