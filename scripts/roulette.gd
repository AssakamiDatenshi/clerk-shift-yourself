extends Control
## A letter from the boss, then the wheel of fate: it shows every sector, how likely each is
## and what made it so, and spins.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Logic := preload("res://scripts/roulette_logic.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const SPIN_SECONDS := 4.0
const TURNS := 5
const CENTER := Vector2(502, 178)
const RADIUS := 100.0
const LEFT_WIDTH := 346.0    # the explanation, left of the wheel
const LABEL_SWEEP := 0.5     # narrower sectors (radians) have no name on the wheel
const PAPER := Rect2(120, 58, 400, 222)
const COLORS := {"nothing": Color("2f9e6f"), "demote": Color("d59a1e"), "fire": Color("c1121f"),
	"promote": Color("3f7fd8")}

var share: Dictionary
var reason := "routine"    # read before the letter is consumed
var outcome := ""
var angle := 0.0
var final_angle := 0.0
var time := -1.0          # negative until the wheel is started
var last_tick := 0
var clock := 0.0
var flash := 0.0          # after the result
var wobble := 0.0         # the pointer kicks on every tick
var at_wheel := false     # the letter has been read
var menu: VBoxContainer
var result_label: Label
var letter: Control       # the first page, gone once the wheel is shown


func _ready() -> void:
	Sound.ambience("")
	share = Logic.chances(GameState.run)
	reason = str((GameState.run["letter"] as Dictionary).get("reason", "routine"))
	_show_letter()
	Sound.play("paper")


