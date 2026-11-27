extends Control
## The only ending: the boss in the red chair, the faithful assistant and a red axe.
## No gore: the picture cuts to red and then to black.

const CharacterArt := preload("res://scripts/character_art.gd")
const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Painter := preload("res://scripts/char_painter.gd")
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
var _raise: Dictionary = {}   # pose -> the assistant with a raised arm
var _axe_art: ImageTexture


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
	if not Art.blit(self, "screens/ending_room", Vector2.ZERO):
		_draw_room()
	# the assistant comes from the right and ends up behind the chair
	var walk := clampf((time - WALK_IN) / (RAISE - WALK_IN - 0.5), 0.0, 1.0)
	var helper_x := roundf(lerpf(660.0, 370.0, walk))
	if time >= WALK_IN:
		_draw_helper(helper_x, walk)
	if not Art.blit(self, "screens/ending_chair", Vector2(210, 86)):
		_draw_chair()
	draw_set_transform(Vector2(256, 130), 0.0, Vector2(4, 4))
	Art.draw_character(self, Vector2.ZERO, hero, "idle_down", 0)
	draw_set_transform(Vector2.ZERO)
	if not Art.blit(self, "screens/ending_desk", Vector2(108, 196)):
		_draw_desk()
	if caption and caption.text != "":  # a dark strip keeps the words readable
		draw_rect(Rect2(0, 325, 640, 22), Color(0.03, 0.01, 0.05, 0.8))


func _draw_helper(x: float, walk: float) -> void:
	var raised := clampf(time - RAISE, 0.0, 1.0)
	var own_art: bool = not CharacterArt.strip(helper["sprites"], "idle_down").is_empty()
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
	elif time >= RAISE and not own_art:
		draw_texture(_raise_frame(mini(2, int(raised * 3.0))), Vector2.ZERO)
	else:
		var facing := "walk_left" if walk < 1.0 else "idle_down"
		var step := int(time * 7.0) if walk < 1.0 else 0
		Art.draw_character(self, Vector2.ZERO, helper, facing, step)
	draw_set_transform(Vector2.ZERO)


## The assistant with a raised arm (code-drawn placeholder only).
func _raise_frame(pose: int) -> Texture2D:
	if not _raise.has(pose):
		_raise[pose] = ImageTexture.create_from_image(Painter.frame(helper, "raise_down", pose))
	return _raise[pose]


## The boss office: wood panelling, a wide window over the night city, a red rug.
func _draw_room() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("38161e"))
	for i in 20:  # wood panels
		draw_rect(Rect2(i * 32, 0, 2, 250), Color("240c14"))
		draw_rect(Rect2(i * 32 + 2, 0, 2, 250), Color("4c222a"))
	draw_rect(Rect2(52, 12, 536, 196), Color("c89a48"))
	draw_rect(Rect2(56, 16, 528, 188), Color("0d0716"))
	var sky := [Color("120830"), Color("26104a"), Color("45185c"), Color("742566"), Color("b03a6c"), Color("ee5e7c")]
	for i in sky.size():
		draw_rect(Rect2(60, 20 + i * 30, 520, 30), sky[i])
		if i > 0:
			for column in 130:
				draw_rect(Rect2(60 + column * 4, 20 + i * 30 - 2, 2, 2), sky[i])
	for i in 36:
		draw_rect(Rect2(64 + (i * 149) % 512, 24 + (i * 31) % 70, 2, 2), Color(1, 1, 1, 0.65))
	draw_circle(Vector2(140, 62), 22, Color("ffe6f4", 0.18))
	draw_circle(Vector2(140, 62), 15, Color("ffeef8"))
	draw_rect(Rect2(132, 56, 5, 5), Color("f0c8e4"))
	for i in 18:  # far towers
		var height := 30 + (i * 53) % 74
		draw_rect(Rect2(60 + i * 29, 200 - height, 24, height), Color("3c1648"))
	for i in 13:
		var height := 40 + (i * 37) % 90
		var at := Vector2(64 + i * 40, 200 - height)
		draw_rect(Rect2(at, Vector2(34, height)), Color("170a2b"))
		draw_rect(Rect2(at, Vector2(34, 2)), Color("4a2260"))
		if i % 3 == 0:  # masts with red lights
			draw_rect(Rect2(at + Vector2(15, -12), Vector2(3, 12)), Color("170a2b"))
			draw_rect(Rect2(at + Vector2(15, -14), Vector2(3, 3)), Color("ff3040"))
		for row in height / 14:
			for column in 3:
				if (i * 5 + row * 3 + column * 7) % 4 == 0:
					draw_rect(Rect2(at + Vector2(6 + column * 9, 8 + row * 13), Vector2(5, 6)),
						Color("ffd166") if (i + row) % 3 else Color("7fd8ff"))
	for x in [60, 232, 404, 576]:
		draw_rect(Rect2(x, 20, 4, 180), Color("0d0716"))
	draw_rect(Rect2(60, 20, 520, 3), Color(1, 1, 1, 0.12))
	for side in [24, 568]:  # heavy curtains
		draw_rect(Rect2(side, 6, 48, 238), Color("6e0f22"))
		for fold in 4:
			draw_rect(Rect2(side + 4 + fold * 12, 6, 4, 238), Color("8c1830"))
			draw_rect(Rect2(side + 10 + fold * 12, 6, 2, 238), Color("460814"))
		draw_rect(Rect2(side - 2, 156, 52, 8), Color("e0b050"))
	draw_rect(Rect2(16, 0, 608, 10), Color("c89a48"))
	draw_rect(Rect2(16, 8, 608, 3), Color("7a5624"))
	for side in [0, 624]:  # wall lamps
		draw_rect(Rect2(side - 8, 80, 32, 48), Color("ffc878", 0.1))
		draw_rect(Rect2(side, 94, 16, 12), Color("ffe29a"))
		draw_rect(Rect2(side + 4, 106, 8, 10), Color("c89a48"))
	draw_rect(Rect2(0, 244, 640, 8), Color("c89a48"))
	draw_rect(Rect2(0, 252, 640, 108), Color("3a1a14"))
	for row in 7:  # floor boards
		draw_rect(Rect2(0, 262 + row * 15, 640, 2), Color("261008"))
		for i in 8:
			draw_rect(Rect2((i * 96 + row * 40) % 640, 252 + row * 15, 2, 12), Color("261008"))
	draw_rect(Rect2(72, 280, 496, 80), Color("e0b050"))
	draw_rect(Rect2(78, 285, 484, 75), Color("7d0c1c"))
	draw_rect(Rect2(88, 294, 464, 66), Color("c89a48"))
	draw_rect(Rect2(92, 297, 456, 63), Color("660a18"))


