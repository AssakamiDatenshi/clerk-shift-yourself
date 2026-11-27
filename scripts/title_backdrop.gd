extends Control
## The living background of the screens around the main menu: a night city with windows
## going on and off, cars on the road, papers falling and (with "office") a lit window where
## the hero, still a swot, types at his desk. The pictures assets/sprites/ui/title_* replace
## the still parts; stars, windows, lamps and car lights are small sprites the code switches.

const UITheme := preload("res://scripts/ui_theme.gd")
const HORIZON := 292.0
const PAPERS := 22          # falling sheets with "particles"
const ROOM := Rect2(380, 142, 224, 118)   # the window of the hero

var office := false         # show the office block with the hero
var dim := 0.0              # darkness over everything, for screens with a lot of text
var time := 0.0
var hero: Dictionary
var _papers: Array = []


## While this background is on screen the interface wears the colours of the menu.
func _enter_tree() -> void:
	UITheme.menu_screens += 1


func _exit_tree() -> void:
	UITheme.menu_screens -= 1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(640, 360)
	# the hero as he began, whatever the last run bought him
	var run: Dictionary = GameState.run
	GameState.run = {}
	hero = Art.hero_look()
	GameState.run = run
	var random := RandomNumberGenerator.new()
	random.seed = 1984
	for i in PAPERS:
		_papers.append({"x": random.randf() * 660.0 - 10.0, "y": random.randf() * 400.0 - 40.0,
			"speed": 18.0 + random.randf() * 26.0, "phase": random.randf() * TAU,
			"size": 0.35 + (i % 4) * 0.12})


func _process(delta: float) -> void:
	time += delta
	for paper in _papers:
		paper["y"] += paper["speed"] * delta
		if paper["y"] > 370.0:
			paper["y"] = -34.0
			paper["x"] = fposmod(paper["x"] + 197.0, 660.0) - 10.0
	queue_redraw()


func _draw() -> void:
	var back := Art.texture("ui/title_back")
	if not back:
		Art.missing("ui/title_back")
	if back:
		draw_texture(back, Vector2.ZERO)
		_live_lights()
	else:
		_sky()
		_city()
	_road()
	if office:
		_block()
		_room()
	if Effects.on("particles"):
		for paper in _papers:
			var at := Vector2(paper["x"] + sin(time * 1.3 + paper["phase"]) * 16.0, paper["y"])
			var turn := sin(time * 2.0 + paper["phase"]) * 0.7
			var flat := maxf(0.25, absf(cos(time * 2.6 + paper["phase"])))
			var by: float = paper["size"]
			draw_set_transform(at.round(), turn, Vector2(flat * by, by))
			Art.draw_tile(self, "paper", Vector2(-16, -16))
		draw_set_transform(Vector2.ZERO)
	if dim > 0.0:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.01, 0.09, dim))


func _sky() -> void:
	var bands := [Color("0b0624"), Color("11082f"), Color("190b3d"), Color("260e4c"), Color("3a1159"),
		Color("551463"), Color("771a6a"), Color("9c2570"), Color("c43a72"), Color("e65c72")]
	var height := HORIZON / bands.size()
	for i in bands.size():
		draw_rect(Rect2(0, floorf(i * height), 640, ceilf(height)), bands[i])
		if i > 0:  # a dithered step between two bands
			for column in 160:
				draw_rect(Rect2(column * 4 + (i % 2) * 2, floorf(i * height) - 2, 2, 2), bands[i])
	_stars()
	draw_circle(Vector2(588, 44), 21, Color("ffd9f0", 0.14))
	draw_circle(Vector2(588, 44), 13, Color("ffeefa"))
	draw_circle(Vector2(582, 40), 11, Color("150a35"))
	# the striped sun of the posters, half behind the city
	var sun := Vector2(170, 250)
	for row in 33:
		var y := sun.y - 66.0 + row * 2.0
		var half := sqrt(maxf(0.0, 66.0 * 66.0 - pow(y - sun.y, 2.0)))
		if row > 14 and row % 5 < (row - 12) / 7:
			continue
		draw_rect(Rect2(sun.x - half, y, half * 2.0, 2), Color("ffe36b").lerp(Color("ff3e86"), row / 33.0))


## What lives on a picture of the sky: stars, mast lamps and the windows of the near towers.
func _live_lights() -> void:
	_stars()
	for i in 12:
		_tower_lights(i)


func _stars() -> void:
	for i in 60:
		var twinkle := 0.35 + 0.45 * absf(sin(time * (0.6 + (i % 5) * 0.3) + i))
		var at := Vector2((i * 167) % 640, 4 + (i * 53) % 150)
		if not Art.blit(self, "ui/title_star", at, 1 if i % 9 == 4 else 0, Color(1, 1, 1, twinkle)):
			draw_rect(Rect2(at, Vector2.ONE), Color(1, 1, 1, twinkle))


