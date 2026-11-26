extends RefCounted
## Paints placeholder characters: 32x32 frames, big head, small body, dark outline.
## One sheet per look: rows follow ANIMS, FRAMES columns.

const SIZE := 32
const FRAMES := 4
const ANIMS := ["idle_down", "idle_left", "idle_right", "idle_up",
	"walk_down", "walk_left", "walk_right", "walk_up",
	"carry_down", "carry_left", "carry_right", "carry_up",
	"pickup", "desk", "drink", "talk"]
const FPS := {"idle": 2.5, "walk": 8.0, "carry": 8.0, "pickup": 9.0, "desk": 6.0, "drink": 3.0, "talk": 5.0}
const OUTLINE := Color("17121f")
const PAPER := Color("f6f3e6")
const PAPER_INK := Color("9a9aa8")
# hair styles
const BOWL := 0
const NEAT := 1
const SLICK := 2
const LONG := 3
const BALD := 4
const BUN := 5
const CURLY := 6
const MESSY := 7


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
		for item in parts:
			var rect: Rect2i = item[0]
			image.fill_rect(Rect2i(rect.position - Vector2i(1, 0), rect.size + Vector2i(2, 0)), Color("17121f"))
			image.fill_rect(Rect2i(rect.position - Vector2i(0, 1), rect.size + Vector2i(0, 2)), Color("17121f"))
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
	var pose := {"action": action, "index": index, "bob": 0, "step": -1, "blink": false, "mouth": false}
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
			pose["bob"] = 1 if index == 2 else 0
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


# ---------------------------------------------------------------- front and back

