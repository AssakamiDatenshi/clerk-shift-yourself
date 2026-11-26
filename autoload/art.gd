extends Node
## Art access point. A PNG in assets/sprites replaces the code-drawn placeholder.
## All sprites use a 32x32 grid (Aseprite export), filter Nearest.

const PixelFont := preload("res://scripts/pixel_font.gd")
const CELL := 32
const FONT_SIZE := 11  # the pixel font; bigger text uses whole multiples
const SPRITES := "res://assets/sprites/"
const DIR_DOWN := 0
const DIR_LEFT := 1
const DIR_RIGHT := 2
const DIR_UP := 3
const SKINS := [Color("f0c29a"), Color("e0a87c"), Color("c98d62"), Color("f6d3b3")]
const HAIRS := [Color("3b2618"), Color("6b4423"), Color("1c1c24"), Color("b8863b"), Color("8d8d95"), Color("8a2f1d")]
const SHIRTS := [Color("c7ccd6"), Color("5b7fb8"), Color("9a5b8f"), Color("5f9a6b"), Color("c0734f"), Color("d6c15a"), Color("6d6d85"), Color("4fa3a5")]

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

func hero_look() -> Dictionary:
	var run: Dictionary = GameState.run
	var suit := int(run.get("suit", 0))
	var look: Dictionary = run.get("look", {"hair": 0, "glasses": 0, "care": 0})
	return {
		"skin": SKINS[3] if int(look["care"]) == 0 else SKINS[0],
		"hair": HAIRS[0] if int(look["hair"]) < 2 else HAIRS[2],
		"style": int(look["hair"]),
		"shirt": [Color("8a7f63"), Color("3d5a80"), Color("17171f")][suit],
		"pants": [Color("5a5446"), Color("2c3e58"), Color("101016")][suit],
		"tie": [Color("6e6a3a"), Color("8c2f39"), Color("d62828")][suit],
		# the boss always wears black shades
		"glasses": 3 if GameState.level() >= 4 else [1, 2, 3][int(look["glasses"])],
		"sprites": ["characters/hero_suit%d" % suit, "characters/hero"],
	}


## Stable random look for a staff member.
func person_look(id: String, type: String) -> Dictionary:
	var h: int = absi(hash(id))
	return {
		"skin": SKINS[h % SKINS.size()],
		"hair": HAIRS[(h / 7) % HAIRS.size()],
		"style": [1, 2, 3, 4, 3][(h / 11) % 5],
		"shirt": SHIRTS[(h / 13) % SHIRTS.size()],
		"pants": Color("33343f"),
		"tie": Color("a23b3b") if (h / 17) % 3 == 0 else Color(0, 0, 0, 0),
		"glasses": 2 if (h / 19) % 4 == 0 else 0,
		"sprites": ["characters/" + id, "characters/staff_" + type, "characters/staff"],
	}


func assistant_look() -> Dictionary:
	return {"skin": SKINS[0], "hair": HAIRS[3], "style": 1, "shirt": Color("e8e8ef"),
		"pants": Color("2b2b36"), "tie": Color("2f9e6f"), "glasses": 0,
		"sprites": ["characters/assistant"]}