## The blinking lamp of a mast and the windows of a near tower.
func _tower_lights(i: int) -> void:
	var height := 38 + (i * 59) % 80
	var at := Vector2(i * 56 - 8, HORIZON - height)
	if i % 3 == 1 and int(time * 1.4 + i) % 2 == 0:
		if not Art.blit(self, "ui/title_lamp", at + Vector2(21, -16)):
			draw_rect(Rect2(at + Vector2(21, -16), Vector2(4, 3)), Color("ff3048"))
	for row in (height - 8) / 12:
		for column in 4:
			var seed_value := i * 31 + row * 7 + column * 13
			# every window keeps its light for a few seconds
			var beat := int(time / (2.5 + seed_value % 5) + seed_value * 0.37)
			var kind := 0
			if (seed_value + beat * 5) % 7 < 2:
				kind = 1 if seed_value % 4 else 2
			var pane := at + Vector2(5 + column * 10, 8 + row * 12)
			if not Art.blit(self, "ui/title_window", pane, kind):
				draw_rect(Rect2(pane, Vector2(5, 6)), [Color("2a1650"), Color("ffd166"), Color("6fe6ff")][kind])


func _city() -> void:
	for i in 21:  # far towers
		var height := 34 + (i * 41) % 62
		draw_rect(Rect2(i * 32 - 6, HORIZON - height, 28, height), Color("35134f"))
		for w in 6:
			if (i * 5 + w * 3) % 4 == 0:
				draw_rect(Rect2(i * 32 + (w % 2) * 10, HORIZON - height + 6 + (w / 2) * 11, 3, 3),
					Color("ffb86b", 0.55))
	for i in 12:  # near towers, their windows live
		var height := 38 + (i * 59) % 80
		var at := Vector2(i * 56 - 8, HORIZON - height)
		draw_rect(Rect2(at, Vector2(46, height)), Color("150a2c"))
		draw_rect(Rect2(at, Vector2(46, 2)), Color("56277a"))
		if i % 3 == 1:  # a mast
			draw_rect(Rect2(at + Vector2(22, -14), Vector2(2, 14)), Color("150a2c"))
		_tower_lights(i)


func _road() -> void:
	if not Art.blit(self, "ui/title_road", Vector2(0, HORIZON)):
		draw_rect(Rect2(0, HORIZON, 640, 360 - HORIZON), Color("0a0616"))
		draw_rect(Rect2(0, HORIZON, 640, 2), Color("ff3ea5"))
		draw_rect(Rect2(0, HORIZON + 2, 640, 2), Color("ff3ea5", 0.3))
	for i in 12:
		var x := fposmod(i * 58.0 - time * 14.0, 700.0) - 30.0
		if not Art.blit(self, "ui/title_dash", Vector2(roundf(x), HORIZON + 15)):
			draw_rect(Rect2(roundf(x), HORIZON + 15, 24, 1), Color("4a2c78"))
	for i in 4:  # lights of passing cars
		var right := i % 2 == 0
		var speed := 70.0 + i * 23.0
		var x := fposmod(i * 190.0 + time * speed * (1.0 if right else -1.0), 800.0) - 80.0
		var y := HORIZON + (8.0 if right else 22.0)
		var color := Color("ff4458") if right else Color("fff0b8")
		if Art.blit(self, "ui/title_light", Vector2(roundf(x - (30.0 if right else 0.0)), y), 0 if right else 1):
			continue
		draw_rect(Rect2(roundf(x), y, 4, 2), color)
		draw_rect(Rect2(roundf(x - (30.0 if right else -4.0)), y, 30, 1), Color(color, 0.25))


## The office block in front of the city: rows of dim windows round the big one.
func _block() -> void:
	var body := Rect2(362, 104, 262, HORIZON - 104)
	if Art.blit(self, "ui/title_block", body.position):
		for column in 9:
			for row in 2:
				var pane := Vector2(371 + column * 28, 115 + row * 148)
				var beat := int(time / (3.0 + (column + row) % 4) + column * 0.7)
				var lit := (column * 3 + row * 5 + beat) % 5 < 2
				var kind := 0 if not lit else 2 if (column + beat) % 3 == 0 else 1
				Art.blit(self, "ui/title_pane", pane, kind)
		return
	draw_rect(body.grow(2), Color("08041a"))
	draw_rect(body, Color("2b2450"))
	draw_rect(Rect2(body.position, Vector2(body.size.x, 5)), Color("6f5aa8"))
	draw_rect(Rect2(body.position + Vector2(-4, 5), Vector2(body.size.x + 8, 3)), Color("463a7a"))
	for column in 9:
		for row in 2:
			var at := Vector2(372 + column * 28, 116 + row * 148)
			var beat := int(time / (3.0 + (column + row) % 4) + column * 0.7)
			var lit := (column * 3 + row * 5 + beat) % 5 < 2
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(20, 18)), Color("120c28"))
			draw_rect(Rect2(at, Vector2(18, 16)), Color("ffcf7a") if lit else Color("44396c"))
			draw_rect(Rect2(at + Vector2(8, 0), Vector2(2, 16)), Color("120c28"))
			if lit and (column + beat) % 3 == 0:  # somebody works late
				draw_rect(Rect2(at + Vector2(2, 8), Vector2(6, 8)), Color("4a2c3c"))
				draw_rect(Rect2(at + Vector2(3, 4), Vector2(4, 4)), Color("4a2c3c"))


