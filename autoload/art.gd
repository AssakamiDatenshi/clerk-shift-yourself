extends Node
## Art access point. A PNG in assets/sprites replaces the code-drawn placeholder.
## All sprites use a 32x32 grid (Aseprite export), filter Nearest.

const PixelFont := preload("res://scripts/pixel_font.gd")
const Painter := preload("res://scripts/char_painter.gd")
const TileArt := preload("res://scripts/tile_art.gd")
const CELL := 32
const FONT_SIZE := 11  # the pixel font; bigger text uses whole multiples
const SPRITES := "res://assets/sprites/"
const DIR_DOWN := 0
const DIR_LEFT := 1
const DIR_RIGHT := 2
const DIR_UP := 3
const SKINS := [Color("f0c29a"), Color("e0a87c"), Color("c98d62"), Color("f6d3b3")]
const HAIRS := [Color("3b2618"), Color("6b4423"), Color("1c1c24"), Color("b8863b"), Color("8d8d95"), Color("8a2f1d")]
const SHIRTS := [Color("c7ccd6"), Color("5b86c8"), Color("a35b9a"), Color("5fa86f"), Color("d0774f"), Color("e0c75a"), Color("7676a0"), Color("4fb0b2")]

var palettes: Array = []   # per floor: saturation, brightness, colors
var _cache: Dictionary = {}
var _font: Font


func _ready() -> void:
	palettes = JSON.parse_string(FileAccess.get_file_as_string("res://data/palettes.json"))
	var custom := "res://assets/fonts/main.ttf"
	_font = load(custom) if ResourceLoader.exists(custom) else PixelFont.build()
	# everything that draws text without an explicit font uses it too
	ThemeDB.fallback_font = _font
	ThemeDB.fallback_font_size = FONT_SIZE


## The game font: assets/fonts/main.ttf if present, otherwise the built-in pixel font.
func font() -> Font:
	return _font


## Rounds a wanted text size to a whole multiple of the pixel font.
func text_size(wanted: int) -> int:
	if wanted <= 13:
		return FONT_SIZE
	if wanted <= 24:
		return FONT_SIZE * 2
	if wanted <= 36:
		return FONT_SIZE * 3
	return FONT_SIZE * 5


func text_width(text: String, wanted: int = FONT_SIZE) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size(wanted)).x


## Text with a one-pixel dark outline, centred on x within width.
func draw_text(ci: CanvasItem, at: Vector2, text: String, width: float, color: Color, wanted: int = FONT_SIZE) -> void:
	var size := text_size(wanted)
	var scale := size / FONT_SIZE
	for shift in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		ci.draw_string(_font, at + shift * scale, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, Color(0.05, 0.03, 0.08))
	ci.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


## Texture from assets/sprites/<name>.png or null if the file does not exist.
func texture(sprite: String) -> Texture2D:
	if _cache.has(sprite):
		return _cache[sprite]
	var path := SPRITES + sprite + ".png"
	var result: Texture2D = null
	if ResourceLoader.exists(path):
		result = load(path)
	elif FileAccess.file_exists(path):
		# freshly exported file that the editor has not imported yet
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image:
			result = ImageTexture.create_from_image(image)
	_cache[sprite] = result
	return result


func _first_texture(names: Array) -> Texture2D:
	for sprite in names:
		var found := texture(sprite)
		if found:
			return found
	return null


# ---------------------------------------------------------------- characters

var _frames: Dictionary = {}   # look signature -> SpriteFrames
const Looks := preload("res://scripts/looks.gd")


## See scripts/looks.gd; preview shows a suit, watch or style the hero does not wear yet.
func hero_look(preview: Dictionary = {}) -> Dictionary:
	return Looks.hero(preview)


## Stable look of a staff member (scripts/looks.gd).
func person_look(info: Dictionary) -> Dictionary:
	return Looks.person(info)


func assistant_look() -> Dictionary:
	return {"skin": SKINS[0], "hair": HAIRS[3], "style": Painter.NEAT, "shirt": Color("eef0f6"),
		"pants": Color("2b2b3a"), "shoes": Color("1a1620"), "tie": Color("2fae74"), "glasses": 0,
		"mood": "smile", "female": false, "face_always": true, "sprites": ["assistant"]}


