extends "res://scripts/activities/activity.gd"
## A report at the computer: first type the text (arrows in order), then enter a figure
## digit by digit and send it.

var sequence: Array = []
var figure: Array = []   # digits to enter
var entered: Array = []
var cursor := 0
var typing := true
var _typed := ""


func setup() -> void:
	var keys := int(Balance.REPORT_KEYS[level])
	total = keys + 1
	for _i in keys:
		sequence.append(ARROWS.keys().pick_random())
	for _i in int(Balance.REPORT_DIGITS[level]):
		figure.append(randi_range(1, 9))
		entered.append(0)


func title() -> String:
	if typing:
		return Texts.t("work.game.report.title_type", {"a": count, "b": sequence.size()})
	return Texts.t("work.game.report.title_data")


func note() -> String:
	return Texts.t("work.game.report.note_type" if typing else "work.game.report.note_data")


func press(action: String) -> void:
	if typing:
		if not ARROWS.has(action):
			return
		_typed = ARROWS[action]
		spot = Vector2(124, 196)
		if sequence[count] == action:
			advance("type")
			typing = count < sequence.size()
		else:
			mistake(Balance.REPORT_MISTAKE_COST, Balance.REPORT_MISTAKE_PENALTY)
		return
	match action:
		"move_up":
			entered[cursor] = (entered[cursor] + 1) % 10
			Sound.play("type")
		"move_down":
			entered[cursor] = (entered[cursor] + 9) % 10
			Sound.play("type")
		"move_left":
			cursor = maxi(0, cursor - 1)
			Sound.play("tick")
		"move_right":
			cursor = mini(figure.size() - 1, cursor + 1)
			Sound.play("tick")
		"action":
			spot = Vector2(240, 220)
			var wrong := 0
			for i in figure.size():
				wrong += int(entered[i] != figure[i])
			if wrong > 0:
				spoil(wrong * Balance.REPORT_DIGIT_COST)   # a sent report cannot be taken back
			else:
				advance("done")


func hint() -> String:
	if typing:
		return sequence[count]
	if entered[cursor] != figure[cursor]:
		return "move_up" if posmod(figure[cursor] - entered[cursor], 10) <= 5 else "move_down"
	for i in figure.size():
		if entered[i] != figure[i]:
			return "move_right" if i > cursor else "move_left"
	return "action"


func draw() -> void:
	# the green screen of the computer
	if not pic("report_monitor", Vector2(70, 118)):
		box(Rect2(70, 118, 340, 146), Color("9b988c"))
		box(Rect2(78, 124, 324, 134), Color("0d2417"))
	if typing:
		var shake: float = window.tremble() if window.answer_part() > 0.0 and not window.flash_good else 0.0
		for line in 3:
			var length := 290.0 if line < 2 else 120.0
			var filled := clampf(float(count) / sequence.size() * 3.0 - line, 0.0, 1.0)
			var typed := Rect2(96, 138 + line * 9, roundf(length * filled), 3)
			if not patch("report_line", typed, 0, Color(1, 1, 1, 0.6)):
				box(typed, Color(GOOD, 0.6))
		for i in mini(6, sequence.size() - count):
			var key: String = sequence[count + i]
			var at := Vector2(124 + i * 46 + (shake if i == 0 else 0.0), 210)
			key_cap(at, ARROWS[key], i == 0, 30)
		if window.answer_part() > 0.0 and window.flash_good and Effects.on("ui_animations"):
			# the typed arrow flies up from the line
			text(Vector2(104, 196 - roundf(14.0 * (1.0 - window.answer_part()))), _typed, 40,
				Color(GOOD, window.answer_part()), 15)
		return
	var left := roundf(240.0 - figure.size() * 20.0)
	text(Vector2(78, 140), Texts.t("work.game.report.source"), 324, Color(GOOD, 0.75))
	var source := ""
	for digit in figure:
		source += "%d " % digit
	text(Vector2(78, 168), source.strip_edges(), 324, GOLD, 15)
	text(Vector2(78, 188), Texts.t("work.game.report.entry"), 324, Color(GOOD, 0.75))
	for i in figure.size():
		var cell := Rect2(left + i * 40 + 4, 204, 32, 38)
		if not pic("report_cell", cell.position, 1 if i == cursor else 0):
			box(cell, Color("173d28"))
			if i == cursor:
				frame_box(cell, GOLD)
		if i == cursor:
			if not pic("report_cursor", cell.position + Vector2(9, -10), 0):
				window.draw_colored_polygon(PackedVector2Array([cell.position + Vector2(10, -3),
					cell.position + Vector2(22, -3), cell.position + Vector2(16, -9)]), GOLD)
			if not pic("report_cursor", cell.position + Vector2(9, 40), 1):
				window.draw_colored_polygon(PackedVector2Array([cell.position + Vector2(10, 41),
					cell.position + Vector2(22, 41), cell.position + Vector2(16, 47)]), GOLD)
		text(cell.position + Vector2(0, 27), str(entered[i]), 32, GOOD, 15)
