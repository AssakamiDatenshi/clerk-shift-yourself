extends Node2D
## The evening street of the eighties: sky, one unbroken line of houses with neon shop
## fronts, pavements full of people, two lanes of traffic, lights and glow. Visual only:
## night_street.gd and commute.gd hold the rules. The owner gives "camera" (left edge of
## the view in world pixels), "pos" (the hero's feet), "dir", "anim", "visited" and is_open().

const Map := preload("res://scripts/street_map.gd")
const Facades := preload("res://scripts/street_facades.gd")
const Traffic := preload("res://scripts/street_traffic.gd")
const Crowd := preload("res://scripts/street_crowd.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const ActorView := preload("res://scripts/actor_view.gd")
const Lighting := preload("res://scripts/lighting.gd")

const LIMITS := "res://data/street.json"
const AMBIENT := Color("9c88c8")       # the colour of the night when lights are on
const GROUND_CHUNK := 320.0
const SIGN_REDRAW := 0.1
const ALLEY_PLATE_Y := 8.0     # high up, clear of the hero deep in the passage
const WARM_UP := 30                    # steps of the crowd and traffic before the first picture
const PROPS := [["bin", 372.0], ["hydrant", 515.0], ["newsbox", 678.0], ["booth", 1052.0], ["mailbox", 1216.0],
	["bin", 1413.0], ["newsbox", 1562.0], ["hydrant", 1772.0]]

var street: Node
var sky: Node2D
var world := Node2D.new()
var actors := Node2D.new()     # everything that stands on the ground, sorted by its feet
var traffic := Traffic.new()
var crowd := Crowd.new()
var hero := ActorView.new()
var marker: Node2D
var night := CanvasModulate.new()
var environment := WorldEnvironment.new()
var lights: Array = []         # {"node", "energy", "phase", "flicker"}
var signs: Array = []          # {"node", "x"}
var reflections: Array = []
var signals: Array = []        # {"node", "index", "state"}
var steam: Node2D
var vignette: TextureRect
var limits: Dictionary = {}
var time := 0.0
var _sign_wait := 0.0
var _sky_state := Vector2(-1000, 0)
var _hero_base := Vector2.ZERO


func setup(owner_street: Node, seed_value: int = 0) -> void:
	street = owner_street
	limits = JSON.parse_string(FileAccess.get_file_as_string(LIMITS))
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -1
	add_child(sky_layer)
	sky = DrawNode.make(sky_layer, _draw_sky)
	sky.scale = Vector2(Map.ZOOM, Map.ZOOM)
	sky.position = Vector2(0, Map.TOP)
	world.scale = Vector2(Map.ZOOM, Map.ZOOM)
	add_child(world)
	_build_scenery()
	actors.y_sort_enabled = true
	world.add_child(actors)
	_build_props()
	var pool: Dictionary = limits["high"]
	traffic.setup(actors, int(pool["cars"]), seed_value)
	crowd.setup(actors, int(pool["pedestrians"]), traffic, seed_value)
	actors.add_child(hero)
	marker = DrawNode.make(world, _draw_marker)
	night.color = AMBIENT
	add_child(night)
	environment.environment = _glow_environment()
	add_child(environment)
	_build_vignette()
	Effects.changed.connect(apply)
	apply()
	traffic.fill(street.camera)
	crowd.fill(street.camera)
	for i in WARM_UP:
		traffic.step(0.1, street.camera)
		crowd.step(0.1, street.camera)
	update(0.0)


func _build_scenery() -> void:
	var x := -GROUND_CHUNK
	while x < Map.WIDTH + GROUND_CHUNK:
		DrawNode.make(world, _draw_ground.bind(x))
		x += GROUND_CHUNK
	for i in Map.BUILDINGS.size():
		var house: Dictionary = Map.BUILDINGS[i]
		var id: String = house.get("id", "")
		var open: bool = id == "" or id == "office" or street.is_open(id)
		DrawNode.make(world, Facades.house.bind(house, i, open))
	DrawNode.make(world, Facades.alley)
	for place in Map.PLACES:
		var id: String = place[0]
		if id != "alley" and street.is_open(id):
			reflections.append(DrawNode.make(world, _draw_reflection.bind(place[1], place[2])))
	for place in Map.PLACES:
		_sign(DrawNode.make(world, _draw_place_sign.bind(place[0], place[1], place[2])), place[1])
		if place[0] != "alley" and street.is_open(place[0]):
			_light(Vector2(place[1], Map.GROUND - 24), place[2], 0.9, 1.15, true)
	for house in Map.BUILDINGS:
		if house.has("sign"):
			var middle := float(house["x"]) + float(house["w"]) / 2.0
			_sign(DrawNode.make(world, _draw_neon.bind(middle, Texts.t("street.decor." + str(house["sign"])),
				Color(str(house["neon"])), float(house["w"]) - 6.0)), middle)
	var office := Map.OFFICE_DOOR
	_sign(DrawNode.make(world, _draw_neon.bind(office, Texts.t("street.office"), Color("8fb4ff"), 150.0)), office)
	_light(Vector2(office, Map.GROUND - 20), Color("cfe0ff"), 0.8, 1.1, false)
	# the alley has one weak lamp
	_light(Vector2(Map.ALLEY.position.x + 30, 44), Color("ffb060"), 1.2, 0.55, true)
	steam = DrawNode.make(world, _draw_steam)


func _sign(node: Node2D, x: float) -> void:
	signs.append({"node": node, "x": x})


func _build_props() -> void:
	for x: float in Map.LAMPS:
		var lamp := DrawNode.make(actors, Facades.lamp)
		lamp.position = Vector2(x, Map.ROAD_TOP - 0.5)
		_light(Vector2(x, Map.ROAD_TOP - 26), Color("ffd9a0"), 0.7, 0.9, false)
	for item in PROPS:
		var prop := DrawNode.make(actors, Facades.prop.bind(item[0]))
		prop.position = Vector2(item[1], Map.FAR_WALK.x + 2.0)
	for i in Map.CROSSINGS.size():
		for side in 2:
			var node := DrawNode.make(actors, Callable())
			node.painter = _draw_signal.bind(node)
			node.position = Vector2(Map.CROSSINGS[i] + (Map.CROSS_HALF + 4.0) * (1 if side else -1),
				Map.ROAD_BOTTOM + 3.0 if side else Map.ROAD_TOP - 0.5)
			signals.append({"node": node, "index": i, "state": -1})


func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.95])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.0, 0.0, 0.02, 0.05), Color(0.0, 0.0, 0.02, 0.8)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 160
	texture.height = 84
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.35)
	texture.fill_to = Vector2(1.0, 0.35)
	vignette = TextureRect.new()
	vignette.texture = texture
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.position = Vector2(0, Map.TOP)
	vignette.size = Map.SEEN * Map.ZOOM
	vignette.modulate.a = 0.0
	layer.add_child(vignette)


