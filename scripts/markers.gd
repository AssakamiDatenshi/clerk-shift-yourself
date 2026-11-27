extends Node2D
## Names of key people, "!" over people with assignments, arrows to task targets, frames round
## the furniture a task is waiting at and round whatever the action button would use now.
## Drawn in the interface layer, above the colour filter and the lights.

const UI := preload("res://scripts/ui.gd")
const Layout := preload("res://scripts/layout.gd")
const VIEW := Layout.VIEW
const OFFER := Color("ff9f1c")
const OUTLINE := Color(0.05, 0.03, 0.08)
const ARROW := Color("ffe11f")       # the pointer to a task target
const ARROW_HOT := Color("ff9a1f")   # and the colour it pulses towards
const THREAT := Color("ff1f2e")      # the "!" over a thief
# the arrow lying along +x, tip at the origin
const ARROW_SHAPE := [Vector2(0, 0), Vector2(-15, -14), Vector2(-15, -6), Vector2(-28, -6), Vector2(-28, 6),
	Vector2(-15, 6), Vector2(-15, 14)]

var office: Node
var _groups: Dictionary = {}   # object cell -> Rect2 of the whole piece of furniture
var _shift := Vector2.ZERO
var _busy := false


## The office stops redrawing the markers when the day ends: follow a late shake ourselves
## and take the frames away as soon as a window is open.
func _process(_delta: float) -> void:
	if office and office.view and (Effects.shake_offset != _shift or office.busy() != _busy):
		queue_redraw()


func _draw() -> void:
	if not office or not office.view:
		return
	_shift = Effects.shake_offset
	_busy = office.busy()
	if not _busy:
		_draw_waiting()
		_draw_target()
		_draw_machines()
	for employee in office.people:
		var at: Vector2 = _on_screen(employee.pos)
		if not VIEW.grow(-6).has_point(at):
			continue
		if employee.info["key"]:
			_name(at, str(employee.info["name"]), UI.ACCENT)
		if not office.tasks.offer_from(employee.info["id"]).is_empty():
			var bob := roundf(sin(office.time * 5.0) * 2.0)
			# above the name of a key person, otherwise beside the head
			var top: Vector2 = at + (Vector2(-2, -74 + bob) if employee.info["key"] else Vector2(20, -44 + bob))
			if not Art.blit(self, "markers/offer", top.round()):
				draw_rect(Rect2(top - Vector2(4, 2), Vector2(12, 22)), Color.BLACK)
				draw_rect(Rect2(top, Vector2(4, 11)), OFFER)
				draw_rect(Rect2(top + Vector2(0, 14), Vector2(4, 4)), OFFER)
	if office.assistant:
		var at: Vector2 = _on_screen(office.assistant.pos)
		if VIEW.grow(-6).has_point(at):
			_name(at, str(office.assistant.info["name"]), Color("7dffcf"))
	_draw_pointers()
	for alert in office.thieves.alerts():
		var at: Vector2 = _on_screen(alert["pos"]) + Vector2(-16, -44)
		if VIEW.has_point(at):
			_bar(at, 32.0 * clampf(alert["progress"], 0.0, 1.0), 0, Color("ff4d5a"))
	_draw_threats()


## A bar over a person or a machine; frame of markers/bar_fill: theft, copying, ready.
func _bar(at: Vector2, width: float, frame: int, color: Color) -> void:
	if not Art.blit(self, "markers/bar_back", at - Vector2.ONE):
		draw_rect(Rect2(at - Vector2.ONE, Vector2(34, 7)), OUTLINE)
	if not Art.patch(self, "markers/bar_fill", Rect2(at, Vector2(width, 5)), frame):
		draw_rect(Rect2(at, Vector2(width, 5)), color)


## An arrow over every place the player has to visit; for a place out of view it stands at
## the edge and points the way.
func _draw_pointers() -> void:
	var inner := VIEW.grow(-10)
	var pulse := 0.5 + 0.5 * sin(office.time * 7.0) if Effects.on("ui_animations") else 0.5
	var threats: Array = office.thieves.threats()
	for point in office.target_points():
		var at: Vector2 = _on_screen(point)
		if inner.has_point(at):
			var bounce := roundf(sin(office.time * 6.0) * 4.0)
			# a thief who is also a target keeps his "!" below the arrow
			var tip := at + Vector2(0, (-86 if threats.has(point) else -50) + bounce)
			if tip.y - 40.0 < VIEW.position.y:   # no room above: it points from below
				_arrow(at + Vector2(0, 30 - bounce), Vector2.UP, pulse)
			else:
				_arrow(tip, Vector2.DOWN, pulse)
		else:
			var room := VIEW.grow(-22)
			room.size.y -= 20.0   # the line about the action button is written along the bottom
			var edge := at.clamp(room.position, room.end)
			var way := (at - edge).normalized()
			var nudge := way * 3.0 * pulse
			draw_circle(edge - way * 4.0, 20.0 + 5.0 * pulse, Color(ARROW, 0.28 * (1.0 - pulse * 0.5)))
			_arrow(edge + way * 11.0 + nudge, way, pulse)


