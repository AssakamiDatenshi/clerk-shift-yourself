extends Control
## The hero writes to the boss and the roulette of fate spins.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Logic := preload("res://scripts/roulette_logic.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const SPIN_SECONDS := 4.0
const TURNS := 5
const CENTER := Vector2(502, 174)
const RADIUS := 100.0
const LEFT_WIDTH := 346.0    # the letter and the explanation, left of the wheel
const LABEL_SWEEP := 0.5     # narrower sectors (radians) have no name on the wheel
const COLORS := {"nothing": Color("2f9e6f"), "demote": Color("e0a526"), "fire": Color("c1121f")}

var share: Dictionary
var outcome := ""
var angle := 0.0
var final_angle := 0.0
var time := -1.0          # negative until the letter is sent
var last_tick := 0
var clock := 0.0
var flash := 0.0          # after the result
var wobble := 0.0         # the pointer kicks on every tick
var menu: VBoxContainer
var result_label: Label


func _ready() -> void:
	Sound.ambience("")
	share = Logic.chances(GameState.run)
	UI.label(self, Texts.t("roulette.title"), Vector2(0, 6), Vector2(640, 26), 20, Color("ff6b6b"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("roulette.intro"), Vector2(10, 34), Vector2(620, 14), 11, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	var paper := UI.rect(self, Vector2(14, 56), Vector2(LEFT_WIDTH, 52), Color("f4f1e4"))
	UI.label(paper, Texts.t("roulette.letter", {"name": GameState.run["name"], "position": GameState.position_name()}),
		Vector2(10, 8), Vector2(LEFT_WIDTH - 20, 36), 11, Color("1c1c24"))
	UI.slide_in(paper, 0.1, Vector2(-380, 0))
	_explain()
	result_label = UI.label(self, "", Vector2(10, 288), Vector2(620, 14), 11, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_set_menu([{"text": Texts.t("roulette.spin"), "call": spin}])


## The three sectors: how likely each is, what it means and what made it bigger.
func _explain() -> void:
	UI.label(self, Texts.t("roulette.why"), Vector2(14, 116), Vector2(LEFT_WIDTH, 14), 11, UI.DIM)
	var values: Dictionary = (GameState.run["counters"] as Dictionary).duplicate()
	values["card"] = GameState.card_points()
	values["suit"] = Wardrobe.tier("suit")
	var y := 134.0
	var percent := Logic.percents(share)
	for sector in Logic.SECTORS:
		var key: String = "roulette.legend." + sector
		if sector == "demote" and GameState.level() == 0:
			key += "_intern"
		var head := Texts.t(key, {"p": percent[sector]})
		var reasons := Texts.t("roulette.reasons." + sector, values)
		var head_height := UI.text_height(head, LEFT_WIDTH - 10)
		var reasons_height := UI.text_height(reasons, LEFT_WIDTH - 10)
		UI.rect(self, Vector2(14, y), Vector2(4, head_height + reasons_height + 1), COLORS[sector])
		UI.label(self, head, Vector2(24, y), Vector2(LEFT_WIDTH - 10, head_height), 11,
			(COLORS[sector] as Color).lightened(0.35))
		UI.label(self, reasons, Vector2(24, y + head_height + 1), Vector2(LEFT_WIDTH - 10, reasons_height), 11, UI.DIM)
		y += head_height + reasons_height + 9.0


func _set_menu(options: Array) -> void:
	if menu:
		menu.hide()
		menu.queue_free()
	menu = ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(150, 305)
	menu.size = Vector2(340, 0)
	menu.setup(options, 15)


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
	clock += delta
	flash = maxf(0.0, flash - delta)
	wobble = maxf(0.0, wobble - delta * 6.0)
	if time >= 0.0 and time < SPIN_SECONDS:
		time = minf(SPIN_SECONDS, time + delta)
		angle = final_angle * (1.0 - pow(1.0 - time / SPIN_SECONDS, 3.0))
		var tick := int(angle / (TAU / 12.0))
		if tick != last_tick:
			last_tick = tick
			Sound.play("tick")
			wobble = 1.0
		if time >= SPIN_SECONDS:
			_show_result()
	queue_redraw()


func _show_result() -> void:
	var key := "roulette.result_" + outcome
	if outcome == "demote" and GameState.run["fate_floor"]:
		key += "_intern"
	result_label.text = Texts.t(key, {"n": int(GameState.run["suspicion"])})
	Sound.play("done" if outcome == "nothing" else "fail")
	flash = 0.8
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
	draw_rect(Rect2(0, 0, 640, 360), Color("140a20"))
	var shake := Vector2.ZERO
	if flash > 0.0 and Effects.on("transitions"):
		draw_rect(Rect2(0, 0, 640, 360), Color(COLORS[outcome], flash * 0.45))
		if outcome != "nothing":
			shake = Vector2(sin(flash * 70.0), cos(flash * 55.0)) * flash * 7.0
	draw_set_transform(shake.round())
	if Effects.on("lights"):
		for ring in 4:
			draw_circle(CENTER, RADIUS + 22 - ring * 4, Color(1.0, 0.4, 0.5, 0.045))
	for sector in Logic.SECTORS:
		var sweep: float = share[sector] * TAU
		var points := PackedVector2Array([CENTER])
		for i in 33:
			points.append(CENTER + Vector2.from_angle(start + sweep * i / 32.0) * RADIUS)
		draw_colored_polygon(points, COLORS[sector])
		if sweep >= LABEL_SWEEP:
			var middle := CENTER + Vector2.from_angle(start + sweep / 2.0) * RADIUS * 0.62
			Art.draw_text(self, middle + Vector2(-60, 4), Texts.t("roulette.sectors." + sector), 120, Color.WHITE)
		start += sweep
	draw_arc(CENTER, RADIUS, 0.0, TAU, 64, Color("f4f1e4"), 3.0)
	if Effects.on("ui_animations"):  # lamps running round the rim
		for i in 24:
			var lit := (i + int(clock * (14.0 if time >= 0.0 and time < SPIN_SECONDS else 4.0))) % 3 == 0
			draw_circle(CENTER + Vector2.from_angle(i * TAU / 24.0) * (RADIUS + 8), 3,
				Color("fff2a0") if lit else Color("6a4a30"))
	draw_circle(CENTER, 8, Color("f4f1e4"))
	var tip := CENTER + Vector2(0, -RADIUS + 10)
	var kick := wobble * 6.0 if Effects.on("ui_animations") else 0.0
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10 - kick, -24), tip + Vector2(10 - kick, -24)]),
		Color.WHITE)
	draw_set_transform(Vector2.ZERO)
