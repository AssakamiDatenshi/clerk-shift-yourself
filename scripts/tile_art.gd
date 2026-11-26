extends RefCounted
## Code-drawn placeholders for floors, walls, furniture and decorations. Every colour comes
## from data/palettes.json. pos is the top-left corner of the 32x32 cell; tall objects reach
## into the cell above (negative y).
##
## variant: the low 4 bits pick a random look, the rest is a mask of joined neighbours:
## glass and roof_edge use UP/DOWN/LEFT/RIGHT, long tables use LEFT/RIGHT. For walls and the
## things hanging on them the rest is the style of the room they face (STYLE_*).
## Whatever is not drawn here is drawn by tile_extra.gd.

const TileExtra := preload("res://scripts/tile_extra.gd")
const INK := Color(0.07, 0.05, 0.1, 0.9)
const STYLE_FLOOR := 0    # the usual wall of the floor
const STYLE_TILE := 1     # tiled: kitchens and print rooms
const STYLE_BRICK := 2    # bare bricks: store rooms
const STYLE_WOOD := 3     # wooden panels
const STYLE_ACCENT := 4   # painted in a strong colour: meeting rooms
const STYLE_LIGHT := 5    # light panels: entrance halls
const UP := 1
const DOWN := 2
const LEFT := 4
const RIGHT := 8


