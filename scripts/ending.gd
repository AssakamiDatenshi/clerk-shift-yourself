extends Control
## The only ending: the boss in the red chair, the faithful assistant and a red axe.
## No gore: the picture cuts to red and then to black.

const CharacterArt := preload("res://scripts/character_art.gd")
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
		Sound.play("steps")
	if before < RAISE and time >= RAISE:
		caption.text = ""
		Sound.play("tension")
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
	Art.blit(self, "screens/ending_room", Vector2.ZERO)
	# the assistant comes from the right and ends up behind the chair
	var walk := clampf((time - WALK_IN) / (RAISE - WALK_IN - 0.5), 0.0, 1.0)
	var helper_x := roundf(lerpf(660.0, 370.0, walk))
	if time >= WALK_IN:
		_draw_helper(helper_x, walk)
	Art.blit(self, "screens/ending_chair", Vector2(210, 86))
	draw_set_transform(Vector2(256, 130), 0.0, Vector2(4, 4))
	Art.draw_character(self, Vector2.ZERO, hero, "idle_down", 0)
	draw_set_transform(Vector2.ZERO)
	Art.blit(self, "screens/ending_desk", Vector2(108, 196))
	if caption and caption.text != "":  # a dark strip keeps the words readable
		draw_rect(Rect2(0, 325, 640, 22), Color(0.03, 0.01, 0.05, 0.8))


func _draw_helper(x: float, walk: float) -> void:
	var raised := clampf(time - RAISE, 0.0, 1.0)
	var swing := CharacterArt.strip(helper["sprites"], "raise_down")
	if swing.is_empty():
		Art.missing("characters/%s/raise_down" % helper["sprites"][0])
	# the hand that holds the axe goes up with it
	var hand := Vector2(26.0, roundf(lerpf(21.0, 9.0, raised)))
	if time >= RAISE:
		_axe(Vector2(x, 106) + hand * 3.0)
	draw_set_transform(Vector2(x, 106), 0.0, Vector2(3, 3))
	if time >= RAISE and not swing.is_empty():
		draw_texture(swing[mini(swing.size() - 1, int(raised * 3.0))], Vector2.ZERO)
	else:
		var facing := "walk_left" if walk < 1.0 else "idle_down"
		var step := int(time * 7.0) if walk < 1.0 else 0
		Art.draw_character(self, Vector2.ZERO, helper, facing, step)
	draw_set_transform(Vector2.ZERO)


## A red axe held up high; grip is where the hand holds it (tiles/axe).
func _axe(grip: Vector2) -> void:
	draw_texture_rect(Art.need("tiles/axe"), Rect2(grip - Vector2(48, 84), Vector2(96, 96)), false)