## The big red chair of tufted leather with brass studs.
func _draw_chair() -> void:
	var ink := Color("160408")
	for block in [[276, 90, 88, 20], [256, 102, 128, 20], [244, 114, 152, 168]]:
		draw_rect(Rect2(block[0] - 4, block[1] - 4, block[2] + 8, block[3] + 8), ink)
	draw_rect(Rect2(276, 90, 88, 20), Color("c0192a"))
	draw_rect(Rect2(256, 102, 128, 20), Color("c0192a"))
	draw_rect(Rect2(244, 114, 152, 168), Color("8c0d1a"))
	draw_rect(Rect2(260, 112, 120, 154), Color("c0192a"))
	draw_rect(Rect2(280, 94, 80, 8), Color("e8344a"))
	draw_rect(Rect2(264, 106, 40, 4), Color("e8344a"))
	for row in 5:  # the tufted buttons
		for column in 5 - row % 2:
			var at := Vector2(270 + column * 24 + (row % 2) * 12, 122 + row * 28)
			draw_rect(Rect2(at + Vector2(-4, -4), Vector2(12, 4)), Color("a01222"))
			draw_rect(Rect2(at, Vector2(4, 4)), Color("5a0610"))
			draw_rect(Rect2(at + Vector2(0, 4), Vector2(4, 4)), Color("e8344a"))
	for i in 8:
		for x in [250, 386]:
			draw_rect(Rect2(x, 122 + i * 9, 4, 4), Color("ffd23f"))
	for x in [214, 372]:  # rolled arms
		draw_rect(Rect2(x - 4, 200, 62, 68), ink)
		draw_rect(Rect2(x + 4, 188, 46, 12), ink)
		draw_rect(Rect2(x, 204, 54, 60), Color("8c0d1a"))
		draw_rect(Rect2(x + 8, 192, 38, 8), Color("d6223a"))
		draw_rect(Rect2(x, 200, 54, 16), Color("d6223a"))
		draw_rect(Rect2(x + 12, 195, 30, 4), Color("f05468"))
		draw_rect(Rect2(x, 216, 54, 4), Color("5a0610"))
		for i in 5:
			draw_rect(Rect2(x + 5 + i * 11, 224, 4, 4), Color("ffd23f"))