func _glow_environment() -> Environment:
	var result := Environment.new()
	result.background_mode = Environment.BG_CANVAS
	result.background_canvas_max_layer = 0  # the interface does not glow
	result.glow_enabled = true
	result.glow_intensity = 0.9
	result.glow_strength = 1.0
	result.glow_hdr_threshold = 0.62
	result.glow_bloom = 0.08
	result.set_glow_level(3, 1.0)
	result.set_glow_level(5, 0.5)
	result.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	return result


func _light(at: Vector2, color: Color, energy: float, scale_factor: float, flicker: bool) -> void:
	var light := PointLight2D.new()
	light.texture = Lighting.light_texture()
	light.position = at
	light.color = color
	light.energy = energy
	light.texture_scale = scale_factor
	world.add_child(light)
	lights.append({"node": light, "energy": energy, "phase": randf() * TAU, "flicker": flicker})


## Follows the quality settings, the sizes of the crowd and the traffic included.
func apply() -> void:
	var lit := Effects.on("lights")
	night.visible = lit
	for item in lights:
		item["node"].visible = lit
		item["node"].energy = item["energy"]
	for item in signs:
		item["node"].modulate = Color(1.35, 1.35, 1.45) if lit else Color.WHITE
		item["node"].queue_redraw()
	for item in reflections:
		item.visible = Effects.on("glow")
	environment.environment.glow_enabled = Effects.on("glow")
	steam.visible = Effects.on("particles")
	var wanted: Dictionary = limits.get(Effects.quality, limits["high"])
	traffic.limit = int(wanted["cars"])
	crowd.limit = int(wanted["pedestrians"])
	crowd.near_limit = int(wanted["near"])


