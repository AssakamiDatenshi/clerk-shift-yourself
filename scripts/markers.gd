extends Node2D
## Names of key people, "!" over people with assignments, arrows to task targets, frames round
## the furniture a task is waiting at and round whatever the action button would use now.
## Drawn in the interface layer, above the colour filter and the lights.

const UI := preload("res://scripts/ui.gd")
const Layout := preload("res://scripts/layout.gd")
const VIEW := Layout.VIEW
const OFFER := Color("ff9f1c")
const OUTLINE := Color(0.05, 0.03, 0.08)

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
			draw_rect(Rect2(top - Vector2(4, 2), Vector2(12, 22)), Color.BLACK)
			draw_rect(Rect2(top, Vector2(4, 11)), OFFER)
			draw_rect(Rect2(top + Vector2(0, 14), Vector2(4, 4)), OFFER)
	if office.assistant:
		var at: Vector2 = _on_screen(office.assistant.pos)
		if VIEW.grow(-6).has_point(at):
			_name(at, str(office.assistant.info["name"]), Color("7dffcf"))
	var inner := VIEW.grow(-10)
	for point in office.target_points():
		var at: Vector2 = _on_screen(point)
		var bounce := sin(office.time * 6.0) * 3.0
		if inner.has_point(at):
			_arrow(at + Vector2(0, -52 + bounce), Vector2.DOWN)
		else:
			var edge := at.clamp(inner.position, inner.end)
			_arrow(edge, (at - edge).normalized())
	for alert in office.thieves.alerts():
		var at: Vector2 = _on_screen(alert["pos"]) + Vector2(-16, -44)
		if VIEW.has_point(at):
			draw_rect(Rect2(at - Vector2.ONE, Vector2(34, 7)), OUTLINE)
			draw_rect(Rect2(at, Vector2(32.0 * clampf(alert["progress"], 0.0, 1.0), 5)), Color("ff4d5a"))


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
				draw_rect(Rect2(at - Vector2.ONE, Vector2(34, 7)), OUTLINE)
				draw_rect(Rect2(at, Vector2(roundf(32.0 * done), 5)), UI.ACCENT if phase == "wait" else Color("7dff9a"))
		elif step.get("game", "") == "phone":
			var shake := roundf(sin(office.time * 40.0) * 2.0) if Effects.on("ui_animations") 				and int(office.time * 2.0) % 2 == 0 else 0.0
			for rect in _pieces("phone"):
				var at: Vector2 = (rect.position + Vector2(rect.size.x / 2.0 + shake, 6.0)).round()
				if not VIEW.grow(-16).has_point(at):
					continue
				for side in [-1.0, 1.0]:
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
		var way: Vector2 = Vector2.ONE - corner * 2.0
		var flat := Rect2(at, Vector2(length, 2) * way).abs()
		var tall := Rect2(at, Vector2(2, length) * way).abs()
		draw_rect(flat.grow(1), OUTLINE)
		draw_rect(tall.grow(1), OUTLINE)
		draw_rect(flat, color)
		draw_rect(tall, color)


func _arrow(tip: Vector2, way: Vector2) -> void:
	var side := way.orthogonal() * 6.0
	var back := tip - way * 10.0
	var shape := PackedVector2Array([tip + way * 2.0, back + side * 1.35, back - side * 1.35])
	draw_colored_polygon(shape, Color.BLACK)
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), UI.ACCENT)