static func _r(ci: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	ci.draw_rect(Rect2(p.x + x, p.y + y, w, h), color)


## A block with a dark outline, a lit top edge and a shaded bottom edge.
static func _box(ci: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	_r(ci, p, x - 1, y - 1, w + 2, h + 2, INK)
	_r(ci, p, x, y, w, h, color)
	_r(ci, p, x, y, w, 2, color.lightened(0.22))
	_r(ci, p, x, y + h - 2, w, 2, color.darkened(0.22))


## A filled ellipse made of whole pixel rows, so that it stays crisp.
static func _oval(ci: CanvasItem, p: Vector2, cx: float, cy: float, rx: int, ry: int, color: Color) -> void:
	for row in range(-ry, ry):
		var part := (row + 0.5) / ry
		var half := roundf(rx * sqrt(maxf(0.0, 1.0 - part * part)))
		if half > 0.0:
			_r(ci, p, cx - half, cy + row, half * 2.0, 1, color)


## An elliptic ring of whole pixel rows.
static func _ring(ci: CanvasItem, p: Vector2, cx: float, cy: float, rx: int, ry: int, thick: int,
		color: Color) -> void:
	for row in range(-ry, ry):
		var outer := (row + 0.5) / ry
		var half := roundf(rx * sqrt(maxf(0.0, 1.0 - outer * outer)))
		var inner := (row + 0.5) / maxf(1.0, ry - thick)
		var hole := roundf((rx - thick * 1.5) * sqrt(maxf(0.0, 1.0 - inner * inner))) if absf(inner) < 1.0 else 0.0
		if half <= hole:
			continue
		if hole <= 0.0:
			_r(ci, p, cx - half, cy + row, half * 2.0, 1, color)
		else:
			_r(ci, p, cx - half, cy + row, half - hole, 1, color)
			_r(ci, p, cx + hole, cy + row, half - hole, 1, color)


## Soft contact shadow at the foot of furniture.
static func _foot(ci: CanvasItem, p: Vector2, x: float = 2, w: float = 28) -> void:
	if Effects.on("blob_shadows"):
		ci.draw_texture_rect(Art.shadow_texture(), Rect2(p.x + x - 2, p.y + 25, w + 4, 11), false)


static func draw(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int) -> void:
	var c := func(key: String) -> Color: return Art.color(level, key)
	var mask := variant >> 4
	variant &= 15
	if tile.begins_with("decor_"):
		if not TileExtra.draw(ci, tile, p, level, variant, c):
			_decor(ci, tile, p, level, variant, c)
		return
	match tile:
		# ------------------------------------------------------------ ground
		"floor":
			_floor(ci, p, level, variant, c)
		"carpet":
			var base: Color = c.call("carpet")
			var spot: Color = c.call("carpet_spot")
			_r(ci, p, 0, 0, 32, 32, base)
			if level == 2:  # a quiet grid for the meeting rooms
				for i in 4:
					_r(ci, p, i * 8 + 3, 0, 1, 32, spot.lerp(base, 0.5))
					_r(ci, p, 0, i * 8 + 3, 32, 1, spot.lerp(base, 0.5))
					_r(ci, p, i * 8 + 3, i * 8 + 3, 1, 1, spot.lightened(0.25))
			else:
				for i in 4:
					_r(ci, p, 7 - i * 2 + 8, 8 + i * 2, 2, 2, spot)
					_r(ci, p, 7 + i * 2 + 8, 8 + i * 2, 2, 2, spot)
					_r(ci, p, 7 - i * 2 + 8, 22 - i * 2, 2, 2, spot)
					_r(ci, p, 7 + i * 2 + 8, 22 - i * 2, 2, 2, spot)
				if level >= 3:  # gold dots in the weave of the executive floors
					for at in [Vector2(0, 0), Vector2(16, 16)]:
						_r(ci, p, at.x, at.y, 2, 2, spot.lerp(c.call("gold"), 0.45))
			for i in 6:
				_r(ci, p, (variant * 7 + i * 11) % 31, (variant * 5 + i * 13) % 31, 1, 1, base.darkened(0.18))
		"rug_top":
			_r(ci, p, 0, 0, 32, 2, c.call("gold"))
			_r(ci, p, 0, 3, 32, 1, c.call("gold").darkened(0.25))
		"rug_bottom":
			_r(ci, p, 0, 30, 32, 2, c.call("gold"))
			_r(ci, p, 0, 28, 32, 1, c.call("gold").darkened(0.25))
		"rug_left":
			_r(ci, p, 0, 0, 2, 32, c.call("gold"))
			_r(ci, p, 3, 0, 1, 32, c.call("gold").darkened(0.25))
		"rug_right":
			_r(ci, p, 30, 0, 2, 32, c.call("gold"))
			_r(ci, p, 28, 0, 1, 32, c.call("gold").darkened(0.25))
		"parquet":
			var a: Color = c.call("parquet")
			var b: Color = c.call("parquet_alt")
			_r(ci, p, 0, 0, 32, 32, a)
			for block in 4:
				var o := Vector2((block % 2) * 16, (block / 2) * 16)
				var upright := (block % 2) ^ (block / 2) == 1
				for strip in 4:
					var color: Color = a if (strip + variant + block) % 3 else b
					if upright:
						_r(ci, p, o.x + strip * 4, o.y, 3, 16, color)
						_r(ci, p, o.x + strip * 4 + 3, o.y, 1, 16, b.darkened(0.2))
					else:
						_r(ci, p, o.x, o.y + strip * 4, 16, 3, color)
						_r(ci, p, o.x, o.y + strip * 4 + 3, 16, 1, b.darkened(0.2))
		"marble":
			var stone: Color = c.call("marble")
			var vein: Color = c.call("marble_vein")
			_r(ci, p, 0, 0, 32, 32, stone)
			var x := float((variant * 9) % 20)
			for step in 10:
				_r(ci, p, fmod(x + step * 2 + (step % 3), 30.0), step * 3 + 1, 3, 1, vein)
			for step in 4:
				_r(ci, p, (variant * 5 + 17 + step) % 29, 20 + step * 2, 2, 1, vein.lerp(stone, 0.4))
			_r(ci, p, 0, 31, 32, 1, vein.darkened(0.08))
			_r(ci, p, 31, 0, 1, 32, vein.darkened(0.08))
			_r(ci, p, 1, 1, 10, 1, stone.lightened(0.3))
			if level >= 3:  # inlaid diamonds where four slabs meet
				_r(ci, p, 30, 29, 2, 6, c.call("gold").darkened(0.1))
				_r(ci, p, 28, 31, 6, 2, c.call("gold").darkened(0.1))
		"kitchen":
			for y in 4:
				for x in 4:
					_r(ci, p, x * 8, y * 8, 8, 8, c.call("kitchen" if (x + y) % 2 == 0 else "kitchen_alt"))
		"roof_floor":
			var roof: Color = c.call("roof_floor")
			_r(ci, p, 0, 0, 32, 32, roof)
			_r(ci, p, 1, 1, 30, 1, roof.lightened(0.12))
			_r(ci, p, 0, 30, 32, 2, c.call("roof_line"))
			_r(ci, p, 30, 0, 2, 32, c.call("roof_line"))
			for i in 5:
				_r(ci, p, (variant * 11 + i * 7) % 29, (variant * 3 + i * 9) % 29, 2, 1, roof.darkened(0.15))
			for i in 3:
				_r(ci, p, (variant * 5 + i * 13 + 3) % 29, (variant * 13 + i * 5 + 2) % 29, 1, 1, roof.lightened(0.18))
		"trim_top":
			_r(ci, p, 0, -1, 32, 2, c.call("trim"))
			_r(ci, p, 0, 1, 32, 1, Color(0, 0, 0, 0.18))
		"trim_left":
			_r(ci, p, -1, 0, 2, 32, c.call("trim"))
			_r(ci, p, 1, 0, 1, 32, Color(0, 0, 0, 0.18))
		# ------------------------------------------------------------ walls
		"wall":
			_wall(ci, p, level, variant, c, mask)
		"wall_top":
			var top: Color = c.call("wall_top")
			_r(ci, p, 0, 0, 32, 32, top)
			_r(ci, p, 0, 0, 32, 1, top.lightened(0.18))
			_r(ci, p, 0, 31, 32, 1, top.darkened(0.25))
			_r(ci, p, 6 + variant % 3 * 6, 8, 6, 1, top.lightened(0.08))
			_r(ci, p, 14 - variant % 4 * 3, 21, 8, 1, top.darkened(0.12))
		"window":
			_wall(ci, p, level, variant, c, mask)
			_window(ci, p, level, variant, c)
		"board":
			_wall(ci, p, level, variant, c, mask)
			_box(ci, p, 3, 5, 26, 18, c.call("cork"))
			_box(ci, p, 6, 8, 7, 8, c.call("note_a"))
			_box(ci, p, 16, 7, 9, 6, c.call("note_b"))
			_box(ci, p, 17, 16, 6, 5, c.call("paper"))
			for note in [[9, 8], [20, 7], [20, 16]]:
				_r(ci, p, note[0], note[1], 2, 2, c.call("mug"))
			_r(ci, p, 7, 11, 5, 1, c.call("paper_ink"))
			_r(ci, p, 7, 13, 4, 1, c.call("paper_ink"))
		"clock":
			_wall(ci, p, level, variant, c, mask)
			_oval(ci, p, 16, 14, 10, 10, INK)
			_oval(ci, p, 16, 14, 9, 9, c.call("gold") if level >= 3 else c.call("metal"))
			_oval(ci, p, 16, 14, 7, 7, c.call("clock_face"))
			for tick in [Vector2(15, 8), Vector2(15, 19), Vector2(10, 13), Vector2(21, 13)]:
				_r(ci, p, tick.x, tick.y, 2 if tick.y != 13 else 1, 1, INK)
			_r(ci, p, 15, 9, 2, 6, INK)
			_r(ci, p, 16, 13, 5, 2, INK)
		"door":
			_wall(ci, p, level, variant, c, mask)
			_box(ci, p, 6, 4, 20, 28, c.call("door"))
			_r(ci, p, 9, 8, 14, 9, c.call("door_dark"))
			_r(ci, p, 9, 20, 14, 9, c.call("door_dark"))
			_r(ci, p, 21, 18, 3, 2, c.call("window_warm"))
		"sign":
			_wall(ci, p, level, variant, c, mask)
			_box(ci, p, 5, 8, 22, 12, c.call("sign"))
			_r(ci, p, 8, 11, 12, 2, c.call("door_dark"))
			_r(ci, p, 8, 15, 9, 2, c.call("door_dark"))
			for i in 3:
				_r(ci, p, 21 + i, 12 + i, 1, 6 - i * 2, c.call("mug"))
		"glass":
			_glass(ci, p, mask, c)
		"roof_edge":
			_r(ci, p, 0, 0, 32, 32, c.call("night_sky"))
			var h := 10 + variant * 5 % 17
			_r(ci, p, 3, 32 - h, 12, h, c.call("skyline_far"))
			_r(ci, p, 17, 32 - (34 - h) / 2 - 6, 12, (34 - h) / 2 + 6, c.call("skyline_near"))
			for i in 6:
				if (variant + i) % 3:
					_r(ci, p, 5 + (i % 2) * 5, 34 - h + (i / 2) * 5, 2, 3, c.call("window_warm"))
				else:
					_r(ci, p, 19 + (i % 2) * 5, 24 + (i / 2) * 3, 2, 2, c.call("window_neon"))
			_r(ci, p, (variant * 13) % 30, 3 + variant % 5, 1, 1, Color(1, 1, 1, 0.8))
			_r(ci, p, (variant * 7 + 11) % 30, (variant * 11) % 14, 1, 1, Color(1, 1, 1, 0.5))
			_parapet(ci, p, mask, c)
		# ------------------------------------------------------------ desks and tables
		"desk":
			_desk(ci, p, level, variant, c)
		"my_desk":
			_foot(ci, p)
			_box(ci, p, 1, 11, 30, 11, c.call("desk_wood"))
			_box(ci, p, 1, 23, 30, 6, c.call("desk_shade"))
			_box(ci, p, 6, -6, 20, 17, c.call("monitor"))
			_r(ci, p, 8, -4, 16, 12, c.call("screen"))
			for row in 4:
				_r(ci, p, 9, -3 + row * 3, 13 - (row * 5) % 7, 1, c.call("my_screen_text"))
			_r(ci, p, 14, 11, 4, 3, c.call("monitor").darkened(0.3))
			_box(ci, p, 8, 16, 15, 4, c.call("keyboard"))
			for key_x in 6:
				_r(ci, p, 9 + key_x * 2 + 1, 17, 1, 1, c.call("keyboard").darkened(0.35))
			_box(ci, p, 26, 15, 4, 5, c.call("mug"))
			_box(ci, p, 2, 13, 4, 7, c.call("paper"))
			_r(ci, p, 22, -6, 4, 4, c.call("note_a"))  # the hero's sticky note
		"office_chair":
			var seat: Color = c.call("office_chair")
			if level >= 3:  # high leather backs with brass studs
				_box(ci, p, 6, 5, 20, 22, seat)
				_r(ci, p, 9, 8, 14, 1, seat.lightened(0.3))
				for stud in [Vector2(8, 8), Vector2(22, 8), Vector2(8, 15), Vector2(22, 15)]:
					_r(ci, p, stud.x, stud.y, 2, 2, c.call("gold"))
			else:
				_box(ci, p, 7, 9, 18, 17, seat)
				_r(ci, p, 10, 12, 12, 1, seat.lightened(0.35))
				if variant % 3 == 1:  # a slatted back
					for x in [11, 15, 19]:
						_r(ci, p, x, 14, 2, 9, seat.darkened(0.3))
				if variant % 5 == 3:  # a jacket hung over it
					_box(ci, p, 5, 11, 8, 13, c.call("accent").darkened(0.4))
		"sort_table":
			_foot(ci, p)
			_box(ci, p, 0, 8, 32, 17, c.call("sort_table"))
			_r(ci, p, 2, 26, 3, 6, INK)
			_r(ci, p, 27, 26, 3, 6, INK)
			var trays := ["tray_red", "tray_blue", "tray_yellow"]
			for i in 3:
				_box(ci, p, 3 + i * 10, 10, 6, 10, c.call(trays[i]))
				_r(ci, p, 4 + i * 10, 8, 4, 4, c.call("paper"))
				_r(ci, p, 5 + i * 10, 10, 2, 1, c.call("paper_ink"))
		"meeting_table":
			_meeting_table(ci, p, level, variant, mask, c)
		"boss_desk":
			_boss_desk(ci, p, variant, mask, c)
		# ------------------------------------------------------------ furniture
		"shelf":
			_shelf(ci, p, level, variant, c)
		"cabinet":
			_foot(ci, p, 3, 26)
			_box(ci, p, 4, -6, 24, 36, c.call("cabinet"))
			for row in 3:
				_r(ci, p, 6, -3 + row * 11, 20, 9, c.call("cabinet_dark"))
				_r(ci, p, 7, -2 + row * 11, 18, 7, c.call("cabinet"))
				_r(ci, p, 13, 0 + row * 11, 6, 2, c.call("paper"))
			if level == 0 and variant % 2 == 0:  # a drawer that does not close
				_box(ci, p, 3, 10, 26, 6, c.call("cabinet"))
				_r(ci, p, 6, 8, 18, 3, c.call("paper"))
		"printer":
			_foot(ci, p, 3, 26)
			_box(ci, p, 5, 14, 22, 16, c.call("printer_dark"))
			_box(ci, p, 3, 3, 26, 12, c.call("printer"))
			_box(ci, p, 9, -5, 14, 7, c.call("paper"))
			_r(ci, p, 11, -3, 9, 1, c.call("paper_ink"))
			_r(ci, p, 6, 8, 14, 3, c.call("printer_dark"))
			_r(ci, p, 23, 7, 3, 2, c.call("screen_text"))
			_box(ci, p, 9, 18, 14, 4, c.call("paper"))
		"cooler":
			_foot(ci, p, 6, 20)
			_box(ci, p, 9, 8, 14, 22, c.call("cooler"))
			_box(ci, p, 10, -10, 12, 16, c.call("water"))
			_r(ci, p, 12, -8, 2, 12, c.call("shine"))
			_r(ci, p, 13, -13, 6, 3, c.call("water").darkened(0.2))
			_r(ci, p, 11, 12, 4, 3, c.call("window_neon"))
			_r(ci, p, 17, 12, 4, 3, c.call("sky"))
			_r(ci, p, 11, 18, 10, 6, c.call("machine_dark"))
			_r(ci, p, 14, 21, 4, 3, c.call("paper"))
		"coffee":
			_foot(ci, p, 4, 24)
			_box(ci, p, 4, 17, 24, 13, c.call("desk_shade"))
			_box(ci, p, 7, -6, 18, 22, c.call("machine"))
			_r(ci, p, 10, -3, 12, 5, c.call("screen"))
			_r(ci, p, 11, -2, 6, 1, c.call("screen_text"))
			_r(ci, p, 9, 5, 14, 9, c.call("machine_dark"))
			_r(ci, p, 15, 5, 2, 4, c.call("cooler"))
			_box(ci, p, 13, 10, 6, 5, c.call("mug"))
			_r(ci, p, 21, 3, 2, 2, c.call("elevator_lamp"))
		"boxes":
			_foot(ci, p, 1, 30)
			var box: Color = c.call("box")
			_box(ci, p, 2, 15, 17, 15, box)
			_box(ci, p, 18, 19, 12, 11, box.darkened(0.1))
			_box(ci, p, 6 + variant % 4, 1, 15, 13, box.lightened(0.08))
			for at in [[9, 15, 3, 15], [22, 19, 3, 11], [12 + variant % 4, 1, 3, 13]]:
				_r(ci, p, at[0], at[1], at[2], at[3], c.call("box_tape"))
			_r(ci, p, 4, 21, 4, 3, c.call("paper"))
		"paper_stack":
			_foot(ci, p, 3, 26)
			for pile in [[4, 6 + variant % 3], [17, 3 + (variant * 2) % 5]]:
				for i in pile[1]:
					var shift: int = (i * 3 + variant) % 3 - 1
					_box(ci, p, pile[0] + shift, 27 - i * 4, 10, 3,
						c.call("paper") if i % 4 else c.call("folder_%d" % (1 + i % 4)))
		"lamp":
			_foot(ci, p, 9, 14)
			_r(ci, p, 15, -2, 2, 30, c.call("lamp_pole"))
			_box(ci, p, 11, 27, 10, 3, c.call("lamp_pole"))
			_box(ci, p, 9, -9, 14, 8, c.call("lamp_shade"))
			_box(ci, p, 12, -13, 8, 4, c.call("lamp_shade"))
			_r(ci, p, 11, -1, 10, 2, c.call("lamp_glow"))
		"plant":
			_foot(ci, p, 6, 20)
			_box(ci, p, 10, 20, 12, 10, c.call("pot"))
			_r(ci, p, 9, 19, 14, 3, c.call("pot").lightened(0.2))
			if level >= 3:
				_r(ci, p, 10, 24, 12, 2, c.call("gold"))
			var leaf: Color = c.call("leaf")
			var light: Color = c.call("leaf_light")
			if variant % 2 == 0:  # a bushy plant
				for blob in [[7, 6, 10], [16, 3, 10], [10, -4, 11], [5, 12, 9], [19, 11, 9]]:
					_box(ci, p, blob[0], blob[1], blob[2], 8, leaf)
					_r(ci, p, blob[0] + 2, blob[1] + 2, 4, 2, light)
			else:  # a palm
				_r(ci, p, 15, 0, 2, 20, c.call("box").darkened(0.35))
				for i in 6:
					_r(ci, p, 15 - i * 2.6, -8 + i * i * 0.5, 4, 3, leaf if i % 2 else light)
					_r(ci, p, 13 + i * 2.6, -8 + i * i * 0.5, 4, 3, leaf if i % 2 else light)
					_r(ci, p, 15 - i * 1.6, -1 + i, 3, 3, leaf)
					_r(ci, p, 14 + i * 1.6, -1 + i, 3, 3, leaf)
		"sofa":
			_foot(ci, p, 0, 32)
			var sofa: Color = c.call("sofa")
			_box(ci, p, 1, 3, 30, 14, c.call("sofa_dark"))
			_box(ci, p, 4, 15, 24, 11, sofa)
			_box(ci, p, 0, 10, 6, 19, sofa.lightened(0.08))
			_box(ci, p, 26, 10, 6, 19, sofa.lightened(0.08))
			_r(ci, p, 15, 16, 1, 9, sofa.darkened(0.3))
			_box(ci, p, 8, 8, 7, 7, c.call("window_warm") if variant % 2 else c.call("note_b"))
		"elevator":
			_box(ci, p, 1, -12, 30, 43, c.call("elevator_frame"))
			_r(ci, p, 4, -4, 11, 34, c.call("elevator_door"))
			_r(ci, p, 17, -4, 11, 34, c.call("elevator_door_alt"))
			_r(ci, p, 5, -3, 2, 31, c.call("elevator_door").lightened(0.35))
			_r(ci, p, 15, -4, 2, 34, INK)
			_r(ci, p, 11, -10, 10, 4, INK)
			_r(ci, p, 13, -9, 2, 2, c.call("elevator_lamp"))
			_r(ci, p, 17, -9, 2, 2, c.call("screen_text"))
			if level >= 3:  # brass doors surround
				_r(ci, p, 2, -5, 28, 1, c.call("gold"))
				_r(ci, p, 2, -5, 1, 35, c.call("gold"))
				_r(ci, p, 29, -5, 1, 35, c.call("gold"))
		"cafeteria":
			_foot(ci, p, 0, 32)
			_box(ci, p, 0, 8, 32, 8, c.call("counter"))
			_box(ci, p, 0, 17, 32, 13, c.call("counter_shade"))
			_r(ci, p, 2, 20, 28, 2, c.call("counter"))
			match variant % 3:
				0:
					_box(ci, p, 5, 3, 10, 6, c.call("food_a"))
					_box(ci, p, 19, 6, 9, 4, c.call("food_b"))
				1:
					_box(ci, p, 6, -1, 8, 11, c.call("machine"))
					_box(ci, p, 20, 4, 5, 6, c.call("paper"))
				_:
					_box(ci, p, 4, 6, 24, 4, c.call("paper"))
					for i in 4:
						_box(ci, p, 6 + i * 6, 2, 4, 5, c.call("food_a" if i % 2 else "food_b"))
		"red_chair":
			_red_chair(ci, p, c)
		"paper":
			_box(ci, p, 8, 6, 16, 20, c.call("paper"))
			for row in 3:
				_r(ci, p, 10, 10 + row * 4, 12 - row * 2, 1, c.call("paper_ink"))
		_:
			if not TileExtra.draw(ci, tile, p, level, variant, c):
				_r(ci, p, 0, 0, 32, 32, Color.MAGENTA)


## Windows differ in what is seen through them and in how the blinds hang.
static func _window(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable) -> void:
	var trim: Color = c.call("trim")
	if level == 0:  # a basement window high under the ceiling: the pavement and passing feet
		_box(ci, p, 3, 8, 26, 12, trim.darkened(0.2))
		_r(ci, p, 5, 10, 22, 8, c.call("sky"))
		_r(ci, p, 5, 15, 22, 3, c.call("concrete_line"))
		if variant % 3 != 1:
			for foot in [8 + variant % 5, 13 + variant % 5]:
				_r(ci, p, foot, 11, 2, 4, INK)
				_r(ci, p, foot - 1, 14, 4, 2, INK)
		for x in [9, 15, 21]:  # the bars
			_r(ci, p, x, 8, 1, 12, c.call("metal_dark"))
		_r(ci, p, 2, 20, 28, 2, c.call("wall_top"))
		return
	_box(ci, p, 3, 9, 26, 17, trim)
	var sky: Color = c.call("sky") if level < 4 else c.call("night_sky")
	_r(ci, p, 5, 11, 22, 13, sky)
	if level < 4:
		_r(ci, p, 5, 18, 22, 6, c.call("sky_low"))
	if level == 1 and variant % 2 == 0:  # a tree outside
		_oval(ci, p, 11, 19, 6, 5, c.call("leaf"))
		_oval(ci, p, 9, 17, 3, 2, c.call("leaf_light"))
		_r(ci, p, 19, 14, 5, 2, Color(1, 1, 1, 0.7))
	else:  # the city, higher floors see more of it
		for i in 4:
			var h := 3 + (variant * 3 + i * 5) % (4 + level)
			_r(ci, p, 6 + i * 5, 24 - h, 4, h, c.call("skyline_far") if i % 2 else c.call("skyline_near"))
			_r(ci, p, 7 + i * 5, 26 - h, 1, 1, c.call("window_warm"))
		if level == 4:
			_r(ci, p, 8 + variant % 12, 13, 1, 1, Color(1, 1, 1, 0.9))
			_r(ci, p, 20, 12 + variant % 3, 1, 1, Color(1, 1, 1, 0.6))
	_r(ci, p, 15, 11, 2, 13, trim)
	_r(ci, p, 5, 11, 22, 1, Color(1, 1, 1, 0.5))
	if level <= 2:  # blinds: raised, half down or tilted
		match variant % 3:
			0:
				_r(ci, p, 5, 11, 22, 2, trim.darkened(0.15))
			1:
				for row in 4:
					_r(ci, p, 5, 11 + row * 2, 22, 1, trim)
				_r(ci, p, 24, 11, 1, 12, INK)
			_:
				for row in 6:
					_r(ci, p, 5, 12 + row * 2, 22, 1, Color(trim, 0.65))
	else:  # heavy curtains upstairs
		for side in [2, 25]:
			_r(ci, p, side, 9, 5, 18, c.call("sofa"))
			_r(ci, p, side + 2, 10, 1, 16, c.call("sofa_dark"))
			_r(ci, p, side, 19, 5, 2, c.call("gold"))
		_r(ci, p, 1, 8, 30, 3, c.call("gold"))
	_r(ci, p, 2, 26, 28, 2, trim)
	if level >= 1 and variant % 4 == 3:  # a flower pot on the sill
		_box(ci, p, 20, 22, 4, 4, c.call("pot"))
		_oval(ci, p, 22, 20, 3, 2, c.call("leaf_light"))


static func _floor(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable) -> void:
	var a: Color = c.call("floor")
	var b: Color = c.call("floor_alt")
	match level:
		0:  # worn linoleum squares
			for i in 4:
				var o := Vector2((i % 2) * 16, (i / 2) * 16)
				var color: Color = a if (i % 2 + i / 2) % 2 == 0 else b
				_r(ci, p, o.x, o.y, 16, 16, color)
				_r(ci, p, o.x, o.y, 15, 1, color.lightened(0.09))
				_r(ci, p, o.x + 15, o.y, 1, 16, color.darkened(0.12))
				_r(ci, p, o.x, o.y + 15, 16, 1, color.darkened(0.12))
			for i in 4:
				_r(ci, p, (variant * 13 + i * 9) % 29, (variant * 7 + i * 17) % 29, 1 + i % 3, 1, a.darkened(0.2))
		1:  # carpet tiles
			var base: Color = a if variant % 2 == 0 else b
			_r(ci, p, 0, 0, 32, 32, base)
			for y in 8:
				for x in 8:
					if (x + y + variant) % 3 == 0:
						_r(ci, p, x * 4 + 1 + y % 2, y * 4 + 1, 1, 1, base.darkened(0.12))
					elif (x * 3 + y) % 5 == 0:
						_r(ci, p, x * 4 + 2, y * 4 + 2, 1, 1, base.lightened(0.15))
			_r(ci, p, 0, 31, 32, 1, base.darkened(0.1))
			_r(ci, p, 31, 0, 1, 32, base.darkened(0.1))
		2:  # laminate planks
			for row in 4:
				var color: Color = a if (row + variant) % 3 else b
				_r(ci, p, 0, row * 8, 32, 8, color)
				_r(ci, p, 0, row * 8, 32, 1, color.lightened(0.12))
				_r(ci, p, 0, row * 8 + 7, 32, 1, color.darkened(0.2))
				_r(ci, p, (row * 13 + variant * 5) % 31, row * 8, 1, 8, color.darkened(0.2))
				_r(ci, p, (row * 7 + variant * 11) % 24 + 3, row * 8 + 3, 6, 1, color.darkened(0.08))
		_:  # large stone tiles
			var base: Color = a if variant % 2 == 0 else b
			_r(ci, p, 0, 0, 32, 32, base.darkened(0.2))
			_r(ci, p, 1, 1, 30, 30, base)
			_r(ci, p, 1, 1, 30, 2, base.lightened(0.14))
			_r(ci, p, 1, 1, 2, 30, base.lightened(0.14))
			for i in 4:
				_r(ci, p, (variant * 9 + i * 11) % 26 + 3, (variant * 5 + i * 7) % 26 + 3, 2, 1, base.darkened(0.12))


static func _wall(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable,
		style: int = STYLE_FLOOR) -> void:
	var wall: Color = c.call("wall")
	if style != STYLE_FLOOR:
		_room_wall(ci, p, level, variant, c, style)
		return
	_r(ci, p, 0, 0, 32, 8, c.call("wall_top"))
	_r(ci, p, 0, 7, 32, 1, INK)
	_r(ci, p, 0, 8, 32, 24, wall)
	_r(ci, p, 0, 8, 32, 2, wall.lightened(0.2))
	match level:
		0:  # painted bricks of the basement with a heating pipe along them
			for row in 3:
				_r(ci, p, 0, 13 + row * 5, 32, 1, wall.darkened(0.14))
				for x in 3:
					_r(ci, p, (x * 12 + row * 6 + variant * 2) % 31, 10 + row * 5, 1, 3, wall.darkened(0.14))
			if variant % 5 == 2:  # a damp patch
				_r(ci, p, 8, 20, 12, 8, c.call("stain"))
				_r(ci, p, 11, 16, 5, 4, c.call("stain"))
			_r(ci, p, 0, 10, 32, 5, INK)
			_r(ci, p, 0, 11, 32, 3, c.call("metal"))
			_r(ci, p, 0, 11, 32, 1, c.call("metal").lightened(0.35))
			if variant % 3 == 0:  # a joint of the pipe
				_box(ci, p, 13, 10, 4, 5, c.call("metal_dark"))
		1:  # office panels and a chair rail
			_r(ci, p, 15, 10, 1, 18, wall.darkened(0.12))
			_r(ci, p, 16, 10, 1, 18, wall.lightened(0.12))
			_r(ci, p, 0, 21, 32, 2, c.call("partition_trim"))
			_r(ci, p, 0, 23, 32, 1, wall.darkened(0.18))
		2:  # smooth panels with two accent lines
			_r(ci, p, 15, 10, 1, 18, wall.darkened(0.12))
			_r(ci, p, 16, 10, 1, 18, wall.lightened(0.12))
			_r(ci, p, 0, 12, 32, 2, c.call("partition_trim"))
			_r(ci, p, 0, 15, 32, 1, c.call("partition_trim"))
		3:  # wood panelling under a gold line
			for x in 4:
				_r(ci, p, x * 8 + 2, 10, 3, 12, wall.lightened(0.07))
			_r(ci, p, 0, 10, 32, 1, c.call("gold"))
			_r(ci, p, 0, 22, 32, 1, c.call("trim"))
			_r(ci, p, 2, 23, 12, 5, wall.darkened(0.2))
			_r(ci, p, 18, 23, 12, 5, wall.darkened(0.2))
		_:  # striped wallpaper over a dark dado
			for x in 4:
				_r(ci, p, x * 8 + 2, 10, 4, 12, wall.lightened(0.08))
				_r(ci, p, x * 8 + 7, 10, 1, 12, c.call("gold").lerp(wall, 0.55))
			_r(ci, p, 0, 22, 32, 2, c.call("gold"))
			_r(ci, p, 0, 24, 32, 4, c.call("wall_base"))
			_r(ci, p, 15, 24, 2, 4, c.call("gold").darkened(0.25))
	_r(ci, p, 0, 28, 32, 4, c.call("wall_base"))
	_r(ci, p, 0, 28, 32, 1, c.call("wall_base").lightened(0.25))
	_r(ci, p, 0, 31, 32, 1, INK)


## The wall of a room with its own look.
static func _room_wall(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable, style: int) -> void:
	var key: String = ["wall", "wall_tile", "wall_brick", "wall_wood", "wall_alt", "wall"][style]
	var wall: Color = c.call(key)
	if style == STYLE_LIGHT:
		wall = wall.lightened(0.18)
	_r(ci, p, 0, 0, 32, 8, c.call("wall_top"))
	_r(ci, p, 0, 7, 32, 1, INK)
	_r(ci, p, 0, 8, 32, 24, wall)
	_r(ci, p, 0, 8, 32, 2, wall.lightened(0.2))
	match style:
		STYLE_TILE:
			var grout := wall.darkened(0.2)
			for row in 3:
				_r(ci, p, 0, 15 + row * 5, 32, 1, grout)
				for x in 5:
					_r(ci, p, x * 7 + (row % 2) * 3, 16 + row * 5, 1, 4, grout)
			_r(ci, p, 0, 13, 32, 2, c.call("accent"))
		STYLE_BRICK:
			var joint := wall.darkened(0.25)
			for row in 5:
				_r(ci, p, 0, 10 + row * 4, 32, 1, joint)
				for x in 4:
					var at := (x * 9 + row * 5 + variant) % 31
					_r(ci, p, at, 11 + row * 4, 1, 3, joint)
					if (x + row + variant) % 4 == 0:
						_r(ci, p, at + 1, 11 + row * 4, 5, 3, wall.lightened(0.1))
		STYLE_WOOD:
			for x in 4:
				_r(ci, p, x * 8, 10, 1, 18, wall.darkened(0.3))
				_r(ci, p, x * 8 + 1, 10, 1, 18, wall.lightened(0.14))
				_r(ci, p, x * 8 + 4, 13 + (variant + x * 3) % 9, 1, 6, wall.darkened(0.15))
			_r(ci, p, 0, 22, 32, 2, c.call("gold") if level >= 3 else wall.darkened(0.2))
		STYLE_ACCENT:
			_r(ci, p, 0, 21, 32, 2, c.call("trim"))
			_r(ci, p, 0, 23, 32, 5, wall.darkened(0.22))
			if level >= 3:
				for x in 3:
					_r(ci, p, 5 + x * 11, 14, 2, 2, c.call("gold"))
		_:
			_box(ci, p, 3, 12, 26, 13, wall.darkened(0.06))
			_r(ci, p, 5, 14, 22, 9, wall.lightened(0.08))
			if level >= 3:
				_r(ci, p, 0, 10, 32, 1, c.call("gold"))
	_r(ci, p, 0, 28, 32, 4, c.call("wall_base"))
	_r(ci, p, 0, 28, 32, 1, c.call("wall_base").lightened(0.25))
	_r(ci, p, 0, 31, 32, 1, INK)


## A glass partition: a wide pane seen from the front or a narrow one seen from the side.
static func _glass(ci: CanvasItem, p: Vector2, mask: int, c: Callable) -> void:
	var glass: Color = c.call("glass")
	var frame: Color = c.call("glass_frame")
	var edge: Color = c.call("glass_edge")
	var shine: Color = c.call("glass_shine")
	var across := mask & (LEFT | RIGHT) != 0 or mask & (UP | DOWN) == 0
	if mask & (UP | DOWN) != 0:  # the part that runs away from the camera
		var top := -8.0
		var bottom := 32.0 if mask & DOWN else 28.0
		if across and not (mask & DOWN):
			bottom = -2.0
		if bottom > top:
			_r(ci, p, 12, top, 8, bottom - top, Color(glass, minf(1.0, glass.a * 1.5)))
			_r(ci, p, 12, top, 1, bottom - top, frame)
			_r(ci, p, 19, top, 1, bottom - top, frame)
			_r(ci, p, 14, top, 1, bottom - top, shine)
			_r(ci, p, 12, bottom - 1, 8, 1, frame)
			if not (mask & UP):
				_r(ci, p, 12, top, 8, 2, edge)
	if not across:
		return
	var from := 0.0 if mask & LEFT else 12.0
	var to := 32.0 if mask & RIGHT else 20.0
	if mask & (LEFT | RIGHT) == 0:
		from = 0.0
		to = 32.0
	var w := to - from
	_r(ci, p, from, -8, w, 38, glass)
	_r(ci, p, from, -8, w, 2, edge)
	_r(ci, p, from, 28, w, 4, frame)
	_r(ci, p, from, 28, w, 1, edge)
	_r(ci, p, from, 12, w, 5, Color(edge, 0.22))  # a frosted band
	_r(ci, p, from, 18, w, 1, Color(edge, 0.3))
	if not (mask & LEFT):
		_r(ci, p, from, -8, 2, 38, frame)
	if not (mask & RIGHT):
		_r(ci, p, to - 2, -8, 2, 38, frame)
	_r(ci, p, from, -8, 1, 38, frame)
	if w >= 30:
		for i in 7:
			_r(ci, p, 5 + i, 16 - i * 3, 2, 3, shine)
			_r(ci, p, 13 + i, 18 - i * 3, 1, 3, shine)


## The edge of the roof: a low stone ledge and a railing on the side that faces the roof.
static func _parapet(ci: CanvasItem, p: Vector2, mask: int, c: Callable) -> void:
	var stone: Color = c.call("metal_dark")
	var rail: Color = c.call("gold")
	if mask & DOWN:
		_r(ci, p, 0, 24, 32, 8, INK)
		_r(ci, p, 0, 25, 32, 6, stone)
		_r(ci, p, 0, 25, 32, 2, stone.lightened(0.3))
		_r(ci, p, 0, 17, 32, 2, rail)
		for x in [3, 19]:
			_r(ci, p, x, 17, 2, 8, rail.darkened(0.2))
	if mask & UP:
		_r(ci, p, 0, 0, 32, 7, INK)
		_r(ci, p, 0, 1, 32, 5, stone)
		_r(ci, p, 0, 1, 32, 2, stone.lightened(0.3))
	for side in [[LEFT, 0.0, 9.0], [RIGHT, 24.0, 21.0]]:
		if not (mask & side[0]):
			continue
		var x: float = side[1]
		_r(ci, p, x, 0, 8, 32, INK)
		_r(ci, p, x + 1, 0, 6, 32, stone)
		_r(ci, p, x + 1, 0, 2, 32, stone.lightened(0.25))
		_r(ci, p, side[2], 0, 2, 32, rail)
		for y in [4, 20]:
			_r(ci, p, minf(side[2], x + 1), y, 9, 2, rail.darkened(0.25))


## The desk of an employee; the style follows the floor.
static func _desk(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable) -> void:
	_foot(ci, p)
	var wood: Color = c.call("desk_wood")
	var shade: Color = c.call("desk_shade")
	var case_colour: Color = c.call("monitor")
	if level == 1:  # cubicle panels of the open space
		var panel: Color = c.call("partition")
		for x in [-2, 31]:
			_box(ci, p, x, -8, 3, 33, panel)
			_r(ci, p, x, -8, 3, 3, c.call("partition_trim"))
	_box(ci, p, 1, 3, 30, 13, wood)
	_box(ci, p, 1, 17, 30, 11, shade)
	_r(ci, p, 3, 20, 26, 1, shade.darkened(0.3))
	_r(ci, p, 13, 23, 6, 2, c.call("gold") if level >= 3 else shade.lightened(0.2))
	if level == 2:  # a glass top
		_r(ci, p, 1, 14, 30, 2, c.call("glass_edge"))
		_r(ci, p, 3, 5, 5, 1, c.call("shine"))
	elif level >= 3:  # gilded corners
		for x in [2, 28]:
			_r(ci, p, x, 18, 2, 9, c.call("gold"))
	elif level == 0:  # a scratched old top
		_r(ci, p, 4 + variant % 5, 13, 8, 1, wood.darkened(0.18))
	_r(ci, p, 2, 29, 3, 3, shade.darkened(0.45))
	_r(ci, p, 27, 29, 3, 3, shade.darkened(0.45))
	# the monitor stands between the employee (above) and the camera: we see its back
	_box(ci, p, 9, -9, 14, 15, case_colour.darkened(0.12))
	for row in 3:
		_r(ci, p, 12, -4 + row * 3, 8, 1, case_colour.darkened(0.45))
	_r(ci, p, 20, 3, 1, 1, c.call("screen_text"))
	_r(ci, p, 14, 7, 4, 4, case_colour.darkened(0.4))
	_r(ci, p, 11, 11, 10, 2, case_colour.darkened(0.3))
	# personal things on both corners: no two desks of a floor carry the same pair
	_desk_item(ci, p, level, variant % 6, 2, c)
	_desk_item(ci, p, level, 6 + (variant + variant / 6) % 6, 25, c)
	if Effects.on("office_detail") and variant % 3 == 1:  # a cable hanging down the front
		for i in 10:
			_r(ci, p, 22 + (i / 3) % 2, 18 + i, 1, 1, INK)
	if variant % 4 == 2:  # a sticky note on the monitor
		_r(ci, p, 19, -9, 4, 4, c.call("note_a" if variant % 8 == 2 else "note_b"))


## One small thing on a desk; x is the left edge of its place.
static func _desk_item(ci: CanvasItem, p: Vector2, level: int, item: int, x: float, c: Callable) -> void:
	var paper: Color = c.call("paper")
	var ink: Color = c.call("paper_ink")
	match item:
		0:  # a sheet in work
			_box(ci, p, x + 1, 6, 4, 6, paper)
			_r(ci, p, x + 2, 8, 2, 1, ink)
			_r(ci, p, x + 2, 10, 2, 1, ink)
		1:  # a pile of folders
			for i in 3:
				_box(ci, p, x + i % 2, 9 - i * 3, 6, 2, c.call("folder_%d" % (1 + i)))
		2:  # a photo of somebody dear
			_box(ci, p, x, 3, 6, 8, c.call("gold") if level >= 3 else c.call("desk_shade"))
			_r(ci, p, x + 1, 4, 4, 6, c.call("sky"))
			_r(ci, p, x + 2, 5, 2, 2, c.call("food_b"))
			_r(ci, p, x + 1, 8, 4, 2, c.call("mug"))
		3:  # a cactus
			_box(ci, p, x + 1, 8, 4, 4, c.call("pot"))
			_box(ci, p, x + 2, 2, 2, 6, c.call("leaf_light"))
			_r(ci, p, x, 4, 2, 2, c.call("leaf"))
			_r(ci, p, x + 2, 1, 2, 1, c.call("tray_red"))
		4:  # a calculator
			_box(ci, p, x, 6, 6, 7, c.call("keyboard"))
			_r(ci, p, x + 1, 7, 4, 2, c.call("screen"))
			for row in 2:
				for column in 3:
					_r(ci, p, x + 1 + column * 2, 10 + row * 2, 1, 1, INK)
		5:  # a pile of paper that grows
			for i in 4:
				_box(ci, p, x + (i * 2) % 3, 9 - i * 2, 5, 2, paper)
		6:  # a mug
			_box(ci, p, x, 7, 4, 5, c.call("mug"))
			_r(ci, p, x + 4, 8, 1, 3, c.call("mug"))
			_r(ci, p, x + 1, 3, 1, 2, c.call("shine"))
		7:  # a lamp: the green banker's one upstairs
			_r(ci, p, x + 2, 4, 1, 8, c.call("gold") if level >= 3 else c.call("metal_dark"))
			_box(ci, p, x - 1, 1, 6, 3, c.call("leaf_light") if level >= 3 else c.call("lamp_shade"))
			_r(ci, p, x, 4, 4, 1, c.call("lamp_glow"))
			_r(ci, p, x, 11, 5, 2, c.call("metal_dark"))
		8:  # a pencil cup
			_box(ci, p, x + 1, 7, 4, 5, c.call("tray_blue"))
			_r(ci, p, x + 1, 3, 1, 4, c.call("tray_yellow"))
			_r(ci, p, x + 3, 2, 1, 5, c.call("tray_red"))
			_r(ci, p, x + 4, 4, 1, 3, paper)
		9:  # lunch brought from home
			_box(ci, p, x, 8, 6, 4, c.call("food_b"))
			_r(ci, p, x, 9, 6, 1, c.call("leaf_light"))
			_box(ci, p, x + 2, 3, 3, 4, c.call("water"))
		10:  # a telephone
			_box(ci, p, x, 7, 6, 5, c.call("boss_item"))
			_box(ci, p, x - 1, 4, 8, 2, c.call("boss_item"))
			_r(ci, p, x + 2, 8, 2, 2, paper)
		_:  # a pot plant, a small cup of gold upstairs
			if level >= 3:
				_box(ci, p, x + 1, 3, 4, 4, c.call("gold"))
				_r(ci, p, x + 2, 7, 2, 3, c.call("gold"))
				_box(ci, p, x, 10, 6, 2, c.call("desk_shade"))
			else:
				_box(ci, p, x + 1, 8, 4, 4, c.call("pot"))
				_r(ci, p, x + 1, 3, 4, 4, c.call("leaf_light"))
				_r(ci, p, x + 2, 1, 2, 3, c.call("leaf"))


## Meeting tables join into one long table; seated people hide behind it from the knees down.
static func _meeting_table(ci: CanvasItem, p: Vector2, level: int, variant: int, mask: int, c: Callable) -> void:
	_foot(ci, p, 0, 32)
	var top: Color = c.call("meeting_top")
	var side: Color = c.call("meeting_edge")
	if level == 2:  # a pale glass top on steel
		top = c.call("glass_edge").darkened(0.14)
		side = c.call("metal_dark")
	elif level >= 4:  # black stone in a golden rim
		top = c.call("boss_item").lightened(0.12)
		side = c.call("gold").darkened(0.2)
	var from := 0.0 if mask & LEFT else 2.0
	var to := 32.0 if mask & RIGHT else 30.0
	var w := to - from
	if not (mask & LEFT):
		_r(ci, p, from + 3, 25, 4, 7, INK)
	if not (mask & RIGHT):
		_r(ci, p, to - 7, 25, 4, 7, INK)
	_r(ci, p, from, -5, w, 32, side)
	_r(ci, p, from, -4, w, 24, top)
	_r(ci, p, from, -4, w, 2, top.lightened(0.24))
	_r(ci, p, from, 20, w, 2, side.lightened(0.18))
	if level >= 2:  # a polished reflection
		_r(ci, p, 4 + variant % 3 * 5, 0, 7, 1, top.lightened(0.14))
		_r(ci, p, 8 + variant % 3 * 5, 15, 9, 1, top.lightened(0.1))
	_r(ci, p, from, -6, w, 1, INK)
	_r(ci, p, from, 27, w, 1, INK)
	if not (mask & LEFT):
		_r(ci, p, from - 1, -5, 1, 32, INK)
		_r(ci, p, from, -4, 1, 30, top.lightened(0.18))
	if not (mask & RIGHT):
		_r(ci, p, to, -5, 1, 32, INK)
		_r(ci, p, to - 1, -4, 1, 30, side.darkened(0.2))
	if level == 3:  # a green leather inlay
		_r(ci, p, from + (0 if mask & LEFT else 4), 2, w - (0 if mask & LEFT else 4) - (0 if mask & RIGHT else 4), 15,
			c.call("leaf").darkened(0.3))
	match variant % 3:
		0:
			_box(ci, p, 8, 7, 12, 9, c.call("meeting_paper"))
			_r(ci, p, 10, 9, 7, 1, c.call("paper_ink"))
			_r(ci, p, 10, 12, 6, 1, c.call("paper_ink"))
			_r(ci, p, 22, 9, 1, 7, c.call("mug"))
		1:
			_box(ci, p, 12, 8, 6, 6, c.call("mug"))
			_r(ci, p, 13, 8, 4, 1, c.call("machine_dark"))
			_r(ci, p, 18, 9, 2, 3, c.call("mug"))
		_:
			_box(ci, p, 9, 7, 14, 8, c.call("monitor"))
			_r(ci, p, 11, 8, 10, 5, c.call("screen"))
			_r(ci, p, 12, 9, 6, 1, c.call("screen_text"))


## The huge wooden desk: joins into one piece and reaches over its cells at both ends.
static func _boss_desk(ci: CanvasItem, p: Vector2, variant: int, mask: int, c: Callable) -> void:
	var wood: Color = c.call("boss_wood")
	var light: Color = c.call("boss_light")
	var shade: Color = c.call("boss_shade")
	var gold: Color = c.call("gold")
	var from := 0.0 if mask & LEFT else -5.0
	var to := 32.0 if mask & RIGHT else 37.0
	var w := to - from
	_foot(ci, p, from, w)
	# front panels, then the thick top over them
	_r(ci, p, from + (0 if mask & LEFT else 2), 15, w - (0 if mask & LEFT else 2) - (0 if mask & RIGHT else 2), 17, shade)
	_r(ci, p, 3, 19, 26, 11, wood.darkened(0.1))
	_r(ci, p, 3, 19, 26, 1, light)
	_r(ci, p, 6, 22, 20, 5, shade.lightened(0.08))
	_r(ci, p, 6, 26, 20, 1, light.darkened(0.15))
	_r(ci, p, 13, 23, 6, 2, gold)
	_r(ci, p, from, -3, w, 18, wood)
	_r(ci, p, from, -3, w, 2, light)
	_r(ci, p, from, 13, w, 3, light.darkened(0.12))
	_r(ci, p, from, 12, w, 1, gold.darkened(0.15))
	_r(ci, p, from, -4, w, 1, INK)
	_r(ci, p, from, 16, w, 1, INK)
	_r(ci, p, from, 31, w, 1, INK)
	for i in 3:  # grain of the wood
		_r(ci, p, 2 + i * 11, 3 + (i * 3 + variant) % 6, 7, 1, light.lerp(wood, 0.5))
	for end in [[LEFT, from], [RIGHT, to - 1]]:
		if not (mask & end[0]):
			_r(ci, p, end[1], -4, 1, 21, INK)
			_r(ci, p, end[1] + (2 if end[0] == LEFT else -2), 16, 1, 15, INK)
	if not (mask & LEFT):  # the lamp and a pile of papers
		_r(ci, p, 3, -4, 2, 9, gold)
		_box(ci, p, -2, -10, 12, 5, c.call("leaf"))
		_r(ci, p, 0, -5, 8, 1, c.call("lamp_glow"))
		_r(ci, p, 0, 4, 8, 3, gold)
		_box(ci, p, 16, 1, 10, 7, c.call("paper"))
		_r(ci, p, 18, 3, 6, 1, c.call("paper_ink"))
		_r(ci, p, 18, 5, 4, 1, c.call("paper_ink"))
	elif not (mask & RIGHT):  # the black telephone and a glass
		_box(ci, p, 12, 1, 14, 7, c.call("boss_item"))
		_box(ci, p, 11, -3, 16, 3, c.call("boss_item"))
		_r(ci, p, 17, 3, 4, 3, c.call("paper"))
		_box(ci, p, 3, 2, 4, 6, c.call("water"))
		_r(ci, p, 3, 5, 4, 3, c.call("food_b"))
	else:  # black shades and the name plate
		_r(ci, p, 8, 0, 7, 4, c.call("boss_item"))
		_r(ci, p, 17, 0, 7, 4, c.call("boss_item"))
		_r(ci, p, 6, 0, 20, 1, c.call("boss_item"))
		_r(ci, p, 9, 1, 2, 1, c.call("shine"))
		_r(ci, p, 18, 1, 2, 1, c.call("shine"))
		_box(ci, p, 9, 7, 14, 4, gold)
		_r(ci, p, 11, 9, 10, 1, shade)


## The big red leather chair: tufted back, brass studs, rolled arms.
static func _red_chair(ci: CanvasItem, p: Vector2, c: Callable) -> void:
	_foot(ci, p, 0, 32)
	var chair: Color = c.call("chair")
	var light: Color = c.call("chair_light")
	var dark: Color = c.call("chair_dark")
	var gold: Color = c.call("gold")
	_box(ci, p, 8, -22, 16, 6, chair)
	_box(ci, p, 3, -17, 26, 36, chair)
	_r(ci, p, 4, -18, 24, 2, chair)
	_r(ci, p, 6, -14, 20, 28, light)
	_r(ci, p, 9, -20, 14, 3, light)
	_r(ci, p, 10, -19, 6, 1, light.lightened(0.35))
	for row in 4:
		for column in 4 - row % 2:
			var at := Vector2(8 + column * 5 + (row % 2) * 3, -11 + row * 6)
			_r(ci, p, at.x, at.y, 2, 2, dark)
			_r(ci, p, at.x, at.y - 1, 1, 1, light.lightened(0.4))
	for stud in 8:
		_r(ci, p, 4, -13 + stud * 4, 1, 1, gold)
		_r(ci, p, 27, -13 + stud * 4, 1, 1, gold)
	_box(ci, p, 7, 15, 18, 11, c.call("chair_seat"))
	for x in [-2, 25]:
		_box(ci, p, x, 8, 9, 20, dark)
		_box(ci, p, x, 7, 9, 5, light)
		_r(ci, p, x + 3, 15, 2, 2, gold)
		_r(ci, p, x + 3, 21, 2, 2, gold)
		_r(ci, p, x + 2, 29, 4, 3, INK)


static func _shelf(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable) -> void:
	_foot(ci, p, 0, 32)
	var shelf: Color = c.call("shelf")
	_box(ci, p, 0, -12, 32, 43, shelf)
	for row in 3:
		var y := -9 + row * 13
		_r(ci, p, 2, y, 28, 11, shelf.darkened(0.35))
		var x := 3
		var i := 0
		if level == 0 and (variant + row) % 3 != 0:  # cardboard archive boxes with labels
			var box: Color = c.call("box")
			for column in 2:
				var at: int = 3 + column * 13 + (variant + row + column) % 2
				var h: int = 7 + (variant + row * 2 + column) % 3
				if (variant * 3 + row + column) % 7 == 0:
					_r(ci, p, at, y + 9, 10, 2, c.call("paper"))
					continue
				_r(ci, p, at, y + 11 - h, 11, h, box)
				_r(ci, p, at, y + 11 - h, 11, 2, c.call("box_tape"))
				_r(ci, p, at + 3, y + 15 - h, 5, 3, c.call("paper"))
				_r(ci, p, at + 4, y + 16 - h, 3, 1, c.call("paper_ink"))
		else:
			while x < 27:
				var w := 3 + (variant + row * 2 + i) % 2
				var h := 8 + (variant + i * 3 + row) % 3
				if (variant + row + i * 5) % 7 != 0:
					var folder: Color = c.call("folder_%d" % (1 + (i + row + variant) % 4))
					_r(ci, p, x, y + 11 - h, w, h, folder)
					_r(ci, p, x, y + 11 - h, 1, h, folder.lightened(0.3))
					_r(ci, p, x + 1, y + 13 - h, w - 2, 2, c.call("paper"))
				x += w + 1
				i += 1
		_r(ci, p, 1, y + 11, 30, 2, shelf.lightened(0.18))
	if level == 0 and variant % 4 == 1:  # something stored on top
		_box(ci, p, 8, -18, 14, 5, c.call("box"))
		_r(ci, p, 14, -18, 3, 5, c.call("box_tape"))


# ---------------------------------------------------------------- decorations

## Flat things that never block the way: on wall faces (drawn over a wall cell), on the floor
## and on the roof edge. Placed by data/floors/decor_<n>.txt.
static func _decor(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int, c: Callable) -> void:
	var paper: Color = c.call("paper")
	var ink: Color = c.call("paper_ink")
	var metal: Color = c.call("metal")
	var dark: Color = c.call("metal_dark")
	var gold: Color = c.call("gold")
	match tile:
		# ------------------------------------------------------------ on the walls
		"decor_pipe":  # a riser with a red valve
			_r(ci, p, 12, 6, 8, 24, INK)
			_r(ci, p, 13, 6, 6, 24, metal)
			_r(ci, p, 14, 6, 2, 24, metal.lightened(0.35))
			for y in [8, 25]:
				_box(ci, p, 12, y, 8, 3, dark)
			_ring(ci, p, 16, 18, 7, 6, 2, c.call("tray_red"))
			_r(ci, p, 15, 17, 3, 3, c.call("tray_red"))
		"decor_fusebox":
			_box(ci, p, 7, 10, 18, 17, metal)
			_r(ci, p, 15, 11, 1, 15, dark)
			_r(ci, p, 17, 17, 2, 3, INK)
			_box(ci, p, 9, 13, 5, 5, c.call("tray_yellow"))
			_r(ci, p, 11, 14, 1, 3, INK)
			_r(ci, p, 10, 5, 1, 5, INK)
			_r(ci, p, 21, 5, 1, 5, INK)
		"decor_vent":
			_box(ci, p, 6, 13, 20, 12, metal)
			for row in 4:
				_r(ci, p, 8, 15 + row * 3, 16, 1, INK)
		"decor_cobweb":
			var web := Color(c.call("shine"), 0.65)
			for i in 14:
				_r(ci, p, i, 8 + i, 1, 1, web)
				_r(ci, p, i, 8 + (i * i) / 16, 1, 1, web)
				_r(ci, p, (i * i) / 16, 8 + i, 1, 1, web)
			for ring in [5, 9]:
				for i in ring:
					_r(ci, p, i, 8 + ring - i, 1, 1, web)
		"decor_extinguisher":
			_box(ci, p, 13, 15, 7, 13, c.call("tray_red"))
			_r(ci, p, 14, 16, 2, 10, c.call("shine"))
			_r(ci, p, 15, 12, 3, 3, INK)
			_r(ci, p, 18, 13, 4, 2, INK)
			_r(ci, p, 14, 20, 5, 3, paper)
		"decor_poster":
			var a: Color = c.call("poster_a")
			var b: Color = c.call("poster_b")
			_box(ci, p, 8, 9, 16, 19, paper)
			if variant % 2 == 0:  # a mountain and a sun
				_r(ci, p, 10, 11, 12, 11, b)
				_oval(ci, p, 19, 14, 2, 2, a)
				for i in 6:
					_r(ci, p, 15 - i, 16 + i, i * 2 + 1, 1, dark)
			else:  # a rising arrow
				_r(ci, p, 10, 11, 12, 11, a)
				for i in 5:
					_r(ci, p, 11 + i * 2, 19 - i * 2 + (i % 2), 3, 2, dark)
				_r(ci, p, 18, 11, 4, 2, dark)
				_r(ci, p, 20, 11, 2, 4, dark)
			_r(ci, p, 11, 24, 10, 1, ink)
		"decor_chart":  # a whiteboard with a growth chart
			_box(ci, p, 2, 8, 28, 19, paper)
			_r(ci, p, 5, 11, 1, 13, ink)
			_r(ci, p, 5, 23, 22, 1, ink)
			for i in 4:
				var h := 3 + i * 2 + (i + variant) % 3
				_r(ci, p, 8 + i * 5, 23 - h, 3, h, c.call("tray_blue" if i % 2 else "poster_b"))
			for i in 8:
				_r(ci, p, 7 + i * 2, 18 - i + (i % 3), 2, 1, c.call("tray_red"))
			_r(ci, p, 9, 27, 14, 2, metal)
		"decor_screen":  # a wall television
			_box(ci, p, 2, 8, 28, 18, c.call("boss_item"))
			_r(ci, p, 4, 10, 24, 14, c.call("screen"))
			for i in 6:
				var h := 2 + (i * 5 + variant) % 8
				_r(ci, p, 5 + i * 4, 22 - h, 2, h, c.call("screen_text"))
			_r(ci, p, 5, 11, 9, 1, c.call("my_screen_text"))
			_r(ci, p, 24, 25, 2, 1, c.call("tray_red"))
		"decor_painting":
			_box(ci, p, 4, 8, 24, 18, gold)
			_r(ci, p, 7, 11, 18, 12, c.call("sky_low"))
			if variant % 2 == 0:  # an abstract canvas
				_r(ci, p, 9, 13, 6, 8, c.call("poster_a"))
				_r(ci, p, 17, 11, 5, 6, c.call("poster_b"))
				_oval(ci, p, 19, 19, 3, 3, c.call("note_a"))
			else:  # mountains at dusk
				_oval(ci, p, 20, 15, 2, 2, c.call("window_warm"))
				for row in 6:
					_r(ci, p, 12 - row, 17 + row, row * 2 + 1, 1, c.call("skyline_near"))
				for row in 4:
					_r(ci, p, 20 - row, 19 + row, row * 2 + 1, 1, c.call("skyline_far"))
				_r(ci, p, 7, 22, 18, 1, c.call("skyline_far"))
		"decor_sconce":  # a wall lamp with a fan of light under it
			var glow: Color = c.call("lamp_glow")
			for row in 4:
				_r(ci, p, 12 - row * 2, 19 + row * 3, 8 + row * 4, 3, Color(glow, 0.34 - row * 0.07))
			_r(ci, p, 14, 8, 4, 3, gold)
			_r(ci, p, 11, 10, 10, 1, INK)
			_r(ci, p, 11, 11, 10, 2, c.call("lamp_shade"))
			_r(ci, p, 9, 13, 14, 5, INK)
			_r(ci, p, 10, 13, 12, 4, c.call("lamp_shade"))
			_r(ci, p, 10, 17, 12, 1, glow)
			_r(ci, p, 15, 18, 2, 2, gold)
		"decor_calendar":
			_box(ci, p, 9, 10, 14, 16, paper)
			_r(ci, p, 9, 10, 14, 4, c.call("tray_red"))
			for row in 3:
				for column in 4:
					_r(ci, p, 11 + column * 3, 16 + row * 3, 2, 1, ink)
			_r(ci, p, 14, 19, 2, 2, c.call("tray_red"))
		"decor_portrait":  # the portrait over the office: the man in black shades
			_box(ci, p, 6, 5, 20, 22, gold)
			_r(ci, p, 8, 7, 16, 18, c.call("chair_dark"))
			_r(ci, p, 11, 18, 10, 7, c.call("boss_item"))
			_r(ci, p, 15, 18, 2, 7, c.call("tray_red"))
			_r(ci, p, 12, 10, 8, 8, c.call("box_tape"))
			_r(ci, p, 11, 8, 10, 3, c.call("boss_shade"))
			_r(ci, p, 12, 12, 8, 2, c.call("boss_item"))
			_r(ci, p, 14, 16, 4, 1, c.call("chair_dark"))
		"decor_exit":
			_box(ci, p, 7, 9, 18, 9, c.call("leaf"))
			_r(ci, p, 10, 11, 3, 5, paper)
			_r(ci, p, 15, 13, 7, 1, paper)
			_r(ci, p, 19, 11, 1, 5, paper)
			_r(ci, p, 20, 12, 1, 3, paper)
		# ------------------------------------------------------------ on the floor
		"decor_stain":  # an irregular damp blotch
			var stain: Color = c.call("stain")
			for row in 11:
				var left := 7 + (row * 5 + variant * 3) % 7 - mini(row, 10 - row)
				var width := 8 + mini(row, 10 - row) * 3 + (row * 3 + variant) % 5
				_r(ci, p, left, 10 + row, width, 1, stain)
			for drop in [Vector2(3, 8), Vector2(26, 23), Vector2(23, 6)]:
				_r(ci, p, drop.x + variant % 3, drop.y, 2, 2, stain)
		"decor_crack":
			var crack: Color = c.call("metal_dark")
			for step in 12:
				_r(ci, p, 3 + step * 2, 9 + step + (step / 3 + variant) % 3, 2, 1, crack)
			for step in 5:
				_r(ci, p, 13 - step, 17 + step * 2, 1, 2, crack)
		"decor_drain":
			_oval(ci, p, 16, 16, 9, 7, dark)
			_oval(ci, p, 16, 16, 7, 5, metal)
			for i in 4:
				_r(ci, p, 11 + i * 3, 13, 1, 7, INK)
		"decor_papers":  # sheets that nobody picked up
			var spots := [Vector2(3, 6), Vector2(18, 3), Vector2(10, 19)]
			for i in spots.size():
				var at: Vector2 = spots[i] + Vector2((variant * (i + 3)) % 5, (variant + i * 5) % 6)
				_r(ci, p, at.x + 1, at.y + 1, 8, 7, c.call("stain"))
				_r(ci, p, at.x, at.y, 8, 7, paper)
				_r(ci, p, at.x + 1, at.y + 2, 5, 1, ink)
				_r(ci, p, at.x + 1, at.y + 4, 4, 1, ink)
		"decor_stripe":  # a painted line that nobody follows
			var mark: Color = c.call("mark")
			for x in 4:
				_r(ci, p, x * 8, 13, 5, 3, mark)
			_r(ci, p, (variant * 5) % 24, 14, 3, 2, c.call("stain"))
		"decor_puddle":
			var water: Color = c.call("puddle")
			_oval(ci, p, 15, 18, 12, 6, water)
			_oval(ci, p, 22, 14, 6, 3, water)
			_r(ci, p, 8, 16, 8, 1, c.call("shine"))
			if level >= 4:  # neon in the water
				_r(ci, p, 10, 20, 11, 1, Color(c.call("window_neon"), 0.6))
				_r(ci, p, 15, 22, 7, 1, Color(c.call("window_warm"), 0.6))
		"decor_mat":
			_r(ci, p, 3, 7, 26, 18, c.call("metal_dark"))
			_r(ci, p, 5, 9, 22, 14, c.call("carpet"))
			for x in 5:
				_r(ci, p, 7 + x * 4, 11, 2, 10, c.call("carpet_spot"))
		"decor_cables":
			var cable: Color = c.call("boss_item")
			for x in 32:
				_r(ci, p, x, 18 + roundf(sin(x * 0.2 + variant) * 3.0), 1, 2, Color(cable, 0.75))
				_r(ci, p, x, 22 + roundf(sin(x * 0.17 + variant + 2.0) * 2.0), 1, 1, Color(dark, 0.75))
		"decor_hatch":
			_box(ci, p, 4, 6, 24, 20, dark)
			_r(ci, p, 7, 9, 18, 14, metal.darkened(0.25))
			for i in 3:
				_r(ci, p, 8, 11 + i * 4, 16, 1, INK)
			for at in [Vector2(5, 7), Vector2(25, 7), Vector2(5, 23), Vector2(25, 23)]:
				_r(ci, p, at.x, at.y, 2, 2, c.call("tray_yellow"))
		"decor_skylight":  # light from the office below
			_box(ci, p, 2, 5, 60, 22, dark)
			_r(ci, p, 4, 7, 56, 18, c.call("window_warm").darkened(0.15))
			_r(ci, p, 6, 9, 52, 14, c.call("window_warm"))
			for x in 4:
				_r(ci, p, 17 + x * 13, 7, 2, 18, dark)
			_r(ci, p, 4, 15, 56, 2, dark)
			for i in 6:
				_r(ci, p, 8 + i, 13 - i, 2, 2, c.call("shine"))
		"decor_helipad":  # centred between two cells, 128x76
			var mark: Color = c.call("mark")
			_oval(ci, p, 32, 16, 62, 38, Color(c.call("metal_dark"), 0.5))
			_ring(ci, p, 32, 16, 62, 38, 3, mark)
			_ring(ci, p, 32, 16, 50, 30, 2, Color(c.call("window_neon"), 0.8))
			_r(ci, p, 14, 0, 7, 32, mark)
			_r(ci, p, 43, 0, 7, 32, mark)
			_r(ci, p, 21, 13, 22, 6, mark)
			for at in [Vector2(-30, 15), Vector2(92, 15), Vector2(31, -22), Vector2(31, 52)]:
				_r(ci, p, at.x - 1, at.y - 1, 4, 4, INK)
				_r(ci, p, at.x, at.y, 2, 2, c.call("window_warm"))
		"decor_logo":  # the company mark inlaid in the floor, centred between two cells
			var mark: Color = c.call("mark")
			_oval(ci, p, 32, 32, 40, 28, Color(c.call("metal_dark"), 0.55))
			_ring(ci, p, 32, 32, 40, 28, 3, mark)
			for step in 3:  # three rising bars of a tower: the way up
				var x := 17 + step * 11
				var height := 12 + step * 8
				_r(ci, p, x, 46 - height, 8, height, mark)
				_r(ci, p, x + 3, 49 - height, 2, height - 6, c.call("metal_dark"))
			_r(ci, p, 14, 47, 36, 2, mark)
		"decor_rug":  # a grand rug under the desk, centred on the cell, 188x104
			var field: Color = c.call("chair_dark")
			_r(ci, p, -78, -36, 188, 104, c.call("boss_item"))
			_r(ci, p, -76, -34, 184, 100, gold)
			_r(ci, p, -72, -30, 176, 92, field)
			_r(ci, p, -66, -24, 164, 80, gold.darkened(0.2))
			_r(ci, p, -64, -22, 160, 76, field.darkened(0.18))
			_ring(ci, p, 16, 16, 52, 30, 3, gold.darkened(0.2))
			_oval(ci, p, 16, 16, 28, 16, field)
			for i in 15:
				_r(ci, p, -70 + i * 12, -28, 3, 3, gold)
				_r(ci, p, -70 + i * 12, 57, 3, 3, gold)
			for i in 16:  # fringe
				_r(ci, p, -76 + i * 12, 66, 2, 3, c.call("box_tape"))
		# ------------------------------------------------------------ on the roof edge
		"decor_antenna":
			_r(ci, p, 14, -14, 2, 40, dark)
			for i in 4:
				_r(ci, p, 8 + i, -8 + i * 7, 14 - i * 2, 1, metal)
			_r(ci, p, 13, -17, 4, 4, c.call("tray_red"))
			_r(ci, p, 11, -19, 8, 8, Color(c.call("tray_red"), 0.25))
		"decor_tower":  # a water tank on the next roof
			var wood: Color = c.call("box")
			for x in [6, 15, 24]:
				_r(ci, p, x, 16, 2, 10, INK)
			_box(ci, p, 4, -2, 24, 18, wood.darkened(0.25))
			for i in 5:
				_r(ci, p, 7 + i * 5, -1, 1, 16, INK)
			_r(ci, p, 4, 3, 24, 2, dark)
			for i in 6:
				_r(ci, p, 4 + i * 2, -4 - i, 24 - i * 4, 1, dark)
		_:
			_r(ci, p, 0, 0, 32, 32, Color.MAGENTA)