func update(delta: float) -> void:
	time += delta
	var camera := roundf(street.camera)
	world.position = Vector2(-camera * Map.ZOOM, Map.TOP)
	crowd.avoid = street.pos if hero.visible else Vector2(-1000, -1000)
	if delta > 0.0:
		var slice := minf(delta, 0.05)
		traffic.step(slice, camera)
		crowd.step(slice, camera)
	var way: String = ["down", "left", "right", "up"][street.dir]
	hero.pose(Art.hero_look(), ("walk_" if street.anim > 0.0 else "idle_") + way, street.pos)
	# the deeper in the alley, the darker
	var depth := clampf((Map.HERO_WALK.x - street.pos.y) / (Map.HERO_WALK.x - Map.ALLEY_DEPTH), 0.0, 1.0)
	hero.modulate = Color.WHITE.lerp(Color(0.72, 0.66, 0.82), depth)
	vignette.modulate.a = depth
	marker.position = hero.position + Vector2(0, -33 - (1 if fmod(time, 0.8) < 0.4 else 0))
	marker.visible = hero.visible
	if Effects.on("lights") and Effects.on("flicker"):
		for item in lights:
			if item["flicker"]:
				var buzz: float = 0.92 + 0.08 * sin(time * 5.0 + item["phase"])
				if sin(time * 0.9 + item["phase"] * 3.0) > 0.985:
					buzz = 0.45
				item["node"].energy = item["energy"] * buzz
	for item in signals:
		var state: int = traffic.light(item["index"])
		if state != item["state"]:
			item["state"] = state
			item["node"].queue_redraw()
	_sign_wait -= delta
	if _sign_wait <= 0.0:
		_sign_wait = SIGN_REDRAW
		for item in signs:
			if item["x"] > camera - 90.0 and item["x"] < camera + Map.SEEN.x + 90.0:
				item["node"].queue_redraw()
		if steam.visible:
			steam.queue_redraw()
	var sky_state := Vector2(camera, floorf(time * 5.0) if Effects.on("flicker") else 0.0)
	if sky_state != _sky_state:
		_sky_state = sky_state
		sky.queue_redraw()


# ---------------------------------------------------------------- scenery

func _draw_sky(ci: CanvasItem) -> void:
	var camera := roundf(street.camera)
	if not Art.blit(ci, "street/sky", Vector2.ZERO):
		for i in 12:
			ci.draw_rect(Rect2(0, i * 7, 320, 7), Color("0a0422").lerp(Color("8a2470"), i / 11.0))
		ci.draw_circle(Vector2(262, 22), 14, Color(1.0, 0.7, 0.9, 0.18))
		ci.draw_circle(Vector2(262, 22), 10, Color("ffe6f4"))
		ci.draw_circle(Vector2(258, 19), 2, Color("f0c8e4"))
	_draw_stars(ci)
	for layer in 2:
		var shift := camera * (0.15 + layer * 0.2)
		# a strip that repeats along the whole width of the view
		var strip: RefCounted = Art.sprite("street/skyline_far" if layer == 0 else "street/skyline_near")
		if strip:
			var left := -roundf(fposmod(shift, strip.size.x))
			while left < Map.SEEN.x:
				strip.draw(ci, Vector2(left, Map.GROUND - strip.size.y))
				left += strip.size.x
			continue
		var colour := Color("3a1660") if layer == 0 else Color("1e0c40")
		var first := int(shift / 27.0) - 1
		for i in range(first, first + 15):
			var x := roundf(i * 27.0 - shift + layer * 11)
			var height := 22 + layer * 8 + posmod(i * (29 + layer * 11), 44)
			ci.draw_rect(Rect2(x, Map.GROUND - height, 22, height), colour)
			ci.draw_rect(Rect2(x + 10, Map.GROUND - height - 5, 1, 5), colour)
			for w in 8:
				if posmod(i * 3 + w * 5 + layer, 7) < 2:
					ci.draw_rect(Rect2(x + 4 + (w % 3) * 6, Map.GROUND - height + 4 + (w / 3) * 8, 2, 3),
						Color("ffb454", 0.45 + layer * 0.25))