## A big blinking red "!" over a thief who is going for the hero's work.
func _draw_threats() -> void:
	var lit := not Effects.on("ui_animations") or fmod(office.time, 0.44) < 0.28
	for pos in office.thieves.threats():
		var at: Vector2 = _on_screen(pos)
		if not VIEW.grow(-4).has_point(at):
			continue
		# above the head and the bar of the theft, kept inside the view
		var top := Vector2(at.x, maxf(at.y - 82.0, VIEW.position.y + 5.0)).round()
		var picture: RefCounted = Art.sprite("markers/thief")
		if picture:   # frames: lit, dim
			if lit:
				draw_circle(top + Vector2(0, 16), 24.0, Color(THREAT, 0.25))
			picture.draw(self, top, 0 if lit else 1)
			continue
		var bar := PackedVector2Array([top + Vector2(-7, 0), top + Vector2(7, 0), top + Vector2(4, 20),
			top + Vector2(-4, 20)])
		var dot := Rect2(top + Vector2(-5, 24), Vector2(10, 9))
		var fill := THREAT if lit else Color("5c0f18")
		if lit:
			draw_circle(top + Vector2(0, 16), 24.0, Color(THREAT, 0.25))
		var ring := bar.duplicate()
		ring.append(bar[0])
		draw_polyline(ring, OUTLINE, 7.0)
		draw_rect(dot.grow(3.5), OUTLINE)
		draw_polyline(ring, Color.WHITE if lit else Color("c8a0a8"), 3.0)
		draw_rect(dot.grow(1.5), Color.WHITE if lit else Color("c8a0a8"))
		draw_colored_polygon(bar, fill)
		draw_rect(dot, fill)


func _on_screen(point: Vector2) -> Vector2:
	return office.to_screen(point) + _shift


## A rectangle of the floor as a rectangle of the screen.
func _screen_rect(rect: Rect2) -> Rect2:
	return Rect2(_on_screen(rect.position), rect.size * Layout.ZOOM)


## A name over a person, pushed back inside so that the edge of the floor view cannot cut it.
func _name(at: Vector2, text: String, color: Color) -> void:
	var half := Art.text_width(text) / 2.0 + 2.0
	var x := clampf(at.x, VIEW.position.x + half, VIEW.end.x - half)
	var y := maxf(at.y - 40.0, VIEW.position.y + 10.0)
	Art.draw_text(self, Vector2(roundf(x) - 70.0, y), text, 140, color)


## Every piece of furniture where a task can be continued right now glows.
func _draw_waiting() -> void:
	var wanted: Dictionary = {}
	for task in office.tasks.active:
		var step: Dictionary = office.tasks.step_of(task)
		if step.has("object") and not task.get("with_assistant", false) 				and office.tasks.copier_phase(task) != "wait":
			wanted[step["object"]] = true
	if office.chair_ready():
		wanted["red_chair"] = true
	var glow := 0.5 + 0.5 * sin(office.time * 5.0) if Effects.on("ui_animations") else 0.6
	var drawn: Array = []
	for object in wanted:
		for cell in office.map.cells_of(object):
			var rect := _group(cell)
			if drawn.has(rect):
				continue
			drawn.append(rect)
			var on_screen := _screen_rect(rect)
			if VIEW.intersects(on_screen):
				draw_rect(on_screen, Color(UI.ACCENT, 0.08 + 0.14 * glow))
				draw_rect(on_screen.grow(-0.5), Color(UI.ACCENT, 0.45 + 0.45 * glow), false, 1.0)


## The copier shows how far it is; a ringing phone is seen as well as heard.
func _draw_machines() -> void:
	for task in office.tasks.active:
		var step: Dictionary = office.tasks.step_of(task)
		var phase: String = office.tasks.copier_phase(task)
		if phase == "wait" or phase == "take":
			var done := 1.0 if phase == "take" else 1.0 - clampf(float(task["copier"]["wait"])
				/ float(Balance.COPIER_SECONDS[office.level]), 0.0, 1.0)
			for rect in _pieces("copier"):
				var at: Vector2 = (rect.position + Vector2(rect.size.x / 2.0 - 17.0, -9.0)).round()
				if not VIEW.encloses(Rect2(at, Vector2(34, 7))):
					continue
				_bar(at, roundf(32.0 * done), 1 if phase == "wait" else 2, UI.ACCENT if phase == "wait" else Color("7dff9a"))
		elif step.get("game", "") == "phone":
			var shake := roundf(sin(office.time * 40.0) * 2.0) if Effects.on("ui_animations") 				and int(office.time * 2.0) % 2 == 0 else 0.0
			for rect in _pieces("phone"):
				var at: Vector2 = (rect.position + Vector2(rect.size.x / 2.0 + shake, 6.0)).round()
				if not VIEW.grow(-16).has_point(at):
					continue
				for side in [-1.0, 1.0]:
					if Art.blit(self, "markers/ring", at + Vector2(-26.0 if side < 0.0 else 12.0, -7.0),
							0 if side < 0.0 else 1):
						continue
					for i in 3:
						var line := Rect2(at + Vector2(side * (14.0 + i * 5.0) - 1.0, -6.0 + i * 2.0),
							Vector2(3, 14 - i * 4))
						draw_rect(line.grow(1), OUTLINE)
						draw_rect(line, UI.ACCENT)


