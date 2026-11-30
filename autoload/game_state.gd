extends Node
## State of the current run and the rules that change it.

const SCENES := "res://scenes/%s.tscn"
const Suspicion := preload("res://scripts/suspicion.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const BossLetter := preload("res://scripts/boss_letter.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const DayEvents := preload("res://scripts/day_events.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const Grooming := preload("res://scripts/grooming.gd")
const Mask := preload("res://scripts/mask.gd")
const NAME_LENGTH := 14   # the longest hero name, as the name field: longer ones run into the HUD
const TOP_CARS := ["rossetti", "castellan"]   # the made-up makes of the top tier

var run: Dictionary = {}
var next_difficulty := "intern"   # chosen on the screen before the name of a new run
var positions: Array = []
var leaving := false      # a scene change is on its way
var last_penalty := ""    # what the last day below the quota brought: "warning", "demoted", "reset", "fired"
var warning_roll := -1.0  # checks only: 0..1 decides the last warning instead of chance


func _ready() -> void:
	positions = JSON.parse_string(FileAccess.get_file_as_string("res://data/positions.json"))
	_setup_input()


func _setup_input() -> void:
	var map := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"action": [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], "pause": [KEY_ESCAPE], "assistant": [KEY_Q],
		# the Shark mask (scripts/mask.gd): the left Shift only - Windows opens Filter Keys when the
		# right one is held for 8 s; K for a keyboard where Shift opens sticky keys
		"shift": [KEY_SHIFT, KEY_K],
	}
	for action in map:
		InputMap.add_action(action)
		for key in map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if action == "shift" and key == KEY_SHIFT:
				event.location = KEY_LOCATION_LEFT
			InputMap.action_add_event(action, event)


## Changes the scene. Until the new one is there, further calls and all input are ignored:
## a second key press in the same frame would otherwise repeat the choice (a new run
## counted twice, a day skipped).
## What a screen leaves for the next one (the office hands the street its last picture for the
## unbroken way out). The next screen takes it with take_handover().
var handover: Dictionary = {}


## Changes the screen. fade false: no dark fade between them (the next screen carries on
## the picture of this one by itself).
func go(scene: String, fade: bool = true) -> void:
	if leaving:
		return
	var path := SCENES % scene
	if not ResourceLoader.exists(path):
		push_warning("Scene is not made yet: " + scene)
		path = SCENES % "menu"
	leaving = true
	get_tree().root.set_disable_input(true)
	_change.call_deferred(path)
	if fade:
		Effects.fade_in.call_deferred()


func take_handover() -> Dictionary:
	var given := handover
	handover = {}
	return given


func _change(path: String) -> void:
	var tree := get_tree()
	if tree.change_scene_to_file(path) == OK:
		await tree.scene_changed
	leaving = false
	tree.root.set_disable_input(false)


func new_run(hero_name: String, difficulty: String = "") -> void:
	run = fresh_run(clean_name(hero_name))
	run["difficulty"] = Difficulty.valid(next_difficulty if difficulty.is_empty() else difficulty)
	Stats.run_started(run["difficulty"])


## The state at the start of a run: every key a save has to hold.
func fresh_run(hero_name: String) -> Dictionary:
	return {
		"name": hero_name, "difficulty": "intern", "level": 0, "rep": Balance.START_REP, "money": Balance.START_MONEY, "suspicion": 0, "day": 1,
		"relations": {}, "dead": [], "talked": [], "watch": "", "watches": [],
		# the letter from the boss: {} or {"reason"}, the day of the last one and the counters then
		"letter": {}, "letter_day": 0, "letter_mark": {"late": 0, "failed": 0, "missed_lunch": 0, "kills": 0},
		"welcome": false,                      # promoted by the wheel: the welcome is still to be shown
		"seed": randi(), "known_thieves": [],  # who the thieves are, and which the hero has seen
		"card": "card_plain", "cards": ["card_plain"],
		"suit": "suit_start", "suits": ["suit_start"], "look": {"hair": 0, "glasses": 0, "care": 0},
		"car": 0, "car_model": "",
		"pending_kill": "", "news": [], "warnings": 0,
		"warning_news": "",                    # "demoted" or "reset": the next morning tells
		# food, medicine and hunger (scripts/day_effects.gd): bought this evening, active today
		"meds_bought": [], "meds": {}, "med_gap": 0, "dinner": false, "lunch_today": "",
		"satiety": Balance.SATIETY_START, "snacks": 0, "water": false,
		"haircut_day": 1,   # the day of the last haircut (scripts/grooming.gd)
		"event": "",        # the event of today (scripts/day_events.gd), "" on an ordinary day
		"cabinet": Cabinet.fresh(),            # the hero's office: see scripts/cabinet.gd
		"counters": {"tasks": 0, "ontime": 0, "late": 0, "failed": 0, "lunches": 0,
			"missed_lunch": 0, "bars": 0, "kills": 0},
	}


