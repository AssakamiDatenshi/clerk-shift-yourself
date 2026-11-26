extends RefCounted
## Daylight from the windows: bright patches on the floor that follow the time of day (cool in
## the morning and from the left, short and white at noon, long, warm and from the right in the
## evening). On "daylight" they are drawn as flat patches; "daylight_shafts" adds soft edges,
## the cross of the window frame, faint shafts of light and dust drifting in them. Pure show:
## everything only adds light, nothing is hidden.
##
## floor_layer lies on the floor under the furniture, air_layer above the people.

const DrawNode := preload("res://scripts/draw_node.gd")
const CELL := 32.0
const TIME_STEPS := 90         # the patches are redrawn this many times during the day
const AIR_RATE := 12.0         # redraws of the shafts a second
const MORNING := Color(0.62, 0.79, 1.0)
const NOON := Color(1.0, 0.96, 0.86)
const EVENING := Color(1.0, 0.55, 0.22)
const STRENGTH := [0.7, 1.0, 1.0, 0.85, 0.8]    # how bright it gets, per floor
const PATCH_ALPHA := 0.23
const FLAT_ALPHA := 0.16
const SHAFT_ALPHA := 0.09
const MOTES := 4

var floor_layer: Node2D
var air_layer: Node2D
var map: RefCounted
var level := 0
var day := 0.0
var time := 0.0
var _upper: Array = []    # windows in an upper wall: {"x": left of the glass, "y": where the floor starts}
var _sides: Array = []    # windows in a side wall: {"cell": Vector2i, "way": 1 or -1}
var _step := -1
var _air_step := -1


func setup(owner_map: RefCounted, at_level: int, under: Node, over: Node) -> void:
	map = owner_map
	level = at_level
	for cell in map.objects:
		var object: String = map.objects[cell]
		var below: Vector2i = cell + Vector2i.DOWN
		if object == "window" and not map.is_wall(below):
			_upper.append({"x": cell.x * CELL + 7.0, "y": (cell.y + 1) * CELL})
		elif object == "side_window":
			_sides.append({"cell": cell, "way": 1 if cell.x == 0 else -1})
		# under the open terrace the glass wall itself lets the light in
		elif level == 4 and object == "glass" and cell.y == 4 and not map.is_wall(below):
			_upper.append({"x": cell.x * CELL + 7.0, "y": (cell.y + 1) * CELL})
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	floor_layer = DrawNode.make(under, _draw_floor)
	floor_layer.material = add
	air_layer = DrawNode.make(over, _draw_air)
	air_layer.material = add
	apply()


## Follows the quality settings.
func apply() -> void:
	floor_layer.visible = Effects.on("daylight")
	air_layer.visible = Effects.on("daylight") and Effects.on("daylight_shafts")
	floor_layer.queue_redraw()
	air_layer.queue_redraw()


func update(day_part: float, now: float) -> void:
	day = day_part
	time = now
	var step := int(day * TIME_STEPS)
	if step != _step:
		_step = step
		floor_layer.queue_redraw()
	var air := int(time * AIR_RATE)
	if air != _air_step:
		_air_step = air
		if air_layer.visible:
			air_layer.queue_redraw()


## The colour of the sun at a part of the day (0 morning .. 1 evening).
static func colour(part: float) -> Color:
	if part < 0.5:
		return MORNING.lerp(NOON, smoothstep(0.15, 0.45, part))
	return NOON.lerp(EVENING, smoothstep(0.58, 0.88, part))


## Sideways drift of the light for every pixel it falls: to the right in the morning.
func _slant() -> float:
	return lerpf(0.65, -0.65, smoothstep(0.05, 0.95, day))


## How far into the room the light reaches: a low sun reaches further.
func _reach() -> float:
	return lerpf(46.0, 92.0, clampf(absf(day - 0.5) * 2.2, 0.0, 1.0))


func _lit(x: float, y: float) -> bool:
	var cell := Vector2i(floori(x / CELL), floori(y / CELL))
	return cell.x >= 0 and cell.y >= 0 and cell.x < map.width and cell.y < map.height and not map.is_wall(cell)


## One thin strip of a patch, cut where it would run onto a wall. flat: horizontal strips go
## sideways from x0 to x1, upright ones from y0 to y1.
func _strip(ci: CanvasItem, rect: Rect2, color: Color, upright: bool) -> void:
	var from := rect.position.y if upright else rect.position.x
	var to := rect.end.y if upright else rect.end.x
	while from < to - 0.01:
		var edge := minf(to, (floorf(from / CELL) + 1.0) * CELL)
		var piece := Rect2(rect.position.x, from, rect.size.x, edge - from) if upright \
			else Rect2(from, rect.position.y, edge - from, rect.size.y)
		if _lit(piece.get_center().x, piece.get_center().y):
			ci.draw_rect(piece, color)
		from = edge