## Stars twinkle: every frame of the PNG (a group of stars) has a rhythm of its own.
func _draw_stars(ci: CanvasItem) -> void:
	var picture: RefCounted = Art.sprite("street/stars")
	for i in (picture.frames if picture else 45):
		var step := 2.1 if picture else 1.0
		var twinkle := 0.5 + 0.5 * sin(time * 2.0 + i * step) if Effects.on("flicker") else 0.7
		if picture:
			picture.draw(ci, Vector2.ZERO, i, Color(1, 1, 1, twinkle))
		else:
			ci.draw_rect(Rect2(Vector2((i * 83) % 320, (i * 37) % 50), Vector2(1, 1)), Color(1, 1, 1, twinkle))


## One chunk of the ground. The PNG holds the street without its markings.
func _draw_ground(ci: CanvasItem, from: float) -> void:
	var picture: RefCounted = Art.sprite("street/ground")
	if picture:
		picture.draw(ci, Vector2(from, Map.GROUND), posmod(int(from / GROUND_CHUNK), picture.frames))
	else:
		_paint_ground(ci, from)
	for i in int(GROUND_CHUNK / 32):
		var x := from + i * 32.0 + 6.0
		if Map.crossing_at(x) < 0 and Map.crossing_at(x + 16.0) < 0:
			if not Art.blit(ci, "street/lane_dash", Vector2(x, 135)):
				ci.draw_rect(Rect2(x, 135, 16, 1), Color("e8d060", 0.8))
	for i in Map.CROSSINGS.size():
		var middle: float = Map.CROSSINGS[i]
		if middle < from or middle >= from + GROUND_CHUNK:
			continue
		if Art.blit(ci, "street/crosswalk", Vector2(middle, Map.ROAD_TOP)):
			continue
		for stripe in 7:
			ci.draw_rect(Rect2(middle - Map.CROSS_HALF + 3, Map.ROAD_TOP + 3 + stripe * 6, Map.CROSS_HALF * 2.0 - 6, 3),
				Color("d8d4ee", 0.85))
		for lane in 2:
			var line: float = middle - Map.LANE_DIRS[lane] * (Map.CROSS_HALF + 2.0)
			ci.draw_rect(Rect2(line - 1, Map.ROAD_TOP + 2 + lane * 22, 2, 19), Color("d8d4ee", 0.7))


func _paint_ground(ci: CanvasItem, from: float) -> void:
	var pave := Color("57477a")
	var seam := Color("3f335c")
	# the far pavement
	ci.draw_rect(Rect2(from, Map.GROUND, GROUND_CHUNK, Map.ROAD_TOP - Map.GROUND), pave)
	for i in int(GROUND_CHUNK / 20):
		var x := from + i * 20.0
		ci.draw_rect(Rect2(x, Map.GROUND + 8, 1, 10), seam)
		ci.draw_rect(Rect2(x + 10, Map.GROUND + 18, 1, 10), seam)
		if (i * 7 + int(from / 20.0)) % 5 == 0:
			ci.draw_rect(Rect2(x + 4, Map.GROUND + 22, 9, 1), Color("71609a"))
	for row: float in [8.0, 18.0]:
		ci.draw_rect(Rect2(from, Map.GROUND + row, GROUND_CHUNK, 1), seam)
	ci.draw_rect(Rect2(from, Map.GROUND, GROUND_CHUNK, 2), Color("2c2046"))
	ci.draw_rect(Rect2(from, Map.ROAD_TOP - 2, GROUND_CHUNK, 2), Color("a08cc8"))
	# the roadway
	ci.draw_rect(Rect2(from, Map.ROAD_TOP, GROUND_CHUNK, Map.ROAD_BOTTOM - Map.ROAD_TOP), Color("1d1832"))
	ci.draw_rect(Rect2(from, Map.ROAD_TOP, GROUND_CHUNK, 2), Color("0e0b1c"))
	# the near pavement
	ci.draw_rect(Rect2(from, Map.ROAD_BOTTOM, GROUND_CHUNK, 28), Color("493c68"))
	ci.draw_rect(Rect2(from, Map.ROAD_BOTTOM, GROUND_CHUNK, 2), Color("ff3ea5", 0.85))
	for i in int(GROUND_CHUNK / 20):
		ci.draw_rect(Rect2(from + i * 20.0 + 5, Map.ROAD_BOTTOM + 2, 1, 26), seam)