## Draws a 32x32 character. pos is the top-left corner of the cell.
## Sprite sheet layout: rows = down, left, right, up; columns = animation frames.
func draw_character(ci: CanvasItem, pos: Vector2, look: Dictionary, dir: int = DIR_DOWN, frame: int = 0) -> void:
	pos = pos.round()
	var sheet := _first_texture(look["sprites"])
	if sheet:
		var columns := maxi(1, sheet.get_width() / CELL)
		var rows := maxi(1, sheet.get_height() / CELL)
		var source := Rect2((frame % columns) * CELL, (dir if dir < rows else 0) * CELL, CELL, CELL)
		ci.draw_texture_rect_region(sheet, Rect2(pos, Vector2(CELL, CELL)), source)
		return
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	var shirt: Color = look["shirt"]
	var pants: Color = look["pants"]
	var step := frame % 2
	_px(ci, pos, 4, 14, 8, 2, Color(0, 0, 0, 0.28))
	_px(ci, pos, 5, 11, 2, 4 - step, pants)
	_px(ci, pos, 9, 11, 2, 3 + step, pants)
	_px(ci, pos, 4, 7, 8, 5, shirt)
	_px(ci, pos, 3, 7, 1, 4, shirt.darkened(0.25))
	_px(ci, pos, 12, 7, 1, 4, shirt.darkened(0.25))
	_px(ci, pos, 3, 11, 1, 1, skin)
	_px(ci, pos, 12, 11, 1, 1, skin)
	_px(ci, pos, 4, 1, 8, 6, skin)
	var tie: Color = look["tie"]
	if dir == DIR_DOWN and tie.a > 0.0:
		_px(ci, pos, 6, 7, 4, 1, Color.WHITE)
		_px(ci, pos, 7, 7, 2, 4, tie)
	var style: int = look["style"]
	match style:
		0:  # bowl cut, plastered down
			_px(ci, pos, 3, 0, 10, 3, hair)
			_px(ci, pos, 3, 3, 1, 2, hair)
			_px(ci, pos, 12, 3, 1, 2, hair)
			_px(ci, pos, 5, 1, 4, 1, hair.lightened(0.35))
		1:  # neat
			_px(ci, pos, 4, 0, 8, 2, hair)
			_px(ci, pos, 4, 2, 1, 2, hair)
		2:  # slicked back
			_px(ci, pos, 4, 0, 8, 2, hair)
			_px(ci, pos, 5, 0, 5, 1, hair.lightened(0.3))
			_px(ci, pos, 11, 2, 1, 2, hair)
		3:  # long
			_px(ci, pos, 3, 0, 10, 2, hair)
			_px(ci, pos, 3, 2, 1, 6, hair)
			_px(ci, pos, 12, 2, 1, 6, hair)
		_:  # balding
			_px(ci, pos, 4, 1, 1, 3, hair)
			_px(ci, pos, 11, 1, 1, 3, hair)
	if dir == DIR_UP:
		_px(ci, pos, 4, 1, 8, 5 if style != 4 else 3, hair)
		return
	var glasses: int = look["glasses"]
	var eye := Color("101018")
	var eyes: Array = [6, 9]
	if dir == DIR_LEFT:
		eyes = [5]
		_px(ci, pos, 9, 1, 3, 3, hair)
	elif dir == DIR_RIGHT:
		eyes = [10]
		_px(ci, pos, 4, 1, 3, 3, hair)
	for x in eyes:
		if glasses == 1:
			_px(ci, pos, x - 1, 3, 3, 3, eye)
			_px(ci, pos, x, 4, 1, 1, Color("d8f4ff"))
		elif glasses == 2:
			_px(ci, pos, x - 1, 3, 3, 1, Color("8a8f9c"))
			_px(ci, pos, x, 4, 1, 1, eye)
		elif glasses == 3:
			_px(ci, pos, x - 1, 3, 3, 2, Color("05050a"))
		else:
			_px(ci, pos, x, 4, 1, 1, eye)
	if glasses == 3 and eyes.size() == 2:
		_px(ci, pos, 7, 3, 2, 1, Color("05050a"))