## The letter lies in the middle of the desk.
func _show_letter() -> void:
	letter = Control.new()
	letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(letter)
	var head := UI.label(letter, Texts.t("letter.title"), Vector2(0, 10), Vector2(640, 24), 20, UITheme.BAD,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(head)
	var intro := UI.label(letter, Texts.t("roulette.intro"), Vector2(20, 40), Vector2(600, 12), 11, UITheme.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(intro)
	var sheet: Node2D = DrawNode.make(letter, _draw_paper)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letter.add_child(page)
	var body := Texts.t("letter.reasons." + reason,
		{"name": GameState.run["name"], "position": GameState.position_name()})
	var inner := PAPER.size.x - 60.0
	UI.label(page, Texts.t("letter_screen.from"), PAPER.position + Vector2(30, 34), Vector2(inner, 12), 11,
		Color("7a6a8c"))
	UI.label(page, body, PAPER.position + Vector2(30, 66), Vector2(inner, UI.text_height(body, inner) + 4.0), 11,
		UITheme.INK)
	UI.label(page, Texts.t("letter_screen.sign"), PAPER.position + Vector2(30, 176), Vector2(inner, 12), 11,
		UITheme.INK)
	if Effects.on("transitions"):
		for part in [sheet, page]:
			var home: Vector2 = part.position
			part.position = home + Vector2(0, 300)
			var tween := create_tween()
			tween.tween_property(part, "position", home, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_set_menu([{"text": Texts.t("letter_screen.next"), "call": show_wheel}])


func _draw_paper(ci: CanvasItem) -> void:
	if Art.blit(ci, "screens/letter_paper", PAPER.position):
		return
	ci.draw_rect(Rect2(PAPER.position + Vector2(6, 8), PAPER.size), Color(0, 0, 0, 0.45))
	ci.draw_rect(PAPER.grow(1), UITheme.OUTLINE)
	ci.draw_rect(PAPER, UITheme.PAPER)
	ci.draw_rect(Rect2(PAPER.position + Vector2(0, 14), Vector2(PAPER.size.x, 8)), Color("b8243c"))
	ci.draw_rect(Rect2(PAPER.position + Vector2(0, 24), Vector2(PAPER.size.x, 2)), Color("e0a526"))
	for i in 7:  # ruled lines
		ci.draw_rect(Rect2(PAPER.position + Vector2(30, 80 + i * 13), Vector2(PAPER.size.x - 60, 1)),
			Color(0.35, 0.3, 0.5, 0.14))
	Icons.draw(ci, "mail", PAPER.position + Vector2(PAPER.size.x - 58, 36), Color("b8243c"), 3, false)
	# the red stamp of the office
	var stamp := PAPER.position + Vector2(PAPER.size.x - 72, 168)
	ci.draw_arc(stamp, 30, 0.0, TAU, 40, Color("b8243c", 0.8), 2.0)
	ci.draw_arc(stamp, 23, 0.0, TAU, 32, Color("b8243c", 0.6), 1.0)
	Icons.draw(ci, "star", stamp - Vector2(13, 13), Color("b8243c", 0.8), 3, false)


## The second page: the wheel and what its sectors mean.
func show_wheel() -> void:
	if at_wheel:
		return
	at_wheel = true
	letter.hide()
	var head := UI.label(self, Texts.t("roulette.title"), Vector2(0, 6), Vector2(640, 24), 20, UITheme.BAD,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(head)
	UI.window(self, Vector2(8, 34), Vector2(LEFT_WIDTH + 26, 248))
	_explain()
	result_label = UI.label(self, "", Vector2(10, 288), Vector2(620, 24), 11, UITheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(result_label)
	_set_menu([{"text": Texts.t("roulette.spin"), "call": spin}])
	queue_redraw()


## The sectors: how likely each is, what it means and what made it bigger.
func _explain() -> void:
	var why := Texts.t("roulette.why")
	var why_height := UI.text_height(why, LEFT_WIDTH)
	UI.label(self, why, Vector2(20, 40), Vector2(LEFT_WIDTH, why_height), 11, UITheme.DIM)
	var values: Dictionary = (GameState.run["counters"] as Dictionary).duplicate()
	values["card"] = GameState.card_points()
	values["suit"] = Wardrobe.tier("suit")
	var percent := Logic.percents(share)
	var heads: Array = []
	var notes: Array = []
	var total := 0.0
	for sector in Logic.SECTORS:
		var key: String = "roulette.legend." + sector
		if sector == "demote" and GameState.level() == 0:
			key += "_intern"
		if sector == "promote" and GameState.is_top():
			key += "_top"
		heads.append(Texts.t(key, {"p": percent[sector]}))
		notes.append(Texts.t("roulette.reasons." + sector, values))
		total += UI.text_height(heads.back(), LEFT_WIDTH - 10) + UI.text_height(notes.back(), LEFT_WIDTH - 10) + 1.0
	var y := 46.0 + why_height
	var gap := clampf(floorf((276.0 - y - total) / Logic.SECTORS.size()), 2.0, 9.0)
	for i in Logic.SECTORS.size():
		var color: Color = COLORS[Logic.SECTORS[i]]
		var head_height := UI.text_height(heads[i], LEFT_WIDTH - 10)
		var note_height := UI.text_height(notes[i], LEFT_WIDTH - 10)
		var stripe := UI.rect(self, Vector2(18, y), Vector2(4, head_height + note_height + 1), color)
		var head := UI.label(self, heads[i], Vector2(28, y), Vector2(LEFT_WIDTH - 10, head_height), 11,
			color.lightened(0.45))
		var note := UI.label(self, notes[i], Vector2(28, y + head_height + 1), Vector2(LEFT_WIDTH - 10, note_height),
			11, UITheme.DIM)
		for part in [stripe, head, note]:
			UI.slide_in(part, 0.05 + i * 0.07, Vector2(-24, 0))
		y += head_height + note_height + 1.0 + gap


func _set_menu(options: Array) -> void:
	if menu:
		menu.hide()
		menu.queue_free()
	menu = ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	var height := options.size() * 17.0 + options.size()
	menu.position = Vector2(150, minf(318.0, 358.0 - height))
	menu.size = Vector2(340, 0)
	menu.setup(options, 11, 6)


## The result is applied and saved at once, so quitting cannot reroll it.
func spin(roll: float = -1.0) -> void:
	if time >= 0.0:
		return
	show_wheel()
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
	Sound.play("promotion" if outcome == "promote" else "done" if outcome == "nothing" else "fail")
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


## The dark desk behind the letter and the wheel.
func _draw_backdrop() -> void:
	if not Art.blit(self, "screens/desk", Vector2.ZERO):
		draw_rect(Rect2(0, 0, 640, 360), Color("150b22"))
		for i in 9:
			draw_rect(Rect2(0, 200 + i * 18, 640, 1 + i / 3), Color(1.0, 0.3, 0.55, 0.05 + i * 0.008))
	var light := Vector2(320, 170) if not at_wheel else CENTER
	if Effects.on("lights") and not Art.blit(self, "screens/desk_light", light):
		for ring in 5:
			draw_circle(light, 190 - ring * 30, Color(0.6, 0.35, 0.8, 0.035))


func _draw() -> void:
	_draw_backdrop()
	if not at_wheel:
		return
	var start := -PI / 2.0 + angle
	var shake := Vector2.ZERO
	if flash > 0.0 and Effects.on("transitions"):
		draw_rect(Rect2(0, 0, 640, 360), Color(COLORS[outcome], flash * 0.45))
		if outcome in ["demote", "fire"]:
			shake = Vector2(sin(flash * 70.0), cos(flash * 55.0)) * flash * 7.0
	draw_set_transform(shake.round())
	if Effects.on("lights") and not Art.blit(self, "screens/wheel_glow", CENTER):
		for ring in 4:
			draw_circle(CENTER, RADIUS + 22 - ring * 4, Color(1.0, 0.4, 0.5, 0.045))
	if not Art.blit(self, "screens/wheel_back", CENTER):
		draw_circle(CENTER + Vector2(3, 5), RADIUS + 13, Color(0, 0, 0, 0.45))
		draw_circle(CENTER, RADIUS + 13, Color("3a2440"))
	for sector in Logic.SECTORS:
		var sweep: float = share[sector] * TAU
		if sweep < 0.001:
			continue  # an impossible sector has no slice
		var points := PackedVector2Array([CENTER])
		for i in 33:
			points.append(CENTER + Vector2.from_angle(start + sweep * i / 32.0) * RADIUS)
		draw_colored_polygon(points, COLORS[sector])
		draw_line(CENTER, CENTER + Vector2.from_angle(start) * RADIUS, Color("f4f1e4", 0.8), 1.0)
		start += sweep
	Art.blit(self, "screens/wheel_gloss", CENTER)
	# names over all slices, so that no neighbour paints over them
	start = -PI / 2.0 + angle
	for sector in Logic.SECTORS:
		var sweep: float = share[sector] * TAU
		if sweep >= LABEL_SWEEP:
			var middle := CENTER + Vector2.from_angle(start + sweep / 2.0) * RADIUS * 0.62
			Art.draw_text(self, middle + Vector2(-60, 4), Texts.t("roulette.sectors." + sector), 120, Color.WHITE)
		start += sweep
	if not Art.blit(self, "screens/wheel_rim", CENTER):
		draw_arc(CENTER, RADIUS, 0.0, TAU, 64, Color("f4f1e4"), 3.0)
	for i in 24:  # lamps running round the rim
		var lit := Effects.on("ui_animations") \
			and (i + int(clock * (14.0 if time >= 0.0 and time < SPIN_SECONDS else 4.0))) % 3 == 0
		var lamp := CENTER + Vector2.from_angle(i * TAU / 24.0) * (RADIUS + 8)
		if not Art.blit(self, "screens/wheel_lamp", lamp.round(), 1 if lit else 0):
			draw_circle(lamp, 3, Color("fff2a0") if lit else Color("8a6438"))
	if not Art.blit(self, "screens/wheel_hub", CENTER):
		draw_circle(CENTER, 11, Color("f4f1e4"))
		Icons.draw(self, "star", CENTER - Vector2(4, 4), Color("d59a1e"), 1, false)
	var tip := CENTER + Vector2(0, -RADIUS + 10)
	var kick := wobble * 6.0 if Effects.on("ui_animations") else 0.0
	if not Art.blit(self, "screens/wheel_pointer", tip, clampi(roundi(kick / 3.0), 0, 2)):
		var arrow := PackedVector2Array([tip, tip + Vector2(-10 - kick, -24), tip + Vector2(10 - kick, -24)])
		draw_colored_polygon(arrow, Color.WHITE)
		draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), UITheme.OUTLINE, 1.0)
	draw_set_transform(Vector2.ZERO)
