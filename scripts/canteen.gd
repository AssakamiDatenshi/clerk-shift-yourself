extends RefCounted
## The canteen counter: why it is closed, or what the hero may have for lunch. The way to
## the counter (the queue) and the game played there are in scripts/lunch_queue.gd.

const Dialog := preload("res://scripts/dialog.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Lunch := preload("res://scripts/lunch.gd")


## Pressing the action key at the counter when there is no queue to join.
static func open(office: Node) -> Control:
	var lunch: RefCounted = office.lunch
	var now: int = office.clock()
	var window := {"a": office.clock_string(Balance.LUNCH_START), "b": office.clock_string(Balance.LUNCH_END)}
	var text := ""
	if not lunch.applies():
		text = Texts.t("lunch.intern")
	elif lunch.eaten:
		text = Texts.t("lunch.eaten")
	elif lunch.missed or now >= Balance.LUNCH_END:
		text = Texts.t("lunch.late", window)
	elif not lunch.is_open(now):
		text = Texts.t("lunch.closed", window) if Wardrobe.has_watch() else Texts.t("lunch.closed_nowatch")
	if text != "":
		return Dialog.open(office, Texts.t("lunch.title"), text, [{"text": Texts.t("common.ok")}])
	return menu(office)


## The meals, offered when it is the hero's turn.
static func menu(office: Node) -> Control:
	var queue: RefCounted = office.lunch_queue
	var options: Array = [
		{"text": Texts.t("lunch.good", {"n": Lunch.cost("good"), "s": int(Balance.FOOD["good"])}),
			"enabled": Wardrobe.has_watch() and GameState.can_pay(Lunch.cost("good")),
			"call": queue.choose.bind("good")},
		{"text": Texts.t("lunch.cheap", {"n": Lunch.cost("cheap"), "s": int(Balance.FOOD["cheap"])}),
			"enabled": GameState.can_pay(Lunch.cost("cheap")), "call": queue.choose.bind("cheap")},
		{"text": Texts.t("lunch.tea", {"s": int(Balance.FOOD["tea"])}), "call": queue.choose.bind("tea")},
		{"text": Texts.t("lunch.leave"), "call": queue.leave}]
	var body := Texts.t("lunch.open", {"good": _shown("good"), "cheap": _shown("cheap"), "tea": _shown("tea"),
		"miss": Balance.LUNCH_MISS_REP})
	body += "\n" + Texts.t("lunch.bonus_note", {"n": roundi(Balance.LUNCH_BONUS_REP * GameState.rep_multiplier())})
	var lacking := Wardrobe.lacking_text()
	if Wardrobe.capped() and lacking != "":
		body += "\n" + lacking
	return Dialog.open(office, Texts.t("lunch.title"), body, options)


## The reputation a meal would bring with today's status.
static func _shown(meal: String) -> int:
	return roundi(Lunch.worth(meal) * GameState.rep_multiplier())