## Neon mirrored in the wet pavement.
func _draw_reflection(ci: CanvasItem, x: float, neon: Color) -> void:
	if Art.blit(ci, "street/reflection", Vector2(x, Map.GROUND + 3), 0, neon):
		return
	for i in 7:
		var width := 52.0 - i * 5 + (i % 3) * 6
		ci.draw_rect(Rect2(x - width / 2.0, Map.GROUND + 3 + i * 4, width, 1), Color(neon, 0.32 - i * 0.035))


func _draw_neon(ci: CanvasItem, x: float, text: String, color: Color, widest: float) -> void:
	var glow := 0.86 + 0.14 * sin(time * 4.0 + x) if Effects.on("flicker") else 1.0
	var width := minf(widest, Art.text_width(text) + 16.0)
	var box := Rect2(roundf(x - width / 2.0), Facades.SIGN_Y, width, 14)
	if not Art.patch(ci, "street/neon_box", Rect2(box.position, box.size.round()), 0, Color(color, glow)):
		ci.draw_rect(box, Color("0a0716", 0.92))
		ci.draw_rect(box.grow(-0.5), Color(color, glow), false, 1.0)
	ci.draw_string(Art.font(), Vector2(box.position.x, box.position.y + 11), text, HORIZONTAL_ALIGNMENT_CENTER,
		width, Art.FONT_SIZE, Color(color, glow).lightened(0.2))


func _draw_place_sign(ci: CanvasItem, id: String, x: float, neon: Color) -> void:
	var open: bool = street.is_open(id)
	var text := Texts.t("street.places." + id)
	if id == "alley":   # no neon here, only an old plate
		var width := Art.text_width(text) + 4.0
		var board := Rect2(roundf(x - width / 2.0), ALLEY_PLATE_Y, roundf(width), 13)
		if not Art.patch(ci, "street/sign_plate", board, 1):
			ci.draw_rect(board, Color("1a1018", 0.9))
		ci.draw_string(Art.font(), Vector2(x - width / 2.0, ALLEY_PLATE_Y + 10), text, HORIZONTAL_ALIGNMENT_CENTER,
			width, Art.FONT_SIZE, Color("c8606a") if open else Color("6a6684"))
	else:
		_draw_neon(ci, x, text, neon if open else Color("77738e"), 112.0)
	var note := ""
	if not open:
		note = Texts.t("street.locked", {"s": GameState.position_name(Balance.UNLOCK_LEVEL[id])})
	elif street.visited.has(id):
		note = Texts.t("street.visited")
	if note != "":
		var width := Art.text_width(note) + 6.0
		var board := Rect2(roundf(x - width / 2.0), Map.GROUND - 28, roundf(width), 13)
		if not Art.patch(ci, "street/sign_plate", board, 0):
			ci.draw_rect(board, Color("0a0716", 0.9))
		ci.draw_string(Art.font(), Vector2(roundf(x - width / 2.0), Map.GROUND - 18), note,
			HORIZONTAL_ALIGNMENT_CENTER, width, Art.FONT_SIZE, Color("e8e4ff"))


## Steam from a grating at the mouth of the alley.
func _draw_steam(ci: CanvasItem) -> void:
	var at := Vector2(Map.ALLEY.position.x + 45, 78)
	var puff: RefCounted = Art.sprite("street/steam")
	for i in 5:
		var rise := fposmod(time * 9.0 + i * 5.0, 25.0)
		var drift := sin(time * 1.5 + i * 2.0) * 3.0
		if puff:    # the frames grow as the steam rises
			var share := rise / 25.0
			puff.draw(ci, (at + Vector2(drift, -rise)).round(), mini(int(share * puff.frames), puff.frames - 1),
				Color(1, 1, 1, 1.0 - share))
			continue
		ci.draw_circle(at + Vector2(drift, -rise), 2.0 + rise * 0.18, Color(0.75, 0.72, 0.85, 0.16 * (1.0 - rise / 25.0)))


func _draw_signal(ci: CanvasItem, node: Node2D) -> void:
	for item in signals:
		if item["node"] == node:
			Facades.traffic_light(ci, maxi(0, item["state"]))


## A little arrow over the hero, so that he is not lost in the crowd.
func _draw_marker(ci: CanvasItem) -> void:
	if Art.blit(ci, "street/hero_marker", Vector2.ZERO):
		return
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-5, -4), Vector2(5, -4), Vector2(0, 2)]), Color("17121f"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(0, 0)]), Color("ffd23f"))
