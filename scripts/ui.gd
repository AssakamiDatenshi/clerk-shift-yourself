extends RefCounted
## Small helpers for building the interface from code.

const ACCENT := Color(1.0, 0.82, 0.3)
const TEXT := Color(0.92, 0.92, 0.95)
const DIM := Color(0.6, 0.6, 0.68)


static func label(parent: Node, text: String, pos: Vector2, size: Vector2, font_size: int = 10,
		color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	var font: Font = Art.font()
	if font:
		node.add_theme_font_override("font", font)
	node.horizontal_alignment = align as HorizontalAlignment
	if size.x > 0:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = pos
	node.size = size
	return node


static func rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = pos
	node.size = size
	return node
