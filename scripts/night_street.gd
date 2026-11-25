extends Node2D
## The evening: a slow walk down a neon street.

const UI := preload("res://scripts/ui.gd")
const Dialog := preload("res://scripts/dialog.gd")
const Shops := preload("res://scripts/shops.gd")

const WIDTH := 1800.0
const DOOR_Y := 262.0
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
var overlay: Node2D


func _ready() -> void:
	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	UI.rect(self, Vector2.ZERO, Vector2(640, 24), Color(0.04, 0.02, 0.1, 0.85))
	money = UI.label(self, "", Vector2(8, 4), Vector2(400, 16), 11, Color("7dff9a"))
	UI.label(self, Texts.t("street.hint"), Vector2(220, 5), Vector2(414, 16), 9, UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	prompt = UI.label(self, "", Vector2(0, 338), Vector2(640, 16), 11, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	toast = UI.label(self, "", Vector2(0, 30), Vector2(640, 18), 11, Color("9dffb0"), HORIZONTAL_ALIGNMENT_CENTER)
	for label in [prompt, toast]:
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 5)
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
	if not busy() and dim <= 0.0:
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
	queue_redraw()
	overlay.queue_redraw()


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


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# sky and far skyline
	for i in 9:
		draw_rect(Rect2(0, i * 30, 640, 30), Color("0b0626").lerp(Color("5a1760"), i / 8.0))
	draw_circle(Vector2(540, 70), 26, Color("ffe3f1"))
	for i in 40:
		var star := Vector2((i * 167) % 640, 28 + (i * 71) % 100)
		if (i + int(time * 2.0)) % 7 != 0:
			draw_rect(Rect2(star, Vector2(2, 2)), Color(1, 1, 1, 0.6))
	for i in 40:
		var x := i * 56.0 - fmod(camera * 0.35, 56.0 * 40)
		if x < -60 or x > 660:
			continue
		var height := 60 + (i * 47) % 100
		draw_rect(Rect2(x, 262 - height, 50, height), Color("1a0f3d"))
		for w in 6:
			if (i * 3 + w) % 4 == 0:
				draw_rect(Rect2(x + 8 + (w % 3) * 14, 272 - height + int(w / 3.0) * 16, 6, 8), Color("ffb454", 0.55))
	# pavement and road
	draw_rect(Rect2(0, 262, 640, 70), Color("2a2340"))
	draw_rect(Rect2(0, 332, 640, 28), Color("12101f"))
	draw_rect(Rect2(0, 330, 640, 3), Color("ff3ea5"))
	for i in 12:
		var x := fposmod(i * 70.0 - camera, 840.0) - 100.0
		draw_rect(Rect2(x, 348, 34, 3), Color("c9c2e8", 0.5))
	draw_set_transform(Vector2(-camera, 0))
	var font := ThemeDB.fallback_font
	for place in PLACES:
		_draw_place(place[0], place[1], place[2], font)
	Art.draw_character(self, pos - Vector2(16, 30), Art.hero_look(), dir, int(anim * 4.0) % 2)
	draw_set_transform(Vector2.ZERO)
	# a car passes by now and then
	var car_x := fposmod(time * 170.0, 1500.0) - 300.0
	Art.draw_car(self, Vector2(car_x, 366), 2, "")


func _draw_place(id: String, x: float, neon: Color, font: Font) -> void:
	var open := is_open(id)
	var color := neon if open else Color("55516b")
	var glow := 0.75 + 0.25 * sin(time * 4.0 + x)
	var sprite := Art.texture("street/" + id)
	if sprite:
		draw_texture(sprite, Vector2(x - sprite.get_width() / 2.0, DOOR_Y - sprite.get_height()))
	elif id == "alley":
		draw_rect(Rect2(x - 50, 110, 100, 152), Color("05030c"))
		draw_rect(Rect2(x - 62, 90, 14, 172), Color("241c3d"))
		draw_rect(Rect2(x + 48, 90, 14, 172), Color("241c3d"))
		draw_rect(Rect2(x - 20, 236, 22, 26), Color("1d1730"))
	else:
		draw_rect(Rect2(x - 72, 110, 144, 152), Color("30254f") if open else Color("26223a"))
		draw_rect(Rect2(x - 72, 110, 144, 6), color)
		draw_rect(Rect2(x - 62, 178, 50, 56), Color(color, 0.22 * glow if open else 0.08))
		draw_rect(Rect2(x + 12, 178, 50, 56), Color(color, 0.22 * glow if open else 0.08))
		draw_rect(Rect2(x - 12, 212, 24, 50), Color("0d0a18"))
		draw_rect(Rect2(x - 12, 212, 24, 3), color)
	var title := Texts.t("street.places." + id)
	draw_rect(Rect2(x - 54, 128, 108, 28), Color("0a0716"))
	draw_rect(Rect2(x - 54, 128, 108, 28), Color(color, glow), false, 2.0)
	draw_string(font, Vector2(x - 54, 148), title, HORIZONTAL_ALIGNMENT_CENTER, 108, 14, color)
	var note := ""
	if not open:
		note = Texts.t("street.locked", {"s": GameState.position_name(Balance.UNLOCK_LEVEL[id])})
	elif visited.has(id):
		note = Texts.t("street.visited")
	if note != "":
		draw_string_outline(font, Vector2(x - 70, 172), note, HORIZONTAL_ALIGNMENT_CENTER, 140, 9, 4, Color.BLACK)
		draw_string(font, Vector2(x - 70, 172), note, HORIZONTAL_ALIGNMENT_CENTER, 140, 9, Color("d8d4ee"))


func _draw_overlay() -> void:
	if dim > 0.0:
		overlay.draw_rect(Rect2(0, 24, 640, 336), Color(0, 0, 0, clampf(dim, 0.0, 1.0)))
