extends RefCounted
## Odds of the roulette of fate, computed from everything the player did in this run.

const SECTORS := ["nothing", "demote", "fire"]


static func weights(run: Dictionary) -> Dictionary:
	var result: Dictionary = Balance.ROULETTE_BASE.duplicate()
	for counter in Balance.ROULETTE_PER:
		var rule: Array = Balance.ROULETTE_PER[counter]
		result[rule[0]] += float(run["counters"][counter]) * rule[1]
	var card: Dictionary = run["card"]
	result["nothing"] += (int(card["paper"]) + int(card["font"]) + int(card["emboss"])) * Balance.ROULETTE_PER_CARD
	result["nothing"] += int(run["suit"]) * Balance.ROULETTE_PER_SUIT
	return result


## Shares of the wheel, 0..1, in the order of SECTORS.
static func chances(run: Dictionary) -> Dictionary:
	var all := weights(run)
	var total := 0.0
	for sector in SECTORS:
		total += all[sector]
	var result := {}
	for sector in SECTORS:
		result[sector] = all[sector] / total
	return result


## roll is a random number 0..1.
static func pick(run: Dictionary, roll: float) -> String:
	var share := chances(run)
	var edge := 0.0
	for sector in SECTORS:
		edge += share[sector]
		if roll < edge:
			return sector
	return SECTORS.back()
