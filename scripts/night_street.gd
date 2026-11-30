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
var view := StreetView.new()
var ui := CanvasLayer.new()
var shade: ColorRect     # the screen goes dark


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
	Config.changed.connect(_on_setting)
	Sound.ambience("street")
	_refresh()


func busy() -> bool:
	return is_instance_valid(modal) and not modal.is_queued_for_deletion()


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
