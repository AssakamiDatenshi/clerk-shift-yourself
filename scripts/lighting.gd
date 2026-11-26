extends Node2D
## 2D lights and soft shadows of an office floor: ceiling lamps, floor lamps, windows,
## monitors. Everything here is switched off by the "lights" effect. The light of the windows
## takes the colour of the time of day.

const Daylight := preload("res://scripts/daylight.gd")
const SUN_SHARE := 0.7                  # how far a window light takes the colour of the sun
const CEILING_STEP := Vector2i(6, 5)   # a ceiling lamp every so many cells
# furniture that shines a little: colour of the palette, strength, size
const GLOWING := {"vending": ["light_screen", 0.5, 0.55], "aquarium": ["light_window", 0.55, 0.6],
	"server": ["light_screen", 0.3, 0.35], "copier": ["light_screen", 0.3, 0.35], "side_table": ["light_lamp", 0.45, 0.6]}
const SHADOW_COLOR := Color(0.02, 0.0, 0.08, 0.55)
# furniture that casts a shadow: rectangle inside its cell (the footprint)
const OCCLUDERS := {
	"shelf": Rect2(3, 18, 26, 12), "cabinet": Rect2(6, 18, 20, 11), "printer": Rect2(7, 20, 18, 9),
	"boxes": Rect2(5, 20, 22, 9), "boss_desk": Rect2(2, 18, 28, 12), "sofa": Rect2(3, 16, 26, 11),
	"cooler": Rect2(11, 20, 10, 9), "coffee": Rect2(7, 20, 18, 9), "desk": Rect2(4, 19, 24, 9),
	"cafeteria": Rect2(2, 18, 28, 11), "copier": Rect2(5, 20, 22, 9), "fridge": Rect2(7, 20, 18, 9),
	"vending": Rect2(5, 20, 22, 9), "stationery": Rect2(4, 20, 24, 9), "server": Rect2(6, 20, 20, 9),
	"safe": Rect2(6, 20, 20, 9), "boiler": Rect2(7, 20, 18, 9), "reception": Rect2(2, 20, 28, 9),
	"sink": Rect2(2, 20, 28, 9),
}

static var _texture: GradientTexture2D

var modulate_node := CanvasModulate.new()
var lights: Array = []        # {"node", "energy", "kind", "phase", "shadows"}
var occluders: Array = []
var level := 0
var _sun := -1.0


static func light_texture() -> GradientTexture2D:
	if not _texture:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		_texture = GradientTexture2D.new()
		_texture.gradient = gradient
		_texture.width = 128
		_texture.height = 128
		_texture.fill = GradientTexture2D.FILL_RADIAL
		_texture.fill_from = Vector2(0.5, 0.5)
		_texture.fill_to = Vector2(1.0, 0.5)
	return _texture


func setup(map: RefCounted, at_level: int) -> void:
	level = at_level
	modulate_node.color = Art.color(level, "ambient")
	add_child(modulate_node)
	# ceiling lamps on a grid; shadow casting lights are the costly part, so only every
	# third ceiling lamp casts them
	var ceiling := 0
	var windows := 0
	for y in range(2, map.height - 1, CEILING_STEP.y):
		for x in range(3, map.width - 2, CEILING_STEP.x):
			add_light(Vector2(x * 32 + 16, y * 32 + 16), "light_ceiling", 0.42, 2.1, "ceiling",
				ceiling % 3 == 0)
			ceiling += 1
	for cell in map.objects:
		var object: String = map.objects[cell]
		var at := Vector2(cell * 32)
		match object:
			"lamp":
				add_light(at + Vector2(16, 2), "light_lamp", 0.75, 1.3, "lamp", true)
			"window":
				# shadows are the costly part: only every second window casts them
				add_light(at + Vector2(16, 40), "light_window", 0.34, 1.2, "window", windows % 2 == 0)
				windows += 1
			"side_window" when level < 4:   # the top floor is lit from its own neon
				add_light(at + Vector2(40 if cell.x == 0 else -8, 20), "light_window", 0.25, 0.9, "window", false)
			"desk":
				add_light(at + Vector2(16, -8), "light_screen", 0.38, 0.4, "screen", false)
			"my_desk":
				add_light(at + Vector2(16, 6), "light_screen", 0.7, 0.55, "screen", false)
			"coffee":
				add_light(at + Vector2(16, 4), "light_lamp", 0.4, 0.4, "screen", false)
			"roof_edge":
				if (cell.x + cell.y) % 3 == 0:
					add_light(at + Vector2(16, 16), "window_neon", 0.8, 1.1, "neon", false)
			"red_chair":
				add_light(at + Vector2(16, 0), "light_lamp", 0.6, 1.0, "lamp", false)
		if GLOWING.has(object):
			var glow: Array = GLOWING[object]
			add_light(at + Vector2(16, 6), glow[0], glow[1], glow[2], "screen", false)
		if map.is_wall(cell):
			# a wall that shows its face only blocks light at its top edge, so the face stays lit
			var face: bool = not map.is_wall(cell + Vector2i.DOWN)
			add_occluder(at, Rect2(0, 0, 32, 6) if face else Rect2(0, 0, 32, 32))
		elif OCCLUDERS.has(object):
			add_occluder(at, OCCLUDERS[object])
	Effects.changed.connect(apply)
	apply()


func add_light(at: Vector2, color_key: String, energy: float, scale_factor: float, kind: String,
		casts: bool) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = light_texture()
	light.position = at
	light.color = Art.color(level, color_key)
	light.energy = energy
	light.texture_scale = scale_factor
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 3.0
	light.shadow_color = SHADOW_COLOR
	add_child(light)
	lights.append({"node": light, "energy": energy, "kind": kind, "phase": randf() * TAU, "shadows": casts})
	return light


func add_occluder(at: Vector2, area: Rect2) -> void:
	var occluder := LightOccluder2D.new()
	var shape := OccluderPolygon2D.new()
	shape.polygon = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end,
		Vector2(area.position.x, area.end.y)])
	occluder.occluder = shape
	occluder.position = at
	add_child(occluder)
	occluders.append(occluder)


## Follows the quality settings.
func apply() -> void:
	var lit := Effects.on("lights")
	modulate_node.visible = lit
	for item in lights:
		item["node"].visible = lit
		item["node"].shadow_enabled = lit and item["shadows"] and Effects.on("shadows")
		item["node"].energy = item["energy"]
	for occluder in occluders:
		occluder.visible = lit and Effects.on("shadows")


## Flickering monitors and, in the basement, a tired lamp; the windows follow the day.
func update(time: float, day: float = 0.5) -> void:
	if Effects.on("lights") and absf(day - _sun) > 0.01:
		_sun = day
		var tint := Art.color(level, "light_window").lerp(Daylight.colour(day), SUN_SHARE)
		for item in lights:
			if item["kind"] == "window":
				item["node"].color = tint
	if not (Effects.on("lights") and Effects.on("flicker")):
		return
	for i in lights.size():
		var item: Dictionary = lights[i]
		var energy: float = item["energy"]
		match item["kind"]:
			"screen":
				energy *= 0.85 + 0.15 * sin(time * 9.0 + item["phase"]) + (0.1 if randf() < 0.03 else 0.0)
			"neon":
				energy *= 0.8 + 0.2 * sin(time * 3.0 + item["phase"])
			"ceiling":
				if level == 0 and i % 4 == 1 and sin(time * 1.7 + item["phase"]) > 0.9:
					energy *= 0.35 + randf() * 0.5
		item["node"].energy = energy
