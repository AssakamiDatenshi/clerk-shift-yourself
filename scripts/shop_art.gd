extends RefCounted
## The pictures in the windows of the night street: PNG pieces of assets/sprites/shops and
## the people, put together into the given area.

const Staff := preload("res://scripts/staff.gd")


## The top part of a tall picture, cut to the size of the area.
static func _wall(ci: CanvasItem, sprite_name: String, area: Rect2) -> void:
	var picture: RefCounted = Art.sprite(sprite_name)
	if picture:
		ci.draw_texture_rect_region(picture.texture, area, Rect2(Vector2.ZERO, area.size))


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
	_wall(ci, "shops/bar_back", area)
	var glow := 0.75 + 0.25 * sin(time * 5.0)
	Art.draw_text(ci, o + Vector2(0, 22), sign, w, Color("ff3ea5").lerp(Color.WHITE, 0.25 * glow), 22)
	var list := Staff.alive(GameState.level())
	if not list.is_empty():
		person(ci, o + Vector2(w - 106, h - 106), Art.person_look(list[list.size() - 1]), "talk", time, 3, 5.0)
	person(ci, o + Vector2(14, h - 106), Art.hero_look(), "drink", time, 3)
	Art.blit(ci, "shops/bar_counter", o + Vector2(0, h - 54))


