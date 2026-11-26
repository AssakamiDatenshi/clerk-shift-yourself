extends RefCounted
## What happens inside the places of the night street. One action per place per evening.

const Suspicion := preload("res://scripts/suspicion.gd")
const ShopWindow := preload("res://scripts/shop_window.gd")
const ShopWardrobe := preload("res://scripts/shop_wardrobe.gd")
const ShopArt := preload("res://scripts/shop_art.gd")
const NEON := {"bar": Color("ff3ea5"), "watch": Color("33e1ff"), "cards": Color("ffd23f"),
	"atelier": Color("b56bff"), "barber": Color("5dffb0"), "cars": Color("ff7a2f"), "alley": Color("ff2b3a"),
	"home": Color("c8d6ff")}


static func open(street: Node, place: String) -> Control:
	match place:
		"bar":
			return _bar(street)
		"watch":
			return ShopWardrobe.show_shop(street, "watch", "watch", NEON["watch"])
		"cards":
			return _cards(street)
		"atelier":
			return ShopWardrobe.show_shop(street, "atelier", "suit", NEON["atelier"])
		"barber":
			return _barber(street)
		"cars":
			return _cars(street)
		"alley":
			return _alley(street)
	return _show(street, "home", Texts.t("street.home_title"), Texts.t("street.home_text"), [
		{"text": Texts.t("street.home_yes"), "call": street.go_home},
		_back()], func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
			ShopArt.home(ci, area, time))


static func _show(street: Node, place: String, title: String, body: String, options: Array, art: Callable,
		art_right: bool = false, art_size: Vector2 = Vector2(212, 176)) -> Control:
	return ShopWindow.open(street, {"title": title, "body": body, "options": options, "accent": NEON[place],
		"art": art, "art_right": art_right, "art_size": art_size})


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
	return _show(street, "bar", Texts.t("street.bar_title"), Texts.t("street.bar_text", {"n": price}), [
		_purchase(street, "bar", Texts.t("street.bar_yes"), price, func():
			GameState.visit_bar()
			street.show_toast(Texts.t("street.bar_done"))),
		_back()], func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
			ShopArt.bar(ci, area, time, Texts.t("street.places.bar")))


## The picture shows the card as it would be after the highlighted purchase.
static func _cards(street: Node) -> Control:
	var card: Dictionary = GameState.run["card"]
	var items: Dictionary = Texts.raw("street.card_items")
	var body := Texts.t("shops.cards_text", {"paper": items["paper"][card["paper"]],
		"font": items["font"][card["font"]], "emboss": items["emboss"][card["emboss"]]})
	var options: Array = []
	var shown: Array = []   # the card each option leads to
	for part in Balance.CARD_PRICES:
		var next: int = int(card[part]) + 1
		if next >= (Balance.CARD_PRICES[part] as Array).size():
			continue
		var price: int = Balance.CARD_PRICES[part][next]
		var text := Texts.t("street.cards_buy", {"part": Texts.t("street.card_parts." + part),
			"item": items[part][next], "n": price})
		options.append(_purchase(street, "cards", text, price, func(): GameState.run["card"][part] = next))
		var after := card.duplicate()
		after[part] = next
		shown.append(after)
	options.append(_back())
	var hero_name := str(GameState.run["name"])
	var position_name := GameState.position_name()
	return _show(street, "cards", Texts.t("street.cards_title", {"n": GameState.card_points()}), body, options,
		func(ci: CanvasItem, area: Rect2, selected: int, time: float):
			var values: Dictionary = shown[selected] if selected < shown.size() else GameState.run["card"]
			ShopArt.card(ci, area, values, hero_name, position_name, time))


## The mirror shows the hero as he would look after the highlighted purchase.
static func _barber(street: Node) -> Control:
	var look: Dictionary = GameState.run["look"]
	var items: Dictionary = Texts.raw("street.look_items")
	var options: Array = []
	var shown: Array = []
	for part in Balance.LOOK_PRICES:
		var next: int = int(look[part]) + 1
		if next >= (Balance.LOOK_PRICES[part] as Array).size():
			continue
		var price: int = Balance.LOOK_PRICES[part][next]
		var text := Texts.t("street.cards_buy", {"part": Texts.t("street.look_parts." + part),
			"item": items[part][next], "n": price})
		options.append(_purchase(street, "barber", text, price, func(): GameState.run["look"][part] = next))
		var after := look.duplicate()
		after[part] = next
		shown.append(after)
	options.append(_back())
	return _show(street, "barber", Texts.t("street.barber_title"), Texts.t("street.barber_text",
		{"hair": items["hair"][look["hair"]], "glasses": items["glasses"][look["glasses"]],
		"care": items["care"][look["care"]]}), options,
		func(ci: CanvasItem, area: Rect2, selected: int, time: float):
			var bought: Dictionary = shown[selected] if selected < shown.size() else GameState.run["look"]
			ShopArt.mirror(ci, area, Art.hero_look({"look": bought}), time))


static func _cars(street: Node) -> Control:
	var tier: int = GameState.run["car"]
	var options: Array = []
	var shown: Array = []   # [tier, model] each option leads to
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
			shown.append([next, model])
	options.append(_back())
	return _show(street, "cars", Texts.t("street.cars_title"),
		Texts.t("street.cars_text", {"item": GameState.car_name()}), options,
		func(ci: CanvasItem, area: Rect2, selected: int, time: float):
			var car: Array = shown[selected] if selected < shown.size() \
				else [int(GameState.run["car"]), str(GameState.run["car_model"])]
			ShopArt.showroom(ci, area, car[0], car[1], time))


## A line per target; the picture shows who is under the cursor.
static func _alley(street: Node) -> Control:
	var level := GameState.level()
	if not Suspicion.can_eliminate(level):
		return _show(street, "alley", Texts.t("street.alley_title"), Texts.t("street.alley_empty"), [_back()],
			func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
				ShopArt.alley(ci, area, {}, time))
	var options: Array = []
	var targets: Array = Suspicion.targets(level)
	for person in targets:
		var note: String = Suspicion.note(person)
		if not note.is_empty():
			note = Texts.t("shops.note", {"s": note})
		options.append({"text": Texts.t("shops.alley_target", {"name": person["name"], "note": note,
			"n": Suspicion.gain(person)}), "call": _confirm.bind(street, person)})
	options.append(_back())
	return _show(street, "alley", Texts.t("street.alley_title"),
		Texts.t("street.alley_text", {"n": GameState.run["suspicion"]}), options,
		func(ci: CanvasItem, area: Rect2, selected: int, time: float):
			ShopArt.alley(ci, area, targets[selected] if selected < targets.size() else {}, time),
		true, Vector2(180, 180))


static func _confirm(street: Node, person: Dictionary) -> void:
	street.modal = _show(street, "alley", Texts.t("street.alley_title"),
		Texts.t("street.alley_confirm", {"name": person["name"]}), [
			{"text": Texts.t("street.alley_no")},
			{"text": Texts.t("street.alley_yes"), "call": func():
				Suspicion.plan(person)
				street.mark_visited("alley")
				street.fade()
				street.show_toast(Texts.t("street.alley_done"))}],
		func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
			ShopArt.alley(ci, area, person, time),
		true, Vector2(180, 180))
