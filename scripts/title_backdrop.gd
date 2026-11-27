extends Control
## The living background of the screens around the main menu: a night city with windows
## going on and off, cars on the road, papers falling and (with "office") a lit window where
## the hero, still a swot, types at his desk. The still parts are assets/sprites/ui/title_*;
## stars, windows, lamps and car lights are small sprites the code switches.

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
	draw_texture(Art.need("ui/title_back"), Vector2.ZERO)
	_live_lights()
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


## What lives on a picture of the sky: stars, mast lamps and the windows of the near towers.
func _live_lights() -> void:
	_stars()
	for i in 12:
		_tower_lights(i)


func _stars() -> void:
	for i in 60:
		var twinkle := 0.35 + 0.45 * absf(sin(time * (0.6 + (i % 5) * 0.3) + i))
		var at := Vector2((i * 167) % 640, 4 + (i * 53) % 150)
		Art.blit(self, "ui/title_star", at, 1 if i % 9 == 4 else 0, Color(1, 1, 1, twinkle))


## The blinking lamp of a mast and the windows of a near tower.
func _tower_lights(i: int) -> void:
	var height := 38 + (i * 59) % 80
	var at := Vector2(i * 56 - 8, HORIZON - height)
	if i % 3 == 1 and int(time * 1.4 + i) % 2 == 0:
		Art.blit(self, "ui/title_lamp", at + Vector2(21, -16))
	for row in (height - 8) / 12:
		for column in 4:
			var seed_value := i * 31 + row * 7 + column * 13
			# every window keeps its light for a few seconds
			var beat := int(time / (2.5 + seed_value % 5) + seed_value * 0.37)
			var kind := 0
			if (seed_value + beat * 5) % 7 < 2:
				kind = 1 if seed_value % 4 else 2
			var pane := at + Vector2(5 + column * 10, 8 + row * 12)
			Art.blit(self, "ui/title_window", pane, kind)


func _road() -> void:
	Art.blit(self, "ui/title_road", Vector2(0, HORIZON))
	for i in 12:
		var x := fposmod(i * 58.0 - time * 14.0, 700.0) - 30.0
		Art.blit(self, "ui/title_dash", Vector2(roundf(x), HORIZON + 15))
	for i in 4:  # lights of passing cars
		var right := i % 2 == 0
		var speed := 70.0 + i * 23.0
		var x := fposmod(i * 190.0 + time * speed * (1.0 if right else -1.0), 800.0) - 80.0
		var y := HORIZON + (8.0 if right else 22.0)
		Art.blit(self, "ui/title_light", Vector2(roundf(x - (30.0 if right else 0.0)), y), 0 if right else 1)


## The office block in front of the city: rows of dim windows round the big one.
func _block() -> void:
	Art.blit(self, "ui/title_block", Vector2(362, 104))
	for column in 9:
		for row in 2:
			var pane := Vector2(371 + column * 28, 115 + row * 148)
			var beat := int(time / (3.0 + (column + row) % 4) + column * 0.7)
			var lit := (column * 3 + row * 5 + beat) % 5 < 2
			var kind := 0 if not lit else 2 if (column + beat) % 3 == 0 else 1
			Art.blit(self, "ui/title_pane", pane, kind)


## The window of the archive: warm lamp light, shelves, the hero and his computer.
func _room() -> void:
	var back: RefCounted = Art.sprite("ui/title_room")
	var front: RefCounted = Art.sprite("ui/title_room_front")
	if back and front:
		back.draw(self, ROOM.position)
		_clock_hands()
		_hero_at_desk()
		front.draw(self, ROOM.position)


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
