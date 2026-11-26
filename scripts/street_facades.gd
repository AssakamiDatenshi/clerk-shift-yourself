extends RefCounted
## Draws the line of houses and the things standing on the pavement, in world pixels.
## PNG overrides (bottom centre on the ground line): street/office, street/<place id>,
## street/alley, street/house_<sign or number>; street props: street/lamp, street/<prop>.

const Map := preload("res://scripts/street_map.gd")

const INK := Color("120a22")
const SIGN_Y := Map.GROUND - 58.0     # top of the neon sign of every shop
const DARK_WINDOW := Color("241c48")
const LIT := [Color("ffd27a"), Color("ffb45e"), Color("9fe8ff"), Color("ffe9b0")]


static func override_name(house: Dictionary, index: int) -> String:
	if house.has("id"):
		return "street/" + str(house["id"])
	return "street/house_" + str(house.get("sign", index))


## One house of the line. open: false for a place the hero cannot enter yet.
static func house(ci: CanvasItem, data: Dictionary, index: int, open: bool) -> void:
	var x := float(data["x"])
	var w := float(data["w"])
	var h := float(data["h"])
	var top := Map.GROUND - h
	var id: String = data.get("id", "")
	var sprite := Art.texture(override_name(data, index))
	if sprite:
		ci.draw_texture(sprite, Vector2(x + w / 2.0 - sprite.get_width() / 2.0, Map.GROUND - sprite.get_height()))
		return
	var wall := Color(str(data["wall"]))
	if id != "" and id != "office" and not open:
		wall = wall.lerp(Color("302e44"), 0.7)
	ci.draw_rect(Rect2(x, top, w, h), wall)
	_texture_wall(ci, str(data["style"]), Rect2(x, top, w, h), wall)
	# the seam between two houses and the roof edge
	ci.draw_rect(Rect2(x, top, 2, h), INK)
	ci.draw_rect(Rect2(x + w - 2, top, 2, h), wall.darkened(0.35))
	ci.draw_rect(Rect2(x - 1, top - 4, w + 2, 4), wall.lightened(0.22))
	ci.draw_rect(Rect2(x - 1, top, w + 2, 2), INK)
	match id:
		"office":
			_office(ci, x, w, top)
		"":
			_windows(ci, x, w, top, SIGN_Y - 4.0, index, true)
			_filler_ground(ci, data, x, w, wall)
		_:
			_windows(ci, x, w, top, SIGN_Y - 4.0, index, open)
			_shop(ci, id, x, w, wall, open)
	_extra(ci, str(data.get("extra", "")), x, w, top, wall)
	ci.draw_rect(Rect2(x, Map.GROUND - 3, w, 3), wall.darkened(0.45))


static func _texture_wall(ci: CanvasItem, style: String, area: Rect2, wall: Color) -> void:
	var line := wall.darkened(0.2)
	match style:
		"brick":
			for row in int(area.size.y / 7):
				var y := area.position.y + 4 + row * 7
				ci.draw_rect(Rect2(area.position.x, y, area.size.x, 1), line)
				for brick in int(area.size.x / 16):
					ci.draw_rect(Rect2(area.position.x + brick * 16 + (row % 2) * 8, y, 1, 7), line)
		"tile":
			for column in int(area.size.x / 12):
				ci.draw_rect(Rect2(area.position.x + 6 + column * 12, area.position.y, 1, area.size.y), line)
		"glass":
			for column in int(area.size.x / 20):
				ci.draw_rect(Rect2(area.position.x + 10 + column * 20, area.position.y, 2, area.size.y), wall.lightened(0.18))
		_:
			for row in int(area.size.y / 20):
				ci.draw_rect(Rect2(area.position.x, area.position.y + 18 + row * 20, area.size.x, 2), wall.lightened(0.1))


