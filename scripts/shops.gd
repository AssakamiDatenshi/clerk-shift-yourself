extends RefCounted
## What happens inside the places of the night street. One action per place per evening.

const Suspicion := preload("res://scripts/suspicion.gd")
const ShopWindow := preload("res://scripts/shop_window.gd")
const ShopWardrobe := preload("res://scripts/shop_wardrobe.gd")
const ShopArt := preload("res://scripts/shop_art.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const Reprisal := preload("res://scripts/reprisal.gd")
const Confirm := preload("res://scripts/cabinet_confirm.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const NEON := {"bar": Color("ff3ea5"), "watch": Color("33e1ff"), "cards": Color("ffd23f"),
	"atelier": Color("b56bff"), "barber": Color("5dffb0"), "cars": Color("ff7a2f"), "alley": Color("ff2b3a"),
	"home": Color("c8d6ff"), "food": Color("ff9f45"), "pharmacy": Color("4dff7a")}


static func open(street: Node, place: String) -> Control:
	match place:
		"food":
			return _food(street)
		"pharmacy":
			return _pharmacy(street)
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


## An option that costs money; disabled when the hero cannot afford it. "item" names the
## thing in the question that comes first; "no" leads back into the place.
static func _purchase(street: Node, place: String, text: String, item: String, price: int,
		apply: Callable) -> Dictionary:
	return {"text": text, "enabled": GameState.can_pay(price), "call": func():
		street.modal = Confirm.buy(street, item, price, func():
				if GameState.pay(price):
					apply.call()
					street.mark_visited(place)
					Sound.play("done"),
			_reopen.bind(street, place))}


static func _reopen(street: Node, place: String) -> void:
	street.modal = open(street, place)


static func _bar(street: Node) -> Control:
	var price := Difficulty.price(Balance.BAR_COST)
	return _show(street, "bar", Texts.t("street.bar_title"), Texts.t("street.bar_text", {"n": price}), [
		_purchase(street, "bar", Texts.t("street.bar_yes"), Texts.t("cabinet.items.bar"), price, func():
			GameState.visit_bar()
			street.show_toast(Texts.t("street.bar_done"))),
		_back()], func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
			ShopArt.bar(ci, area, time, Texts.t("street.places.bar")))


## Three medicines for tomorrow, one pack of each. The window stays open after a purchase,
## so that more than one can be taken during the same visit.
static func _pharmacy(street: Node) -> Control:
	var power := DayEffects.next_strength()
	var body := Texts.t("shops.pharmacy_text")
	if power > 1.0:
		body += "\n" + Texts.t("shops.pharmacy_boost", {"p": roundi((power - 1.0) * 100.0)})
	var shares := {"sedative": Balance.SEDATIVE_SLOW, "energizer": Balance.ENERGIZER_SPEED,
		"vitamins": Balance.VITAMINS_WORK}
	var options: Array = []
	for id in DayEffects.MEDS:
		var item := Texts.t("shops.med_names." + id)
		if DayEffects.bought(id):
			options.append({"text": Texts.t("shops.med_taken", {"item": item}), "enabled": false})
			continue
		var price := DayEffects.med_price(id)
		var effect := Texts.t("shops.med_effects." + id, {"p": roundi(float(shares[id]) * power * 100.0)})
		options.append({"text": Texts.t("shops.med_buy", {"item": item, "n": price, "effect": effect}),
			"enabled": GameState.can_pay(price), "call": _ask_med.bind(street, id, item, price)})
	options.append(_back())
	return _show(street, "pharmacy", Texts.t("shops.pharmacy_title"), body, options,
		func(ci: CanvasItem, area: Rect2, selected: int, time: float):
			ShopArt.pharmacy(ci, area, selected, DayEffects.MEDS.map(DayEffects.bought), time))


static func _ask_med(street: Node, id: String, item: String, price: int) -> void:
	street.modal = Confirm.buy(street, Texts.t("cabinet.items.med", {"item": item}), price,
		_buy_med.bind(street, id), _reopen.bind(street, "pharmacy"))


static func _buy_med(street: Node, id: String) -> void:
	if not DayEffects.buy_med(id):
		return
	if not street.visited.has("pharmacy"):
		street.mark_visited("pharmacy")
	Sound.play("done")
	street.show_toast(Texts.t("shops.pharmacy_done"))
	if not DayEffects.MEDS.all(DayEffects.bought):
		street.modal = _pharmacy(street)


## Dinner: says what tomorrow will be like with it and without.
static func _food(street: Node) -> Control:
	var price := DayEffects.dinner_price()
	var body := "\n".join([Texts.t("shops.food_text", {"n": price}),
		Texts.t("shops.food_without", {"s": _tomorrow(false)}),
		Texts.t("shops.food_with", {"s": _tomorrow(true)})])
	return _show(street, "food", Texts.t("shops.food_title"), body, [
		{"text": Texts.t("shops.food_yes", {"n": price}), "enabled": GameState.can_pay(price), "call": func():
			street.modal = Confirm.buy(street, Texts.t("cabinet.items.dinner"), price, func():
					if DayEffects.buy_dinner():
						street.mark_visited("food")
						Sound.play("done")
						street.show_toast(Texts.t("shops.food_done")),
				_reopen.bind(street, "food"))},
		_back()], func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
			ShopArt.diner(ci, area, time, Texts.t("street.places.food")))


static func _tomorrow(with_dinner: bool) -> String:
	var tired := DayEffects.fatigue_tomorrow(with_dinner)
	if tired > 0:
		return Texts.t("shops.food_state.tired%d" % tired,
			{"p": roundi((1.0 - float(Balance.TIRED_SPEED[tired])) * 100.0)})
	if DayEffects.fed_tomorrow(with_dinner):
		return Texts.t("shops.food_state.fed", {"p": roundi((Balance.DINNER_SPEED - 1.0) * 100.0)})
	return Texts.t("shops.food_state.ok")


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
		var price := Difficulty.price(Balance.CARD_PRICES[part][next])
		var text := Texts.t("street.cards_buy", {"part": Texts.t("street.card_parts." + part),
			"item": items[part][next], "n": price})
		var wanted := Texts.t("cabinet.items.card", {"part": Texts.t("street.card_parts." + part),
			"item": items[part][next]})
		options.append(_purchase(street, "cards", text, wanted, price, func(): GameState.run["card"][part] = next))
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
		var price := Difficulty.price(Balance.LOOK_PRICES[part][next])
		var text := Texts.t("street.cards_buy", {"part": Texts.t("street.look_parts." + part),
			"item": items[part][next], "n": price})
		var wanted := Texts.t("cabinet.items.look", {"part": Texts.t("street.look_parts." + part),
			"item": items[part][next]})
		options.append(_purchase(street, "barber", text, wanted, price, func(): GameState.run["look"][part] = next))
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
		var price := Difficulty.price(Balance.CAR_PRICES[next])
		var models: Array = ["ferrari", "lambo"] if next == Balance.CAR_PRICES.size() - 1 else [""]
		for model in models:
			var item := _item("car_items", next) if model == "" else Texts.t("street.car_" + model)
			options.append(_purchase(street, "cars", Texts.t("street.cars_buy", {"item": item, "n": price}),
				Texts.t("cabinet.items.car", {"item": item}), price, func():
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
			"n": Difficulty.suspicion(Suspicion.gain(person))}), "call": _confirm.bind(street, person)})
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
				# the whole scene is shown (or skipped), then the evening goes on
				street.modal = Reprisal.open(street, func():
					street.fade()
					street.show_toast(Texts.t("street.alley_done")))}],
		func(ci: CanvasItem, area: Rect2, _selected: int, time: float):
			ShopArt.alley(ci, area, person, time),
		true, Vector2(180, 180))
