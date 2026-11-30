extends RefCounted
## Close-up portraits of the scene in the alley. The layers are drawn in Aseprite
## (art_src/cutscene, exported to assets/sprites/cutscene) in key colours; here they are put
## together by the same look dictionary the small sprite follows (scripts/looks.gd),
## so skin, hair, glasses, clothes and small things always match.

const WHITE := Color("f4f4f8")   # the shirt under a jacket
const FOLDER := "cutscene/"
## The second look (tools/aseprite/make_cutscene_v2.lua): a layer drawn again there is taken
## from here, every other one from FOLDER.
const FOLDER_V2 := "cutscene/v2/"
const SIZE := Vector2i(128, 150)
const HEAD_ROWS := 108   # the part of a portrait a shadow takes its head from
## The shades of a key colour: the same ones the generator draws the layers with.
const SHADES := [-0.45, -0.22, 0.0, 0.22, 0.45]

var _keys: Dictionary      # material -> key colour
var _parts: Dictionary = {}


func _init(keys: Dictionary) -> void:
	for material: String in keys:
		if not material.begins_with("_"):
			_keys[material] = Color(str(keys[material]))


## The layers of a face, bottom to top: [name of the picture, colours of this layer only].
func layers(look: Dictionary, expression: String, with_body: bool = true) -> Array:
	var style := int(look["style"])
	var female: bool = look.get("female", false)
	var mood: String = look.get("mood", "neutral")
	var suit: String = look.get("suit", "")
	var result: Array = [["hair_back/s%d" % style]]
	if with_body:
		result.append(["body/" + (suit if suit != "" else str(look.get("top", "shirt")))])
		if look.has("scarf"):
			result.append(["extra/scarf", {"extra": look["scarf"]}])
		if look.get("bowtie", false):
			result.append(["extra/bowtie"])
		if look.get("badge", false):
			result.append(["extra/badge"])
	result.append(["head/female" if female else "head/male"])
	if look.get("freckles", false):
		result.append(["extra/freckles"])
	if look.get("posture", "") == "tired":
		result.append(["extra/tired"])
	if int(look.get("beard", 0)) > 0:
		result.append(["beard/b%d" % int(look["beard"])])
	# the resting face keeps the temper of the small sprite
	var mouth := expression
	var brows := expression
	if expression == "calm" and suit == "":
		if mood == "smile" or mood == "chatty":
			mouth = "calm_smile"
		elif mood == "stern" or mood == "grumpy":
			mouth = "calm_grim"
			brows = "calm_grim"
		elif mood == "smug":
			mouth = "smirk"
	result.append(["mouth/" + mouth])
	result.append(["eyes/" + expression + ("_f" if female else "")])
	if int(look.get("glasses", 0)) > 0:
		result.append(["glasses/g%d" % int(look["glasses"])])
	result.append(["brows/" + brows])
	result.append(["hair/s%d" % style])
	if look.has("headband"):
		result.append(["extra/headband", {"extra": look["headband"]}])
	if look.get("earrings", false):
		result.append(["extra/earrings"])
	if look.get("pencil", false):
		result.append(["extra/pencil"])
	if expression == "fear":
		result.append(["extra/sweat"])
	return result


## One portrait. rim: colour of the neon light on one edge (side -1 left, 1 right; alpha 0:
## none), the other half of the face lies in shadow.
func compose(look: Dictionary, expression: String, rim: Color = Color(0, 0, 0, 0), side: int = 1,
		with_body: bool = true) -> Image:
	var out := PackedByteArray()
	out.resize(SIZE.x * SIZE.y * 4)
	var female: bool = look.get("female", false)
	var shirt: Color = look["shirt"]
	var inner: Color = look.get("inner", WHITE)
	var tie: Color = look.get("tie", Color(0, 0, 0, 0))
	var colors := {"skin": look["skin"], "hair": look["hair"], "shirt": shirt,
		"accent": look.get("accent", shirt.darkened(0.3)), "inner": inner, "tie": tie if tie.a > 0.0 else inner,
		"lip": Color("b8434f") if female else Color("a85a52"), "extra": Color("ffc928")}
	for layer: Array in layers(look, expression, with_body):
		var own := colors
		if layer.size() > 1:
			own = colors.duplicate()
			own.merge(layer[1], true)
		_lay(out, layer[0], _table(own))
	if rim.a > 0.0:
		_light(out, rim, side)
	return Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, out)


## The hand on the axe (any size): the skin and the sleeve of the hero's suit.
func hand(look: Dictionary, picture: Image) -> Image:
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	var cloth: Color = look["shirt"]
	var data := PackedByteArray()
	data.resize(picture.get_width() * picture.get_height() * 4)
	_recolor(data, picture.get_data(), _table({"skin": look["skin"], "hair": look["hair"], "shirt": cloth,
		"accent": cloth.darkened(0.3), "inner": look["inner"], "tie": cloth, "lip": look["skin"], "extra": cloth}))
	return Image.create_from_data(picture.get_width(), picture.get_height(), false, Image.FORMAT_RGBA8, data)


