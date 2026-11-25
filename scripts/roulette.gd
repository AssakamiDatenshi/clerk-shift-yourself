extends Control
## The hero writes to the boss and the roulette of fate spins.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Logic := preload("res://scripts/roulette_logic.gd")
const SPIN_SECONDS := 4.0
const TURNS := 5
const CENTER := Vector2(470, 190)
const RADIUS := 110.0
const COLORS := {"nothing": Color("2f9e6f"), "demote": Color("e0a526"), "fire": Color("c1121f")}

var share: Dictionary
var outcome := ""
var angle := 0.0
var final_angle := 0.0
var time := -1.0          # negative until the letter is sent
var last_tick := 0
var menu: VBoxContainer
var result_label: Label


func _ready() -> void:
	Sound.ambience("")
	share = Logic.chances(GameState.run)
	UI.label(self, Texts.t("roulette.title"), Vector2(0, 14), Vector2(640, 28), 20, Color("ff6b6b"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.rect(self, Vector2(30, 60), Vector2(270, 180), Color("f4f1e4"))
	UI.label(self, Texts.t("roulette.letter", {"name": GameState.run["name"], "position": GameState.position_name()}),
		Vector2(46, 76), Vector2(238, 150), 11, Color("1c1c24"))
	var percent := {}
	for sector in share:
		percent[sector] = roundi(share[sector] * 100.0)
	UI.label(self, Texts.t("roulette.chances", percent), Vector2(0, 318), Vector2(640, 16), 10, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	result_label = UI.label(self, "", Vector2(30, 248), Vector2(290, 40), 12, UI.ACCENT)
	_set_menu([{"text": Texts.t("roulette.spin"), "call": spin}])


func _set_menu(options: Array) -> void:
	if menu:
		menu.hide()
		menu.queue_free()
	menu = ChoiceMenu.new()
	add_child(menu)
	menu.position = Vector2(46, 280)
	menu.size = Vector2(250, 0)
	menu.setup(options, 13)


## The result is applied and saved at once, so quitting cannot reroll it.
func spin(roll: float = -1.0) -> void:
	if time >= 0.0:
		return
	if roll < 0.0:
		roll = randf()
	outcome = Logic.pick(GameState.run, roll)
	var from := 0.0
	for sector in Logic.SECTORS:
		if sector == outcome:
			break
		from += share[sector]
	var stop: float = from + share[outcome] * randf_range(0.15, 0.85)
	final_angle = TAU * (TURNS - stop)
	GameState.apply_fate(outcome)
	time = 0.0
	menu.hide()


func _process(delta: float) -> void:
	if time >= 0.0 and time < SPIN_SECONDS:
		time = minf(SPIN_SECONDS, time + delta)
		angle = final_angle * (1.0 - pow(1.0 - time / SPIN_SECONDS, 3.0))
		var tick := int(angle / (TAU / 12.0))
		if tick != last_tick:
			last_tick = tick
			Sound.play("tick")
		if time >= SPIN_SECONDS:
			_show_result()
	queue_redraw()


func _show_result() -> void:
	var key := "roulette.result_" + outcome
	if outcome == "demote" and GameState.run["fate_floor"]:
		key += "_intern"
	result_label.text = Texts.t(key)
	Sound.play("done" if outcome == "nothing" else "fail")
	if outcome == "fire":
		_set_menu([
			{"text": Texts.t("roulette.again"), "call": _restart},
			{"text": Texts.t("common.to_menu"), "call": func(): GameState.go("menu")}])
	else:
		_set_menu([{"text": Texts.t("morning.go"), "call": func(): GameState.go(GameState.after_morning())}])


## A new run from the very bottom with the same name.
func _restart() -> void:
	GameState.new_run(GameState.run["name"])
	SaveManager.save_run()
	GameState.go("loading")


func _draw() -> void:
	var start := -PI / 2.0 + angle
	var font := ThemeDB.fallback_font
	for sector in Logic.SECTORS:
		var sweep: float = share[sector] * TAU
		var points := PackedVector2Array([CENTER])
		for i in 33:
			points.append(CENTER + Vector2.from_angle(start + sweep * i / 32.0) * RADIUS)
		draw_colored_polygon(points, COLORS[sector])
		var middle := CENTER + Vector2.from_angle(start + sweep / 2.0) * RADIUS * 0.62
		draw_string_outline(font, middle + Vector2(-50, 4), Texts.t("roulette.sectors." + sector),
			HORIZONTAL_ALIGNMENT_CENTER, 100, 11, 5, Color.BLACK)
		draw_string(font, middle + Vector2(-50, 4), Texts.t("roulette.sectors." + sector),
			HORIZONTAL_ALIGNMENT_CENTER, 100, 11)
		start += sweep
	draw_arc(CENTER, RADIUS, 0.0, TAU, 64, Color("f4f1e4"), 3.0)
	draw_circle(CENTER, 8, Color("f4f1e4"))
	var tip := CENTER + Vector2(0, -RADIUS + 10)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -24), tip + Vector2(10, -24)]), Color.WHITE)
