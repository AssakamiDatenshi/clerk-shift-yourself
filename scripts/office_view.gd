extends Node2D
## Everything visible on the floor: ground, decorations, furniture, people. The office holds
## the rules, this node only shows them.

const TileNode := preload("res://scripts/tile_node.gd")
const Layout := preload("res://scripts/layout.gd")
const TileArt := preload("res://scripts/tile_art.gd")
const ActorView := preload("res://scripts/actor_view.gd")
const Lighting := preload("res://scripts/lighting.gd")
const Papers := preload("res://scripts/papers.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Alive := preload("res://scripts/office_alive.gd")
const Daylight := preload("res://scripts/daylight.gd")
const DIRS := ["down", "left", "right", "up"]
const WAYS := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]  # same order as DIRS
const PICKUP_SECONDS := 0.45
const GRAB_SECONDS := 0.75    # how long taken papers are shown flying and above the head
# letters of a floor plan's decoration rows (data/floors/<floor>_decor.txt)
const DECOR := {
	"p": "pipe", "f": "fusebox", "g": "vent", "h": "cobweb", "x": "extinguisher", "o": "poster",
	"c": "chart", "t": "screen", "a": "painting", "l": "sconce", "k": "calendar", "b": "portrait", "e": "exit",
	"S": "stain", "D": "drain", "Q": "papers", "Y": "stripe", "U": "puddle", "L": "logo", "H": "helipad",
	"W": "skylight", "T": "hatch", "R": "rug", "C": "cables", "M": "mat", "A": "antenna", "K": "tower", "X": "crack",
	"m": "map", "n": "notes", "w": "wall_shelf", "j": "aircon", "r": "hooks", "s": "socket", "d": "certificates",
	"i": "whiteboard", "u": "menu", "y": "mirror", "z": "neon", "v": "duct",
	"E": "station_mark", "I": "hero_mat", "V": "hero_rug", "q": "nameplate",
	"G": "spill", "B": "litter", "J": "powerstrip", "N": "runner", "O": "arrow", "F": "grate",
	"1": "pendant", "2": "tube", "3": "chandelier", "4": "fan", "5": "garland",
}
const CEILING := ["1", "2", "3", "4", "5"]             # hang over people's heads
const CLUTTER := ["B", "G", "J", "C", "Q", "X", "S"]   # litter on the floor, a heavy detail
const CEILING_ALPHA := 0.92
const CEILING_NEAR := 40.0   # a fixture fades when the hero walks under it
# the walls of a room look according to what covers its floor (see tile_art.gd STYLE_*)
const WALL_STYLES := {"tiles": 1, "kitchen": 1, "concrete": 2, "herringbone": 3, "parquet": 3,
	"meeting_carpet": 4, "marble": 5}
const BIG_DECOR := ["R", "H", "L", "W", "I", "V"]  # painted first, small things lie on top of them
const SIDES := [[Vector2i.UP, TileArt.UP], [Vector2i.DOWN, TileArt.DOWN], [Vector2i.LEFT, TileArt.LEFT],
	[Vector2i.RIGHT, TileArt.RIGHT]]
const RUG_FROM_LEVEL := 3    # carpets get a golden border from the director's floor

var office: Node
var sorted := Node2D.new()      # furniture and people, drawn back to front
var hero := ActorView.new()
var actors: Dictionary = {}     # employee id -> ActorView
var assistant_actor: ActorView
var _held := 0                  # how many papers the hero held last frame
var _pickup := 0.0
var _grab := 0.0                # time left of the "papers taken" picture
var _grab_from := Vector2.ZERO  # where the sheets come from, relative to the hero
var _grab_walked := false       # the hero moved while taking them
var grab: Node2D
var cup: Node2D
var lighting := Lighting.new()
var daylight := Daylight.new()    # light from the windows ("daylight" effects)
var papers := Papers.new()
var bubbles: Node2D            # speech bubbles over chatting people
var ceiling := Node2D.new()    # lamps hanging above everything ("office_detail" effect)
var clutter := Node2D.new()    # litter and cables on the floor ("office_detail" effect)
var _cup := false              # the hero holds a cup rather than papers
var alive: Array = []          # small moving things on the furniture ("office_detail" effect)