## Key colour (as 0xRRGGBB) -> the colour of this person.
func _table(colors: Dictionary) -> Dictionary:
	var table := {}
	for material in _keys:
		var key: Color = _keys[material]
		var own: Color = colors[material]
		for amount: float in SHADES:
			table[_packed(_shade(key, amount))] = _shade(own, amount)
	return table


## Color.darkened / lightened rounded to whole bytes, the way the generator does it.
func _shade(color: Color, amount: float) -> Color:
	var result := Color.BLACK
	for i in 3:
		var value := float(color.r8 if i == 0 else color.g8 if i == 1 else color.b8)
		value = value * (1.0 + amount) if amount < 0.0 else value + (255.0 - value) * amount
		result[i] = floorf(value + 0.5) / 255.0
	return result


func _packed(color: Color) -> int:
	return (color.r8 << 16) | (color.g8 << 8) | color.b8


## The pixels of a layer, or an empty array if there is no such picture. Only some hair
## styles have a layer behind the head; every other layer must exist.
func part(name: String) -> PackedByteArray:
	if not _parts.has(name):
		var data := PackedByteArray()
		var picture := Art.texture(FOLDER_V2 + name)
		if not picture:
			picture = Art.texture(FOLDER + name)
		if picture:
			var image := picture.get_image()
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			if image.get_size() == SIZE:
				data = image.get_data()
		elif not name.begins_with("hair_back/"):
			Art.missing(FOLDER + name)
		_parts[name] = data
	return _parts[name]


func _lay(out: PackedByteArray, name: String, table: Dictionary) -> void:
	var data := part(name)
	if not data.is_empty():
		_recolor(out, data, table)


## Lays the pixels of a layer over "out", swapping the key colours.
func _recolor(out: PackedByteArray, data: PackedByteArray, table: Dictionary) -> void:
	for i in range(0, data.size(), 4):
		var alpha := data[i + 3]
		if alpha == 0:
			continue
		var r := data[i]
		var g := data[i + 1]
		var b := data[i + 2]
		var found: Variant = table.get((r << 16) | (g << 8) | b)
		if found != null:
			var color: Color = found
			r = color.r8
			g = color.g8
			b = color.b8
		if alpha == 255 or out[i + 3] == 0:
			out[i] = r
			out[i + 1] = g
			out[i + 2] = b
			out[i + 3] = alpha
		else:
			var part_of := alpha / 255.0
			out[i] = int(lerpf(out[i], r, part_of))
			out[i + 1] = int(lerpf(out[i + 1], g, part_of))
			out[i + 2] = int(lerpf(out[i + 2], b, part_of))
			out[i + 3] = maxi(out[i + 3], alpha)


## The light of a thriller: a hard neon edge on one side, the far half in a cold shadow.
func _light(out: PackedByteArray, rim: Color, side: int) -> void:
	var source := out.duplicate()
	for y in SIZE.y:
		for x in SIZE.x:
			var i := (y * SIZE.x + x) * 4
			if source[i + 3] == 0:
				continue
			var color := Color8(source[i], source[i + 1], source[i + 2])
			# where the shadow begins: a slightly slanted hard line past the middle of the face
			# (one clean edge, no dither: a chequer of pixels reads as dirt when the face is big)
			var across := (x - SIZE.x / 2) * -side + (y - SIZE.y / 2) / 6
			if across > 7:
				color = color.darkened(0.34).lerp(Color("241a52"), 0.18)
			var near := x + side * 2
			var far := x + side * 4
			if near < 0 or near >= SIZE.x or source[(y * SIZE.x + near) * 4 + 3] == 0:
				color = color.lerp(rim, 0.8 * rim.a)
			elif far < 0 or far >= SIZE.x or source[(y * SIZE.x + far) * 4 + 3] == 0:
				color = color.lerp(rim, 0.4 * rim.a)
			out[i] = color.r8
			out[i + 1] = color.g8
			out[i + 2] = color.b8


## A shadow on the wall: the body drawn for it with the head of this very person, all black.
## place is where the head goes in the body picture.
func shadow(look: Dictionary, body: Image, place: Rect2i) -> Image:
	var result := body.duplicate() as Image
	var head := compose(look, "calm", Color(0, 0, 0, 0), 1, false).get_region(Rect2i(0, 0, SIZE.x, HEAD_ROWS))
	head.resize(place.size.x, place.size.y, Image.INTERPOLATE_NEAREST)
	result.blend_rect(head, Rect2i(Vector2i.ZERO, place.size), place.position)
	for y in result.get_height():
		for x in result.get_width():
			var alpha := result.get_pixel(x, y).a
			if alpha > 0.0:
				result.set_pixel(x, y, Color(0.02, 0.008, 0.035, 1.0 if alpha > 0.3 else 0.0))
	return result