## The pharmacy counter: shelves of boxes, a green cross and the three medicines. selected:
## the line under the cursor; taken: which medicines are already bought.
static func pharmacy(ci: CanvasItem, area: Rect2, selected: int, taken: Array, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	_wall(ci, "shops/pharmacy_back", area)
	var glow := 0.75 + 0.25 * sin(time * 4.0)
	var sign_at := o + Vector2(w / 2.0 - 12, 4)
	Art.blit(ci, "shops/pharmacy_cross", sign_at)
	Art.blit(ci, "shops/pharmacy_cross", sign_at, 1, Color(1, 1, 1, 0.2 * glow))
	Art.blit(ci, "shops/pharmacy_counter", o + Vector2(0, h - 46))
	var colors := [Color("7ab8ff"), Color("ff7a5a"), Color("ffd23f")]
	for i in 3:
		var chosen: bool = selected == i
		var lift := roundf(4.0 + sin(time * 6.0) * 2.0) if chosen else 0.0
		var at := Vector2(w / 2.0 - 78 + i * 60, h - 94 - lift)
		if chosen:
			Art.blit(ci, "shops/pharmacy_halo", o + at + Vector2(18, 28), 0, Color(colors[i], 0.2))
		Art.blit(ci, "shops/pharmacy_med", o + at, i)
		if taken[i]:
			Art.blit(ci, "shops/pharmacy_taken", o + at + Vector2(24, 42))


## The diner: a menu board, the hero at the counter and a hot plate in front of him.
static func diner(ci: CanvasItem, area: Rect2, time: float, sign: String) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	_wall(ci, "shops/diner_back", area)
	var glow := 0.75 + 0.25 * sin(time * 5.0)
	Art.draw_text(ci, o + Vector2(0, 21), sign, w, Color("ff9f45").lerp(Color.WHITE, 0.3 * glow))
	person(ci, o + Vector2(24, h - 128), Art.hero_look(), "drink", time, 3)
	var plate := Vector2(w / 2.0 + 20, h - 46)
	Art.blit(ci, "shops/diner_counter", o + Vector2(0, h - 60))
	for i in 4:
		var rise := fposmod(time * 14.0 + i * 8.0, 30.0)
		var at := Vector2(plate.x - 16 + i * 8 + roundf(sin(time * 2.0 + i) * 2.0), plate.y - 10 - rise)
		Art.blit(ci, "shops/steam", (o + at).round(), 0, Color(1, 1, 1, 0.5 * (1.0 - rise / 30.0)))


## The hero's business card as it would look with the shown paper, font and embossing.
static func card(ci: CanvasItem, area: Rect2, values: Dictionary, name_text: String, position_text: String,
		time: float) -> void:
	var o := area.position
	_wall(ci, "shops/card_back", area)
	var font: int = values["font"]
	var emboss: int = values["emboss"]
	var size := Vector2(area.size.x - 24, 108)
	var at := o + ((area.size - size) / 2.0).round()
	Art.blit(ci, "shops/card_paper", at, values["paper"])
	var ink: Color = [Color("33333c"), Color("2a2018"), Color("141a3a")][font]
	var gold := Color("c89018")
	if emboss >= 1:
		Art.blit(ci, "shops/card_emboss", at, emboss - 1)
	var align := HORIZONTAL_ALIGNMENT_LEFT if font == 0 else HORIZONTAL_ALIGNMENT_CENTER
	var big := Art.text_width(name_text, 22) <= size.x - 28
	var type := Art.font()
	var name_size := Art.text_size(22 if big and font > 0 else 11)
	if emboss == 2:
		ci.draw_string(type, at + Vector2(15, 47), name_text, align, size.x - 28, name_size, Color("f4d060"))
		ink = Color("6a4a08")
	ci.draw_string(type, at + Vector2(14, 46), name_text, align, size.x - 28, name_size, ink)
	if font >= 1:
		Art.blit(ci, "shops/card_rule", at + Vector2(size.x / 2.0 - 30, 56), font - 1, gold if font == 2 else ink)
	ci.draw_string(type, at + Vector2(14, 74), position_text, align, size.x - 28, Art.FONT_SIZE, ink.lightened(0.2))
	if emboss == 2 and fmod(time, 1.4) < 0.4:
		glint(ci, at + Vector2(10 + int(time / 1.4) * 67 % int(size.x - 20), 8))


## A spark on gold or glass.
static func glint(ci: CanvasItem, at: Vector2) -> void:
	Art.blit(ci, "shops/spark", at)


## The barber's mirror: the hero with the look under the cursor.
static func mirror(ci: CanvasItem, area: Rect2, look: Dictionary, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	_wall(ci, "shops/mirror_back", area)
	var glass := Rect2(o + Vector2(24, 8), Vector2(w - 48, h - 30))
	Art.patch(ci, "shops/mirror_frame", glass.grow(4))
	Art.blit(ci, "shops/mirror_glare", glass.position)
	for i in 5:  # lamps round the mirror
		for x in [12.0, w - 12.0]:
			Art.blit(ci, "shops/mirror_lamp", o + Vector2(x, 20 + i * 28))
	var turns := ["idle_down", "idle_down", "idle_left", "idle_down", "idle_right"]
	person(ci, o + Vector2(w / 2.0 - 80, h - 172), look, turns[int(time / 1.5) % turns.size()], time, 5, 2.5)
	Art.blit(ci, "shops/mirror_shelf", o + Vector2(0, h - 40))


## A car on a lit podium; tier 0 is going on foot.
static func showroom(ci: CanvasItem, area: Rect2, tier: int, model: String, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	_wall(ci, "shops/showroom_back", area)
	Art.blit(ci, "shops/showroom_floor", o + Vector2(0, h - 40))
	if tier <= 0:
		person(ci, o + Vector2(w / 2.0 - 48, h - 124), Art.hero_look(), "walk_right", time, 3, 7.0)
		return
	var corner := o + Vector2(w / 2.0 - 96, h - 32)
	ci.draw_set_transform(corner, 0.0, Vector2(2, 2))
	Art.draw_car(ci, Vector2.ZERO, tier, model)
	ci.draw_set_transform(Vector2.ZERO)


## The dark passage: bricks, a pipe, bins and one weak lamp. With a person: his snapshot
## pinned under the lamp, name and role below.
static func alley(ci: CanvasItem, area: Rect2, target: Dictionary, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	_wall(ci, "shops/alley_back", area)
	var weak := 0.10 + (0.05 if fmod(time, 3.1) > 0.18 else 0.0)
	var cone: RefCounted = Art.sprite("shops/alley_light")
	if cone:
		ci.draw_texture_rect_region(cone.texture, area, Rect2(Vector2.ZERO, area.size), Color(1, 1, 1, weak / 0.15))
	Art.blit(ci, "shops/alley_lamp", o + Vector2(w / 2.0, 3))
	Art.blit(ci, "shops/alley_ground", o + Vector2(0, h - 56))
	if target.is_empty():
		var awake := fmod(time, 4.0) > 0.2  # a cat watches from behind a bin
		Art.blit(ci, "shops/alley_cat", o + Vector2(36, h - 30), 0 if awake else 1)
		return
	var photo := Rect2(o + Vector2(w / 2.0 - 50, 20), Vector2(100, 108))
	Art.blit(ci, "shops/alley_photo", photo.position)
	person(ci, photo.position + Vector2(2, 6), Art.person_look(target), "idle_down", 0.0, 3, 0.0,
		Color(0.92, 0.84, 0.86))
	Art.blit(ci, "shops/alley_pin", photo.position + Vector2(44, -4))
	Art.draw_text(ci, o + Vector2(0, h - 31), str(target["name"]), w, Color("ffe6d8"))
	Art.draw_text(ci, o + Vector2(0, h - 17), str(target["role"]), w, Color("c8a0a8"))


## Home: the window over the sleeping city and the bed.
static func home(ci: CanvasItem, area: Rect2, time: float) -> void:
	var o := area.position
	var w := area.size.x
	var h := area.size.y
	_wall(ci, "shops/home_back", area)
	for i in 14:
		var star := Vector2(24 + (i * 37) % 82, 22 + (i * 17) % 30)
		if star.distance_to(Vector2(92, 36)) < 10.0 or absf(star.x - 65.5) < 2.0:
			continue  # hidden by the moon or the window frame
		Art.blit(ci, "shops/home_star", o + star, 0, Color(1, 1, 1, 0.4 + 0.5 * absf(sin(time + i))))
	Art.blit(ci, "shops/home_floor", o + Vector2(0, h - 30))
	person(ci, o + Vector2(w - 98, h - 112), Art.hero_look(), "idle_down", time, 3, 2.0)
	Art.blit(ci, "shops/home_bed", o + Vector2(0, h - 56))
	var lift := fmod(time, 2.0) * 8.0
	Art.draw_text(ci, o + Vector2(44, h - 58 - lift), "z", 14, Color(1, 1, 1, 0.8 - lift / 24.0))