## One line without control characters and braces, not too long, never empty.
func clean_name(text: String) -> String:
	var result := ""
	for i in text.length():
		var code := text.unicode_at(i)
		if code >= 32 and code != 127 and not text[i] in ["{", "}"]:
			result += text[i]
	result = result.strip_edges().left(NAME_LENGTH).strip_edges()
	return Texts.t("name.placeholder") if result.is_empty() else result


## A run read from disk, safe to play: whatever is missing (an older save) or broken is
## taken from a fresh run, numbers are kept inside their ranges.
func repaired(saved: Dictionary) -> Dictionary:
	var result: Dictionary = _filled(fresh_run(""), _modern(saved))
	result["name"] = clean_name(result["name"])
	result["difficulty"] = Difficulty.valid(result["difficulty"])
	result["level"] = clampi(result["level"], 0, positions.size() - 1)
	result["day"] = maxi(1, result["day"])
	result["haircut_day"] = clampi(result["haircut_day"], 1, result["day"])
	result["suspicion"] = clampi(result["suspicion"], 0, Balance.SUSPICION_MAX)
	for key in ["rep", "money", "warnings"]:
		result[key] = maxi(0, result[key])
	for part in Balance.LOOK_PRICES:
		result["look"][part] = clampi(result["look"][part], 0, Balance.LOOK_PRICES[part].size() - 1)
	for kind in Wardrobe.KINDS:
		var known: Array = Wardrobe.models(kind).map(func(model): return model["id"])
		var owned: Array = result[Wardrobe.OWNED[kind]].filter(func(id): return id in known)
		var starter: String = Wardrobe.STARTER[kind]
		if starter != "" and not starter in owned:
			owned.append(starter)
		result[Wardrobe.OWNED[kind]] = owned
		if not result[kind] in owned:
			result[kind] = starter
	result["car"] = clampi(result["car"], 0, Balance.CAR_PRICES.size() - 1)
	if not result["car_model"] in TOP_CARS:
		# saves made before the makes got their made-up names: the yellow one's id began with "l"
		var old := str(result["car_model"])
		result["car_model"] = "" if result["car"] < 3 or old.length() != 5 and old.length() != 7 			else TOP_CARS[1] if old.begins_with("l") else TOP_CARS[0]
	for counter in result["counters"]:
		result["counters"][counter] = maxi(0, int(result["counters"][counter]))
	if not result["letter"].is_empty() and not result["letter"].get("reason") in BossLetter.REASONS:
		result["letter"] = {}
	for counter in result["letter_mark"]:
		result["letter_mark"][counter] = maxi(0, int(result["letter_mark"][counter]))
	for key in ["dead", "talked", "news", "known_thieves"]:
		result[key] = result[key].filter(func(item): return item is String)
	DayEffects.repair(result)
	DayEvents.repair(result)
	Cabinet.repair(result)
	if not result["warning_news"] in ["demoted", "reset"]:
		result["warning_news"] = ""
	var relations: Dictionary = result["relations"]
	for id in relations.keys():
		if not (relations[id] is int or relations[id] is float):
			relations.erase(id)
	return result


## Saves of earlier versions kept a flag for the watch, a number for the suit and a flag for
## a pending roulette of fate.
func _modern(saved: Dictionary) -> Dictionary:
	var result: Dictionary = saved.duplicate(true)
	if result.get("watch") is bool:
		result["watches"] = ["watch_digital"] if result["watch"] else []
		result["watch"] = "watch_digital" if result["watch"] else ""
	if result.get("suit") is int or result.get("suit") is float:
		var old: String = ["suit_start", "suit_navy", "suit_black"][clampi(int(result["suit"]), 0, 2)]
		result["suits"] = ["suit_start", old]
		result["suit"] = old
	if result.get("card") is Dictionary:
		# cards used to be three parts bought one by one: their sum is the tier of the model now
		var points := 0
		for value in (result["card"] as Dictionary).values():
			points += int(value) if value is int or value is float else 0
		points = clampi(points, 0, Balance.CARD_MAX)
		var model: String = Balance.CARDS.filter(func(entry): return entry["tier"] == points)[0]["id"]
		result["cards"] = ["card_plain"] if points == 0 else ["card_plain", model]
		result["card"] = model
	if not result.has("haircut_day") and (result.get("day") is int or result.get("day") is float):
		result["haircut_day"] = int(result["day"])   # an older save starts with a fresh cut
	var roulette: Variant = result.get("roulette")
	var letter: Variant = result.get("letter")
	if roulette is bool and roulette and (not letter is Dictionary or letter.is_empty()):
		result["letter"] = {"reason": "rumors"}
	result.erase("roulette")
	# A save without a seed must build the same floors on every load, also before the next
	# morning writes the seed down: it is derived from something the run never changes.
	var seed_value: Variant = result.get("seed")
	if not (seed_value is int or seed_value is float):
		result["seed"] = str(result.get("name", "")).hash()
	return result


