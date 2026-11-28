extends RefCounted
## Odds of the wheel of fate that follows a letter from the boss: computed from suspicion,
## reputation, the letter itself and everything the player did in this run.

const Wardrobe := preload("res://scripts/wardrobe.gd")
const BossLetter := preload("res://scripts/boss_letter.gd")
const Grooming := preload("res://scripts/grooming.gd")
const SECTORS := ["nothing", "demote", "fire", "promote"]


static func weights(run: Dictionary) -> Dictionary:
	if str(run["letter"].get("reason", "")) == "untidy":
		return _untidy(run)
	var result: Dictionary = Balance.ROULETTE_BASE.duplicate()
	var suspicion := clampf(float(run["suspicion"]) / Balance.SUSPICION_MAX, 0.0, 1.0)
	result["demote"] += Balance.ROULETTE_SUSPICION["demote"] * suspicion
	result["fire"] += Balance.ROULETTE_SUSPICION["fire"] * suspicion * suspicion
	for counter in Balance.ROULETTE_PER:
		var rule: Array = Balance.ROULETTE_PER[counter]
		var added: float = float(run["counters"][counter]) * rule[1]
		result[rule[0]] += added if counter == "kills" else minf(added, Balance.ROULETTE_PER_CAP)
	result["nothing"] += Wardrobe.tier_of("card", run["card"]) * Balance.ROULETTE_PER_CARD
	result["nothing"] += Wardrobe.tier_of("suit", run["suit"]) * Balance.ROULETTE_PER_SUIT
	var standing := BossLetter.progress(run)
	for sector in Balance.ROULETTE_PROGRESS:
		result[sector] += Balance.ROULETTE_PROGRESS[sector] * standing
	var bonus: Dictionary = Balance.ROULETTE_REASON.get(str(run["letter"].get("reason", "")), {})
	for sector in bonus:
		result[sector] += bonus[sector]
	result["nothing"] *= 1.0 - Balance.ROULETTE_SUSPICION_CUT * suspicion
	result["promote"] *= 1.0 - suspicion
	if int(run["level"]) >= GameState.positions.size() - 1:
		result["promote"] = 0.0  # there is nowhere higher to go
	return result


## The wheel after a letter about the hero's looks: nobody is promoted for them.
static func _untidy(run: Dictionary) -> Dictionary:
	var result: Dictionary = Balance.ROULETTE_UNTIDY.duplicate()
	for sector in Balance.ROULETTE_UNTIDY_PER_DAY:
		result[sector] += Balance.ROULETTE_UNTIDY_PER_DAY[sector] * Grooming.overdue(run)
	return result


## Shares of the wheel, 0..1, in the order of SECTORS. A share may be zero.
static func chances(run: Dictionary) -> Dictionary:
	var all := weights(run)
	var total := 0.0
	for sector in SECTORS:
		total += all[sector]
	var result := {}
	for sector in SECTORS:
		result[sector] = all[sector] / total
	return result


## The shares as whole percents that add up to 100: what rounding down leaves over goes to
## the sectors that lost the most.
static func percents(share: Dictionary) -> Dictionary:
	var result := {}
	var left := 100
	for sector in SECTORS:
		result[sector] = floori(share[sector] * 100.0)
		left -= result[sector]
	var order: Array = SECTORS.duplicate()
	order.sort_custom(func(a, b): return share[a] * 100.0 - result[a] > share[b] * 100.0 - result[b])
	for i in clampi(left, 0, order.size()):
		result[order[i]] += 1
	return result


## roll is a random number 0..1.
static func pick(run: Dictionary, roll: float) -> String:
	var share := chances(run)
	var edge := 0.0
	var last: String = SECTORS[0]
	for sector in SECTORS:
		if share[sector] <= 0.0:
			continue
		last = sector
		edge += share[sector]
		if roll < edge:
			return sector
	return last
