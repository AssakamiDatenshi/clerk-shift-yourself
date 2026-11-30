extends "res://scripts/title_backdrop.gd"
## The title screen behind the menu, layer by layer, each moving at its own pace: the neon
## sky with twinkling stars, drifting clouds, the far city, slow cars on the road, two near
## buildings - the hero typing at the lit window of one, flickering neon signs on the other -
## falling papers and the desk in front with its lamp, a steaming mug and stacks of paper,
## all inside a soft dark edge. The left stays quiet: the menu window stands there, the hero's
## window is on the right, as on the first title screen.
## Pictures: assets/sprites/ui/menu_* (tools/aseprite/make_ui_menu.lua). Visual only.

const DrawNode := preload("res://scripts/draw_node.gd")
const CarArt := preload("res://scripts/car_art.gd")
const CLOUD_SPEED := 4.0     # pixels a second
const FAR_SPEED := 1.4
const CARS := [["taxi", 13.0, 1, 0.0], ["van", 9.0, -1, 330.0], ["blue", 19.0, 1, 470.0]]  # name, speed, way, start
const LEFT := Vector2(478, 118)       # the building with the window of the hero
const RIGHT := Vector2(4, 126)        # the building with the signs, mostly behind the menu
const SIGNS := [["glass", Vector2(18, 154), 0.0], ["star", Vector2(52, 154), 1.7],
	["number", Vector2(89, 157), 3.1], ["bolt", Vector2(134, 155), 4.4]]   # name, place, offset of its flicker
const DESK := Vector2(0, 296)
const LAMP := Vector2(318, 236)
const MUG := Vector2(424, 277)
const STACKS := Vector2(500, 255)


var _redrawn: Array = []    # the layers in front, drawn anew every frame


func _ready() -> void:
	super()
	var front: Node2D = DrawNode.make(self, _draw_front)
	_redrawn.append(front)
	if Effects.on("lights"):
		var light: Node2D = DrawNode.make(self, func(ci: CanvasItem):
			var strength := 0.62 + (0.05 * sin(time * 3.1) if Effects.on("flicker") else 0.0)
			Art.blit(ci, "ui/menu_lamp_light", LAMP + Vector2(-4, 34), 0, Color(1, 1, 1, strength)))
		var added := CanvasItemMaterial.new()
		added.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		light.material = added
		_redrawn.append(light)
	_redrawn.append(DrawNode.make(self, func(ci: CanvasItem): Art.blit(ci, "ui/menu_vignette", Vector2.ZERO)))


func _process(delta: float) -> void:
	super(delta)
	for node: Node2D in _redrawn:
		node.queue_redraw()


func _draw() -> void:
	Art.blit(self, "ui/menu_sky", Vector2.ZERO)
	_stars()
	var moving := Effects.on("ui_animations")
	_endless("ui/menu_clouds", 22.0, time * CLOUD_SPEED if moving else 0.0)
	_endless("ui/menu_far", 128.0, time * FAR_SPEED if moving else 0.0)
	Art.blit(self, "ui/menu_road", Vector2(0, 258))
	for car: Array in CARS:
		_car(car)
	Art.blit(self, "ui/menu_block_left", LEFT)
	var typing := int(time * 3.0) % 2 if moving and fmod(time, 7.0) < 5.0 else 0
	Art.blit(self, "ui/menu_silhouette", LEFT + Vector2(44, 44), typing)
	Art.blit(self, "ui/menu_block_right", RIGHT)
	for sign: Array in SIGNS:
		Art.blit(self, "ui/menu_sign_" + sign[0], sign[1], 1 if _lit(sign[2]) else 0)
	if int(time * 1.3) % 2 == 0:
		Art.blit(self, "ui/title_lamp", RIGHT + Vector2(122, -2))


## A layer as wide as the screen that repeats sideways, moved by "way" pixels.
func _endless(picture: String, y: float, way: float) -> void:
	var x := -roundf(fposmod(way, 640.0))
	Art.blit(self, picture, Vector2(x, y))
	Art.blit(self, picture, Vector2(x + 640.0, y))


## One of the cars that pass without hurry; the one driving left is mirrored.
func _car(car: Array) -> void:
	var picture := CarArt.traffic_car(car[0])
	var way: int = car[2]
	var x := roundf(fposmod(float(car[3]) + time * float(car[1]) * way, 800.0) - 80.0)
	var size := picture.get_size()
	var wheels := 290.0 if way > 0 else 282.0
	draw_set_transform(Vector2(x + (size.x if way < 0 else 0.0), wheels - size.y), 0.0, Vector2(way, 1))
	draw_texture(picture, Vector2.ZERO, Color(0.74, 0.66, 0.9))
	draw_set_transform(Vector2.ZERO)


## A neon sign is lit most of the time; now and then it stumbles.
func _lit(offset: float) -> bool:
	if not Effects.on("flicker"):
		return true
	var beat := fmod(time + offset, 6.3)
	return beat < 5.2 or fmod(beat * 9.0, 2.0) < 1.0 and beat < 5.9


## What stands in front of the city: the papers in the air, the desk and the dark edge.
func _draw_front(ci: CanvasItem) -> void:
	if Effects.on("particles"):
		for paper in _papers:
			var at := Vector2(paper["x"] + sin(time * 1.3 + paper["phase"]) * 16.0, paper["y"])
			var turn := sin(time * 2.0 + paper["phase"]) * 0.7
			var flat := maxf(0.25, absf(cos(time * 2.6 + paper["phase"])))
			var by: float = paper["size"] * 0.8
			ci.draw_set_transform(at.round(), turn, Vector2(flat * by, by))
			Art.draw_tile(ci, "paper", Vector2(-16, -16), 0, 0)
		ci.draw_set_transform(Vector2.ZERO)
	Art.blit(ci, "ui/menu_desk", DESK)
	Art.blit(ci, "ui/menu_papers", STACKS)
	Art.blit(ci, "ui/menu_mug", MUG)
	if Effects.on("particles"):
		for i in 3:   # steam over the mug
			var rise := fposmod(time * 0.45 + i / 3.0, 1.0)
			var at := MUG + Vector2(6 + sin(rise * 5.0 + i) * 4.0, 2.0 - rise * 28.0)
			ci.draw_texture_rect(Art.need("cutscene/puff"), Rect2(at.round(), Vector2(14, 14) * (0.6 + rise)),
				false, Color(1, 0.95, 1, 0.28 * (1.0 - rise)))
	Art.blit(ci, "ui/menu_lamp", LAMP)
