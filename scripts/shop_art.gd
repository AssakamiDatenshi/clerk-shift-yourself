extends RefCounted
## The pictures in the windows of the night street: drawn from code into the given area.

const UITheme := preload("res://scripts/ui_theme.gd")
const Staff := preload("res://scripts/staff.gd")


static func _r(ci: CanvasItem, o: Vector2, x: float, y: float, w: float, h: float, color: Color) -> void:
	ci.draw_rect(Rect2(o.x + x, o.y + y, w, h), color)


## The top part of a tall picture, cut to the size of the area.
static func _wall(ci: CanvasItem, sprite_name: String, area: Rect2) -> bool:
	var picture: RefCounted = Art.sprite(sprite_name)
	if picture:
		ci.draw_texture_rect_region(picture.texture, area, Rect2(Vector2.ZERO, area.size))
	return picture != null


## One frame of a character, "scale_by" times bigger; at is the top-left of the 32x32 cell.
static func person(ci: CanvasItem, at: Vector2, look: Dictionary, anim: String, time: float, scale_by: int,
		fps: float = 3.0, tint: Color = Color.WHITE) -> void:
	var all := Art.frames(look)
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(at + Vector2(5, 27) * scale_by, Vector2(22, 8) * scale_by), false)
	ci.draw_texture_rect(all.get_frame_texture(anim, int(time * fps) % all.get_frame_count(anim)),
		Rect2(at, Vector2(32, 32) * scale_by), false, tint)


## A counter, shelves of bottles, a neon sign, the hero and somebody to talk to.
static func bar(ci: CanvasItem, area: Rect2, time: float, sign: String) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/bar_back", area):
		_bar_back(ci, o, w, h)
	var glow := 0.75 + 0.25 * sin(time * 5.0)
	Art.draw_text(ci, o + Vector2(0, 22), sign, w, Color("ff3ea5").lerp(Color.WHITE, 0.25 * glow), 22)
	var list := Staff.alive(GameState.level())
	if not list.is_empty():
		person(ci, o + Vector2(w - 106, h - 106), Art.person_look(list[list.size() - 1]), "talk", time, 3, 5.0)
	person(ci, o + Vector2(14, h - 106), Art.hero_look(), "drink", time, 3)
	if not Art.blit(ci, "shops/bar_counter", o + Vector2(0, h - 54)):
		_bar_counter(ci, o, w, h)


static func _bar_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("2a0f2e"))
	for shelf: int in [52, 78]:
		for i in int((w - 20) / 14):
			var color: Color = [Color("4fd0a0"), Color("ffb347"), Color("e8486a"), Color("7aa8ff")][(i * 3 + shelf) % 4]
			var tall := 12 + (i * 7 + shelf) % 7
			_r(ci, o, 12 + i * 14, shelf - tall, 7, tall, color.darkened(0.25))
			_r(ci, o, 14 + i * 14, shelf - tall - 4, 3, 4, color.darkened(0.25))
			_r(ci, o, 13 + i * 14, shelf - tall + 2, 1, tall - 4, color.lightened(0.5))
		_r(ci, o, 6, shelf, w - 12, 3, Color("7a4a2e"))


static func _bar_counter(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, h - 36, w, 36, Color("5a2c1c"))
	_r(ci, o, 0, h - 36, w, 4, Color("b46a3a"))
	for x in range(8, int(w), 30):
		_r(ci, o, x, h - 26, 2, 22, Color("40190f"))
	for x in [w / 2.0 - 18, w / 2.0 + 8]:  # beer mugs on the counter
		_r(ci, o, x, h - 50, 10, 14, Color("f2b134"))
		_r(ci, o, x - 1, h - 53, 12, 4, Color("fff8e0"))
		_r(ci, o, x + 10, h - 46, 3, 7, Color("d8d8e8"))


