extends RefCounted
## The queue at the canteen counter. When the lunch window opens the colleagues leave their
## places, hurry to the canteen, stand in one line, are served one after another and walk
## back. The hero joins the same line with the action key; whoever stands in it when the
## window closes is still served. Nobody in the line is solid. The line is found from the
## canteen cells of the floor, so any layout works. Thieves are left to thieves.gd.
## office.gd calls the functions below and does not move the employees controlled here.

const Canteen := preload("res://scripts/canteen.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const Layout := preload("res://scripts/layout.gd")
const LunchWindow := preload("res://scripts/lunch_window.gd")
const Player := preload("res://scripts/player.gd")

const WAIT := "wait"     # the canteen is open, he has not left his place yet
const GOING := "going"   # on the way to the end of the line
const QUEUED := "queued"
const BACK := "back"     # served (or too late): on the way to his place
const ORDER := "order"   # the hero: the meals are offered
const GAME := "game"     # the hero: catching the dishes

const SPACING := 22.0    # floor pixels between two people standing in the line
const ARRIVED := 2.0
const SEARCH_STEPS := 400  # how hard a long line is looked for in a narrow floor

var office: Node
var line := PackedVector2Array()  # middles of the cells of the line, the counter end first
var counter := Vector2.ZERO
var spacing := SPACING
var members: Array = []   # colleagues who have to do with today's lunch
var order: Array = []     # everybody standing in the line, the head first
var hero: Dictionary = {} # his entry in the line, empty while he is not in it
var called := false       # today's rush has begun
var closed := false       # and the window has shut: nobody joins any more
var serve := 0.0          # seconds the colleague at the head has been served
var _hero_path := PackedVector2Array()
var _menu: Control
var _meal: Dictionary = {}
var _overlay: Node2D


func setup(owner_office: Node) -> void:
	office = owner_office
	if not office.lunch.applies():
		return
	var heads: int = office.people.size() + 1
	var found := find_line(office.map, ceili(heads * SPACING / FloorMap.CELL) + 1)
	if found.is_empty():
		return
	for cell in found["cells"]:
		line.append(office.map.center(cell))
	counter = office.map.center(found["counter"])
	# a short line closes up
	spacing = minf(SPACING, maxf(6.0, (line.size() - 1) * float(FloorMap.CELL) / heads))
	_overlay = DrawNode.make(office.ui, _draw)
	office.ui.move_child(_overlay, 1)  # above the markers, below the panels


# ---------------------------------------------------------------- the place of the line

## {"counter": cell, "cells": [head, ...]} derived from the canteen cells: a chain of free
## cells that starts beside the counter, can be reached from the entrance and runs as
## straight as the room allows. Empty if the counter cannot be reached.
static func find_line(map: FloorMap, need: int) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -INF
	for at in map.cells_of("cafeteria"):
		for head in map.free_neighbours(at):
			if head != map.spawn and map.astar.get_point_path(map.spawn, head).is_empty():
				continue
			var cells := _longest(map, head, at, need)
			# long first, then straight, then in front of the counter rather than beside it
			var score := cells.size() * 100.0 - _turns(cells) * 10.0 \
				- (0.0 if head - at == Vector2i.DOWN else 40.0)
			if score > best_score:
				best_score = score
				best = {"counter": at, "cells": cells}
	return best


static func _longest(map: FloorMap, head: Vector2i, at: Vector2i, need: int) -> Array:
	var best: Array = []
	# first without touching itself; a cramped floor may fold the line
	for strict in [true, false]:
		var found: Array = [head]
		_grow(map, [head], found, head - at, at, need, strict, [SEARCH_STEPS])
		if found.size() > best.size():
			best = found
		if best.size() >= need:
			break
	return best


static func _grow(map: FloorMap, chain: Array, best: Array, way: Vector2i, at: Vector2i, need: int,
		strict: bool, budget: Array) -> bool:
	if chain.size() > best.size():
		best.assign(chain)
	budget[0] -= 1
	if chain.size() >= need or budget[0] <= 0:
		return true
	var last: Vector2i = chain[-1]
	var heading: Vector2i = way if chain.size() == 1 else last - (chain[-2] as Vector2i)
	var steps: Array = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
	# straight on first, otherwise away from the counter
	var liking := func(step: Vector2i) -> float:
		return (100.0 if step == heading else 0.0) + Vector2(last + step - at).length()
	steps.sort_custom(func(a, b): return liking.call(a) > liking.call(b))
	for step in steps:
		var next: Vector2i = last + step
		if map.is_solid(next) or chain.has(next) or _private(map, next) or (strict and _folds(chain, next)):
			continue
		chain.append(next)
		var done := _grow(map, chain, best, way, at, need, strict, budget)
		chain.pop_back()
		if done:
			return true
	return false


## Nobody queues inside the hero's own office.
static func _private(map: FloorMap, cell: Vector2i) -> bool:
	var room: Variant = map.get("office")
	return room is Rect2i and (room as Rect2i).has_point(cell)


static func _folds(chain: Array, next: Vector2i) -> bool:
	for i in chain.size() - 1:
		var offset: Vector2i = next - (chain[i] as Vector2i)
		if absi(offset.x) + absi(offset.y) == 1:
			return true
	return false


static func _turns(cells: Array) -> int:
	var turns := 0
	for i in range(2, cells.size()):
		if cells[i] - cells[i - 1] != cells[i - 1] - cells[i - 2]:
			turns += 1
	return turns


## The point of the line so many floor pixels behind its head.
func point_at(distance: float) -> Vector2:
	var left := maxf(distance, 0.0)
	for i in range(1, line.size()):
		var length := line[i - 1].distance_to(line[i])
		if left <= length:
			return line[i - 1].move_toward(line[i], left)
		left -= length
	return line[-1]


## How far from the head the n-th person of the line should stand now: never closer than one
## place to whoever is before him, also while that one is still on his way.
func _place(n: int) -> float:
	return n * spacing if n == 0 else maxf(n * spacing, order[n - 1]["s"] + spacing)


## The distance and the point where a newcomer would stand.
func tail_distance() -> float:
	return _place(order.size())


func tail_point() -> Vector2:
	return point_at(tail_distance())


# ---------------------------------------------------------------- the day

## Is this employee moved by the queue instead of by the usual office routine?
func controls(employee: RefCounted) -> bool:
	return members.any(func(member): return member["who"] == employee and member["state"] != WAIT)


## Called while the working day runs and no dialog window is open.
func update(delta: float) -> void:
	if line.is_empty():
		return
	var now: int = office.clock()
	if not called and office.lunch.is_open(now):
		_call_everybody()
	if called and not closed and now >= Balance.LUNCH_END:
		_close()
	for member in members.duplicate():
		_move(member, delta)
	_serve(delta)
	if not hero.is_empty():
		_move_hero(delta)
	_overlay.queue_redraw()


func _call_everybody() -> void:
	called = true
	for employee in office.people:
		if not office.thieves.controls(employee):
			members.append({"who": employee, "state": WAIT, "delay": randf() * Balance.LUNCH_RUSH_DELAY,
				"s": 0.0, "home": employee.pos, "seated": false})


## Closing time: those in the line stay and are served, the others turn back.
func _close() -> void:
	closed = true
	for member in members.duplicate():
		if member["state"] == WAIT:
			members.erase(member)
		elif member["state"] == GOING:
			_send_home(member)


func _move(member: Dictionary, delta: float) -> void:
	var who: RefCounted = member["who"]
	match member["state"]:
		WAIT:
			member["delay"] -= delta
			if member["delay"] <= 0.0:
				member["state"] = GOING
				member["home"] = who.pos
				member["seated"] = not who.walker
				who.walker = true  # he gets up; his seat stays taken
				who.activity = ""
				who.to_coffee = false
				who.path = PackedVector2Array()
		GOING:
			var tail := tail_point()
			if who.pos.distance_to(tail) <= ARRIVED:
				member["state"] = QUEUED
				member["s"] = tail_distance()
				who.path = PackedVector2Array()
				order.append(member)
			elif _stays_for_hero(who):
				who.anim = 0.0
			else:
				who.anim += delta
				if who.path.is_empty() or who.path[-1].distance_to(tail) > ARRIVED:
					who.path = who.route(office.map, tail)
				who.step_along(delta, Balance.LUNCH_RUSH_SPEED)
		QUEUED:
			var target := _place(order.find(member))
			if member["s"] > target + 0.1:
				member["s"] = move_toward(member["s"], target, Balance.LUNCH_RUSH_SPEED * delta)
				var next := point_at(member["s"])
				who.face(next)
				who.pos = next
				who.path = PackedVector2Array([point_at(target)])
				who.anim += delta
			else:
				who.path = PackedVector2Array()
				who.anim = 0.0
				who.face(point_at(member["s"] - spacing) if member["s"] > 0.5 else counter)
		BACK:
			if who.path.is_empty():
				who.pos = member["home"]
				who.anim = 0.0
				who.wait = randf() * 2.0
				if member["seated"]:
					who.walker = false
					who.dir = Art.DIR_DOWN
				members.erase(member)
			elif _stays_for_hero(who):
				who.anim = 0.0
			else:
				who.anim += delta
				who.step_along(delta, Balance.LUNCH_RUSH_SPEED)


## Somebody with business for the hero waits beside him, unless the hero is queueing.
func _stays_for_hero(who: RefCounted) -> bool:
	if not hero.is_empty() or who.pos.distance_to(office.player.pos) >= 30.0:
		return false
	var id: String = who.info["id"]
	return not office.tasks.task_for_person(id).is_empty() or not office.tasks.offer_from(id).is_empty()


func _send_home(member: Dictionary) -> void:
	var who: RefCounted = member["who"]
	member["state"] = BACK
	who.activity = ""
	who.path = who.route(office.map, member["home"])


## One colleague at a time, once he has stepped up to the counter. The hero's turn takes as
## long as he does.
func _serve(delta: float) -> void:
	if order.is_empty() or order[0]["who"] == null or order[0]["s"] > 0.5:
		return
	var head: Dictionary = order[0]
	serve += delta
	if serve > Balance.LUNCH_SERVE_SECONDS * 0.5:  # he has got his cup
		head["who"].activity = "drink"
		head["who"].activity_time = 1.0
	if serve >= Balance.LUNCH_SERVE_SECONDS:
		serve = 0.0
		order.pop_front()
		_send_home(head)


# ---------------------------------------------------------------- the hero

func can_join() -> bool:
	return not line.is_empty() and hero.is_empty() and office.lunch.is_open(office.clock()) \
		and not office.lunch.eaten and not office.lunch.missed


func has_hero() -> bool:
	return not hero.is_empty()


## How many people stand before the hero.
func ahead() -> int:
	return order.find(hero)


## The hero takes the place at the end of the line and is walked there.
func join() -> void:
	if not can_join():
		return
	hero = {"who": null, "state": GOING, "s": tail_distance()}
	order.append(hero)
	office.lunch.queued = true
	office.player.anim = 0.0
	_hero_path = _route_hero(point_at(hero["s"]))


## Leaves the line: Esc, the menu, or after the meal. Never leaves him inside furniture.
func leave() -> void:
	if hero.is_empty():
		return
	if ahead() == 0:
		serve = 0.0
	order.erase(hero)
	hero = {}
	_hero_path = PackedVector2Array()
	office.lunch.queued = false
	var player: RefCounted = office.player
	player.anim = 0.0
	if not office.map.rect_free(Rect2(player.pos + Player.BOX.position, Player.BOX.size)):
		player.pos = office.map.center(office.map.cell_of(player.pos))
	if is_instance_valid(_menu) and not _menu.is_queued_for_deletion():
		_menu.queue_free()
	_menu = null


## Esc while queueing or choosing a meal leaves the line. True if the key was used.
func take_escape(event: InputEvent) -> bool:
	if hero.is_empty() or not (event is InputEventKey) or event.echo or not event.pressed \
			or not event.is_action("pause"):
		return false
	if office.busy() and hero["state"] != ORDER:
		return false
	leave()
	return true


## The way along the middles of the cells: it never cuts a corner of the furniture.
func _route_hero(to: Vector2) -> PackedVector2Array:
	var map: FloorMap = office.map
	var from: Vector2 = office.player.pos
	var points := map.astar.get_point_path(map.cell_of(from), map.cell_of(to))
	if points.size() > 1 and (absf(from.x - points[1].x) < 0.5 or absf(from.y - points[1].y) < 0.5):
		points.remove_at(0)
	if points.size() > 1:
		# no overshooting: the spot may lie before the middle of its cell
		var before := points[-2]
		if Geometry2D.get_closest_point_to_segment(to, before, points[-1]).distance_to(to) < 0.5:
			points.remove_at(points.size() - 1)
	points.append(to)
	return points


func _move_hero(delta: float) -> void:
	var player: RefCounted = office.player
	var pace: float = DayEffects.speed_mult()
	match hero["state"]:
		GOING:
			var left: float = Balance.PLAYER_SPEED * pace * delta
			player.anim += delta
			while left > 0.0 and not _hero_path.is_empty():
				var to := _hero_path[0]
				var distance: float = player.pos.distance_to(to)
				_turn(to)
				player.pos = player.pos.move_toward(to, left)
				left -= distance
				if left >= 0.0:
					_hero_path.remove_at(0)
			if _hero_path.is_empty():
				hero["state"] = QUEUED
		QUEUED:
			var target := _place(ahead())
			if hero["s"] > target + 0.1:
				hero["s"] = move_toward(hero["s"], target, Balance.LUNCH_RUSH_SPEED * pace * delta)
				var next := point_at(hero["s"])
				_turn(next)
				player.pos = next
				player.anim += delta
			else:
				player.anim = 0.0
				_turn(point_at(hero["s"] - spacing) if hero["s"] > 0.5 else counter)
				if ahead() == 0 and hero["s"] <= 0.5 and not office.working():
					_offer()
		ORDER:
			leave()  # the menu went away without a choice


func _turn(to: Vector2) -> void:
	var offset: Vector2 = to - office.player.pos
	if offset.length() <= 0.5:
		return
	if absf(offset.x) > absf(offset.y):
		office.player.dir = Art.DIR_LEFT if offset.x < 0 else Art.DIR_RIGHT
	else:
		office.player.dir = Art.DIR_UP if offset.y < 0 else Art.DIR_DOWN


func _offer() -> void:
	hero["state"] = ORDER
	_menu = Canteen.menu(office)
	office.modal = _menu


## A meal was chosen: it is paid and counts at once; then the dishes slide along the counter.
func choose(meal: String) -> void:
	var before: int = GameState.run["suspicion"]
	var rep: int = office.lunch.eat(meal, office.clock())
	if not office.lunch.eaten:
		leave()
		return
	_menu = null
	_meal = {"rep": rep, "susp": int(GameState.run["suspicion"]) - before}
	if not hero.is_empty():
		hero["state"] = GAME
	Sound.play("done")
	var window := LunchWindow.new()
	office.minigame = window
	office.minigame_task = {}
	office.ui.add_child(window)
	window.setup_lunch(meal)
	window.finished.connect(_served.bind(window))


## The counter game is over (completed) or was skipped with Esc.
func _served(completed: bool, window: Control) -> void:
	var extra: Dictionary = office.lunch.reward(window.quality() if completed else 0.0)
	var text := Texts.t("lunch.result", {"rep": "%+d" % _meal["rep"], "susp": _meal["susp"] + extra["susp"]})
	if extra["rep"] > 0:
		text += " " + Texts.t("lunch.bonus", {"rep": "%+d" % extra["rep"]})
	office.hud.toast(text)
	leave()


# ---------------------------------------------------------------- what the office asks

## The end of the line as something the action key can use, or empty.
func tail_target() -> Dictionary:
	if not can_join():
		return {}
	var distance: float = office.player.pos.distance_to(tail_point())
	if distance > Balance.INTERACT_RADIUS:
		return {}
	return {"kind": "queue", "label": Texts.t("lunch.queue_prompt"), "score": distance - 650.0}


## In the line the action key serves only a colleague a task points at, or catches a thief.
func nearest() -> Dictionary:
	var best: Dictionary = {}
	var closest := Balance.INTERACT_RADIUS
	for employee in office.people:
		var distance: float = office.player.pos.distance_to(employee.pos)
		if distance <= closest and not office.tasks.task_for_person(employee.info["id"]).is_empty():
			closest = distance
			best = {"kind": "person", "person": employee,
				"label": Texts.t("office.prompt_talk", {"name": employee.info["name"]})}
	var thief: Dictionary = office.thieves.nearest(office.player.pos)
	return best if thief.is_empty() else thief


## The line at the bottom of the floor while the hero queues, "" otherwise.
func status() -> String:
	if hero.is_empty():
		return ""
	return Texts.t("lunch.queue_status", {"n": ahead()})


## A bar over the colleague at the counter shows how far he is with his order; an arrow
## beside the hero shows which of the people in the line he is.
func _draw(ci: CanvasItem) -> void:
	if office.day_over or order.is_empty():
		return
	if not hero.is_empty() and hero["state"] != GAME:
		var side: Vector2 = office.to_screen(office.player.pos + Vector2(-15, -6)).round()
		if Layout.VIEW.grow(-12.0).has_point(side) and not Art.blit(ci, "lunch/queue_arrow", side):
			ci.draw_colored_polygon(PackedVector2Array([side + Vector2(-12, -9), side + Vector2(3, 0),
				side + Vector2(-12, 9)]), Color(0.05, 0.03, 0.08))
			ci.draw_colored_polygon(PackedVector2Array([side + Vector2(-10, -6), side, side + Vector2(-10, 6)]),
				Color(1.0, 0.82, 0.3))
	if order[0]["who"] == null or order[0]["s"] > 0.5:
		return
	var at: Vector2 = office.to_screen(order[0]["who"].pos + Vector2(0, -26)).round()
	if not Layout.VIEW.grow(-16.0).has_point(at):
		return
	var part := clampf(serve / Balance.LUNCH_SERVE_SECONDS, 0.0, 1.0)
	if not Art.blit(ci, "lunch/queue_bar", at):
		ci.draw_rect(Rect2(at + Vector2(-13, -3), Vector2(26, 6)), Color(0.05, 0.03, 0.08))
		ci.draw_rect(Rect2(at + Vector2(-12, -2), Vector2(24, 4)), Color(0.2, 0.2, 0.28))
	var done := Rect2(at + Vector2(-12, -2), Vector2(roundf(24 * part), 4))
	if not Art.patch(ci, "lunch/queue_fill", done):
		ci.draw_rect(done, Color(1.0, 0.82, 0.3))