## Rows of upper windows between the roof and the sign.
static func _windows(ci: CanvasItem, x: float, w: float, top: float, bottom: float, index: int, alive: bool) -> void:
	var columns := maxi(1, int((w - 10) / 24))
	var space := (w - columns * 14.0) / (columns + 1)
	var rows := int((bottom - top - 2) / 20)
	for row in rows:
		var y := bottom - 17.0 - row * 20.0
		for column in columns:
			var at := Vector2(roundf(x + space + column * (14.0 + space)), y)
			var luck := (index * 7 + row * 5 + column * 3) % 9
			ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(16, 15)), INK)
			ci.draw_rect(Rect2(at, Vector2(14, 13)), LIT[(index + row + column) % LIT.size()] if alive and luck < 4 else DARK_WINDOW)
			ci.draw_rect(Rect2(at + Vector2(6, 0), Vector2(1, 13)), INK)
			if luck == 1:    # somebody behind the curtain
				ci.draw_rect(Rect2(at + Vector2(2, 5), Vector2(4, 8)), Color(0.1, 0.05, 0.15, 0.7))
				ci.draw_rect(Rect2(at + Vector2(3, 3), Vector2(2, 3)), Color(0.1, 0.05, 0.15, 0.7))
			elif luck == 2:  # blinds
				for slat in 3:
					ci.draw_rect(Rect2(at + Vector2(0, 2 + slat * 3), Vector2(14, 1)), Color(0.1, 0.05, 0.15, 0.45))
			ci.draw_rect(Rect2(at + Vector2(-1, 14), Vector2(16, 2)), Color(0.75, 0.7, 0.9, 0.35))


static func _door(ci: CanvasItem, at: float, width: float, glass: Color) -> void:
	var left := roundf(at - width / 2.0)
	ci.draw_rect(Rect2(left - 2, Map.GROUND - 37, width + 4, 37), INK)
	ci.draw_rect(Rect2(left, Map.GROUND - 35, width, 35), Color("2b1b4e"))
	ci.draw_rect(Rect2(left + 3, Map.GROUND - 32, width - 6, 18), glass)
	ci.draw_rect(Rect2(left + width - 6, Map.GROUND - 12, 3, 2), Color("ffd23f"))


static func _pane(ci: CanvasItem, area: Rect2, glow: Color) -> void:
	ci.draw_rect(area.grow(2), INK)
	ci.draw_rect(area, Color("241642"))
	ci.draw_rect(area, glow)
	ci.draw_rect(Rect2(area.position + Vector2(3, 2), Vector2(2, area.size.y - 8)), Color(1, 1, 1, 0.16))


static func _awning(ci: CanvasItem, left: float, width: float, color: Color) -> void:
	var stripes := int(width / 10)
	for stripe in stripes:
		var shade := color if stripe % 2 == 0 else Color("efe8ff")
		ci.draw_rect(Rect2(left + stripe * 10, Map.GROUND - 43, 10, 6), shade.darkened(0.1))
		ci.draw_rect(Rect2(left + stripe * 10 + 2, Map.GROUND - 37, 6, 3), shade.darkened(0.28))


static func _filler_ground(ci: CanvasItem, data: Dictionary, x: float, w: float, wall: Color) -> void:
	var door := x + w - 16.0
	if data.has("sign"):
		var neon := Color(str(data["neon"]))
		_pane(ci, Rect2(x + 7, Map.GROUND - 33, w - 38, 27), Color(neon, 0.35))
		var shelf := Rect2(x + 9, Map.GROUND - 14, w - 42, 2)
		ci.draw_rect(shelf, INK)
		for i in int(shelf.size.x / 9):
			var tall := 6.0 + (i * 5) % 9
			ci.draw_rect(Rect2(shelf.position.x + 1 + i * 9, shelf.position.y - tall, 6, tall),
				Color.from_hsv(fposmod(neon.h + i * 0.17, 1.0), 0.55, 0.85))
		_awning(ci, x + 5, floorf((w - 34) / 10.0) * 10.0, neon)
		_door(ci, door, 20, Color(neon, 0.3))
	else:
		_door(ci, door, 20, Color("ffd27a", 0.35))
		if w >= 56:
			_pane(ci, Rect2(x + 8, Map.GROUND - 30, w - 40, 18), Color("ffb45e", 0.3))
			ci.draw_rect(Rect2(x + 8 + (w - 40) / 2.0, Map.GROUND - 30, 2, 18), INK)
		ci.draw_rect(Rect2(x + 6, Map.GROUND - 46, w - 12, 3), wall.lightened(0.3))


