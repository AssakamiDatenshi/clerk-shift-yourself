extends RefCounted
## The hero's hair needs a barber every Balance.HAIRCUT_EVERY days (run["haircut_day"] is the
## day of the last cut). Past that he looks shaggy, later a mop; it shows on his sprite, and
## the boss may write about it (scripts/boss_letter.gd).

const Difficulty := preload("res://scripts/difficulty.gd")


static func days_since(run: Dictionary = {}) -> int:
	var state: Dictionary = GameState.run if run.is_empty() else run
	return maxi(0, int(state.get("day", 1)) - int(state.get("haircut_day", state.get("day", 1))))


## Days past the norm.
static func overdue(run: Dictionary = {}) -> int:
	return maxi(0, days_since(run) - Balance.HAIRCUT_EVERY)


## 0 tidy, 1 shaggy, 2 a mop.
static func stage(run: Dictionary = {}) -> int:
	var late := overdue(run)
	if late <= 0:
		return 0
	return 1 if late <= Balance.SHAGGY_DAYS else 2


static func price() -> int:
	return Difficulty.price(Balance.HAIRCUT_PRICE)


## A haircut now: nothing to do on the day of the last one.
static func cut() -> bool:
	if days_since() == 0 or not GameState.pay(price()):
		return false
	GameState.run["haircut_day"] = int(GameState.run["day"])
	return true