## One "art pixel" of the placeholders is 2x2 screen pixels (16x16 art grid in a 32x32 cell).
func _px(ci: CanvasItem, pos: Vector2, x: int, y: int, w: int, h: int, color: Color) -> void:
	ci.draw_rect(Rect2(pos + Vector2(x * 2, y * 2), Vector2(w * 2, h * 2)), color)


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
	var c := func(key: String) -> Color: return color(level, key)
	match tile:
		"floor":
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), c.call("floor_alt" if variant % 2 else "floor"))
			_px(ci, pos, (variant * 5) % 14, (variant * 11) % 14, 1, 1, c.call("floor").darkened(0.25))
		"carpet":
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), c.call("carpet"))
			_px(ci, pos, 3, 3, 2, 2, c.call("carpet_spot"))
			_px(ci, pos, 11, 11, 2, 2, c.call("carpet_spot"))
		"roof_floor":
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), c.call("roof_floor"))
			_px(ci, pos, 0, 15, 16, 1, c.call("roof_line"))
			_px(ci, pos, 15, 0, 1, 16, c.call("roof_line"))
		"roof_edge":
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), c.call("night_sky"))
			_px(ci, pos, 2, 6 + variant % 6, 5, 10 - variant % 6, c.call("skyline_far"))
			_px(ci, pos, 9, 3 + variant % 8, 5, 13 - variant % 8, c.call("skyline_near"))
			_px(ci, pos, 3, 11, 1, 1, c.call("window_warm"))
			_px(ci, pos, 11, 12, 1, 1, c.call("window_neon"))
		"wall":
			var wall: Color = c.call("wall")
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), wall.darkened(0.35))
			_px(ci, pos, 0, 0, 16, 10, wall.darkened(0.15))
			_px(ci, pos, 0, 0, 16, 1, wall)
			_px(ci, pos, 0, 10, 16, 1, wall.darkened(0.55))
		"glass":
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), c.call("glass"))
			_px(ci, pos, 0, 0, 16, 1, c.call("glass_edge"))
			_px(ci, pos, 0, 15, 16, 1, c.call("glass_frame"))
			_px(ci, pos, 3, 3, 1, 6, c.call("glass_shine"))
			_px(ci, pos, 5, 2, 1, 3, c.call("glass_shine"))
		"desk", "my_desk":
			_px(ci, pos, 1, 5, 14, 9, c.call("desk_wood"))
			_px(ci, pos, 1, 12, 14, 2, c.call("desk_shade"))
			_px(ci, pos, 4, 1, 8, 7, c.call("monitor"))
			_px(ci, pos, 5, 2, 6, 4, c.call("screen"))
			_px(ci, pos, 6, 3, 3, 1, c.call("screen_text" if tile == "desk" else "my_screen_text"))
			_px(ci, pos, 5, 9, 6, 2, c.call("keyboard"))
			if tile == "my_desk":
				_px(ci, pos, 12, 9, 2, 2, c.call("mug"))
		"shelf":
			_px(ci, pos, 0, 0, 16, 16, c.call("shelf"))
			for row in [1, 6, 11]:
				for i in 5:
					_px(ci, pos, 1 + i * 3, row, 2, 4,
						c.call("folder_%d" % (1 + (i + row + variant) % 4)))
		"sort_table":
			_px(ci, pos, 0, 3, 16, 11, c.call("sort_table"))
			_px(ci, pos, 1, 5, 4, 5, c.call("tray_red"))
			_px(ci, pos, 6, 5, 4, 5, c.call("tray_blue"))
			_px(ci, pos, 11, 5, 4, 5, c.call("tray_yellow"))
		"plant":
			_px(ci, pos, 5, 10, 6, 5, c.call("pot"))
			_px(ci, pos, 3, 4, 10, 6, c.call("leaf"))
			_px(ci, pos, 6, 1, 4, 5, c.call("leaf_light"))
		"elevator":
			_px(ci, pos, 0, 0, 16, 16, c.call("elevator_frame"))
			_px(ci, pos, 2, 2, 6, 14, c.call("elevator_door"))
			_px(ci, pos, 8, 2, 6, 14, c.call("elevator_door_alt"))
			_px(ci, pos, 7, 0, 2, 2, c.call("elevator_lamp"))
		"cafeteria":
			_px(ci, pos, 0, 6, 16, 8, c.call("counter"))
			_px(ci, pos, 0, 12, 16, 2, c.call("counter_shade"))
			_px(ci, pos, 2, 3, 5, 4, c.call("food_a"))
			_px(ci, pos, 9, 4, 5, 3, c.call("food_b"))
		"meeting_table":
			_px(ci, pos, 0, 2, 16, 12, c.call("meeting_edge"))
			_px(ci, pos, 1, 3, 14, 9, c.call("meeting_top"))
			_px(ci, pos, 3, 5, 4, 3, c.call("meeting_paper"))
		"boss_desk":
			_px(ci, pos, 0, 3, 16, 12, c.call("boss_shade"))
			_px(ci, pos, 0, 3, 16, 8, c.call("boss_wood"))
			_px(ci, pos, 1, 4, 14, 1, c.call("boss_light"))
			if variant % 3 == 1:
				_px(ci, pos, 4, 5, 6, 4, c.call("boss_item"))
		"red_chair":
			_px(ci, pos, 2, 0, 12, 12, c.call("chair"))
			_px(ci, pos, 4, 2, 8, 8, c.call("chair_light"))
			_px(ci, pos, 1, 8, 3, 6, c.call("chair_dark"))
			_px(ci, pos, 12, 8, 3, 6, c.call("chair_dark"))
			_px(ci, pos, 4, 10, 8, 4, c.call("chair_seat"))
			_px(ci, pos, 6, 4, 1, 1, c.call("chair_dark"))
			_px(ci, pos, 9, 4, 1, 1, c.call("chair_dark"))
		"paper":
			_px(ci, pos, 4, 3, 8, 10, c.call("paper"))
			_px(ci, pos, 5, 5, 6, 1, c.call("paper_ink"))
			_px(ci, pos, 5, 7, 6, 1, c.call("paper_ink"))
			_px(ci, pos, 5, 9, 4, 1, c.call("paper_ink"))
		_:
			ci.draw_rect(Rect2(pos, Vector2(32, 32)), Color.MAGENTA)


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