## The window of the archive: warm lamp light, shelves, the hero and his computer.
func _room() -> void:
	var back: RefCounted = Art.sprite("ui/title_room")
	var front: RefCounted = Art.sprite("ui/title_room_front")
	if back and front:
		back.draw(self, ROOM.position)
		_clock_hands()
		_hero_at_desk()
		front.draw(self, ROOM.position)
		return
	draw_rect(ROOM.grow(5), Color("08041a"))
	draw_rect(ROOM.grow(3), Color("ffcf7a"))
	draw_rect(ROOM, Color("7d8a6c"))
	draw_rect(Rect2(ROOM.position, Vector2(ROOM.size.x, 62)), Color("8d9a78"))
	for i in 8:  # light from the lamp
		draw_rect(Rect2(ROOM.position.x + 128 - i * 7, ROOM.position.y + 8 + i * 9, 40 + i * 14, 9),
			Color("fff0b0", 0.075))
	for shelf in 2:  # shelves with folders
		var y := ROOM.position.y + 26 + shelf * 24
		for i in 9:
			var tone: Color = [Color("c3ddc2"), Color("8faf93"), Color("c6c997"), Color("7f968a")][(i + shelf * 2) % 4]
			var tall := 14 + (i * 3 + shelf) % 5
			draw_rect(Rect2(ROOM.position.x + 8 + i * 7, y - tall, 6, tall), tone)
		draw_rect(Rect2(ROOM.position.x + 5, y, 70, 3), Color("4c5a40"))
	var clock := ROOM.position + Vector2(196, 24)
	draw_circle(clock, 10, Color("eef3e4"))
	draw_arc(clock, 10, 0.0, TAU, 24, Color("33402c"), 2.0)
	_clock_hands()
	draw_rect(Rect2(ROOM.position.x + 150, ROOM.position.y + 6, 3, 12), Color("33402c"))
	draw_rect(Rect2(ROOM.position.x + 138, ROOM.position.y + 16, 28, 8), Color("e6d66a"))
	_hero_at_desk()
	draw_rect(Rect2(ROOM.position.x, ROOM.end.y - 4, ROOM.size.x, 4), Color("4c5a40"))
	for i in 3:  # a growing pile of paper
		draw_rect(Rect2(ROOM.position.x + 18 + i % 2 * 3, ROOM.end.y - 12 - i * 6, 30, 5), Color("eef2e0"))
		draw_rect(Rect2(ROOM.position.x + 18 + i % 2 * 3, ROOM.end.y - 8 - i * 6, 30, 1), Color("8a9985"))
	# the frame of the window and the sill
	draw_rect(Rect2(ROOM.position.x + 111, ROOM.position.y, 2, ROOM.size.y), Color("2b2450", 0.55))
	draw_rect(Rect2(ROOM.position.x + 6, ROOM.position.y + 4, 3, 50), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(ROOM.position.x - 9, ROOM.end.y + 3, ROOM.size.x + 18, 5), Color("6f5aa8"))


func _clock_hands() -> void:
	var clock := ROOM.position + Vector2(196, 24)
	draw_line(clock, clock + Vector2.from_angle(time * 0.7) * 7.0, Color("33402c"), 1.0)
	draw_line(clock, clock + Vector2(0, -5), Color("33402c"), 1.0)


## The hero sits behind the desk, three times his size.
func _hero_at_desk() -> void:
	var seat := Vector2(ROOM.position.x + 76, ROOM.position.y + 14)
	var bob := roundf(absf(sin(time * 7.0)))
	draw_set_transform(seat + Vector2(0, bob), 0.0, Vector2(3, 3))
	Art.draw_character(self, Vector2.ZERO, hero, "desk", int(time * 6.0))
	draw_set_transform(seat + Vector2(0, 54), 0.0, Vector2(2, 2))
	Art.draw_tile(self, "desk", Vector2(24, 0))
	Art.draw_tile(self, "desk", Vector2(-8, 0), 0, 1)
	draw_set_transform(Vector2.ZERO)
