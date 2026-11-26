extends Node2D
## Everything visible on the floor: ground, furniture, people. The office holds the rules,
## this node only shows them.

const TileNode := preload("res://scripts/tile_node.gd")
const ActorView := preload("res://scripts/actor_view.gd")
const Lighting := preload("res://scripts/lighting.gd")
const Papers := preload("res://scripts/papers.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const DIRS := ["down", "left", "right", "up"]
const PICKUP_SECONDS := 0.45

var office: Node
var sorted := Node2D.new()      # furniture and people, drawn back to front
var hero := ActorView.new()
var actors: Dictionary = {}     # employee id -> ActorView
var assistant_actor: ActorView
var _held := 0                  # how many papers the hero held last frame
var _pickup := 0.0
var lighting := Lighting.new()
var papers := Papers.new()
var bubbles: Node2D            # speech bubbles over chatting people


func setup(owner_office: Node) -> void:
	office = owner_office
	var map = office.map
	var level: int = office.level
	var ground := Node2D.new()
	add_child(ground)
	var trims := Node2D.new()   # thresholds where one floor covering meets another
	add_child(trims)
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			for side in [["trim_top", Vector2i.UP], ["trim_left", Vector2i.LEFT]]:
				var other: Vector2i = cell + side[1]
				if map.grounds.has(other) and map.grounds[other] != map.grounds[cell] \
						and not map.is_wall(cell) and not map.is_wall(other):
					var trim := TileNode.new()
					trim.setup(side[0], level, cell, 0)
					trims.add_child(trim)
	sorted.y_sort_enabled = true
	add_child(sorted)
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			var floor_tile := TileNode.new()
			floor_tile.setup(map.grounds[cell], level, cell, (x * 7 + y * 3) % 8)
			ground.add_child(floor_tile)
			if map.objects.has(cell):
				var tile: String = map.objects[cell]
				# a wall shows its face only when there is room in front of it
				if map.is_wall(cell) and map.is_wall(cell + Vector2i.DOWN):
					tile = "wall_top"
				var object := TileNode.new()
				object.setup(tile, level, cell, (x * 5 + y * 3) % 8)
				sorted.add_child(object)
	for employee in office.people:
		if not employee.walker:
			var chair := TileNode.new()
			chair.setup("office_chair", level, map.cell_of(employee.pos), 0, 14)
			sorted.add_child(chair)
		var actor := ActorView.new()
		sorted.add_child(actor)
		actors[employee.info["id"]] = actor
	sorted.add_child(hero)
	if office.assistant:
		assistant_actor = ActorView.new()
		sorted.add_child(assistant_actor)
	for cell in map.cells_of("desk") + map.cells_of("printer") + map.cells_of("paper_stack"):
		papers.sources.append(Vector2(cell * 32) + Vector2(16, 8))
	add_child(papers)
	bubbles = DrawNode.make(self, _draw_bubbles)
	add_child(lighting)
	lighting.setup(map, level)
	update(0.0)


## Papers in the hero's hands: deliveries, signature sheets and folders being sorted.
func _papers() -> int:
	var count := 0
	for task in office.tasks.active:
		if task.get("with_assistant", false):
			continue
		if task["type"] in ["deliver", "sign"] or (task["type"] == "sort" and task["step"] > 0):
			count += 1
	return count


func update(delta: float) -> void:
	position = (office.VIEW.position - office.camera).round()
	lighting.update(office.time)
	papers.update(delta)
	bubbles.queue_redraw()
	var player = office.player
	var papers := _papers()
	if papers > _held:
		_pickup = PICKUP_SECONDS
	_held = papers
	_pickup = maxf(0.0, _pickup - delta)
	var moving: bool = player.anim > 0.0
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
			var typing: bool = office.map.objects.get(below, "") == "desk"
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


func _draw_bubbles(ci: CanvasItem) -> void:
	for employee in office.people:
		if employee.activity != "talk":
			continue
		var at: Vector2 = (employee.pos + Vector2(8, -30)).round()
		ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(18, 11)), Color("17121f"))
		ci.draw_rect(Rect2(at, Vector2(16, 9)), Color("fdfbf2"))
		ci.draw_rect(Rect2(at + Vector2(2, 9), Vector2(3, 3)), Color("17121f"))
		ci.draw_rect(Rect2(at + Vector2(3, 9), Vector2(1, 2)), Color("fdfbf2"))
		for i in 3:
			var up := 1.0 if int(office.time * 6.0) % 3 == i else 0.0
			ci.draw_rect(Rect2(at + Vector2(3 + i * 4, 4 - up), Vector2(2, 2)), Color("4a3a66"))
