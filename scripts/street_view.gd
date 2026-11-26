extends Node2D
## The night street of the eighties: sky, neon shop fronts, street lamps, wet road, passing
## car, lights and glow. Visual only; night_street.gd holds the rules.

const DrawNode := preload("res://scripts/draw_node.gd")
const ActorView := preload("res://scripts/actor_view.gd")
const Lighting := preload("res://scripts/lighting.gd")
const DOOR_Y := 262.0
const AMBIENT := Color("8d78b8")       # the colour of the night when lights are on
const LAMPS := [120.0, 320.0, 520.0, 720.0, 920.0, 1120.0, 1330.0, 1550.0, 1760.0]
const GROUND_CHUNK := 480.0
const CARS := [[2, ""], [1, ""], [3, "ferrari"], [3, "lambo"]]  # tier, model: they take turns

var street: Node
var sky: Node2D
var world := Node2D.new()
var hero := ActorView.new()
var car: Node2D
var car_kind := 0              # which of CARS drives past now
var night := CanvasModulate.new()
var environment := WorldEnvironment.new()
var lights: Array = []         # {"node", "energy", "phase", "flicker"}
var occluders: Array = []
var glow_items: Array = []     # signs: brighter than the night around them
var reflections: Array = []
var time := 0.0


func setup(owner_street: Node) -> void:
	street = owner_street
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -1
	add_child(sky_layer)
	sky = DrawNode.make(sky_layer, _draw_sky)
	add_child(world)
	for i in int(ceil(street.WIDTH / GROUND_CHUNK)):
		var chunk := DrawNode.make(world, _draw_ground.bind(i * GROUND_CHUNK))
		chunk.name = "Ground%d" % i
	for place in street.PLACES:
		reflections.append(DrawNode.make(world, _draw_reflection.bind(place[1], place[2], place[0])))
	for place in street.PLACES:
		var id: String = place[0]
		var x: float = place[1]
		var neon: Color = place[2]
		DrawNode.make(world, _draw_building.bind(id, x, neon))
		var sign_node := DrawNode.make(world, _draw_sign.bind(id, x, neon))
		glow_items.append(sign_node)
		if street.is_open(id):
			_light(Vector2(x, 160), neon, 1.1, 1.7, true)
			_light(Vector2(x, 262), neon, 0.55, 1.2, false)
		_occluder(Rect2(x - 80, 60, 6, 200))
	for x in LAMPS:
		DrawNode.make(world, _draw_lamp.bind(x))
		_light(Vector2(x, 188), Color("ffd9a0"), 0.75, 1.5, false)
		_occluder(Rect2(x - 2, 264, 4, 12))
	world.add_child(hero)
	car = DrawNode.make(world, _draw_car)
	_light(Vector2.ZERO, Color("fff2b0"), 0.9, 1.1, false)
	night.color = AMBIENT
	add_child(night)
	environment.environment = _glow_environment()
	add_child(environment)
	Effects.changed.connect(apply)
	apply()


func _glow_environment() -> Environment:
	var result := Environment.new()
	result.background_mode = Environment.BG_CANVAS
	result.background_canvas_max_layer = 0  # the interface does not glow
	result.glow_enabled = true
	result.glow_intensity = 1.1
	result.glow_strength = 1.05
	result.glow_hdr_threshold = 0.5
	result.glow_bloom = 0.12
	result.set_glow_level(3, 1.0)
	result.set_glow_level(5, 0.6)
	result.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	return result


func _light(at: Vector2, color: Color, energy: float, scale_factor: float, flicker: bool) -> void:
	var light := PointLight2D.new()
	light.texture = Lighting.light_texture()
	light.position = at
	light.color = color
	light.energy = energy
	light.texture_scale = scale_factor
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 3.0
	light.shadow_color = Lighting.SHADOW_COLOR
	world.add_child(light)
	lights.append({"node": light, "energy": energy, "phase": randf() * TAU, "flicker": flicker})


func _occluder(area: Rect2) -> void:
	var occluder := LightOccluder2D.new()
	var shape := OccluderPolygon2D.new()
	shape.polygon = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end,
		Vector2(area.position.x, area.end.y)])
	occluder.occluder = shape
	world.add_child(occluder)
	occluders.append(occluder)