func setup(owner_office: Node) -> void:
	office = owner_office
	var map = office.map
	var level: int = office.level
	var grounds: Dictionary = map.grounds
	var ground := Node2D.new()
	add_child(ground)
	var decals := Node2D.new()  # flat things lying on the floor
	add_child(decals)
	var trims := Node2D.new()   # thresholds where one floor covering meets another
	add_child(trims)
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			for side in [["trim_top", Vector2i.UP], ["trim_left", Vector2i.LEFT]]:
				var other: Vector2i = cell + side[1]
				if grounds.has(other) and grounds[other] != grounds[cell] \
						and not map.is_wall(cell) and not map.is_wall(other):
					_tile(trims, side[0], level, cell, 0)
			var covering: String = grounds[cell]
			if level >= RUG_FROM_LEVEL and covering in ["carpet", "meeting_carpet"] and not map.is_wall(cell):
				for side in [["rug_top", Vector2i.UP], ["rug_bottom", Vector2i.DOWN], ["rug_left", Vector2i.LEFT],
						["rug_right", Vector2i.RIGHT]]:
					if grounds.get(cell + side[1], covering) != covering:
						_tile(trims, side[0], level, cell, 0)
	decals.add_child(clutter)
	var sunlit := Node2D.new()  # patches of daylight on the floor, under the furniture
	add_child(sunlit)
	sorted.y_sort_enabled = true
	add_child(sorted)
	var desks := 0
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			_tile(ground, grounds[cell], level, cell, (x * 7 + y * 3) % 8)
			if map.objects.has(cell):
				var tile: String = map.objects[cell]
				var look: int = (x * 5 + y * 3) % 8
				var extra: int = _joined(map, cell, tile)
				# a wall shows its face only when there is room in front of it
				if tile == "side_window":  # the variant says on which side of the floor it is
					look = int(x > 0)
				elif map.is_wall(cell) and map.is_wall(cell + Vector2i.DOWN):
					tile = "wall_top"
				elif map.is_wall(cell):
					extra = WALL_STYLES.get(grounds.get(cell + Vector2i.DOWN, ""), 0)
				if tile == "desk":  # no two desks of a floor carry the same things
					look = (desks * 7 + level * 3) % 16
					desks += 1
				_tile(sorted, tile, level, cell, look + extra * 16)
				if Alive.wants(tile, level):
					var moving := Alive.new()
					moving.setup(tile, level, cell)
					sorted.add_child(moving)
					alive.append(moving)
	_decorate(map, level, decals)
	for employee in office.people:
		if not employee.walker:
			var seat: Vector2i = map.cell_of(employee.pos)
			_tile(sorted, "office_chair", level, seat, (seat.x * 3 + seat.y) % 15, 14)
		var actor := ActorView.new()
		sorted.add_child(actor)
		actors[employee.info["id"]] = actor
	sorted.add_child(hero)
	if office.assistant:
		assistant_actor = ActorView.new()
		sorted.add_child(assistant_actor)
	var air := Node2D.new()     # shafts of daylight above the people
	add_child(air)
	daylight.setup(map, level, sunlit, air)
	add_child(ceiling)
	Effects.changed.connect(_apply_effects)
	_apply_effects()
	for cell in map.cells_of("desk") + map.cells_of("printer") + map.cells_of("copier") \
			+ map.cells_of("paper_stack"):
		papers.sources.append(Vector2(cell * 32) + Vector2(16, 8))
	papers.level = level
	add_child(papers)
	cup = DrawNode.make(self, _draw_cup)
	grab = DrawNode.make(self, _draw_grab)
	bubbles = DrawNode.make(self, _draw_bubbles)
	add_child(lighting)
	lighting.setup(map, level)
	update(0.0)


func _tile(parent: Node, tile: String, level: int, cell: Vector2i, variant: int, sort_offset: int = 0) -> void:
	var node := TileNode.new()
	node.setup(tile, level, cell, variant, sort_offset)
	parent.add_child(node)


