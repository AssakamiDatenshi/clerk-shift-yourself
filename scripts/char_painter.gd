extends RefCounted
## Paints placeholder characters: 32x32 frames, big head, small body, dark outline with a
## faint light rim around it. One sheet per look: rows follow ANIMS, FRAMES columns.
##
## A look is a dictionary. Required: skin, hair, style, shirt (top garment), pants, shoes,
## tie (alpha 0 = none), glasses. Optional: female, mood, face_always, hw (half head width),
## top ("shirt", "stripes", "check", "vest", "cardigan", "jacket", "suspenders", "sweater",
## "blouse"), accent, inner, suit (hero suit id), watch (watch id), car, beard (1 moustache,
## 2 beard, 3 stubble), posture ("tired" or "confident"), desk (pose at the desk, DESK_*),
## belly, scarf, mug, pencil, earrings, badge, bowtie, headband, freckles, rolled.

const SIZE := 32
const FRAMES := 4
const ANIMS := ["idle_down", "idle_left", "idle_right", "idle_up",
	"walk_down", "walk_left", "walk_right", "walk_up",
	"carry_down", "carry_left", "carry_right", "carry_up",
	"pickup", "desk", "drink", "talk"]
const FPS := {"idle": 2.5, "walk": 8.0, "carry": 8.0, "pickup": 9.0, "desk": 6.0, "drink": 3.0, "talk": 5.0}
const OUTLINE := Color("17121f")
const RIM := Color(1.0, 0.96, 0.86, 0.26)
const PAPER := Color("f6f3e6")
const PAPER_INK := Color("9a9aa8")
const WHITE := Color("f4f4f8")
# hair styles
const BOWL := 0
const NEAT := 1
const SLICK := 2
const LONG := 3
const BALD := 4
const BUN := 5
const CURLY := 6
const MESSY := 7
const PARTED := 8
const CREW := 9
const MULLET := 10
const PERM := 11
const PONY := 12
const BOB := 13
# poses at the desk
const DESK_TYPE := 0
const DESK_PROP := 1    # chin on the hand
const DESK_READ := 2    # a sheet held up
const DESK_PHONE := 3
const DESK_WRITE := 4
const DESK_SIP := 5
const DESK_RELAX := 6   # hands behind the head
const DESK_POSES := 7
## Watches on the wrist: [strap, face].
const WRIST := {
	"watch_plastic_red": [Color("ff3b48"), Color("ffffff")],
	"watch_plastic_blue": [Color("2f8cff"), Color("ffe45c")],
	"watch_digital": [Color("101018"), Color("7dff9a")],
	"watch_calculator": [Color("6a6e80"), Color("c8e6c0")],
	"watch_steel": [Color("c3ccd9"), Color("ffffff")],
	"watch_gold": [Color("ffc928"), Color("fff6c8")],
	"watch_chrono": [Color("ffd86a"), Color("1d3f8f")],
}


## Collects rectangles; outlines are painted first so that parts merge into one silhouette.
class Brush:
	var parts: Array = []
	var details: Array = []

	func part(x: int, y: int, w: int, h: int, color: Color) -> void:
		if w > 0 and h > 0:
			parts.append([Rect2i(x, y, w, h), color])

	## Drawn on top without an outline: eyes, mouth, folds.
	func dot(x: int, y: int, w: int, h: int, color: Color) -> void:
		details.append([Rect2i(x, y, w, h), color])

	func paint(image: Image) -> void:
		for item in parts:  # a faint light rim keeps people apart from dark floors
			var rect: Rect2i = item[0]
			image.fill_rect(Rect2i(rect.position - Vector2i(2, 0), rect.size + Vector2i(4, 0)), RIM)
			image.fill_rect(Rect2i(rect.position - Vector2i(0, 2), rect.size + Vector2i(0, 4)), RIM)
			image.fill_rect(Rect2i(rect.position - Vector2i(1, 1), rect.size + Vector2i(2, 2)), RIM)
		for item in parts:
			var rect: Rect2i = item[0]
			image.fill_rect(Rect2i(rect.position - Vector2i(1, 0), rect.size + Vector2i(2, 0)), OUTLINE)
			image.fill_rect(Rect2i(rect.position - Vector2i(0, 1), rect.size + Vector2i(0, 2)), OUTLINE)
		for item in parts:
			image.fill_rect(item[0], item[1])
		for item in details:
			image.fill_rect(item[0], item[1])


static func sheet(look: Dictionary) -> Image:
	var image := Image.create_empty(SIZE * FRAMES, SIZE * ANIMS.size(), false, Image.FORMAT_RGBA8)
	for row in ANIMS.size():
		for column in FRAMES:
			image.blit_rect(frame(look, ANIMS[row], column), Rect2i(0, 0, SIZE, SIZE),
				Vector2i(column * SIZE, row * SIZE))
	return image


static func frame(look: Dictionary, anim: String, index: int) -> Image:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var parts := anim.split("_")
	var action: String = parts[0]
	var way: String = parts[1] if parts.size() > 1 else "down"
	var brush := Brush.new()
	var pose := {"action": action, "index": index, "bob": 0, "step": -1, "blink": false, "mouth": false,
		"desk": -1}
	match action:
		"idle":
			pose["bob"] = 1 if index >= 2 else 0
			pose["blink"] = index == 3
		"walk", "carry":
			pose["step"] = index
			pose["bob"] = -1 if index % 2 == 1 else 0
		"pickup":
			pose["bob"] = [0, 3, 4, 2][index]
		"desk":
			pose["desk"] = int(look.get("desk", DESK_TYPE))
			pose["bob"] = 1 if index == 2 else 0
			pose["mouth"] = pose["desk"] == DESK_PHONE and index % 2 == 1
			pose["blink"] = pose["desk"] == DESK_RELAX or (pose["desk"] == DESK_PROP and index >= 2)
		"drink":
			pose["blink"] = index == 2
		"talk":
			pose["mouth"] = index % 2 == 1
	if way == "left" or way == "right":
		_side(brush, look, pose)
	else:
		_front(brush, look, pose, way == "up")
	brush.paint(image)
	if way == "right":
		image.flip_x()
	return image


static func _half_head(look: Dictionary) -> int:
	return int(look.get("hw", 6))


# ---------------------------------------------------------------- front and back