func apply() -> void:
	var lit := Effects.on("lights")
	night.visible = lit
	for item in lights:
		item["node"].visible = lit
		item["node"].shadow_enabled = lit and Effects.on("shadows")
		item["node"].energy = item["energy"]
	for occluder in occluders:
		occluder.visible = lit and Effects.on("shadows")
	for item in glow_items:
		item.modulate = Color(1.7, 1.7, 1.85) if lit else Color.WHITE
	for item in reflections:
		item.visible = Effects.on("glow")
	environment.environment.glow_enabled = Effects.on("glow")


func update(delta: float) -> void:
	time += delta
	world.position = Vector2(-roundf(street.camera), 0)
	var way: String = ["down", "left", "right", "up"][street.dir]
	hero.pose(Art.hero_look(), ("walk_" if street.anim > 0.0 else "idle_") + way, street.pos)
	car.position = Vector2(roundf(street.camera + fposmod(time * 170.0, 1500.0) - 300.0), 359.0)
	var kind := int(time * 170.0 / 1500.0) % CARS.size()
	if kind != car_kind:
		car_kind = kind
		car.queue_redraw()
	lights.back()["node"].position = car.position + Vector2(104, -18)  # headlights
	if Effects.on("lights") and Effects.on("flicker"):
		for item in lights:
			if item["flicker"]:
				var buzz: float = 0.9 + 0.1 * sin(time * 5.0 + item["phase"])
				if sin(time * 0.9 + item["phase"] * 3.0) > 0.985:
					buzz = 0.4
				item["node"].energy = item["energy"] * buzz
	sky.queue_redraw()
	for item in glow_items:
		item.queue_redraw()


# ---------------------------------------------------------------- scenery

func _draw_car(ci: CanvasItem) -> void:
	Art.draw_car(ci, Vector2.ZERO, CARS[car_kind][0], CARS[car_kind][1])


func _draw_sky(ci: CanvasItem) -> void:
	for i in 18:
		ci.draw_rect(Rect2(0, i * 15, 640, 15), Color("0a0422").lerp(Color("7a1f6e"), i / 17.0))
	ci.draw_circle(Vector2(540, 74), 30, Color(1.0, 0.7, 0.9, 0.18))
	ci.draw_circle(Vector2(540, 74), 22, Color("ffe6f4"))
	ci.draw_circle(Vector2(532, 68), 4, Color("f0c8e4"))
	for i in 60:
		var star := Vector2((i * 167) % 640, 26 + (i * 71) % 130)
		var twinkle := 0.5 + 0.5 * sin(time * 2.0 + i) if Effects.on("flicker") else 0.7
		ci.draw_rect(Rect2(star, Vector2(1, 1) if i % 3 else Vector2(2, 2)), Color(1, 1, 1, twinkle))
	# a retro sun grid on the horizon and two layers of towers
	for i in 7:
		ci.draw_rect(Rect2(0, 226 + i * 6, 640, 1), Color(1.0, 0.25, 0.7, 0.25))
	for layer in 2:
		var speed := 0.18 + layer * 0.2
		var colour := Color("2a1152") if layer == 0 else Color("170a34")
		for i in 40:
			var x := i * 52.0 - fmod(street.camera * speed, 52.0 * 40) + layer * 23
			if x < -60 or x > 660:
				continue
			var height := 40 + layer * 20 + (i * (47 + layer * 13)) % 90
			ci.draw_rect(Rect2(roundf(x), DOOR_Y - height, 44, height), colour)
			ci.draw_rect(Rect2(roundf(x) + 20, DOOR_Y - height - 8, 3, 8), colour)
			for w in 12:
				if (i * 3 + w * 5 + layer) % 7 < 2:
					ci.draw_rect(Rect2(roundf(x) + 6 + (w % 3) * 12, DOOR_Y - height + 8 + (w / 3) * 12, 4, 5),
						Color("ffb454", 0.45 + layer * 0.25))


func _draw_ground(ci: CanvasItem, from: float) -> void:
	ci.draw_rect(Rect2(from, DOOR_Y, GROUND_CHUNK, 70), Color("4a3d66"))
	for i in int(GROUND_CHUNK / 32):
		var x := from + i * 32.0
		ci.draw_rect(Rect2(x, DOOR_Y, 1, 68), Color("352a4e"))
		for row in 4:
			ci.draw_rect(Rect2(x + (row % 2) * 16, DOOR_Y + row * 17 + 8, 32, 1), Color("352a4e"))
		if (i * 7 + int(from)) % 5 == 0:
			ci.draw_rect(Rect2(x + 6, DOOR_Y + 40, 14, 3), Color("5e5088"))
	ci.draw_rect(Rect2(from, DOOR_Y, GROUND_CHUNK, 3), Color("6d5b94"))
	ci.draw_rect(Rect2(from, 330, GROUND_CHUNK, 3), Color("ff3ea5"))
	ci.draw_rect(Rect2(from, 333, GROUND_CHUNK, 27), Color("1b1730"))
	for i in int(GROUND_CHUNK / 60):
		ci.draw_rect(Rect2(from + i * 60 + 8, 346, 30, 2), Color("d8d0ff", 0.7))


