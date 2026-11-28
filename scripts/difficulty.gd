extends RefCounted
## The difficulty of the run: chosen before a new game and kept in run["difficulty"]. The first
## one is the base balance of data/balance.gd, the others multiply it (Balance.DIFFICULTY).


## The difficulty of the run going on.
static func current() -> String:
	return valid(GameState.run.get("difficulty", ""))


## id if it names a difficulty, otherwise the base one (older saves).
static func valid(id: Variant) -> String:
	return str(id) if id is String and id in Balance.DIFFICULTIES else str(Balance.DIFFICULTIES[0])


## The multiplier (or the count) of Balance.DIFFICULTY for the run, or for the given id.
static func value(key: String, id: String = "") -> float:
	var list: Array = Balance.DIFFICULTY[key]
	return float(list[Balance.DIFFICULTIES.find(current() if id.is_empty() else valid(id))])


## What a thing costs: whole fives, except on the base difficulty where nothing changes.
static func price(base: int) -> int:
	var mult := value("price")
	if base <= 0 or is_equal_approx(mult, 1.0):
		return base
	return maxi(5, roundi(base * mult / 5.0) * 5)


## Tasks to finish in a day on a floor.
static func quota(level: int) -> int:
	var more: Array = Balance.DIFFICULTY["quota_add"][Balance.DIFFICULTIES.find(current())]
	return int(Balance.DAY_QUOTA[level]) + int(more[level])


## Growth of suspicion; what takes suspicion away is the same everywhere.
static func suspicion(amount: int) -> int:
	return roundi(amount * value("suspicion")) if amount > 0 else amount


static func title(id: String = "") -> String:
	return Texts.t("difficulty.names." + (current() if id.is_empty() else valid(id)))
