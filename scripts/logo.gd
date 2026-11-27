extends Control
## The title in the manner of the eighties: chrome letters with a sunset in their lower
## half, a deep shadow, a lean and a glint that runs across now and then. Painted from the
## glyphs of the pixel font; a file assets/sprites/ui/logo_<language>.png replaces it.

const PixelFont := preload("res://scripts/pixel_font.gd")
const BLOCK := 8           # screen pixels per pixel of a glyph
const LEAN := 0.22         # how far the letters lean to the right, per pixel of height
const DEPTH := 6           # length of the shadow below the letters
const EDGE := 2
const GLINT_EVERY := 4.5   # seconds
const CHROME := [Color("eafcff"), Color("8fe8ff"), Color("3aa8f0"), Color("24408f"), Color("ffe3f1"),
	Color("ff8fc2"), Color("ff3e9a"), Color("b3157e")]

var time := 0.0
var _art: Texture2D
var _glint: Texture2D      # the face of the letters in white


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = Art.texture("ui/logo_" + Texts.language)
	if _art:   # the white faces of the letters, for the glint
		_glint = Art.texture("ui/logo_%s_glint" % Texts.language)
	else:
		Art.missing("ui/logo_" + Texts.language)
		_paint(Texts.t("menu.title"))
	size = _art.get_size()


func _paint(text: String) -> void:
	var glyphs := PixelFont.glyphs()
	var columns := 0
	for letter in text:
		var rows: PackedStringArray = glyphs.get(letter.unicode_at(0), glyphs[63])["rows"]
		columns += rows[0].length() + 1
	var height := 7 * BLOCK
	var lean := ceili(height * LEAN)
	var width := (columns - 1) * BLOCK + lean + DEPTH + EDGE * 2
	var total := height + DEPTH + EDGE * 2
	var face := Image.create_empty(width, total, false, Image.FORMAT_RGBA8)
	var x := EDGE
	for letter in text:
		var glyph: Dictionary = glyphs.get(letter.unicode_at(0), glyphs[63])
		var rows: PackedStringArray = glyph["rows"]
		for row in rows.size():
			for column in rows[row].length():
				if rows[row][column] != "#":
					continue
				var top := (int(glyph["top"]) - 2 + row) * BLOCK
				for line in BLOCK:
					var shift := int((height - top - line) * LEAN)
					var at := Rect2i(x + column * BLOCK + shift, EDGE + top + line, BLOCK, 1)
					face.fill_rect(at, Color.WHITE)
		x += (rows[0].length() + 1) * BLOCK
	var art := Image.create_empty(width, total, false, Image.FORMAT_RGBA8)
	# the shadow, then a dark edge round the letters, then their faces
	for step in range(DEPTH, 0, -1):
		_stamp(art, face, Vector2i(step, step), Color("5a1466") if step < DEPTH else Color("14041f"), EDGE)
	_stamp(art, face, Vector2i.ZERO, Color("12031f"), EDGE)
	var white := Image.create_empty(width, total, false, Image.FORMAT_RGBA8)
	for py in total:
		var line := clampf(float(py - EDGE) / height, 0.0, 0.999)
		var color: Color = CHROME[int(line * CHROME.size())]
		# the slits of a setting sun cut the lower half
		var inside := py - EDGE
		var slit := inside > height * 0.62 and (inside % 6) < 1 + int((inside - height * 0.62) / 11.0)
		for px in width:
			if face.get_pixel(px, py).a == 0.0:
				continue
			if slit:
				art.set_pixel(px, py, Color("3a0a4a"))
			else:
				var lit := py == 0 or face.get_pixel(px, py - 1).a == 0.0
				art.set_pixel(px, py, Color.WHITE if lit else color)
				white.set_pixel(px, py, Color.WHITE)
	_art = ImageTexture.create_from_image(art)
	_glint = ImageTexture.create_from_image(white)


## Paints the shape of "face" in one colour, grown by "grow" pixels and moved by "offset".
func _stamp(art: Image, face: Image, offset: Vector2i, color: Color, grow: int) -> void:
	for py in face.get_height():
		var from := -1
		for px in face.get_width() + 1:
			var inked := px < face.get_width() and face.get_pixel(px, py).a > 0.0
			if inked and from < 0:
				from = px
			elif not inked and from >= 0:
				art.fill_rect(Rect2i(from + offset.x - grow, py + offset.y - grow, px - from + grow * 2,
					1 + grow * 2), color)
				from = -1


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture(_art, Vector2.ZERO)
	if not _glint or not Effects.on("ui_animations"):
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
