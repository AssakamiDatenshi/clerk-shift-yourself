extends RefCounted
## Builds the animations of a character from assets/sprites/characters:
## 1. a whole strip characters/<name>/<animation>.png (look "sprites", first name that has one),
##    or the old sheet characters/<name>.png (rows down, left, right, up);
## 2. the hero: layers of characters/hero/ put on top of each other (see layers() below).
## Frames are 32x32 in a row; the speed of every animation is fixed by the game. A missing
## animation is reported (Art.missing) and shown as the magenta mark.

const CELL := 32
const ANIMS := ["idle_down", "idle_left", "idle_right", "idle_up",
	"walk_down", "walk_left", "walk_right", "walk_up",
	"carry_down", "carry_left", "carry_right", "carry_up",
	"pickup", "desk", "drink", "talk"]
const FPS := {"idle": 2.5, "walk": 8.0, "carry": 8.0, "pickup": 9.0, "desk": 6.0, "drink": 3.0, "talk": 5.0}
## The skin the layers of the hero are painted with; the compositor swaps it (and its shades,
## the ramp of tools/aseprite/lib/clerk.lua) for the skin of the look.
const PAINTED_SKIN := "f0c29a"
const RAMP := [-0.45, -0.22, 0.0, 0.22, 0.45]   # darkened (negative) or lightened
## Actions in which a tired head hangs one pixel lower.
const HANGING := ["idle", "walk", "carry", "desk", "drink"]


static func frames(look: Dictionary) -> SpriteFrames:
	var result := SpriteFrames.new()
	result.remove_animation("default")
	for anim: String in ANIMS:
		result.add_animation(anim)
		result.set_animation_speed(anim, FPS[anim.split("_")[0]])
		result.set_animation_loop(anim, anim != "pickup")
		var pictures := strip(look["sprites"], anim)
		if pictures.is_empty() and look.has("face"):
			pictures = hero_strip(look, anim)
		elif pictures.is_empty():
			Art.missing("characters/%s/%s" % [look["sprites"][0], anim])
		if pictures.is_empty():
			pictures = [Art.error_texture()]
		for picture in pictures:
			result.add_frame(anim, picture)
	return result


static func _region(source: Texture2D, column: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(column * CELL, row * CELL, CELL, CELL)
	return atlas


## Frames of one animation from a PNG of the first of these names that has it, or [].
static func strip(names: Array, anim: String) -> Array:
	var result: Array = []
	for sprite_name in names:
		var found := Art.texture("characters/%s/%s" % [sprite_name, anim])
		if found:
			for column in maxi(1, found.get_width() / CELL):
				result.append(_region(found, column, 0))
			return result
		var sheet := Art.texture("characters/" + str(sprite_name))
		var parts := anim.split("_")
		if sheet and parts.size() == 2 and parts[0] in ["idle", "walk", "carry"]:
			var row := ["down", "left", "right", "up"].find(parts[1])
			if row >= maxi(1, sheet.get_height() / CELL):
				row = 0
			for column in (1 if parts[0] == "idle" else maxi(1, sheet.get_width() / CELL)):
				result.append(_region(sheet, column, row))
			return result
	return result


## The layers of the hero from the bottom up: [path under characters/hero, needed, part of
## the head]. Without a needed layer there is no animation.
static func layers(look: Dictionary) -> Array:
	var suit: String = look["suit"]
	if look.get("mannequin", false):
		return [[suit + "_body", true, false]]
	var list: Array = [[suit + "_body", true, false]]
	if look.get("posture", "") == "confident":
		list.append([suit + "_pads", false, false])
	list.append(["head_" + str(look["face"]), true, true])
	var messy := int(look.get("messy", 0))   # no barber for too long
	list.append(["hair_%d%s" % [int(look["hair_kind"]), "_messy%d" % messy if messy > 0 else ""], true, true])
	if int(look["glasses"]) > 0:
		list.append(["glasses_%d" % int(look["glasses"]), true, true])
	list.append([suit + "_front", false, false])   # hands and what they hold before the face
	if str(look.get("watch", "")) != "":
		list.append([str(look["watch"]), true, false])
	for i in mini(3, int(look.get("car", 0))):
		list.append(["car_%d" % (i + 1), true, false])
	return list


static func hero_strip(look: Dictionary, anim: String) -> Array:
	var action := anim.split("_")[0]
	var found: Array = []
	var complete := true
	for layer in layers(look):
		var path := "characters/hero/%s/%s" % [layer[0], anim]
		var texture := Art.texture(path)
		if texture:
			var drop := 1 if layer[2] and look.get("posture", "") == "tired" and action in HANGING else 0
			found.append([texture, drop])
		elif layer[1]:
			Art.missing(path)
			complete = false
	if not complete or found.is_empty():
		return []
	var width: int = (found[0][0] as Texture2D).get_width()
	var count := maxi(1, width / CELL)
	var image := Image.create_empty(count * CELL, CELL, false, Image.FORMAT_RGBA8)
	for item in found:
		var source: Image = (item[0] as Texture2D).get_image()
		if source.is_compressed():
			source.decompress()
		source.convert(Image.FORMAT_RGBA8)
		var own := maxi(1, source.get_width() / CELL)
		for column in count:
			image.blend_rect(source, Rect2i(posmod(column, own) * CELL, 0, CELL, CELL - item[1]),
				Vector2i(column * CELL, item[1]))
	_swap_skin(image, look["skin"])
	var whole := ImageTexture.create_from_image(image)
	var result: Array = []
	for column in count:
		result.append(_region(whole, column, 0))
	return result


static func _swap_skin(image: Image, skin: Color) -> void:
	var painted := Color(PAINTED_SKIN)
	if skin.to_rgba32() == painted.to_rgba32():
		return
	var swap := {}
	for step in RAMP:
		swap[_shade(painted, step).to_rgba32()] = _shade(skin, step)
	for y in image.get_height():
		for x in image.get_width():
			var key := image.get_pixel(x, y).to_rgba32()
			if swap.has(key):
				image.set_pixel(x, y, swap[key])


## darkened / lightened on whole 8-bit values, rounded as the Lua library rounds them.
static func _shade(color: Color, amount: float) -> Color:
	var parts := [color.r8, color.g8, color.b8]
	for i in 3:
		var value: int = parts[i]
		parts[i] = floori((value * (1.0 + amount) if amount < 0.0 else value + (255 - value) * amount) + 0.5)
	return Color8(parts[0], parts[1], parts[2], color.a8)
