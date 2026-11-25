extends Control
## The only ending: the boss in the red chair, the faithful assistant and a red axe.
## No gore: the picture cuts to red and then to black.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const WALK_IN := 4.0    # the assistant walks in
const RAISE := 8.0      # the axe goes up
const SWING := 10.0     # cut to red
const BLACK := 10.5
const CREDITS := 12.5

var time := 0.0
var hero: Dictionary
var helper: Dictionary
var days := 0
var hero_name := ""
var caption: Label
var credits_shown := false


func _ready() -> void:
	Sound.ambience("")
	hero = Art.hero_look()
	hero["glasses"] = 3
	helper = Art.assistant_look()
	days = int(GameState.run.get("day", 0))
	hero_name = str(GameState.run.get("name", ""))
	# the finished run goes to the statistics; there is nothing left to continue
	Stats.run_ended(GameState.run, "final")
	SaveManager.delete_run()
	caption = UI.label(self, Texts.t("ending.sit"), Vector2(0, 326), Vector2(640, 20), 13, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)


func _process(delta: float) -> void:
	var before := time
	time += delta
	if before < WALK_IN and time >= WALK_IN:
		caption.text = Texts.t("ending.helper", {"assistant": Texts.t("assistant_name")})
	if before < RAISE and time >= RAISE:
		caption.text = ""
	if before < SWING and time >= SWING:
		Sound.play("axe")
	if time >= CREDITS and not credits_shown:
		_show_credits()
	queue_redraw()


func _show_credits() -> void:
	credits_shown = true
	UI.label(self, Texts.t("ending.end"), Vector2(0, 120), Vector2(640, 50), 36, Color("c1121f"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("ending.summary", {"name": hero_name, "days": days}), Vector2(0, 186),
		Vector2(640, 20), 13, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(260, 260)
	menu.size = Vector2(140, 0)
	menu.setup([{"text": Texts.t("common.to_menu"), "call": func(): GameState.go("menu")}], 14)


func _draw() -> void:
	if time >= BLACK:
		draw_rect(Rect2(0, 0, 640, 360), Color.BLACK)
		return
	if time >= SWING:
		draw_rect(Rect2(0, 0, 640, 360), Color("a3000e"))
		return
	# office with a night city behind the window
	draw_rect(Rect2(0, 0, 640, 360), Color("2a0f2e"))
	for i in 6:
		draw_rect(Rect2(60, 20 + i * 30, 520, 30), Color("1b0b3a").lerp(Color("ff5e8a"), i / 6.0))
	for i in 13:
		var height := 40 + (i * 37) % 90
		draw_rect(Rect2(64 + i * 40, 200 - height, 34, height), Color("170a2b"))
		draw_rect(Rect2(72 + i * 40, 208 - height, 6, 6), Color("ffd166"))
	for x in [60, 232, 404, 576]:
		draw_rect(Rect2(x, 20, 4, 180), Color("0d0716"))
	draw_rect(Rect2(0, 250, 640, 110), Color("4a1526"))
	# the assistant comes from the right and ends up behind the chair
	var walk := clampf((time - WALK_IN) / (RAISE - WALK_IN - 0.5), 0.0, 1.0)
	var helper_x := lerpf(660.0, 370.0, walk)
	if time >= WALK_IN:
		var facing := Art.DIR_LEFT if walk < 1.0 else Art.DIR_DOWN
		var step := int(time * 5.0) % 2 if walk < 1.0 else 0
		if time >= RAISE:
			_axe(Vector2(helper_x + 132, 180 - clampf(time - RAISE, 0.0, 1.0) * 120.0))
		draw_set_transform(Vector2(helper_x, 106), 0.0, Vector2(3, 3))
		Art.draw_character(self, Vector2.ZERO, helper, facing, step)
	# big red leather chair, the boss and the wooden desk
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(250, 106, 140, 170), Color("8c0d1a"))
	draw_rect(Rect2(262, 116, 116, 150), Color("c0192a"))
	for row in 4:
		for column in 4:
			draw_rect(Rect2(276 + column * 28, 128 + row * 30, 4, 4), Color("7d0c17"))
	draw_set_transform(Vector2(256, 130), 0.0, Vector2(4, 4))
	Art.draw_character(self, Vector2.ZERO, hero, Art.DIR_DOWN, 0)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(150, 236, 340, 26), Color("7a3a24"))
	draw_rect(Rect2(150, 236, 340, 4), Color("b0603c"))
	draw_rect(Rect2(166, 262, 308, 70), Color("55231a"))
	draw_rect(Rect2(180, 274, 120, 46), Color("6e3020"))
	draw_rect(Rect2(340, 274, 120, 46), Color("6e3020"))


## A red axe held up high; file "tiles/axe.png" replaces the placeholder.
func _axe(at: Vector2) -> void:
	var sprite := Art.texture("tiles/axe")
	if sprite:
		draw_texture_rect(sprite, Rect2(at - Vector2(48, 20), Vector2(96, 96)), false)
		return
	draw_rect(Rect2(at, Vector2(8, 90)), Color("6b4423"))
	draw_rect(Rect2(at + Vector2(-34, -4), Vector2(42, 30)), Color("d00012"))
	draw_rect(Rect2(at + Vector2(-42, -10), Vector2(10, 42)), Color("ff3b3b"))
