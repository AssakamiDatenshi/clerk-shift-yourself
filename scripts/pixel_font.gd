extends RefCounted
## Builds a crisp bitmap font from assets/fonts/pixel_font.txt.

const SOURCE := "res://assets/fonts/pixel_font.txt"
const SIZE := 11     # glyph cell height; the only size used, other sizes are whole multiples
const ASCENT := 9
const CELL_WIDTH := 10       # atlas cell, wider and taller than a glyph so neighbours never bleed in
const COLUMNS := 32
const SPACE_ADVANCE := 4


## code -> {"top": int, "rows": PackedStringArray}
static func glyphs() -> Dictionary:
	var result := {}
	var aliases: Array = []
	for line in FileAccess.get_file_as_string(SOURCE).replace("\r", "").split("\n"):
		if line.is_empty() or line.begins_with(";;"):
			continue
		var parts := line.split(" ", false)
		if parts[0] == "alias":
			aliases.append([parts[1].unicode_at(0), parts[2].unicode_at(0)])
		else:
			result[parts[0].unicode_at(0)] = {"top": int(parts[1]), "rows": parts[2].split(",")}
	for pair in aliases:
		result[pair[0]] = result[pair[1]]
	return result


static func build() -> FontFile:
	var all := glyphs()
	var codes: Array = all.keys()
	var atlas := Image.create_empty(COLUMNS * CELL_WIDTH, ceili(codes.size() / float(COLUMNS)) * (SIZE + 1),
		false, Image.FORMAT_RGBA8)
	var font := FontFile.new()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.generate_mipmaps = false
	font.fixed_size = SIZE
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.set_cache_ascent(0, SIZE, ASCENT)
	font.set_cache_descent(0, SIZE, SIZE - ASCENT)
	var key := Vector2i(SIZE, 0)
	var widths := {}
	for i in codes.size():
		var glyph: Dictionary = all[codes[i]]
		var origin := Vector2i((i % COLUMNS) * CELL_WIDTH, (i / COLUMNS) * (SIZE + 1))
		var width := 0
		var rows: PackedStringArray = glyph["rows"]
		for y in rows.size():
			width = maxi(width, rows[y].length())
			for x in rows[y].length():
				if rows[y][x] == "#":
					atlas.set_pixel(origin.x + x, origin.y + int(glyph["top"]) + y, Color.WHITE)
		widths[codes[i]] = [origin, width]
	font.set_texture_image(0, key, 0, atlas)
	for code in codes:
		var origin: Vector2i = widths[code][0]
		var width: int = widths[code][1]
		font.set_glyph_advance(0, SIZE, code, Vector2(width + 1, 0))
		font.set_glyph_offset(0, key, code, Vector2(0, -ASCENT))
		font.set_glyph_size(0, key, code, Vector2(width, SIZE))
		font.set_glyph_uv_rect(0, key, code, Rect2(Vector2(origin), Vector2(width, SIZE)))
		font.set_glyph_texture_idx(0, key, code, 0)
	font.set_glyph_advance(0, SIZE, 32, Vector2(SPACE_ADVANCE, 0))
	font.set_glyph_offset(0, key, 32, Vector2.ZERO)
	font.set_glyph_size(0, key, 32, Vector2.ZERO)
	font.set_glyph_uv_rect(0, key, 32, Rect2())
	font.set_glyph_texture_idx(0, key, 32, 0)
	_add_outline(font, atlas, widths)
	return font


## The glyphs grown by one pixel on every side: a bitmap font draws font_outline_color only
## if it brings such pictures itself (any outline size uses them).
static func _add_outline(font: FontFile, atlas: Image, widths: Dictionary) -> void:
	var codes: Array = widths.keys()
	var cell := Vector2i(CELL_WIDTH + 2, SIZE + 3)
	var grown := Image.create_empty(COLUMNS * cell.x, ceili(codes.size() / float(COLUMNS)) * cell.y,
		false, Image.FORMAT_RGBA8)
	var key := Vector2i(SIZE, 1)
	font.set_texture_image(0, key, 0, _grow(atlas, widths, grown, cell))
	for i in codes.size():
		var width: int = widths[codes[i]][1]
		var origin := Vector2((i % COLUMNS) * cell.x, (i / COLUMNS) * cell.y)
		font.set_glyph_offset(0, key, codes[i], Vector2(-1, -ASCENT - 1))
		font.set_glyph_size(0, key, codes[i], Vector2(width + 2, SIZE + 2))
		font.set_glyph_uv_rect(0, key, codes[i], Rect2(origin, Vector2(width + 2, SIZE + 2)))
		font.set_glyph_texture_idx(0, key, codes[i], 0)
	font.set_glyph_offset(0, key, 32, Vector2.ZERO)
	font.set_glyph_size(0, key, 32, Vector2.ZERO)
	font.set_glyph_uv_rect(0, key, 32, Rect2())
	font.set_glyph_texture_idx(0, key, 32, 0)


static func _grow(atlas: Image, widths: Dictionary, grown: Image, cell: Vector2i) -> Image:
	var codes: Array = widths.keys()
	for i in codes.size():
		var from: Vector2i = widths[codes[i]][0]
		var to := Vector2i((i % COLUMNS) * cell.x, (i / COLUMNS) * cell.y)
		for y in SIZE:
			for x in int(widths[codes[i]][1]):
				if atlas.get_pixel(from.x + x, from.y + y).a > 0.0:
					grown.fill_rect(Rect2i(to + Vector2i(x, y), Vector2i(3, 3)), Color.WHITE)
	return grown
