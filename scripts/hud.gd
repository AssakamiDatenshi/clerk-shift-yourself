extends Control
## The top bar (reputation with the way to the next position and the lock of its ceiling,
## money, the watch, the time of day, suspicion), the panel on the right (name plate,
## clipboard of assignments, messages, hints) and short messages. Nothing covers the floor.
## With the "ui_animations" effect the bars glide, changes float up as numbers and gains
## flash. Also owns the reactions to events and the hints for a new player.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Layout := preload("res://scripts/layout.gd")
const Notepad := preload("res://scripts/notepad.gd")
const Feedback := preload("res://scripts/feedback.gd")
const Hints := preload("res://scripts/feedback_hints.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const WatchFace := preload("res://scripts/watch_face.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const DAY_WARNING := 0.2    # share of the day left when the clock starts blinking
const MONEY := Color("7dff9a")
const SUSPICION := Color("ff8a8a")
const NOON := 720           # game minutes where the words for the time of day change
const EVENING := 960
const SLOT_TOP := 253.0     # messages, hints and the note about the lock stand from here
const PANEL_X := 483.0
const PANEL_WIDTH := 154.0
const REP_POS := Vector2(27, 1)
const MONEY_POS := Vector2(242, 1)
const FOOD_BAR := Rect2(243, 15, 54, 5)
const FED := Color("9be36d")
const WATCH_AREA := Rect2(302, 1, 96, 22)

var office: Node
var rep_label: Label
var next_label: Label
var money_label: Label
var time_label: Label
var status_label: Label
var toast_label: Label
var toast_time := 0.0
var toast_age := 0.0  # seconds since the message came: it slides in and blinks only at first
var time := 0.0
var shown := {}             # values as drawn, gliding towards the real ones
var flash := {}             # name -> seconds left of the highlight after a change
var notepad: Control
var feedback: Control       # frames, shakes, sparks and floating numbers
var hints: Control          # what to do next
var _last := {}
var _toast_good := true
var _lock_label: Label      # what to buy while the reputation stands at its ceiling
var _lock_box := Rect2()
var _status_box := Rect2()
var _prompt_plate: Node2D
var _floor_label: Label      # gives its line of the name plate to the effects of the day
var _effects: Array = []     # what is active today, see day_effects.gd
var _note_due := false       # the effects are still to be spelled out in a message
var _stage := 0               # tiredness as it was last announced


func setup(owner_office: Node) -> void:
	office = owner_office
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var run: Dictionary = GameState.run
	var inner := PANEL_WIDTH - 10.0
	_one_line(UI.label(self, str(run["name"]), Vector2(PANEL_X + 5, 29), Vector2(0, 0), 11, UITheme.accent()), inner)
	_one_line(UI.label(self, Texts.t("hud.job_day", {"position": GameState.position_name(), "n": run["day"]}),
		Vector2(PANEL_X + 5, 40), Vector2(0, 0), 11, UITheme.TEXT), inner)
	_floor_label = UI.label(self, Texts.t("floors." + GameState.position_id()), Vector2(PANEL_X + 5, 51),
		Vector2(0, 0), 11, UITheme.DIM)
	_one_line(_floor_label, inner)
	_effects = DayEffects.active()
	_floor_label.visible = _effects.is_empty()
	_note_due = not _effects.is_empty()
	_stage = DayEffects.fatigue()
	rep_label = UI.label(self, "", REP_POS, Vector2(0, 0), 11)
	next_label = UI.label(self, "", Vector2(60, 1), Vector2(0, 0), 11, UITheme.DIM)
	money_label = UI.label(self, "", MONEY_POS, Vector2(0, 0), 11, MONEY)
	time_label = UI.label(self, "", Vector2(414, 6), Vector2(0, 0), 11)
	UI.label(self, Texts.t("hud.suspicion"), Vector2(504, 1), Vector2(0, 0), 11, SUSPICION)
	notepad = Notepad.new()
	add_child(notepad)
	notepad.position = Vector2(482, 66)
	notepad.setup(office)
	status_label = UI.label(self, "", Vector2(PANEL_X + 6, 320), Vector2(PANEL_WIDTH - 10, 36), 11, UITheme.DIM)
	_lock_label = UI.label(self, "", Vector2(PANEL_X + 6, SLOT_TOP + 3), Vector2(PANEL_WIDTH - 10, 60), 11,
		Color("ffd9b0"))
	toast_label = UI.label(self, "", Vector2(PANEL_X + 17, SLOT_TOP + 4), Vector2(PANEL_WIDTH - 21, 24), 11)
	hints = Hints.new()
	add_child(hints)
	hints.setup(office)
	feedback = Feedback.new()
	add_child(feedback)
	feedback.setup(office)
	_add_prompt_plate()
	shown = _real()


## Short coloured tags of what food, medicine and hunger do today.
func _draw_effects() -> void:
	var texts: Array = _effects.map(func(item):
		var text := Texts.t("hud.effect." + str(item["id"]))
		return text + Texts.t("hud.effect.boost") if item["good"] and item["strong"] else text)
	var wide := 0.0
	for text in texts:
		wide += Art.text_width(text)
	# the space left over is shared out between the tags
	var pad := clampf(floorf((PANEL_WIDTH - 6.0 - wide) / maxi(1, texts.size()) - 2.0), 2.0, 8.0)
	var x := PANEL_X + 3.0
	for i in texts.size():
		var item: Dictionary = _effects[i]
		var color := UITheme.GOOD if item["good"] else UITheme.BAD
		if not item["good"] and item["strong"] and _blink():
			color = UITheme.WARN
		var width: float = Art.text_width(texts[i]) + pad
		Art.patch(self, "ui/effect_tag", Rect2(x, 51, width, 11), 0, color)
		draw_string(Art.font(), Vector2(x + floorf(pad / 2.0), 60), texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			Art.FONT_SIZE, color.lightened(0.35))
		x += width + 2.0


## A label that is cut short rather than leaving its plate.
func _one_line(label: Label, width: float) -> void:
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.size = Vector2(width, 12)


## A plate behind the line about the action button, which the office writes over the floor.
func _add_prompt_plate() -> void:
	var prompt: Variant = office.get("prompt")
	if not prompt is Label or prompt.get_parent() == null:
		return
	_prompt_plate = DrawNode.make(prompt.get_parent(), _draw_prompt_plate)
	prompt.get_parent().move_child(_prompt_plate, prompt.get_index())
	tree_exiting.connect(_prompt_plate.queue_free)


func _draw_prompt_plate(ci: CanvasItem) -> void:
	var text: String = office.prompt.text
	if text.is_empty():
		return
	var width := ceilf(Art.text_width(text) / 2.0) * 2.0 + 20.0
	UITheme.plate(ci, Rect2(Layout.VIEW.get_center().x - width / 2.0, 339, width, 18), UITheme.accent())


func toast(text: String, good: bool = true) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", Color("c8ffd6") if good else Color("ffc4c4"))
	toast_label.size = Vector2(PANEL_WIDTH - 21, UI.text_height(text, PANEL_WIDTH - 21))
	_toast_good = good
	toast_age = 0.0
	# long messages stay a little longer
	toast_time = 3.0 + clampf((text.length() - 50) * 0.03, 0.0, 2.0)


func _real() -> Dictionary:
	return {"rep": float(GameState.run["rep"]), "money": float(GameState.run["money"]),
		"progress": GameState.progress(), "day": 1.0 - office.day_part(),
		"suspicion": float(GameState.run["suspicion"]) / Balance.SUSPICION_MAX,
		"satiety": DayEffects.satiety() / Balance.SATIETY_MAX}


func _blink() -> bool:
	return Effects.on("ui_animations") and int(time * 5.0) % 2 == 0


func _process(delta: float) -> void:
	time += delta
	toast_time -= delta
	toast_age += delta
	# once, after the first message of the day: what is active today, in words
	if _note_due and toast_time <= 0.0 and time > 0.2:
		_note_due = false
		var names: Array = _effects.map(func(item): return Texts.t("hud.effect_long." + str(item["id"])))
		toast(Texts.t("hud.effects_note", {"list": ", ".join(names)}),
			_effects.all(func(item): return item["good"]))
		toast_time += 2.0
	_watch_hunger()
	var real := _real()
	var glide := 1.0 - exp(-delta * 7.0)
	for key in real:
		if not Effects.on("ui_animations"):
			shown[key] = real[key]
		else:
			shown[key] = lerpf(shown[key], real[key], glide)
			if absf(shown[key] - real[key]) < (0.5 if key in ["rep", "money"] else 0.002):
				shown[key] = real[key]
	for key in ["rep", "money", "suspicion"]:
		if _last.has(key) and _last[key] != real[key]:
			flash[key] = [0.8, real[key] > _last[key]]
			_float_change(key, real[key] - _last[key])
		_last[key] = real[key]
		if flash.has(key):
			flash[key][0] -= delta
	_update_reputation()
	_tint(money_label, "money", MONEY)
	money_label.position = MONEY_POS + _hop("money")
	money_label.text = Texts.t("hud.money", {"n": roundi(shown["money"])})
	_update_daytime(real["day"])
	_update_panel()
	queue_redraw()
	if _prompt_plate:
		_prompt_plate.queue_redraw()


## The tags follow the hunger of the moment; a new stage of it is said out loud.
func _watch_hunger() -> void:
	var now := DayEffects.active()
	if now != _effects:
		_effects = now
		_floor_label.visible = _effects.is_empty()
	var stage := DayEffects.fatigue()
	if stage > _stage:
		toast(str(Texts.raw("hud.hunger")[stage - 1]), false)
		Sound.play("fail")
	_stage = stage


func _update_reputation() -> void:
	_tint(rep_label, "rep", UITheme.TEXT)
	rep_label.position = REP_POS + _hop("rep")
	rep_label.text = str(roundi(shown["rep"]))
	var color := UITheme.DIM
	if GameState.is_top():
		next_label.text = Texts.t("hud.top")
		color = UITheme.GOLD
	elif Wardrobe.capped():
		var kinds: Array = Wardrobe.missing().map(func(kind): return Texts.t("lock.kind_" + kind))
		next_label.text = Texts.t("lock.top_bar", {"list": ", ".join(kinds)})
		color = Color.WHITE if _blink() else UITheme.WARN
	elif GameState.can_promote():
		next_label.text = Texts.t("hud.promotion_ready")
		color = UITheme.TEXT if _blink() else UITheme.GOLD
	else:
		next_label.text = Texts.t("hud.to_next", {"s": GameState.position_name(GameState.level() + 1),
			"left": maxi(0, GameState.threshold(GameState.level() + 1) - int(GameState.run["rep"]))})
	next_label.add_theme_color_override("font_color", color)
	# right-aligned against the end of the bar
	next_label.position = Vector2(223.0 - Art.text_width(next_label.text), 1)


## Morning, day or evening; the lunch hour is named only to somebody who wears a watch.
func _update_daytime(day_left: float) -> void:
	var minutes: int = office.clock()
	var word := "morning" if minutes < NOON else "day" if minutes < EVENING else "evening"
	if Wardrobe.has_watch() and office.lunch.is_open(minutes) and not office.lunch.eaten:
		word = "lunch"
	time_label.set_meta("word", word)
	time_label.text = Texts.t("daytime." + word)
	var color := UITheme.TEXT
	if word == "lunch":
		color = UITheme.GOLD if _blink() else UITheme.WARN
	elif day_left < DAY_WARNING and _blink():
		color = UITheme.BAD
	time_label.add_theme_color_override("font_color", color)


## The bottom of the panel: the day's notes at the very bottom, above them a fresh message,
## otherwise the hint of the moment, otherwise what the position still asks for.
func _update_panel() -> void:
	status_label.text = office.status_text()
	var height := 0.0 if status_label.text.is_empty() \
		else UI.text_height(status_label.text, PANEL_WIDTH - 10)
	status_label.position.y = 355.0 - height
	status_label.size.y = height
	_status_box = Rect2() if height == 0.0 else Rect2(PANEL_X, 352.0 - height, PANEL_WIDTH, height + 6.0)
	var speaking := toast_time > 0.0
	toast_label.visible = speaking
	var slide := 0.0
	if Effects.on("ui_animations"):
		slide = roundf(30.0 * pow(clampf(1.0 - toast_age * 4.0, 0.0, 1.0), 2.0))
	toast_label.position.x = PANEL_X + 17.0 + slide
	# a long message takes the place of the notes below it
	if speaking and _status_box.size.y > 0.0 and SLOT_TOP + toast_label.size.y + 8.0 > _status_box.position.y:
		_status_box = Rect2()
	status_label.visible = _status_box.size.y > 0.0
	hints.visible = not speaking
	var lock := ""
	if not speaking and hints.current == "" and Wardrobe.capped():
		var parts: Array = Wardrobe.missing().map(func(kind): return "• " + Wardrobe.need_text(kind))
		lock = Texts.t("lock.panel") + "\n" + "\n".join(parts)
	_lock_label.visible = lock != ""
	_lock_box = Rect2()
	if lock != "":
		_lock_label.text = lock
		var room := (_status_box.position.y if _status_box.size.y > 0.0 else 358.0) - SLOT_TOP - 4.0
		_lock_label.max_lines_visible = maxi(1, int((room - 4.0) / 12.0))
		_lock_label.size = Vector2(PANEL_WIDTH - 10, minf(room - 4.0, UI.text_height(lock, PANEL_WIDTH - 10)))
		_lock_box = Rect2(PANEL_X, SLOT_TOP, PANEL_WIDTH, _lock_label.size.y + 7.0)


## "+9" under the reputation, "+$12" under the money, "+15" under the suspicion bar.
func _float_change(key: String, change: float) -> void:
	var up := change > 0.0
	var sign_text := "+" if up else "-"
	match key:
		"rep":
			feedback.float_number("%+d" % roundi(change), Vector2(32, 27), UITheme.GOLD if up else UITheme.BAD)
		"money":
			feedback.float_number(sign_text + Texts.t("hud.money", {"n": absi(roundi(change))}),
				Vector2(242, 27), MONEY if up else UITheme.BAD)
		"suspicion":
			# more suspicion is bad news
			feedback.float_number("%+d" % roundi(change * Balance.SUSPICION_MAX), Vector2(606, 27),
				UITheme.BAD if up else MONEY)


## How full the hero is: green, then orange, then blinking red.
func _draw_satiety() -> void:
	var stage := DayEffects.fatigue()
	var color := FED if stage == 0 else UITheme.WARN if stage == 1 else UITheme.BAD
	if stage >= 2 and _blink():
		color = Color.WHITE
	Icons.draw(self, "fork", Vector2(231, 13), color)
	UITheme.bar(self, FOOD_BAR, shown["satiety"], color, 6)


## A gain makes the number jump, a loss makes it tremble.
func _hop(key: String) -> Vector2:
	if not Effects.on("ui_animations") or not flash.has(key) or flash[key][0] <= 0.5:
		return Vector2.ZERO
	var part: float = (flash[key][0] - 0.5) / 0.3
	if flash[key][1]:
		return Vector2(0, -roundf(sin(part * PI) * 2.0))
	return Vector2(roundf(sin(part * TAU * 3.0) * 2.0), 0)


func _tint(label_node: Label, key: String, base: Color) -> void:
	var color := base
	if Effects.on("ui_animations") and flash.has(key) and flash[key][0] > 0.0:
		var good: bool = flash[key][1] != (key == "suspicion")
		color = base.lerp(UITheme.GOLD if good else UITheme.BAD, flash[key][0] / 0.8)
	label_node.add_theme_color_override("font_color", color)


## A gliding bar that also shows the piece being won (white) or lost (red).
func _scale(bar: Rect2, key: String, real: float, color: Color) -> void:
	var drawn: float = shown[key]
	UITheme.bar(self, bar, drawn, color, 12)
	var from := roundf(bar.size.x * clampf(minf(drawn, real), 0.0, 1.0))
	var to := roundf(bar.size.x * clampf(maxf(drawn, real), 0.0, 1.0))
	if to > from:
		draw_rect(Rect2(bar.position + Vector2(from, 0), Vector2(to - from, bar.size.y)),
			Color.WHITE if real > drawn else UITheme.BAD)


func _draw() -> void:
	var accent := UITheme.accent()
	# the top bar and the panel
	Art.blit(self, "ui/hud_top_" + UITheme.theme_name(), Vector2.ZERO)
	Art.blit(self, "ui/hud_panel_" + UITheme.theme_name(), Vector2(640 - Layout.PANEL, Layout.TOP))
	UITheme.plate(self, Rect2(PANEL_X, 27, PANEL_WIDTH, 36))
	if not _effects.is_empty():
		_draw_effects()
	var real := _real()
	# reputation: the way to the next position and the lock of its ceiling
	var capped := Wardrobe.capped()
	Icons.draw(self, "star", Vector2(4, 3) + _hop("rep"), UITheme.GOLD, 2)
	var bar := Rect2(28, 15, 194, 5)
	_scale(bar, "progress", real["progress"], UITheme.WARN if capped else accent)
	if GameState.can_promote() and _blink():
		draw_rect(bar.grow(2), UITheme.GOLD, false, 1.0)
	if not Wardrobe.missing().is_empty():
		var at := Vector2(213, 11)
		UITheme.plate(self, Rect2(at - Vector2(2, 1), Vector2(13, 12)),
			UITheme.WARN if capped else Color("6a6680"))
		Icons.draw(self, "lock", at, (Color.WHITE if _blink() else UITheme.WARN) if capped else Color("8d89a4"), 1, false)
	Icons.draw(self, "coin", Vector2(231, 2) + _hop("money"), MONEY)
	_draw_satiety()
	# the watch, or a plain gauge of the day without one
	WatchFace.draw(self, WATCH_AREA, Wardrobe.equipped("watch"), office.clock(), shown["day"])
	if shown["day"] < DAY_WARNING and _blink():
		draw_rect(WATCH_AREA.grow(0.5), UITheme.BAD, false, 1.0)
	var word: String = time_label.get_meta("word", "morning")
	var icon: String = {"morning": "sunrise", "day": "sun", "evening": "moon", "lunch": "fork"}[word]
	var tone := Color("b9ccff") if word == "evening" else UITheme.GOLD if word == "day" else Color("ffab5c")
	Icons.draw(self, icon, Vector2(403, 7), tone)
	# suspicion
	var heat: bool = shown["suspicion"] > 0.7 and _blink()
	Icons.draw(self, "eye", Vector2(482, 3), UITheme.WARN if heat else SUSPICION, 2)
	_scale(Rect2(505, 15, 130, 5), "suspicion", real["suspicion"], UITheme.WARN if heat else Color("e63946"))
	# the bottom of the panel
	if _status_box.size.y > 0.0:
		UITheme.plate(self, _status_box, Color(accent, 0.35))
	if _lock_box.size.y > 0.0:
		UITheme.plate(self, _lock_box, UITheme.WARN)
	if toast_time > 0.0:
		var box := Rect2(toast_label.position.x - 17.0, SLOT_TOP, PANEL_WIDTH, toast_label.size.y + 8.0)
		var edge := UITheme.GOOD if _toast_good else UITheme.BAD
		UITheme.plate(self, box, Color.WHITE if _blink() and toast_age < 0.6 else edge,
			Color("143222") if _toast_good else Color("3a141c"))
		Icons.draw(self, "check" if _toast_good else "warn", box.position + Vector2(4, 5), edge)