static func _shop(ci: CanvasItem, id: String, x: float, w: float, wall: Color, open: bool) -> void:
	var middle := x + w / 2.0
	var neon: Color = Map.place(id)[2]
	var glass := Color(neon, 0.42) if open else Color("181430", 0.8)
	ci.draw_rect(Rect2(x + 4, Map.GROUND - 62, w - 8, 18), wall.darkened(0.3))
	if id == "home":
		for side: float in [-46.0, 20.0]:
			_pane(ci, Rect2(middle + side, Map.GROUND - 32, 26, 20), Color("ffd27a", 0.75))
			ci.draw_rect(Rect2(middle + side + 12, Map.GROUND - 32, 2, 20), INK)
			ci.draw_rect(Rect2(middle + side, Map.GROUND - 32, 6, 20), Color("a03a5a"))
		ci.draw_rect(Rect2(middle - 20, Map.GROUND - 43, 40, 5), Color("2b3458"))
		_door(ci, middle, 24, Color("ffe0a0", 0.8))
		ci.draw_rect(Rect2(middle - 16, Map.GROUND - 2, 32, 4), Color("8d86a8"))
		return
	if id == "pharmacy":
		_cross(ci, Vector2(middle, SIGN_Y - 15.0), open)
	if w < 100.0:
		_small_shop(ci, id, x, w, neon, open)
		return
	_awning(ci, middle - 50, 100, neon if open else Color("6a6684"))
	for side: float in [-52.0, 18.0]:
		var area := Rect2(middle + side, Map.GROUND - 31, 34, 25)
		_pane(ci, area, glass)
		if open:
			_goods(ci, id, area.position, side < 0.0)
	_door(ci, middle, 24, Color(neon, 0.5) if open else Color("181430"))
	if not open:    # a shutter over the windows
		for slat in 6:
			for side: float in [-52.0, 18.0]:
				ci.draw_rect(Rect2(middle + side, Map.GROUND - 30 + slat * 4, 34, 2), Color("56526e", 0.8))


## A front too narrow for two wide windows: one window beside the door, or two small ones
## round it. The goods of these places keep within 26 pixels.
static func _small_shop(ci: CanvasItem, id: String, x: float, w: float, neon: Color, open: bool) -> void:
	var middle := x + w / 2.0
	var glass := Color(neon, 0.42) if open else Color("181430", 0.8)
	var stripes := floorf((w - 8.0) / 10.0) * 10.0
	_awning(ci, middle - stripes / 2.0, stripes, neon if open else Color("6a6684"))
	var panes: Array = []
	var door := middle
	if w < 80.0:
		panes = [Rect2(x + 7, Map.GROUND - 31, 26, 25)]
		door = x + w - 16.0
	else:
		panes = [Rect2(x + 7, Map.GROUND - 31, 26, 25), Rect2(x + w - 33, Map.GROUND - 31, 26, 25)]
	for i in panes.size():
		var area: Rect2 = panes[i]
		_pane(ci, area, glass)
		if open:
			_goods(ci, id, area.position, i == 0)
		else:
			for slat in 6:
				ci.draw_rect(Rect2(area.position + Vector2(0, 1 + slat * 4), Vector2(26, 2)), Color("56526e", 0.8))
	_door(ci, door, 18, Color(neon, 0.5) if open else Color("181430"))


## The lit green cross of a pharmacy.
static func _cross(ci: CanvasItem, at: Vector2, open: bool) -> void:
	var green := Color("4dff7a") if open else Color("56706a")
	ci.draw_rect(Rect2(at - Vector2(9, 9), Vector2(18, 18)), INK)
	ci.draw_rect(Rect2(at - Vector2(3, 7), Vector2(6, 14)), green)
	ci.draw_rect(Rect2(at - Vector2(7, 3), Vector2(14, 6)), green)
	ci.draw_rect(Rect2(at - Vector2(1, 5), Vector2(2, 10)), green.lightened(0.5))


