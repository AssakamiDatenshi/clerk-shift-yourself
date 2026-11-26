extends RefCounted
## Code-drawn placeholders for floors, walls and furniture. Every colour comes from
## data/palettes.json. pos is the top-left corner of the 32x32 cell; tall objects reach
## into the cell above (negative y).

const INK := Color(0.07, 0.05, 0.1, 0.9)


static func _r(ci: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	ci.draw_rect(Rect2(p.x + x, p.y + y, w, h), color)


## A block with a dark outline, a lit top edge and a shaded bottom edge.
static func _box(ci: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	_r(ci, p, x - 1, y - 1, w + 2, h + 2, INK)
	_r(ci, p, x, y, w, h, color)
	_r(ci, p, x, y, w, 2, color.lightened(0.22))
	_r(ci, p, x, y + h - 2, w, 2, color.darkened(0.22))


## Soft contact shadow at the foot of furniture.
static func _foot(ci: CanvasItem, p: Vector2, x: float = 2, w: float = 28) -> void:
	if Effects.on("blob_shadows"):
		ci.draw_texture_rect(Art.shadow_texture(), Rect2(p.x + x - 2, p.y + 25, w + 4, 11), false)


static func draw(ci: CanvasItem, tile: String, p: Vector2, level: int, variant: int) -> void:
	var c := func(key: String) -> Color: return Art.color(level, key)
	match tile:
		# ------------------------------------------------------------ ground
		"floor":
			_floor(ci, p, level, variant, c)
		"carpet":
			var base: Color = c.call("carpet")
			var spot: Color = c.call("carpet_spot")
			_r(ci, p, 0, 0, 32, 32, base)
			for i in 4:
				_r(ci, p, 7 - i * 2 + 8, 8 + i * 2, 2, 2, spot)
				_r(ci, p, 7 + i * 2 + 8, 8 + i * 2, 2, 2, spot)
				_r(ci, p, 7 - i * 2 + 8, 22 - i * 2, 2, 2, spot)
				_r(ci, p, 7 + i * 2 + 8, 22 - i * 2, 2, 2, spot)
			for i in 6:
				_r(ci, p, (variant * 7 + i * 11) % 31, (variant * 5 + i * 13) % 31, 1, 1, base.darkened(0.18))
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
		"trim_top":
			_r(ci, p, 0, -1, 32, 2, c.call("trim"))
			_r(ci, p, 0, 1, 32, 1, Color(0, 0, 0, 0.18))
		"trim_left":
			_r(ci, p, -1, 0, 2, 32, c.call("trim"))
			_r(ci, p, 1, 0, 1, 32, Color(0, 0, 0, 0.18))
		# ------------------------------------------------------------ walls
		"wall":
			_wall(ci, p, level, variant, c)
		"wall_top":
			var top: Color = c.call("wall_top")
			_r(ci, p, 0, 0, 32, 32, top)
			_r(ci, p, 0, 0, 32, 1, top.lightened(0.18))
			_r(ci, p, 0, 31, 32, 1, top.darkened(0.25))
			_r(ci, p, 6 + variant % 3 * 6, 8, 6, 1, top.lightened(0.08))
			_r(ci, p, 14 - variant % 4 * 3, 21, 8, 1, top.darkened(0.12))
		"window":
			_wall(ci, p, level, variant, c)
			_box(ci, p, 3, 4, 26, 19, c.call("trim"))
			_r(ci, p, 5, 6, 22, 15, c.call("sky"))
			_r(ci, p, 5, 14, 22, 7, c.call("sky_low"))
			if level >= 2:  # a city behind the glass
				for i in 4:
					var h := 4 + (variant * 3 + i * 5) % 8
					_r(ci, p, 6 + i * 6, 21 - h, 4, h, c.call("skyline_far"))
					_r(ci, p, 7 + i * 6, 23 - h, 1, 1, c.call("window_warm"))
			_r(ci, p, 15, 6, 2, 15, c.call("trim"))
			_r(ci, p, 5, 6, 22, 1, Color(1, 1, 1, 0.5))
			for row in 3:
				_r(ci, p, 5, 8 + row * 3, 22, 1, Color(1, 1, 1, 0.22))
			_r(ci, p, 2, 23, 28, 2, c.call("trim"))
		"board":
			_wall(ci, p, level, variant, c)
			_box(ci, p, 3, 5, 26, 18, c.call("cork"))
			_box(ci, p, 6, 8, 7, 8, c.call("note_a"))
			_box(ci, p, 16, 7, 9, 6, c.call("note_b"))
			_box(ci, p, 17, 16, 6, 5, c.call("paper"))
			for note in [[9, 8], [20, 7], [20, 16]]:
				_r(ci, p, note[0], note[1], 2, 2, c.call("mug"))
			_r(ci, p, 7, 11, 5, 1, c.call("paper_ink"))
			_r(ci, p, 7, 13, 4, 1, c.call("paper_ink"))
		"clock":
			_wall(ci, p, level, variant, c)
			ci.draw_circle(p + Vector2(16, 13), 10.0, INK)
			ci.draw_circle(p + Vector2(16, 13), 8.5, c.call("clock_face"))
			for i in 4:
				var way := Vector2.from_angle(i * PI / 2.0)
				_r(ci, p, 15.5 + way.x * 6.5, 12.5 + way.y * 6.5, 1, 1, INK)
			_r(ci, p, 15, 7, 2, 7, INK)
			_r(ci, p, 16, 12, 5, 2, INK)
		"door":
			_wall(ci, p, level, variant, c)
			_box(ci, p, 6, 4, 20, 28, c.call("door"))
			_r(ci, p, 9, 8, 14, 9, c.call("door_dark"))
			_r(ci, p, 9, 20, 14, 9, c.call("door_dark"))
			_r(ci, p, 21, 18, 3, 2, c.call("window_warm"))
		"sign":
			_wall(ci, p, level, variant, c)
			_box(ci, p, 5, 8, 22, 12, c.call("sign"))
			_r(ci, p, 8, 11, 12, 2, c.call("door_dark"))
			_r(ci, p, 8, 15, 9, 2, c.call("door_dark"))
			for i in 3:
				_r(ci, p, 21 + i, 12 + i, 1, 6 - i * 2, c.call("mug"))
		"glass":
			_r(ci, p, 0, -8, 32, 38, c.call("glass"))
			_r(ci, p, 0, -8, 32, 2, c.call("glass_edge"))
			_r(ci, p, 0, 28, 32, 4, c.call("glass_frame"))
			_r(ci, p, 0, -8, 1, 38, c.call("glass_frame"))
			_r(ci, p, 31, -8, 1, 38, c.call("glass_frame"))
			for i in 7:
				_r(ci, p, 5 + i, 16 - i * 3, 2, 3, c.call("glass_shine"))
				_r(ci, p, 13 + i, 18 - i * 3, 1, 3, c.call("glass_shine"))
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
		# ------------------------------------------------------------ desks and tables
		"desk":
			_foot(ci, p)
			var wood: Color = c.call("desk_wood")
			var shade: Color = c.call("desk_shade")
			var case_colour: Color = c.call("monitor")
			_box(ci, p, 1, 3, 30, 13, wood)
			_box(ci, p, 1, 17, 30, 11, shade)
			_r(ci, p, 3, 20, 26, 1, shade.darkened(0.3))
			_r(ci, p, 13, 23, 6, 2, shade.lightened(0.2))
			_r(ci, p, 2, 29, 3, 3, shade.darkened(0.45))
			_r(ci, p, 27, 29, 3, 3, shade.darkened(0.45))
			# the monitor stands between the employee (above) and the camera: we see its back
			_box(ci, p, 9, -9, 14, 15, case_colour.darkened(0.12))
			for row in 3:
				_r(ci, p, 12, -4 + row * 3, 8, 1, case_colour.darkened(0.45))
			_r(ci, p, 20, 3, 1, 1, c.call("screen_text"))
			_r(ci, p, 14, 7, 4, 4, case_colour.darkened(0.4))
			_r(ci, p, 11, 11, 10, 2, case_colour.darkened(0.3))
			match variant % 4:
				0:
					_box(ci, p, 3, 6, 4, 6, c.call("paper"))
					_r(ci, p, 4, 8, 2, 1, c.call("paper_ink"))
				1:
					_box(ci, p, 25, 7, 4, 5, c.call("mug"))
					_r(ci, p, 29, 8, 1, 3, c.call("mug"))
				2:
					_box(ci, p, 25, 4, 4, 3, c.call("paper"))
					_box(ci, p, 24, 8, 5, 3, c.call("folder_1"))
				_:
					_box(ci, p, 3, 8, 4, 4, c.call("pot"))
					_r(ci, p, 3, 3, 4, 4, c.call("leaf_light"))
					_r(ci, p, 4, 1, 2, 3, c.call("leaf"))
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
		"office_chair":
			_box(ci, p, 7, 9, 18, 17, c.call("elevator_frame"))
			_r(ci, p, 10, 12, 12, 1, c.call("elevator_frame").lightened(0.35))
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
			_foot(ci, p, 0, 32)
			_r(ci, p, 0, 5, 32, 22, c.call("meeting_edge"))
			_r(ci, p, 0, 6, 32, 17, c.call("meeting_top"))
			_r(ci, p, 0, 7, 32, 2, c.call("meeting_top").lightened(0.2))
			_r(ci, p, 0, 5, 32, 1, INK)
			_r(ci, p, 0, 27, 32, 1, INK)
			match variant % 3:
				0:
					_box(ci, p, 7, 11, 10, 8, c.call("meeting_paper"))
					_r(ci, p, 9, 13, 6, 1, c.call("paper_ink"))
					_r(ci, p, 9, 16, 5, 1, c.call("paper_ink"))
				1:
					_box(ci, p, 12, 11, 6, 6, c.call("mug"))
					_r(ci, p, 13, 11, 4, 1, c.call("machine_dark"))
				_:
					_box(ci, p, 9, 12, 14, 7, c.call("monitor"))
					_r(ci, p, 11, 13, 10, 4, c.call("screen"))
		"boss_desk":
			_foot(ci, p, 0, 32)
			var wood: Color = c.call("boss_wood")
			_r(ci, p, 0, 4, 32, 15, wood)
			_r(ci, p, 0, 4, 32, 2, c.call("boss_light"))
			_r(ci, p, 0, 19, 32, 13, c.call("boss_shade"))
			_r(ci, p, 3, 22, 26, 7, wood.darkened(0.12))
			_r(ci, p, 14, 24, 4, 2, c.call("window_warm"))
			_r(ci, p, 0, 3, 32, 1, INK)
			for i in 3:
				_r(ci, p, 2 + i * 11, 9 + (i + variant) % 3, 7, 1, c.call("boss_light").lerp(wood, 0.5))
			match variant % 3:
				0:
					_box(ci, p, 11, -3, 4, 8, c.call("window_warm"))
					_box(ci, p, 7, -6, 12, 5, c.call("lamp_shade"))
					_box(ci, p, 21, 9, 6, 6, c.call("paper"))
				1:
					_box(ci, p, 6, 8, 20, 7, c.call("boss_item"))
					_r(ci, p, 14, 10, 4, 2, c.call("window_warm"))
				_:
					_box(ci, p, 8, 7, 9, 7, c.call("paper"))
					_box(ci, p, 20, 5, 6, 8, c.call("boss_item"))
		# ------------------------------------------------------------ furniture
		"shelf":
			_foot(ci, p, 0, 32)
			_box(ci, p, 0, -12, 32, 43, c.call("shelf"))
			for row in 3:
				var y := -9 + row * 13
				_r(ci, p, 2, y, 28, 11, c.call("shelf").darkened(0.35))
				var x := 3
				var i := 0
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
				_r(ci, p, 1, y + 11, 30, 2, c.call("shelf").lightened(0.18))
		"cabinet":
			_foot(ci, p, 3, 26)
			_box(ci, p, 4, -6, 24, 36, c.call("cabinet"))
			for row in 3:
				_r(ci, p, 6, -3 + row * 11, 20, 9, c.call("cabinet_dark"))
				_r(ci, p, 7, -2 + row * 11, 18, 7, c.call("cabinet"))
				_r(ci, p, 13, 0 + row * 11, 6, 2, c.call("paper"))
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
			_r(ci, p, 12, -8, 2, 12, Color(1, 1, 1, 0.55))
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
			_r(ci, p, 11, -1, 10, 2, Color(1, 0.95, 0.7, 0.9))
		"plant":
			_foot(ci, p, 6, 20)
			_box(ci, p, 10, 20, 12, 10, c.call("pot"))
			_r(ci, p, 9, 19, 14, 3, c.call("pot").lightened(0.2))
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
			_foot(ci, p, 3, 26)
			_box(ci, p, 5, -14, 22, 32, c.call("chair"))
			_r(ci, p, 8, -11, 16, 24, c.call("chair_light"))
			for row in 3:
				for column in 3:
					_r(ci, p, 10 + column * 5, -7 + row * 7, 2, 2, c.call("chair_dark"))
			_box(ci, p, 1, 9, 7, 18, c.call("chair_dark"))
			_box(ci, p, 24, 9, 7, 18, c.call("chair_dark"))
			_box(ci, p, 8, 17, 16, 10, c.call("chair_seat"))
			_r(ci, p, 3, 10, 2, 8, c.call("chair_light"))
			_r(ci, p, 8, 28, 3, 4, INK)
			_r(ci, p, 21, 28, 3, 4, INK)
		"paper":
			_box(ci, p, 8, 6, 16, 20, c.call("paper"))
			for row in 3:
				_r(ci, p, 10, 10 + row * 4, 12 - row * 2, 1, c.call("paper_ink"))
		_:
			_r(ci, p, 0, 0, 32, 32, Color.MAGENTA)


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


static func _wall(ci: CanvasItem, p: Vector2, level: int, variant: int, c: Callable) -> void:
	var wall: Color = c.call("wall")
	_r(ci, p, 0, 0, 32, 8, c.call("wall_top"))
	_r(ci, p, 0, 7, 32, 1, INK)
	_r(ci, p, 0, 8, 32, 24, wall)
	_r(ci, p, 0, 8, 32, 2, wall.lightened(0.2))
	match level:
		0:  # painted bricks of the basement
			for row in 3:
				_r(ci, p, 0, 13 + row * 5, 32, 1, wall.darkened(0.14))
				for x in 3:
					_r(ci, p, (x * 12 + row * 6 + variant * 2) % 31, 10 + row * 5, 1, 3, wall.darkened(0.14))
		1, 2:  # smooth panels
			_r(ci, p, 15, 10, 1, 18, wall.darkened(0.12))
			_r(ci, p, 16, 10, 1, 18, wall.lightened(0.12))
		_:  # wood panelling and striped wallpaper
			for x in 4:
				_r(ci, p, x * 8 + 2, 10, 3, 12, wall.lightened(0.07))
			_r(ci, p, 0, 22, 32, 1, c.call("trim"))
	_r(ci, p, 0, 28, 32, 4, c.call("wall_base"))
	_r(ci, p, 0, 28, 32, 1, c.call("wall_base").lightened(0.25))
	_r(ci, p, 0, 31, 32, 1, INK)
