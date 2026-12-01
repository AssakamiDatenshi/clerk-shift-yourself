extends Node2D
## The Shark's sign on the floor instead of a badge over it: a soft oval of light at the hero's
## feet. Cyan and breathing while the mask is ready (fed, Shift not held), a short bright flash
## when it becomes ready again after a meal, neon pink while the Shark is on; nothing while the
## hero is too hungry (the side panel says so). Drawn on the floor, under the people, so it covers
## nothing. World pixels, a child of office_view.gd. Effect "shark_glow".

const Mask := preload("res://scripts/mask.gd")
const READY := Color("4ff0ff")
const NEON := Color("ff297a")
const RADIUS := Vector2(15, 5.5)   # half the width and half the height of the oval
const FEET := Vector2(0, 7)        # from the hero's position to the middle of his feet

var office: Node
var time := 0.0


func update(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(office) or not Effects.on("shark_glow") or office.day_over:
		return
	var at: Vector2 = office.player.pos + FEET
	if Mask.shown > 0.02:
		_oval(at, NEON, 0.55 * Mask.shown, 1.15)
		return
	if Mask.hungry:
		return
	var breath := 0.5 + 0.5 * sin(time * 2.4) if Effects.on("ui_animations") else 0.7
	var strength := 0.22 + 0.16 * breath
	var size := 1.0
	if Mask.note == "ready" and Mask.note_left > 0.0:   # just fed: the light comes back with a flash
		strength = 0.6
		size = 1.0 + 0.35 * clampf(Mask.note_left, 0.0, 1.0)
	_oval(at, READY, strength, size)


## A soft oval: three layers, the outer ones fainter.
func _oval(at: Vector2, colour: Color, strength: float, size: float) -> void:
	for layer in 3:
		var grow := 1.0 + 0.35 * (2 - layer)
		var radius := RADIUS * size * grow
		var points := PackedVector2Array()
		for i in 24:
			var angle := TAU * i / 24.0
			points.append(at + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
		draw_colored_polygon(points, Color(colour, strength * (0.35 + 0.3 * layer)))