## What stands in a shop window, 34 x 25.
static func _goods(ci: CanvasItem, id: String, at: Vector2, left: bool) -> void:
	var dark := Color("120a24")
	match id:
		"bar":
			for i in 3:
				ci.draw_rect(Rect2(at + Vector2(5 + i * 10, 10), Vector2(5, 12)), [Color("4fe0b0"), Color("ffb454"), Color("ff6f91")][i])
				ci.draw_rect(Rect2(at + Vector2(6 + i * 10, 5), Vector2(3, 5)), dark)
			ci.draw_rect(Rect2(at + Vector2(2, 22), Vector2(30, 3)), dark)
		"watch":
			for i in 3:
				var middle := at + Vector2(7 + i * 10, 9 + (i % 2) * 6)
				ci.draw_rect(Rect2(middle - Vector2(2, 8), Vector2(4, 16)), dark)
				ci.draw_circle(middle, 4.5, [Color("ffe9a8"), Color("d5dbe6"), Color("ffc43f")][i])
				ci.draw_rect(Rect2(middle - Vector2(0, 3), Vector2(1, 4)), dark)
		"cards":
			for i in 3:
				ci.draw_rect(Rect2(at + Vector2(4 + i * 5, 3 + i * 7), Vector2(17, 9)), dark)
				ci.draw_rect(Rect2(at + Vector2(5 + i * 5, 4 + i * 7), Vector2(15, 7)), Color("fdf8e8"))
				ci.draw_rect(Rect2(at + Vector2(7 + i * 5, 7 + i * 7), Vector2(9, 1)), dark)
		"atelier":
			var cloth := Color("22243c") if left else Color("7a2f3a")
			ci.draw_rect(Rect2(at + Vector2(13, 3), Vector2(8, 6)), Color("e8c8a8"))
			ci.draw_rect(Rect2(at + Vector2(9, 9), Vector2(16, 14)), cloth)
			ci.draw_rect(Rect2(at + Vector2(15, 9), Vector2(4, 12)), Color("f4f0ff"))
			ci.draw_rect(Rect2(at + Vector2(16, 10), Vector2(2, 11)), Color("e01e37"))
			ci.draw_rect(Rect2(at + Vector2(16, 23), Vector2(2, 2)), dark)
		"barber":
			if left:
				for stripe in 5:
					ci.draw_rect(Rect2(at + Vector2(14, 2 + stripe * 4), Vector2(7, 4)),
						[Color("ff4060"), Color("ffffff"), Color("3a86ff")][stripe % 3])
				ci.draw_rect(Rect2(at + Vector2(13, 22), Vector2(9, 3)), dark)
			else:
				ci.draw_circle(at + Vector2(10, 18), 4, Color("d5dbe6"), false, 2.0)
				ci.draw_circle(at + Vector2(24, 18), 4, Color("d5dbe6"), false, 2.0)
				ci.draw_line(at + Vector2(12, 15), at + Vector2(26, 3), Color("d5dbe6"), 2.0)
				ci.draw_line(at + Vector2(22, 15), at + Vector2(8, 3), Color("d5dbe6"), 2.0)
		"pharmacy":   # bottles and a box on two shelves
			for i in 3:
				var pill: Color = [Color("7ab8ff"), Color("ff7a5a"), Color("ffd23f")][i]
				ci.draw_rect(Rect2(at + Vector2(3 + i * 8, 5), Vector2(6, 8)), dark)
				ci.draw_rect(Rect2(at + Vector2(4 + i * 8, 8), Vector2(4, 4)), pill)
				ci.draw_rect(Rect2(at + Vector2(4 + i * 8, 6), Vector2(4, 1)), Color.WHITE)
			ci.draw_rect(Rect2(at + Vector2(1, 13), Vector2(24, 2)), dark)
			ci.draw_rect(Rect2(at + Vector2(6, 17), Vector2(14, 8)), Color("f4f0ff"))
			ci.draw_rect(Rect2(at + Vector2(12, 18), Vector2(2, 6)), Color("2fae52"))
			ci.draw_rect(Rect2(at + Vector2(10, 20), Vector2(6, 2)), Color("2fae52"))
		"food":
			if left:   # a bowl of soup, steaming
				for i in 2:
					ci.draw_rect(Rect2(at + Vector2(9 + i * 7, 5 + i * 2), Vector2(2, 4)), Color(1, 1, 1, 0.7))
					ci.draw_rect(Rect2(at + Vector2(11 + i * 7, 2 + i * 2), Vector2(2, 3)), Color(1, 1, 1, 0.5))
				ci.draw_rect(Rect2(at + Vector2(4, 12), Vector2(19, 3)), dark)
				ci.draw_rect(Rect2(at + Vector2(6, 14), Vector2(15, 6)), Color("e8e0d0"))
				ci.draw_rect(Rect2(at + Vector2(7, 13), Vector2(13, 2)), Color("e8782f"))
				ci.draw_rect(Rect2(at + Vector2(2, 21), Vector2(23, 3)), dark)
			else:      # a burger and a glass
				ci.draw_rect(Rect2(at + Vector2(3, 11), Vector2(13, 5)), Color("e8a04a"))
				ci.draw_rect(Rect2(at + Vector2(2, 16), Vector2(15, 2)), Color("5ac85a"))
				ci.draw_rect(Rect2(at + Vector2(3, 18), Vector2(13, 3)), Color("7a3a22"))
				ci.draw_rect(Rect2(at + Vector2(3, 21), Vector2(13, 3)), Color("e8a04a"))
				ci.draw_rect(Rect2(at + Vector2(19, 12), Vector2(5, 12)), Color("d8382f"))
				ci.draw_rect(Rect2(at + Vector2(22, 7), Vector2(1, 6)), Color.WHITE)
		"cars":
			Art.draw_car(ci, at + Vector2(0, 25), 3 if left else 2, "ferrari" if left else "", 0.36)


