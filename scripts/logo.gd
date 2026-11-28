extends Control
## The title in the manner of the eighties (assets/sprites/ui/logo_<language>): a neon halo
## behind it that hums and now and then stumbles (logo_<language>_glow), and a glint that runs
## across the faces of its letters (logo_<language>_glint).

const DrawNode := preload("res://scripts/draw_node.gd")
const GLINT_EVERY := 4.5   # seconds

var time := 0.0
var _art: Texture2D
var _glint: Texture2D      # the face of the letters in white
var _glow: Node2D           # the halo, added to what lies behind


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = Art.need("ui/logo_" + Texts.language)
	_glint = Art.need("ui/logo_%s_glint" % Texts.language)
	size = _art.get_size()
	var halo: RefCounted = Art.sprite("ui/logo_%s_glow" % Texts.language)
	if halo and Effects.on("glow"):
		_glow = DrawNode.make(self, func(ci: CanvasItem): halo.draw(ci, Vector2.ZERO))
		_glow.show_behind_parent = true
		var added := CanvasItemMaterial.new()
		added.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = added


func _process(delta: float) -> void:
	time += delta
	if _glow:
		_glow.modulate.a = _hum()
	queue_redraw()


## The brightness of the neon: a slow breath, and every few seconds a short stumble.
func _hum() -> float:
	if not Effects.on("flicker"):
		return 0.8
	var light := 0.78 + 0.12 * sin(time * 2.1)
	var beat := fmod(time, 5.3)
	if beat > 4.7 and fmod(beat * 11.0, 2.0) < 0.9:
		light *= 0.35
	return light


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
