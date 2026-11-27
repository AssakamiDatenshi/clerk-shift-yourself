extends RefCounted
## The 80s look of the interface: colours that follow the floor (data/ui_theme.json) and the
## shapes every screen is built from: windows, plates, bars and key caps. Each shape comes
## from nine-patch PNG files of assets/sprites/ui when they exist (docs/ART_PIPELINE.md).

const SOURCE := "res://data/ui_theme.json"
const TEXT := Color("f1eee6")
const DIM := Color("a9a6bd")
const GOOD := Color("7dff9a")
const BAD := Color("ff5d63")
const WARN := Color("ffb347")
const GOLD := Color("ffe45c")
const PAPER := Color("efe8cf")
const INK := Color("2b2238")
const OUTLINE := Color("07040e")

static var _data: Dictionary = {}
static var menu_screens := 0     # how many screens around the main menu are open


## Name of the current set of colours in file names: "menu" or the floor "1".."5".
static func theme_name() -> String:
	if menu_screens > 0 or GameState.run.is_empty():
		return "menu"
	return str(GameState.level() + 1)


## Colours of the current screen: {"bg", "bg2", "accent", "accent2"}.
static func colors() -> Dictionary:
	if _data.is_empty():
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
		for key in ["menu", "floors"]:
			var sets: Array = parsed[key] if parsed[key] is Array else [parsed[key]]
			var built: Array = []
			for item in sets:
				var one := {}
				for name_of_color in item:
					one[name_of_color] = Color(str(item[name_of_color]))
				built.append(one)
			_data[key] = built
	if menu_screens > 0 or GameState.run.is_empty():
		return _data["menu"][0]
	return _data["floors"][clampi(GameState.level(), 0, _data["floors"].size() - 1)]


static func accent() -> Color:
	return colors()["accent"]


## A filled rectangle with its corners cut by "cut" pixels.
static func chamfer(ci: CanvasItem, rect: Rect2, color: Color, cut: int = 2) -> void:
	if Art.patch(ci, "ui/chamfer_%d" % cut, rect, 0, color):
		return
	ci.draw_rect(Rect2(rect.position + Vector2(cut, 0), Vector2(rect.size.x - cut * 2, rect.size.y)), color)
	for i in cut:
		var inset := cut - i
		ci.draw_rect(Rect2(rect.position + Vector2(i, inset), Vector2(1, rect.size.y - inset * 2)), color)
		ci.draw_rect(Rect2(Vector2(rect.end.x - i - 1, rect.position.y + inset), Vector2(1, rect.size.y - inset * 2)),
			color)


## A window: shadow, dark edge, coloured frame and body. rect includes the frame (3 px).
static func window(ci: CanvasItem, rect: Rect2, frame: Color = Color.TRANSPARENT, shadow: bool = true) -> void:
	var set_of_colors := colors()
	var line: Color = frame if frame.a > 0.0 else set_of_colors["accent"]
	# PNG: a soft shadow, the body with its corner sparks and a white ring tinted by the line
	var body: RefCounted = Art.sprite("ui/window_" + theme_name())
	var ring: RefCounted = Art.sprite("ui/window_frame")
	if body and ring:
		if shadow:
			Art.patch(ci, "ui/window_shadow", Rect2(rect.position + Vector2(4, 5), rect.size))
		body.draw_patch(ci, rect)
		ring.draw_patch(ci, rect, 0, line)
		return
	if shadow:
		chamfer(ci, Rect2(rect.position + Vector2(4, 5), rect.size), Color(0, 0, 0, 0.4), 3)
	chamfer(ci, rect, OUTLINE, 3)
	chamfer(ci, rect.grow(-1), line, 2)
	ci.draw_rect(rect.grow(-3), set_of_colors["bg"])
	ci.draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(rect.size.x - 6, 1)), set_of_colors["bg"].lightened(0.14))
	var spark: Color = set_of_colors["accent2"]
	for corner in [Vector2(4, 4), Vector2(rect.size.x - 6, 4), Vector2(4, rect.size.y - 6), rect.size - Vector2(6, 6)]:
		ci.draw_rect(Rect2(rect.position + corner, Vector2(2, 2)), spark)