## base with the values of saved that have the same kind; keys unknown to base are kept.
func _filled(base: Dictionary, saved: Dictionary) -> Dictionary:
	var result: Dictionary = saved.duplicate(true)
	for key in base:
		var wanted: Variant = base[key]
		var value: Variant = result.get(key)
		if wanted is int:
			result[key] = int(value) if value is int or value is float else wanted
		elif wanted is float:
			result[key] = float(value) if value is int or value is float else wanted
		elif typeof(value) != typeof(wanted):
			result[key] = wanted
		elif wanted is Dictionary and not wanted.is_empty():
			result[key] = _filled(wanted, value)
	return result


func level() -> int:
	return int(run.get("level", 0))


func position_id(at_level: int = -1) -> String:
	return positions[level() if at_level < 0 else at_level]["id"]


func position_floor(at_level: int = -1) -> String:
	return positions[level() if at_level < 0 else at_level]["floor"]


func position_name(at_level: int = -1) -> String:
	return Texts.t("positions." + position_id(at_level))


# ---------------------------------------------------------------- scales

## The tier of the card the hero hands out.
func card_points() -> int:
	return Wardrobe.tier("card")


## Status multiplies the reputation the hero earns.
func rep_multiplier() -> float:
	var look: Dictionary = run["look"]
	return 1.0 + card_points() * Balance.CARD_REP_BONUS + Wardrobe.bonus() 		+ (int(look["hair"]) + int(look["glasses"]) + int(look["care"])) * Balance.LOOK_REP_BONUS


## Returns the reputation really added.
func add_rep(amount: int) -> int:
	if amount > 0:
		amount = roundi(amount * rep_multiplier() * DayEffects.rep_mult() * Mask.rep_mult())
	var before: int = run["rep"]
	var after := maxi(0, before + amount)
	if amount > 0 and not Wardrobe.missing().is_empty():
		after = mini(after, maxi(before, Wardrobe.rep_cap()))
	run["rep"] = after
	return int(run["rep"]) - before


func add_money(amount: int) -> void:
	run["money"] = maxi(0, int(run["money"]) + amount)


func add_suspicion(amount: int) -> void:
	run["suspicion"] = clampi(int(run["suspicion"]) + Difficulty.suspicion(amount), 0, Balance.SUSPICION_MAX)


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
	return roundi(Balance.PROMOTION_REP[at_level] * Difficulty.value("rep_need"))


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
	DayEffects.next_day()   # tonight's purchases and today's lunch decide about tomorrow
	run["day"] = int(run["day"]) + 1
	run["talked"] = []
	var news: Array = []   # [text key, values], see write_news
	if int(run["suspicion"]) > 0:
		add_suspicion(-Balance.SUSPICION_DAILY_DECAY)
		news.append(["morning.decay", {}])
	var car_rep: int = Balance.CAR_MORNING_REP[int(run["car"])]
	if car_rep > 0:
		news.append(["morning.car_rep", {"n": add_rep(car_rep)}])
	news.append_array(Suspicion.resolve())
	if str(run.get("warning_news", "")) != "":
		news.append(["morning.penalty_" + str(run["warning_news"]), {"level": level()}])
		run["warning_news"] = ""
	if Grooming.overdue() > 0:
		news.append(["morning.untidy", {"n": Grooming.days_since()}])
	if level() >= Balance.ASSISTANT_FROM_LEVEL and not Cabinet.hired():
		news.append(["morning.no_helper", {}])
	if warnings() > 0:
		news.append(["morning.warnings", {"n": warnings(), "max": Balance.MAX_WARNINGS}])
	Cabinet.morning(news)    # the rent of the hero's office and the assistant's wage
	BossLetter.deliver(run)  # kept in the morning save: quitting cannot reroll it
	if not Wardrobe.missing().is_empty():
		news.append(["morning.need", {"kinds": Wardrobe.missing(), "level": level()}])
	DayEvents.next_day(run, news)   # kept in the morning save as well; told first
	run["news_data"] = news
	write_news()


