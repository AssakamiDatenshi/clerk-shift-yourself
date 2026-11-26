extends RefCounted
## The canteen counter: what the hero may have for lunch.

const Dialog := preload("res://scripts/dialog.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")


static func open(office: Node) -> Control:
	var lunch: RefCounted = office.lunch
	var title := Texts.t("lunch.title")
	var text := ""
	if not lunch.applies():
		text = Texts.t("lunch.intern")
	elif lunch.eaten:
		text = Texts.t("lunch.eaten")
	elif not lunch.is_open(office.clock()):
		text = Texts.t("lunch.closed", {"a": office.clock_string(Balance.LUNCH_START),
			"b": office.clock_string(Balance.LUNCH_END)}) if Wardrobe.has_watch() else Texts.t("lunch.closed_nowatch")
	if text != "":
		return Dialog.open(office, title, text, [{"text": Texts.t("common.ok")}])
	var good_allowed: bool = Wardrobe.has_watch() and lunch.punctual(office.clock())
	var options: Array = [
		{"text": Texts.t("lunch.good", {"n": Balance.LUNCH_GOOD_COST}),
			"enabled": good_allowed and GameState.can_pay(Balance.LUNCH_GOOD_COST), "call": _eat.bind(office, "good")},
		{"text": Texts.t("lunch.cheap", {"n": Balance.LUNCH_CHEAP_COST}),
			"enabled": GameState.can_pay(Balance.LUNCH_CHEAP_COST), "call": _eat.bind(office, "cheap")},
		{"text": Texts.t("lunch.tea"), "call": _eat.bind(office, "tea")},
		{"text": Texts.t("common.back")}]
	return Dialog.open(office, title, Texts.t("lunch.open"), options)


static func _eat(office: Node, meal: String) -> void:
	var rep: int = office.lunch.eat(meal, office.clock())
	Sound.play("done")
	office.hud.toast(Texts.t("lunch.result", {"rep": "%+d" % rep}))
