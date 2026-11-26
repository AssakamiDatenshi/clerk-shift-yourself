extends Control
## The reprisal in the alley, shown as a short scene over the street: the one who walks in,
## the one who follows, their shadows on the brick wall, the blow only as a shadow and a
## flash, then darkness. No blood, no wounds, nothing is seen to happen to anybody. One key
## skips it. The picture is painted in a 320x180 field shown twice as large.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const ShopWindow := preload("res://scripts/shop_window.gd")

const LENGTH := 6.2        # the whole scene, seconds
const DEAF := 0.35         # the key that confirmed the target does not skip at once
const CLOSE_UP := 3.4      # from here only the shadows on the wall
const RAISE := 3.55        # the arm goes up
const SWING := 4.45        # and comes down
const FLASH := 4.62        # the flash: the blow itself is never seen
const DARK := 4.95         # black
const GLIMMER := 5.3       # the lamp comes back for a moment over an empty place

const FIELD := Vector2(320, 180)
const GROUND := 140.0      # where the wall meets the ground
const FEET := 160.0        # where the two walk
const LAMP := Vector2(170, 30)
const INK := Color("07040a")
const SILHOUETTE := Color("0b0710")
const RIM := Color("c88a48")
const WARM := Color(1.0, 0.76, 0.42)

var time := 0.0
var done := false
var _after: Callable
var _scene: Node2D
var _shadows := CanvasGroup.new()
var _shade: Node2D
var _front: Node2D
var _stepped := false
var _struck := false


## Plays the scene over parent; after() is called when it ends or is skipped.
static func open(parent: Node, after: Callable) -> Control:
	var scene: Control = load("res://scripts/reprisal.gd").new()
	scene._after = after
	ShopWindow.attach(parent, scene)
	return scene


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scene = DrawNode.make(self, _draw_back)
	_scene.scale = Vector2(2, 2)
	# the shadows are put together first and laid over the wall as one, without darker seams
	_shadows.self_modulate = Color(1, 1, 1, 0.78)
	_shadows.scale = Vector2(2, 2)
	add_child(_shadows)
	_shade = DrawNode.make(_shadows, _draw_shadows)
	_front = DrawNode.make(self, _draw_front)
	_front.scale = Vector2(2, 2)
	var hint := UI.label(self, Texts.t("reprisal.skip"), Vector2(430, 342), Vector2(200, 14), 11, UITheme.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT)
	UI.outline(hint)
	Sound.play("tension")


func _process(delta: float) -> void:
	if done:
		return
	time += delta
	if not _stepped and time >= 1.5:
		_stepped = true
		Sound.play("steps")
	if not _struck and time >= FLASH:
		_struck = true
		Sound.play("axe")
	# the shaking of the picture at the blow
	var jolt := Vector2.ZERO
	if Effects.on("shake") and time >= FLASH and time < DARK:
		jolt = (Vector2(sin(time * 97.0), cos(time * 131.0)) * 5.0 * (DARK - time) / (DARK - FLASH)).round() * 2.0
	_scene.position = jolt
	_shadows.position = jolt
	_front.position = jolt
	_scene.queue_redraw()
	_shade.queue_redraw()
	_front.queue_redraw()
	_shadows.visible = time < DARK
	if time >= LENGTH:
		finish()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if time >= DEAF and event.pressed and not event.echo \
			and (event.is_action("action") or event.is_action("pause")):
		finish()


func finish() -> void:
	if done:
		return
	done = true
	hide()
	queue_free()
	if _after.is_valid():
		_after.call()


# ---------------------------------------------------------------- who stands where

## 0..1 of the way from the moment "from" to the moment "to", eased.
func _span(from: float, to: float) -> float:
	return smoothstep(from, to, time)


## The one who walks in from the right, stops under the lamp and notices too late.
func _victim() -> Dictionary:
	var walking := time < 2.2
	var x := lerpf(345.0, 196.0, clampf((time - 0.2) / 2.0, 0.0, 1.0))
	x += 12.0 * _span(2.85, 3.3)   # a step back
	var face := -1.0
	if time > 2.3 and time < 2.75:
		face = 1.0                 # he looks round the wrong way
	return {"x": x, "face": face, "step": time * 7.0 if walking else 0.0, "guard": _span(2.8, 3.2)}


