extends RefCounted
## Base of one work activity. The window (scripts/minigame.gd) owns the frame, the progress
## strip and the reactions; an activity holds its rules and draws its own picture.

const ARROWS := {"move_left": "←", "move_up": "↑", "move_down": "↓", "move_right": "→"}
const WAYS := {"move_left": Vector2i.LEFT, "move_up": Vector2i.UP, "move_down": Vector2i.DOWN,
	"move_right": Vector2i.RIGHT}
const GOOD := Color("7dff9a")
const BAD := Color("ff4d4d")
const PAPER := Color("f4f1e4")
const INK := Color("8d8d99")
const DARK := Color(0.2, 0.2, 0.28)
const NIGHT := Color(0.05, 0.03, 0.08)
const GOLD := Color(1.0, 0.82, 0.3)
const TEXT := Color(0.92, 0.92, 0.95)

var window: Control
var level := 0          # difficulty grows with the floor
var total := 1          # pieces of the progress strip
var count := 0
var penalty := 0.0      # quality lost so far, 0..1
var spot := Vector2(240, 180)   # where sparks fly from after a right answer


func start(owner_window: Control) -> void:
	window = owner_window
	level = window.level
	setup()


## Overridden by activities.
func setup() -> void:
	pass


func press(_action: String) -> void:
	pass


func update(_delta: float) -> void:
	pass


func draw() -> void:
	pass


## The key a flawless player would press now, "" if it is time to wait (used by checks).
func hint() -> String:
	return ""


func quality() -> float:
	return clampf(1.0 - penalty, 0.0, 1.0)


func title() -> String:
	return Texts.t("work.game.%s.title" % window.mode, {"a": count, "b": total})


func note() -> String:
	return Texts.t("work.game.%s.note" % window.mode)


## One step done right; the last one ends the activity.
func advance(sound: String = "paper") -> void:
	count += 1
	window.good(sound, spot)
	if count >= total:
		window.close(true)


## A mistake that costs quality and may take back a few steps; the step is tried again.
func mistake(cost: float, back: int = 0) -> void:
	penalty += cost
	var lost := mini(count, back)
	count -= lost
	window.bad(lost)


## A step that cannot be taken back (a stamp, a sent report): it counts, but costs quality.
func spoil(cost: float) -> void:
	penalty += cost
	count += 1
	window.bad(0)
	if count >= total:
		window.close(true)


# ---------------------------------------------------------------- drawing helpers

## A picture of assets/sprites/activities with its origin (else its top-left corner) at "at";
## false while there is no PNG.
func pic(picture: String, at: Vector2, frame: int = 0, color: Color = Color.WHITE) -> bool:
	return Art.blit(window, "activities/" + picture, at.round(), frame, color)


## A picture of assets/sprites/activities stretched over an area (nine-patch if it has borders).
func patch(picture: String, area: Rect2, frame: int = 0, color: Color = Color.WHITE) -> bool:
	return Art.patch(window, "activities/" + picture, Rect2(area.position.round(), area.size.round()), frame, color)


## A line of text; "at" is the left end of the base line of a line "width" wide.
func text(at: Vector2, line: String, width: float, color: Color = TEXT, size: int = 11) -> void:
	window.draw_string(Art.font(), at.round(), line, HORIZONTAL_ALIGNMENT_CENTER, width, Art.text_size(size), color)


## Wrapped centred text, up to "lines" lines.
func paragraph(at: Vector2, line: String, width: float, color: Color = TEXT, lines: int = 2) -> void:
	window.draw_multiline_string(Art.font(), at.round(), line, HORIZONTAL_ALIGNMENT_CENTER, width,
		Art.text_size(11), lines, color)


func box(rect: Rect2, color: Color) -> void:
	window.draw_rect(rect, color)


func frame_box(rect: Rect2, color: Color, width: float = 2.0) -> void:
	var thick := width > 1.0
	if not patch("outline", rect.grow(1.0) if thick else rect, 0 if thick else 1, color):
		window.draw_rect(rect, color, false, width)


## A sheet of paper with lines of writing, centred on "at".
func sheet(at: Vector2, size: Vector2, head: Color = INK, lines: bool = true) -> void:
	var corner := (at - size / 2.0).round()
	var outer := Rect2(corner - Vector2.ONE, size + Vector2(2, 2))
	if not patch("sheet", outer):
		box(outer, NIGHT)
		box(Rect2(corner, size), PAPER)
	var top := Rect2(corner, Vector2(size.x, maxf(3.0, roundf(size.y * 0.18))))
	if not patch("sheet_head", top, 0, head):
		box(top, head)
	if lines:
		var y := corner.y + roundf(size.y * 0.3)
		while y < corner.y + size.y - 4:
			writing(Rect2(corner.x + 5, y, size.x - 10, 2))
			y += 7


## A line of writing on a sheet.
func writing(line: Rect2) -> void:
	if not patch("sheet_line", line):
		box(line, INK)


## A key cap with an arrow or a letter.
func key_cap(at: Vector2, label: String, lit: bool = false, wide: float = 22.0) -> void:
	var rect := Rect2((at - Vector2(wide / 2.0, 11)).round(), Vector2(wide, 22))
	if not patch("key", rect.grow(1), 1 if lit else 0):
		box(rect.grow(1), NIGHT)
		box(rect, GOLD if lit else DARK)
	text(rect.position + Vector2(0, 17), label, wide, NIGHT if lit else TEXT, 15)


## A gauge with a green zone and a marker, all values 0..1.
func gauge(rect: Rect2, value: float, zone_from: float, zone_width: float) -> void:
	if not patch("gauge_back", rect):
		box(rect, DARK)
	var zone := Rect2(rect.position + Vector2(rect.size.x * zone_from, 0), Vector2(rect.size.x * zone_width, rect.size.y))
	if not patch("gauge_zone", zone):
		box(zone, Color("2f9e55"))
	if not pic("gauge_marker", rect.position + Vector2(rect.size.x * value, 0)):
		box(Rect2(rect.position + Vector2(rect.size.x * value - 2, -6), Vector2(4, rect.size.y + 12)), Color.WHITE)
