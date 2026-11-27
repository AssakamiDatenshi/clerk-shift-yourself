extends RefCounted
## The 80s look of the interface: colours that follow the floor (data/ui_theme.json) and the
## shapes every screen is built from: windows, plates, bars and key caps. Each shape comes
## from nine-patch PNG files of assets/sprites/ui (docs/ART_PIPELINE.md).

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
	Art.patch(ci, "ui/chamfer_%d" % cut, rect, 0, color)


## A window: shadow, dark edge, coloured frame and body. rect includes the frame (3 px).
static func window(ci: CanvasItem, rect: Rect2, frame: Color = Color.TRANSPARENT, shadow: bool = true) -> void:
	var line: Color = frame if frame.a > 0.0 else colors()["accent"]
	# a soft shadow, the body with its corner sparks and a white ring tinted by the line
	if shadow:
		Art.patch(ci, "ui/window_shadow", Rect2(rect.position + Vector2(4, 5), rect.size))
	Art.patch(ci, "ui/window_" + theme_name(), rect)
	Art.patch(ci, "ui/window_frame", rect, 0, line)


## A small dark plate that keeps text readable on any background.
static func plate(ci: CanvasItem, rect: Rect2, edge: Color = Color.TRANSPARENT, fill: Color = Color.TRANSPARENT) -> void:
	var line: Color = edge if edge.a > 0.0 else colors()["accent"].darkened(0.45)
	# the body of the theme (or a white one tinted by the asked fill) under a tinted edge
	var body := "ui/plate_fill" if fill.a > 0.0 else "ui/plate_" + theme_name()
	Art.patch(ci, body, rect, 0, fill if fill.a > 0.0 else Color.WHITE)
	Art.patch(ci, "ui/plate_edge", rect, 0, line)


## The three stripes of an 80s title: they fill rect from left to right.
static func stripes(ci: CanvasItem, rect: Rect2) -> void:
	if rect.size.x < 4.0:
		return
	Art.patch(ci, "ui/stripes_" + theme_name(), Rect2(rect.position, Vector2(rect.size.x, 10)))


## A bar in a dark socket, filled to "part" 0..1, cut into segments.
static func bar(ci: CanvasItem, rect: Rect2, part: float, color: Color, segment: int = 0) -> void:
	var filled := roundf(rect.size.x * clampf(part, 0.0, 1.0))
	Art.patch(ci, "ui/bar_back", rect.grow(1))
	if filled > 0.0:
		var liquid := Rect2(rect.position, Vector2(filled, rect.size.y))
		Art.patch(ci, "ui/bar_fill", liquid, 0, color)
		Art.patch(ci, "ui/bar_shine", liquid, 0, Color(1, 1, 1, color.a))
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
	Art.patch(ci, "ui/key_cap", Rect2(at, Vector2(width, 13)))
	ci.draw_string(Art.font(), at + Vector2(4, 9), key, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.FONT_SIZE, INK)
	return width