static func _office(ci: CanvasItem, x: float, w: float, top: float) -> void:
	var floors := int((Map.GROUND - 66 - top) / 14) + 1
	for row in floors:
		var y := Map.GROUND - 76.0 - row * 14.0
		for column in 9:
			var lit := (row * 5 + column * 3) % 7 < 3
			ci.draw_rect(Rect2(x + 8 + column * 21, y, 17, 10), INK)
			ci.draw_rect(Rect2(x + 9 + column * 21, y + 1, 15, 8), Color("bfe6ff") if lit else Color("1e2a52"))
	var door := Map.OFFICE_DOOR
	ci.draw_rect(Rect2(x, Map.GROUND - 62, w, 4), Color("8d99c4"))
	for side: float in [-88.0, 38.0]:
		_pane(ci, Rect2(door + side, Map.GROUND - 40, 50, 32), Color("8fd8ee", 0.35))
		for part in 2:
			ci.draw_rect(Rect2(door + side + 16 + part * 17, Map.GROUND - 40, 2, 32), INK)
	ci.draw_rect(Rect2(door - 30, Map.GROUND - 45, 60, 6), Color("2b3458"))
	ci.draw_rect(Rect2(door - 30, Map.GROUND - 39, 60, 2), Color("ffd23f"))
	_door(ci, door - 10, 19, Color("dff4ff", 0.7))
	_door(ci, door + 10, 19, Color("dff4ff", 0.7))
	ci.draw_rect(Rect2(door - 26, Map.GROUND - 2, 52, 4), Color("9a93b4"))


static func _extra(ci: CanvasItem, kind: String, x: float, w: float, top: float, wall: Color) -> void:
	var iron := Color("171026")
	match kind:
		"escape":   # a fire escape down the right side
			var left := x + w - 30.0
			var y := SIGN_Y - 8.0
			while y > top + 4:
				ci.draw_rect(Rect2(left, y, 26, 2), iron)
				ci.draw_rect(Rect2(left, y - 8, 26, 1), iron)
				for bar in 4:
					ci.draw_rect(Rect2(left + bar * 8.4, y - 8, 1, 8), iron)
				ci.draw_line(Vector2(left + 3, y), Vector2(left + 20, y + 18), iron, 2.0)
				y -= 20.0
		"tank":
			ci.draw_rect(Rect2(x + 8, top - 16, 20, 12), iron)
			ci.draw_rect(Rect2(x + 10, top - 15, 16, 9), Color("7a5a48"))
			ci.draw_rect(Rect2(x + 10, top - 11, 16, 1), iron)
			for leg: float in [9.0, 25.0]:
				ci.draw_rect(Rect2(x + leg, top - 6, 2, 3), iron)
		"aerial":
			var at := x + w - 18.0
			ci.draw_rect(Rect2(at, top - 18, 1, 15), iron)
			for i in 3:
				ci.draw_rect(Rect2(at - 6 + i, top - 18 + i * 4, 13 - i * 2, 1), iron)
			ci.draw_rect(Rect2(at, top - 20, 1, 2), Color("ff4060"))
		"ac":
			for i in 2:
				var at := Vector2(x + 4 + i * (w - 20), SIGN_Y - 6 - i * 18)
				if at.y - 8 < top:
					continue
				ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(14, 10)), iron)
				ci.draw_rect(Rect2(at, Vector2(12, 8)), Color("aeb4c8"))
				ci.draw_rect(Rect2(at + Vector2(2, 2), Vector2(5, 4)), Color("5a5f76"))
	if int(x) % 3 == 0:    # a drain pipe along the seam
		ci.draw_rect(Rect2(x + 3, top, 2, Map.GROUND - top), wall.darkened(0.5))