## Animations of a character as SpriteFrames (see ASSETS.md for the names). A strip
## assets/sprites/characters/<name>/<animation>.png (32x32 frames in a row) replaces an
## animation; a sheet characters/<name>.png (rows down, left, right, up) replaces walking.
func frames(look: Dictionary) -> SpriteFrames:
	var signature := str(look)
	if _frames.has(signature):
		return _frames[signature]
	var sheet := ImageTexture.create_from_image(Painter.sheet(look))
	var result := SpriteFrames.new()
	result.remove_animation("default")
	for row in Painter.ANIMS.size():
		var anim: String = Painter.ANIMS[row]
		result.add_animation(anim)
		result.set_animation_speed(anim, Painter.FPS[anim.split("_")[0]])
		result.set_animation_loop(anim, anim != "pickup")
		var custom := _custom_frames(look["sprites"], anim)
		if custom.is_empty():
			for column in Painter.FRAMES:
				custom.append(_region(sheet, column, row))
		for texture_frame in custom:
			result.add_frame(anim, texture_frame)
	_frames[signature] = result
	return result


func _region(source: Texture2D, column: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(column * CELL, row * CELL, CELL, CELL)
	return atlas


func _custom_frames(names: Array, anim: String) -> Array:
	var result: Array = []
	for sprite_name in names:
		var strip := texture("characters/%s/%s" % [sprite_name, anim])
		if strip:
			for column in maxi(1, strip.get_width() / CELL):
				result.append(_region(strip, column, 0))
			return result
		var sheet := texture("characters/" + str(sprite_name))
		var parts := anim.split("_")
		if sheet and parts.size() == 2 and parts[0] in ["idle", "walk", "carry"]:
			var row := ["down", "left", "right", "up"].find(parts[1])
			if row >= maxi(1, sheet.get_height() / CELL):
				row = 0
			for column in (1 if parts[0] == "idle" else maxi(1, sheet.get_width() / CELL)):
				result.append(_region(sheet, column, row))
			return result
	return result


## One frame for screens drawn by hand. pos is the top-left corner of the 32x32 cell.
func draw_character(ci: CanvasItem, pos: Vector2, look: Dictionary, anim: String = "idle_down", frame: int = 0) -> void:
	var all := frames(look)
	ci.draw_texture(all.get_frame_texture(anim, frame % all.get_frame_count(anim)), pos.round())


# ---------------------------------------------------------------- tiles

## Colour of a floor object, editable in data/palettes.json.
func color(level: int, key: String) -> Color:
	var value: Variant = palettes[level]["colors"].get(key)
	if value == null:
		push_error("No colour '%s' on floor %d in data/palettes.json" % [key, level + 1])
		return Color.MAGENTA
	return Color(str(value))


## Draws one 32x32 object. level selects the colours (data/palettes.json)
## and the "<name>_<level+1>.png" override.
func draw_tile(ci: CanvasItem, tile: String, pos: Vector2, level: int = 0, variant: int = 0) -> void:
	var custom := _first_texture(["tiles/%s_%d" % [tile, level + 1], "tiles/" + tile])
	if custom:
		ci.draw_texture(custom, pos + Vector2(0, CELL - custom.get_height()))
		return
	TileArt.draw(ci, tile, pos, level, variant)


var _shadow: Texture2D


## Soft round shadow under characters and objects.
func shadow_texture() -> Texture2D:
	if not _shadow:
		var image := Image.create_empty(22, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 22:
				var d := Vector2((x - 10.5) / 11.0, (y - 3.5) / 4.0).length()
				if d < 1.0:  # darkest under the feet, fading out at the edge
					image.set_pixel(x, y, Color(0.03, 0.01, 0.08,
						0.46 if d < 0.55 else 0.32 if d < 0.78 else 0.16))
		_shadow = ImageTexture.create_from_image(image)
	return _shadow


# ---------------------------------------------------------------- cars

## pos is the bottom-left corner of a car (placeholder 96x48), facing right. size shrinks
## it (the dealer's window). Files: street/car_1.png (Lada), car_2.png (German),
## car_ferrari.png, car_lambo.png.
func draw_car(ci: CanvasItem, pos: Vector2, tier: int, model: String, size: float = 1.0) -> void:
	pos = pos.round()
	if Effects.on("blob_shadows"):
		ci.draw_texture_rect(shadow_texture(), Rect2(pos + Vector2(-6, -7) * size, Vector2(108, 12) * size), false)
	var sprite := texture("street/car_" + (model if model != "" else str(tier)))
	if sprite:
		var area := (sprite.get_size() * size).round()
		ci.draw_texture_rect(sprite, Rect2(pos - Vector2(0, area.y), area), false)
		return
	var kind := "lada" if tier <= 1 else "german" if tier == 2 else "lambo" if model == "lambo" else "ferrari"
	var image := _car_texture(kind, size)
	ci.draw_texture(image, pos - Vector2(0, image.get_height()))


## The other cars of the evening traffic: body shape and colour.
## Files (facing right, wheels on the bottom row): street/traffic_<name>.png.
const TRAFFIC := {
	"taxi": ["sedan", "f2c522"], "red": ["hatch", "c0343e"], "van": ["van", "7a5ab0"], "green": ["sedan", "3f8a6a"],
	"white": ["hatch", "d4d6e6"], "black": ["sedan", "322e48"], "blue": ["van", "3a7ac0"], "orange": ["hatch", "e07a2c"],
}


## The hero's current car as a texture facing right (the same pictures as draw_car).
func hero_car(tier: int, model: String) -> Texture2D:
	var sprite := texture("street/car_" + (model if model != "" else str(tier)))
	if sprite:
		return sprite
	return _car_texture("lada" if tier <= 1 else "german" if tier == 2 else "lambo" if model == "lambo" else "ferrari", 1.0)


## An ordinary car of the traffic (placeholder 80x40), facing right.
func traffic_car(id: String) -> Texture2D:
	var sprite := texture("street/traffic_" + id)
	if sprite:
		return sprite
	var key := "traffic " + id
	if not _cars.has(key):
		_cars[key] = ImageTexture.create_from_image(_paint_traffic(TRAFFIC[id][0], Color(str(TRAFFIC[id][1])), id == "taxi"))
	return _cars[key]


func _paint_traffic(shape: String, body: Color, taxi: bool) -> Image:
	var image := Image.create_empty(80, 40, false, Image.FORMAT_RGBA8)
	var glass := Color("8fd8ee")
	var dark := Color("2a2634")
	match shape:
		"sedan":
			_poly(image, 1.0, [2, 22, 5, 19, 18, 18, 27, 8, 50, 8, 62, 18, 75, 20, 78, 24, 78, 34, 2, 34], body)
			_poly(image, 1.0, [28, 11, 37, 11, 37, 18, 21, 18], glass)
			_poly(image, 1.0, [40, 11, 49, 11, 58, 18, 40, 18], glass)
		"hatch":
			_poly(image, 1.0, [5, 21, 11, 18, 17, 7, 49, 7, 61, 18, 73, 21, 75, 24, 75, 34, 5, 34], body)
			_poly(image, 1.0, [19, 10, 32, 10, 32, 18, 15, 18], glass)
			_poly(image, 1.0, [35, 10, 48, 10, 57, 18, 35, 18], glass)
		_:  # a delivery van
			_poly(image, 1.0, [3, 4, 54, 4, 64, 7, 70, 18, 77, 21, 77, 34, 3, 34], body)
			_poly(image, 1.0, [54, 8, 62, 9, 68, 18, 54, 18], glass)
			_bar(image, 1.0, 8, 11, 38, 9, body.lightened(0.45))
			_bar(image, 1.0, 11, 14, 24, 2, dark)
			_bar(image, 1.0, 50, 6, 1, 26, body.darkened(0.35))
	_bar(image, 1.0, 6, 22, 68, 1, body.lightened(0.35))
	_bar(image, 1.0, 38, 22, 1, 10, body.darkened(0.4))
	_bar(image, 1.0, 42, 24, 4, 1, Color("d5dbe6"))
	_bar(image, 1.0, 3, 30, 74, 4, body.darkened(0.35))
	_bar(image, 1.0, 3, 23, 4, 5, Color("e23b34"))
	_bar(image, 1.0, 73, 24, 5, 4, Color("fff6c0"))
	if taxi:
		_bar(image, 1.0, 33, 4, 12, 4, Color("fff6d8"))
		for i in 8:
			_bar(image, 1.0, 14 + i * 6, 26, 3, 2, dark)
	_outline(image, Color("120c1a"))
	for x: int in [18, 61]:
		var center := Vector2(x, 32.5)
		_disc(image, 1.0, center, 9.0, Color("120c1a"), 33.0)
		_disc(image, 1.0, center, 7.0, Color("17141f"))
		_disc(image, 1.0, center, 3.5, Color("9a9eac"))
		_disc(image, 1.0, center, 1.2, dark)
	return image


var _cars: Dictionary = {}   # "kind size" -> ImageTexture


func _car_texture(kind: String, size: float) -> ImageTexture:
	var key := "%s %.2f" % [kind, size]
	if not _cars.has(key):
		_cars[key] = ImageTexture.create_from_image(_paint_car(kind, size))
	return _cars[key]


## Pixel art of a car on a 96x48 grid with the wheels standing on the bottom row. The body is
## described by polygons, so a smaller car is painted again and stays crisp.
func _paint_car(kind: String, size: float) -> Image:
	var image := Image.create_empty(roundi(96 * size), roundi(48 * size), false, Image.FORMAT_RGBA8)
	var ink := Color("120c1a")
	var glass := Color("8fd8ee")
	var shine := Color("e4fbff")
	var chrome := Color("d5dbe6")
	var dark := Color("2a2634")
	var wheels := [Vector2(20, 39), Vector2(75, 39)]
	match kind:
		"lada":  # three boxes, chrome bumpers, rust, a suitcase on the roof
			var body := Color("a9a66a")
			_poly(image, size, [3, 26, 25, 25, 30, 12, 62, 12, 71, 25, 92, 27, 93, 41, 3, 41], body)
			_bar(image, size, 31, 12, 30, 2, body.lightened(0.3))
			_bar(image, size, 4, 27, 88, 1, body.lightened(0.25))
			_bar(image, size, 3, 37, 90, 4, body.darkened(0.3))
			_poly(image, size, [31, 15, 44, 15, 44, 24, 28, 24], glass)
			_poly(image, size, [47, 15, 60, 15, 67, 24, 47, 24], glass)
			_poly(image, size, [33, 16, 37, 16, 31, 23, 29, 23], shine)
			_poly(image, size, [51, 16, 55, 16, 50, 23, 48, 23], shine)
			_bar(image, size, 28, 27, 18, 12, body.darkened(0.12))  # a door from another car
			for x in [27, 46, 66]:
				_bar(image, size, x, 25, 1, 13, body.darkened(0.45))
			_bar(image, size, 39, 29, 4, 1, chrome)
			_bar(image, size, 59, 29, 4, 1, chrome)
			_bar(image, size, 4, 31, 88, 1, chrome.darkened(0.15))
			for rust in [[7, 33, 7, 3], [11, 31, 3, 2], [80, 33, 5, 3], [52, 35, 9, 2], [55, 34, 3, 1], [86, 28, 2, 2]]:
				_bar(image, size, rust[0], rust[1], rust[2], rust[3], Color("8a4a24"))
			_bar(image, size, 3, 28, 3, 7, Color("e23b34"))
			_bar(image, size, 89, 28, 4, 4, Color("fff4b0"))
			_bar(image, size, 90, 29, 2, 2, Color("ffffff"))
			_bar(image, size, 1, 36, 8, 3, chrome)
			_bar(image, size, 87, 36, 8, 3, chrome)
			_bar(image, size, 32, 9, 28, 1, dark)  # roof rack and luggage
			_bar(image, size, 34, 10, 1, 2, dark)
			_bar(image, size, 57, 10, 1, 2, dark)
			_bar(image, size, 36, 3, 13, 6, Color("8c5632"))
			_bar(image, size, 36, 5, 13, 1, Color("5c341c"))
			_bar(image, size, 40, 2, 5, 1, Color("5c341c"))
			_bar(image, size, 50, 5, 8, 4, Color("4f7a72"))
			_bar(image, size, 68, 18, 1, 8, dark)  # aerial
		"german":  # a long dark saloon with a straight shoulder line
			var body := Color("33507e")
			_poly(image, size, [2, 28, 6, 25, 22, 24, 34, 15, 58, 15, 72, 25, 89, 27, 94, 31, 94, 41, 2, 41], body)
			_bar(image, size, 35, 15, 22, 1, body.lightened(0.45))
			_poly(image, size, [35, 17, 45, 17, 45, 24, 26, 24], glass)
			_poly(image, size, [48, 17, 57, 17, 68, 24, 48, 24], glass)
			_poly(image, size, [37, 18, 41, 18, 33, 23, 30, 23], shine)
			_poly(image, size, [52, 18, 55, 18, 51, 23, 49, 23], shine)
			_bar(image, size, 25, 25, 45, 1, chrome)
			_bar(image, size, 5, 28, 85, 1, body.lightened(0.35))
			_bar(image, size, 2, 35, 92, 6, Color("1e2a40"))
			_bar(image, size, 4, 35, 88, 1, chrome)
			_bar(image, size, 46, 25, 1, 10, body.darkened(0.45))
			_bar(image, size, 68, 26, 1, 9, body.darkened(0.45))
			_bar(image, size, 27, 26, 1, 8, body.darkened(0.45))
			_bar(image, size, 39, 29, 5, 1, chrome)
			_bar(image, size, 61, 29, 5, 1, chrome)
			_bar(image, size, 2, 29, 6, 4, Color("e23b34"))
			_bar(image, size, 2, 31, 6, 1, Color("8c1620"))
			_bar(image, size, 87, 30, 7, 3, Color("fff4c8"))
			_bar(image, size, 85, 30, 2, 3, Color("ff9a2c"))
			_bar(image, size, 70, 22, 3, 2, dark)  # wing mirror
		"ferrari":  # a low red wedge with side strakes
			var body := Color("e0182c")
			_poly(image, size, [1, 28, 5, 25, 27, 25, 39, 19, 55, 19, 70, 28, 88, 31, 95, 36, 95, 42, 1, 42], body)
			_poly(image, size, [39, 21, 54, 21, 64, 28, 31, 28], glass.darkened(0.2))
			_poly(image, size, [43, 22, 48, 22, 40, 27, 36, 27], shine)
			_bar(image, size, 48, 21, 2, 7, body.darkened(0.25))
			_bar(image, size, 40, 19, 14, 1, body.lightened(0.45))
			_poly(image, size, [66, 28, 88, 32, 88, 33, 66, 29], body.lightened(0.5))
			_bar(image, size, 3, 28, 24, 1, body.lightened(0.45))
			for row in 4:  # the strakes along the door
				_bar(image, size, 29 + row, 30 + row * 2, 24, 1, Color("5c0812"))
			_bar(image, size, 55, 29, 1, 10, body.darkened(0.4))
			_bar(image, size, 1, 39, 94, 3, dark)
			_bar(image, size, 1, 30, 5, 5, dark)
			_bar(image, size, 1, 31, 3, 2, Color("ff5a3c"))
			_bar(image, size, 86, 34, 7, 2, Color("fff4c8"))
			_bar(image, size, 62, 32, 3, 3, Color("ffd23f"))  # the badge
			_bar(image, size, 60, 25, 4, 2, body.darkened(0.3))
		_:  # "lambo": yellow, all angles, a big rear wing
			var body := Color("ffc60a")
			_poly(image, size, [3, 29, 22, 27, 27, 21, 38, 23, 41, 18, 52, 18, 75, 31, 95, 37, 95, 42, 3, 42], body)
			_poly(image, size, [42, 20, 51, 20, 65, 29, 36, 29], Color("34506e"))
			_poly(image, size, [45, 21, 49, 21, 44, 27, 41, 27], glass)
			_poly(image, size, [53, 22, 56, 24, 52, 28, 49, 28], glass)
			_poly(image, size, [52, 18, 75, 31, 73, 31, 51, 19], body.lightened(0.55))
			_poly(image, size, [34, 29, 36, 29, 46, 40, 44, 40], body.darkened(0.4))  # scissor door
			_poly(image, size, [65, 29, 67, 29, 60, 40, 58, 40], body.darkened(0.4))
			_poly(image, size, [24, 28, 34, 28, 31, 35, 26, 35], dark)  # air intake
			_poly(image, size, [27, 22, 37, 24, 36, 26, 25, 26], body.darkened(0.2))
			_bar(image, size, 3, 31, 20, 1, body.lightened(0.4))
			_bar(image, size, 3, 39, 92, 3, dark)
			_poly(image, size, [7, 19, 11, 19, 14, 29, 10, 29], dark)  # the wing
			_bar(image, size, 1, 15, 19, 4, body)
			_bar(image, size, 1, 15, 19, 1, body.lightened(0.5))
			_bar(image, size, 1, 15, 3, 7, body.darkened(0.2))
			_bar(image, size, 3, 33, 4, 3, Color("e2202c"))
			_poly(image, size, [82, 34, 90, 36, 89, 38, 82, 37], Color("fff4c8"))
	_outline(image, ink)
	# wheels: arches, tyres, rims
	for wheel: Vector2 in wheels:
		var sporty: bool = kind == "ferrari" or kind == "lambo"
		var radius := 9.0 if kind == "lambo" and wheel.x < 50.0 else 8.0
		var center := Vector2(wheel.x, 47.5 - radius)
		if kind == "lambo":  # angular arches
			_poly(image, size, [wheel.x - 12, 42, wheel.x - 8, 29, wheel.x + 8, 29, wheel.x + 12, 42], ink)
		else:
			_disc(image, size, center, radius + 2.0, ink, 41.0)
		_disc(image, size, center, radius, Color("17141f"))
		_disc(image, size, center, radius - 1.5, Color("2b2836"))
		match kind:
			"lada":  # a plain cap
				_disc(image, size, center, 4.0, Color("8d909c"))
				_disc(image, size, center, 1.5, chrome)
			"german":  # alloys with holes
				_disc(image, size, center, 5.5, chrome)
				for hole in [Vector2(-2.6, -2.6), Vector2(2.6, -2.6), Vector2(-2.6, 2.6), Vector2(2.6, 2.6)]:
					_disc(image, size, center + hole, 1.2, dark)
				_disc(image, size, center, 1.2, dark)
			_:  # five spokes
				_disc(image, size, center, 6.0, chrome if sporty else dark)
				_disc(image, size, center, 4.5, dark)
				for i in 5:
					var way := Vector2.from_angle(-PI / 2.0 + i * TAU / 5.0)
					for step in 6:
						_disc(image, size, center + way * step, 0.8, chrome)
				_disc(image, size, center, 1.5, Color("ffd23f"))
	if kind == "lada":  # the exhaust pipe hangs low
		_bar(image, size, 0, 41, 8, 2, Color("6a6470"))
	return image


func _bar(image: Image, size: float, x: float, y: float, w: float, h: float, color: Color) -> void:
	image.fill_rect(Rect2i(roundi(x * size), roundi(y * size), maxi(1, roundi(w * size)),
		maxi(1, roundi(h * size))), color)


## A filled polygon, points as x, y pairs on the full-size grid.
func _poly(image: Image, size: float, points: Array, color: Color) -> void:
	var shape := PackedVector2Array()
	for i in range(0, points.size(), 2):
		shape.append(Vector2(points[i], points[i + 1]) * size)
	var box := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		box = box.expand(point)
	for y in range(maxi(0, floori(box.position.y)), mini(image.get_height(), ceili(box.end.y))):
		for x in range(maxi(0, floori(box.position.x)), mini(image.get_width(), ceili(box.end.x))):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), shape):
				image.set_pixel(x, y, color)


## A filled circle; nothing below the line "floor_at" is painted.
func _disc(image: Image, size: float, center: Vector2, radius: float, color: Color, floor_at: float = 48.0) -> void:
	var middle := center * size
	var reach := maxf(0.6, radius * size)
	var lowest := mini(mini(image.get_height(), ceili(middle.y + reach)), roundi(floor_at * size) + 1)
	for y in range(maxi(0, floori(middle.y - reach)), lowest):
		for x in range(maxi(0, floori(middle.x - reach)), mini(image.get_width(), ceili(middle.x + reach))):
			if Vector2(x + 0.5, y + 0.5).distance_to(middle) <= reach:
				image.set_pixel(x, y, color)


## A one-pixel dark line around everything painted so far.
func _outline(image: Image, ink: Color) -> void:
	var source: Image = image.duplicate()
	for y in image.get_height():
		for x in image.get_width():
			if source.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near := Vector2i(x, y) + step
				if near.x >= 0 and near.y >= 0 and near.x < image.get_width() and near.y < image.get_height() \
						and source.get_pixel(near.x, near.y).a > 0.0:
					image.set_pixel(x, y, ink)
					break