## A small dark plate that keeps text readable on any background.
static func plate(ci: CanvasItem, rect: Rect2, edge: Color = Color.TRANSPARENT, fill: Color = Color.TRANSPARENT) -> void:
	var set_of_colors := colors()
	var line: Color = edge if edge.a > 0.0 else set_of_colors["accent"].darkened(0.45)
	# PNG: the body of the theme (or a white one tinted by the asked fill) under a tinted edge
	var body: RefCounted = Art.sprite("ui/plate_fill" if fill.a > 0.0 else "ui/plate_" + theme_name())
	var ring: RefCounted = Art.sprite("ui/plate_edge")
	if body and ring:
		body.draw_patch(ci, rect, 0, fill if fill.a > 0.0 else Color.WHITE)
		ring.draw_patch(ci, rect, 0, line)
		return
	chamfer(ci, rect, OUTLINE)
	chamfer(ci, rect.grow(-1), line, 1)
	ci.draw_rect(rect.grow(-2), fill if fill.a > 0.0 else set_of_colors["bg2"])


## The three stripes of an 80s title: they fill rect from left to right.
static func stripes(ci: CanvasItem, rect: Rect2) -> void:
	if rect.size.x < 4.0:
		return
	if Art.patch(ci, "ui/stripes_" + theme_name(), Rect2(rect.position, Vector2(rect.size.x, 10))):
		return
	var set_of_colors := colors()
	var shades: Array = [set_of_colors["accent"], set_of_colors["accent"].lerp(set_of_colors["accent2"], 0.5),
		set_of_colors["accent2"]]
	for i in 3:
		ci.draw_rect(Rect2(rect.position + Vector2(i * 3, i * 4), Vector2(maxf(0.0, rect.size.x - i * 3), 2)), shades[i])


## A bar in a dark socket, filled to "part" 0..1, cut into segments.
static func bar(ci: CanvasItem, rect: Rect2, part: float, color: Color, segment: int = 0) -> void:
	var filled := roundf(rect.size.x * clampf(part, 0.0, 1.0))
	var socket: RefCounted = Art.sprite("ui/bar_back")
	var liquid: RefCounted = Art.sprite("ui/bar_fill")
	if socket and liquid:
		socket.draw_patch(ci, rect.grow(1))
		if filled > 0.0:
			liquid.draw_patch(ci, Rect2(rect.position, Vector2(filled, rect.size.y)), 0, color)
			Art.patch(ci, "ui/bar_shine", Rect2(rect.position, Vector2(filled, rect.size.y)), 0, Color(1, 1, 1, color.a))
	else:
		ci.draw_rect(rect.grow(1), OUTLINE)
		ci.draw_rect(rect, Color("2a2740"))
	if filled > 0.0 and not (socket and liquid):
		ci.draw_rect(Rect2(rect.position, Vector2(filled, rect.size.y)), color)
		ci.draw_rect(Rect2(rect.position, Vector2(filled, 1)), color.lightened(0.5))
		ci.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1), Vector2(filled, 1)), color.darkened(0.35))
	if segment > 0:
		var x := float(segment)
		while x < rect.size.x:
			ci.draw_rect(Rect2(rect.position + Vector2(x, 0), Vector2(1, rect.size.y)), Color(0, 0, 0, 0.35))
			x += segment


static func key_width(key: String) -> float:
	return Art.text_width(key) + 7.0


## A key of the keyboard with its name; returns its width. at is the top-left corner.
static func key_cap(ci: CanvasItem, at: Vector2, key: String) -> float:
	var width := key_width(key)
	if not Art.patch(ci, "ui/key_cap", Rect2(at, Vector2(width, 13))):
		chamfer(ci, Rect2(at, Vector2(width, 13)), OUTLINE, 1)
		ci.draw_rect(Rect2(at + Vector2(1, 1), Vector2(width - 2, 11)), Color("d9d4ea"))
		ci.draw_rect(Rect2(at + Vector2(1, 10), Vector2(width - 2, 2)), Color("8d86ab"))
	ci.draw_string(Art.font(), at + Vector2(4, 9), key, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.FONT_SIZE, INK)
	return width