## The pharmacy counter: shelves of boxes, a green cross and the three medicines. selected:
## the line under the cursor; taken: which medicines are already bought.
static func pharmacy(ci: CanvasItem, area: Rect2, selected: int, taken: Array, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/pharmacy_back", area):
		_pharmacy_back(ci, o, w, h)
	var glow := 0.75 + 0.25 * sin(time * 4.0)
	var sign_at := o + Vector2(w / 2.0 - 12, 4)
	if Art.blit(ci, "shops/pharmacy_cross", sign_at):
		Art.blit(ci, "shops/pharmacy_cross", sign_at, 1, Color(1, 1, 1, 0.2 * glow))
	else:
		_pharmacy_cross(ci, o, w, Color("4dff7a").lerp(Color.WHITE, 0.2 * glow))
	if not Art.blit(ci, "shops/pharmacy_counter", o + Vector2(0, h - 46)):
		_pharmacy_counter(ci, o, w, h)
	var colors := [Color("7ab8ff"), Color("ff7a5a"), Color("ffd23f")]
	for i in 3:
		var chosen: bool = selected == i
		var lift := roundf(4.0 + sin(time * 6.0) * 2.0) if chosen else 0.0
		var at := Vector2(w / 2.0 - 78 + i * 60, h - 94 - lift)
		if chosen and not Art.blit(ci, "shops/pharmacy_halo", o + at + Vector2(18, 28), 0, Color(colors[i], 0.2)):
			ci.draw_circle(o + at + Vector2(18, 28), 30, Color(colors[i], 0.2))
		if not Art.blit(ci, "shops/pharmacy_med", o + at, i):
			_medicine(ci, o, at, i, colors[i])
		var mark := o + at + Vector2(24, 42)
		if taken[i] and not Art.blit(ci, "shops/pharmacy_taken", mark):
			_tick(ci, mark)


static func _pharmacy_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("123028"))
	for shelf: int in [40, 66]:
		for i in int((w - 16) / 18):
			var box: Color = [Color("d8e8e0"), Color("7ab8ff"), Color("ffb4a0"), Color("ffe08a")][(i * 3 + shelf) % 4]
			var tall := 9 + (i * 5 + shelf) % 8
			_r(ci, o, 10 + i * 18, shelf - tall, 12, tall, box.darkened(0.35))
			_r(ci, o, 13 + i * 18, shelf - tall + 3, 6, 2, box)
		_r(ci, o, 6, shelf, w - 12, 3, Color("4a7a68"))


static func _pharmacy_cross(ci: CanvasItem, o: Vector2, w: float, cross: Color) -> void:
	_r(ci, o, w / 2.0 - 5, 6, 10, 26, Color("0c1c18"))
	_r(ci, o, w / 2.0 - 3, 9, 6, 20, cross)
	_r(ci, o, w / 2.0 - 10, 16, 20, 6, cross)


static func _pharmacy_counter(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, h - 46, w, 46, Color("2c5648"))
	_r(ci, o, 0, h - 46, w, 4, Color("8fd8b8"))


static func _medicine(ci: CanvasItem, o: Vector2, at: Vector2, i: int, color: Color) -> void:
	_r(ci, o, at.x + 9, at.y, 18, 10, Color("e8e8f0"))
	_r(ci, o, at.x + 4, at.y + 9, 28, 42, Color("07110e"))
	_r(ci, o, at.x + 6, at.y + 11, 24, 38, color.darkened(0.15))
	_r(ci, o, at.x + 6, at.y + 22, 24, 17, Color("f6f3e6"))
	_r(ci, o, at.x + 9, at.y + 13, 3, 34, Color(1, 1, 1, 0.35))
	match i:
		0:   # a sleeping moon
			ci.draw_circle(o + at + Vector2(18, 30), 6, Color("2a4a8a"))
			ci.draw_circle(o + at + Vector2(21, 28), 5, Color("f6f3e6"))
		1:   # a bolt
			ci.draw_colored_polygon(PackedVector2Array([o + at + Vector2(20, 23), o + at + Vector2(13, 32),
				o + at + Vector2(18, 31), o + at + Vector2(15, 38), o + at + Vector2(24, 28),
				o + at + Vector2(18, 29)]), Color("c8301c"))
		_:   # a sun
			ci.draw_circle(o + at + Vector2(18, 30), 4, Color("d89000"))
			for ray in 8:
				var way := Vector2.from_angle(ray * TAU / 8.0)
				ci.draw_line(o + at + Vector2(18, 30) + way * 5.0, o + at + Vector2(18, 30) + way * 8.0,
					Color("d89000"), 2.0)


static func _tick(ci: CanvasItem, mark: Vector2) -> void:
	ci.draw_polyline(PackedVector2Array([mark, mark + Vector2(5, 6), mark + Vector2(15, -7)]),
		Color("07110e"), 7.0)
	ci.draw_polyline(PackedVector2Array([mark, mark + Vector2(5, 6), mark + Vector2(15, -7)]),
		Color("7dff9a"), 3.0)


