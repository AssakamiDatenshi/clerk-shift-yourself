extends RefCounted
## Suits, watches and business cards: the models, what the hero owns and wears, and what his
## position asks for. kind is "suit", "watch" or "card"; a model is {"id", "tier"}
## (data/balance.gd). No watch at all is the id "" of tier 0.

const Difficulty := preload("res://scripts/difficulty.gd")
const KINDS := ["suit", "watch", "card"]
const OWNED := {"suit": "suits", "watch": "watches", "card": "cards"}   # where a run keeps what is owned
const STARTER := {"suit": "suit_start", "watch": "", "card": "card_plain"}   # what every run begins with


static func models(kind: String) -> Array:
	return {"suit": Balance.SUITS, "watch": Balance.WATCHES, "card": Balance.CARDS}[kind]


static func prices(kind: String) -> Array:
	return {"suit": Balance.SUIT_PRICES, "watch": Balance.WATCH_PRICES, "card": Balance.CARD_PRICES}[kind]


## What a model of a tier costs at the difficulty of the run.
static func tier_price(kind: String, at_tier: int) -> int:
	return Difficulty.price(int(prices(kind)[at_tier]))


static func tier_of(kind: String, id: String) -> int:
	for model in models(kind):
		if model["id"] == id:
			return model["tier"]
	return 0


static func equipped(kind: String) -> String:
	return str(GameState.run[kind])


static func tier(kind: String) -> int:
	return tier_of(kind, equipped(kind))


static func has_watch() -> bool:
	return equipped("watch") != ""


static func owns(kind: String, id: String) -> bool:
	return (GameState.run[OWNED[kind]] as Array).has(id)


## What it costs to put this model on now: nothing if it is already owned.
static func price_of(kind: String, id: String) -> int:
	return 0 if owns(kind, id) else tier_price(kind, tier_of(kind, id))


## Buys the model if needed and puts it on.
static func wear(kind: String, id: String) -> bool:
	if not owns(kind, id):
		if not GameState.pay(price_of(kind, id)):
			return false
		GameState.run[OWNED[kind]].append(id)
	GameState.run[kind] = id
	return true


## The lowest tier with which the hero may be promoted from a position.
static func required(kind: String, at_level: int = -1) -> int:
	var table: Array = {"suit": Balance.REQUIRED_SUIT, "watch": Balance.REQUIRED_WATCH,
		"card": Balance.REQUIRED_CARD}[kind]
	return int(table[clampi(GameState.level() if at_level < 0 else at_level, 0, table.size() - 1)])


## Kinds that are still below what the position asks for. The boss has nowhere to go.
static func missing() -> Array:
	if GameState.is_top():
		return []
	return KINDS.filter(func(kind): return tier(kind) < required(kind))


## The model that reaches a tier most cheaply: an owned one if there is one.
static func cheapest(kind: String, wanted_tier: int) -> String:
	var best := ""
	var best_price := INF
	var best_tier := 999
	for model in models(kind):
		if int(model["tier"]) < wanted_tier:
			continue
		var price := price_of(kind, model["id"])
		if price < best_price or price == best_price and int(model["tier"]) < best_tier:
			best = model["id"]
			best_price = price
			best_tier = model["tier"]
	return best


## Is the reputation standing at its ceiling because of the clothes or the watch?
static func capped() -> bool:
	return not missing().is_empty() and int(GameState.run["rep"]) >= rep_cap()


## What the position asks for in one kind, with the cheapest way to get it, or "" if the hero
## has it.
static func need_text(kind: String) -> String:
	if not missing().has(kind):
		return ""
	var id := cheapest(kind, required(kind))
	var key := "wardrobe.wear_" if owns(kind, id) else "wardrobe.need_"
	return Texts.t(key + kind, {"item": title(kind, id), "n": price_of(kind, id)})


## Everything that is missing for the next promotion, in one line, or "".
static func lacking_text() -> String:
	var parts: Array = missing().map(func(kind): return need_text(kind))
	return "" if parts.is_empty() else Texts.t("wardrobe.need", {"list": "; ".join(parts)})


## While something is missing the reputation stops just short of the next position.
static func rep_cap() -> int:
	return GameState.threshold(GameState.level() + 1) - 1


## Share added to earned reputation by clothes and watch better than the position asks for.
static func bonus() -> float:
	return maxi(0, tier("suit") - required("suit")) * Balance.SUIT_REP_BONUS \
		+ maxi(0, tier("watch") - required("watch")) * Balance.WATCH_REP_BONUS


static func title(kind: String, id: String) -> String:
	return Texts.t("wardrobe.%s.%s" % [kind, id])
