extends Node
## The art pipeline: every exported PNG loads and matches its sidecar, and the loaders put
## pictures together as docs/ART_PIPELINE.md says (checked with pictures made here in memory,
## no file of the project is touched). Windowed with a folder after "--": also saves shots of
## the office with the PNG art.
## godot --headless --path . res://tests/check_art.tscn --quit-after 20000
## A few "ART MISSING" errors in its output are expected: it asks for pictures that are not
## there on purpose (check_nothing, check_piece, glass of a ninth floor, a hidden head layer).

const CharacterArt := preload("res://scripts/character_art.gd")
const TileLoader := preload("res://scripts/tile_loader.gd")
const SpriteArt := preload("res://scripts/sprite_art.gd")
const WatchFace := preload("res://scripts/watch_face.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const FILES := ["user://agent_art_settings.json", "user://agent_art_run.json", "user://agent_art_stats.json"]

var failures := 0
var _fakes: Array = []


func _ready() -> void:
	Config.path = FILES[0]
	SaveManager.path = FILES[1]
	Stats.path = FILES[2]
	Stats.load_stats()
	GameState.new_run("Артур")
	_check_files("res://assets/sprites")
	_check_hero()
	_check_tiles()
	_check_missing()
	await _check_drawing()
	_forget()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		await _shots(str(args[0]))
	for path in FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("check_art: ", "OK" if failures == 0 else "%d FAILURES" % failures)
	Sound.quit_game(0 if failures == 0 else 1)


func check(condition: bool, text: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + text)


func _check_files(folder: String) -> void:
	for sub in DirAccess.get_directories_at(folder):
		_check_files(folder.path_join(sub))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "png":
			continue
		var sprite_name := folder.path_join(file).trim_prefix(Art.SPRITES).get_basename()
		var found: RefCounted = Art.find(sprite_name)
		check(found != null, "%s does not load" % sprite_name)
		var side := folder.path_join(file.get_basename() + ".json")
		if found == null or not FileAccess.file_exists(side):
			continue
		var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(side))
		check(meta is Dictionary, "%s: broken sidecar" % sprite_name)
		if meta is Dictionary:
			check(found.texture.get_width() == int(meta["w"]) * int(meta["frames"])
				and found.texture.get_height() == int(meta["h"]), "%s: size differs from the sidecar" % sprite_name)
			if meta.has("src"):
				check(FileAccess.file_exists("res://" + str(meta["src"])), "%s: no source %s" % [sprite_name, meta["src"]])
		if sprite_name.begins_with("characters/"):
			check(found.texture.get_height() == 32 and found.texture.get_width() % 32 == 0,
				"%s: characters are strips of 32x32" % sprite_name)


## A picture that exists only in memory, under a name of assets/sprites.
func _fake(sprite_name: String, size: Vector2i, color: Color, meta: Dictionary = {}) -> void:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(color)
	var texture := ImageTexture.create_from_image(image)
	Art._cache[sprite_name] = texture
	var made := SpriteArt.new()
	made.setup(sprite_name, texture, meta)
	Art._sprites[sprite_name] = made
	_fakes.append(sprite_name)


func _forget() -> void:
	for sprite_name in _fakes:
		Art._cache.erase(sprite_name)
		Art._sprites.erase(sprite_name)
	_fakes.clear()
	Art._frames.clear()


func _check_hero() -> void:
	GameState.run["level"] = 0
	GameState.run["car"] = 2
	GameState.run["watch"] = "watch_gold"
	GameState.run["look"] = {"hair": 1, "glasses": 0, "care": 0}
	var look := Art.hero_look()
	check(look["face"] == "tired" and look["hair_kind"] == 1, "the hero's layers follow his look")
	var layers := CharacterArt.layers(look).map(func(layer): return layer[0])
	check(layers == [look["suit"] + "_body", "head_tired", "hair_1", "glasses_%d" % look["glasses"],
		look["suit"] + "_front", "watch_gold", "car_1", "car_2"], "layers of the hero: %s" % str(layers))
	# fake layers: the body in the painted skin, a head that hangs one pixel lower
	var anim := "idle_down"
	var base := "characters/hero/%s/%s"
	for layer in CharacterArt.layers(look):
		if layer[1]:
			_fake(base % [layer[0], anim], Vector2i(128, 32), Color(0, 0, 0, 0))
	var body: Image = (Art._cache[base % [look["suit"] + "_body", anim]] as ImageTexture).get_image()
	body.fill_rect(Rect2i(0, 20, 128, 1), Color(CharacterArt.PAINTED_SKIN))
	(Art._cache[base % [look["suit"] + "_body", anim]] as ImageTexture).update(body)
	var head: Image = (Art._cache[base % ["head_tired", anim]] as ImageTexture).get_image()
	head.set_pixel(3, 5, Color.GREEN)
	(Art._cache[base % ["head_tired", anim]] as ImageTexture).update(head)
	var strip := CharacterArt.hero_strip(look, anim)
	check(strip.size() == 4, "a composed animation has the frames of the body layer")
	if strip.size() == 4:
		var image: Image = (strip[0] as AtlasTexture).atlas.get_image()
		check(image.get_pixel(0, 20).to_rgba32() == (look["skin"] as Color).to_rgba32(), "the skin of the look")
		check(image.get_pixel(3, 6) == Color.GREEN and image.get_pixel(3, 5).a == 0.0, "the tired head hangs")
	_fakes.append(base % ["head_tired", "walk_down"])
	Art._cache[base % ["head_tired", "walk_down"]] = null    # as if this layer had no picture
	check(CharacterArt.hero_strip(look, "walk_down").is_empty(), "a missing layer gives no animation")
	check(Art._reported.has(base % ["head_tired", "walk_down"]), "a missing layer is reported")
	look["mannequin"] = true
	check(CharacterArt.layers(look).size() == 1, "the dummy is the suit alone")