## The diner: a menu board, the hero at the counter and a hot plate in front of him.
static func diner(ci: CanvasItem, area: Rect2, time: float, sign: String) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/diner_back", area):
		_diner_back(ci, o, w, h)
	var glow := 0.75 + 0.25 * sin(time * 5.0)
	Art.draw_text(ci, o + Vector2(0, 21), sign, w, Color("ff9f45").lerp(Color.WHITE, 0.3 * glow))
	person(ci, o + Vector2(24, h - 128), Art.hero_look(), "drink", time, 3)
	var plate := Vector2(w / 2.0 + 20, h - 46)
	if not Art.blit(ci, "shops/diner_counter", o + Vector2(0, h - 60)):
		_diner_counter(ci, o, w, h, plate)
	for i in 4:
		var rise := fposmod(time * 14.0 + i * 8.0, 30.0)
		var at := Vector2(plate.x - 16 + i * 8 + roundf(sin(time * 2.0 + i) * 2.0), plate.y - 10 - rise)
		var steam := Color(1, 1, 1, 0.5 * (1.0 - rise / 30.0))
		if not Art.blit(ci, "shops/steam", (o + at).round(), 0, steam):
			_r(ci, o, at.x, at.y, 2, 5, steam)


static func _diner_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("3a1c18"))
	for x in range(0, int(w), 18):
		_r(ci, o, x, 34, 1, h - 34, Color("4c261e"))
	_r(ci, o, w - 74, 40, 62, 48, Color("14201c"))
	for i in 4:
		_r(ci, o, w - 68, 47 + i * 10, 30 + (i * 11) % 16, 2, Color("d8e8d0", 0.8))
		_r(ci, o, w - 24, 47 + i * 10, 6, 2, Color("ffd23f", 0.8))


static func _diner_counter(ci: CanvasItem, o: Vector2, w: float, h: float, plate: Vector2) -> void:
	_r(ci, o, 0, h - 40, w, 40, Color("8a3a2a"))
	_r(ci, o, 0, h - 40, w, 4, Color("e0885a"))
	for x in range(0, int(w), 24):
		_r(ci, o, x, h - 30, 12, 26, Color("e8dcc8", 0.18))
	_r(ci, o, plate.x - 28, plate.y, 56, 6, Color("f4f0e8"))
	_r(ci, o, plate.x - 20, plate.y - 7, 24, 8, Color("c87832"))
	_r(ci, o, plate.x + 4, plate.y - 5, 14, 6, Color("5aae4a"))
	_r(ci, o, plate.x + 32, plate.y - 12, 10, 18, Color("d8382f"))


## The hero's business card as it would look with the shown paper, font and embossing.
static func card(ci: CanvasItem, area: Rect2, values: Dictionary, name_text: String, position_text: String,
		time: float) -> void:
	var o := area.position
	if not _wall(ci, "shops/card_back", area):
		_card_back(ci, o, area.size)
	var font: int = values["font"]
	var emboss: int = values["emboss"]
	var size := Vector2(area.size.x - 24, 108)
	var at := o + ((area.size - size) / 2.0).round()
	if not Art.blit(ci, "shops/card_paper", at, values["paper"]):
		_card_paper(ci, at, size, values["paper"])
	var ink: Color = [Color("33333c"), Color("2a2018"), Color("141a3a")][font]
	var gold := Color("c89018")
	if emboss >= 1 and not Art.blit(ci, "shops/card_emboss", at, emboss - 1):
		var line: Color = Color("a0a4b8") if emboss == 1 else gold
		for inset in ([6] if emboss == 1 else [5, 8]):
			ci.draw_rect(Rect2(at + Vector2(inset, inset), size - Vector2(inset, inset) * 2), line, false, 1.0)
	var align := HORIZONTAL_ALIGNMENT_LEFT if font == 0 else HORIZONTAL_ALIGNMENT_CENTER
	var big := Art.text_width(name_text, 22) <= size.x - 28
	var type := Art.font()
	var name_size := Art.text_size(22 if big and font > 0 else 11)
	if emboss == 2:
		ci.draw_string(type, at + Vector2(15, 47), name_text, align, size.x - 28, name_size, Color("f4d060"))
		ink = Color("6a4a08")
	ci.draw_string(type, at + Vector2(14, 46), name_text, align, size.x - 28, name_size, ink)
	if font >= 1 and not Art.blit(ci, "shops/card_rule", at + Vector2(size.x / 2.0 - 30, 56), font - 1,
			gold if font == 2 else ink):
		_r(ci, at, size.x / 2.0 - 30, 56, 60, 1, gold if font == 2 else ink)
		if font == 2:
			for x in [-36, 33]:
				_r(ci, at, size.x / 2.0 + x, 55, 3, 3, gold)
	ci.draw_string(type, at + Vector2(14, 74), position_text, align, size.x - 28, Art.FONT_SIZE, ink.lightened(0.2))
	if emboss == 2 and fmod(time, 1.4) < 0.4:
		glint(ci, at + Vector2(10 + int(time / 1.4) * 67 % int(size.x - 20), 8))