func _apply_effects() -> void:
	daylight.apply()
	ceiling.visible = Effects.on("office_detail")
	clutter.visible = Effects.on("office_detail")
	for piece in alive:
		piece.visible = Effects.on("office_detail")


## Which neighbours a piece joins: glass partitions, long tables and the edge of the roof.
func _joined(map: RefCounted, cell: Vector2i, tile: String) -> int:
	if not tile in ["glass", "meeting_table", "boss_desk", "roof_edge"]:
		return 0
	var mask := 0
	for side in SIDES:
		var other: Vector2i = cell + side[0]
		var object: String = map.objects.get(other, "")
		var joins := object == tile
		if tile == "glass":  # a partition also runs into a wall above or beside it
			joins = joins or (map.is_wall(other) and side[1] != TileArt.DOWN and other.y < map.height)
		elif tile == "roof_edge":  # here the mask says on which sides the roof lies
			joins = other.y < map.height and other.x >= 0 and other.x < map.width and other.y >= 0 \
				and object != "roof_edge" and not map.is_wall(other)
		if joins:
			mask |= side[1]
	return mask


## Wall items, floor decals and roof things from the decoration rows of the plan. Pure show:
## nothing here blocks the way.
func _decorate(map: RefCounted, level: int, decals: Node) -> void:
	var lines: Array = map.decor
	for big in [true, false]:
		for y in mini(map.height, lines.size()):
			for x in mini(map.width, lines[y].length()):
				var symbol: String = lines[y][x]
				if not DECOR.has(symbol) or BIG_DECOR.has(symbol) != big:
					continue
				var cell := Vector2i(x, y)
				var tile: String = "decor_" + DECOR[symbol]
				var variant := (x * 3 + y * 5) % 8
				if CEILING.has(symbol):
					_tile(ceiling, tile, level, cell, variant)
				elif map.is_wall(cell) or map.objects.get(cell, "") == "roof_edge":
					# on a wall or on the roof edge: drawn right after the piece under it
					_tile(sorted, tile, level, cell, variant, -1)
				else:
					_tile(clutter if CLUTTER.has(symbol) else decals, tile, level, cell, variant)


## What the hero holds right now: the number of tasks that put papers (or a cup) in his hands.
func _papers() -> int:
	var count := 0
	_cup = false
	for task in office.tasks.active:
		if task.get("carry", false) and not task.get("with_assistant", false):
			if task["type"] == "coffee":
				_cup = true
			else:
				count += 1
	return count


## Where freshly taken papers come from: the colleague next to the hero, otherwise
## whatever the hero is facing.
func _source() -> Vector2:
	var player = office.player
	var best: Vector2 = WAYS[player.dir] * 28.0
	var closest := Balance.INTERACT_RADIUS + 16.0
	for employee in office.people:
		var distance: float = player.pos.distance_to(employee.pos)
		if distance < closest:
			closest = distance
			best = employee.pos - player.pos
	return best + Vector2(0, -8)