## The one who follows.
func _hero() -> Dictionary:
	var x := lerpf(-30.0, 122.0, clampf((time - 1.2) / 2.1, 0.0, 1.0))
	return {"x": x, "face": 1.0, "step": time * 5.0 if time > 1.2 and time < 3.3 else 0.0,
		"arm": 0.35 * _span(3.0, 3.4)}


## A figure made of simple shapes. height: from the feet to the top of the head. face: 1
## looks right, -1 left. step: phase of the walk (0 stands). arm: 0 hangs, 1 raised high,
## 2 brought down in front. guard: 0..1 both arms held up before the face, leaning away.
func _figure(ci: CanvasItem, feet: Vector2, height: float, color: Color, face: float, step: float,
		arm: float = 0.0, guard: float = 0.0, grow: float = 0.0) -> void:
	var u := height / 60.0
	var swing := sin(step) if step > 0.0 else 0.0
	var bob := -absf(cos(step)) * u if step > 0.0 else 0.0
	var lean := Vector2(-face * 6.0 * guard * u + face * 3.0 * clampf(arm - 1.0, 0.0, 1.0) * u, 0)
	var hip := feet + Vector2(0, -26 * u + bob)
	var chest := feet + Vector2(0, -44 * u + bob) + lean
	var head := chest + Vector2(face * u, -10 * u) + lean * 0.3
	for side in [-1.0, 1.0]:
		var foot := feet + Vector2(side * (4.0 + 7.0 * swing) * u, 0)
		var knee := (hip + foot) / 2.0 + Vector2(face * 1.5 * u, 0)
		_limb(ci, [hip + Vector2(side * 2.5 * u, 0), knee, foot], 5.0 * u + grow, color)
		ci.draw_rect(Rect2(foot + Vector2(-3 * u + face * 2 * u, -2.5 * u), Vector2(7 * u, 3 * u)).grow(grow / 2.0),
			color)
	# the coat
	ci.draw_colored_polygon(PackedVector2Array([chest + Vector2(-9 * u - grow, -3 * u), chest + Vector2(-5 * u, -6 * u - grow),
		chest + Vector2(5 * u, -6 * u - grow), chest + Vector2(9 * u + grow, -3 * u),
		hip + Vector2(7 * u + grow, 3 * u), hip + Vector2(-7 * u - grow, 3 * u)]), color)
	ci.draw_circle(head, 6.0 * u + grow / 2.0, color)
	ci.draw_rect(Rect2(chest + Vector2(-2.5 * u, -8 * u), Vector2(5 * u, 4 * u)), color)
	var shoulder := chest + Vector2(-face * 5 * u, -3 * u)
	var front := chest + Vector2(face * 6 * u, -3 * u)
	if guard > 0.0:
		for item in [[shoulder, 0.0], [front, 3.0]]:
			var from: Vector2 = item[0]
			var elbow := from + Vector2(face * 7 * u * guard, lerpf(12.0, 2.0 + item[1], guard) * u)
			var hand := elbow + Vector2(face * 4 * u * guard, lerpf(10.0, -13.0, guard) * u)
			_limb(ci, [from, elbow, hand], 4.0 * u + grow, color)
		return
	var back_hand := shoulder + Vector2(-face * (2.0 - 5.0 * swing) * u, 20 * u)
	_limb(ci, [shoulder, back_hand], 4.0 * u + grow, color)
	# the front arm turns from hanging, back over the head, then forward and down
	var turn := lerpf(PI * 0.5 - 0.1 * swing, -PI * 0.62, clampf(arm, 0.0, 1.0))
	if arm > 1.0:
		turn = lerpf(-PI * 0.62, PI * 0.08, clampf(arm - 1.0, 0.0, 1.0))
	var way := Vector2(cos(turn) * face, sin(turn))
	var elbow := front + way * 12.0 * u
	var hand := elbow + way.rotated(-face * 0.35 * clampf(arm, 0.0, 1.0)) * 11.0 * u
	_limb(ci, [front, elbow, hand], 4.2 * u + grow, color)
	ci.draw_circle(hand, 2.8 * u + grow / 2.0, color)


