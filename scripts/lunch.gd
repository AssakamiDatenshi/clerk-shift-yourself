extends RefCounted
## The lunch break, the main event of the day: one clear window. Coming while it is open is
## coming on time and is rewarded; being late and missing it are the same and cost
## reputation. Whoever stands in the queue when the window closes is still served
## (scripts/lunch_queue.gd), and a quick pair of hands at the counter earns a bonus.

signal notify(text: String, good: bool)

const Difficulty := preload("res://scripts/difficulty.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")

var level := 0
var eaten := false
var missed := false
var lost := 0              # reputation really taken by the missed lunch (never below zero)
var hinted := false        # without a watch: the stomach has spoken
var announced := false     # with a watch: the opening has been announced
var last_call := false     # and the approaching end
var queued := false        # the hero stands in the queue: closing time cannot take his lunch
var bonus_open := false    # eaten, the bonus of the counter game not yet counted


func applies() -> bool:
	return level >= Balance.LUNCH_FROM_LEVEL


func is_open(minutes: int) -> bool:
	return applies() and minutes >= Balance.LUNCH_START and minutes < Balance.LUNCH_END


## Called as the day goes on.
func update(minutes: int) -> void:
	if not applies() or eaten or missed or queued:
		return
	if is_open(minutes):
		if Wardrobe.has_watch():
			_remind(minutes)
		elif not hinted and minutes >= Balance.LUNCH_START + Balance.LUNCH_HUNGER_AFTER:
			hinted = true
			Sound.play("lunch")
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
		Sound.play("lunch")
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
	return Difficulty.price(int({"tea": 0, "cheap": Balance.LUNCH_CHEAP_COST,
		"good": Balance.LUNCH_GOOD_COST}[meal]))


## Reputation of a meal eaten on time, before the bonuses of status.
static func worth(meal: String) -> int:
	return Balance.LUNCH_REP + int({"tea": 0, "cheap": Balance.LUNCH_CHEAP_REP,
		"good": Balance.LUNCH_GOOD_REP}[meal])


## Eats a meal. Returns the reputation gained (nothing happens a second time, without the
## money, or outside the window unless the hero already stood in the queue).
func eat(meal: String, minutes: int) -> int:
	if not (is_open(minutes) or (queued and minutes >= Balance.LUNCH_END)) or eaten or missed:
		return 0
	if not GameState.pay(cost(meal)):
		return 0
	eaten = true
	bonus_open = true
	DayEffects.lunch_eaten(meal)
	GameState.count("lunches")
	GameState.add_suspicion(Balance.LUNCH_SUSPICION)
	return GameState.add_rep(worth(meal))


## Extra reputation for the counter game played with the given quality (0..1).
static func bonus_rep(quality: float) -> int:
	if quality < Balance.LUNCH_BONUS_FROM:
		return 0
	var part := inverse_lerp(Balance.LUNCH_BONUS_FROM, 1.0, clampf(quality, 0.0, 1.0))
	return roundi(lerpf(Balance.LUNCH_BONUS_REP_MIN, Balance.LUNCH_BONUS_REP, part))


## Counts the bonus once, after a meal. Returns {"rep", "susp"}: what really changed. A poor
## game takes nothing away: the lunch still counts.
func reward(quality: float) -> Dictionary:
	if not bonus_open:
		return {"rep": 0, "susp": 0}
	bonus_open = false
	var before: int = GameState.run["suspicion"]
	if quality >= Balance.LUNCH_BONUS_GREAT:
		GameState.add_suspicion(Balance.LUNCH_BONUS_SUSPICION)
	var extra := bonus_rep(quality)
	return {"rep": GameState.add_rep(extra) if extra > 0 else 0,
		"susp": int(GameState.run["suspicion"]) - before}