func _draw_floor(ci: CanvasItem) -> void:
	var soft := Effects.on("daylight_shafts")
	var sun := colour(day)
	var strong: float = STRENGTH[level] * (PATCH_ALPHA if soft else FLAT_ALPHA)
	var slant := _slant()
	var reach := _reach()
	var step := 4.0 if soft else 8.0
	if level == 4:  # the terrace is out in the open
		ci.draw_rect(Rect2(CELL, CELL, (map.width - 2) * CELL, 3.0 * CELL), Color(sun, strong * 0.35))
	for window in _upper:
		var wide := 18.0
		var depth := 2.0
		while depth < reach:
			var part := depth / reach
			var alpha := strong * (1.0 - part * part * 0.85)
			var y: float = window["y"] + depth
			var x: float = roundf(window["x"] + slant * depth - depth * 0.05)
			var width := roundf(wide + depth * 0.1)
			if not _lit(x + width / 2.0, y + step / 2.0):
				break
			if not soft:
				_strip(ci, Rect2(x, y, width, step), Color(sun, alpha), false)
			elif absf(part - 0.45) > 0.05:  # the bar of the frame leaves a darker line
				var half := roundf(width / 2.0)
				_strip(ci, Rect2(x - 3.0, y, 3.0, step), Color(sun, alpha * 0.4), false)
				_strip(ci, Rect2(x, y, half - 1.0, step), Color(sun, alpha), false)
				_strip(ci, Rect2(x + half + 1.0, y, width - half - 1.0, step), Color(sun, alpha), false)
				_strip(ci, Rect2(x + width, y, 3.0, step), Color(sun, alpha * 0.4), false)
			else:
				_strip(ci, Rect2(x, y, width, step), Color(sun, alpha * 0.35), false)
			depth += step
	for window in _sides:
		var cell: Vector2i = window["cell"]
		var way: int = window["way"]
		# the morning sun stands on the left, the evening one on the right
		var facing := lerpf(1.0, 0.45, day) if way > 0 else lerpf(0.45, 1.0, day)
		var length := reach * 0.9 * (0.6 + 0.4 * facing)
		var depth := 0.0
		while depth < length:
			var part := depth / length
			var alpha := strong * facing * (1.0 - part * part * 0.85)
			var x := (cell.x + 1) * CELL + depth if way > 0 else cell.x * CELL - depth - step
			var y := roundf(cell.y * CELL + 5.0 + depth * 0.35)
			var height := roundf(22.0 + depth * 0.1)
			if not _lit(x + step / 2.0, y + height / 2.0):
				break
			_strip(ci, Rect2(x, y, step, height), Color(sun, alpha), true)
			if soft:
				_strip(ci, Rect2(x, y - 3.0, step, 3.0), Color(sun, alpha * 0.4), true)
				_strip(ci, Rect2(x, y + height, step, 3.0), Color(sun, alpha * 0.4), true)
			depth += step


## Shafts from the glass down to the patches, with dust in them.
func _draw_air(ci: CanvasItem) -> void:
	var sun := colour(day)
	var strong: float = STRENGTH[level] * SHAFT_ALPHA
	var slant := _slant()
	var reach := _reach() * 0.85
	var index := 0
	for window in _upper:
		index += 1
		var left: float = window["x"]
		var ground: float = window["y"]
		var depth := 0.0
		while depth < reach and _lit(left + 9.0 + slant * (depth + 8.0), ground + depth + 8.0):
			depth += 8.0
		if depth <= 0.0:
			continue
		var top := ground - 20.0
		var end := Vector2(slant * depth, ground + depth)
		var shape := PackedVector2Array([Vector2(left, top), Vector2(left + 18.0, top),
			Vector2(left + 21.0 + end.x, end.y), Vector2(left - 3.0 + end.x, end.y)])
		var bright := Color(sun, strong)
		var gone := Color(sun, 0.0)
		ci.draw_polygon(shape, PackedColorArray([bright, bright, gone, gone]))
		if not Effects.on("particles"):
			continue
		for i in MOTES:
			var part := fposmod(time * (0.035 + 0.01 * i) + index * 0.37 + i * 0.29, 1.0)
			var across := 9.0 + sin(time * 0.7 + index * 2.0 + i * 1.7) * 7.0
			var at := Vector2(left + across + slant * depth * part, top + (ground + depth - top) * part)
			ci.draw_rect(Rect2(at.round(), Vector2.ONE), Color(sun, 0.55 * sin(part * PI)))