func _limb(ci: CanvasItem, points: Array, width: float, color: Color) -> void:
	for i in points.size() - 1:
		ci.draw_line(points[i], points[i + 1], color, width)
	for point in points:
		ci.draw_circle(point, width / 2.0, color)


# ---------------------------------------------------------------- the wall

func _flicker() -> float:
	if not Effects.on("flicker"):
		return 1.0
	if (time > 2.75 and time < 2.83) or (time > 2.92 and time < 2.97):
		return 0.25
	return 0.93 + 0.07 * sin(time * 23.0) * sin(time * 7.0)


func _draw_back(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(-8, -8, FIELD.x + 16, FIELD.y + 16), Color.BLACK)
	if time >= DARK:
		return
	if time >= CLOSE_UP:
		# close on the wall: bigger bricks, the light of the lamp from above
		_bricks(ci, Rect2(-8, -8, FIELD.x + 16, FIELD.y + 16), Vector2(40, 17))
		if Effects.on("lights"):
			var middle := Vector2(165, 70 - 6.0 * _span(CLOSE_UP, FLASH))
			for i in 6:
				ci.draw_circle(middle, 180.0 - i * 27.0, Color(WARM, 0.045 * _flicker()))
		else:
			ci.draw_rect(Rect2(40, 10, 245, 170), Color(WARM, 0.12))
		return
	_bricks(ci, Rect2(0, 0, FIELD.x, GROUND), Vector2(22, 9))
	# the ground
	ci.draw_rect(Rect2(0, GROUND, FIELD.x, FIELD.y - GROUND), Color("181220"))
	ci.draw_rect(Rect2(0, GROUND, FIELD.x, 2), Color("08050c"))
	for i in 40:
		ci.draw_rect(Rect2((i * 53) % 320, GROUND + 5 + (i * 17) % 33, 7 + i % 5, 1), Color("2a2036"))
	# the lamp's light on the wall and on the ground
	var light := _flicker()
	if Effects.on("lights"):
		for i in 5:
			var spread := 150.0 - i * 24.0
			ci.draw_colored_polygon(PackedVector2Array([LAMP + Vector2(-6, 4), LAMP + Vector2(6, 4),
				Vector2(LAMP.x + spread, FEET + 8), Vector2(LAMP.x - spread, FEET + 8)]), Color(WARM, 0.04 * light))
		for i in 4:
			ci.draw_circle(LAMP + Vector2(0, 8), 38.0 - i * 9.0, Color(WARM, 0.05 * light))
	else:
		ci.draw_colored_polygon(PackedVector2Array([LAMP + Vector2(-6, 4), LAMP + Vector2(6, 4),
			Vector2(LAMP.x + 120, FEET + 8), Vector2(LAMP.x - 120, FEET + 8)]), Color(WARM, 0.13 * light))
	# pipes and the foot of a fire escape
	ci.draw_rect(Rect2(22, 0, 5, GROUND), INK)
	ci.draw_rect(Rect2(23, 0, 2, GROUND), Color("4a4256"))
	for y in [24, 78, 120]:
		ci.draw_rect(Rect2(20, y, 9, 3), Color("5a506a"))
	for i in 3:
		ci.draw_rect(Rect2(252, 6 + i * 20, 62, 2), INK)
		ci.draw_line(Vector2(256, 8 + i * 20), Vector2(300, 26 + i * 20), INK, 2.0)
		for bar in 6:
			ci.draw_rect(Rect2(254 + bar * 11, 6 + i * 20 - 9, 1, 9), INK)


