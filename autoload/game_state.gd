extends Node
## State of the current run and the rules that change it.

const SCENES := "res://scenes/%s.tscn"
const Suspicion := preload("res://scripts/suspicion.gd")

var run: Dictionary = {}
var positions: Array = []


func _ready() -> void:
	positions = JSON.parse_string(FileAccess.get_file_as_string("res://data/positions.json"))
	_setup_input()


func _setup_input() -> void:
	var map := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"action": [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], "pause": [KEY_ESCAPE],
	}
	for action in map:
		InputMap.add_action(action)
		for key in map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func go(scene: String) -> void:
	var path := SCENES % scene
	if not ResourceLoader.exists(path):
		push_warning("Scene is not made yet: " + scene)
		path = SCENES % "menu"
	get_tree().change_scene_to_file.call_deferred(path)
	Effects.fade_in.call_deferred()


func new_run(hero_name: String) -> void:
	run = {
		"name": hero_name, "level": 0, "rep": Balance.START_REP, "money": Balance.START_MONEY, "suspicion": 0, "day": 1,
		"relations": {}, "dead": [], "talked": [], "watch": false,
		"card": {"paper": 0, "font": 0, "emboss": 0},
		"suit": 0, "look": {"hair": 0, "glasses": 0, "care": 0},
		"car": 0, "car_model": "",
		"pending_kill": "", "roulette": false, "news": [], "warnings": 0,
		"counters": {"tasks": 0, "ontime": 0, "late": 0, "failed": 0, "lunches": 0,
			"missed_lunch": 0, "bars": 0, "kills": 0},
	}
	Stats.run_started()


func level() -> int:
	return int(run.get("level", 0))


func position_id(at_level: int = -1) -> String:
	return positions[level() if at_level < 0 else at_level]["id"]


func position_floor(at_level: int = -1) -> String:
	return positions[level() if at_level < 0 else at_level]["floor"]


func position_name(at_level: int = -1) -> String:
	return Texts.t("positions." + position_id(at_level))


# ---------------------------------------------------------------- scales

func card_points() -> int:
	var card: Dictionary = run["card"]
	return int(card["paper"]) + int(card["font"]) + int(card["emboss"])


## Status multiplies the reputation the hero earns.
func rep_multiplier() -> float:
	var look: Dictionary = run["look"]
	return 1.0 + card_points() * Balance.CARD_REP_BONUS + int(run["suit"]) * Balance.SUIT_REP_BONUS 		+ (int(look["hair"]) + int(look["glasses"]) + int(look["care"])) * Balance.LOOK_REP_BONUS


## Returns the reputation really added.
func add_rep(amount: int) -> int:
	if amount > 0:
		amount = roundi(amount * rep_multiplier())
	var before: int = run["rep"]
	run["rep"] = maxi(0, before + amount)
	return int(run["rep"]) - before


func add_money(amount: int) -> void:
	run["money"] = maxi(0, int(run["money"]) + amount)


func add_suspicion(amount: int) -> void:
	run["suspicion"] = clampi(int(run["suspicion"]) + amount, 0, Balance.SUSPICION_MAX)
	if int(run["suspicion"]) >= Balance.SUSPICION_MAX:
		run["roulette"] = true


func count(counter: String, amount: int = 1) -> void:
	run["counters"][counter] = int(run["counters"][counter]) + amount


func relation(id: String) -> int:
	return int(run["relations"].get(id, 0))


func change_relation(id: String, amount: int) -> void:
	run["relations"][id] = clampi(relation(id) + amount, -Balance.RELATION_LIMIT, Balance.RELATION_LIMIT)


func is_top() -> bool:
	return level() >= positions.size() - 1


## Reputation needed for a position. Nothing else affects promotion.
func threshold(at_level: int) -> int:
	return int(Balance.PROMOTION_REP[at_level])


## 0..1 from the current position to the next one.
func progress() -> float:
	if is_top():
		return 1.0
	var from := threshold(level())
	var to := threshold(level() + 1)
	return clampf(float(int(run["rep"]) - from) / maxf(1.0, to - from), 0.0, 1.0)


func unlocked(place: String) -> bool:
	return level() >= int(Balance.UNLOCK_LEVEL[place])


