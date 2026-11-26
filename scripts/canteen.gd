extends RefCounted
## The canteen counter: what the hero may have for lunch.

const Dialog := preload("res://scripts/dialog.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Lunch := preload("res://scripts/lunch.gd")


static func open(office: Node) -> Control:
	var lunch: RefCounted = office.lunch
	var title := Texts.t("lunch.title")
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
		return Dialog.open(office, title, text, [{"text": Texts.t("common.ok")}])
	var options: Array = [
		{"text": Texts.t("lunch.good", {"n": Balance.LUNCH_GOOD_COST}),
			"enabled": Wardrobe.has_watch() and GameState.can_pay(Balance.LUNCH_GOOD_COST),
			"call": _eat.bind(office, "good")},
		{"text": Texts.t("lunch.cheap", {"n": Balance.LUNCH_CHEAP_COST}),
			"enabled": GameState.can_pay(Balance.LUNCH_CHEAP_COST), "call": _eat.bind(office, "cheap")},
		{"text": Texts.t("lunch.tea"), "call": _eat.bind(office, "tea")},
		{"text": Texts.t("common.back")}]
	var body := Texts.t("lunch.open", {"good": _shown("good"), "cheap": _shown("cheap"), "tea": _shown("tea"),
		"miss": Balance.LUNCH_MISS_REP})
	var lacking := Wardrobe.lacking_text()
	if Wardrobe.capped() and lacking != "":
		body += "\n" + lacking
	return Dialog.open(office, title, body, options)


## The reputation a meal would bring with today's status.
static func _shown(meal: String) -> int:
	return roundi(Lunch.worth(meal) * GameState.rep_multiplier())


static func _eat(office: Node, meal: String) -> void:
	var before: int = GameState.run["suspicion"]
	var rep: int = office.lunch.eat(meal, office.clock())
	Sound.play("done")
	office.hud.toast(Texts.t("lunch.result", {"rep": "%+d" % rep,
		"susp": int(GameState.run["suspicion"]) - before}))
