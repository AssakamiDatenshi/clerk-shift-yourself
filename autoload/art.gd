extends Node
## Art access point. A PNG in assets/sprites replaces the code-drawn placeholder.
## All sprites use a 32x32 grid (Aseprite export), filter Nearest.

const PixelFont := preload("res://scripts/pixel_font.gd")
const Painter := preload("res://scripts/char_painter.gd")
const TileArt := preload("res://scripts/tile_art.gd")
const TileLoader := preload("res://scripts/tile_loader.gd")
const CharacterArt := preload("res://scripts/character_art.gd")
const CarArt := preload("res://scripts/car_art.gd")
const SpriteArt := preload("res://scripts/sprite_art.gd")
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
var _sprites: Dictionary = {}   # name -> SpriteArt or null
var _reported: Dictionary = {}  # paths already reported as missing
var _log_missing := false
var _font: Font


func _ready() -> void:
	# "--art-log" on the command line (before or after "--") reports every missing PNG once
	_log_missing = (OS.get_cmdline_args() + OS.get_cmdline_user_args()).has("--art-log") \
		or OS.get_environment("CLERK_ART_LOG") == "1"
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


# ---------------------------------------------------------------- pictures

## Texture from assets/sprites/<name>.png or null if the file does not exist. Run from the
## sources, the PNG is read as it lies on disk, so a fresh export shows up without an import.
func texture(sprite_name: String) -> Texture2D:
	if _cache.has(sprite_name):
		return _cache[sprite_name]
	var path := SPRITES + sprite_name + ".png"
	var result: Texture2D = null
	var raw := FileAccess.file_exists(path)
	if raw and (OS.has_feature("editor") or not ResourceLoader.exists(path)):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image:
			result = ImageTexture.create_from_image(image)
	elif ResourceLoader.exists(path):
		result = load(path)
	_cache[sprite_name] = result
	return result


## The picture with the facts of its sidecar (scripts/sprite_art.gd) or null, silently.
func find(sprite_name: String) -> SpriteArt:
	if _sprites.has(sprite_name):
		return _sprites[sprite_name]
	var result: SpriteArt = null
	var picture := texture(sprite_name)
	if picture:
		var meta: Dictionary = {}
		var side := SPRITES + sprite_name + ".json"
		if FileAccess.file_exists(side):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(side))
			if parsed is Dictionary:
				meta = parsed
		result = SpriteArt.new()
		result.setup(sprite_name, picture, meta)
	_sprites[sprite_name] = result
	return result


## As find(), for a picture the game needs: if it is not there, the code drawing takes over
## and the path is reported (see missing).
func sprite(sprite_name: String) -> SpriteArt:
	var result := find(sprite_name)
	if not result:
		missing(sprite_name)
	return result


## Prints "ART MISSING <path>" once per path when the art log is on.
func missing(sprite_name: String) -> void:
	if not _log_missing or _reported.has(sprite_name):
		return
	_reported[sprite_name] = true
	print("ART MISSING %s%s.png" % [SPRITES.trim_prefix("res://"), sprite_name])


## Draws a frame with its origin (or the given anchor) at "at"; false if there is no PNG:
##   if not Art.blit(self, "screens/morning_sky", Vector2.ZERO): _draw_sky()
func blit(ci: CanvasItem, sprite_name: String, at: Vector2, frame: int = 0, color: Color = Color.WHITE,
		anchor: Vector2 = Vector2.ZERO, scale: float = 1.0) -> bool:
	var found := sprite(sprite_name)
	if found:
		found.draw(ci, at, frame, color, anchor, scale)
	return found != null


## Draws a nine-patch over an area; false if there is no PNG.
func patch(ci: CanvasItem, sprite_name: String, area: Rect2, frame: int = 0, color: Color = Color.WHITE) -> bool:
	var found := sprite(sprite_name)
	if found:
		found.draw_patch(ci, area, frame, color)
	return found != null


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


## Animations of a character as SpriteFrames: PNG strips, layers of the hero or the
## placeholder (scripts/character_art.gd).
func frames(look: Dictionary) -> SpriteFrames:
	var signature := str(look)
	if not _frames.has(signature):
		_frames[signature] = CharacterArt.frames(look)
	return _frames[signature]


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


## Draws one 32x32 object. level selects the floor (colours of data/palettes.json, the
## "<name>_<level+1>" PNG), variant the look and the joins (scripts/tile_loader.gd).
func draw_tile(ci: CanvasItem, tile: String, pos: Vector2, level: int = 0, variant: int = 0) -> void:
	if not TileLoader.draw(ci, tile, pos, level, variant):
		TileArt.draw(ci, tile, pos, level, variant)


var _shadow: Texture2D


## Soft round shadow under characters and objects.
func shadow_texture() -> Texture2D:
	if not _shadow:
		_shadow = texture("fx/shadow")
	if not _shadow:
		missing("fx/shadow")
		var image := Image.create_empty(22, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 22:
				var d := Vector2((x - 10.5) / 11.0, (y - 3.5) / 4.0).length()
				if d < 1.0:  # darkest under the feet, fading out at the edge
					image.set_pixel(x, y, Color(0.03, 0.01, 0.08,
						0.46 if d < 0.55 else 0.32 if d < 0.78 else 0.16))
		_shadow = ImageTexture.create_from_image(image)
	return _shadow


# ---------------------------------------------------------------- cars (scripts/car_art.gd)

const TRAFFIC := CarArt.TRAFFIC


## pos is the bottom-left corner of a car, facing right.
func draw_car(ci: CanvasItem, pos: Vector2, tier: int, model: String, size: float = 1.0) -> void:
	CarArt.draw_car(ci, pos, tier, model, size)


## The hero's current car as a texture facing right.
func hero_car(tier: int, model: String) -> Texture2D:
	return CarArt.hero_car(tier, model)


## An ordinary car of the traffic, facing right.
func traffic_car(id: String) -> Texture2D:
	return CarArt.traffic_car(id)