## Neon mirrored in the wet pavement.
func _draw_reflection(ci: CanvasItem, x: float, neon: Color, id: String) -> void:
	if not street.is_open(id):
		return
	for i in 11:
		var width := 70.0 - i * 4 + (i % 3) * 8
		ci.draw_rect(Rect2(x - width / 2.0, 266 + i * 6, width, 2), Color(neon, 0.30 - i * 0.022))


func _draw_building(ci: CanvasItem, id: String, x: float, neon: Color) -> void:
	var open: bool = street.is_open(id)
	var sprite := Art.texture("street/" + id)
	if sprite:
		ci.draw_texture(sprite, Vector2(x - sprite.get_width() / 2.0, DOOR_Y - sprite.get_height()))
		return
	if id == "alley":
		ci.draw_rect(Rect2(x - 62, 82, 124, 180), Color("0a0614"))
		for side in [-74.0, 48.0]:
			ci.draw_rect(Rect2(x + side, 72, 26, 190), Color("3a2a48"))
			for row in 11:
				ci.draw_rect(Rect2(x + side, 80 + row * 17, 26, 2), Color("241a32"))
				ci.draw_rect(Rect2(x + side + (row % 2) * 12 + 4, 80 + row * 17, 2, 15), Color("241a32"))
		ci.draw_rect(Rect2(x - 28, 228, 26, 34), Color("2c2244"))
		ci.draw_rect(Rect2(x - 30, 224, 30, 5), Color("443468"))
		for rung in 6:
			ci.draw_rect(Rect2(x + 22, 120 + rung * 16, 24, 2), Color("2c2244"))
		return
	var wall := Color("4a3570") if open else Color("34304c")
	if id == "home":
		wall = Color("3d4a74")
	ci.draw_rect(Rect2(x - 76, 90, 152, 172), Color("120a22"))
	ci.draw_rect(Rect2(x - 74, 92, 148, 170), wall)
	for row in 12:
		ci.draw_rect(Rect2(x - 74, 100 + row * 13, 148, 1), wall.darkened(0.22))
		for brick in 6:
			ci.draw_rect(Rect2(x - 74 + brick * 26 + (row % 2) * 13, 100 + row * 13, 1, 13), wall.darkened(0.22))
	ci.draw_rect(Rect2(x - 80, 86, 160, 8), wall.lightened(0.18))
	for upper in 3:  # windows of the floor above
		var at := Vector2(x - 58 + upper * 44, 98)
		ci.draw_rect(Rect2(at, Vector2(28, 22)), Color("1a1030"))
		ci.draw_rect(Rect2(at + Vector2(2, 2), Vector2(24, 18)),
			Color("ffd27a") if open and (upper + int(x)) % 3 else Color("3c3468"))
		ci.draw_rect(Rect2(at + Vector2(13, 2), Vector2(2, 18)), Color("1a1030"))
	for stripe in 10:  # awning
		var colour: Color = (neon if open else Color("6a6684")) if stripe % 2 == 0 else Color("efe8ff")
		ci.draw_rect(Rect2(x - 70 + stripe * 14, 164, 14, 12), colour.darkened(0.12))
		ci.draw_rect(Rect2(x - 68 + stripe * 14, 176, 10, 4), colour.darkened(0.25))
	for side in [-64.0, 18.0]:  # shop windows with something inside
		var glass := Color(neon, 0.45) if open else Color("1e1a34")
		ci.draw_rect(Rect2(x + side - 2, 184, 50, 62), Color("160d28"))
		ci.draw_rect(Rect2(x + side, 186, 46, 58), Color("241642"))
		ci.draw_rect(Rect2(x + side, 186, 46, 58), glass)
		if open:
			_draw_goods(ci, id, Vector2(x + side, 186))
		ci.draw_rect(Rect2(x + side + 5, 190, 3, 40), Color(1, 1, 1, 0.16))
	ci.draw_rect(Rect2(x - 16, 200, 32, 62), Color("160d28"))
	ci.draw_rect(Rect2(x - 13, 203, 26, 59), Color("2b1b4e"))
	ci.draw_rect(Rect2(x - 10, 208, 20, 24), Color(neon, 0.5) if open else Color("1e1a34"))
	ci.draw_rect(Rect2(x + 6, 238, 4, 3), Color("ffd23f"))