## The morning news in the current language. They are written again after loading a save,
## so that a language switched in between does not leave them in the old one.
func write_news() -> void:
	var lines: Array = []
	var alarm := ""
	for item in run.get("news_data", []):
		if not (item is Array and item.size() == 2 and item[0] is String and item[1] is Dictionary):
			continue
		var values: Dictionary = item[1].duplicate()
		if values.has("person"):
			var info: Dictionary = Suspicion.Staff.find(str(values["person"]))
			if info.is_empty():
				continue
			values["name"] = info["name"]
		if str(item[0]).begins_with("morning.penalty_"):
			values["position"] = position_name(int(values.get("level", level())))
		if values.get("kinds") is Array:  # what the position asks for, in the current language
			var wanted: Array = []
			for kind in values["kinds"]:
				if kind in Wardrobe.KINDS:
					var id := Wardrobe.cheapest(kind, Wardrobe.required(kind, int(values.get("level", level()))))
					var key := "wardrobe.wear_" if Wardrobe.owns(kind, id) else "wardrobe.buy_"
					wanted.append(Texts.t(key + kind, {"item": Wardrobe.title(kind, id)}))
			values["list"] = ", ".join(wanted)
		var line := Texts.t(item[0], values)
		if str(item[0]).begins_with("morning.murder"):
			alarm = line
		lines.append(line)
	run["news"] = lines
	run["alarm"] = alarm
	run["news_language"] = Texts.language


func warnings() -> int:
	return int(run.get("warnings", 0))


## Called when a working day ends below the quota. The last warning takes the hero one
## position down; only now and then it fires him instead. Returns true if he is fired: the
## run is then recorded in the statistics and its save removed at once. last_penalty tells
## what happened. Either way the result is on disk at once, so quitting cannot undo it.
func give_warning() -> bool:
	run["warnings"] = warnings() + 1
	if warnings() < Balance.MAX_WARNINGS:
		last_penalty = "warning"
		SaveManager.record_warnings(warnings())
		return false
	var roll := warning_roll if warning_roll >= 0.0 else randf()
	if roll < Balance.WARNING_FIRE_CHANCE:
		last_penalty = "fired"
		Stats.run_ended(run, "fired")
		SaveManager.delete_run()
		return true
	_demote_for_warnings()
	return false


## One position down, the reputation of that position and a clean record. An intern has
## nowhere to go: his reputation and warnings are wiped (and no demotion is counted).
func _demote_for_warnings() -> void:
	var lower := level() > 0
	last_penalty = "demoted" if lower else "reset"
	if lower:
		Stats.demoted()
	var at_level := maxi(0, level() - 1)
	var changes := {"level": at_level, "rep": threshold(at_level), "warnings": 0, "talked": [], "welcome": false}
	run.merge(changes.duplicate(true), true)
	run["warning_news"] = last_penalty
	# the saved morning gets the news at once: a replay of the day will not add it again
	changes["warning_news"] = ""
	SaveManager.record_penalty(changes, ["morning.penalty_" + last_penalty, {"level": at_level}])


## Scene that follows the morning news.
func after_morning() -> String:
	if not run["letter"].is_empty():
		return "roulette"
	if run["welcome"] or can_promote():
		return "promotion"
	return "office"


## Enough reputation, and the suit and watch the position asks for.
func can_promote() -> bool:
	return not is_top() and int(run["rep"]) >= threshold(level() + 1) and Wardrobe.missing().is_empty()


## Called by the promotion screen: moves one position up, unless the wheel of fate has
## already done it and only the welcome is left to show.
func promote() -> void:
	if run["welcome"]:
		run["welcome"] = false
		SaveManager.save_run()
		return
	if not can_promote():
		return
	run["level"] = level() + 1
	run["talked"] = []
	Stats.reached_level(level())
	SaveManager.save_run()


## Applies the sector of the wheel of fate ("nothing", "demote", "fire" or "promote"),
## consumes the letter and saves.
func apply_fate(outcome: String) -> void:
	BossLetter.close(run)
	run["fate_floor"] = level() == 0  # demoted while already at the bottom
	match outcome:
		"nothing":
			run["suspicion"] = mini(int(run["suspicion"]), Balance.SUSPICION_AFTER_NOTHING)
		"demote":
			run["suspicion"] = mini(int(run["suspicion"]), Balance.SUSPICION_AFTER_DEMOTE)
			run["level"] = maxi(0, level() - 1)
			run["rep"] = threshold(level())
			run["talked"] = []
			run["welcome"] = false
			Stats.demoted()
		"promote":
			run["suspicion"] = mini(int(run["suspicion"]), Balance.SUSPICION_AFTER_NOTHING)
			if not is_top():  # the boss decides: neither reputation nor clothes are asked about
				run["level"] = level() + 1
				run["rep"] = maxi(int(run["rep"]), threshold(level()))
				run["talked"] = []
				run["welcome"] = true
				Stats.reached_level(level())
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
