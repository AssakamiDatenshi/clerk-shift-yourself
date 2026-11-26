extends RefCounted
## The lunch break, the main event of the day: one clear window. Coming while it is open is
## coming on time and is rewarded; being late and missing it are the same and cost
## reputation.

signal notify(text: String, good: bool)

const DayEffects := preload("res://scripts/day_effects.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")

var level := 0
var eaten := false
var missed := false
var lost := 0              # reputation really taken by the missed lunch (never below zero)
var hinted := false        # without a watch: the stomach has spoken
var announced := false     # with a watch: the opening has been announced
var last_call := false     # and the approaching end


func applies() -> bool:
	return level >= Balance.LUNCH_FROM_LEVEL


func is_open(minutes: int) -> bool:
	return applies() and minutes >= Balance.LUNCH_START and minutes < Balance.LUNCH_END


## Called as the day goes on.
func update(minutes: int) -> void:
	if not applies() or eaten or missed:
		return
	if is_open(minutes):
		if Wardrobe.has_watch():
			_remind(minutes)
		elif not hinted and minutes >= Balance.LUNCH_START + Balance.LUNCH_HUNGER_AFTER:
			hinted = true
			notify.emit(Texts.t("lunch.hint_nowatch"), false)
	elif minutes >= Balance.LUNCH_END:
		miss()


## The watch tells when the canteen opens and, once more, shortly before it closes.
func _remind(minutes: int) -> void:
	var end := "%02d:%02d" % [Balance.LUNCH_END / 60, Balance.LUNCH_END % 60]
	if not last_call and minutes >= Balance.LUNCH_END - Balance.LUNCH_LAST_CALL:
		last_call = true
		announced = true
		notify.emit(Texts.t("lunch.last_call", {"t": end}), false)
	elif not announced:
		announced = true
		notify.emit(Texts.t("lunch.open_now", {"t": end}), true)


## The lunch is lost: also when the hero leaves the office without having had it.
func miss() -> void:
	if not applies() or eaten or missed:
		return
	missed = true
	DayEffects.lunch_missed()
	GameState.count("missed_lunch")
	lost = GameState.add_rep(Balance.LUNCH_MISS_REP)
	notify.emit(Texts.t("summary.lunch_missed", {"n": lost}), false)


## meal: "tea", "cheap" or "good".
static func cost(meal: String) -> int:
	return int({"tea": 0, "cheap": Balance.LUNCH_CHEAP_COST, "good": Balance.LUNCH_GOOD_COST}[meal])


## Reputation of a meal eaten on time, before the bonuses of status.
static func worth(meal: String) -> int:
	return Balance.LUNCH_REP + int({"tea": 0, "cheap": Balance.LUNCH_CHEAP_REP,
		"good": Balance.LUNCH_GOOD_REP}[meal])


## Eats a meal. Returns the reputation gained (nothing happens outside the window, a second
## time or without the money).
func eat(meal: String, minutes: int) -> int:
	if not is_open(minutes) or eaten or missed:
		return 0
	if not GameState.pay(cost(meal)):
		return 0
	eaten = true
	DayEffects.lunch_eaten()
	GameState.count("lunches")
	GameState.add_suspicion(Balance.LUNCH_SUSPICION)
	return GameState.add_rep(worth(meal))
