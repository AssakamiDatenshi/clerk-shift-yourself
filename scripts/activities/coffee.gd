extends "res://scripts/activities/activity.gd"
## Coffee: E starts pouring, E again stops at the line; then the sugar the order asks for.

const DayEffects := preload("res://scripts/day_effects.gd")
const CUP := Rect2(204, 146, 72, 96)

var phase := "pour"
var pouring := false
var fill := 0.0          # 0..1 of the cup
var line := 0.0          # where to stop
var sugar := 0
var wanted := 0


func setup() -> void:
	total = 2
	line = randf_range(0.6, 0.82)
	wanted = randi_range(1, int(Balance.COFFEE_SUGAR_MAX))


func title() -> String:
	if phase == "pour":
		return Texts.t("work.game.coffee.title_pour")
	return Texts.t("work.game.coffee.title_sugar", {"n": wanted})


func note() -> String:
	return Texts.t("work.game.coffee.note_" + phase)


## A quicker machine (vitamins) gets a wider band: the time to press stays the same.
func zone() -> float:
	return float(Balance.COFFEE_ZONE[level]) / DayEffects.work_mult()


func press(action: String) -> void:
	if phase == "pour":
		if action == "action":
			if pouring:
				_stop()
			else:
				pouring = true
				Sound.play("click")
		return
	match action:
		"move_up":
			sugar = mini(sugar + 1, int(Balance.COFFEE_SUGAR_MAX) + 1)
			Sound.play("tick")
		"move_down":
			sugar = maxi(sugar - 1, 0)
			Sound.play("tick")
		"action":
			spot = CUP.get_center()
			if sugar == wanted:
				advance("done")
			else:
				spoil(Balance.COFFEE_SUGAR_COST)


func _stop() -> void:
	pouring = false
	phase = "sugar"
	spot = Vector2(240, CUP.end.y - CUP.size.y * fill)
	var off := maxf(0.0, absf(fill - line) - zone() / 2.0)
	if off <= 0.0:
		advance("glass")
	else:
		# the farther from the line, the worse the cup
		spoil(minf(Balance.COFFEE_MISS_COST, Balance.COFFEE_MISS_COST * (0.4 + off * 4.0)))


func update(delta: float) -> void:
	if pouring:
		fill = minf(1.0, fill + float(Balance.COFFEE_POUR_SPEED[level]) / DayEffects.work_mult() * delta)
		if fill >= 1.0:
			_stop()


func hint() -> String:
	if phase == "pour":
		if not pouring:
			return "action"
		return "action" if fill >= line - zone() * 0.25 else ""
	if sugar != wanted:
		return "move_up" if sugar < wanted else "move_down"
	return "action"


func draw() -> void:
	# the machine above the cup
	if not pic("coffee_set", Vector2(178, 120)):
		box(Rect2(180, 122, 120, 14), Color("55524a"))
		box(Rect2(232, 136, 16, 8), Color("9b988c"))
		box(Rect2(CUP.end.x, CUP.position.y + 24, 18, 8), PAPER)
		box(Rect2(CUP.end.x + 10, CUP.position.y + 24, 8, 44), PAPER)
		box(Rect2(CUP.end.x, CUP.position.y + 60, 18, 8), PAPER)
		box(CUP.grow(4), PAPER)
		box(CUP, Color("2a2a34"))
	var coffee := roundf(CUP.size.y * fill)
	var drink := Rect2(CUP.position.x, CUP.end.y - coffee, CUP.size.x, coffee)
	if not patch("coffee_liquid", drink):
		box(drink, Color("6b3f22"))
	var foam := Rect2(drink.position, Vector2(CUP.size.x, minf(4.0, coffee)))
	if not patch("coffee_foam", foam):
		box(foam, Color("a9713f"))
	if pouring:
		var stream := Rect2(237, 144, 6, CUP.end.y - coffee - 144)
		if not patch("coffee_pour", stream):
			box(stream, Color("6b3f22"))
	pic("coffee_glass", CUP.position)
	# the green band where the coffee should end
	var band := Rect2(CUP.position.x - 22, CUP.end.y - CUP.size.y * (line + zone() / 2.0), CUP.size.x + 22,
		CUP.size.y * zone())
	if not patch("coffee_band", band):
		box(band, Color(0.2, 0.9, 0.4, 0.28))
	var aim := Rect2(band.position.x, CUP.end.y - roundf(CUP.size.y * line), band.size.x, 2)
	if not patch("coffee_line", aim):
		box(aim, GOOD)
	if phase == "sugar":
		text(Vector2(318, 160), Texts.t("work.game.coffee.sugar"), 96, GOLD)
		text(Vector2(318, 190), "%d / %d" % [sugar, wanted], 96, GOOD if sugar == wanted else TEXT, 15)
		for i in sugar:
			var cube := Vector2(325 + (i % 5) * 17, 202)
			if not pic("coffee_cube", cube):
				box(Rect2(cube, Vector2(12, 12)), Color.WHITE)
				box(Rect2(cube + Vector2(0, 10), Vector2(12, 2)), INK)
		key_cap(Vector2(130, 178), ARROWS["move_up"])
		key_cap(Vector2(130, 208), ARROWS["move_down"])
	else:
		key_cap(Vector2(130, 194), "E", pouring, 30)