## Little silhouettes in the windows that tell the shops apart.
func _draw_goods(ci: CanvasItem, id: String, at: Vector2) -> void:
	var dark := Color("120a24")
	match id:
		"bar":
			for i in 4:
				ci.draw_rect(Rect2(at + Vector2(6 + i * 10, 30), Vector2(5, 18)), [Color("4fe0b0"), Color("ffb454")][i % 2])
				ci.draw_rect(Rect2(at + Vector2(7 + i * 10, 24), Vector2(3, 6)), dark)
			ci.draw_rect(Rect2(at + Vector2(2, 48), Vector2(42, 5)), dark)
		"watch":
			for i in 3:
				ci.draw_circle(at + Vector2(10 + i * 14, 34), 6, Color("ffe9a8"))
				ci.draw_rect(Rect2(at + Vector2(9 + i * 14, 30), Vector2(1, 5)), dark)
				ci.draw_rect(Rect2(at + Vector2(8 + i * 14, 40), Vector2(4, 10)), dark)
		"cards":
			for i in 3:
				ci.draw_rect(Rect2(at + Vector2(6 + i * 5, 14 + i * 13), Vector2(24, 12)), Color("fdf8e8"))
				ci.draw_rect(Rect2(at + Vector2(10 + i * 5, 19 + i * 13), Vector2(14, 2)), dark)
		"atelier":
			ci.draw_rect(Rect2(at + Vector2(14, 14), Vector2(18, 10)), Color("e8c8a8"))
			ci.draw_rect(Rect2(at + Vector2(8, 24), Vector2(30, 28)), Color("22243c"))
			ci.draw_rect(Rect2(at + Vector2(20, 24), Vector2(6, 22)), Color("e01e37"))
		"barber":
			for stripe in 7:
				ci.draw_rect(Rect2(at + Vector2(18, 10 + stripe * 6), Vector2(9, 6)),
					[Color("ff4060"), Color("ffffff"), Color("3a86ff")][stripe % 3])
		"cars":
			Art.draw_car(ci, at + Vector2(1, 50), 3, "ferrari" if at.x < 1200.0 else "lambo", 0.46)
		"home":
			ci.draw_rect(Rect2(at + Vector2(10, 30), Vector2(26, 16)), Color("ffe0a0"))
			ci.draw_rect(Rect2(at + Vector2(22, 30), Vector2(2, 16)), dark)


func _draw_sign(ci: CanvasItem, id: String, x: float, neon: Color) -> void:
	var open: bool = street.is_open(id)
	var color := neon if open else Color("6a6684")
	var glow := 0.85 + 0.15 * sin(time * 4.0 + x) if open and Effects.on("flicker") else 1.0
	ci.draw_rect(Rect2(x - 60, 128, 120, 30), Color("0a0716", 0.92))
	ci.draw_rect(Rect2(x - 60, 128, 120, 30), Color(color, glow), false, 2.0)
	ci.draw_rect(Rect2(x - 56, 132, 112, 22), Color(color, 0.25 * glow), false, 1.0)
	ci.draw_string(Art.font(), Vector2(x - 60, 151), Texts.t("street.places." + id), HORIZONTAL_ALIGNMENT_CENTER,
		120, 22, Color(color, glow).lightened(0.15))
	var note := ""
	if not open:
		note = Texts.t("street.locked", {"s": GameState.position_name(Balance.UNLOCK_LEVEL[id])})
	elif street.visited.has(id):
		note = Texts.t("street.visited")
	if note != "":
		ci.draw_rect(Rect2(x - 70, 164, 140, 13), Color("0a0716", 0.85))
		Art.draw_text(ci, Vector2(x - 80, 174), note, 160, Color("d8d4ee"))


func _draw_lamp(ci: CanvasItem, x: float) -> void:
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(x - 12, 270, 24, 8), false)
	ci.draw_rect(Rect2(x - 2, 186, 4, 88), Color("140d26"))
	ci.draw_rect(Rect2(x - 1, 186, 1, 88), Color("5a4a86"))
	ci.draw_rect(Rect2(x - 5, 270, 10, 6), Color("140d26"))
	ci.draw_rect(Rect2(x - 9, 182, 18, 6), Color("140d26"))
	ci.draw_rect(Rect2(x - 6, 188, 12, 4), Color("fff0c0"))
