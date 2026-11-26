extends Node2D
## The evening: a slow walk down a neon street.

const UI := preload("res://scripts/ui.gd")
const Dialog := preload("res://scripts/dialog.gd")
const Shops := preload("res://scripts/shops.gd")
const SettingsMenu := preload("res://scripts/settings_menu.gd")
const StreetView := preload("res://scripts/street_view.gd")

const WIDTH := 1800.0
const REACH := 56.0
const PLACES := [  # id, x, neon colour
	["bar", 220.0, Color("ff3ea5")], ["watch", 420.0, Color("33e1ff")], ["cards", 620.0, Color("ffd23f")],
	["atelier", 820.0, Color("b56bff")], ["barber", 1020.0, Color("5dffb0")], ["cars", 1220.0, Color("ff7a2f")],
	["alley", 1440.0, Color("ff2b3a")], ["home", 1660.0, Color("c8d6ff")]]

var pos := Vector2(60, 300)
var dir := 2
var anim := 0.0
var time := 0.0
var camera := 0.0
var visited: Array = []
var modal: Control
var dim := 0.0
var prompt: Label
var money: Label
var toast: Label
var toast_time := 0.0
var view := StreetView.new()
var ui := CanvasLayer.new()
var shade: ColorRect     # darkness of the alley


func _ready() -> void:
	add_child(view)
	view.setup(self)
	ui.layer = 2
	add_child(ui)
	shade = UI.rect(ui, Vector2(0, 24), Vector2(640, 336), Color(0, 0, 0, 0))
	UI.rect(ui, Vector2.ZERO, Vector2(640, 24), Color(0.04, 0.02, 0.1, 0.85))
	money = UI.label(ui, "", Vector2(8, 6), Vector2(200, 14), 11, Color("7dff9a"))
	UI.label(ui, Texts.t("street.hint"), Vector2(180, 6), Vector2(452, 14), 9, UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	prompt = UI.label(ui, "", Vector2(0, 336), Vector2(640, 16), 11, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	toast = UI.label(ui, "", Vector2(0, 30), Vector2(640, 18), 11, Color("9dffb0"), HORIZONTAL_ALIGNMENT_CENTER)
	for label in [prompt, toast]:
		UI.outline(label)
	Sound.ambience("street")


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
	GameState.start_new_day()
	SaveManager.save_run()
	GameState.go("morning")


func _process(delta: float) -> void:
	time += delta
	dim = maxf(0.0, dim - delta)
	toast_time -= delta
	toast.visible = toast_time > 0.0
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
			pos += input * Balance.STREET_SPEED * delta
			pos = pos.clamp(Vector2(24, 282), Vector2(WIDTH - 24, 322))
	camera = clampf(pos.x - 320.0, 0.0, WIDTH - 640.0)
	money.text = Texts.t("common.money", {"n": GameState.run["money"]})
	var place := nearby()
	prompt.text = ""
	if place != "" and not busy():
		prompt.text = Texts.t("office.prompt", {"what": Texts.t("street.places." + place)})
	shade.color.a = clampf(dim, 0.0, 1.0)
	view.update(delta)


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