## Screen rectangles of every piece of furniture of one kind.
func _pieces(object: String) -> Array:
	var result: Array = []
	for cell in office.map.cells_of(object):
		var rect := _screen_rect(_group(cell))
		if not result.has(rect):
			result.append(rect)
	return result


## Corners round the one thing the action button would use.
func _draw_target() -> void:
	var target: Dictionary = office.nearest()
	if target.is_empty():
		return
	var color := Color.WHITE
	var rect := Rect2()
	match target["kind"]:
		"person", "thief":
			var person: RefCounted = target["person"]
			# seated people are drawn a little lower
			rect = Rect2(person.pos + Vector2(-13, -23 if person.walker else -20), Vector2(26, 33))
			if not office.tasks.task_for_person(person.info["id"]).is_empty():
				color = UI.ACCENT
			elif not office.tasks.offer_from(person.info["id"]).is_empty():
				color = OFFER
		"assistant":
			rect = Rect2(office.assistant.pos + Vector2(-13, -23), Vector2(26, 33))
		"object":
			var best := INF
			for cell in office.map.cells_of(target["object"]):
				var distance: float = office.player.pos.distance_to(office.map.center(cell))
				if distance < best:
					best = distance
					rect = _group(cell)
			if office.tasks.object_wanted(target["object"]):
				color = UI.ACCENT
	var grow := 1.0
	if Effects.on("ui_animations") and int(office.time * 3.0) % 2 == 0:
		grow = 2.0
	_corners(_screen_rect(rect).grow(grow), color)


## Rectangle (floor pixels) of the connected cells holding the same object as this one.
func _group(start: Vector2i) -> Rect2:
	if _groups.has(start):
		return _groups[start]
	var object: String = office.map.objects[start]
	var found: Array = [start]
	var low := start
	var high := start
	var next := 0
	while next < found.size():
		var cell: Vector2i = found[next]
		next += 1
		low = low.min(cell)
		high = high.max(cell)
		for way in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var other: Vector2i = cell + way
			if office.map.objects.get(other, "") == object and not found.has(other):
				found.append(other)
	var rect := Rect2(Vector2(low * 32), Vector2((high - low + Vector2i.ONE) * 32))
	for cell in found:
		_groups[cell] = rect
	return rect


func _corners(rect: Rect2, color: Color) -> void:
	var length := 7.0
	for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at: Vector2 = (rect.position + rect.size * corner).round()
		# frames: top left, top right, bottom left, bottom right
		if Art.blit(self, "markers/corners", at - Vector2.ONE - corner * length,
				int(corner.x + corner.y * 2.0), color):
			continue
		var way: Vector2 = Vector2.ONE - corner * 2.0
		var flat := Rect2(at, Vector2(length, 2) * way).abs()
		var tall := Rect2(at, Vector2(2, length) * way).abs()
		draw_rect(flat.grow(1), OUTLINE)
		draw_rect(tall.grow(1), OUTLINE)
		draw_rect(flat, color)
		draw_rect(tall, color)


## A thick pulsing arrow with a dark and a white rim, so that it reads on every floor.
func _arrow(tip: Vector2, way: Vector2, pulse: float) -> void:
	if way.is_zero_approx():
		return
	var picture: RefCounted = Art.sprite("markers/arrow")
	if picture:   # three steps of the pulse for each direction, clockwise from the right
		var directions: int = picture.frames / 3
		var turn := posmod(roundi(way.angle() / TAU * directions), directions)
		picture.draw(self, tip.round(), turn * 3 + clampi(roundi(pulse * 2.0), 0, 2))
		return
	var size := 0.92 + 0.22 * pulse
	var side := way.orthogonal()
	var shape := PackedVector2Array()
	for point: Vector2 in ARROW_SHAPE:
		shape.append(tip + (way * point.x + side * point.y) * size)
	var ring := shape.duplicate()
	ring.append(shape[0])
	for corner in shape:   # round the joints of the dark rim
		draw_circle(corner, 4.0, OUTLINE)
	draw_polyline(ring, OUTLINE, 8.0)
	draw_polyline(ring, Color.WHITE, 3.5)
	# the fill as two convex pieces: the outline as one polygon fails to triangulate at some
	# angles (its collinear points), and then the arrow is drawn empty
	var fill := ARROW.lerp(ARROW_HOT, pulse)
	draw_colored_polygon(PackedVector2Array([shape[0], shape[1], shape[6]]), fill)
	var back := way * 1.5 * size   # the shaft reaches a little into the head: no seam
	draw_colored_polygon(PackedVector2Array([shape[2] + back, shape[3], shape[4], shape[5] + back]), fill)
