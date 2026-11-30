extends Control
## Short "what to do next" lines for a new player. They sit in the side panel, never over the
## floor. A hint goes away for good once the player has done what it says. A child of the HUD.
## Remembered in Config under "hints_done" (needs an empty list as its default in
## data/settings.json to outlive the game; without it the memory lasts until the game is closed).

const Wardrobe := preload("res://scripts/wardrobe.gd")
const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const Mask := preload("res://scripts/mask.gd")
const MEMORY := "hints_done"
const BOX := Rect2(483, 253, 154, 44)
const MIN_SHOWN := 1.2        # a hint stays at least this long, so that it does not flicker
const REMINDER := 8.0         # a hint with nothing to press goes away after this long
const MOVE_PIXELS := 64.0     # walking this far means the keys are understood
const URGENT := 0.35          # share of a deadline left when it presses (as on the task bars)
const QUOTA_LEFT := 0.3       # share of the day left when a quota not met is worth a word
const ADVICE := ["quota_met", "quota_short", "lock", "assistant", "shark"]   # may be ignored
const SHOPS := {"watch": "watch", "suit": "atelier", "card": "cards"}   # where each kind is sold

const GAMES := ["sort", "report", "meeting", "file", "copier", "phone", "coffee", "paper", "jam", "stamp",
	"contract"]

var office: Node
var learned: Dictionary = {}
var current := ""             # name of the hint on screen ("hints.<name>"), "" if none
var shown_for := 0.0
var alpha := 0.0
var label: Label
var _walked := 0.0
var _last_pos := Vector2.INF
var _tasks_seen: Array = []   # [task, step, carried by the assistant] a frame ago


## Names of the hints already done, in this game and the ones before.
static func memory() -> Dictionary:
	var done := {}
	for saved: Variant in [Engine.get_meta(MEMORY, []), Config.get_value(MEMORY)]:
		if saved is Array:
			for name_of_hint in saved:
				done[str(name_of_hint)] = true
	return done


## A hint is done: also for a screen that shows a line of its own (the night street).
static func remember(name_of_hint: String) -> void:
	var done := memory()
	done[name_of_hint] = true
	Engine.set_meta(MEMORY, done.keys())
	Config.set_value(MEMORY, done.keys())


## Every hint comes again ("Show the hints again" in the settings).
static func forget_all() -> void:
	Engine.set_meta(MEMORY, [])
	Config.set_value(MEMORY, [])


func setup(owner_office: Node) -> void:
	office = owner_office
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	learned = memory()
	Config.changed.connect(_on_setting)
	label = UI.label(self, "", BOX.position + Vector2(17, 4), Vector2(BOX.size.x - 21, BOX.size.y - 6), 11)
	label.max_lines_visible = 3
	label.modulate.a = 0.0


## The player has done what a hint says: it will not come again.
func learn(name_of_hint: String) -> void:
	if learned.has(name_of_hint):
		return
	learned[name_of_hint] = true
	remember(name_of_hint)


## The memory was emptied while this office is open: it starts to explain again.
func _on_setting(key: String) -> void:
	if key != MEMORY or not (Config.get_value(MEMORY) as Array).is_empty():
		return
	learned = {}
	current = ""
	shown_for = 0.0
	alpha = 0.0
	_walked = 0.0


func _step_hint(step: Dictionary) -> String:
	if step.has("person"):
		return "deliver"
	var game: String = step.get("game", "")
	return game if game in GAMES else "object"


## Is the hero within reach of something a task points at?
func _at_goal(target: Dictionary) -> bool:
	if target.is_empty():
		return false
	if target["kind"] == "person":
		return not office.tasks.task_for_person(target["person"].info["id"]).is_empty()
	if target["kind"] == "object":
		return not office.tasks.task_for_object(target["object"]).is_empty()
	return false


func _urgent() -> bool:
	return office.tasks.active.any(func(task): return not task.get("with_assistant", false) \
		and task["time_left"] / task["time"] <= URGENT)


## Is the day running out with the quota not met?
func _short_of_quota() -> bool:
	return office.day_part() >= 1.0 - QUOTA_LEFT and office.tasks.done < office.quota() \
		and not office.chair_ready()


## Notices what the player has just done.
func _watch() -> void:
	var pos: Vector2 = office.player.pos
	if _last_pos != Vector2.INF:
		_walked += pos.distance_to(_last_pos)
	_last_pos = pos
	if _walked >= MOVE_PIXELS:
		learn("move")
	var tasks: RefCounted = office.tasks
	for entry in _tasks_seen:
		var task: Dictionary = entry[0]
		if task["step"] > entry[1] and not entry[2]:
			learn(_step_hint(task["steps"][entry[1]]))
	_tasks_seen = tasks.active.map(func(task): return [task, task["step"], task.get("with_assistant", false)])
	if not tasks.active.is_empty():
		learn("find_task")
		if _at_goal(office.nearest()):
			learn("follow_arrow")
	if office.lunch.eaten:
		learn("lunch")
	if Mask.on:
		learn("shark")
	if office.assistant and office.assistant.is_busy():
		learn("assistant")
	# advice that may be ignored does not stay for ever
	if current in ADVICE and shown_for >= REMINDER:
		learn(current)
	if current == "quota_short" and tasks.done >= office.quota():
		learn(current)
	if current == "lock" and not Wardrobe.capped():
		learn(current)
	if current == "deadline" and shown_for >= MIN_SHOWN and (not _urgent() or shown_for >= REMINDER):
		learn("deadline")
	if current == "full_hands" and tasks.active.size() < Balance.MAX_ACTIVE:
		learn("full_hands")