## The dark passage between two houses: a back wall far away, one weak lamp, bins and pipes.
static func alley(ci: CanvasItem) -> void:
	var area := Map.ALLEY
	var x := area.position.x
	var w := area.size.x
	var sprite := Art.texture("street/alley")
	if sprite:
		ci.draw_texture(sprite, Vector2(x + w / 2.0 - sprite.get_width() / 2.0, Map.GROUND - sprite.get_height()))
		return
	ci.draw_rect(Rect2(x, -30, w, Map.GROUND + 30), Color("05030a"))
	# the back wall and the ground running towards it
	ci.draw_rect(Rect2(x + 14, 16, w - 28, 40), Color("1a1022"))
	for row in 7:
		ci.draw_rect(Rect2(x + 14, 20 + row * 6, w - 28, 1), Color("0e0815"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 14, 56), Vector2(x + w - 14, 56),
		Vector2(x + w, Map.GROUND), Vector2(x, Map.GROUND)]), Color("171222"))
	# side walls going away
	for side in 2:
		var near := x if side == 0 else x + w
		var far := x + 14 if side == 0 else x + w - 14
		ci.draw_colored_polygon(PackedVector2Array([Vector2(near, -30), Vector2(far, 16), Vector2(far, 56),
			Vector2(near, Map.GROUND)]), Color("120b1a") if side == 0 else Color("0d0813"))
		for i in 5:
			ci.draw_line(Vector2(near, 6 + i * 17), Vector2(far, 24 + i * 7), Color("1f142a"), 1.0)
	# pipes, a ladder, wires with washing
	for pipe: float in [4.0, 8.0]:
		ci.draw_rect(Rect2(x + pipe, -30, 2, Map.GROUND + 22 - pipe), Color("37303f"))
		ci.draw_rect(Rect2(x + pipe - 1, 30 + pipe, 4, 2), Color("554a60"))
	ci.draw_rect(Rect2(x + w - 13, 24, 11, 2), Color("2c2438"))
	for rung in 8:
		ci.draw_rect(Rect2(x + w - 11, 2 + rung * 6, 8, 1), Color("2c2438"))
	ci.draw_line(Vector2(x + 2, 6), Vector2(x + w - 4, 12), Color("241c30"), 1.0)
	ci.draw_rect(Rect2(x + 20, 8, 6, 8), Color("3a3048"))
	ci.draw_rect(Rect2(x + 29, 9, 5, 6), Color("402838"))
	# the lamp over a back door and its weak cone
	ci.draw_rect(Rect2(x + 24, 34, 12, 22), Color("0b0610"))
	ci.draw_rect(Rect2(x + 33, 45, 1, 2), Color("8a7a40"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 28, 28), Vector2(x + 32, 28), Vector2(x + 46, 64),
		Vector2(x + 14, 64)]), Color(1.0, 0.8, 0.45, 0.09))
	ci.draw_rect(Rect2(x + 26, 24, 8, 3), Color("26202e"))
	ci.draw_rect(Rect2(x + 28, 27, 4, 2), Color("ffd98a"))
	# a dumpster, a bin, boxes, a puddle with the lamp in it
	ci.draw_rect(Rect2(x + 9, 52, 17, 13), Color("07040a"))
	ci.draw_rect(Rect2(x + 10, 55, 15, 9), Color("1f3a34"))
	ci.draw_rect(Rect2(x + 9, 52, 17, 3), Color("2c4a44"))
	ci.draw_rect(Rect2(x + 41, 55, 9, 12), Color("07040a"))
	ci.draw_rect(Rect2(x + 42, 57, 7, 9), Color("3a3846"))
	ci.draw_rect(Rect2(x + 40, 55, 11, 2), Color("54505f"))
	ci.draw_rect(Rect2(x + 3, 70, 10, 8), Color("33231a"))
	ci.draw_rect(Rect2(x + 3, 70, 10, 1), Color("4a3426"))
	ci.draw_rect(Rect2(x + 21, 73, 15, 2), Color(0.55, 0.45, 0.35, 0.35))
	ci.draw_rect(Rect2(x + 25, 76, 9, 1), Color(0.9, 0.7, 0.4, 0.3))
	# shadow falling from the edges, and the corners of the two houses
	for i in 4:
		ci.draw_rect(Rect2(x + i * 3, -30, 3, Map.GROUND + 30), Color(0, 0, 0, 0.36 - i * 0.09))
		ci.draw_rect(Rect2(x + w - 3 - i * 3, -30, 3, Map.GROUND + 30), Color(0, 0, 0, 0.36 - i * 0.09))