func update(delta: float) -> void:
	scale = Vector2.ONE * Layout.ZOOM
	position = office.to_screen(Vector2.ZERO).round()
	lighting.update(office.time, office.day_part())
	daylight.update(office.day_part(), office.time)
	papers.update(delta)
	bubbles.queue_redraw()
	var player = office.player
	var papers := _papers()
	var moving: bool = player.anim > 0.0
	if papers > _held:
		_pickup = PICKUP_SECONDS
		_grab = GRAB_SECONDS
		_grab_from = _source()
		_grab_walked = false
	_held = papers
	_pickup = maxf(0.0, _pickup - delta)
	_grab = maxf(0.0, _grab - delta)
	_grab_walked = _grab_walked or moving
	grab.queue_redraw()
	cup.queue_redraw()
	var way: String = DIRS[player.dir]
	var anim: String = ("walk_" if moving else "idle_") + way
	var playing := true
	if office.working():
		anim = "desk"
	elif _pickup > 0.0 and not moving:
		anim = "pickup"
	elif papers > 0:
		anim = "carry_" + way
		playing = moving
	hero.pose(Art.hero_look(), anim, player.pos + Vector2(0, 8), playing)
	_fade_ceiling(player.pos)
	if Effects.on("office_detail"):
		for piece in alive:
			piece.update(office.time)
	for employee in office.people:
		var actor: Node2D = actors[employee.info["id"]]
		if employee.walker:
			var walking: bool = not employee.path.is_empty()
			var standing: String = ("walk_" if walking else "idle_") + DIRS[employee.dir]
			actor.pose(employee.look, employee.activity if employee.activity in ["drink", "talk"] else standing,
				employee.pos + Vector2(0, 8))
			actor.shadow.visible = true
		else:
			# seated: lower than standing, hidden behind the desk below the shoulders
			var below: Vector2i = office.map.cell_of(employee.pos) + Vector2i.DOWN
			var typing: bool = office.map.objects.get(below, "") in ["desk", "reception"]
			var doing: String = "desk" if typing else "idle_down"
			if employee.activity in ["drink", "talk"]:
				doing = employee.activity
			elif employee.activity == "rest":
				doing = "idle_down"
			actor.pose(employee.look, doing, employee.pos + Vector2(0, 12))
			actor.shadow.visible = false
	if assistant_actor:
		var assistant = office.assistant
		var walking: bool = not assistant.path.is_empty()
		var direction: String = DIRS[assistant.dir]
		var assistant_anim: String = ("carry_" if assistant.is_busy() else "walk_" if walking else "idle_") + direction
		assistant_actor.pose(assistant.look, assistant_anim, assistant.pos + Vector2(0, 8),
			walking or not assistant.is_busy())


## Lamps over the hero's head become see-through, so they never hide where he is.
func _fade_ceiling(hero_at: Vector2) -> void:
	if not ceiling.visible:
		return
	for lamp in ceiling.get_children():
		# a lamp is drawn about a cell above the middle of its own cell
		var drawn: Vector2 = lamp.position + Vector2(16, -50)
		var near := absf(drawn.x - hero_at.x) < CEILING_NEAR and absf(drawn.y - hero_at.y) < CEILING_NEAR
		# nor may a lamp hide the face of somebody sitting under it
		for employee in office.people:
			if not employee.walker and absf(drawn.x - employee.pos.x) < 24.0 and absf(drawn.y - employee.pos.y) < 24.0:
				near = true
		lamp.modulate.a = 0.3 if near else CEILING_ALPHA


## A cup of coffee in the hero's hand.
func _draw_cup(ci: CanvasItem) -> void:
	if not _cup:
		return
	var player = office.player
	var side: float = [5.0, -11.0, 6.0, 5.0][player.dir]
	var at: Vector2 = (player.pos + Vector2(side, -3)).round()
	var level: int = office.level
	var left: bool = player.dir == Art.DIR_LEFT
	if not Art.blit(ci, "fx/cup_%d" % (level + 1), at, 1 if left else 0):
		var handle := -3.0 if left else 7.0
		ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(8, 9)), Color(0.07, 0.05, 0.1))
		ci.draw_rect(Rect2(at + Vector2(handle - 1.0, 1), Vector2(4, 5)), Color(0.07, 0.05, 0.1))
		ci.draw_rect(Rect2(at + Vector2(handle, 2), Vector2(2, 3)), Art.color(level, "paper"))
		ci.draw_rect(Rect2(at, Vector2(6, 7)), Art.color(level, "paper"))
		ci.draw_rect(Rect2(at + Vector2(0, 2), Vector2(6, 2)), Art.color(level, "mug"))
		ci.draw_rect(Rect2(at + Vector2(1, 0), Vector2(4, 1)), Color("5a3418"))
	for i in 2:
		var rise := fmod(office.time * 8.0 + i * 3.0, 6.0)
		var puff := at + Vector2(1 + i * 3, roundf(-3.0 - rise))
		var thin := Color(1, 1, 1, 0.7 - rise * 0.1)
		if not Art.blit(ci, "fx/steam_cup", puff, 0, thin):
			ci.draw_rect(Rect2(puff, Vector2(1, 2)), thin)