static func _front(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var shirt: Color = look["shirt"]
	var skin: Color = look["skin"]
	var pants: Color = look["pants"]
	var female: bool = look.get("female", false)
	var bob: int = pose["bob"]
	var step: int = pose["step"]
	var action: String = pose["action"]
	var lift_left := 1 if step == 2 else 0
	var lift_right := 1 if step == 0 else 0
	if step == 0 or step == 2:
		lift_left *= 2
		lift_right *= 2
	var leg: Color = skin if female else pants
	b.part(12, 25, 3, 4 - lift_left, leg)
	b.part(17, 25, 3, 4 - lift_right, leg)
	b.part(11, 29 - lift_left, 4, 2, look["shoes"])
	b.part(17, 29 - lift_right, 4, 2, look["shoes"])
	# torso
	b.part(11, 17 + bob, 10, 8, shirt)
	b.dot(11, 17 + bob, 1, 7, shirt.lightened(0.22))
	b.dot(20, 17 + bob, 1, 8, shirt.darkened(0.25))
	if female:
		b.part(10, 23 + bob, 12, 3, pants)
	else:
		b.dot(11, 24 + bob, 10, 1, pants.darkened(0.15))
	var tie: Color = look["tie"]
	if back:
		b.dot(15, 18 + bob, 2, 6, shirt.darkened(0.18))
	else:
		b.dot(13, 17 + bob, 6, 1, Color("f4f4f8"))
		b.dot(14, 18 + bob, 4, 1, Color("f4f4f8"))
		if tie.a > 0.0:
			b.dot(15, 17 + bob, 2, 6, tie)
			b.dot(15, 22 + bob, 2, 1, tie.darkened(0.3))
	if look.has("scarf"):
		b.part(11, 16 + bob, 10, 2, look["scarf"])
		if not back:
			b.part(18, 18 + bob, 2, 4, look["scarf"])
	if int(look.get("car", 0)) >= 1 and not back:
		b.dot(19, 24 + bob, 2, 2, Color("ffd23f"))
	if int(look.get("car", 0)) >= 3 and not back:
		b.dot(18, 19 + bob, 1, 1, Color("ffd23f"))
	_front_arms(b, look, pose, back)
	_front_head(b, look, pose, back)
	if action == "drink":
		var at: Vector2i = [Vector2i(22, 21), Vector2i(19, 18), Vector2i(15, 14), Vector2i(19, 18)][pose["index"]]
		b.part(at.x, at.y, 4, 4, Color("e63946"))
		b.dot(at.x, at.y, 4, 1, Color("5a3a2b"))
	if int(look.get("car", 0)) >= 2 and action in ["idle", "walk"]:
		var x := 23 if back else 5
		b.part(x, 24 + bob, 5, 4, Color("6a4128"))
		b.part(x + 1, 22 + bob, 3, 1, Color("3c2416"))
		b.dot(x + 2, 25 + bob, 1, 1, Color("ffd23f"))


static func _front_arms(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var sleeve: Color = (look["shirt"] as Color).darkened(0.12)
	var skin: Color = look["skin"]
	var bob: int = pose["bob"]
	var step: int = pose["step"]
	var index: int = pose["index"]
	var length := 3 if look.get("rolled", false) else 6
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
				b.part(9, 17 + bob, 2, 5, sleeve)
				b.part(21, 17 + bob, 2, 5, sleeve)
				b.part(7, 19 + bob, 2, 4, PAPER)
				b.part(23, 19 + bob, 2, 4, PAPER)
				return
			b.part(9, 17 + bob, 2, 4, sleeve)
			b.part(21, 17 + bob, 2, 4, sleeve)
			b.part(12, 19 + bob, 8, 6, PAPER)
			b.dot(13, 20 + bob, 6, 1, PAPER_INK)
			b.dot(13, 22 + bob, 5, 1, PAPER_INK)
			b.part(10, 22 + bob, 3, 2, skin)
			b.part(19, 22 + bob, 3, 2, skin)
		"pickup":
			var reach: int = [0, 2, 3, 1][index]
			b.part(9, 17 + bob, 2, 5 + reach, sleeve)
			b.part(21, 17 + bob, 2, 5 + reach, sleeve)
			if index > 0:
				var y: int = [0, 25, 26, 20][index]
				b.part(12, y, 8, 4, PAPER)
				b.dot(13, y + 1, 6, 1, PAPER_INK)
				b.part(10, y + 1, 2, 2, skin)
				b.part(20, y + 1, 2, 2, skin)
			else:
				b.part(9, 22, 2, 2, skin)
				b.part(21, 22, 2, 2, skin)
		"desk":
			var left := -1 if index == 0 else 0
			var right := -1 if index == 2 else 0
			b.part(9, 17 + bob, 2, 4, sleeve)
			b.part(21, 17 + bob, 2, 4, sleeve)
			b.part(11, 20 + bob + left, 3, 2, skin)
			b.part(18, 20 + bob + right, 3, 2, skin)
		_:
			var swing_left := 0
			var swing_right := 0
			if step == 0:
				swing_left = -1
				swing_right = 1
			elif step == 2:
				swing_left = 1
				swing_right = -1
			b.part(9, 17 + bob + swing_left, 2, length, sleeve)
			if length < 6:
				b.part(9, 20 + bob + swing_left, 2, 3, skin)
			b.part(9, 23 + bob + swing_left, 2, 2, skin)
			var raised: bool = pose["action"] == "drink" or (pose["action"] == "talk" and index in [1, 2])
			if raised:
				b.part(21, 17 + bob, 2, 3, sleeve)
				if pose["action"] == "talk":
					b.part(23, 17 + bob, 2, 2, skin)
			else:
				b.part(21, 17 + bob + swing_right, 2, length, sleeve)
				if length < 6:
					b.part(21, 20 + bob + swing_right, 2, 3, skin)
				b.part(21, 23 + bob + swing_right, 2, 2, skin)


static func _front_head(b: Brush, look: Dictionary, pose: Dictionary, back: bool) -> void:
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	var style: int = look["style"]
	var y: int = pose["bob"]
	var face_always: bool = look.get("face_always", false)
	b.part(11, 6 + y, 10, 11, skin)
	b.part(10, 7 + y, 12, 9, skin)
	if back and not face_always:
		_hair_back(b, hair, style, y, skin)
		return
	if back:
		# looking back over the shoulder, so that the face still reads
		b.dot(10, 7 + y, 5, 9, hair if style != BALD else skin.darkened(0.08))
		b.dot(11, 16 + y, 3, 1, hair.darkened(0.2))
		_eye(b, look, 18, 11 + y, pose["blink"])
		b.dot(18, 14 + y, 2, 1, Color("7a3b3b"))
		_glasses(b, int(look["glasses"]), 18, 11 + y)
		_hair_front(b, hair, style, y)
		b.dot(10, 6 + y, 6, 3, hair if style != BALD else skin)
		return
	b.dot(11, 16 + y, 10, 1, skin.darkened(0.16))
	_hair_front(b, hair, style, y)
	for x in [12, 18]:
		_eye(b, look, x, 11 + y, pose["blink"])
	var mood: String = look.get("mood", "neutral")
	var brow := hair.darkened(0.2)
	match mood:
		"smile":
			b.dot(12, 9 + y, 2, 1, brow)
			b.dot(18, 9 + y, 2, 1, brow)
			b.dot(14, 15 + y, 4, 1, Color("8c2f39"))
			b.dot(13, 14 + y, 1, 1, Color("8c2f39"))
			b.dot(18, 14 + y, 1, 1, Color("8c2f39"))
			b.dot(11, 13 + y, 1, 1, Color("f08a8a"))
			b.dot(20, 13 + y, 1, 1, Color("f08a8a"))
		"stern":
			b.dot(12, 9 + y, 1, 1, brow)
			b.dot(13, 10 + y, 2, 1, brow)
			b.dot(19, 9 + y, 1, 1, brow)
			b.dot(17, 10 + y, 2, 1, brow)
			b.dot(14, 15 + y, 4, 1, Color("6b3030"))
		"tired":
			b.dot(12, 13 + y, 2, 1, skin.darkened(0.3))
			b.dot(18, 13 + y, 2, 1, skin.darkened(0.3))
			b.dot(15, 15 + y, 2, 1, Color("6b3030"))
		"chatty":
			b.dot(12, 9 + y, 2, 1, brow)
			b.dot(15, 14 + y, 2, 2, Color("6b2330"))
		_:
			b.dot(15, 14 + y, 2, 1, Color("7a3b3b"))
	if pose["mouth"]:
		b.dot(15, 14 + y, 2, 2, Color("3a1218"))
	for x in [12, 18]:
		_glasses(b, int(look["glasses"]), x, 11 + y)
	if int(look["glasses"]) > 0:
		b.dot(15, 11 + y, 2, 1, Color("2a2a36"))


static func _eye(b: Brush, _look: Dictionary, x: int, y: int, closed: bool) -> void:
	if closed:
		b.dot(x, y + 1, 2, 1, Color("2a1d2a"))
	else:
		b.dot(x, y, 2, 2, Color("1b1424"))
		b.dot(x, y, 1, 1, Color("ffffff"))


## kind: 0 none, 1 thick, 2 thin, 3 black shades. x, y: top-left of the 2x2 eye.
static func _glasses(b: Brush, kind: int, x: int, y: int) -> void:
	if kind == 0:
		return
	if kind == 3:
		b.dot(x - 1, y - 1, 4, 3, Color("07060c"))
		b.dot(x, y - 1, 1, 1, Color("6f7fa8"))
		return
	var rim := Color("2b1f33") if kind == 1 else Color("8d93a8")
	if kind == 1:  # pale lenses, so the eyes stay readable behind thick frames
		b.dot(x, y, 2, 2, Color("dff4ff"))
		b.dot(x + (1 if x < 15 else 0), y + 1, 1, 1, Color("1b1424"))
	b.dot(x - 1, y - 1, 4, 1, rim)
	b.dot(x - 1, y + 2, 4, 1, rim)
	b.dot(x - 1, y, 1, 2, rim)
	b.dot(x + 2, y, 1, 2, rim)
	if kind == 1:
		b.dot(x, y - 2, 2, 1, rim)


static func _hair_front(b: Brush, hair: Color, style: int, y: int) -> void:
	var shine := hair.lightened(0.35)
	match style:
		BOWL:
			b.part(10, 4 + y, 12, 5, hair)
			b.part(9, 6 + y, 14, 3, hair)
			b.part(9, 9 + y, 2, 4, hair)
			b.part(21, 9 + y, 2, 4, hair)
			b.dot(12, 5 + y, 5, 1, shine)
			b.dot(11, 6 + y, 2, 1, shine)
		NEAT:
			b.part(10, 4 + y, 12, 4, hair)
			b.part(10, 7 + y, 2, 4, hair)
			b.part(20, 7 + y, 2, 3, hair)
			b.dot(12, 8 + y, 4, 1, hair)
			b.dot(13, 5 + y, 4, 1, shine)
		SLICK:
			b.part(11, 3 + y, 11, 4, hair)
			b.part(10, 5 + y, 2, 5, hair)
			b.part(20, 6 + y, 2, 4, hair)
			b.dot(13, 4 + y, 6, 1, shine)
			b.dot(15, 6 + y, 5, 1, shine)
		LONG:
			b.part(10, 4 + y, 12, 4, hair)
			b.part(8, 6 + y, 3, 13, hair)
			b.part(21, 6 + y, 3, 13, hair)
			b.dot(11, 8 + y, 5, 1, hair)
			b.dot(13, 5 + y, 4, 1, shine)
		BALD:
			b.part(9, 9 + y, 2, 4, hair)
			b.part(21, 9 + y, 2, 4, hair)
			b.dot(14, 5 + y, 1, 2, hair)
			b.dot(17, 5 + y, 1, 2, hair)
			b.dot(12, 7 + y, 2, 1, Color(1, 1, 1, 1))
		BUN:
			b.part(13, 1 + y, 6, 4, hair)
			b.part(10, 4 + y, 12, 4, hair)
			b.part(9, 7 + y, 2, 6, hair)
			b.part(21, 7 + y, 2, 6, hair)
			b.dot(14, 2 + y, 2, 1, shine)
		CURLY:
			b.part(10, 3 + y, 12, 5, hair)
			b.part(8, 5 + y, 3, 7, hair)
			b.part(21, 5 + y, 3, 7, hair)
			for x in [11, 15, 19]:
				b.part(x, 2 + y, 2, 2, hair)
				b.dot(x, 4 + y, 1, 1, shine)
		_:
			b.part(10, 5 + y, 12, 3, hair)
			for x in [10, 14, 18]:
				b.part(x, 3 + y, 2, 3, hair)
			b.part(10, 8 + y, 1, 3, hair)
			b.dot(15, 8 + y, 3, 1, hair)


static func _hair_back(b: Brush, hair: Color, style: int, y: int, skin: Color) -> void:
	if style == BALD:
		b.part(10, 10 + y, 12, 5, hair)
		return
	b.part(10, 5 + y, 12, 10, hair)
	b.dot(12, 6 + y, 6, 1, hair.lightened(0.3))
	b.dot(14, 15 + y, 4, 2, skin.darkened(0.1))
	match style:
		LONG:
			b.part(8, 7 + y, 16, 13, hair)
		BUN:
			b.part(13, 2 + y, 6, 4, hair)
		CURLY:
			b.part(8, 5 + y, 16, 9, hair)
			for x in [11, 15, 19]:
				b.part(x, 3 + y, 2, 3, hair)
		MESSY:
			for x in [10, 14, 18]:
				b.part(x, 3 + y, 2, 3, hair)


# ---------------------------------------------------------------- side (facing left)

static func _side(b: Brush, look: Dictionary, pose: Dictionary) -> void:
	var shirt: Color = look["shirt"]
	var skin: Color = look["skin"]
	var pants: Color = look["pants"]
	var female: bool = look.get("female", false)
	var bob: int = pose["bob"]
	var step: int = pose["step"]
	var action: String = pose["action"]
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
	b.part(12, 17 + bob, 8, 8, shirt)
	b.dot(12, 17 + bob, 1, 7, shirt.lightened(0.2))
	b.dot(19, 17 + bob, 1, 8, shirt.darkened(0.25))
	if female:
		b.part(11, 23 + bob, 10, 3, pants)
	var tie: Color = look["tie"]
	if tie.a > 0.0:
		b.dot(12, 18 + bob, 1, 5, tie)
	if look.has("scarf"):
		b.part(11, 16 + bob, 9, 2, look["scarf"])
	var sleeve := shirt.darkened(0.15)
	if action == "carry":
		b.part(13, 18 + bob, 4, 3, sleeve)
		b.part(7, 18 + bob, 6, 6, PAPER)
		b.dot(8, 19 + bob, 4, 1, PAPER_INK)
		b.dot(8, 21 + bob, 3, 1, PAPER_INK)
		b.part(11, 21 + bob, 4, 2, skin)
	else:
		var swing: int = 2 if step == 0 else -2 if step == 2 else 0
		b.part(15, 17 + bob, 3, 3, sleeve)
		b.part(15 + swing / 2, 20 + bob, 3, 3, sleeve)
		b.part(15 + swing, 23 + bob, 2, 2, skin)
		if int(look.get("car", 0)) >= 2:
			b.part(13 + swing, 25 + bob, 6, 4, Color("6a4128"))
			b.dot(15 + swing, 26 + bob, 1, 1, Color("ffd23f"))
	var hair: Color = look["hair"]
	var style: int = look["style"]
	b.part(11, 6 + bob, 10, 11, skin)
	b.part(10, 8 + bob, 11, 7, skin)
	b.part(9, 12 + bob, 1, 2, skin)  # nose
	b.dot(15, 12 + bob, 2, 2, skin.darkened(0.15))  # ear
	_eye(b, look, 11, 11 + bob, pose["blink"])
	var mood: String = look.get("mood", "neutral")
	b.dot(10, 15 + bob, 3 if mood == "smile" else 2, 1, Color("7a3b3b"))
	_glasses(b, int(look["glasses"]), 11, 11 + bob)
	if int(look["glasses"]) > 0:
		b.dot(14, 11 + bob, 4, 1, Color("2a2a36"))
	var shine := hair.lightened(0.3)
	if style == BALD:
		b.part(17, 9 + bob, 5, 5, hair)
		return
	b.part(10, 4 + bob, 12, 4, hair)
	b.part(17, 7 + bob, 5, 7, hair)
	b.dot(13, 5 + bob, 5, 1, shine)
	match style:
		BOWL:
			b.part(10, 7 + bob, 3, 2, hair)
			b.part(15, 7 + bob, 3, 4, hair)
		SLICK:
			b.part(20, 5 + bob, 3, 4, hair)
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