func _bricks(ci: CanvasItem, area: Rect2, brick: Vector2) -> void:
	ci.draw_rect(area, Color("12090d"))
	var row := 0
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x - (brick.x / 2.0 if row % 2 else 0.0)
		var column := 0
		while x < area.end.x:
			var left := maxf(x, area.position.x)
			var tone := (column * 5 + row * 3) % 7
			var color := Color("3a1c22") if tone < 4 else Color("43222a") if tone < 6 else Color("30181f")
			ci.draw_rect(Rect2(left, y, minf(x + brick.x - 1, area.end.x) - left, minf(brick.y - 1, area.end.y - y)),
				color)
			x += brick.x
			column += 1
		y += brick.y
		row += 1


## The shadows: far from the lamp they are thrown further and taller than their owners.
func _draw_shadows(ci: CanvasItem) -> void:
	if time >= DARK:
		return
	if time >= CLOSE_UP:
		var push := _span(CLOSE_UP, FLASH)
		var arm := 0.45 + 0.55 * _span(RAISE, SWING - 0.15)
		if time >= SWING:
			arm = 1.0 + clampf((time - SWING) / (FLASH - SWING), 0.0, 1.0)
		_figure(ci, Vector2(88 + 12.0 * push, 228), 168.0 + 12.0 * push, Color.BLACK, 1.0, 0.0, arm)
		_figure(ci, Vector2(238 + 8.0 * push, 220), 140.0, Color.BLACK, -1.0, 0.0, 0.0,
			0.6 + 0.4 * _span(CLOSE_UP, SWING))
		return
	for who: Dictionary in [_hero(), _victim()]:
		var x: float = who["x"]
		var thrown := LAMP.x + (x - LAMP.x) * 1.35
		var tall := 80.0 + minf(46.0, absf(x - LAMP.x) * 0.45)
		_figure(ci, Vector2(thrown, GROUND), tall, Color.BLACK, who["face"], who["step"], who.get("arm", 0.0),
			who.get("guard", 0.0))


func _draw_front(ci: CanvasItem) -> void:
	if time < CLOSE_UP:
		_draw_street(ci)
	if time >= CLOSE_UP and time < DARK and Effects.on("particles"):
		_motes(ci, Rect2(60, 10, 200, 140))
	# the dark closing in from the sides
	if time < DARK:
		for i in 6:
			var width := 54.0 - i * 9.0
			ci.draw_rect(Rect2(-8, -8, width + 8, FIELD.y + 16), Color(0, 0, 0, 0.14))
			ci.draw_rect(Rect2(FIELD.x - width, -8, width + 8, FIELD.y + 16), Color(0, 0, 0, 0.14))
	if time >= GLIMMER:
		_draw_glimmer(ci)
	# the flash, burning out into darkness
	if time >= FLASH and time < DARK + 0.15:
		var part := clampf((time - FLASH) / (DARK + 0.15 - FLASH), 0.0, 1.0)
		var strength := 0.96 if Effects.on("flash") else 0.4
		ci.draw_rect(Rect2(-8, -8, FIELD.x + 16, FIELD.y + 16),
			Color(Color.WHITE.lerp(Color("ffb060"), part), strength * (1.0 - part * part)))
	# cinema bars, and the fade at the start
	ci.draw_rect(Rect2(-8, -8, FIELD.x + 16, 20), Color.BLACK)
	ci.draw_rect(Rect2(-8, FIELD.y - 12, FIELD.x + 16, 20), Color.BLACK)
	if time < 0.45:
		ci.draw_rect(Rect2(-8, -8, FIELD.x + 16, FIELD.y + 16), Color(0, 0, 0, 1.0 - time / 0.45))


func _draw_lamp(ci: CanvasItem, light: float) -> void:
	ci.draw_rect(Rect2(LAMP.x - 1, 4, 2, LAMP.y - 8), INK)
	ci.draw_colored_polygon(PackedVector2Array([LAMP + Vector2(-5, -7), LAMP + Vector2(5, -7), LAMP + Vector2(10, 1),
		LAMP + Vector2(-10, 1)]), Color("241c2a"))
	ci.draw_rect(Rect2(LAMP + Vector2(-5, 1), Vector2(10, 4)), Color("3a2c20").lerp(Color("ffe2a4"), light))


