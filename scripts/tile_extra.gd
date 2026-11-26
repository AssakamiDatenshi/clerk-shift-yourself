extends RefCounted
## Code-drawn placeholders for the furniture, floor coverings and small things of the compact
## floors: everything tile_art.gd does not draw itself. Same rules: pos is the top-left corner
## of the 32x32 cell, tall objects reach into the cell above.

const INK := Color(0.07, 0.05, 0.1, 0.9)


static func _r(ci: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	ci.draw_rect(Rect2(p.x + x, p.y + y, w, h), color)


## A block with a dark outline, a lit top edge and a shaded bottom edge.
static func _box(ci: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	_r(ci, p, x - 1, y - 1, w + 2, h + 2, INK)
	_r(ci, p, x, y, w, h, color)
	_r(ci, p, x, y, w, 2, color.lightened(0.22))
	_r(ci, p, x, y + h - 2, w, 2, color.darkened(0.22))


## A filled ellipse made of whole pixel rows.
static func _oval(ci: CanvasItem, p: Vector2, cx: float, cy: float, rx: int, ry: int, color: Color) -> void:
	for row in range(-ry, ry):
		var part := (row + 0.5) / ry
		var half := roundf(rx * sqrt(maxf(0.0, 1.0 - part * part)))
		if half > 0.0:
			_r(ci, p, cx - half, cy + row, half * 2.0, 1, color)


static func _foot(ci: CanvasItem, p: Vector2, x: float = 2, w: float = 28) -> void:
	if Effects.on("blob_shadows"):
		ci.draw_texture_rect(Art.shadow_texture(), Rect2(p.x + x - 2, p.y + 25, w + 4, 11), false)


## Draws the tile and returns true, or returns false for a name it does not know.
static func draw(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int, c: Callable) -> bool:
	if tile.begins_with("decor_"):
		if _office_things(ci, tile, p, level, variant, c):
			return true
		return _wall_things(ci, tile, p, variant, c) or _floor_things(ci, tile, p, variant, c) \
			or _ceiling_things(ci, tile, p, variant, c)
	if _office_things(ci, tile, p, level, variant, c):
		return true
	return _ground(ci, tile, p, level, variant, c) or _furniture(ci, tile, p, level, variant, c)


# ---------------------------------------------------------------- the hero's office

## The window in a side wall and the hero's own touches.
static func _office_things(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int, c: Callable) -> bool:
	match tile:
		"side_window":  # seen from above: a pane set into the side wall, variant 1 on the right
			var top: Color = c.call("wall_top")
			_r(ci, p, 0, 0, 32, 32, top)
			var x := 5.0 if variant % 2 == 1 else 17.0
			var sky: Color = c.call("sky") if level < 4 else c.call("window_neon")
			_box(ci, p, x, 2, 10, 28, c.call("trim"))
			_r(ci, p, x + 2, 4, 6, 24, sky)
			_r(ci, p, x + 2, 4, 2, 24, Color(1, 1, 1, 0.35))
			_r(ci, p, x + 1, 15, 8, 2, c.call("trim"))
			if level == 0:  # the basement bars
				for y in [9, 21]:
					_r(ci, p, x + 2, y, 6, 1, c.call("metal_dark"))
		"decor_station_mark":  # a free place for a work station: taped corners
			var tape := Color(c.call("tray_yellow"), 0.55)
			for corner in [Vector2(4, 8), Vector2(22, 8), Vector2(4, 26), Vector2(22, 26)]:
				_r(ci, p, corner.x, corner.y, 6, 2, tape)
				_r(ci, p, corner.x if corner.x < 16.0 else corner.x + 4, corner.y - (4 if corner.y > 16.0 else 0), 2, 6, tape)
			_r(ci, p, 13, 16, 6, 2, tape)
			_r(ci, p, 15, 14, 2, 6, tape)
		"decor_hero_mat", "decor_hero_rug":
			var grand := tile == "decor_hero_rug"
			var size := Vector2(76, 46) if grand else Vector2(46, 26)
			var at := (Vector2(16, 16) - size / 2.0).round()
			var field: Color = c.call("sofa_dark")
			var trim: Color = c.call("gold") if grand and level >= 2 else c.call("box_tape")
			_r(ci, p, at.x, at.y, size.x, size.y, INK)
			_r(ci, p, at.x + 1, at.y + 1, size.x - 2, size.y - 2, trim)
			_r(ci, p, at.x + 3, at.y + 3, size.x - 6, size.y - 6, field)
			_r(ci, p, at.x + 7, at.y + 7, size.x - 14, size.y - 14, field.lightened(0.12))
			_oval(ci, p, 16, 16, int(size.x / 6.0), int(size.y / 6.0), trim.darkened(0.15))
			for i in int(size.y / 6.0):  # fringe
				_r(ci, p, at.x - 3, at.y + 2 + i * 6, 3, 2, trim)
				_r(ci, p, at.x + size.x, at.y + 2 + i * 6, 3, 2, trim)
		"decor_nameplate":  # the hero's name beside his door
			_box(ci, p, 7, 13, 18, 9, c.call("gold"))
			_r(ci, p, 10, 16, 12, 1, INK)
			_r(ci, p, 12, 19, 8, 1, INK)
		_:
			return false
	return true


# ---------------------------------------------------------------- floor coverings

static func _ground(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int, c: Callable) -> bool:
	match tile:
		"concrete":
			var base: Color = c.call("concrete")
			var line: Color = c.call("concrete_line")
			_r(ci, p, 0, 0, 32, 32, base)
			for i in 14:
				_r(ci, p, (variant * 11 + i * 13) % 31, (variant * 7 + i * 19) % 31, 1 + i % 2, 1,
					base.darkened(0.14) if i % 3 else base.lightened(0.14))
			if variant % 4 == 0:
				_r(ci, p, 0, 0, 32, 1, line)
			if variant % 3 == 0:
				_r(ci, p, 0, 0, 1, 32, line)
			if variant % 7 == 3:  # a crack
				for step in 9:
					_r(ci, p, 6 + step * 2, 9 + step + step % 3, 2, 1, line)
		"tiles":
			var tone: Color = c.call("tiles")
			var grout: Color = c.call("tiles_grout")
			_r(ci, p, 0, 0, 32, 32, grout)
			for y in 4:
				for x in 4:
					var color := tone.darkened(0.06) if (x * 5 + y * 3 + variant) % 7 == 0 else tone
					_r(ci, p, x * 8, y * 8, 7, 7, color)
					_r(ci, p, x * 8 + 1, y * 8 + 1, 2, 1, tone.lightened(0.18))
		"meeting_carpet":
			var base: Color = c.call("meeting_carpet")
			var spot: Color = c.call("meeting_carpet_spot")
			_r(ci, p, 0, 0, 32, 32, base)
			match level:
				0, 1:  # woven squares
					for y in 4:
						for x in 4:
							if (x + y) % 2 == 0:
								_r(ci, p, x * 8 + 1, y * 8 + 3, 6, 2, spot)
							else:
								_r(ci, p, x * 8 + 3, y * 8 + 1, 2, 6, spot)
				2:  # diagonal stripes
					for i in 32:
						_r(ci, p, i, 31 - i, 1, 1, spot)
						_r(ci, p, (i + 16) % 32, 31 - i, 2, 1, spot.lerp(base, 0.4))
				_:  # diamonds with gold hearts
					for centre in [Vector2(8, 8), Vector2(24, 24)]:
						for row in range(-7, 8):
							var half := 7 - absi(row)
							_r(ci, p, centre.x - half, centre.y + row, 1, 1, spot)
							_r(ci, p, centre.x + half, centre.y + row, 1, 1, spot)
						_r(ci, p, centre.x - 1, centre.y - 1, 2, 2, c.call("gold"))
			for i in 5:
				_r(ci, p, (variant * 7 + i * 11) % 31, (variant * 5 + i * 13) % 31, 1, 1, base.darkened(0.2))
		"deck":
			var wood: Color = c.call("deck")
			var line: Color = c.call("deck_line")
			for row in 5:
				var color := wood if (row + variant) % 3 else wood.darkened(0.08)
				_r(ci, p, 0, row * 7 - 1, 32, 6, color)
				_r(ci, p, 0, row * 7 - 1, 32, 1, color.lightened(0.14))
				_r(ci, p, 0, row * 7 + 5, 32, 1, line.darkened(0.2))
				_r(ci, p, (row * 11 + variant * 7) % 30, row * 7 - 1, 1, 6, line)
				_r(ci, p, (row * 11 + variant * 7 + 3) % 30, row * 7 + 1, 1, 1, INK)
		"lino":
			var a: Color = c.call("lino")
			var b: Color = c.call("lino_alt")
			_r(ci, p, 0, 0, 32, 32, a)
			for centre in [Vector2(8, 8), Vector2(24, 8), Vector2(8, 24), Vector2(24, 24)]:
				var size := 7 if (int(centre.x + centre.y) % 32 == 16) else 3
				for row in range(-size, size + 1):
					var half := size - absi(row)
					_r(ci, p, centre.x - half, centre.y + row, half * 2 + 1, 1, b)
			if variant % 5 == 2:  # a scuff
				_r(ci, p, 9, 14, 9, 1, b.darkened(0.2))
		"herringbone":
			var a: Color = c.call("herring")
			var b: Color = c.call("herring_alt")
			_r(ci, p, 0, 0, 32, 32, a)
			for column in 4:
				var rising := column % 2 == 0
				for i in range(-2, 8):
					var y := i * 6 + (variant % 2) * 3
					for step in 8:
						var at := y + (7 - step if rising else step)
						if at >= 0 and at < 30:
							_r(ci, p, column * 8 + step, at, 1, 3, b if (i + column + variant) % 3 == 0 else a)
							_r(ci, p, column * 8 + step, at + 2, 1, 1, b.darkened(0.25))
				_r(ci, p, column * 8, 0, 1, 32, b.darkened(0.22))
		_:
			return false
	return true


# ---------------------------------------------------------------- furniture

static func _furniture(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int, c: Callable) -> bool:
	var paper: Color = c.call("paper")
	var ink: Color = c.call("paper_ink")
	var metal: Color = c.call("metal")
	var dark: Color = c.call("metal_dark")
	var gold: Color = c.call("gold")
	var wood: Color = c.call("desk_wood")
	var shade: Color = c.call("desk_shade")
	var body: Color = c.call("appliance")
	var body_dark: Color = c.call("appliance_dark")
	var accent: Color = c.call("accent")
	match tile:
		"copier":  # a big machine with a raised lid, a panel and an output tray
			_foot(ci, p, 0, 32)
			_box(ci, p, 3, 12, 26, 18, body)
			for row in 2:
				_r(ci, p, 5, 19 + row * 6, 18, 4, body_dark)
				_r(ci, p, 11, 20 + row * 6, 6, 1, paper)
			_box(ci, p, 2, 3, 28, 8, body.lightened(0.08))
			_r(ci, p, 4, 5, 17, 4, c.call("screen"))  # the glass
			_r(ci, p, 6, 6, 8, 1, Color(c.call("screen_text"), 0.9))
			_box(ci, p, 4, -7, 18, 6, body_dark)      # the open lid
			_r(ci, p, 6, -5, 14, 2, c.call("shine"))
			_box(ci, p, 23, 5, 5, 4, body_dark)       # the buttons
			_r(ci, p, 24, 6, 1, 1, c.call("tray_red"))
			_r(ci, p, 26, 6, 1, 1, c.call("screen_text"))
			_box(ci, p, 26, 14, 5, 3, paper)          # copies coming out
			_r(ci, p, 27, 15, 3, 1, ink)
		"phone":  # a small stand with a big bright telephone
			_foot(ci, p, 4, 24)
			_r(ci, p, 8, 20, 3, 11, INK)
			_r(ci, p, 21, 20, 3, 11, INK)
			_box(ci, p, 4, 14, 24, 7, wood)
			var red: Color = c.call("tray_red")
			_box(ci, p, 7, 5, 15, 9, red)
			_oval(ci, p, 14, 10, 4, 3, paper)
			_r(ci, p, 13, 9, 2, 2, INK)
			_box(ci, p, 6, -1, 5, 5, red.darkened(0.15))   # the handset
			_box(ci, p, 18, -1, 5, 5, red.darkened(0.15))
			_box(ci, p, 10, 0, 9, 2, red.darkened(0.15))
			for i in 5:  # the curly cord
				_r(ci, p, 23 + i % 2 * 2, 4 + i * 2, 2, 2, INK)
			_box(ci, p, 23, 15, 4, 3, paper)
		"stamp_desk":
			_foot(ci, p)
			_box(ci, p, 1, 8, 30, 12, wood)
			_box(ci, p, 1, 21, 30, 8, shade)
			_r(ci, p, 13, 24, 6, 2, gold)
			_r(ci, p, 2, 29, 3, 3, shade.darkened(0.45))
			_r(ci, p, 27, 29, 3, 3, shade.darkened(0.45))
			_box(ci, p, 4, 9, 11, 9, paper)           # a contract with a red seal
			for row in 3:
				_r(ci, p, 6, 11 + row * 2, 7 - row, 1, ink)
			_oval(ci, p, 12, 15, 2, 2, c.call("tray_red"))
			_box(ci, p, 18, 13, 11, 5, INK.lightened(0.15))  # the ink pad
			_r(ci, p, 20, 14, 7, 2, c.call("tray_red"))
			for stamp in [[19, c.call("tray_red")], [25, c.call("tray_blue")]]:
				var x: float = stamp[0]
				_box(ci, p, x - 1, 4, 5, 3, shade.darkened(0.2))
				_box(ci, p, x, -1, 3, 5, stamp[1])
				_box(ci, p, x - 1, -4, 5, 3, stamp[1])
		"reception":  # a front counter with a bell and the visitors' book
			_foot(ci, p, 0, 32)
			_box(ci, p, 0, 11, 32, 19, shade)
			_r(ci, p, 3, 17, 26, 9, wood.darkened(0.08))
			_r(ci, p, 3, 20, 26, 2, gold if level >= 3 else accent)
			_box(ci, p, 0, 5, 32, 6, wood.lightened(0.12))
			_box(ci, p, 4, 0, 11, 6, paper)
			_r(ci, p, 9, 0, 1, 6, ink)
			_r(ci, p, 6, 2, 2, 1, ink)
			_r(ci, p, 11, 3, 2, 1, ink)
			_oval(ci, p, 23, 3, 4, 3, gold)           # the bell
			_r(ci, p, 22, -2, 2, 3, INK)
			_r(ci, p, 19, 5, 9, 1, INK)
		"bin":
			_foot(ci, p, 8, 16)
			_r(ci, p, 9, 13, 14, 17, INK)
			for x in 4:
				_r(ci, p, 10 + x * 3 + 0.0, 14, 2, 15, metal if x % 2 == 0 else dark)
			_box(ci, p, 8, 12, 16, 2, metal)
			_oval(ci, p, 13, 10, 3, 3, paper)
			_oval(ci, p, 19, 11, 3, 2, paper.darkened(0.12))
			_r(ci, p, 12, 9, 2, 1, ink)
			if variant % 2 == 0:
				_oval(ci, p, 26, 28, 2, 2, paper)     # one throw that missed
		"sink":
			_foot(ci, p, 0, 32)
			_box(ci, p, 0, 10, 32, 8, c.call("counter"))
			_box(ci, p, 0, 19, 32, 11, c.call("counter_shade"))
			_r(ci, p, 15, 20, 1, 9, INK)
			_r(ci, p, 11, 23, 3, 2, paper)
			_r(ci, p, 18, 23, 3, 2, paper)
			if level == 0:  # an old kettle instead of a sink
				_box(ci, p, 5, 3, 11, 9, metal)
				_r(ci, p, 8, 0, 5, 3, INK)
				_r(ci, p, 16, 5, 4, 2, metal.darkened(0.2))
				_box(ci, p, 22, 6, 5, 6, c.call("mug"))
			else:
				_box(ci, p, 5, 11, 15, 5, dark)
				_r(ci, p, 11, 2, 2, 10, metal)
				_r(ci, p, 11, 2, 7, 2, metal.lightened(0.2))
				_r(ci, p, 16, 4, 2, 2, metal)
				_box(ci, p, 23, 5, 4, 7, c.call("mug"))
				_box(ci, p, 28, 8, 3, 4, c.call("leaf_light"))
		"fridge":
			_foot(ci, p, 4, 24)
			_box(ci, p, 5, -10, 22, 40, body)
			_r(ci, p, 5, 5, 22, 1, INK)
			_r(ci, p, 22, -6, 2, 8, body_dark)
			_r(ci, p, 22, 9, 2, 12, body_dark)
			_box(ci, p, 8, -5, 6, 5, c.call("note_a"))
			_box(ci, p, 10, 11, 7, 8, paper)
			_r(ci, p, 11, 13, 4, 1, ink)
			_r(ci, p, 16, -2, 2, 2, c.call("tray_red"))
			_r(ci, p, 12, 9, 2, 2, c.call("tray_blue"))
		"vending":
			_foot(ci, p, 2, 28)
			_box(ci, p, 3, -12, 26, 42, accent.darkened(0.25))
			_r(ci, p, 5, -9, 17, 27, c.call("screen"))
			for row in 3:
				for column in 4:
					var can: Color = [c.call("tray_red"), c.call("tray_yellow"), c.call("tray_blue"), paper][(row + column + variant) % 4]
					_r(ci, p, 6 + column * 4, -6 + row * 9, 3, 5, can)
				_r(ci, p, 5, -1 + row * 9, 17, 1, metal)
			_r(ci, p, 24, -6, 3, 6, paper)
			_r(ci, p, 24, 3, 3, 2, c.call("screen_text"))
			_box(ci, p, 7, 21, 13, 5, INK.lightened(0.1))
			_r(ci, p, 5, -9, 5, 1, c.call("shine"))
		"round_table":
			_foot(ci, p, 2, 28)
			_r(ci, p, 14, 18, 4, 11, INK)
			_r(ci, p, 10, 28, 12, 2, INK)
			var cloth: Color = paper if level >= 3 else (accent if level == 0 else wood.lightened(0.1))
			_oval(ci, p, 16, 14, 16, 10, INK)
			_oval(ci, p, 16, 13, 15, 9, cloth.darkened(0.18))
			_oval(ci, p, 16, 12, 14, 8, cloth)
			if level == 0:  # checked oilcloth
				for x in 4:
					_r(ci, p, 6 + x * 6, 7, 2, 11, Color(paper, 0.55))
			elif level >= 3:
				_oval(ci, p, 16, 12, 6, 3, gold)
			match variant % 3:
				0:
					_box(ci, p, 7, 8, 4, 5, c.call("mug"))
					_box(ci, p, 20, 10, 5, 3, c.call("food_b"))
				1:
					_box(ci, p, 13, 3, 5, 9, c.call("leaf_light"))
					_box(ci, p, 14, 10, 4, 3, c.call("pot"))
				_:
					_box(ci, p, 8, 9, 9, 6, paper)
					_r(ci, p, 10, 11, 5, 1, ink)
					_box(ci, p, 21, 7, 4, 5, c.call("mug"))
		"armchair":
			_foot(ci, p, 2, 28)
			var soft: Color = c.call("sofa")
			_box(ci, p, 6, 0, 20, 18, c.call("sofa_dark"))
			_box(ci, p, 8, 15, 16, 11, soft)
			_box(ci, p, 3, 10, 6, 19, soft.lightened(0.1))
			_box(ci, p, 23, 10, 6, 19, soft.lightened(0.1))
			_r(ci, p, 10, 3, 12, 2, soft.lightened(0.15))
			if level >= 3:
				for x in [11, 16, 21]:
					_r(ci, p, x - 1, 8, 2, 2, gold)
		"coat_rack":
			_foot(ci, p, 8, 16)
			_r(ci, p, 15, -12, 2, 41, INK)
			_r(ci, p, 9, 28, 14, 2, INK)
			_r(ci, p, 9, -10, 14, 2, shade)
			_box(ci, p, 5, -7, 10, 22, accent.darkened(0.35))  # somebody's raincoat
			_r(ci, p, 9, -7, 2, 22, accent.darkened(0.55))
			_box(ci, p, 17, -15, 9, 5, shade.darkened(0.35))   # a hat
			_r(ci, p, 16, -11, 12, 2, INK)
			_box(ci, p, 19, -6, 4, 11, c.call("tray_yellow"))  # a scarf
		"side_table":
			_foot(ci, p, 5, 22)
			_box(ci, p, 5, 15, 22, 7, wood)
			_r(ci, p, 8, 22, 2, 8, INK)
			_r(ci, p, 22, 22, 2, 8, INK)
			if variant % 2 == 0:  # a lamp and magazines
				_r(ci, p, 11, 5, 2, 10, gold)
				_box(ci, p, 6, -2, 12, 7, c.call("lamp_shade"))
				_r(ci, p, 7, 5, 10, 1, c.call("lamp_glow"))
				_box(ci, p, 18, 13, 8, 3, c.call("tray_blue"))
			else:  # a tea tray
				_box(ci, p, 8, 12, 16, 3, metal)
				_box(ci, p, 10, 5, 7, 7, paper)
				_r(ci, p, 17, 7, 3, 2, paper)
				_box(ci, p, 20, 8, 3, 4, c.call("mug"))
		"flipchart":
			_foot(ci, p, 4, 24)
			for x in [7, 23]:
				_r(ci, p, x, 14, 2, 17, INK)
			_r(ci, p, 15, 16, 2, 13, INK)
			_box(ci, p, 4, -10, 24, 27, paper)
			_r(ci, p, 4, -10, 24, 3, dark)
			_r(ci, p, 7, -4, 12, 2, c.call("tray_blue"))
			for i in 4:
				_r(ci, p, 8 + i * 4, 11 - i * 3 - (variant + i) % 3, 3, 3 + i * 3 + (variant + i) % 3,
					c.call("tray_red") if i == 3 else dark)
			_r(ci, p, 7, 13, 18, 1, ink)
		"server":  # a switchboard cabinet with blinking lamps
			_foot(ci, p, 3, 26)
			_box(ci, p, 4, -12, 24, 42, dark)
			for row in 5:
				_r(ci, p, 7, -8 + row * 7, 18, 5, INK)
				for lamp in 4:
					var lit: Color = [c.call("screen_text"), c.call("tray_yellow"), c.call("tray_red")][(row * lamp + variant) % 3]
					_r(ci, p, 9 + lamp * 4, -6 + row * 7, 2, 1, lit)
			for i in 6:
				_r(ci, p, 25 + i, 22 + i * i / 4, 2, 2, INK)
		"aquarium":
			_foot(ci, p, 0, 32)
			_box(ci, p, 3, 17, 26, 13, shade)
			_r(ci, p, 15, 19, 2, 9, INK)
			_box(ci, p, 2, -4, 28, 20, c.call("water").darkened(0.15))
			_r(ci, p, 2, -4, 28, 3, c.call("shine"))
			_r(ci, p, 2, 13, 28, 3, c.call("box_tape"))
			for fish in [[7, 2, c.call("food_a")], [18, 7, c.call("tray_yellow")], [11, 9, c.call("tray_red")]]:
				_r(ci, p, fish[0], fish[1], 5, 3, fish[2])
				_r(ci, p, fish[0] - 2, fish[1], 2, 3, fish[2])
				_r(ci, p, fish[0] + 3, fish[1] + 1, 1, 1, INK)
			for x in [5, 25]:
				for i in 5:
					_r(ci, p, x + i % 2, 12 - i * 2, 2, 2, c.call("leaf_light"))
			_r(ci, p, 24, -1, 1, 1, paper)
			_r(ci, p, 25, 2, 2, 2, c.call("shine"))
		"globe":
			_foot(ci, p, 6, 20)
			_r(ci, p, 15, 17, 2, 12, gold)
			_r(ci, p, 9, 28, 14, 2, shade)
			_oval(ci, p, 16, 7, 12, 12, INK)
			_oval(ci, p, 16, 7, 11, 11, c.call("water"))
			for land in [[9, 1, 7, 4], [13, 5, 5, 6], [19, 9, 5, 4], [20, 0, 4, 3]]:
				_r(ci, p, land[0], land[1], land[2], land[3], c.call("leaf_light"))
			_r(ci, p, 4, 6, 24, 1, gold)
			_r(ci, p, 10, -1, 3, 1, c.call("shine"))
		"safe":
			_foot(ci, p, 3, 26)
			_box(ci, p, 4, 3, 24, 27, dark.darkened(0.15))
			_box(ci, p, 7, 6, 18, 20, dark.lightened(0.1))
			_oval(ci, p, 15, 15, 5, 5, INK)
			_oval(ci, p, 15, 15, 4, 4, metal)
			_r(ci, p, 14, 12, 2, 4, INK)
			_r(ci, p, 21, 13, 2, 6, gold)
			if variant % 2 == 0:
				_box(ci, p, 8, -3, 11, 5, paper)
		"stationery":  # open shelves with paper reams and binders
			_foot(ci, p, 1, 30)
			var frame: Color = c.call("cabinet_dark")
			_box(ci, p, 2, -10, 28, 40, frame)
			for row in 3:
				var y := -8 + row * 13
				_r(ci, p, 4, y, 24, 10, INK.lightened(0.08))
				if (row + variant) % 2 == 0:
					for i in 3:
						_box(ci, p, 5 + i * 8, y + 4 - (i + variant) % 3, 6, 5 + (i + variant) % 3, paper)
						_r(ci, p, 5 + i * 8, y + 7, 6, 1, c.call("tray_blue"))
				else:
					for i in 6:
						var binder: Color = c.call("folder_%d" % (1 + (i + row + variant) % 4))
						_r(ci, p, 5 + i * 4, y + 1 + (i * variant) % 2, 3, 9 - (i * variant) % 2, binder)
						_r(ci, p, 6 + i * 4, y + 5, 1, 2, paper)
				_r(ci, p, 3, y + 10, 26, 2, frame.lightened(0.25))
		"file_cart":
			_foot(ci, p, 3, 26)
			_box(ci, p, 4, 12, 24, 13, metal)
			for i in 5:
				_box(ci, p, 6 + i * 4, 5 + (i * 3 + variant) % 4, 3, 8, c.call("folder_%d" % (1 + (i + variant) % 4)))
			_r(ci, p, 4, 18, 24, 1, dark)
			for x in [6, 22]:
				_oval(ci, p, x + 2, 28, 3, 3, INK)
			_r(ci, p, 27, 6, 2, 8, dark)
		"bench":
			_foot(ci, p, 0, 32)
			_box(ci, p, 1, 5, 30, 7, shade)
			_box(ci, p, 0, 15, 32, 7, wood)
			for x in [3, 26]:
				_r(ci, p, x, 22, 3, 9, INK)
				_r(ci, p, x, 11, 3, 5, INK)
			_box(ci, p, 17, 12, 10, 4, accent)
			_box(ci, p, 5, 13, 8, 3, paper)
		"ficus":
			_foot(ci, p, 5, 22)
			_box(ci, p, 9, 20, 14, 10, c.call("pot"))
			_r(ci, p, 8, 19, 16, 3, gold if level >= 3 else c.call("pot").lightened(0.2))
			_r(ci, p, 15, 6, 2, 14, shade.darkened(0.3))
			var leaf: Color = c.call("leaf")
			var light: Color = c.call("leaf_light")
			for blob in [[16, 5, 11, 7], [9, -1, 8, 6], [23, 0, 8, 6], [16, -9, 9, 7], [12, 11, 6, 4], [22, 12, 5, 4]]:
				_oval(ci, p, blob[0], blob[1], blob[2], blob[3], INK)
				_oval(ci, p, blob[0], blob[1], blob[2] - 1, blob[3] - 1, leaf)
				_r(ci, p, blob[0] - 4, blob[1] - 3, 4, 2, light)
				_r(ci, p, blob[0] + 1, blob[1] + 1, 3, 2, light)
		"boiler":
			_foot(ci, p, 3, 26)
			_r(ci, p, 8, -14, 4, 12, metal.darkened(0.2))
			_r(ci, p, 20, -14, 4, 12, metal.darkened(0.3))
			_box(ci, p, 5, -4, 22, 33, c.call("cooler").darkened(0.2))
			_r(ci, p, 8, -2, 3, 28, c.call("shine"))
			for y in [0, 22]:
				_r(ci, p, 5, y, 22, 2, dark)
			_oval(ci, p, 17, 9, 6, 6, INK)
			_oval(ci, p, 17, 9, 5, 5, paper)
			_r(ci, p, 17, 6, 1, 4, c.call("tray_red"))
			_box(ci, p, 12, 17, 10, 3, c.call("tray_red"))
		_:
			return false
	return true


# ---------------------------------------------------------------- on the walls

static func _wall_things(ci: CanvasItem, tile: String, p: Vector2, variant: int, c: Callable) -> bool:
	var paper: Color = c.call("paper")
	var ink: Color = c.call("paper_ink")
	var metal: Color = c.call("metal")
	var dark: Color = c.call("metal_dark")
	var gold: Color = c.call("gold")
	match tile:
		"decor_map":
			_box(ci, p, 3, 8, 26, 18, c.call("sky"))
			for land in [[6, 11, 7, 5], [9, 15, 4, 8], [17, 10, 9, 6], [20, 15, 4, 5], [25, 21, 3, 3]]:
				_r(ci, p, land[0], land[1], land[2], land[3], c.call("leaf_light"))
			for pin in [[8, 13], [20, 12], [22, 18]]:
				_r(ci, p, pin[0], pin[1], 2, 2, c.call("tray_red"))
		"decor_notes":
			var spots := [[3, 9, "note_a"], [13, 11, "note_b"], [22, 8, "note_a"], [7, 19, "note_b"], [18, 20, "paper"]]
			for i in spots.size():
				var spot: Array = spots[i]
				_box(ci, p, spot[0] + (variant + i) % 2, spot[1], 7, 7, c.call(spot[2]))
				_r(ci, p, spot[0] + 2, spot[1] + 3, 4, 1, ink)
				_r(ci, p, spot[0] + 3, spot[1], 2, 1, c.call("tray_red"))
		"decor_wall_shelf":
			for y in [16, 26]:
				_box(ci, p, 3, y, 26, 2, c.call("desk_shade"))
			for i in 5:
				_box(ci, p, 5 + i * 4, 9 + (i + variant) % 3, 3, 6 - (i + variant) % 3, c.call("folder_%d" % (1 + i % 4)))
			_box(ci, p, 6, 21, 5, 4, c.call("pot"))
			_oval(ci, p, 8, 20, 4, 3, c.call("leaf_light"))
			_box(ci, p, 17, 20, 9, 5, c.call("box"))
		"decor_aircon":
			_box(ci, p, 3, 9, 26, 9, c.call("appliance"))
			for row in 2:
				_r(ci, p, 6, 13 + row * 2, 20, 1, c.call("appliance_dark"))
			_r(ci, p, 24, 11, 2, 1, c.call("screen_text"))
			for i in 3:
				_r(ci, p, 8 + i * 7, 19 + i % 2, 1, 5, Color(c.call("shine"), 0.5))
		"decor_hooks":
			_box(ci, p, 3, 11, 26, 3, c.call("desk_shade"))
			for i in 5:
				_r(ci, p, 6 + i * 5, 14, 1, 3, INK)
			_box(ci, p, 5, 16, 6, 11, c.call("accent").darkened(0.3))
			for i in 2:
				_r(ci, p, 15 + i * 5, 17, 3, 3, gold)
				_r(ci, p, 16 + i * 5, 20, 1, 4, gold)
		"decor_socket":
			_box(ci, p, 11, 17, 10, 7, paper)
			for x in [13, 17]:
				_r(ci, p, x, 19, 1, 2, INK)
			for i in 9:
				_r(ci, p, 17 + i, 22 + (i * i) / 8, 2, 2, INK)
		"decor_certificates":
			for frame in [[3, 9, 10, 12], [15, 8, 13, 9], [16, 20, 10, 7]]:
				_box(ci, p, frame[0], frame[1], frame[2], frame[3], gold)
				_r(ci, p, frame[0] + 2, frame[1] + 2, frame[2] - 4, frame[3] - 4, paper)
				_r(ci, p, frame[0] + 3, frame[1] + 4, frame[2] - 6, 1, ink)
			_r(ci, p, 7, 17, 2, 2, c.call("tray_red"))
		"decor_whiteboard":
			_box(ci, p, 1, 8, 30, 19, paper)
			for row in 3:
				_r(ci, p, 4, 11 + row * 4, 9 + (row * 5 + variant) % 8, 1, c.call("tray_blue"))
			_oval(ci, p, 24, 15, 5, 4, c.call("tray_red"))
			_oval(ci, p, 24, 15, 3, 2, paper)
			_r(ci, p, 17, 22, 9, 1, ink)
			for i in 3:
				_r(ci, p, 5 + i * 6, 24, 4, 2, c.call("tray_yellow" if i % 2 else "tray_red"))
		"decor_menu":
			_box(ci, p, 5, 7, 22, 21, c.call("desk_shade"))
			_r(ci, p, 7, 9, 18, 17, c.call("screen"))
			_r(ci, p, 11, 11, 10, 2, c.call("tray_yellow"))
			for row in 4:
				_r(ci, p, 9, 15 + row * 3, 9 + (row + variant) % 3, 1, paper)
				_r(ci, p, 21, 15 + row * 3, 2, 1, paper)
		"decor_mirror":
			_box(ci, p, 8, 7, 16, 21, gold)
			_r(ci, p, 10, 9, 12, 17, c.call("sky"))
			for i in 6:
				_r(ci, p, 11 + i, 19 - i, 2, 2, c.call("shine"))
		"decor_neon":
			var neon: Color = c.call("window_neon")
			_r(ci, p, 3, 10, 26, 16, Color(neon, 0.18))
			for bar in [[6, 13, 2, 10], [6, 13, 8, 2], [6, 21, 8, 2], [17, 13, 2, 10], [17, 21, 9, 2]]:
				_r(ci, p, bar[0], bar[1], bar[2], bar[3], neon)
		"decor_duct":
			for y in [11, 20]:
				_r(ci, p, 0, y - 1, 32, 6, INK)
				_r(ci, p, 0, y, 32, 4, metal.darkened(0.1 if y > 15 else 0.0))
				_r(ci, p, 0, y, 32, 1, metal.lightened(0.3))
				_box(ci, p, (variant * 7 + y) % 24 + 2, y - 1, 3, 6, dark)
		_:
			return false
	return true


# ---------------------------------------------------------------- on the floor

static func _floor_things(ci: CanvasItem, tile: String, p: Vector2, variant: int, c: Callable) -> bool:
	var paper: Color = c.call("paper")
	var ink: Color = c.call("paper_ink")
	var dark: Color = c.call("metal_dark")
	match tile:
		"decor_spill":
			var coffee := Color(0.35, 0.2, 0.08, 0.5)
			_oval(ci, p, 14, 18, 7, 4, coffee)
			_oval(ci, p, 23, 22, 2, 2, coffee)
			_box(ci, p, 19, 9, 6, 4, c.call("mug"))  # the cup that did it
		"decor_litter":
			for ball in [Vector2(7, 12), Vector2(21, 21), Vector2(18, 7)]:
				var at: Vector2 = ball + Vector2(variant % 4, (variant * 3) % 5)
				_oval(ci, p, at.x + 1, at.y + 2, 3, 2, Color(0, 0, 0, 0.2))
				_oval(ci, p, at.x, at.y, 3, 3, paper)
				_r(ci, p, at.x - 1, at.y, 2, 1, ink)
		"decor_powerstrip":
			for x in 32:
				_r(ci, p, x, 14 + roundf(sin(x * 0.25 + variant) * 4.0), 1, 1, Color(INK, 0.8))
			for i in 12:
				_r(ci, p, 20 + i / 3, 14 + i, 1, 1, Color(INK, 0.8))
			_box(ci, p, 6, 19, 17, 5, c.call("appliance"))
			for i in 4:
				_r(ci, p, 8 + i * 4, 21, 2, 1, INK)
			_r(ci, p, 21, 20, 1, 1, c.call("tray_red"))
		"decor_runner":  # a long carpet strip along a corridor
			var red: Color = c.call("meeting_carpet")
			_r(ci, p, 0, 3, 32, 26, red.darkened(0.25))
			_r(ci, p, 0, 5, 32, 22, red)
			for y in [7, 24]:
				_r(ci, p, 0, y, 32, 1, c.call("gold"))
			for x in [7, 23]:
				_r(ci, p, x, 14, 2, 4, c.call("meeting_carpet_spot"))
				_r(ci, p, x - 1, 15, 4, 2, c.call("meeting_carpet_spot"))
		"decor_arrow":
			var tape: Color = c.call("tray_yellow")
			_r(ci, p, 4, 14, 18, 4, Color(tape, 0.85))
			for i in 6:
				_r(ci, p, 22 + i, 10 + i, 1, 12 - i * 2, Color(tape, 0.85))
		"decor_grate":
			_box(ci, p, 6, 8, 20, 16, dark)
			for i in 5:
				_r(ci, p, 8 + i * 4, 10, 2, 12, INK)
		_:
			return false
	return true


# ---------------------------------------------------------------- under the ceiling
# Drawn above people; the fixture hangs about a cell higher than the cell it belongs to.

static func _ceiling_things(ci: CanvasItem, tile: String, p: Vector2, variant: int, c: Callable) -> bool:
	var gold: Color = c.call("gold")
	var glow: Color = c.call("lamp_glow")
	var metal: Color = c.call("metal")
	match tile:
		"decor_pendant":
			_r(ci, p, 15, -44, 1, 22, INK)
			for row in 5:
				_r(ci, p, 11 - row * 2, -22 + row, 10 + row * 4, 1, c.call("accent").darkened(row * 0.05))
			_r(ci, p, 3, -17, 26, 1, INK)
			_r(ci, p, 8, -16, 16, 2, glow)
			_oval(ci, p, 16, -11, 14, 5, Color(glow, 0.16))
		"decor_tube":
			for x in [6, 25]:
				_r(ci, p, x, -42, 1, 20, Color(INK, 0.7))
			_box(ci, p, 1, -23, 30, 4, metal)
			_r(ci, p, 3, -18, 26, 2, Color(c.call("light_ceiling"), 0.95))
			_oval(ci, p, 16, -13, 15, 4, Color(c.call("light_ceiling"), 0.12))
		"decor_chandelier":
			_r(ci, p, 15, -48, 2, 20, gold.darkened(0.25))
			_oval(ci, p, 16, -24, 7, 4, gold)
			_r(ci, p, 0, -22, 32, 2, gold)
			for x in [0, 8, 22, 30]:
				_r(ci, p, x, -29, 2, 7, c.call("paper"))
				_r(ci, p, x, -32, 2, 3, glow)
				_oval(ci, p, x + 1, -31, 4, 3, Color(glow, 0.2))
			for i in 5:
				_r(ci, p, 5 + i * 5, -19 + (i % 2) * 2, 2, 3, c.call("shine"))
		"decor_fan":
			_r(ci, p, 15, -40, 2, 14, INK)
			var turn := variant % 2
			_box(ci, p, -6 + turn * 4, -27, 18, 3, c.call("desk_wood"))
			_box(ci, p, 20 - turn * 4, -25, 18, 3, c.call("desk_wood"))
			_oval(ci, p, 16, -24, 5, 4, metal)
			_r(ci, p, 14, -21, 4, 2, glow)
		"decor_garland":
			for x in 32:
				_r(ci, p, x, -26 + roundf(sin(x / 32.0 * PI) * 6.0), 1, 1, INK)
			for i in 4:
				var x := 3 + i * 8
				var bulb: Color = [c.call("window_warm"), c.call("window_neon"), c.call("water")][(i + variant) % 3]
				var y := -25 + roundf(sin(x / 32.0 * PI) * 6.0)
				_r(ci, p, x, y, 3, 4, bulb)
				_oval(ci, p, x + 1, y + 2, 4, 4, Color(bulb, 0.2))
		_:
			return false
	return true