## The most useful hint for this very moment.
func _wanted() -> String:
	var tasks: RefCounted = office.tasks
	var target: Dictionary = office.nearest()
	var lunch: RefCounted = office.lunch
	# a thief at work does not wait
	if not learned.has("thief") and not office.thieves.threats().is_empty():
		return "thief"
	# without a watch the hero learns about lunch only when his stomach tells him
	if not learned.has("lunch") and lunch.is_open(office.clock()) and not lunch.eaten \
			and (Wardrobe.has_watch() or lunch.hinted):
		return "lunch"
	if not learned.has("full_hands") and tasks.active.size() >= Balance.MAX_ACTIVE and not target.is_empty() \
			and target["kind"] == "person" and not tasks.offer_from(target["person"].info["id"]).is_empty():
		return "full_hands"
	if not learned.has("deadline") and _urgent():
		return "deadline"
	if not learned.has("quota_short") and _short_of_quota():
		return "quota_short"
	if not learned.has("lock") and Wardrobe.capped():
		return "lock"
	if not learned.has("move"):
		return "move"
	# the mechanic of the game's name, as soon as there is work to hurry with
	if not learned.has("shark") and learned.has("find_task") and not Mask.hungry:
		return "shark"
	if not learned.has("quota_met") and tasks.done >= office.quota():
		return "quota_met"
	if not learned.has("action") and not target.is_empty():
		return "action"
	if tasks.active.is_empty():
		if not learned.has("find_task") and not tasks.offers.is_empty():
			return "find_task"
	else:
		var at_goal := _at_goal(target)
		if not learned.has("assistant") and office.assistant and not office.assistant.is_busy() \
				and not at_goal and not tasks.delegatable().is_empty():
			return "assistant"
		# the task the hero is standing at explains itself first
		var order: Array = tasks.active.duplicate()
		if at_goal:
			order.push_front(tasks.task_for_person(target["person"].info["id"]) if target["kind"] == "person"
				else tasks.task_for_object(target["object"]))
		for task in order:
			if task.get("with_assistant", false):
				continue
			if not learned.has("follow_arrow"):
				return "follow_arrow"
			var name_of_hint := _step_hint(tasks.step_of(task))
			if not learned.has(name_of_hint):
				return name_of_hint
	if not learned.has("pause") and tasks.done > 0:
		return "pause"
	return ""


## The words of a hint, with the facts of the moment.
func text_of(name_of_hint: String) -> String:
	var args := {}
	if name_of_hint == "quota_short":
		args = {"n": maxi(0, office.quota() - office.tasks.done)}
	elif name_of_hint == "lock":
		var missing := Wardrobe.missing()
		var kind: String = "watch" if missing.is_empty() else missing[0]
		args = {"item": Texts.t("lock.kind_" + kind), "place": Texts.t("street.places." + SHOPS[kind])}
	return Texts.t("hints." + name_of_hint, args)


func _process(delta: float) -> void:
	if not office:
		return
	if office.day_over:
		current = ""
		alpha = 0.0
	else:
		_watch()
		# under a window the line stays until its action is done; a mini-game explains itself
		var wanted := "" if learned.has(current) else current
		if office.working():
			wanted = ""
		elif not office.busy():
			wanted = _wanted()
			shown_for += delta
		var step := delta * 5.0 if Effects.on("ui_animations") else 1.0
		var leaving: bool = wanted != current and (current == "" or learned.has(current)
			or shown_for >= MIN_SHOWN or office.working() or wanted == "thief")
		if leaving:
			alpha = maxf(0.0, alpha - step)
			if alpha <= 0.0:
				current = wanted
				shown_for = 0.0
		elif current != "":
			alpha = minf(1.0, alpha + step)
	if current != "" and not learned.has(current):   # a line on its way out keeps its words
		label.text = text_of(current)
	label.modulate.a = alpha
	queue_redraw()


## Listens to the keys without taking them away from anyone.
func _input(event: InputEvent) -> void:
	if not office or not (event is InputEventKey) or not event.pressed or event.echo or office.busy():
		return
	if event.is_action("action"):
		var target: Dictionary = office.nearest()
		if not target.is_empty():
			learn("action")
			if target["kind"] == "thief":
				learn("thief")
	elif event.is_action("pause"):
		learn("pause")
		if office.tasks.done >= office.quota():
			learn("quota_met")


func _draw() -> void:
	if alpha <= 0.0:
		return
	var accent := UITheme.accent()
	# a new line blinks its frame to be noticed
	var fresh := Effects.on("ui_animations") and shown_for < 1.6 and int(shown_for * 5.0) % 2 == 0
	var height := clampf(UI.text_height(label.text, BOX.size.x - 21) + 8.0, 22.0, BOX.size.y)
	var box := Rect2(BOX.position, Vector2(BOX.size.x, height))
	var ring := Color(Color.WHITE if fresh else accent, alpha)
	Art.patch(self, "ui/hint", box, 0, Color(1, 1, 1, alpha))
	Art.patch(self, "ui/hint_frame", box, 0, ring)
	Icons.draw(self, "arrow", BOX.position + Vector2(4, 5), Color(accent, alpha), 1, false)
