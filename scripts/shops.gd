extends RefCounted
## What happens inside the places of the night street. One action per place per evening.

const Dialog := preload("res://scripts/dialog.gd")
const Suspicion := preload("res://scripts/suspicion.gd")


static func open(street: Node, place: String) -> Control:
	match place:
		"bar":
			return _bar(street)
		"watch":
			return _watch(street)
		"cards":
			return _cards(street)
		"atelier":
			return _atelier(street)
		"barber":
			return _barber(street)
		"cars":
			return _cars(street)
		"alley":
			return _alley(street)
	return Dialog.open(street, Texts.t("street.home_title"), Texts.t("street.home_text"), [
		{"text": Texts.t("street.home_yes"), "call": street.go_home},
		{"text": Texts.t("common.back")}])


static func _back() -> Dictionary:
	return {"text": Texts.t("common.back")}


static func _item(group: String, index: int) -> String:
	return str(Texts.raw("street." + group)[index])


## An option that costs money; disabled when the hero cannot afford it.
static func _purchase(street: Node, place: String, text: String, price: int, apply: Callable) -> Dictionary:
	return {"text": text, "enabled": GameState.can_pay(price), "call": func():
		if GameState.pay(price):
			apply.call()
			street.mark_visited(place)
			Sound.play("done")}


static func _bar(street: Node) -> Control:
	var price: int = Balance.BAR_COST
	return Dialog.open(street, Texts.t("street.bar_title"), Texts.t("street.bar_text", {"n": price}), [
		_purchase(street, "bar", Texts.t("street.bar_yes"), price, func():
			GameState.visit_bar()
			street.show_toast(Texts.t("street.bar_done"))),
		_back()])


static func _watch(street: Node) -> Control:
	var have: bool = GameState.run["watch"]
	var options: Array = []
	if not have:
		options.append(_purchase(street, "watch", Texts.t("street.watch_buy", {"n": Balance.WATCH_PRICE}),
			Balance.WATCH_PRICE, func(): GameState.run["watch"] = true))
	options.append(_back())
	return Dialog.open(street, Texts.t("street.watch_title"),
		Texts.t("street.watch_have" if have else "street.watch_text"), options)


static func _cards(street: Node) -> Control:
	var card: Dictionary = GameState.run["card"]
	var items: Dictionary = Texts.raw("street.card_items")
	var body := Texts.t("street.cards_preview", {"name": GameState.run["name"],
		"position": GameState.position_name(), "paper": items["paper"][card["paper"]],
		"font": items["font"][card["font"]], "emboss": items["emboss"][card["emboss"]]})
	var options: Array = []
	for part in Balance.CARD_PRICES:
		var next: int = int(card[part]) + 1
		if next >= (Balance.CARD_PRICES[part] as Array).size():
			continue
		var price: int = Balance.CARD_PRICES[part][next]
		var text := Texts.t("street.cards_buy", {"part": Texts.t("street.card_parts." + part),
			"item": items[part][next], "n": price})
		options.append(_purchase(street, "cards", text, price, func(): GameState.run["card"][part] = next))
	options.append(_back())
	return Dialog.open(street, Texts.t("street.cards_title", {"n": GameState.card_points()}), body, options)


static func _atelier(street: Node) -> Control:
	var tier: int = GameState.run["suit"]
	var options: Array = []
	if tier + 1 < Balance.SUIT_PRICES.size():
		var price: int = Balance.SUIT_PRICES[tier + 1]
		options.append(_purchase(street, "atelier", Texts.t("street.atelier_buy",
			{"item": _item("suit_items", tier + 1), "n": price}), price,
			func(): GameState.run["suit"] = tier + 1))
	options.append(_back())
	return Dialog.open(street, Texts.t("street.atelier_title"),
		Texts.t("street.atelier_text", {"item": _item("suit_items", tier)}), options)


static func _barber(street: Node) -> Control:
	var look: Dictionary = GameState.run["look"]
	var items: Dictionary = Texts.raw("street.look_items")
	var options: Array = []
	for part in Balance.LOOK_PRICES:
		var next: int = int(look[part]) + 1
		if next >= (Balance.LOOK_PRICES[part] as Array).size():
			continue
		var price: int = Balance.LOOK_PRICES[part][next]
		var text := Texts.t("street.cards_buy", {"part": Texts.t("street.look_parts." + part),
			"item": items[part][next], "n": price})
		options.append(_purchase(street, "barber", text, price, func(): GameState.run["look"][part] = next))
	options.append(_back())
	return Dialog.open(street, Texts.t("street.barber_title"), Texts.t("street.barber_text",
		{"hair": items["hair"][look["hair"]], "glasses": items["glasses"][look["glasses"]],
		"care": items["care"][look["care"]]}), options)


static func _cars(street: Node) -> Control:
	var tier: int = GameState.run["car"]
	var options: Array = []
	if tier + 1 < Balance.CAR_PRICES.size():
		var next := tier + 1
		var price: int = Balance.CAR_PRICES[next]
		var models: Array = ["ferrari", "lambo"] if next == Balance.CAR_PRICES.size() - 1 else [""]
		for model in models:
			var item := _item("car_items", next) if model == "" else Texts.t("street.car_" + model)
			options.append(_purchase(street, "cars", Texts.t("street.cars_buy", {"item": item, "n": price}),
				price, func():
					GameState.run["car"] = next
					GameState.run["car_model"] = model))
	options.append(_back())
	return Dialog.open(street, Texts.t("street.cars_title"),
		Texts.t("street.cars_text", {"item": GameState.car_name()}), options)


static func _alley(street: Node) -> Control:
	var level := GameState.level()
	if not Suspicion.can_eliminate(level):
		return Dialog.open(street, Texts.t("street.alley_title"), Texts.t("street.alley_empty"), [_back()])
	var options: Array = []
	for person in Suspicion.targets(level):
		options.append({"text": Texts.t("street.alley_target", {"name": person["name"], "role": person["role"],
			"n": Suspicion.gain(person)}), "call": _confirm.bind(street, person)})
	options.append(_back())
	return Dialog.open(street, Texts.t("street.alley_title"),
		Texts.t("street.alley_text", {"n": GameState.run["suspicion"]}), options)


static func _confirm(street: Node, person: Dictionary) -> void:
	street.modal = Dialog.open(street, Texts.t("street.alley_title"),
		Texts.t("street.alley_confirm", {"name": person["name"]}), [
			{"text": Texts.t("street.alley_no")},
			{"text": Texts.t("street.alley_yes"), "call": func():
				Suspicion.plan(person)
				street.mark_visited("alley")
				street.fade()
				street.show_toast(Texts.t("street.alley_done"))}])
