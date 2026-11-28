extends RefCounted
## The kitchen corner of a floor (the water cooler or the coffee machine with no task waiting):
## a snack for money, at most Balance.SNACKS_PER_DAY a day, and a free glass of water once.

const Dialog := preload("res://scripts/dialog.gd")
const DayEffects := preload("res://scripts/day_effects.gd")


static func open(office: Node) -> Control:
	var price := DayEffects.snack_price()
	var left := DayEffects.snacks_left()
	var options: Array = [{"text": Texts.t("food.snack", {"n": price, "s": int(Balance.FOOD["snack"])}),
		"enabled": left > 0 and GameState.can_pay(price), "call": func():
			if DayEffects.buy_snack():
				_done(office)}]
	var drunk := bool(GameState.run.get("water", false))
	options.append({"text": Texts.t("food.water_done" if drunk else "food.water", {"s": int(Balance.FOOD["water"])}),
		"enabled": not drunk, "call": func():
			if DayEffects.drink_water():
				_done(office)})
	options.append({"text": Texts.t("common.back")})
	return Dialog.open(office, Texts.t("food.corner_title"), Texts.t("food.corner_text",
		{"v": roundi(DayEffects.satiety()), "max": int(Balance.SATIETY_MAX), "n": left}), options)


static func _done(office: Node) -> void:
	Sound.play("done")
	office.hud.toast(Texts.t("food.eaten", {"v": roundi(DayEffects.satiety())}))
