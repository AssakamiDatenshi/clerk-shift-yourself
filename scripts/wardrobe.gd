extends RefCounted
## Suits and watches: the models, what the hero owns and wears, and what his position asks
## for. kind is "suit" or "watch"; a model is {"id", "tier"} (data/balance.gd). No watch at
## all is the id "" of tier 0.

const KINDS := ["suit", "watch"]
const OWNED := {"suit": "suits", "watch": "watches"}   # where a run keeps what is owned


static func models(kind: String) -> Array:
	return Balance.SUITS if kind == "suit" else Balance.WATCHES


static func prices(kind: String) -> Array:
	return Balance.SUIT_PRICES if kind == "suit" else Balance.WATCH_PRICES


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
	return 0 if owns(kind, id) else int(prices(kind)[tier_of(kind, id)])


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
	var table: Array = Balance.REQUIRED_SUIT if kind == "suit" else Balance.REQUIRED_WATCH
	return int(table[clampi(GameState.level() if at_level < 0 else at_level, 0, table.size() - 1)])


## Kinds that are still below what the position asks for. The boss has nowhere to go.
static func missing() -> Array:
	if GameState.is_top():
		return []
	return KINDS.filter(func(kind): return tier(kind) < required(kind))


## While something is missing the reputation stops just short of the next position.
static func rep_cap() -> int:
	return GameState.threshold(GameState.level() + 1) - 1


## Share added to earned reputation by clothes and watch better than the position asks for.
static func bonus() -> float:
	return maxi(0, tier("suit") - required("suit")) * Balance.SUIT_REP_BONUS \
		+ maxi(0, tier("watch") - required("watch")) * Balance.WATCH_REP_BONUS


static func title(kind: String, id: String) -> String:
	return Texts.t("wardrobe.%s.%s" % [kind, id])