# ---------------------------------------------------------------- on the pavement

## Drawn from the point where the thing stands.
static func lamp(ci: CanvasItem) -> void:
	var sprite := Art.texture("street/lamp")
	if sprite:
		ci.draw_texture(sprite, Vector2(-sprite.get_width() / 2.0, -sprite.get_height()))
		return
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(-9, -3, 18, 6), false)
	ci.draw_rect(Rect2(-1, -52, 3, 52), Color("140d26"))
	ci.draw_rect(Rect2(0, -52, 1, 52), Color("5a4a86"))
	ci.draw_rect(Rect2(-3, -3, 7, 3), Color("140d26"))
	ci.draw_rect(Rect2(-6, -57, 13, 5), Color("140d26"))
	ci.draw_rect(Rect2(-4, -52, 9, 3), Color("fff0c0"))


static func traffic_light(ci: CanvasItem, state: int) -> void:
	var sprite := Art.texture("street/traffic_light_%d" % state)
	if sprite:
		ci.draw_texture(sprite, Vector2(-sprite.get_width() / 2.0, -sprite.get_height()))
		return
	ci.draw_rect(Rect2(-1, -22, 2, 22), Color("140d26"))
	ci.draw_rect(Rect2(-4, -39, 8, 18), Color("140d26"))
	var colors := [Color("ff3b3b"), Color("ffd23f"), Color("43ff7a")]
	for i in 3:
		var on: bool = (i == 0 and state == 2) or (i == 1 and state == 1) or (i == 2 and state == 0)
		ci.draw_rect(Rect2(-2, -37 + i * 5, 4, 4), colors[i] if on else Color(colors[i], 0.18))


static func prop(ci: CanvasItem, kind: String) -> void:
	var sprite := Art.texture("street/" + kind)
	if sprite:
		ci.draw_texture(sprite, Vector2(-sprite.get_width() / 2.0, -sprite.get_height()))
		return
	var ink := Color("120c1a")
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(-10, -3, 20, 6), false)
	match kind:
		"bin":
			ci.draw_rect(Rect2(-6, -14, 12, 14), ink)
			ci.draw_rect(Rect2(-5, -12, 10, 11), Color("4a6a5e"))
			ci.draw_rect(Rect2(-7, -16, 14, 3), ink)
			for i in 3:
				ci.draw_rect(Rect2(-3 + i * 3, -11, 1, 9), Color("2c4038"))
		"hydrant":
			ci.draw_rect(Rect2(-4, -12, 8, 12), ink)
			ci.draw_rect(Rect2(-3, -11, 6, 10), Color("d8382f"))
			ci.draw_rect(Rect2(-6, -8, 12, 4), ink)
			ci.draw_rect(Rect2(-5, -7, 10, 2), Color("d8382f"))
			ci.draw_rect(Rect2(-2, -10, 1, 7), Color("ff8a70"))
		"mailbox":
			ci.draw_rect(Rect2(-7, -19, 14, 16), ink)
			ci.draw_rect(Rect2(-6, -18, 12, 14), Color("2f58c0"))
			ci.draw_rect(Rect2(-4, -14, 8, 2), ink)
			ci.draw_rect(Rect2(-5, -3, 2, 3), ink)
			ci.draw_rect(Rect2(3, -3, 2, 3), ink)
		"booth":
			ci.draw_rect(Rect2(-10, -40, 20, 40), ink)
			ci.draw_rect(Rect2(-9, -39, 18, 6), Color("d8382f"))
			ci.draw_rect(Rect2(-8, -32, 16, 30), Color("8fd8ee", 0.35))
			ci.draw_rect(Rect2(-1, -32, 2, 30), Color("d8382f"))
			ci.draw_rect(Rect2(3, -24, 4, 8), ink)
		_:   # a newspaper box
			ci.draw_rect(Rect2(-6, -16, 12, 14), ink)
			ci.draw_rect(Rect2(-5, -15, 10, 12), Color("e0a030"))
			ci.draw_rect(Rect2(-3, -13, 6, 6), Color("f4f0e0"))
			ci.draw_rect(Rect2(-2, -11, 4, 1), ink)
			ci.draw_rect(Rect2(-4, -2, 1, 2), ink)
			ci.draw_rect(Rect2(3, -2, 1, 2), ink)
