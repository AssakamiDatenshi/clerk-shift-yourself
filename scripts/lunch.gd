extends RefCounted
## The lunch break of one day: a timer that must not be broken.

signal notify(text: String, good: bool)

const Wardrobe := preload("res://scripts/wardrobe.gd")

var level := 0
var eaten := false
var missed := false
var lost := 0          # reputation really taken by the missed lunch (never below zero)
var hinted := false


func applies() -> bool:
	return level >= Balance.LUNCH_FROM_LEVEL


func is_open(minutes: int) -> bool:
	return applies() and minutes >= Balance.LUNCH_START and minutes < Balance.LUNCH_END


func punctual(minutes: int) -> bool:
	return minutes >= Balance.LUNCH_START and minutes <= Balance.LUNCH_START + Balance.LUNCH_PUNCTUAL


## Called as the day goes on.
func update(minutes: int) -> void:
	if not applies() or eaten:
		return
	# without a watch the stomach reminds only when it is too late to be punctual
	if not hinted and not Wardrobe.has_watch() and minutes > Balance.LUNCH_START + Balance.LUNCH_PUNCTUAL \
			and minutes < Balance.LUNCH_END:
		hinted = true
		notify.emit(Texts.t("lunch.hint_nowatch"), false)
	if minutes >= Balance.LUNCH_END:
		miss()


## The lunch is lost: also when the hero leaves the office without having had it.
func miss() -> void:
	if not applies() or eaten or missed:
		return
	missed = true
	GameState.count("missed_lunch")
	lost = GameState.add_rep(Balance.LUNCH_MISS_REP)
	notify.emit(Texts.t("summary.lunch_missed", {"n": lost}), false)


## meal: "tea", "cheap" or "good". Returns the reputation gained.
func eat(meal: String, minutes: int) -> int:
	if not is_open(minutes) or eaten:
		return 0
	var cost: int = {"tea": 0, "cheap": Balance.LUNCH_CHEAP_COST, "good": Balance.LUNCH_GOOD_COST}[meal]
	if not GameState.pay(cost):
		return 0
	eaten = true
	# any lunch inside the window counts as "not late"
	var rep: int = Balance.LUNCH_REP + int({"tea": 0, "cheap": Balance.LUNCH_CHEAP_REP,
		"good": Balance.LUNCH_GOOD_REP}[meal])
	if Wardrobe.has_watch() and punctual(minutes):
		rep += Balance.LUNCH_WATCH_REP
	GameState.count("lunches")
	GameState.add_suspicion(Balance.LUNCH_SUSPICION)
	return GameState.add_rep(rep)
