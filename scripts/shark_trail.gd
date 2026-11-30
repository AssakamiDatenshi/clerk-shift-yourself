extends Node2D
## What the Shark (scripts/mask.gd) leaves on the floor: neon afterimages of the hero, speed
## lines, dust from under his feet, papers blown off as he passes, a fin cutting through his
## wake, and the shockwave of his entrance. Drawn in floor pixels under the people (a child of
## scripts/office_view.gd). Everything fades out on its own when the mask comes off.
## "shark_fx" (and "particles" for dust and papers) switch the trail off; the shockwave and the
## hero's glow follow the player's "Bright effects".

const Mask := preload("res://scripts/mask.gd")
const ActorView := preload("res://scripts/actor_view.gd")
const NEON := Color("ff297a")
const CYAN := Color("4ff0ff")
const ECHO_EVERY := 0.05       # seconds between two afterimages
const ECHO_LIFE := 0.28
const LINE_EVERY := 0.06
const LINE_LIFE := 0.22
const DUST_EVERY := 0.11
const DUST_LIFE := 0.45
const PAPER_EVERY := 0.9       # a sheet blown off now and then, not a storm
const FIN_BEHIND := 0.32       # the fin follows this many seconds behind the hero
const WAVE_LIFE := 0.36
const WAVE_RADIUS := 44.0

var office: Node
var hero: ActorView
var papers: Node2D
var echoes: Array = []     # {pos, texture, age}
var lines: Array = []      # {pos, way, length, age}
var dust: Array = []       # {pos, velocity, frame, age}
var path: Array = []       # [time, feet] of the last second, for the fin
var waves: Array = []      # ages of the shockwaves
var time := 0.0
var _echo := 0.0
var _line := 0.0
var _dust := 0.0
var _paper := 0.0


## The Shark comes: a ring runs out from the hero ("Bright effects").
func shockwave() -> void:
	if Effects.shark_bright():
		waves.append(0.0)


func update(delta: float, moving: bool, way: Vector2) -> void:
	time += delta
	var feet: Vector2 = office.player.pos + Vector2(0, 8)
	var fx := Effects.on("shark_fx")
	var active := Mask.on and moving and fx
	path.append([time, feet])
	while not path.is_empty() and time - float(path[0][0]) > 1.0:
		path.pop_front()
	_echo -= delta
	_line -= delta
	_dust -= delta
	_paper -= delta
	if active and _echo <= 0.0:
		_echo = ECHO_EVERY
		var frames: SpriteFrames = hero.sprite.sprite_frames
		if frames:
			echoes.append({"pos": feet, "texture": frames.get_frame_texture(hero.sprite.animation, hero.sprite.frame),
				"age": 0.0})
	if active and _line <= 0.0:
		_line = LINE_EVERY
		var side := Vector2(-way.y, way.x) * randf_range(-10.0, 10.0)
		lines.append({"pos": feet + Vector2(0, -12) + side - way * 10.0, "way": way,
			"length": randf_range(6.0, 14.0), "age": 0.0})
	if active and Effects.on("particles"):
		if _dust <= 0.0:
			_dust = DUST_EVERY
			dust.append({"pos": feet + Vector2(randf_range(-4.0, 4.0), -1.0),
				"velocity": -way * randf_range(8.0, 20.0) + Vector2(0, randf_range(-8.0, -3.0)),
				"frame": randi_range(0, 2), "age": 0.0})
		if _paper <= 0.0:
			_paper = PAPER_EVERY * randf_range(0.7, 1.4)
			papers.burst(feet + Vector2(randf_range(-10.0, 10.0), -6.0), 1)
	for item in echoes:
		item["age"] += delta
	for item in lines:
		item["age"] += delta
		item["pos"] -= item["way"] * 40.0 * delta
	for item in dust:
		item["age"] += delta
		item["pos"] += item["velocity"] * delta
	for i in waves.size():
		waves[i] += delta
	echoes = echoes.filter(func(item): return item["age"] < ECHO_LIFE)
	lines = lines.filter(func(item): return item["age"] < LINE_LIFE)
	dust = dust.filter(func(item): return item["age"] < DUST_LIFE)
	waves = waves.filter(func(age): return age < WAVE_LIFE)
	_glow()
	queue_redraw()


## The hero's neon outline and quicker, harder stride, eased with the mask.
func _glow() -> void:
	var sprite := hero.sprite
	sprite.speed_scale = lerpf(1.0, 1.7, Mask.shown)
	if Mask.shown > 0.0 and Effects.shark_bright():
		if not sprite.material:
			var material := ShaderMaterial.new()
			material.shader = preload("res://scripts/shark_outline.gdshader")
			sprite.material = material
		(sprite.material as ShaderMaterial).set_shader_parameter("amount", Mask.shown)
	elif sprite.material:
		sprite.material = null


func _draw() -> void:
	var shown := Mask.shown
	for item in echoes:
		var left: float = 1.0 - item["age"] / ECHO_LIFE
		draw_texture(item["texture"], (item["pos"] - ActorView.FEET).round(),
			Color(NEON.lerp(CYAN, 1.0 - left), 0.45 * left * shown))
	for item in lines:
		var left: float = 1.0 - item["age"] / LINE_LIFE
		var from: Vector2 = item["pos"].round()
		draw_line(from, (from - item["way"] * item["length"] * left).round(), Color(1, 1, 1, 0.5 * left * shown), 1.0)
	for item in dust:
		var left: float = 1.0 - item["age"] / DUST_LIFE
		Art.blit(self, "fx/smoke", item["pos"].round(), item["frame"], Color(0.85, 0.82, 0.9, 0.55 * left))
	_draw_fin(shown)
	for age in waves:
		var part: float = age / WAVE_LIFE
		var radius := roundf(lerpf(6.0, WAVE_RADIUS, sqrt(part)))
		draw_arc(office.player.pos + Vector2(0, 4), radius, 0.0, TAU, 32, Color(NEON, 0.6 * (1.0 - part)), 2.0)
		draw_arc(office.player.pos + Vector2(0, 4), radius - 3.0, 0.0, TAU, 32, Color(CYAN, 0.3 * (1.0 - part)), 1.0)


## A fin in the hero's wake, a moment behind him, only while the Shark is under way.
func _draw_fin(shown: float) -> void:
	if shown < 0.5 or not Effects.on("shark_fx") or path.size() < 2:
		return
	var behind: Vector2 = path[0][1]
	for entry in path:
		if time - float(entry[0]) <= FIN_BEHIND:
			behind = entry[1]
			break
	var feet: Vector2 = path[-1][1]
	if behind.distance_to(feet) < 10.0:
		return   # standing still: the fin sinks
	var frame := 0 if feet.x >= behind.x else 1
	var bob := roundf(sin(time * 9.0))
	Art.blit(self, "fx/shark_fin", (behind + Vector2(0, bob)).round(), frame, Color(1, 1, 1, 0.75 * (shown - 0.5) * 2.0))
