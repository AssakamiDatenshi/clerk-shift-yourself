extends "res://scripts/activities/activity.gd"
## The copier: put the original straight, set the number of copies, wait, take them. The
## state lives in the task, so the machine goes on copying while the hero is away.

const DayEffects := preload("res://scripts/day_effects.gd")
const PHASES := ["place", "count", "wait", "take"]
const GLASS := Rect2(170, 130, 140, 110)
const SHEET := Vector2(60, 76)

var state: Dictionary = {}


func setup() -> void:
	total = PHASES.size()
	var task: Dictionary = window.task
	if not task.has("copier"):
		var far: int = Balance.COPIER_SKEW
		task["copier"] = {"phase": "place", "x": [-1, 1].pick_random() * randi_range(1, far),
			"y": [-1, 1].pick_random() * randi_range(1, far), "copies": 1, "penalty": 0.0, "wait": 0.0,
			"ordered": randi_range(int(Balance.COPIER_COPIES[0]), int(Balance.COPIER_COPIES[1]))}
	state = task["copier"]
	count = PHASES.find(state["phase"])
	penalty = state["penalty"]


func title() -> String:
	return Texts.t("work.game.copier.title_" + str(state["phase"]), {"n": state["ordered"]})


func note() -> String:
	return Texts.t("work.game.copier.note_" + str(state["phase"]))


func press(action: String) -> void:
	match state["phase"]:
		"place":
			if WAYS.has(action):
				var far: int = Balance.COPIER_SKEW
				state["x"] = clampi(state["x"] + WAYS[action].x, -far, far)
				state["y"] = clampi(state["y"] + WAYS[action].y, -far, far)
				Sound.play("tick")
			elif action == "action":
				_next("count", (absi(state["x"]) + absi(state["y"])) * Balance.COPIER_SKEW_COST)
		"count":
			if action == "move_up" or action == "move_down":
				state["copies"] = clampi(state["copies"] + (1 if action == "move_up" else -1), 1,
					int(Balance.COPIER_COPIES[1]) + 3)
				Sound.play("tick")
			elif action == "action":
				state["wait"] = float(Balance.COPIER_SECONDS[level])
				var wrong := absi(state["copies"] - state["ordered"])
				_next("wait", mini(wrong, 2) * Balance.COPIER_COUNT_COST)
		"take":
			if action == "action":
				advance("paper")


func _next(phase: String, cost: float) -> void:
	state["phase"] = phase
	window.task["carry"] = false   # the original stays in the machine
	spot = GLASS.get_center()
	if cost > 0.0:
		state["penalty"] = float(state["penalty"]) + cost
		spoil(cost)
	else:
		advance("paper")


func update(delta: float) -> void:
	if state["phase"] == "wait":
		# in the office the task manager counts the time down, also while the window is closed
		if window.task.get("local", false):
			state["wait"] = float(state["wait"]) - delta / DayEffects.work_mult()
		if state["wait"] <= 0.0:
			state["phase"] = "take"
	if state["phase"] == "take" and count < PHASES.size() - 1:
		count = PHASES.size() - 1
		window.good("done", GLASS.get_center())


func hint() -> String:
	match state["phase"]:
		"place":
			if state["x"] != 0:
				return "move_left" if state["x"] > 0 else "move_right"
			if state["y"] != 0:
				return "move_up" if state["y"] > 0 else "move_down"
			return "action"
		"count":
			if state["copies"] != state["ordered"]:
				return "move_up" if state["copies"] < state["ordered"] else "move_down"
			return "action"
		"take":
			return "action"
	return ""


func draw() -> void:
	var phase: String = state["phase"]
	if phase == "place":
		if not pic("copier_glass", GLASS.position - Vector2(8, 8)):
			box(GLASS.grow(8), Color("cfccc0"))
			box(GLASS, Color("1d3340"))
		var middle := GLASS.get_center()
		sheet(middle + Vector2(state["x"], state["y"]) * 8.0, SHEET, Color("d64045"))
		# the corner marks the sheet has to meet
		var aim := Rect2(middle - SHEET / 2.0, SHEET).grow(3)
		var straight: bool = state["x"] == 0 and state["y"] == 0
		for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at: Vector2 = aim.position + aim.size * corner
			var way: Vector2 = Vector2.ONE - corner * 2.0
			var mark := int(corner.x + corner.y * 2.0) + (4 if straight else 0)
			if pic("copier_mark", at - corner * 12.0, mark):
				continue
			box(Rect2(at, Vector2(12, 2) * way).abs(), GOOD if straight else GOLD)
			box(Rect2(at, Vector2(2, 12) * way).abs(), GOOD if straight else GOLD)
		key_cap(Vector2(366, 186), "E", straight, 30)
		return
	# the machine from the front
	if not pic("copier_machine", Vector2(150, 150)):
		box(Rect2(150, 150, 180, 104), Color("cfccc0"))
		box(Rect2(150, 150, 180, 14), Color("9b988c"))
		box(Rect2(164, 176, 96, 34), Color("13251c"))
		box(Rect2(262, 238, 82, 8), Color("55524a"))
	var lamp := GOOD if phase == "take" else GOLD if phase == "wait" else Color("55524a")
	if phase == "wait" and int(Time.get_ticks_msec() / 250) % 2 == 0:
		lamp = Color("55524a")
	var light := 2 if phase == "take" else 1 if lamp == GOLD else 0   # frame of the lamp
	if not pic("copier_lamp", Vector2(299, 177), light):
		box(Rect2(300, 178, 14, 14), lamp)
	if phase == "count":
		text(Vector2(164, 202), "× %d" % state["copies"], 96, GOOD, 15)
		key_cap(Vector2(356, 178), ARROWS["move_up"])
		key_cap(Vector2(356, 206), ARROWS["move_down"])
		sheet(Vector2(110, 186), Vector2(46, 58), Color("d64045"))
		text(Vector2(80, 240), "× %d" % state["ordered"], 60, GOLD, 15)
	elif phase == "wait":
		var part := 1.0 - clampf(float(state["wait"]) / float(Balance.COPIER_SECONDS[level]), 0.0, 1.0)
		text(Vector2(164, 202), "%d%%" % int(part * 100.0), 96, GOOD, 15)
		if not patch("bar_back", Rect2(164, 220, 152, 8)):
			box(Rect2(164, 220, 152, 8), DARK)
		if not patch("bar_fill", Rect2(164, 220, roundf(152.0 * part), 8)):
			box(Rect2(164, 220, roundf(152.0 * part), 8), GOOD)
		if Effects.on("ui_animations"):
			# the light of the scanner runs along the lid
			var scan := Vector2(154 + fmod(Time.get_ticks_msec() * 0.15, 164.0), 152)
			if not pic("copier_scan", scan):
				box(Rect2(scan, Vector2(8, 10)), Color(0.7, 1.0, 0.8))
	else:
		text(Vector2(164, 202), "× %d" % state["copies"], 96, GOOD, 15)
		for i in mini(int(state["copies"]), 8):
			sheet(Vector2(366 + i * 2, 240 - i * 4), Vector2(40, 22), INK, false)
		key_cap(Vector2(110, 200), "E", true, 30)