## A spark on gold or glass.
static func glint(ci: CanvasItem, at: Vector2) -> void:
	if not Art.blit(ci, "shops/spark", at):
		ci.draw_rect(Rect2(at - Vector2(3, 0), Vector2(7, 1)), Color.WHITE)
		ci.draw_rect(Rect2(at - Vector2(0, 3), Vector2(1, 7)), Color.WHITE)


static func _card_back(ci: CanvasItem, o: Vector2, size: Vector2) -> void:
	_r(ci, o, 0, 0, size.x, size.y, Color("1d3a34"))
	for y in range(6, int(size.y), 12):
		_r(ci, o, 0, y, size.x, 1, Color("25463e"))


static func _card_paper(ci: CanvasItem, at: Vector2, size: Vector2, paper: int) -> void:
	ci.draw_rect(Rect2(at + Vector2(5, 6), size), Color(0, 0, 0, 0.4))
	var stock: Color = [Color("dfe0e4"), Color("f4e6c2"), Color("fffaf0")][paper]
	ci.draw_rect(Rect2(at, size), stock)
	if paper == 0:  # thin office paper with a bent corner
		for i in 9:
			_r(ci, at, size.x - 9 + i, i, 9 - i, 1, Color("1d3a34"))
			_r(ci, at, size.x - 9, i, i, 1, Color("b9bac4"))
	elif paper == 1:
		for i in 60:
			_r(ci, at, (i * 47) % int(size.x - 4) + 2, (i * 29) % int(size.y - 4) + 2, 1, 1, stock.darkened(0.1))
	else:
		_r(ci, at, 0, 0, size.x, 1, Color.WHITE)
		_r(ci, at, 0, size.y - 2, size.x, 2, Color("d8cfb4"))

## The barber's mirror: the hero with the look under the cursor.
static func mirror(ci: CanvasItem, area: Rect2, look: Dictionary, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/mirror_back", area):
		_mirror_back(ci, o, w, h)
	var glass := Rect2(o + Vector2(24, 8), Vector2(w - 48, h - 30))
	if not Art.patch(ci, "shops/mirror_frame", glass.grow(4)):
		UITheme.chamfer(ci, glass.grow(4), Color("d6a448"), 10)
		UITheme.chamfer(ci, glass, Color("9fd4e0"), 8)
	if not Art.blit(ci, "shops/mirror_glare", glass.position):
		for i in 3:
			ci.draw_line(glass.position + Vector2(8 + i * 8, 60 - i * 4),
				glass.position + Vector2(36 + i * 8, 12 - i * 4), Color(1, 1, 1, 0.35), 3.0)
	for i in 5:  # lamps round the mirror
		for x in [12.0, w - 12.0]:
			var lamp := o + Vector2(x, 20 + i * 28)
			if not Art.blit(ci, "shops/mirror_lamp", lamp):
				ci.draw_rect(Rect2(lamp - Vector2(3, 3), Vector2(7, 7)), Color("fff2b0", 0.35))
				ci.draw_rect(Rect2(lamp - Vector2(2, 2), Vector2(5, 5)), Color("fff6cc"))
	var turns := ["idle_down", "idle_down", "idle_left", "idle_down", "idle_right"]
	person(ci, o + Vector2(w / 2.0 - 80, h - 172), look, turns[int(time / 1.5) % turns.size()], time, 5, 2.5)
	if not Art.blit(ci, "shops/mirror_shelf", o + Vector2(0, h - 40)):
		_mirror_shelf(ci, o, w, h)


static func _mirror_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("123a3c"))
	for x in range(0, int(w), 16):
		_r(ci, o, x, 0, 1, h, Color("1b4c4c"))


