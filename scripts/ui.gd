extends RefCounted
## Small helpers for building the interface from code.

const ACCENT := Color(1.0, 0.82, 0.3)
const TEXT := Color(0.92, 0.92, 0.95)
const DIM := Color(0.6, 0.6, 0.68)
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


## A dark box with a two-pixel frame; pos and size are the inside of the frame.
static func panel(parent: Node, pos: Vector2, size: Vector2, frame: Color = ACCENT.darkened(0.35)) -> ColorRect:
	rect(parent, pos - Vector2(2, 2), size + Vector2(4, 4), frame)
	return rect(parent, pos, size, PANEL)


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
