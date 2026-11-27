extends "res://scripts/activities/activity.gd"
## A paper jam: pull the sheet out with the down arrow, a little at a time. Pulling while
## it is still tight tears it.

const DayEffects := preload("res://scripts/day_effects.gd")

var tension := 0.0       # 1 and the sheet tears


func setup() -> void:
	total = int(Balance.JAM_PULLS[level])


func press(action: String) -> void:
	if action != "move_down":
		return
	tension += float(Balance.JAM_TENSION)
	spot = Vector2(240, 214)
	if tension >= 1.0:
		tension = float(Balance.JAM_TENSION) / 2.0
		mistake(Balance.JAM_TEAR_COST, Balance.JAM_TEAR_PENALTY)
	else:
		advance("paper")


func update(delta: float) -> void:
	tension = maxf(0.0, tension - float(Balance.JAM_RELAX[level]) / DayEffects.work_mult() * delta)


func hint() -> String:
	return "move_down" if tension + float(Balance.JAM_TENSION) < 0.95 else ""


func draw() -> void:
	var out := float(count) / total
	if not pic("jam_printer", Vector2(150, 124)):
		box(Rect2(150, 124, 180, 58), Color("cfccc0"))
		box(Rect2(150, 124, 180, 12), Color("9b988c"))
		box(Rect2(180, 172, 120, 8), Color("2a2a34"))
	var shake: float = roundf(sin(Time.get_ticks_msec() * 0.06) * 3.0 * tension) \
		if Effects.on("ui_animations") else 0.0
	var length := 14.0 + roundf(66.0 * out)
	var page := Rect2(196 + shake, 178, 88, length)
	if not patch("jam_page", page):
		box(page, PAPER)
	# the crumpled edge
	if not pic("jam_edge", Vector2(page.position.x, page.end.y)):
		for i in 8:
			box(Rect2(page.position.x + i * 11, page.end.y, 6, 3 + (i * 5) % 4), PAPER)
	for y in range(8, int(length), 10):
		writing(Rect2(page.position.x + 8, page.position.y + y, 72, 2))
	if window.answer_part() > 0.0 and not window.flash_good:
		if not patch("jam_tear", Rect2(203, 182, 76, length - 4)):
			window.draw_line(Vector2(206, 182), Vector2(276, 178 + length), BAD, 3.0)
	# how tight the sheet is
	if not pic("jam_gauge", Vector2(351, 127)):
		box(Rect2(356, 128, 18, 118), DARK)
	var filled := roundf(118.0 * clampf(tension, 0.0, 1.0))
	var risky := tension + float(Balance.JAM_TENSION) >= 1.0
	if not patch("bar_fill", Rect2(356, 246 - filled, 18, filled), 1 if risky else 0):
		box(Rect2(356, 246 - filled, 18, filled), BAD if risky else GOOD)
	if not pic("jam_limit", Vector2(351, 127)):
		box(Rect2(352, 128, 26, 3), BAD)
	text(Vector2(318, 262), Texts.t("work.game.jam.tension"), 94, TEXT)
	key_cap(Vector2(112, 190), ARROWS["move_down"], hint() != "", 30)