## Taking papers can be seen while walking too: sheets fly into the hero's hands and a paper
## sign shows over the head. Only a picture, the hero is never held back.
func _draw_grab(ci: CanvasItem) -> void:
	if _grab <= 0.0:
		return
	var level: int = office.level
	var feet: Vector2 = office.player.pos + Vector2(0, 8)
	var done := 1.0 - _grab / GRAB_SECONDS
	var animated := Effects.on("ui_animations")
	if animated and _grab_walked:
		var hands := feet + Vector2(0, -9)
		for i in 2:
			var part := done / 0.5 - i * 0.35
			if part <= 0.0 or part >= 1.0:
				continue
			var at: Vector2 = (office.player.pos + _grab_from).lerp(hands, part * part)
			at.y -= sin(part * PI) * 18.0
			_sheet(ci, at.round() - Vector2(5, 6), level, 1.0)
	var alpha := clampf((1.0 - done) * 3.0, 0.0, 1.0) if animated else 1.0
	var rise := roundf(minf(done * 2.0, 1.0) * 7.0) if animated else 4.0
	var top := (feet + Vector2(-5, -37 - rise)).round()
	_sheet(ci, top + Vector2(-2, 2), level, alpha)
	_sheet(ci, top, level, alpha)
	var plus := Color(Art.color(level, "window_warm"), alpha)
	if not Art.blit(ci, "fx/plus_%d" % (level + 1), top + Vector2(10, -1), 0, Color(1, 1, 1, alpha)):
		ci.draw_rect(Rect2(top + Vector2(10, -1), Vector2(7, 7)), Color(0.07, 0.05, 0.1, alpha))
		ci.draw_rect(Rect2(top + Vector2(11, 2), Vector2(5, 1)), plus)
		ci.draw_rect(Rect2(top + Vector2(13, 0), Vector2(1, 5)), plus)
	if Effects.on("particles") and done > 0.35 and done < 0.7:  # a flash as they land
		var reach := roundf(8.0 + (done - 0.35) * 40.0)
		for way in [Vector2(-1, 0), Vector2(1, 0), Vector2(-0.7, -0.7), Vector2(0.7, -0.7)]:
			var from: Vector2 = (feet + Vector2(0, -11) + way * reach).round()
			if not Art.blit(ci, "fx/spark", from - Vector2(1, 1), 0, plus):
				ci.draw_rect(Rect2(from - Vector2(1, 1), Vector2(3, 3)), plus)


func _sheet(ci: CanvasItem, at: Vector2, level: int, alpha: float) -> void:
	if Art.blit(ci, "fx/grab_sheet_%d" % (level + 1), at, 0, Color(1, 1, 1, alpha)):
		return
	ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(12, 14)), Color(0.07, 0.05, 0.1, alpha))
	ci.draw_rect(Rect2(at, Vector2(10, 12)), Color(Art.color(level, "paper"), alpha))
	for row in 3:
		ci.draw_rect(Rect2(at + Vector2(2, 2 + row * 3), Vector2(6 - row, 1)),
			Color(Art.color(level, "paper_ink"), alpha))


func _draw_bubbles(ci: CanvasItem) -> void:
	for employee in office.people:
		if employee.activity != "talk":
			continue
		var at: Vector2 = (employee.pos + Vector2(8, -30)).round()
		if Art.blit(ci, "fx/bubble", at, int(office.time * 6.0) % 3):
			continue
		ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(18, 11)), Color("17121f"))
		ci.draw_rect(Rect2(at, Vector2(16, 9)), Color("fdfbf2"))
		ci.draw_rect(Rect2(at + Vector2(2, 9), Vector2(3, 3)), Color("17121f"))
		ci.draw_rect(Rect2(at + Vector2(3, 9), Vector2(1, 2)), Color("fdfbf2"))
		for i in 3:
			var up := 1.0 if int(office.time * 6.0) % 3 == i else 0.0
			ci.draw_rect(Rect2(at + Vector2(3 + i * 4, 4 - up), Vector2(2, 2)), Color("4a3a66"))
