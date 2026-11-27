extends Node
## Developer tool: renders today's code-drawn placeholders into PNG files named like their
## targets in assets/sprites, and writes sizes.json with the frame size and origin of each.
## References for the artists only: never import or trace them into art_src.
## godot --path . res://tests/art_refs.tscn --quit-after 20000 -- <folder>

const FloorMap := preload("res://scripts/floor_map.gd")
const OfficeView := preload("res://scripts/office_view.gd")
const TileArt := preload("res://scripts/tile_art.gd")
const TileLoader := preload("res://scripts/tile_loader.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Painter := preload("res://scripts/char_painter.gd")
const Staff := preload("res://scripts/staff.gd")
const Looks := preload("res://scripts/looks.gd")
const Crowd := preload("res://scripts/street_crowd.gd")
const CarArt := preload("res://scripts/car_art.gd")
const Facades := preload("res://scripts/street_facades.gd")
const Map := preload("res://scripts/street_map.gd")
const WatchFace := preload("res://scripts/watch_face.gd")
const Icons := preload("res://scripts/icons.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const FILES := ["user://agent_art_settings.json", "user://agent_art_run.json", "user://agent_art_stats.json"]
const SEEDS := 120
const SLOT := Vector2i(160, 160)
const AT := Vector2i(64, 96)       # the cell inside a slot
const BIG_SLOT := Vector2i(320, 256)
const BIG_AT := Vector2i(112, 96)
const BIG := ["decor_hero_mat", "decor_hero_rug", "decor_rug", "decor_helipad", "decor_logo", "decor_skylight"]
## How many different looks the game can ask for (office_view.gd): 8, with these exceptions.
const LOOK_COUNT := {"desk": 16, "office_chair": 15, "side_window": 2}

var folder := ""
var sizes := {}                    # target name -> {"w", "h", "origin", "frames"}
var unused: Array = []             # tiles the game can draw but no plan places
var crew := {}                     # level -> [most colleagues seen, the seed that gave them]


func _ready() -> void:
	Config.path = FILES[0]
	SaveManager.path = FILES[1]
	Stats.path = FILES[2]
	Stats.load_stats()
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("usage (windowed): -- <folder>")
		get_tree().quit(1)
		return
	folder = args[0]
	Effects.quality = "high"
	Effects.presets["high"]["blob_shadows"] = false
	GameState.new_run("Артур")
	await _tiles(_usage())
	_characters()
	await _street()
	await _interface()
	var file := FileAccess.open(folder + "/sizes.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(sizes, " "))
	file.close()
	for path in FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("art_refs: OK, %d targets" % sizes.size())
	Sound.quit_game()


func _save(image: Image, name_of_target: String, frame: Vector2i, origin: Vector2i = Vector2i.ZERO, frames: int = 1,
		category: String = "") -> void:
	var path := "%s/%s/%s.png" % [folder, category, name_of_target]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	sizes[name_of_target] = {"w": frame.x, "h": frame.y, "origin": [origin.x, origin.y], "frames": frames,
		"category": category}


## Draws many slots on one transparent page and returns them as separate images.
func _render(painters: Array, slot: Vector2i) -> Array:
	var result: Array = []
	var columns := maxi(1, 2048 / slot.x)
	var per_page := columns * maxi(1, 2048 / slot.y)
	var from := 0
	while from < painters.size():
		var page := painters.slice(from, from + per_page)
		var view := SubViewport.new()
		view.size = Vector2i(columns * slot.x, ceili(page.size() / float(columns)) * slot.y)
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		for i in page.size():
			var node: Node2D = DrawNode.make(view, page[i])
			node.position = Vector2((i % columns) * slot.x, (i / columns) * slot.y)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		for i in page.size():
			result.append(image.get_region(Rect2i(Vector2i((i % columns) * slot.x, (i / columns) * slot.y), slot)))
		view.queue_free()
		from += per_page
	return result


# ---------------------------------------------------------------- tiles

## Every tile the floors use: name -> {level -> {high bits -> true}}.
func _usage() -> Dictionary:
	var used := {}
	var note := func(tile: String, level: int, high: int):
		if not used.has(tile):
			used[tile] = {}
		if not used[tile].has(level):
			used[tile][level] = {}
		used[tile][level][high] = true
	var joiner := OfficeView.new()
	for level in 5:
		for run_seed in SEEDS + 1:
			var map := FloorMap.new()
			if run_seed == SEEDS:
				GameState.run.erase("seed")          # the hand-made plan
			else:
				GameState.run["seed"] = run_seed * 7919 + 13
			GameState.run["cabinet"] = {"level": run_seed % 3,
				"stations": Cabinet.STATIONS if run_seed % 2 == 0 else []}
			map.load_floor(GameState.position_floor(level))
			var people: int = map.seats.size() + map.walker_spots.size()
			if run_seed < SEEDS and people > int(crew.get(level, [0, 0])[0]):
				crew[level] = [people, run_seed * 7919 + 13]
			for cell in map.grounds:
				var covering: String = map.grounds[cell]
				note.call(covering, level, 0)
				for side in [["trim_top", Vector2i.UP], ["trim_left", Vector2i.LEFT]]:
					var other: Vector2i = cell + side[1]
					if map.grounds.has(other) and map.grounds[other] != covering and not map.is_wall(cell) \
							and not map.is_wall(other):
						note.call(side[0], level, 0)
				if level >= OfficeView.RUG_FROM_LEVEL and covering in ["carpet", "meeting_carpet"]:
					for side in ["rug_top", "rug_bottom", "rug_left", "rug_right"]:
						note.call(side, level, 0)
				if map.objects.has(cell):
					var tile: String = map.objects[cell]
					var high: int = joiner._joined(map, cell, tile)
					if tile != "side_window":
						if map.is_wall(cell) and map.is_wall(cell + Vector2i.DOWN):
							tile = "wall_top"
						elif map.is_wall(cell):
							high = OfficeView.WALL_STYLES.get(map.grounds.get(cell + Vector2i.DOWN, ""), 0)
							if tile in TileLoader.ON_WALL:
								note.call("wall", level, high)
					note.call(tile, level, high)
			for y in map.decor.size():
				for symbol in map.decor[y]:
					if OfficeView.DECOR.has(symbol):
						note.call("decor_" + OfficeView.DECOR[symbol], level, 0)
		note.call("office_chair", level, 0)
		note.call("cabinet_door", level, 0)
	joiner.free()
	GameState.run.erase("seed")
	GameState.run.erase("cabinet")
	note.call("paper", 0, 0)
	var all: Array = FloorMap.OBJECTS.values() + FloorMap.GROUNDS.values()
	for decor in OfficeView.DECOR.values():
		all.append("decor_" + decor)
	for tile in all:
		if not used.has(tile):
			unused.append(tile)
			note.call(tile, 0, 0)
	print("art_refs: no plan places ", unused)
	return used


func _tiles(used: Dictionary) -> void:
	var names := used.keys()
	names.sort()
	for tile: String in names:
		if tile == "cabinet_door":
			continue
		var jobs: Array = []    # [level, high]
		var levels: Array = used[tile].keys()
		levels.sort()
		for level: int in levels:
			var highs: Array = used[tile][level].keys()
			highs.sort()
			for high: int in highs:
				jobs.append([level, high])
		var count: int = LOOK_COUNT.get(tile, 8)
		var big: bool = tile in BIG
		var at: Vector2i = BIG_AT if big else AT
		var ground: bool = tile in FloorMap.GROUNDS.values() or tile == "wall" or tile == "wall_top" 			or tile in TileLoader.ON_WALL
		var painters: Array = []
		for job in jobs:
			for variant in count:
				painters.append(func(ci: CanvasItem):
					TileArt.draw(ci, tile, Vector2(at), job[0], variant + job[1] * 16))
		var images: Array = await _render(painters, BIG_SLOT if big else SLOT)
		# one frame size for the whole target: the cell and everything drawn outside it
		var box := Rect2i(at, Vector2i(32, 32))
		for image: Image in images:
			var painted: Rect2i = image.get_used_rect()
			if painted.size != Vector2i.ZERO and not ground:   # floors and walls fill one cell
				box = box.merge(painted)
		var shown := {}     # level -> {high -> [images]}
		var most := 1       # looks that differ
		for i in jobs.size():
			var looks: Array = []
			var hashes := {}
			var period := 1
			for variant in count:
				var piece: Image = (images[i * count + variant] as Image).get_region(box)
				var key := hash(piece.get_data())
				if not hashes.has(key):
					hashes[key] = true
					period = variant + 1
				looks.append(piece)
			most = maxi(most, hashes.size())
			if not shown.has(jobs[i][0]):
				shown[jobs[i][0]] = {}
			shown[jobs[i][0]][jobs[i][1]] = looks.slice(0, period)
		# floors that look the same share one picture
		var signatures := {}
		for level in shown:
			var data := PackedByteArray()
			for high in shown[level]:
				for piece: Image in shown[level][high]:
					data.append_array(piece.get_data())
			signatures[level] = hash(data)
		var same := true
		for level in shown:
			for other in shown:
				for high in shown[level]:
					if shown[other].has(high) and hash((shown[level][high][0] as Image).get_data()) \
							!= hash((shown[other][high][0] as Image).get_data()):
						same = false
		var frames := mini(count, maxi(1, most))
		var targets := {}
		for level in shown:
			var base := "tiles/" + tile if same else "tiles/%s_%d" % [tile, level + 1]
			for high in shown[level]:
				var tag := ""
				if tile in TileLoader.ON_WALL:
					tag = ""
				elif tile in TileLoader.JOINED:
					tag = "/m%d" % high
				elif high != 0:
					tag = "/s%d" % high
				elif shown[level].size() > 1:
					tag = "/s0"
				targets[base + tag] = [shown[level][high], level]
		for target: String in targets:
			var looks: Array = targets[target][0]
			var strip := Image.create_empty(box.size.x * looks.size(), box.size.y, false, Image.FORMAT_RGBA8)
			for i in looks.size():
				strip.blit_rect(looks[i], Rect2i(Vector2i.ZERO, box.size), Vector2i(i * box.size.x, 0))
			_save(strip, target, box.size, at - box.position, looks.size(), "office")
			sizes[target]["unused"] = tile in unused
			sizes[target]["floors"] = levels.map(func(level): return level + 1) if same else [targets[target][1] + 1]
			sizes[target]["looks"] = frames
	# the shut door of the hero's office draws itself
	var door: Array = await _render([func(ci: CanvasItem):
		var node: Node2D = load("res://scripts/cabinet_door.gd").new()
		ci.add_child(node)
		node.position = Vector2(AT) + Vector2(0, 32)], SLOT)
	_save((door[0] as Image).get_region(Rect2i(AT, Vector2i(32, 32))), "tiles/cabinet_door", Vector2i(32, 32),
		Vector2i.ZERO, 1, "office")


# ---------------------------------------------------------------- characters

func _strips(name_of_target: String, look: Dictionary, anims: Array = []) -> void:
	var sheet := Painter.sheet(look)
	for row in Painter.ANIMS.size():
		if not anims.is_empty() and not Painter.ANIMS[row] in anims:
			continue
		_save(sheet.get_region(Rect2i(0, row * 32, 128, 32)), "characters/%s/%s" % [name_of_target, Painter.ANIMS[row]],
			Vector2i(32, 32), Vector2i.ZERO, 4, "characters")


## The pixels of "with" that differ from "without": what one layer adds.
func _difference(name_of_target: String, with: Dictionary, without: Dictionary) -> void:
	var a := Painter.sheet(with)
	var b := Painter.sheet(without)
	for row in Painter.ANIMS.size():
		var strip := Image.create_empty(128, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 128:
				var one := a.get_pixel(x, row * 32 + y)
				if one != b.get_pixel(x, row * 32 + y):
					strip.set_pixel(x, y, one)
		_save(strip, "characters/%s/%s" % [name_of_target, Painter.ANIMS[row]], Vector2i(32, 32), Vector2i.ZERO, 4,
			"characters")


## Every look as the game derives it (scripts/looks.gd), colours as "#rrggbb": characters/looks.json.
var looks := {}


func _plain(look: Dictionary) -> Dictionary:
	var result := {}
	for key in look:
		result[key] = "#" + (look[key] as Color).to_html() if look[key] is Color else look[key]
	return result


func _characters() -> void:
	for level in 5:
		GameState.run["level"] = level
		GameState.run["seed"] = crew[level][1]
		for info in Staff.list(level):
			looks[info["id"]] = _plain(Art.person_look(info))
			_strips(info["id"], Art.person_look(info))
	GameState.run.erase("seed")
	GameState.run["level"] = 0
	looks["assistant"] = _plain(Art.assistant_look())
	_strips("assistant", Art.assistant_look())
	var raise := Image.create_empty(96, 32, false, Image.FORMAT_RGBA8)
	for pose in 3:
		raise.blit_rect(Painter.frame(Art.assistant_look(), "raise_down", pose), Rect2i(0, 0, 32, 32), Vector2i(pose * 32, 0))
	_save(raise, "characters/assistant/raise_down", Vector2i(32, 32), Vector2i.ZERO, 3, "characters")
	var crowd := Crowd.new()
	for i in Crowd.LOOKS:
		looks["passerby_%d" % i] = _plain(crowd._look(i))
		_strips("passerby_%d" % i, crowd._look(i))
	var plain := {"hair": 0, "glasses": 0, "care": 1}
	for suit: String in Looks.SUITS:   # the whole hero in every suit stands for the suit layers
		var look := Art.hero_look({"suit": suit, "watch": "", "look": plain})
		look["glasses"] = 0
		look["car"] = 0
		_strips("hero/%s_body" % suit, look)
	var base := Art.hero_look({"suit": "suit_grey", "watch": "", "look": plain})
	base["car"] = 0
	base["glasses"] = 0
	for face in [["neutral", "", "neutral"], ["smile", "", "smile"], ["smug", "confident", "smug"], ["tired", "tired", "neutral"]]:
		var look := base.duplicate()
		look["posture"] = face[1]
		look["mood"] = face[2]
		_strips("hero/head_" + face[0], look)
	for i in 3:
		var look := base.duplicate()
		look["style"] = Looks.HERO_STYLE[i]
		look["hair"] = Color(Looks.HERO_HAIR[i])
		_strips("hero/hair_%d" % i, look)
	for kind in [1, 2, 3, 5]:
		var look := base.duplicate()
		look["glasses"] = kind
		_difference("hero/glasses_%d" % kind, look, base)
	for id: String in Painter.WRIST:
		var look := base.duplicate()
		look["watch"] = id
		_difference("hero/" + id, look, base)
	for car in [1, 2, 3]:
		var look := base.duplicate()
		look["car"] = car
		var before := base.duplicate()
		before["car"] = car - 1
		_difference("hero/car_%d" % car, look, before)
	var file := FileAccess.open(folder + "/characters/looks.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(looks, " "))
	file.close()


# ---------------------------------------------------------------- street

func _street() -> void:
	var painters: Array = []
	var names: Array = []
	var anchors: Array = []
	var slot := Vector2i(256, 192)
	var ground := Vector2(128, 170)
	for i in Map.BUILDINGS.size():
		var house: Dictionary = Map.BUILDINGS[i]
		for open in [true, false]:
			var id: String = house.get("id", "")
			if not open and (id == "" or id == "office"):
				continue
			var middle := float(house["x"]) + float(house["w"]) / 2.0
			painters.append(func(ci: CanvasItem):
				ci.draw_set_transform(Vector2(ground.x - middle, ground.y - Map.GROUND))
				Facades.house(ci, house, i, open))
			names.append(Facades.override_name(house, i) + ("" if open else "~closed"))
			anchors.append(ground)
	painters.append(func(ci: CanvasItem):
		ci.draw_set_transform(Vector2(ground.x - Map.ALLEY.position.x - Map.ALLEY.size.x / 2.0, ground.y - Map.GROUND))
		Facades.alley(ci))
	names.append("street/alley")
	anchors.append(ground)
	for item in [["street/lamp", Facades.lamp], ["street/traffic_light_0", Facades.traffic_light.bind(0)],
			["street/traffic_light_1", Facades.traffic_light.bind(1)], ["street/traffic_light_2", Facades.traffic_light.bind(2)],
			["street/bin", Facades.prop.bind("bin")], ["street/hydrant", Facades.prop.bind("hydrant")],
			["street/mailbox", Facades.prop.bind("mailbox")], ["street/booth", Facades.prop.bind("booth")],
			["street/newsbox", Facades.prop.bind("newsbox")]]:
		var draw: Callable = item[1]
		painters.append(func(ci: CanvasItem):
			ci.draw_set_transform(ground)
			draw.call(ci))
		names.append(item[0])
		anchors.append(ground)
	var images: Array = await _render(painters, slot)
	for i in names.size():
		var box: Rect2i = (images[i] as Image).get_used_rect()
		# the anchor of the game is the bottom centre, on the ground line
		var half := maxi(int(anchors[i].x) - box.position.x, box.end.x - int(anchors[i].x))
		var bottom := maxi(box.end.y, int(anchors[i].y))
		var area := Rect2i(int(anchors[i].x) - half, box.position.y, half * 2, bottom - box.position.y)
		_save((images[i] as Image).get_region(area), names[i], area.size, Vector2i(anchors[i]) - area.position, 1, "street")
	var cars := {"car_1": CarArt._paint_car("lada", 1.0), "car_2": CarArt._paint_car("german", 1.0),
		"car_ferrari": CarArt._paint_car("ferrari", 1.0), "car_lambo": CarArt._paint_car("lambo", 1.0)}
	for id: String in cars:
		_save(cars[id], "street/" + id, Vector2i(96, 48), Vector2i(0, 48), 1, "street")
	for id: String in CarArt.TRAFFIC:
		_save(CarArt.traffic_car(id).get_image(), "street/traffic_" + id, Vector2i(80, 40), Vector2i(0, 40), 1, "street")
	var crowd := Crowd.new()
	for kind in ["hat", "cap", "bag", "backpack"]:
		_save(crowd._paint_extra(kind).get_image(), "street/extra_" + kind, Vector2i(16, 10), Vector2i.ZERO, 1, "street")
	crowd = null


# ---------------------------------------------------------------- interface

func _interface() -> void:
	var minutes := 9 * 60 + 41
	var painters: Array = []
	var ids: Array = ["none"] + Array(Painter.WRIST.keys())
	GameState.run["level"] = 2
	for id: String in ids:
		for at in [minutes, Balance.LUNCH_START + 20]:
			painters.append(func(ci: CanvasItem):
				WatchFace.draw(ci, Rect2(Vector2.ZERO, WatchFace.SIZE), "" if id == "none" else id, at, 0.7))
	var images: Array = await _render(painters, Vector2i(96, 22))
	for i in ids.size():
		var strip := Image.create_empty(192, 22, false, Image.FORMAT_RGBA8)
		for k in 2:
			strip.blit_rect(images[i * 2 + k], Rect2i(0, 0, 96, 22), Vector2i(k * 96, 0))
		_save(strip, "watches/" + ids[i], Vector2i(96, 22), Vector2i.ZERO, 2, "items")
	GameState.run["level"] = 0
	var icons: Array = Icons.ART.keys()
	var drawers: Array = []
	for id: String in icons:
		drawers.append(func(ci: CanvasItem): Icons.draw(ci, id, Vector2.ZERO, UITheme.GOLD, 1, false))
	var small: Array = await _render(drawers, Vector2i(9, 9))
	for i in icons.size():
		_save(small[i], "ui/icon_" + icons[i], Vector2i(9, 9), Vector2i.ZERO, 1, "interface")
	for theme in ["menu", "1", "2", "3", "4", "5"]:
		UITheme.menu_screens = 1 if theme == "menu" else 0
		GameState.run["level"] = 0 if theme == "menu" else int(theme) - 1
		var parts := {
			"window": [Vector2i(64, 48), func(ci): UITheme.window(ci, Rect2(0, 0, 56, 40))],
			"plate": [Vector2i(32, 16), func(ci): UITheme.plate(ci, Rect2(0, 0, 32, 16))],
			"stripes": [Vector2i(64, 10), func(ci): UITheme.stripes(ci, Rect2(0, 0, 64, 10))],
			"button": [Vector2i(96, 15), func(ci):
				UITheme.chamfer(ci, Rect2(0, 0, 96, 15), UITheme.accent(), 2)
				UITheme.chamfer(ci, Rect2(1, 1, 94, 13), UITheme.accent().darkened(0.68), 1)
				ci.draw_rect(Rect2(2, 1, 92, 1), Color(1, 1, 1, 0.16))]}
		for part: String in parts:
			var made: Array = await _render([parts[part][1]], parts[part][0])
			_save(made[0], "ui/%s_%s" % [part, theme], parts[part][0], Vector2i.ZERO, 1, "interface")
	UITheme.menu_screens = 0
	var bar: Array = await _render([func(ci): UITheme.bar(ci, Rect2(1, 1, 60, 5), 0.6, UITheme.GOOD, 6),
		func(ci): UITheme.key_cap(ci, Vector2.ZERO, "E")], Vector2i(64, 14))
	_save(bar[0], "ui/bar_back", Vector2i(64, 14), Vector2i.ZERO, 1, "interface")
	_save(bar[1], "ui/key_cap", Vector2i(64, 14), Vector2i.ZERO, 1, "interface")
	for language in ["ru", "en"]:
		Texts.load_language(language)
		var logo: Control = load("res://scripts/logo.gd").new()
		add_child(logo)
		await get_tree().process_frame
		_save(logo._art.get_image(), "ui/logo_" + language, Vector2i(logo._art.get_size()), Vector2i.ZERO, 1, "interface")
		logo.queue_free()
	Texts.load_language("ru")