static func _mirror_shelf(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, h - 16, w, 16, Color("7a3a52"))
	for bottle in [[20, 18], [30, 12], [w - 38, 15], [w - 26, 10]]:
		_r(ci, o, bottle[0], h - 16 - bottle[1], 7, bottle[1], Color("ff8fb4"))
		_r(ci, o, bottle[0] + 2, h - 19 - bottle[1], 3, 3, Color("e8e8f0"))


## A car on a lit podium; tier 0 is going on foot.
static func showroom(ci: CanvasItem, area: Rect2, tier: int, model: String, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/showroom_back", area):
		_showroom_back(ci, o, w, h)
	if not Art.blit(ci, "shops/showroom_floor", o + Vector2(0, h - 40)):
		_showroom_floor(ci, o, w, h)
	if tier <= 0:
		person(ci, o + Vector2(w / 2.0 - 48, h - 124), Art.hero_look(), "walk_right", time, 3, 7.0)
		return
	var corner := o + Vector2(w / 2.0 - 96, h - 32)
	ci.draw_set_transform(corner, 0.0, Vector2(2, 2))
	Art.draw_car(ci, Vector2.ZERO, tier, model)
	ci.draw_set_transform(Vector2.ZERO)


static func _showroom_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("1c1030"))
	for x in range(10, int(w), 34):
		_r(ci, o, x, 0, 2, h - 44, Color("33204c"))
	for lamp in [w * 0.28, w * 0.72]:
		ci.draw_colored_polygon(PackedVector2Array([o + Vector2(lamp - 6, 0), o + Vector2(lamp + 6, 0),
			o + Vector2(lamp + 44, h - 34), o + Vector2(lamp - 44, h - 34)]), Color(1.0, 0.92, 0.7, 0.07))
		_r(ci, o, lamp - 8, 0, 16, 5, Color("fff2b0"))


static func _showroom_floor(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, h - 40, w, 40, Color("4a2a56"))
	_r(ci, o, 6, h - 38, w - 12, 10, Color("8a5a96"))
	_r(ci, o, 6, h - 28, w - 12, 3, Color("ff7a2f"))


## The dark passage: bricks, a pipe, bins and one weak lamp. With a person: his snapshot
## pinned under the lamp, name and role below.
static func alley(ci: CanvasItem, area: Rect2, target: Dictionary, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/alley_back", area):
		_alley_back(ci, o, w, h)
	var weak := 0.10 + (0.05 if fmod(time, 3.1) > 0.18 else 0.0)
	var cone: RefCounted = Art.sprite("shops/alley_light")
	if cone:
		ci.draw_texture_rect_region(cone.texture, area, Rect2(Vector2.ZERO, area.size), Color(1, 1, 1, weak / 0.15))
	else:
		_alley_light(ci, o, w, h, weak)
	if not Art.blit(ci, "shops/alley_lamp", o + Vector2(w / 2.0, 3)):
		_r(ci, o, w / 2.0 - 7, 3, 14, 6, Color("ffd890"))
	if not Art.blit(ci, "shops/alley_ground", o + Vector2(0, h - 56)):
		_alley_ground(ci, o, w, h)
	if target.is_empty():
		var awake := fmod(time, 4.0) > 0.2  # a cat watches from behind a bin
		if not Art.blit(ci, "shops/alley_cat", o + Vector2(36, h - 30), 0 if awake else 1) and awake:
			for eye in [0, 7]:
				_r(ci, o, 36 + eye, h - 30, 3, 2, Color("d8ff6a"))
		return
	var photo := Rect2(o + Vector2(w / 2.0 - 50, 20), Vector2(100, 108))
	if not Art.blit(ci, "shops/alley_photo", photo.position):
		ci.draw_rect(Rect2(photo.position + Vector2(4, 5), photo.size), Color(0, 0, 0, 0.5))
		ci.draw_rect(photo, Color("d8d0bc"))
		ci.draw_rect(photo.grow(-5), Color("4a3a4e"))
	person(ci, photo.position + Vector2(2, 6), Art.person_look(target), "idle_down", 0.0, 3, 0.0,
		Color(0.92, 0.84, 0.86))
	if not Art.blit(ci, "shops/alley_pin", photo.position + Vector2(44, -4)):
		ci.draw_rect(Rect2(photo.position + Vector2(44, -4), Vector2(12, 9)), Color("d3182c"))
	Art.draw_text(ci, o + Vector2(0, h - 31), str(target["name"]), w, Color("ffe6d8"))
	Art.draw_text(ci, o + Vector2(0, h - 17), str(target["role"]), w, Color("c8a0a8"))


static func _alley_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("120a14"))
	for row in int(h / 9):
		for x in range(-(row % 2) * 10, int(w), 21):
			var from := maxi(0, x + 1)
			_r(ci, o, from, row * 9, minf(w, x + 20) - from, 8, Color("2a141c") if (x + row) % 3 else Color("32181f"))
	_r(ci, o, 12, 0, 6, h - 20, Color("3a3a46"))
	for y in [30, 90, 140]:
		_r(ci, o, 10, y, 10, 4, Color("55556a"))


