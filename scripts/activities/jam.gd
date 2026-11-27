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
	pic("jam_printer", Vector2(150, 124))
	var shake: float = roundf(sin(Time.get_ticks_msec() * 0.06) * 3.0 * tension) \
		if Effects.on("ui_animations") else 0.0
	var length := 14.0 + roundf(66.0 * out)
	var page := Rect2(196 + shake, 178, 88, length)
	patch("jam_page", page)
	# the crumpled edge
	pic("jam_edge", Vector2(page.position.x, page.end.y))
	for y in range(8, int(length), 10):
		writing(Rect2(page.position.x + 8, page.position.y + y, 72, 2))
	if window.answer_part() > 0.0 and not window.flash_good:
		patch("jam_tear", Rect2(203, 182, 76, length - 4))
	# how tight the sheet is
	pic("jam_gauge", Vector2(351, 127))
	var filled := roundf(118.0 * clampf(tension, 0.0, 1.0))
	var risky := tension + float(Balance.JAM_TENSION) >= 1.0
	patch("bar_fill", Rect2(356, 246 - filled, 18, filled), 1 if risky else 0)
	pic("jam_limit", Vector2(351, 127))
	text(Vector2(318, 262), Texts.t("work.game.jam.tension"), 94, TEXT)
	key_cap(Vector2(112, 190), ARROWS["move_down"], hint() != "", 30)
