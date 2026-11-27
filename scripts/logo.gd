extends Control
## The title in the manner of the eighties (assets/sprites/ui/logo_<language>) and a glint
## that runs across the faces of its letters now and then (logo_<language>_glint).

const GLINT_EVERY := 4.5   # seconds

var time := 0.0
var _art: Texture2D
var _glint: Texture2D      # the face of the letters in white


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = Art.need("ui/logo_" + Texts.language)
	_glint = Art.need("ui/logo_%s_glint" % Texts.language)
	size = _art.get_size()


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture(_art, Vector2.ZERO)
	if not Effects.on("ui_animations"):
		return
	var travel := fmod(time, GLINT_EVERY) / 0.9
	if travel > 1.0:
		return
	var width := size.x
	var y := 0.0
	while y < size.y:
		var from := travel * (width + 60.0) - 30.0 - y * 0.5
		var part := Rect2(from, y, 14, 3).intersection(Rect2(Vector2.ZERO, size))
		if part.size.x > 0.0 and part.size.y > 0.0:
			draw_texture_rect_region(_glint, part, part, Color(1, 1, 1, 0.75))
		y += 3.0