static func _alley_light(ci: CanvasItem, o: Vector2, w: float, h: float, weak: float) -> void:
	for i in 3:
		var half := 34.0 + i * 20.0
		ci.draw_colored_polygon(PackedVector2Array([o + Vector2(w / 2.0 - 5, 8), o + Vector2(w / 2.0 + 5, 8),
			o + Vector2(w / 2.0 + half, h - 12), o + Vector2(w / 2.0 - half, h - 12)]),
			Color(1.0, 0.75, 0.4, weak * 0.5))


static func _alley_ground(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, h - 18, w, 18, Color("17101c"))
	for bin in [[w - 40, 34], [w - 66, 26]]:
		_r(ci, o, bin[0], h - 14 - bin[1], 22, bin[1], Color("2f4a42"))
		_r(ci, o, bin[0] - 2, h - 18 - bin[1], 26, 5, Color("476a5c"))
		_r(ci, o, bin[0] + 6, h - 9 - bin[1], 2, bin[1] - 8, Color("203830"))


## Home: the window over the sleeping city and the bed.
static func home(ci: CanvasItem, area: Rect2, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	if not _wall(ci, "shops/home_back", area):
		_home_back(ci, o, w, h)
	for i in 14:
		var star := Vector2(24 + (i * 37) % 82, 22 + (i * 17) % 30)
		if star.distance_to(Vector2(92, 36)) < 10.0 or absf(star.x - 65.5) < 2.0:
			continue  # hidden by the moon or the window frame
		var light := Color(1, 1, 1, 0.4 + 0.5 * absf(sin(time + i)))
		if not Art.blit(ci, "shops/home_star", o + star, 0, light):
			_r(ci, o, star.x, star.y, 1, 1, light)
	if not Art.blit(ci, "shops/home_floor", o + Vector2(0, h - 30)):
		_r(ci, o, 0, h - 30, w, 30, Color("4a2c3e"))
	person(ci, o + Vector2(w - 98, h - 112), Art.hero_look(), "idle_down", time, 3, 2.0)
	if not Art.blit(ci, "shops/home_bed", o + Vector2(0, h - 56)):
		_home_bed(ci, o, h)
	var lift := fmod(time, 2.0) * 8.0
	Art.draw_text(ci, o + Vector2(44, h - 58 - lift), "z", 14, Color(1, 1, 1, 0.8 - lift / 24.0))


## The wall with the window over the sleeping city.
static func _home_back(ci: CanvasItem, o: Vector2, w: float, h: float) -> void:
	_r(ci, o, 0, 0, w, h, Color("2c2450"))
	_r(ci, o, 18, 16, 96, 76, Color("cfd6ff"))
	_r(ci, o, 21, 19, 90, 70, Color("10143a"))
	ci.draw_circle(o + Vector2(92, 36), 9, Color("ffeec0"))
	ci.draw_circle(o + Vector2(88, 33), 8, Color("10143a"))
	for i in 6:
		var tall := 14 + (i * 23) % 24
		_r(ci, o, 21 + i * 15, 89 - tall, 13, tall, Color("070a20"))
		_r(ci, o, 24 + i * 15, 93 - tall, 2, 2, Color("ffd166"))
	_r(ci, o, 65, 19, 2, 70, Color("cfd6ff"))


static func _home_bed(ci: CanvasItem, o: Vector2, h: float) -> void:
	_r(ci, o, 8, h - 54, 10, 40, Color("7a4a2e"))
	_r(ci, o, 14, h - 42, 92, 24, Color("d85a6a"))
	_r(ci, o, 14, h - 42, 92, 4, Color("f2909c"))
	_r(ci, o, 18, h - 50, 24, 10, Color("f6f3e6"))