static func _front(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var skin: Color = look["skin"]
	var pants: Color = look["pants"]
	var female: bool = look.get("female", false)
	var suit: String = look.get("suit", "")
	var bob: int = pose["bob"]
	var step: int = pose["step"]
	var action: String = pose["action"]
	var lift_left := 2 if step == 2 else 0
	var lift_right := 2 if step == 0 else 0
	var leg: Color = skin if female else pants
	b.part(12, 25, 3, 4 - lift_left, leg)
	b.part(17, 25, 3, 4 - lift_right, leg)
	if suit == "suit_start":  # trousers too short: pale socks show
		b.dot(12, 28 - lift_left, 3, 1, Color("d9d4c0"))
		b.dot(17, 28 - lift_right, 3, 1, Color("d9d4c0"))
	elif suit == "suit_pinstripe":
		b.dot(13, 25, 1, 4 - lift_left, pants.lightened(0.35))
		b.dot(18, 25, 1, 4 - lift_right, pants.lightened(0.35))
	elif suit != "":  # a crease
		b.dot(13, 26, 1, 3 - lift_left, pants.lightened(0.18))
		b.dot(18, 26, 1, 3 - lift_right, pants.lightened(0.18))
	var shoes: Color = look["shoes"]
	b.part(11, 29 - lift_left, 4, 2, shoes)
	b.part(17, 29 - lift_right, 4, 2, shoes)
	b.dot(12, 29 - lift_left, 1, 1, shoes.lightened(0.4))
	b.dot(18, 29 - lift_right, 1, 1, shoes.lightened(0.4))
	_torso_front(b, look, pose, back)
	if int(look.get("car", 0)) >= 1 and not back:
		b.dot(19, 24 + bob, 2, 2, Color("ffd23f"))
	if int(look.get("car", 0)) >= 3 and not back:
		b.dot(17, 20 + bob, 2, 1, Color("ffd23f"))
	if action == "desk":  # at the desk the hands and what they hold come in front of the face
		_front_head(b, look, pose, back)
		_front_arms(b, look, pose, back)
	else:
		_front_arms(b, look, pose, back)
		_front_head(b, look, pose, back)
	var mug: Color = look.get("mug", Color(0, 0, 0, 0))
	if action == "drink":
		var at: Vector2i = [Vector2i(22, 21), Vector2i(19, 18), Vector2i(15, 15), Vector2i(19, 18)][pose["index"]]
		_mug(b, at.x, at.y, mug if mug.a > 0.0 else Color("e63946"))
	elif mug.a > 0.0 and action in ["idle", "walk", "talk"] and not back:
		_mug(b, 6, 21 + bob, mug)
	if int(look.get("car", 0)) >= 2 and action in ["idle", "walk"]:
		var x := 23 if back else 5
		b.part(x, 25 + bob, 5, 4, Color("6a4128"))
		b.part(x + 1, 23 + bob, 3, 1, Color("3c2416"))
		b.dot(x + 2, 26 + bob, 1, 1, Color("ffd23f"))


static func _mug(b: Brush, x: int, y: int, color: Color) -> void:
	b.part(x, y, 4, 4, color)
	b.dot(x, y, 4, 1, Color("5a3a2b"))
	b.dot(x + 1, y + 2, 1, 1, color.lightened(0.5))


static func _torso_front(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var shirt: Color = look["shirt"]
	var pants: Color = look["pants"]
	var bob: int = pose["bob"]
	var y := 17 + bob
	b.part(11, y, 10, 8, shirt)
	if look.get("belly", false):
		b.part(10, y + 3, 12, 5, shirt)
	if look.get("posture", "") == "confident" or look.get("suit", "") in ["suit_charcoal", "suit_black"]:
		b.part(10, y, 12, 2, shirt)  # shoulder pads
	b.dot(11, y, 1, 7, shirt.lightened(0.22))
	b.dot(20, y, 1, 8, shirt.darkened(0.25))
	if look.get("female", false):
		b.part(10, 23 + bob, 12, 3, pants)
		b.dot(11, 23 + bob, 10, 1, pants.lightened(0.2))
	else:
		b.dot(11, 24 + bob, 10, 1, pants.darkened(0.25))
		b.dot(15, 24 + bob, 2, 1, Color("c9b27a"))
	if look.get("suit", "") != "":
		_suit_front(b, look, y, back)
	else:
		_top_front(b, look, y, back)
	if look.has("scarf"):
		b.part(11, y - 1, 10, 2, look["scarf"])
		if not back:
			b.part(18, y + 1, 2, 4, look["scarf"])


## The V of a shirt under a jacket, with an optional tie.
static func _collar(b: Brush, y: int, inner: Color, tie: Color, depth: int = 4) -> void:
	for row in depth:
		var half := maxi(1, 3 - row * 3 / depth)
		b.dot(16 - half, y + row, half * 2, 1, inner)
	if tie.a > 0.0:
		b.dot(15, y, 2, depth + 2, tie)
		b.dot(15, y, 2, 1, tie.darkened(0.35))
		b.dot(15, y + 2, 1, 1, tie.lightened(0.3))


static func _lapels(b: Brush, y: int, color: Color) -> void:
	for row in 4:
		var half := maxi(1, 3 - row * 3 / 4)
		b.dot(15 - half, y + row, 1, 1, color)
		b.dot(16 + half, y + row, 1, 1, color)


static func _top_front(b: Brush, look: Dictionary, y: int, back: bool) -> void:
	var shirt: Color = look["shirt"]
	var tie: Color = look["tie"]
	var accent: Color = look.get("accent", shirt.darkened(0.3))
	var inner: Color = look.get("inner", WHITE)
	match look.get("top", "shirt"):
		"stripes":
			for x in [12, 14, 17, 19]:
				b.dot(x, y + 1, 1, 6, accent)
		"check":
			for x in [12, 15, 18]:
				b.dot(x, y, 1, 7, accent)
			for row in [2, 5]:
				b.dot(11, y + row, 10, 1, accent)
		"vest":  # a sweater vest over a shirt: sleeves and the V stay light
			b.dot(11, y, 2, 3, inner)
			b.dot(19, y, 2, 3, inner)
			b.dot(11, y + 5, 10, 1, accent)
		"cardigan":
			if not back:
				b.dot(14, y, 4, 7, inner)
				b.dot(13, y, 1, 7, accent)
				b.dot(18, y, 1, 7, accent)
				for row in [2, 4, 6]:
					b.dot(13, y + row, 1, 1, Color("f2d9a0"))
		"jacket":
			if not back:
				_collar(b, y, inner, tie)
				_lapels(b, y, accent)
				b.dot(15, y + 6, 1, 1, accent.lightened(0.5))
			else:
				b.dot(15, y + 2, 2, 5, shirt.darkened(0.22))
			b.dot(11, y + 5, 3, 1, accent)
			return
		"suspenders":
			b.dot(12, y, 2, 7, accent)
			b.dot(18, y, 2, 7, accent)
			b.dot(12, y + 5, 2, 1, Color("ffd23f"))
			b.dot(18, y + 5, 2, 1, Color("ffd23f"))
		"sweater":  # a high neck and a pattern band
			b.dot(13, y - 1, 6, 2, shirt.darkened(0.18))
			for x in range(11, 21, 2):
				b.dot(x, y + 3, 1, 1, accent)
				b.dot(x + 1, y + 4, 1, 1, accent)
			return
		"blouse":
			if not back:
				b.dot(14, y, 4, 1, look["skin"])
				b.dot(15, y + 1, 2, 1, look["skin"])
				b.dot(13, y, 1, 2, inner)
				b.dot(18, y, 1, 2, inner)
				b.dot(15, y + 3, 2, 1, accent)
				b.dot(15, y + 5, 2, 1, accent)
			b.dot(11, y + 6, 10, 1, accent)
			return
	if back:
		b.dot(15, y + 1, 2, 6, shirt.darkened(0.18))
		return
	b.dot(13, y, 6, 1, inner)
	b.dot(14, y + 1, 4, 1, inner)
	if look.get("bowtie", false):
		b.dot(13, y, 2, 2, tie)
		b.dot(17, y, 2, 2, tie)
		b.dot(15, y, 2, 1, tie.darkened(0.3))
	elif tie.a > 0.0:
		b.dot(15, y, 2, 6, tie)
		b.dot(15, y + 5, 2, 1, tie.darkened(0.3))
	if look.get("badge", false):
		b.dot(18, y + 3, 2, 2, Color("ffffff"))
		b.dot(18, y + 3, 2, 1, Color("e63946"))


## The nine suits of the hero, each recognisable by its own cut and cloth.
static func _suit_front(b: Brush, look: Dictionary, y: int, back: bool) -> void:
	var suit: String = look["suit"]
	var cloth: Color = look["shirt"]
	var tie: Color = look["tie"]
	var inner: Color = look.get("inner", WHITE)
	var dark := cloth.darkened(0.35)
	var light := cloth.lightened(0.25)
	match suit:  # cloth first: it shows on the back too
		"suit_corduroy":
			for x in [12, 14, 17, 19]:
				b.dot(x, y + 1, 1, 7, cloth.darkened(0.22))
		"suit_pinstripe":
			for x in [12, 14, 17, 19]:
				b.dot(x, y + 1, 1, 7, Color("b9c4f0"))
	if back:
		b.dot(15, y + 2, 2, 6, dark)
		if suit == "suit_start":
			b.dot(12, y + 4, 3, 3, Color("6f7a44"))  # a patch
		elif suit == "suit_burgundy":
			b.dot(13, y + 5, 6, 1, Color("d6a448"))
		return
	match suit:
		"suit_start":  # baggy, a crooked short tie, a patch pocket and a pen
			b.part(10, y + 5, 12, 3, cloth)
			b.dot(13, y, 6, 1, inner)
			b.dot(14, y + 1, 4, 2, inner)
			b.dot(15, y + 1, 2, 2, tie)
			b.dot(16, y + 3, 2, 2, tie)
			b.dot(12, y + 5, 3, 1, dark)
			b.dot(18, y + 2, 2, 1, dark)
			b.dot(19, y, 1, 2, Color("3a6ad8"))
			b.dot(16, y + 6, 1, 1, Color("3c3420"))
		"suit_grey":
			_collar(b, y, inner, tie)
			_lapels(b, y, dark)
			b.dot(15, y + 6, 1, 1, Color("2a2c38"))
			b.dot(12, y + 5, 2, 1, dark)
			b.dot(18, y + 5, 2, 1, dark)
		"suit_corduroy":  # a beige roll neck and leather buttons
			for row in 4:
				var half := maxi(1, 3 - row * 3 / 4)
				b.dot(16 - half, y + row, half * 2, 1, inner)
			b.dot(13, y - 1, 6, 2, inner)
			b.dot(14, y + 1, 4, 1, inner.darkened(0.18))
			_lapels(b, y, Color("5c3a1e"))
			b.dot(15, y + 5, 2, 1, Color("3c2416"))
			b.dot(12, y + 5, 2, 2, Color("5c3a1e"))
		"suit_navy":
			_collar(b, y, inner, tie)
			_lapels(b, y, light)
			b.dot(18, y + 2, 2, 1, WHITE)
			b.dot(15, y + 6, 1, 1, Color("dfe6ff"))
		"suit_pinstripe":
			_collar(b, y, inner, tie)
			_lapels(b, y, dark)
			b.dot(18, y + 2, 2, 1, Color("ffd23f"))
			b.dot(15, y + 6, 1, 1, Color("151722"))
		"suit_charcoal":  # double-breasted: an overlapping front with two rows of buttons
			_collar(b, y, inner, tie, 3)
			_lapels(b, y, light)
			b.dot(14, y + 3, 4, 5, cloth)
			b.dot(18, y + 3, 1, 5, dark)
			for row in [3, 5]:
				b.dot(13, y + row, 1, 1, Color("ffd86a"))
				b.dot(17, y + row, 1, 1, Color("ffd86a"))
		"suit_burgundy":  # an open jacket over a golden waistcoat
			b.dot(13, y + 2, 6, 5, Color("d6a448"))
			_collar(b, y, inner, tie, 3)
			_lapels(b, y, light)
			b.dot(12, y + 3, 1, 5, light)
			b.dot(19, y + 3, 1, 5, light)
			for row in [4, 6]:
				b.dot(15, y + row, 1, 1, Color("5a1626"))
		"suit_black":  # a slim black suit: wide white front, thin red tie, satin lapels
			_collar(b, y, Color("ffffff"), Color(0, 0, 0, 0), 5)
			b.dot(15, y + 1, 1, 6, tie)
			b.dot(15, y, 2, 1, tie)
			_lapels(b, y, Color("5b5878"))
			b.dot(18, y + 2, 2, 1, Color("ffffff"))
		"suit_white":  # resort: open turquoise shirt, a gold chain, pushed-up sleeves
			_collar(b, y, inner, Color(0, 0, 0, 0), 5)
			b.dot(15, y, 2, 2, look["skin"])
			b.dot(14, y + 1, 1, 1, Color("ffc928"))
			b.dot(17, y + 1, 1, 1, Color("ffc928"))
			b.dot(15, y + 2, 2, 1, Color("ffc928"))
			_lapels(b, y, Color("c4bda6"))
			b.dot(18, y + 3, 2, 1, Color("ff5d9e"))
			b.dot(15, y + 6, 1, 1, Color("c4bda6"))


## A watch on the wrist: a band that stands out of the arm with its face in the middle.
static func _watch(b: Brush, look: Dictionary, x: int, y: int) -> void:
	var id: String = look.get("watch", "")
	if not WRIST.has(id):
		return
	var colors: Array = WRIST[id]
	var wide := 4 if id in ["watch_calculator", "watch_chrono"] else 3
	b.part(x, y - 1, wide, 3, colors[0])
	b.dot(x + 1, y - 1, 2, 2, colors[1])
	if id == "watch_calculator":
		b.dot(x + 2, y, 1, 1, Color("e2352f"))
	elif id == "watch_chrono":
		b.dot(x + 2, y - 1, 1, 1, Color("ffffff"))


static func _front_arms(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var sleeve: Color = (look["shirt"] as Color).darkened(0.14)
	if look.get("top", "") == "vest":
		sleeve = (look.get("inner", WHITE) as Color).darkened(0.1)
	var skin: Color = look["skin"]
	var bob: int = pose["bob"]
	var step: int = pose["step"]
	var index: int = pose["index"]
	var wide: int = 1 if look.get("belly", false) else 0
	var xl := 9 - wide     # the arm on the left of the picture
	var xr := 21 + wide    # the one on the right: the hero wears his watch there
	var watch_right := xr if not back else xl - 1
	var length := 3 if look.get("rolled", false) or look.get("suit", "") == "suit_white" else 6
	match pose["action"]:
		"raise":  # one arm up, holding something beside the head (the finale)
			var hand: Vector2i = [Vector2i(25, 20), Vector2i(25, 14), Vector2i(25, 8)][index]
			b.part(9, 17, 2, length, sleeve)
			b.part(9, 23, 2, 2, skin)
			for step_up in 5:
				var at := Vector2(21, 17).lerp(Vector2(hand), step_up / 5.0).round()
				b.part(int(at.x), int(at.y), 2, 3, sleeve)
			b.part(hand.x, hand.y, 3, 3, skin)
		"carry":
			if back:
				b.part(xl, 17 + bob, 2, 5, sleeve)
				b.part(xr, 17 + bob, 2, 5, sleeve)
				b.part(7, 19 + bob, 2, 4, PAPER)
				b.part(23, 19 + bob, 2, 4, PAPER)
				_watch(b, look, watch_right, 20 + bob)
				return
			b.part(xl, 17 + bob, 2, 4, sleeve)
			b.part(xr, 17 + bob, 2, 4, sleeve)
			b.part(12, 19 + bob, 8, 6, PAPER)
			b.dot(13, 20 + bob, 6, 1, PAPER_INK)
			b.dot(13, 22 + bob, 5, 1, PAPER_INK)
			b.part(10, 22 + bob, 3, 2, skin)
			b.part(19, 22 + bob, 3, 2, skin)
			_watch(b, look, xr, 20 + bob)
		"pickup":
			var reach: int = [0, 2, 3, 1][index]
			b.part(xl, 17 + bob, 2, 5 + reach, sleeve)
			b.part(xr, 17 + bob, 2, 5 + reach, sleeve)
			if index > 0:
				var y: int = [0, 25, 26, 20][index]
				b.part(12, y, 8, 4, PAPER)
				b.dot(13, y + 1, 6, 1, PAPER_INK)
				b.part(10, y + 1, 2, 2, skin)
				b.part(20, y + 1, 2, 2, skin)
			else:
				b.part(xl, 22, 2, 2, skin)
				b.part(xr, 22, 2, 2, skin)
			_watch(b, look, xr, mini(24, 20 + bob + reach))
		"desk":
			_desk_arms(b, look, pose, sleeve, skin)
		_:
			var swing_left := 0
			var swing_right := 0
			if step == 0:
				swing_left = -1
				swing_right = 1
			elif step == 2:
				swing_left = 1
				swing_right = -1
			b.part(xl, 17 + bob + swing_left, 2, length, sleeve)
			if length < 6:
				b.part(xl, 20 + bob + swing_left, 2, 3, skin)
			b.part(xl, 23 + bob + swing_left, 2, 2, skin)
			if back:
				_watch(b, look, watch_right, 21 + bob + swing_left)
			var raised: bool = pose["action"] == "drink" or (pose["action"] == "talk" and index in [1, 2])
			if raised:
				b.part(xr, 17 + bob, 2, 3, sleeve)
				if pose["action"] == "talk":
					b.part(23 + wide, 17 + bob, 2, 2, skin)
					_watch(b, look, xr, 19 + bob)
			else:
				b.part(xr, 17 + bob + swing_right, 2, length, sleeve)
				if length < 6:
					b.part(xr, 20 + bob + swing_right, 2, 3, skin)
				b.part(xr, 23 + bob + swing_right, 2, 2, skin)
				if not back:
					_watch(b, look, xr, 21 + bob + swing_right)


static func _desk_arms(b: Brush, look: Dictionary, pose: Dictionary, sleeve: Color, skin: Color) -> void:
	var bob: int = pose["bob"]
	var index: int = pose["index"]
	var left := -1 if index == 0 else 0
	var right := -1 if index == 2 else 0
	var y := 17 + bob
	match int(pose["desk"]):
		DESK_PROP:  # the chin rests on one hand, the other taps
			b.part(9, y, 2, 4, sleeve)
			b.part(11, 20 + bob + left, 3, 2, skin)
			b.part(22, y, 2, 4, sleeve)
			b.part(20, y - 1, 3, 2, sleeve)
			b.part(19, 14 + bob, 3, 3, skin)
		DESK_READ:  # a report held up, the eyes just over it
			var up := 1 if index >= 2 else 0
			b.part(9, y, 2, 4, sleeve)
			b.part(21, y, 2, 4, sleeve)
			b.part(11, 16 + up, 10, 7, PAPER)
			for row in 3:
				b.dot(12, 18 + up + row * 2, 8 - (row + index) % 3, 1, PAPER_INK)
			b.part(9, 19 + up, 3, 2, skin)
			b.part(20, 19 + up, 3, 2, skin)
		DESK_PHONE:
			b.part(9, y, 2, 4, sleeve)
			b.part(11, 20 + bob + left, 3, 2, skin)
			b.part(22, 15 + bob, 2, 6, sleeve)
			b.part(22, 12 + bob, 2, 3, skin)
			b.part(21, 9 + bob, 3, 3, Color("23202c"))
			b.part(20, 15 + bob, 3, 2, Color("23202c"))
			b.part(23, 11 + bob, 1, 4, Color("23202c"))
		DESK_WRITE:
			var slide: int = [0, 1, 2, 1][index]
			b.part(9, y, 2, 4, sleeve)
			b.part(21, y, 2, 4, sleeve)
			b.part(12, 21, 8, 3, PAPER)
			b.dot(13, 22, 3 + slide, 1, PAPER_INK)
			b.part(10, 21, 3, 2, skin)
			b.part(17 + slide, 20, 3, 2, skin)
			b.part(19 + slide, 18, 1, 2, Color("2f6fd8"))
		DESK_SIP:  # types, then takes a sip
			b.part(9, y, 2, 4, sleeve)
			b.part(11, 20 + bob + left, 3, 2, skin)
			b.part(21, y, 2, 4, sleeve)
			var color: Color = look.get("mug", Color("e63946"))
			if color.a <= 0.0:
				color = Color("e63946")
			if index >= 2:
				_mug(b, 17, 15, color)
				b.part(20, 17, 2, 2, skin)
			else:
				b.part(18, 20 + bob + right, 3, 2, skin)
				_mug(b, 23, 19, color)
		DESK_RELAX:  # hands behind the head, elbows out
			b.part(8, 15 + bob, 2, 4, sleeve)
			b.part(22, 15 + bob, 2, 4, sleeve)
			b.part(6, 12 + bob, 2, 4, sleeve)
			b.part(24, 12 + bob, 2, 4, sleeve)
			b.part(7, 10 + bob, 2, 2, skin)
			b.part(23, 10 + bob, 2, 2, skin)
		_:
			b.part(9, y, 2, 4, sleeve)
			b.part(21, y, 2, 4, sleeve)
			b.part(11, 20 + bob + left, 3, 2, skin)
			b.part(18, 20 + bob + right, 3, 2, skin)
			_watch(b, look, 21, 19 + bob)


static func _front_head(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	var style: int = look["style"]
	var hw := _half_head(look)
	var left := 16 - hw
	var right := 16 + hw
	var posture: String = look.get("posture", "")
	var y: int = pose["bob"]
	if posture == "tired" and pose["action"] in ["idle", "walk", "carry", "desk", "drink"]:
		y += 1  # the head hangs
	var face_always: bool = look.get("face_always", false)
	var female: bool = look.get("female", false)
	b.part(left + 1, 6 + y, hw * 2 - 2, 11, skin)
	b.part(left, 7 + y, hw * 2, 9, skin)
	if back and not face_always:
		_hair_back(b, hair, style, y, skin, left, right)
		return
	var eyes := [12, 18] if hw < 7 else [11, 19]
	if back:
		# looking back over the shoulder, so that the face still reads
		b.dot(left, 7 + y, hw - 1, 9, hair if style != BALD else skin.darkened(0.08))
		b.dot(left + 1, 16 + y, 3, 1, hair.darkened(0.2))
		_eye(b, eyes[1], 11 + y, pose["blink"])
		b.dot(18, 14 + y, 2, 1, Color("7a3b3b"))
		_glasses(b, int(look["glasses"]), eyes[1], 11 + y)
		_hair_front(b, hair, style, y, left, right)
		b.dot(left, 6 + y, hw, 3, hair if style != BALD else skin)
		return
	b.dot(left + 1, 16 + y, hw * 2 - 2, 1, skin.darkened(0.16))
	b.dot(right - 1, 10 + y, 1, 5, skin.darkened(0.12))
	_hair_front(b, hair, style, y, left, right)
	var mood: String = look.get("mood", "neutral")
	var tired: bool = posture == "tired"
	var glasses := int(look["glasses"])
	for x: int in eyes:
		_eye(b, x, 11 + y, pose["blink"])
		if tired:
			if glasses == 0 and not pose["blink"]:
				b.dot(x, 11 + y, 2, 1, skin.darkened(0.22))  # heavy lids
			b.dot(x, 13 + y, 2, 1, skin.darkened(0.28).lerp(Color("7a5a8a"), 0.3))
		if female:
			b.dot(x - 1 if x < 16 else x + 2, 11 + y, 1, 1, Color("241520"))  # lashes
	var brow := hair.darkened(0.2)
	var lips := Color("b8434f") if female else Color("7a3b3b")
	var l: int = eyes[0]
	var r: int = eyes[1]
	var brows := glasses != 1 and glasses != 3
	match mood:
		"smile":
			if brows:
				b.dot(l, 9 + y, 2, 1, brow)
				b.dot(r, 9 + y, 2, 1, brow)
			b.dot(14, 15 + y, 4, 1, Color("8c2f39"))
			b.dot(13, 14 + y, 1, 1, Color("8c2f39"))
			b.dot(18, 14 + y, 1, 1, Color("8c2f39"))
			b.dot(15, 14 + y, 2, 1, Color("ffffff"))
			b.dot(left + 1, 13 + y, 1, 1, Color("f08a8a"))
			b.dot(right - 2, 13 + y, 1, 1, Color("f08a8a"))
		"stern":
			if brows:
				b.dot(l, 9 + y, 1, 1, brow)
				b.dot(l + 1, 10 + y, 2, 1, brow)
				b.dot(r + 1, 9 + y, 1, 1, brow)
				b.dot(r - 1, 10 + y, 2, 1, brow)
			b.dot(14, 15 + y, 4, 1, Color("6b3030"))
		"tired":
			if brows:
				b.dot(l, 9 + y, 1, 1, brow)
				b.dot(r + 1, 9 + y, 1, 1, brow)
			b.dot(15, 15 + y, 2, 1, Color("6b3030"))
		"chatty":
			if brows:
				b.dot(l, 9 + y, 2, 1, brow)
			b.dot(15, 14 + y, 2, 2, Color("6b2330"))
		"smug":  # one brow up, a crooked smile
			if brows:
				b.dot(l, 10 + y, 2, 1, brow)
				b.dot(r, 9 + y, 2, 1, brow)
			b.dot(14, 15 + y, 3, 1, Color("7a2f39"))
			b.dot(17, 14 + y, 1, 1, Color("7a2f39"))
		"grumpy":
			if brows:
				b.dot(l, 10 + y, 2, 1, brow)
				b.dot(r, 10 + y, 2, 1, brow)
			b.dot(14, 15 + y, 4, 1, lips)
			b.dot(13, 16 + y, 1, 1, lips)
			b.dot(18, 16 + y, 1, 1, lips)
		_:
			if tired:
				b.dot(14, 15 + y, 3, 1, lips)
			else:
				b.dot(15, 14 + y, 2, 1, lips)
	if look.get("freckles", false):
		for x in [left + 2, left + 3, right - 4, right - 3]:
			b.dot(x, 13 + y + x % 2, 1, 1, skin.darkened(0.25))
	match int(look.get("beard", 0)):
		1:
			b.dot(13, 14 + y, 6, 1, hair)
			b.dot(13, 15 + y, 1, 1, hair)
			b.dot(18, 15 + y, 1, 1, hair)
		2:
			b.part(left + 1, 14 + y, hw * 2 - 2, 4, hair)
			b.dot(left + 2, 13 + y, 2, 1, hair)
			b.dot(right - 4, 13 + y, 2, 1, hair)
			b.dot(14, 15 + y, 4, 1, Color("8c3f45"))
		3:
			for x in range(left + 1, right - 1):
				b.dot(x, 14 + y + (x % 2) * 2, 1, 1, skin.darkened(0.3))
	if pose["mouth"]:
		b.dot(15, 14 + y, 2, 2, Color("3a1218"))
	for x: int in eyes:
		_glasses(b, glasses, x, 11 + y)
	if glasses > 0:
		var bridge: Color = {1: Color("2b1f33"), 2: Color("8d93a8"), 3: Color("07060c"), 4: Color("8a3a2a"),
			5: Color("d6a42c")}[glasses]
		b.dot(eyes[0] + 3, 11 + y if glasses != 5 else 10 + y, eyes[1] - eyes[0] - 4, 1, bridge)
	if look.get("earrings", false):
		b.dot(left, 14 + y, 1, 2, Color("ffd23f"))
		b.dot(right - 1, 14 + y, 1, 2, Color("ffd23f"))
	if look.get("pencil", false):
		b.part(right, 8 + y, 1, 5, Color("ffcf33"))
		b.dot(right, 8 + y, 1, 1, Color("e86a8a"))
	if look.has("headband"):
		b.dot(left, 7 + y, hw * 2, 2, look["headband"])


static func _eye(b: Brush, x: int, y: int, closed: bool) -> void:
	if closed:
		b.dot(x, y + 1, 2, 1, Color("2a1d2a"))
	else:
		b.dot(x, y, 2, 2, Color("1b1424"))
		b.dot(x, y, 1, 1, Color("ffffff"))


## kind: 0 none, 1 thick, 2 thin, 3 black shades, 4 round, 5 designer (gold, tinted).
## x, y: top-left of the 2x2 eye.
static func _glasses(b: Brush, kind: int, x: int, y: int) -> void:
	match kind:
		0:
			return
		3:
			b.dot(x - 1, y - 1, 4, 3, Color("07060c"))
			b.dot(x, y - 1, 1, 1, Color("8fa4e0"))
			return
		5:  # a tinted lens under a gold bar
			b.dot(x - 1, y, 4, 2, Color("7a3f6a"))
			b.dot(x - 1, y - 1, 4, 1, Color("ffd23f"))
			b.dot(x, y + 2, 2, 1, Color("d6a42c"))
			b.dot(x, y, 1, 1, Color("ffd7ef"))
			b.dot(x + 1, y + 1, 1, 1, Color("2a0f24"))
			return
	var rim: Color = {1: Color("2b1f33"), 2: Color("8d93a8"), 4: Color("8a3a2a")}[kind]
	if kind == 1:  # pale lenses, so the eyes stay readable behind thick frames
		b.dot(x, y, 2, 2, Color("dff4ff"))
		b.dot(x + (1 if x < 15 else 0), y + 1, 1, 1, Color("1b1424"))
	if kind == 4:
		b.dot(x, y - 1, 2, 1, rim)
		b.dot(x, y + 2, 2, 1, rim)
	else:
		b.dot(x - 1, y - 1, 4, 1, rim)
		b.dot(x - 1, y + 2, 4, 1, rim)
	b.dot(x - 1, y, 1, 2, rim)
	b.dot(x + 2, y, 1, 2, rim)
	if kind == 1:
		b.dot(x, y - 2, 2, 1, rim)


## left and right are the edges of the head (right is the first column beyond it).
static func _hair_front(b: Brush, hair: Color, style: int, y: int, left: int, right: int) -> void:
	var shine := hair.lightened(0.35)
	var w := right - left
	match style:
		BOWL:  # the pudding bowl: a round dome and a ruler-straight fringe
			b.part(left + 2, 3 + y, w - 4, 1, hair)
			b.part(left, 4 + y, w, 5, hair)
			b.part(left - 1, 6 + y, w + 2, 3, hair)
			b.part(left - 1, 9 + y, 2, 4, hair)
			b.part(right - 1, 9 + y, 2, 4, hair)
			b.dot(left + 2, 4 + y, w - 8, 1, shine)
			b.dot(left + 1, 5 + y, 2, 1, shine)
			b.dot(left + 1, 8 + y, w - 2, 1, hair.darkened(0.25))
		NEAT:
			b.part(left, 4 + y, w, 4, hair)
			b.part(left, 7 + y, 2, 4, hair)
			b.part(right - 2, 7 + y, 2, 3, hair)
			b.dot(left + 2, 8 + y, 4, 1, hair)
			b.dot(left + 3, 5 + y, 4, 1, shine)
		SLICK:  # combed straight back, a high shine
			b.part(left + 1, 3 + y, w - 1, 4, hair)
			b.part(left, 5 + y, 2, 5, hair)
			b.part(right - 2, 6 + y, 2, 4, hair)
			b.dot(left + 3, 4 + y, w - 6, 1, shine)
			b.dot(left + 5, 6 + y, w - 7, 1, shine)
			b.dot(left + 2, 6 + y, 2, 1, hair.darkened(0.3))
		LONG:
			b.part(left, 4 + y, w, 4, hair)
			b.part(left - 2, 6 + y, 3, 13, hair)
			b.part(right - 1, 6 + y, 3, 13, hair)
			b.dot(left + 1, 8 + y, 5, 1, hair)
			b.dot(left + 3, 5 + y, 4, 1, shine)
		BALD:
			b.part(left - 1, 9 + y, 2, 4, hair)
			b.part(right - 1, 9 + y, 2, 4, hair)
			b.dot(left + 4, 5 + y, 1, 2, hair)
			b.dot(left + 7, 5 + y, 1, 2, hair)
			b.dot(left + 2, 7 + y, 2, 1, Color(1, 1, 1, 1))
		BUN:
			b.part(left + 3, 1 + y, w - 6, 4, hair)
			b.part(left, 4 + y, w, 4, hair)
			b.part(left - 1, 7 + y, 2, 6, hair)
			b.part(right - 1, 7 + y, 2, 6, hair)
			b.dot(left + 4, 2 + y, 2, 1, shine)
		CURLY:
			b.part(left, 3 + y, w, 5, hair)
			b.part(left - 2, 5 + y, 3, 7, hair)
			b.part(right - 1, 5 + y, 3, 7, hair)
			for x in [left + 1, left + 5, left + 9]:
				b.part(x, 2 + y, 2, 2, hair)
				b.dot(x, 4 + y, 1, 1, shine)
		PARTED:  # a side parting with a sweep to one side
			b.part(left, 4 + y, w, 4, hair)
			b.part(left + 4, 3 + y, w - 5, 2, hair)
			b.part(left - 1, 6 + y, 2, 5, hair)
			b.part(right - 1, 6 + y, 2, 4, hair)
			b.dot(left + 3, 4 + y, 1, 3, hair.darkened(0.45))
			b.dot(left + 5, 8 + y, 5, 1, hair)
			b.dot(left + 5, 5 + y, 4, 1, shine)
		CREW:
			b.part(left + 1, 5 + y, w - 2, 2, hair)
			b.dot(left, 7 + y, w, 1, hair)
			b.dot(left, 8 + y, 1, 3, hair)
			b.dot(right - 1, 8 + y, 1, 3, hair)
			b.dot(left + 3, 5 + y, w - 7, 1, shine)
		MULLET:  # short on top, long at the neck
			b.part(left + 1, 3 + y, w - 2, 5, hair)
			b.part(left, 5 + y, 2, 5, hair)
			b.part(right - 2, 5 + y, 2, 5, hair)
			b.part(left - 2, 12 + y, 3, 8, hair)
			b.part(right - 1, 12 + y, 3, 8, hair)
			for x in [left + 2, left + 5, left + 8]:
				b.dot(x, 4 + y, 2, 1, shine)
		PERM:  # a very big eighties perm
			b.part(left, 2 + y, w, 6, hair)
			b.part(left - 3, 4 + y, 4, 12, hair)
			b.part(right - 1, 4 + y, 4, 12, hair)
			b.part(left + 2, 1 + y, w - 4, 2, hair)
			for spot in [[left - 2, 6], [left - 1, 11], [left + 3, 4], [left + 8, 3], [right, 8], [right + 1, 13]]:
				b.dot(spot[0], spot[1] + y, 2, 1, shine)
		PONY:
			b.part(left, 4 + y, w, 4, hair)
			b.part(left, 7 + y, 2, 4, hair)
			b.part(right - 2, 7 + y, 2, 3, hair)
			b.part(right, 5 + y, 3, 4, hair)
			b.part(right + 1, 9 + y, 3, 7, hair)
			b.dot(right, 6 + y, 1, 2, Color("ff5d73"))
			b.dot(left + 3, 5 + y, 5, 1, shine)
		BOB:  # a sharp bob with a straight edge
			b.part(left, 4 + y, w, 5, hair)
			b.part(left - 2, 6 + y, 3, 9, hair)
			b.part(right - 1, 6 + y, 3, 9, hair)
			b.dot(left + 2, 8 + y, w - 7, 1, hair)
			b.dot(left + 2, 5 + y, w - 6, 1, shine)
		_:
			b.part(left, 5 + y, w, 3, hair)
			for x in [left, left + 4, left + 8]:
				b.part(x, 3 + y, 2, 3, hair)
			b.part(left, 8 + y, 1, 3, hair)
			b.dot(left + 5, 8 + y, 3, 1, hair)


static func _hair_back(b: Brush, hair: Color, style: int, y: int, skin: Color, left: int, right: int) -> void:
	var w := right - left
	if style == BALD:
		b.part(left, 10 + y, w, 5, hair)
		return
	b.part(left, 5 + y, w, 10, hair)
	b.dot(left + 2, 6 + y, w - 6, 1, hair.lightened(0.3))
	if style != CREW:
		b.dot(14, 15 + y, 4, 2, skin.darkened(0.1))
	match style:
		LONG:
			b.part(left - 2, 7 + y, w + 4, 13, hair)
		BUN:
			b.part(left + 3, 2 + y, w - 6, 4, hair)
			b.dot(left + 3, 5 + y, w - 6, 1, hair.darkened(0.35))
		CURLY:
			b.part(left - 2, 5 + y, w + 4, 9, hair)
			for x in [left + 1, left + 5, left + 9]:
				b.part(x, 3 + y, 2, 3, hair)
		MESSY:
			for x in [left, left + 4, left + 8]:
				b.part(x, 3 + y, 2, 3, hair)
		MULLET:
			b.part(left - 1, 11 + y, w + 2, 9, hair)
		PERM:
			b.part(left - 3, 3 + y, w + 6, 13, hair)
		PONY:
			b.part(14, 12 + y, 4, 9, hair)
			b.dot(14, 12 + y, 4, 1, Color("ff5d73"))
		BOB:
			b.part(left - 2, 7 + y, w + 4, 9, hair)


# ---------------------------------------------------------------- side (facing left)

static func _side(b: Brush, look: Dictionary, pose: Dictionary) -> void:
	var shirt: Color = look["shirt"]
	var skin: Color = look["skin"]
	var pants: Color = look["pants"]
	var female: bool = look.get("female", false)
	var suit: String = look.get("suit", "")
	var bob: int = pose["bob"]
	var step: int = pose["step"]
	var action: String = pose["action"]
	var big := _half_head(look) - 6
	var leg: Color = skin if female else pants
	if step == 0 or step == 2:
		var front: Color = leg if step == 0 else leg.darkened(0.3)
		var rear: Color = leg.darkened(0.3) if step == 0 else leg
		b.part(11, 25, 3, 3, front)
		b.part(9, 28, 5, 2, look["shoes"])
		b.part(18, 25, 3, 3, rear)
		b.part(18, 28, 5, 2, look["shoes"])
	else:
		b.part(14, 25, 4, 4, leg)
		b.part(12, 29, 6, 2, look["shoes"])
		if suit == "suit_start":
			b.dot(14, 28, 4, 1, Color("d9d4c0"))
	b.part(12, 17 + bob, 8, 8, shirt)
	if look.get("belly", false):
		b.part(10, 20 + bob, 3, 5, shirt)
	b.dot(12, 17 + bob, 1, 7, shirt.lightened(0.2))
	b.dot(19, 17 + bob, 1, 8, shirt.darkened(0.25))
	if female:
		b.part(11, 23 + bob, 10, 3, pants)
	var accent: Color = look.get("accent", shirt.darkened(0.3))
	match look.get("top", ""):
		"stripes", "check":
			b.dot(14, 18 + bob, 1, 6, accent)
			b.dot(18, 18 + bob, 1, 6, accent)
		"vest":
			b.dot(15, 17 + bob, 3, 2, look.get("inner", WHITE))
		"suspenders":
			b.dot(14, 17 + bob, 1, 7, accent)
	match suit:
		"suit_corduroy", "suit_pinstripe":
			var line := Color("b9c4f0") if suit == "suit_pinstripe" else shirt.darkened(0.22)
			for x in [13, 18]:
				b.dot(x, 18 + bob, 1, 7, line)
		"suit_burgundy":
			b.dot(12, 20 + bob, 2, 4, Color("d6a448"))
		"suit_charcoal":
			b.dot(13, 20 + bob, 1, 1, Color("ffd86a"))
			b.dot(13, 22 + bob, 1, 1, Color("ffd86a"))
	if suit != "":
		b.dot(12, 17 + bob, 2, 3, look.get("inner", WHITE))
		b.dot(14, 18 + bob, 1, 3, shirt.lightened(0.3))
	var tie: Color = look["tie"]
	if tie.a > 0.0:
		b.dot(12, 18 + bob, 1, 5, tie)
	if look.has("scarf"):
		b.part(11, 16 + bob, 9, 2, look["scarf"])
	var sleeve := shirt.darkened(0.15)
	if look.get("top", "") == "vest":
		sleeve = (look.get("inner", WHITE) as Color).darkened(0.12)
	if action == "carry":
		b.part(13, 18 + bob, 4, 3, sleeve)
		b.part(7, 18 + bob, 6, 6, PAPER)
		b.dot(8, 19 + bob, 4, 1, PAPER_INK)
		b.dot(8, 21 + bob, 3, 1, PAPER_INK)
		b.part(11, 21 + bob, 4, 2, skin)
		_watch(b, look, 14, 20 + bob)
	else:
		var swing: int = 2 if step == 0 else -2 if step == 2 else 0
		b.part(15, 17 + bob, 3, 3, sleeve)
		b.part(15 + swing / 2, 20 + bob, 3, 3, sleeve)
		b.part(15 + swing, 23 + bob, 2, 2, skin)
		_watch(b, look, 15 + swing, 21 + bob)
		if int(look.get("car", 0)) >= 2:
			b.part(13 + swing, 25 + bob, 6, 4, Color("6a4128"))
			b.dot(15 + swing, 26 + bob, 1, 1, Color("ffd23f"))
		var mug: Color = look.get("mug", Color(0, 0, 0, 0))
		if mug.a > 0.0:
			_mug(b, 10, 20 + bob, mug)
	var hair: Color = look["hair"]
	var style: int = look["style"]
	if look.get("posture", "") == "tired":
		bob += 1
	b.part(11 - big, 6 + bob, 10 + big * 2, 11, skin)
	b.part(10 - big, 8 + bob, 11 + big * 2, 7, skin)
	b.part(9 - big, 12 + bob, 1, 2, skin)  # nose
	b.dot(15, 12 + bob, 2, 2, skin.darkened(0.15))  # ear
	if look.get("earrings", false):
		b.dot(15, 14 + bob, 1, 2, Color("ffd23f"))
	var eye := 11 - big
	_eye(b, eye, 11 + bob, pose["blink"])
	if look.get("posture", "") == "tired":
		b.dot(eye, 13 + bob, 2, 1, skin.darkened(0.28))
	var mood: String = look.get("mood", "neutral")
	b.dot(10 - big, 15 + bob, 3 if mood in ["smile", "smug"] else 2, 1, Color("7a3b3b"))
	match int(look.get("beard", 0)):
		1:
			b.dot(9 - big, 14 + bob, 4, 1, hair)
		2:
			b.part(10 - big, 14 + bob, 7 + big, 4, hair)
		3:
			for x in range(10 - big, 15, 2):
				b.dot(x, 16 + bob, 1, 1, skin.darkened(0.3))
	_glasses(b, int(look["glasses"]), eye, 11 + bob)
	if int(look["glasses"]) > 0:
		b.dot(eye + 3, 11 + bob, 4, 1, Color("2a2a36"))
	var shine := hair.lightened(0.3)
	if style == BALD:
		b.part(17, 9 + bob, 5 + big, 5, hair)
		return
	var top := 5 if style == CREW else 4
	b.part(10 - big, top + bob, 12 + big * 2, 8 - top, hair)
	b.part(17, 7 + bob, 5 + big, 4 if style == CREW else 7, hair)
	b.dot(13, 5 + bob, 5, 1, shine)
	match style:
		BOWL:
			b.part(11 - big, 3 + bob, 9 + big * 2, 1, hair)
			b.part(9 - big, 6 + bob, 5, 3, hair)
			b.part(15, 7 + bob, 3, 5, hair)
			b.part(21, 6 + bob, 2 + big, 7, hair)
		SLICK:
			b.part(20, 4 + bob, 3 + big, 5, hair)
			b.dot(11, 4 + bob, 8, 1, shine)
		PARTED:
			b.part(9 - big, 5 + bob, 5, 3, hair)
		LONG:
			b.part(17, 12 + bob, 7, 8, hair)
		BUN:
			b.part(20, 3 + bob, 4, 5, hair)
		CURLY:
			b.part(18, 3 + bob, 6, 12, hair)
			b.part(12, 3 + bob, 2, 2, hair)
		MESSY:
			for x in [11, 15, 19]:
				b.part(x, 2 + bob, 2, 3, hair)
		MULLET:
			b.part(11, 3 + bob, 9, 2, hair)
			b.part(18, 13 + bob, 6, 7, hair)
		PERM:
			b.part(11, 2 + bob, 10, 3, hair)
			b.part(17, 3 + bob, 9, 13, hair)
			b.dot(20, 6 + bob, 2, 1, shine)
			b.dot(23, 10 + bob, 2, 1, shine)
		PONY:
			b.part(21, 6 + bob, 4, 4, hair)
			b.part(23, 10 + bob, 3, 8, hair)
			b.dot(21, 7 + bob, 1, 2, Color("ff5d73"))
		BOB:
			b.part(16, 10 + bob, 7, 6, hair)
	if look.has("headband"):
		b.dot(10 - big, 7 + bob, 12 + big * 2, 1, look["headband"])
