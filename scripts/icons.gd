extends RefCounted
## Small pixel icons of the interface, 9x9: assets/sprites/ui/icon_<name>.png, drawn in a
## square of SIZE. Its own colours are kept; a file with the "tint" slice takes the colour asked
## for: frames 0, 1, 2 are white masks of the main, the light and the dark part.

const SIZE := 9
const OUTLINE := Color("07040e")


static func draw(ci: CanvasItem, icon: String, at: Vector2, color: Color, size: int = 1, shadow: bool = true) -> void:
	var area := Rect2(at.round(), Vector2(SIZE, SIZE) * size)
	var picture: RefCounted = Art.sprite("ui/icon_" + icon)
	if not picture:
		ci.draw_texture_rect(Art.error_texture(), area, false)
		return
	if not picture.tint:
		picture.draw_area(ci, area, 0, Color(1, 1, 1, color.a))
		return
	var shades := [color, color.lightened(0.55), color.darkened(0.5)]
	if shadow:
		for frame in mini(3, picture.frames):
			picture.draw_area(ci, Rect2(area.position + Vector2(size, size), area.size), frame,
				Color(OUTLINE, 0.75 * color.a))
	for frame in mini(3, picture.frames):
		picture.draw_area(ci, area, frame, shades[frame])
