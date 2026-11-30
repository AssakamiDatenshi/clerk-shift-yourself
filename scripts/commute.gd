extends Node2D
## From the office door to the evening block: on foot along the pavement, or behind the wheel
## of the hero's current car along the road. Short, and one key skips it.
## No longer on the way from the office: since 2026-11-30 the office and the street carry the way
## out on in one piece (office.gd _leave_office, night_street.gd _start_arrival). Kept as a
## screen of its own for the checks of tests/check_street.

const UI := preload("res://scripts/ui.gd")
const StreetView := preload("res://scripts/street_view.gd")
const Map := preload("res://scripts/street_map.gd")

const WALK_SECONDS := 4.2      # the whole walk
const DRIVE_SECONDS := 4.0     # the whole drive
const DOOR_SECONDS := 0.5      # coming out of the door
const KERB_Y := 100.0
const CAR_FROM := 130.0        # where the car waits, near the office
const CAR_TO := 1250.0         # and where it is when the screen changes
const PULL_AWAY := 0.5         # seconds before the car starts
const DEAF := 0.25             # the key that closed the day does not skip at once

# what the view asks of its owner
var camera := 0.0
var pos := Vector2(Map.OFFICE_DOOR, Map.GROUND + 2.0)
var dir := 0
var anim := 0.0
var visited: Array = []

var view := StreetView.new()
var car: Node2D
var driving := false
var time := 0.0
var done := false


func is_open(place: String) -> bool:
	return place == "home" or GameState.unlocked(place)


func _ready() -> void:
	driving = int(GameState.run.get("car", 0)) > 0
	if driving:
		pos = Vector2(CAR_FROM, KERB_Y)
		camera = 0.0
	add_child(view)
	view.setup(self)
	if driving:
		_prepare_car()
	else:
		view.hero.modulate.a = 0.0
	var ui := CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	UI.rect(ui, Vector2.ZERO, Vector2(640, Map.TOP), Color(0.04, 0.02, 0.1, 1.0))
	UI.rect(ui, Vector2(0, Map.TOP - 1), Vector2(640, 1), Color("ff3ea5"))
	var title := Texts.t("street.commute_drive", {"car": GameState.car_name()}) if driving \
		else Texts.t("street.commute_walk")
	UI.label(ui, title, Vector2(8, 6), Vector2(500, 14), 11, UI.TEXT)
	UI.label(ui, Texts.t("street.commute_skip"), Vector2(512, 6), Vector2(120, 14), 11, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_RIGHT)
	Sound.ambience("street")
	if driving:
		Sound.play("car")


## The hero's car on the near lane; the other cars keep to the far one meanwhile and
## nobody steps onto the road.
func _prepare_car() -> void:
	view.hero.visible = false
	view.marker.visible = false
	var traffic: RefCounted = view.traffic
	traffic.all_green = true
	traffic.lanes_on = [true, false]
	traffic.fill(camera)
	view.crowd.fill(camera)   # nobody is left in the middle of a zebra
	car = Node2D.new()
	var image := Art.hero_car(int(GameState.run["car"]), str(GameState.run.get("car_model", "")))
	var size := image.get_size()
	var shadow := Sprite2D.new()
	shadow.texture = Art.shadow_texture()
	shadow.scale = Vector2(size.x / 20.0, 1.4)
	shadow.position = Vector2(0, -3)
	shadow.visible = Effects.on("blob_shadows")
	car.add_child(shadow)
	var unshaded := CanvasItemMaterial.new()
	unshaded.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var beam := Sprite2D.new()
	beam.texture = view.traffic._beam
	beam.centered = false
	beam.position = Vector2(size.x / 2.0 - 4, -22)
	beam.scale = Vector2(1.5, 1.0)
	beam.material = unshaded
	car.add_child(beam)
	var body := Sprite2D.new()
	body.texture = image
	body.centered = false
	body.position = Vector2(-size.x / 2.0, -size.y)
	car.add_child(body)
	car.position = Vector2(CAR_FROM, Map.LANES[1])
	view.actors.add_child(car)


func _process(delta: float) -> void:
	if done:
		return
	time += delta
	var length := DRIVE_SECONDS if driving else WALK_SECONDS
	if driving:
		var share := clampf((time - PULL_AWAY) / (DRIVE_SECONDS - PULL_AWAY), 0.0, 1.0)
		# gathers speed, then keeps it
		var way := share * share / 0.4375 if share < 0.25 else (share - 0.125) / 0.875
		pos.x = lerpf(CAR_FROM, CAR_TO, way)
		car.position.x = roundf(pos.x)
		camera = clampf(roundf(pos.x) - 130.0, 0.0, Map.WIDTH - Map.SEEN.x)
	else:
		if time < DOOR_SECONDS:
			pos = Vector2(Map.OFFICE_DOOR, lerpf(Map.GROUND + 2.0, KERB_Y, time / DOOR_SECONDS))
			anim = time
			dir = Art.DIR_DOWN
		else:
			var share := clampf((time - DOOR_SECONDS) / (WALK_SECONDS - DOOR_SECONDS - 0.2), 0.0, 1.0)
			pos = Vector2(lerpf(Map.OFFICE_DOOR, Map.START.x, share), Map.START.y)
			dir = Art.DIR_RIGHT if share < 1.0 else Art.DIR_DOWN
			anim = time if share < 1.0 else 0.0
		camera = clampf(roundf(pos.x) - Map.SEEN.x / 2.0, 0.0, Map.WIDTH - Map.SEEN.x)
	view.update(delta)
	if not driving:
		view.hero.modulate.a = clampf(time / DOOR_SECONDS, 0.0, 1.0)
	if time >= length:
		finish()


func _unhandled_input(event: InputEvent) -> void:
	if time < DEAF or not (event is InputEventKey) or event.echo or not event.pressed:
		return
	if event.is_action("action") or event.is_action("pause"):
		finish()


func finish() -> void:
	if done:
		return
	done = true
	# a screen opened for a check, beside another one, must not take the game anywhere
	if get_tree().current_scene == self:
		GameState.go("night_street")