## The two in front of the wall, the bins, the puddle and the rain.
func _draw_street(ci: CanvasItem) -> void:
	var light := _flicker()
	_draw_lamp(ci, light)
	# a dumpster on the left, a bin and boxes on the right
	ci.draw_rect(Rect2(34, 112, 56, 36), INK)
	ci.draw_rect(Rect2(36, 119, 52, 27), Color("1d3630"))
	ci.draw_rect(Rect2(32, 112, 60, 8), Color("2c4c44"))
	for i in 4:
		ci.draw_rect(Rect2(44 + i * 12, 122, 2, 21), Color("122420"))
	ci.draw_rect(Rect2(87, 120, 1, 24), Color(WARM, 0.35 * light))
	ci.draw_rect(Rect2(260, 118, 24, 32), INK)
	ci.draw_rect(Rect2(262, 123, 20, 25), Color("34323e"))
	ci.draw_rect(Rect2(258, 117, 28, 5), Color("504c5c"))
	for i in 4:
		ci.draw_rect(Rect2(265 + i * 4, 125, 1, 20), Color("22202a"))
	ci.draw_rect(Rect2(262, 124, 1, 22), Color(WARM, 0.3 * light))
	ci.draw_rect(Rect2(287, 135, 24, 17), Color("2c1e14"))
	ci.draw_rect(Rect2(287, 135, 24, 2), Color("4a3422"))
	# a puddle with the lamp in it
	ci.draw_rect(Rect2(148, 166, 46, 2), Color("2c2440"))
	ci.draw_rect(Rect2(160 + roundf(sin(time * 3.0)), 166, 20, 1), Color(WARM, 0.55 * light))
	var victim := _victim()
	var hero := _hero()
	for who in [victim, hero]:
		var feet := Vector2(roundf(who["x"]), FEET)
		ci.draw_rect(Rect2(feet + Vector2(-13, -1), Vector2(26, 3)), Color(0, 0, 0, 0.5))
		# a thin warm edge on the side of the lamp, then the dark shape over it
		var side := signf(LAMP.x - feet.x)
		_figure(ci, feet + Vector2(side, -0.5), 58.0, Color(RIM, 0.8 * light), who["face"], who["step"],
			who.get("arm", 0.0), who.get("guard", 0.0))
		_figure(ci, feet, 58.0, SILHOUETTE, who["face"], who["step"], who.get("arm", 0.0), who.get("guard", 0.0))
	if Effects.on("particles"):
		_motes(ci, Rect2(100, 36, 140, 110))
		for i in 34:   # a thin rain
			var fall := fposmod(time * 150.0 + i * 47.0, 150.0)
			ci.draw_line(Vector2((i * 71) % 320 - fall * 0.12, fall + 10), Vector2((i * 71) % 320 - fall * 0.12 - 1,
				fall + 16), Color(0.7, 0.75, 1.0, 0.16), 1.0)


func _motes(ci: CanvasItem, area: Rect2) -> void:
	for i in 22:
		var at := area.position + Vector2(fposmod(i * 37.0 + sin(time + i) * 6.0, area.size.x),
			fposmod(i * 23.0 + time * (4.0 + i % 4), area.size.y))
		ci.draw_rect(Rect2(at.round(), Vector2(1, 1)), Color(WARM, 0.35))


## After the dark: the lamp alone, flickering over an empty place, and out.
func _draw_glimmer(ci: CanvasItem) -> void:
	var part := clampf((time - GLIMMER) / (LENGTH - GLIMMER), 0.0, 1.0)
	var light := sin(part * PI)
	if Effects.on("flicker") and fmod(part, 0.3) > 0.22:
		light *= 0.3
	ci.draw_colored_polygon(PackedVector2Array([LAMP + Vector2(-5, 4), LAMP + Vector2(5, 4),
		Vector2(LAMP.x + 62, FEET), Vector2(LAMP.x - 62, FEET)]), Color(WARM, 0.12 * light))
	ci.draw_rect(Rect2(LAMP.x - 40, FEET, 80, 1), Color(WARM, 0.2 * light))
	_draw_lamp(ci, light)
