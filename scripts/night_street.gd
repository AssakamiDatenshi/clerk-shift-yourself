extends Node2D
## The evening: a walk along a crowded neon block. Pick an entrance and press the action key.

const UI := preload("res://scripts/ui.gd")
const Dialog := preload("res://scripts/dialog.gd")
const Shops := preload("res://scripts/shops.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const Catalog := preload("res://scripts/catalog.gd")
const HelpWindow := preload("res://scripts/help_window.gd")
const StreetView := preload("res://scripts/street_view.gd")
const Map := preload("res://scripts/street_map.gd")
const Hints := preload("res://scripts/feedback_hints.gd")
const Tutorial := preload("res://scripts/tutorial.gd")

const WIDTH := Map.WIDTH
const REACH := Map.REACH
const PLACES := Map.PLACES      # id, x of the door, neon colour

var pos := Map.START            # the hero's feet, world pixels
var dir := 2
var anim := 0.0
var camera := 0.0
var visited: Array = []
var modal: Control
var dim := 0.0
var prompt: Label
var hint: Label
var money: Label
var toast: Label
var toast_plate: ColorRect
var toast_time := 0.0
var guide: Label            # the rule of the evening, until the hero has been home once
var _guide_due := false
var tutorial: Control         # tutorial.gd: the step of the evening street
var view := StreetView.new()
var ui := CanvasLayer.new()
var shade: ColorRect     # the screen goes dark
# the way out of the office, one unbroken piece: the camera comes down from the office to the
# street, the hero steps out of the office door and walks (or drives) to the evening block
const PAN := 1.0             # seconds the camera takes from the office down to the street
const DOOR := 0.45           # stepping out of the doorway
const KERB_Y := 100.0
const CAR_AT := 150.0        # where his car waits by the kerb, near the office
const CAR_STOP := 372.0      # and where he parks it at the evening block
const CAR_SPEED := 150.0     # world pixels a second at full speed
var arriving := false
var _arrive_time := 0.0
var _arrive_stage := ""      # "pan", "door", "walk", "to_car", "drive", "out"
var _office_shot: Sprite2D
var _shot_layer: CanvasLayer
var _car: Node2D
var _car_x := CAR_AT
var _hero_alpha := 0.0


func _ready() -> void:
	camera = _camera_at(pos.x)
	add_child(view)
	view.setup(self)
	ui.layer = 2
	add_child(ui)
	shade = UI.rect(ui, Vector2(0, Map.TOP), Vector2(640, 360 - Map.TOP), Color(0, 0, 0, 0))
	UI.rect(ui, Vector2.ZERO, Vector2(640, Map.TOP), Color(0.04, 0.02, 0.1, 1.0))
	UI.rect(ui, Vector2(0, Map.TOP - 1), Vector2(640, 1), Color("ff3ea5"))
	money = UI.label(ui, "", Vector2(8, 6), Vector2(120, 14), 11, Color("7dff9a"))
	hint = UI.label(ui, Texts.t("street.hint"), Vector2(130, 6), Vector2(502, 14), 9, UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	# the prompt takes the place of the hint, so that nothing covers the street
	prompt = UI.label(ui, "", Vector2(130, 6), Vector2(380, 14), 11, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	toast_plate = UI.rect(ui, Vector2(0, Map.TOP + 3), Vector2(640, 18), Color(0.04, 0.02, 0.1, 0.85))
	toast = UI.label(ui, "", Vector2(0, Map.TOP + 6), Vector2(640, 14), 11, Color("9dffb0"), HORIZONTAL_ALIGNMENT_CENTER)
	# the line for a new player stands where the messages appear and gives way to them
	guide = UI.label(ui, Texts.t("hints.street"), toast.position, toast.size, 11, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	_guide_due = not Hints.memory().has("street")
	tutorial = Tutorial.new()
	ui.add_child(tutorial)
	tutorial.setup(self, false)
	Config.changed.connect(_on_setting)
	Sound.ambience("street")
	var given := GameState.take_handover()
	if given.get("from_office", false):
		_start_arrival(given.get("picture"))
	_refresh()


func busy() -> bool:
	return is_instance_valid(modal) and not modal.is_queued_for_deletion()


## Where the hero's feet are on the screen (for the tutorial's window of light).
func hero_on_screen() -> Vector2:
	return view.world.position + pos * Map.ZOOM


func is_open(place: String) -> bool:
	return place == "home" or GameState.unlocked(place)


func mark_visited(place: String) -> void:
	visited.append(place)


func show_toast(text: String) -> void:
	toast.text = text
	toast_time = 3.5


## The screen goes dark for a moment (nothing else is shown).
func fade() -> void:
	dim = 1.6


func go_home() -> void:
	Hints.remember("street")
	GameState.start_new_day()
	SaveManager.save_run()
	GameState.go("morning")


func _process(delta: float) -> void:
	if arriving:
		_arrive(delta)
		return
	dim = maxf(0.0, dim - delta)
	toast_time -= delta
	if busy() or dim > 0.0:
		anim = 0.0  # the hero stands while a window is open
	else:
		var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if input == Vector2.ZERO:
			anim = 0.0
		else:
			anim += delta
			if absf(input.x) >= absf(input.y):
				input = Vector2(signf(input.x), 0)
				dir = Art.DIR_LEFT if input.x < 0 else Art.DIR_RIGHT
			else:
				input = Vector2(0, signf(input.y))
				dir = Art.DIR_UP if input.y < 0 else Art.DIR_DOWN
			_walk(input * Balance.STREET_SPEED * delta)
	camera = _camera_at(pos.x)
	_refresh()
	view.update(delta)


## The hero keeps to the pavement; in front of the alley he can also step up into it.
func _walk(way: Vector2) -> void:
	var next := pos + way
	var left := Map.ALLEY.position.x + Map.ALLEY_MARGIN
	var right := Map.ALLEY.end.x - Map.ALLEY_MARGIN
	if next.y < Map.HERO_WALK.x and next.x >= left and next.x <= right:
		next.y = maxf(next.y, Map.ALLEY_DEPTH)
	elif pos.y < Map.HERO_WALK.x and pos.x >= left and pos.x <= right:
		next.x = clampf(next.x, left, right)    # the walls of the passage
		next.y = clampf(next.y, Map.ALLEY_DEPTH, Map.HERO_WALK.y)
	else:
		next.y = clampf(next.y, Map.HERO_WALK.x, Map.HERO_WALK.y)
	next.x = clampf(next.x, 16.0, WIDTH - 16.0)
	pos = next


## The way out of the office goes on here: the last picture of the office slides up and away
## while the street rises under it, as if the camera went down with the elevator.
func _start_arrival(picture: Variant) -> void:
	arriving = true
	_arrive_stage = "pan"
	_arrive_time = 0.0
	pos = Vector2(Map.OFFICE_DOOR, Map.GROUND + 2.0)
	dir = Art.DIR_DOWN
	anim = 0.0
	camera = _camera_at(pos.x)
	_hero_alpha = 0.0
	view.drop = 360.0
	for part in ui.get_children():
		(part as CanvasItem).modulate.a = 0.0
	if picture is Image:
		_shot_layer = CanvasLayer.new()
		_shot_layer.layer = 1
		add_child(_shot_layer)
		_office_shot = Sprite2D.new()
		_office_shot.centered = false
		_office_shot.texture = ImageTexture.create_from_image(picture)
		_office_shot.scale = Vector2(640.0, 360.0) / Vector2((picture as Image).get_size().max(Vector2i.ONE))
		_shot_layer.add_child(_office_shot)
	if int(GameState.run.get("car", 0)) > 0:
		_park_car()


## His car waits by the kerb in front of the office; the far lane is kept free for it.
func _park_car() -> void:
	var traffic: RefCounted = view.traffic
	traffic.lanes_on = [false, true]
	traffic.fill(camera)
	_car = Node2D.new()
	var image := Art.hero_car(int(GameState.run["car"]), str(GameState.run.get("car_model", "")))
	var size := image.get_size()
	if Effects.on("blob_shadows"):
		var shadow := Sprite2D.new()
		shadow.texture = Art.shadow_texture()
		shadow.scale = Vector2(size.x / 20.0, 1.4)
		shadow.position = Vector2(0, -3)
		_car.add_child(shadow)
	var body := Sprite2D.new()
	body.texture = image
	body.centered = false
	body.position = Vector2(-size.x / 2.0, -size.y)
	_car.add_child(body)
	_car.position = Vector2(CAR_AT, Map.LANES[0])
	view.actors.add_child(_car)


func _arrive(delta: float) -> void:
	_arrive_time += delta
	match _arrive_stage:
		"pan":
			var share := clampf(_arrive_time / PAN, 0.0, 1.0)
			var eased := share * share * (3.0 - 2.0 * share)
			view.drop = 360.0 * (1.0 - eased)
			if _office_shot:
				_office_shot.position.y = roundf(-360.0 * eased)
			if share >= 1.0:
				if _shot_layer:
					_shot_layer.queue_free()
					_shot_layer = null
					_office_shot = null
				for part in ui.get_children():
					(part as CanvasItem).create_tween().tween_property(part, "modulate:a", 1.0, 0.5)
				_next_stage("door")
		"door":
			var share := clampf(_arrive_time / DOOR, 0.0, 1.0)
			pos = Vector2(Map.OFFICE_DOOR, lerpf(Map.GROUND + 2.0, KERB_Y, share))
			anim += delta
			_hero_alpha = share
			if share >= 1.0:
				_next_stage("to_car" if _car else "walk")
		"walk":
			_go_towards(Map.START, Balance.STREET_SPEED * delta)
			if pos.distance_to(Map.START) < 0.5:
				_done_arriving()
		"to_car":
			_go_towards(Vector2(CAR_AT - 24.0, Map.HERO_WALK.y), Balance.STREET_SPEED * delta)
			if pos.distance_to(Vector2(CAR_AT - 24.0, Map.HERO_WALK.y)) < 0.5:
				view.hero.visible = false    # he gets in
				Sound.play("car")
				_next_stage("drive")
		"drive":
			var away := _car_x - CAR_AT
			var left := CAR_STOP - _car_x
			var speed := CAR_SPEED * clampf(minf(away + 8.0, left + 6.0) / 40.0, 0.15, 1.0)
			_car_x = minf(CAR_STOP, _car_x + speed * delta)
			_car.position.x = roundf(_car_x)
			pos.x = _car_x - 24.0
			if _car_x >= CAR_STOP:
				view.hero.visible = true     # and gets out on the pavement
				pos = Vector2(_car_x - 24.0, Map.HERO_WALK.y)
				_next_stage("out")
		"out":
			_go_towards(Vector2(pos.x, Map.START.y), Balance.STREET_SPEED * delta)
			if absf(pos.y - Map.START.y) < 0.5:
				_done_arriving()
	camera = _camera_at(pos.x)
	view.update(delta)
	view.hero.modulate.a = _hero_alpha
	view.marker.visible = false


func _next_stage(stage: String) -> void:
	_arrive_stage = stage
	_arrive_time = 0.0


func _go_towards(target: Vector2, step: float) -> void:
	var offset := target - pos
	if offset.length() <= step:
		pos = target
		anim = 0.0
		dir = Art.DIR_DOWN
		return
	# along one axis at a time, like a walk with the keys
	var way := Vector2(signf(offset.x), 0) if absf(offset.x) > 0.5 else Vector2(0, signf(offset.y))
	pos += way * minf(step, absf(offset.x) if way.x != 0.0 else absf(offset.y))
	dir = Art.DIR_RIGHT if way.x > 0 else Art.DIR_LEFT if way.x < 0 else Art.DIR_DOWN if way.y > 0 else Art.DIR_UP
	anim += step / Balance.STREET_SPEED


func _done_arriving() -> void:
	arriving = false
	anim = 0.0
	dir = Art.DIR_DOWN
	view.drop = 0.0
	view.hero.modulate.a = 1.0
	view.hero.visible = true
	view.marker.visible = true


func _camera_at(x: float) -> float:
	return clampf(roundf(x) - Map.SEEN.x / 2.0, 0.0, Map.WIDTH - Map.SEEN.x)


func _refresh() -> void:
	money.text = Texts.t("common.money", {"n": GameState.run["money"]})
	var place := nearby()
	prompt.text = ""
	if place != "" and not busy():
		prompt.text = Texts.t("office.prompt", {"what": Texts.t("street.places." + place)})
	hint.visible = prompt.text.is_empty()
	toast.visible = toast_time > 0.0
	guide.visible = _guide_due and not toast.visible
	toast_plate.visible = toast.visible or guide.visible
	shade.color.a = clampf(dim, 0.0, 1.0)


func _on_setting(key: String) -> void:
	if key == Hints.MEMORY:
		_guide_due = not Hints.memory().has("street")


func nearby() -> String:
	for place in PLACES:
		if absf(pos.x - place[1]) < REACH:
			return place[0]
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if arriving:
		return
	if busy() or dim > 0.0 or not (event is InputEventKey) or event.echo or not event.pressed:
		return
	if event.is_action("action"):
		enter(nearby())
	elif event.is_action("pause"):
		modal = Dialog.open(self, Texts.t("office.pause_title"), "", [
			{"text": Texts.t("common.continue")},
			{"text": Texts.t("menu.help"), "call": func(): HelpWindow.open(self)},
			{"text": Texts.t("catalog.open"), "call": func(): Catalog.open(self, "cars")},
			{"text": Texts.t("menu.settings"), "call": func(): SettingsMenu.open(self, Callable())},
			{"text": Texts.t("office.pause_quit"), "call": func(): GameState.go("menu")}])


func enter(place: String) -> void:
	if place == "":
		return
	if not is_open(place):
		show_toast(Texts.t("street.locked", {"s": GameState.position_name(Balance.UNLOCK_LEVEL[place])}))
	elif visited.has(place):
		show_toast(Texts.t("street.visited"))
	else:
		modal = Shops.open(self, place)
