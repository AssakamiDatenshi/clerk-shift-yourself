extends RefCounted
## The hero's office during a working day: the shut door of an unpaid one, the line of the side
## panel and the assistant who is hired or dismissed on the spot.

const Cabinet := preload("res://scripts/cabinet.gd")
const Menu := preload("res://scripts/cabinet_menu.gd")
const Door := preload("res://scripts/cabinet_door.gd")
const Assistant := preload("res://scripts/assistant.gd")
const ActorView := preload("res://scripts/actor_view.gd")
const NONE := Vector2i(-1, -1)

var office: Node
var door := NONE          # the shut doorway, NONE while the way is open
var _door_view: Node2D


## Called when the floor and its picture are ready.
func setup(owner_office: Node) -> void:
	office = owner_office
	if Cabinet.locked():
		_shut()


## The door becomes a thing the action button knows. Nobody is ever shut inside: it happens
## only in the morning, and not if the hero would start behind it.
func _shut() -> void:
	var map: RefCounted = office.map
	var cell := Cabinet.door(map)
	if cell == NONE or Cabinet.inside(map, map.cell_of(office.player.pos)):
		return
	door = cell
	map.objects[door] = "cabinet_door"
	map.block(door)
	_door_view = Door.new()
	_door_view.position = Vector2(door.x, door.y + 1) * 32.0
	office.view.sorted.add_child(_door_view)


## The rent is paid: the way is free and the desk takes assignments again.
func unlock() -> void:
	if door != NONE:
		office.map.objects.erase(door)
		office.map.unblock(door)
		door = NONE
		_door_view.queue_free()
		_door_view = null
	office.tasks.objects = Cabinet.usable_objects(office.map)


## Is this thing out of reach behind the shut door?
func hidden(cell: Vector2i) -> bool:
	return Cabinet.locked() and cell != door and Cabinet.inside(office.map, cell)


## The given cells without those of the office: strolling colleagues stay out of it.
func outside(cells: Array) -> Array:
	return cells.filter(func(cell): return not Cabinet.inside(office.map, cell))


func open_menu() -> void:
	Menu.open(self)


## A line of the side panel: the lock, or the rent that comes tomorrow.
func status() -> String:
	if Cabinet.locked():
		return Texts.t("cabinet.hud_locked", {"n": Cabinet.rent()})
	if Cabinet.rent_in() <= 1:
		return Texts.t("cabinet.hud_rent", {"n": Cabinet.rent()})
	return ""


## Brings the assistant in or sends him home, as the state of the office says.
func sync_assistant() -> void:
	var works := Cabinet.assistant_works(office.level)
	if works and not office.assistant:
		var helper := Assistant.new()
		helper.create(office.map.free_neighbours(office.map.spawn)[0], office.map)
		office.assistant = helper
		var actor := ActorView.new()
		office.view.sorted.add_child(actor)
		office.view.assistant_actor = actor
	elif not works and office.assistant:
		var task: Dictionary = office.assistant.task
		if not task.is_empty():   # the papers come back to the hero
			task["with_assistant"] = false
			office.tasks.hold(task)
		office.assistant = null
		if office.view.assistant_actor:
			office.view.assistant_actor.queue_free()
			office.view.assistant_actor = null