## The huge wooden desk with a banker's lamp, a telephone and papers.
func _draw_desk() -> void:
	var ink := Color("1c0a06")
	draw_rect(Rect2(108, 232, 424, 34), ink)
	draw_rect(Rect2(124, 262, 392, 74), ink)
	draw_rect(Rect2(128, 262, 384, 70), Color("55231a"))
	draw_rect(Rect2(112, 236, 416, 26), Color("7a3a24"))
	draw_rect(Rect2(112, 236, 416, 4), Color("c0704a"))
	draw_rect(Rect2(112, 254, 416, 8), Color("9a4e30"))
	draw_rect(Rect2(112, 252, 416, 2), Color("e0b050"))
	for i in 9:  # grain of the wood
		draw_rect(Rect2(124 + i * 46, 242 + (i * 5) % 8, 28, 2), Color("93482c"))
	for panel in [[136, 110], [256, 126], [394, 110]]:
		var x: int = panel[0]
		var width: int = panel[1]
		draw_rect(Rect2(x, 270, width, 54), Color("8a4430"))
		draw_rect(Rect2(x + 4, 274, width - 4, 50), Color("3c160e"))
		draw_rect(Rect2(x + 4, 274, width - 8, 46), Color("6e3020"))
		draw_rect(Rect2(x + 16, 282, width - 32, 28), Color("5a2418"))
		draw_rect(Rect2(x + 16, 308, width - 32, 2), Color("a8603c"))
		draw_rect(Rect2(x + width / 2 - 10, 292, 20, 6), Color("e0b050"))
	# the banker's lamp
	draw_rect(Rect2(138, 202, 72, 42), Color("ffe29a", 0.1))
	draw_rect(Rect2(150, 208, 48, 16), ink)
	draw_rect(Rect2(154, 212, 40, 10), Color("1f7a52"))
	draw_rect(Rect2(158, 212, 28, 3), Color("4fc08a"))
	draw_rect(Rect2(154, 222, 40, 3), Color("fff0c0"))
	draw_rect(Rect2(172, 225, 4, 18), Color("e0b050"))
	draw_rect(Rect2(160, 241, 28, 5), Color("e0b050"))
	# the name plate and papers
	draw_rect(Rect2(288, 240, 64, 12), ink)
	draw_rect(Rect2(290, 242, 60, 8), Color("e0b050"))
	draw_rect(Rect2(300, 245, 40, 2), Color("6a4a18"))
	draw_rect(Rect2(212, 238, 36, 12), Color("eee8dc"))
	draw_rect(Rect2(217, 241, 24, 2), Color("8d8d99"))
	draw_rect(Rect2(217, 245, 18, 2), Color("8d8d99"))
	# the black telephone and a glass
	draw_rect(Rect2(446, 230, 44, 18), ink)
	draw_rect(Rect2(450, 234, 36, 12), Color("20202c"))
	draw_rect(Rect2(442, 222, 52, 8), Color("20202c"))
	draw_rect(Rect2(446, 224, 20, 2), Color("5a5a70"))
	draw_rect(Rect2(462, 237, 10, 6), Color("e8e4da"))
	draw_rect(Rect2(404, 232, 14, 18), Color("bfe8ff", 0.45))
	draw_rect(Rect2(406, 241, 10, 7), Color("d08a30"))
	draw_rect(Rect2(406, 234, 2, 12), Color(1, 1, 1, 0.6))


## A red axe held up high; grip is where the hand holds it. The file "tiles/axe.png"
## replaces the placeholder.
func _axe(grip: Vector2) -> void:
	var sprite := Art.texture("tiles/axe")
	if not sprite:
		Art.missing("tiles/axe")
	if sprite:
		draw_texture_rect(sprite, Rect2(grip - Vector2(48, 84), Vector2(96, 96)), false)
		return
	if not _axe_art:
		_axe_art = ImageTexture.create_from_image(_paint_axe())
	draw_texture_rect(_axe_art, Rect2(grip - Vector2(10, 30) * 3.0, _axe_art.get_size() * 3.0), false)


## 20x36 pixels: a wooden handle (columns 9..11) and a broad red head.
func _paint_axe() -> Image:
	var image := Image.create_empty(20, 36, false, Image.FORMAT_RGBA8)
	var ink := Color("120c1a")
	image.fill_rect(Rect2i(8, 2, 5, 34), ink)
	image.fill_rect(Rect2i(9, 3, 3, 32), Color("7a4c28"))
	image.fill_rect(Rect2i(9, 3, 1, 32), Color("a87440"))
	for y in [26, 29, 32]:  # the wrapped grip
		image.fill_rect(Rect2i(9, y, 3, 1), Color("3c2416"))
	for column in 8:  # the blade widens towards the edge
		var x := 1 + column
		var reach := 8 - (column + 1) * 5 / 8
		image.fill_rect(Rect2i(x, 9 - reach - 1, 1, reach * 2 + 2), ink)
		image.fill_rect(Rect2i(x, 9 - reach, 1, reach * 2), Color("ff5a5a") if column < 2 else Color("d00012"))
		image.fill_rect(Rect2i(x, 9 + reach - 2, 1, 2), Color("8c000c"))
	image.fill_rect(Rect2i(0, 1, 1, 16), ink)
	image.fill_rect(Rect2i(12, 5, 6, 9), ink)
	image.fill_rect(Rect2i(9, 6, 8, 7), Color("d00012"))
	image.fill_rect(Rect2i(9, 6, 8, 1), Color("ff5a5a"))
	image.fill_rect(Rect2i(9, 12, 8, 1), Color("8c000c"))
	return image