func _check_tiles() -> void:
	_fake("tiles/check_piece_2/m3", Vector2i(64, 32), Color.RED, {"frames": 2})
	_fake("tiles/check_piece", Vector2i(32, 48), Color.BLUE)
	var found: RefCounted = TileLoader.find("check_piece", 1, 3)
	check(found != null and found.name == "tiles/check_piece", "m<n> is read for the joined tiles only")
	_forget()
	_fake("tiles/glass_2/m3", Vector2i(64, 32), Color.RED, {"frames": 2})
	_fake("tiles/glass", Vector2i(32, 48), Color.BLUE)
	found = TileLoader.find("glass", 1, 3)
	check(found != null and found.name == "tiles/glass_2/m3" and found.size == Vector2(32, 32), "floor and join first")
	found = TileLoader.find("glass", 7, 3)   # a floor that has no picture of its own
	check(found != null and found.name == "tiles/glass", "one picture for every floor and join")


## A picture that is not there: an error, once, and a magenta mark instead.
func _check_missing() -> void:
	var wanted := "ui/check_nothing"
	check(Art.sprite(wanted) == null and Art._reported.has(wanted), "a missing picture is reported")
	check(Art.need(wanted) == Art.error_texture(), "a missing picture is marked")
	check(Art.error_texture().get_image().get_pixel(0, 0) == Color.MAGENTA, "the mark is magenta")


## The nine-patches, the tinted icon and a watch assembled from pieces are drawn once.
func _check_drawing() -> void:
	for part in ["window_1", "window_frame", "window_shadow", "plate_1", "plate_edge", "button_1", "key_cap",
			"bar_back", "bar_fill", "chamfer_2", "stripes_1"]:
		_fake("ui/" + part, Vector2i(24, 16), Color(1, 1, 1, 0.5), {"patch": [4, 4, 4, 4]})
	_fake("ui/icon_star", Vector2i(27, 9), Color.WHITE, {"frames": 3, "tint": true})
	_fake("watches/watch_digital", Vector2i(192, 22), Color.GRAY, {"frames": 2, "slices": {"dial": [10, 1, 19, 19],
		"time": [40, 4, 40, 8], "seconds": [80, 4, 12, 8], "bar": [40, 16, 40, 2]}})
	_fake("watches/watch_digital_digits", Vector2i(22 * 6, 8), Color.BLACK, {"frames": 22})
	_fake("watches/watch_digital_bar", Vector2i(5, 2), Color.GREEN, {"frames": 5})
	_fake("watches/watch_digital_hours", Vector2i(12 * 19, 19), Color(0, 0, 0, 0), {"frames": 12})
	_fake("watches/watch_digital_minutes", Vector2i(60 * 19, 19), Color(0, 0, 0, 0), {"frames": 60})
	var done := [false]
	var node: Node2D = DrawNode.make(self, func(ci: CanvasItem):
		UITheme.window(ci, Rect2(10, 10, 100, 60))
		UITheme.plate(ci, Rect2(10, 80, 100, 20))
		UITheme.bar(ci, Rect2(10, 110, 100, 5), 0.5, Color.GREEN)
		UITheme.key_cap(ci, Vector2(10, 130), "E")
		UITheme.chamfer(ci, Rect2(10, 150, 3, 3), Color.RED)
		UITheme.stripes(ci, Rect2(10, 160, 60, 10))
		Icons.draw(ci, "star", Vector2(120, 10), Color.YELLOW, 2)
		WatchFace.draw(ci, Rect2(200, 10, 96, 22), "watch_digital", 13 * 60 + 5, 0.4)
		done[0] = true)
	for _i in 4:
		await get_tree().process_frame
	check(done[0] or DisplayServer.get_name() == "headless", "the drawing ran to its end")
	node.queue_free()


## The office of the first floor beside Mrs. Grimsby and beside a plant, and an upper floor.
func _shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for level in [0, 3]:
		GameState.new_run("Артур")
		GameState.run["seed"] = 20
		GameState.run["level"] = level
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		for _i in 10:
			await get_tree().process_frame
		var spots := {}
		for person in office.people:
			if person.info["id"] == "grimsby":
				spots["grimsby"] = person.pos
		for cell in office.map.cells_of("plant"):
			var free: Array = office.map.free_neighbours(cell)
			if not free.is_empty():
				spots["plant"] = office.map.center(free[0])
				break
		for spot: String in spots:
			for offset in [Vector2(0, 40), Vector2(40, 0), Vector2(-40, 0), Vector2(0, -40), Vector2.ZERO]:
				var at: Vector2 = spots[spot] + offset
				if not office.map.is_solid(office.map.cell_of(at)):
					office.player.pos = at
					break
			for _i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("office_%d_%s.png" % [level + 1, spot]))
		office.queue_free()
		await get_tree().process_frame