## A social action, once a day per person. Returns {"rep", "rel", "suspicion"}.
func talk(info: Dictionary, action: String) -> Dictionary:
	var id: String = info["id"]
	var result := {"rep": 0, "rel": 0, "suspicion": 0}
	if run["talked"].has(id):
		return result
	run["talked"].append(id)
	if action == "card":
		var difference := card_points() - int(info["card"])
		if difference > 0:
			result["rep"] = difference * Balance.CARD_SHOW_REP
			result["rel"] = Balance.CARD_SHOW_REL
		elif difference < 0:
			result["rep"] = Balance.CARD_SHOW_FAIL_REP
	else:
		result = (Balance.TALK[info["type"]][action] as Dictionary).duplicate()
	result["rep"] = add_rep(result["rep"])
	change_relation(id, result["rel"])
	add_suspicion(result["suspicion"])
	return result


## A director's decision about a colleague.
func decide(id: String, choice: String) -> void:
	var effect: Dictionary = Balance.DECISIONS[choice]
	add_money(effect["money"])
	add_rep(effect["rep"])
	change_relation(id, effect["rel"])
	add_suspicion(effect["suspicion"])


## Morning of the next day.
func start_new_day() -> void:
	run["day"] = int(run["day"]) + 1
	run["talked"] = []
	var news: Array = []
	if int(run["suspicion"]) > 0:
		add_suspicion(-Balance.SUSPICION_DAILY_DECAY)
		news.append(Texts.t("morning.decay"))
	var car_rep: int = Balance.CAR_MORNING_REP[int(run["car"])]
	if car_rep > 0:
		news.append(Texts.t("morning.car_rep", {"n": add_rep(car_rep)}))
	var announcement: Array = Suspicion.resolve()
	run["alarm"] = "" if announcement.is_empty() else announcement[0]
	news.append_array(announcement)
	if warnings() > 0:
		news.append(Texts.t("morning.warnings", {"n": warnings(), "max": Balance.MAX_WARNINGS}))
	run["news"] = news


func warnings() -> int:
	return int(run.get("warnings", 0))


## Called when a working day ends below the quota. Returns true if the hero is fired:
## the run is then recorded in the statistics and its save removed at once.
func give_warning() -> bool:
	run["warnings"] = warnings() + 1
	if warnings() >= Balance.MAX_WARNINGS:
		Stats.run_ended(run, "fired")
		SaveManager.delete_run()
		return true
	SaveManager.record_warnings(warnings())
	return false


## Scene that follows the morning news.
func after_morning() -> String:
	if run["roulette"]:
		return "roulette"
	if can_promote():
		return "promotion"
	return "office"


func can_promote() -> bool:
	return not is_top() and int(run["rep"]) >= threshold(level() + 1)


func promote() -> void:
	if not can_promote():
		return
	run["level"] = level() + 1
	run["talked"] = []
	Stats.reached_level(level())
	SaveManager.save_run()


## Applies the result of the roulette of fate: "nothing", "demote" or "fire".
func apply_fate(outcome: String) -> void:
	run["roulette"] = false
	run["fate_floor"] = level() == 0  # demoted while already at the bottom
	match outcome:
		"nothing":
			run["suspicion"] = Balance.SUSPICION_AFTER_NOTHING
		"demote":
			run["suspicion"] = Balance.SUSPICION_AFTER_DEMOTE
			run["level"] = maxi(0, level() - 1)
			run["rep"] = threshold(level())
			Stats.demoted()
		"fire":
			Stats.run_ended(run, "fired")
			SaveManager.delete_run()
			return
	SaveManager.save_run()


# ---------------------------------------------------------------- shopping

func can_pay(price: int) -> bool:
	return int(run["money"]) >= price


func pay(price: int) -> bool:
	if not can_pay(price):
		return false
	add_money(-price)
	return true


func visit_bar() -> void:
	add_rep(Balance.BAR_REP)
	add_suspicion(Balance.BAR_SUSPICION)
	count("bars")


func car_name() -> String:
	var model: String = run["car_model"]
	if not model.is_empty():
		return Texts.t("street.car_" + model)
	return str(Texts.raw("street.car_items")[int(run["car"])])
