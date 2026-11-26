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
	_font = load(custom) if ResourceLoader.exists(custom) else PixelFont.build(ThemeDB.fallback_font)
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


func hero_look() -> Dictionary:
	var run: Dictionary = GameState.run
	var suit := int(run.get("suit", 0))
	var look: Dictionary = run.get("look", {"hair": 0, "glasses": 0, "care": 0})
	var boss := GameState.level() >= 4
	return {
		"skin": SKINS[3] if int(look["care"]) == 0 else SKINS[0],
		"hair": HAIRS[1] if int(look["hair"]) < 2 else HAIRS[2],
		"style": [Painter.BOWL, Painter.NEAT, Painter.SLICK][int(look["hair"])],
		"shirt": [Color("9a8a5e"), Color("3d5a80"), Color("1f1f2e")][suit],
		"pants": [Color("5f5640"), Color("2c3e58"), Color("15151f")][suit],
		"shoes": [Color("4a3728"), Color("2b2018"), Color("0d0b10")][suit],
		"tie": [Color("5f7a3a"), Color("a23244"), Color("e01e37")][suit],
		# the boss always wears black shades
		"glasses": 3 if boss else [1, 2, 3][int(look["glasses"])],
		"mood": "smile" if int(look["care"]) >= 2 else "neutral",
		"face_always": true, "female": false, "car": int(run.get("car", 0)),
		"sprites": ["hero_suit%d" % suit, "hero"],
	}


## Stable look of a staff member: type decides clothes and expression, the id the rest.
func person_look(info: Dictionary) -> Dictionary:
	var id: String = info["id"]
	var type: String = info["type"]
	var female: bool = info.get("female", false)
	var h: int = absi(hash(id))
	var styles: Array = [Painter.LONG, Painter.BUN, Painter.CURLY] if female \
		else [Painter.NEAT, Painter.SLICK, Painter.BALD, Painter.NEAT, Painter.MESSY]
	var look := {
		"skin": SKINS[h % SKINS.size()],
		"hair": HAIRS[(h / 7) % HAIRS.size()],
		"style": styles[(h / 11) % styles.size()],
		"shirt": SHIRTS[(h / 13) % SHIRTS.size()],
		"pants": [Color("35364a"), Color("4a3b46"), Color("2f4446")][(h / 17) % 3],
		"shoes": Color("231b24"),
		"tie": Color(0, 0, 0, 0),
		"glasses": 2 if (h / 19) % 4 == 0 else 0,
		"mood": "neutral", "female": female,
		"sprites": [id, "staff_" + type, "staff"],
	}
	match type:
		"sycophant":  # bright clothes, wide smile, bow-bright tie
			look["shirt"] = [Color("e2739f"), Color("ef955a"), Color("c873dc")][h % 3]
			look["tie"] = Color(0, 0, 0, 0) if female else Color("ffd23f")
			look["mood"] = "smile"
		"workaholic":  # rolled sleeves, loose tie, tired eyes
			look["shirt"] = [Color("e4e7ef"), Color("bccbe0"), Color("d2dcc8")][h % 3]
			look["tie"] = Color("3d4f7a")
			look["rolled"] = true
			look["mood"] = "tired"
			if not female:
				look["style"] = Painter.MESSY
		"gossip":  # a bright scarf and an open mouth
			look["shirt"] = [Color("4fae9f"), Color("9072da"), Color("d9a93c")][h % 3]
			look["scarf"] = [Color("ff5d73"), Color("ffd23f"), Color("45d0ff")][(h / 3) % 3]
			look["mood"] = "chatty"
			if not female:
				look["style"] = Painter.CURLY
		"key":  # dark jackets, stern faces, each one different
			look["shirt"] = [Color("33406a"), Color("5a2f4c"), Color("2f5544"), Color("6a3b2a"), Color("2d2c3c")][h % 5]
			look["tie"] = Color(0, 0, 0, 0) if female else [Color("d63a3a"), Color("e8b83a"), Color("3ac4d6")][(h / 5) % 3]
			look["mood"] = "stern"
			look["glasses"] = [0, 2, 1][(h / 23) % 3]
	return look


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
				if d < 1.0:
					image.set_pixel(x, y, Color(0.03, 0.01, 0.08, 0.42 if d < 0.65 else 0.22))
		_shadow = ImageTexture.create_from_image(image)
	return _shadow


# ---------------------------------------------------------------- cars

## pos is the bottom-left corner of a car (placeholder 96x48), facing right.
## Files: street/car_1.png (Lada), car_2.png (German), car_ferrari.png, car_lambo.png.
func draw_car(ci: CanvasItem, pos: Vector2, tier: int, model: String) -> void:
	pos = pos.round()
	var sprite := texture("street/car_" + (model if model != "" else str(tier)))
	if sprite:
		ci.draw_texture(sprite, pos - Vector2(0, sprite.get_height()))
		return
	var body: Color = [Color("777777"), Color("8c8f5a"), Color("3b4f6e"), Color("d61f30")][tier]
	if model == "lambo":
		body = Color("f4c20d")
	var top := pos + Vector2(0, -48)
	if tier >= 3:  # low and wide
		ci.draw_rect(Rect2(top + Vector2(24, 14), Vector2(40, 12)), body.lightened(0.1))
		ci.draw_rect(Rect2(top + Vector2(30, 16), Vector2(28, 8)), Color("9fe6ff"))
		ci.draw_rect(Rect2(top + Vector2(0, 26), Vector2(96, 14)), body)
	else:
		ci.draw_rect(Rect2(top + Vector2(18, 4), Vector2(48, 20)), body)
		ci.draw_rect(Rect2(top + Vector2(22, 8), Vector2(18, 14)), Color("9fe6ff"))
		ci.draw_rect(Rect2(top + Vector2(44, 8), Vector2(18, 14)), Color("9fe6ff"))
		ci.draw_rect(Rect2(top + Vector2(0, 22), Vector2(96, 18)), body)
		if tier == 1:  # rust
			ci.draw_rect(Rect2(top + Vector2(8, 30), Vector2(10, 6)), Color("7a4326"))
			ci.draw_rect(Rect2(top + Vector2(60, 26), Vector2(8, 4)), Color("7a4326"))
	for wheel in [14, 66]:
		ci.draw_rect(Rect2(top + Vector2(wheel, 34), Vector2(16, 14)), Color("0b0b10"))
		ci.draw_rect(Rect2(top + Vector2(wheel + 5, 38), Vector2(6, 6)), Color("b9bec9"))
	ci.draw_rect(Rect2(top + Vector2(92, 28), Vector2(4, 5)), Color("fff3a0"))
	ci.draw_rect(Rect2(top + Vector2(0, 28), Vector2(4, 5)), Color("ff4040"))
