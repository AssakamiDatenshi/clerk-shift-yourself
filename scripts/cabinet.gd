extends RefCounted
## The hero's own office: its size, the stations in it, the rent and the assistant's wage.
## Everything is kept in run["cabinet"]: "level" 0..2, "stations" (ids, bought once and kept on
## every floor), "rent_in" (mornings until the next charge), "locked" (the rent was not paid),
## "hired" (the assistant) and "paid_day" (the last day his wage was paid for).

const Difficulty := preload("res://scripts/difficulty.gd")
const STATIONS := ["phone", "sort_table", "printer", "copier", "coffee", "stamp_desk"]


static func fresh() -> Dictionary:
	# the first period is paid already
	return {"level": 0, "stations": [], "rent_in": Balance.CABINET_RENT_DAYS, "locked": false,
		"hired": false, "paid_day": 0}


## Puts the fields of a loaded run into their ranges.
static func repair(run: Dictionary) -> void:
	var data: Dictionary = run["cabinet"]
	data["level"] = clampi(int(data["level"]), 0, Balance.CABINET_SLOTS.size() - 1)
	var kept: Array = []
	for id in data["stations"]:
		if id is String and id in STATIONS and not kept.has(id) \
				and kept.size() < int(Balance.CABINET_SLOTS[data["level"]]):
			kept.append(id)
	data["stations"] = kept
	data["rent_in"] = clampi(int(data["rent_in"]), 1, Balance.CABINET_RENT_DAYS)
	data["paid_day"] = maxi(0, int(data["paid_day"]))


static func state() -> Dictionary:
	if not GameState.run.has("cabinet"):
		GameState.run["cabinet"] = fresh()
	return GameState.run["cabinet"]


static func level() -> int:
	return int(state()["level"])


static func stations() -> Array:
	return state()["stations"]


static func slots() -> int:
	return int(Balance.CABINET_SLOTS[level()])


static func rent(at_level: int = -1) -> int:
	return Difficulty.price(int(Balance.CABINET_RENT[level() if at_level < 0 else at_level]))


static func rent_in() -> int:
	return int(state()["rent_in"])


static func locked() -> bool:
	return bool(state()["locked"])


static func hired() -> bool:
	return bool(state()["hired"])


# ---------------------------------------------------------------- the morning

## Charges the rent when it is due and the wage of a hired assistant; adds the news lines.
static func morning(news: Array) -> void:
	var data := state()
	if locked():
		var owed := rent()
		news.append(["cabinet.news.reopened" if pay_rent() else "cabinet.news.still_locked", {"n": owed}])
	else:
		data["rent_in"] = rent_in() - 1
		if rent_in() <= 0:
			data["rent_in"] = Balance.CABINET_RENT_DAYS
			if GameState.pay(rent()):
				news.append(["cabinet.news.rent_paid", {"n": rent()}])
			else:
				data["locked"] = true
				news.append(["cabinet.news.rent_failed", {"n": rent()}])
	if hired() and GameState.level() >= Balance.ASSISTANT_FROM_LEVEL:
		var paid := _pay_wage()
		news.append(["cabinet.news.wage_paid" if paid else "cabinet.news.wage_unpaid",
			{"n": wage()}])


## Pays the rent of a locked office and opens it: a new period starts.
static func pay_rent() -> bool:
	if not locked() or not GameState.pay(rent()):
		return false
	state()["locked"] = false
	state()["rent_in"] = Balance.CABINET_RENT_DAYS
	return true


# ---------------------------------------------------------------- the assistant

## What the assistant costs a day.
static func wage() -> int:
	return Difficulty.price(Balance.ASSISTANT_WAGE)


static func wage_paid_today() -> bool:
	return int(state()["paid_day"]) == int(GameState.run["day"])


## Is the assistant at work today on this floor?
static func assistant_works(at_level: int) -> bool:
	return at_level >= Balance.ASSISTANT_FROM_LEVEL and hired() and wage_paid_today()


static func _pay_wage() -> bool:
	if wage_paid_today():
		return true
	if not GameState.pay(wage()):
		return false
	state()["paid_day"] = int(GameState.run["day"])
	return true


## What hiring costs right now: nothing if today is paid already.
static func hire_price() -> int:
	return 0 if wage_paid_today() else wage()


## He starts at once, the wage of the day is paid at once.
static func hire() -> bool:
	if hired() and wage_paid_today():
		return false
	if not _pay_wage():
		return false
	state()["hired"] = true
	return true


static func dismiss() -> void:
	state()["hired"] = false


# ---------------------------------------------------------------- shopping

static func can_upgrade() -> bool:
	return level() + 1 < Balance.CABINET_SLOTS.size()


static func upgrade_price() -> int:
	return Difficulty.price(int(Balance.CABINET_UPGRADE_PRICES[level() + 1])) if can_upgrade() else 0


static func upgrade() -> bool:
	if locked() or not can_upgrade() or not GameState.pay(upgrade_price()):
		return false
	state()["level"] = level() + 1
	return true


static func station_price(id: String) -> int:
	return Difficulty.price(int(Balance.CABINET_STATION_PRICES[id]))


static func can_install(id: String) -> bool:
	return not locked() and id in STATIONS and not stations().has(id) and stations().size() < slots() \
		and GameState.can_pay(station_price(id))


static func install(id: String) -> bool:
	if not can_install(id) or not GameState.pay(station_price(id)):
		return false
	stations().append(id)
	return true


# ---------------------------------------------------------------- the floor

## The doorway cell of the office, or (-1, -1) on a plan without one.
static func door(map: RefCounted) -> Vector2i:
	var cell: Variant = map.get("cabinet_door")
	if cell is Vector2i and cell.x > 0 and cell.y > 0:
		return cell
	return Vector2i(-1, -1)


## Is this cell inside the hero's office?
static func inside(map: RefCounted, cell: Vector2i) -> bool:
	var cells: Variant = map.get("cabinet_cells")
	if (cells is Array or cells is Dictionary) and not cells.is_empty():
		return cells.has(cell)
	var area: Variant = map.get("office")
	return area is Rect2i and area.has_point(cell)


## Names of the things the hero can get to today: behind a locked door nothing counts, and
## his own desk never does while the rent is owed.
static func usable_objects(map: RefCounted) -> Dictionary:
	var result: Dictionary = {}
	var shut := locked()
	for cell in map.objects:
		var object: String = map.objects[cell]
		if shut and (object == "my_desk" or inside(map, cell)):
			continue
		result[object] = true
	return result
