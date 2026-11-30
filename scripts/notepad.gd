extends Control
## The list of assignments as a clipboard: title, reward and a bar of the deadline for every
## task. Urgent ones are lit red, a rush one carries a bolt; a finished or failed one gets its
## stamp and slides away, the others move up. The header counts the daily quota.

const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const URGENT := TaskManager.URGENT   # share of a deadline left when a line turns red and blinks
const SIZE := Vector2(156, 184)
const HEADER := 20.0
const TEXT_WIDTH := 138.0
const LINE := 11.0
const STAMP_SECONDS := 0.55   # a leaving task shows its stamp, then slides away
const LEAVE_SECONDS := 0.9
const LIGHT_SECONDS := 0.7
const INK := Color("2b2238")
const PENCIL := Color("6a5f7a")
const HELP := Color("2b6ab0")   # everything of the assistant
const RUSH := Color("e0206e")   # the bolt of a rush assignment (no light: red is for a deadline)
const SLOT := 11.0              # height of a line of his part of the board

var office: Node
var cards: Array = []     # {"task", "title", "y", "age", "light", "step", "state", "gone", "part"}
var time := 0.0
var _done := 0
var _hop := 0.0           # the quota jumps when a task is counted
var _lines := 3           # lines a title may take now


func setup(owner_office: Node) -> void:
	office = owner_office
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_done = office.tasks.done


func _process(delta: float) -> void:
	if not office:
		return
	time += delta
	var animated := Effects.on("ui_animations")
	_hop = maxf(0.0, _hop - delta)
	var tasks: RefCounted = office.tasks
	if tasks.done > _done:
		_hop = 0.5
	_done = tasks.done
	# cards whose task is no longer in work start to leave: finished, late or taken away
	for card in cards:
		var old: Dictionary = card["task"]
		if card["state"] != "live":
			continue
		if tasks.active.any(func(task): return is_same(task, old)):
			if old.get("with_assistant", false):
				card["state"] = "given"   # handed over: it leaves for the lines below
			continue
		if is_same(tasks.last_done, old):
			card["state"] = "done"
		else:
			card["state"] = "late" if old["time_left"] <= 0.0 else "gone"
	for task in tasks.active:
		if task.get("with_assistant", false):
			continue
		var card := _card_of(task)
		if card.is_empty():
			card = {"task": task, "title": "", "y": -1.0, "age": 0.0, "light": LIGHT_SECONDS, "step": task["step"],
				"state": "live", "gone": 0.0, "part": 1.0}
			cards.append(card)
		card["title"] = tasks.title(task)
		card["part"] = clampf(float(task["time_left"]) / float(task["time"]), 0.0, 1.0)
		if card["step"] != task["step"]:
			card["step"] = task["step"]
			card["light"] = LIGHT_SECONDS
	for card in cards:
		card["age"] += delta
		card["light"] = maxf(0.0, card["light"] - delta)
		if card["state"] != "live":
			card["gone"] += delta
	cards = cards.filter(func(card): return card["state"] == "live" or animated and card["gone"] < LEAVE_SECONDS)
	# never more lines of tasks than the board holds
	while cards.size() > Balance.MAX_ACTIVE:
		var leaving := cards.filter(func(card): return card["state"] != "live")
		if leaving.is_empty():
			break
		cards.erase(leaving[0])
	# with an assistant the lower part of the board is his
	var room := SIZE.y - 5.0 - _helper_height()
	for lines in [3, 2, 1]:
		_lines = lines
		var total := HEADER
		for card in cards:
			total += _height(card) + 1.0
		if total <= room:
			break
	var y := HEADER
	for card in cards:
		if card["y"] < 0.0 or not animated:
			card["y"] = y
		else:
			card["y"] = lerpf(card["y"], y, 1.0 - exp(-delta * 12.0))
		y += _height(card) + 1.0
	queue_redraw()


func _card_of(task: Dictionary) -> Dictionary:
	for card in cards:
		if card["state"] == "live" and is_same(card["task"], task):
			return card
	return {}


func _title_lines(card: Dictionary) -> int:
	var measured := Art.font().get_multiline_string_size(card["title"], HORIZONTAL_ALIGNMENT_LEFT, _text_width(card),
		Art.FONT_SIZE)
	return clampi(roundi(measured.y / LINE), 1, _lines)


## A rush card keeps the top right corner free for its bolt.
func _text_width(card: Dictionary) -> float:
	return TEXT_WIDTH - 11.0 if card["task"].get("rush", false) else TEXT_WIDTH


func _height(card: Dictionary) -> float:
	return _title_lines(card) * LINE + 17.0


func _blink() -> bool:
	return Effects.on("ui_animations") and int(time * 5.0) % 2 == 0


func _write(at: Vector2, text: String, color: Color, width: float = -1.0,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(Art.font(), at + Vector2(0, 9), text, align, width, Art.FONT_SIZE, color)


func _draw() -> void:
	if not office:
		return
	# the board and the sheet on it
	Art.blit(self, "ui/notepad_" + UITheme.theme_name(), Vector2.ZERO)
	_write(Vector2(7, 5), Texts.t("hud.tasks"), INK)
	var met: bool = office.tasks.done >= office.quota()
	var quota := Texts.t("hud.quota", {"a": office.tasks.done, "b": office.quota()})
	var lift := roundf(absf(sin(_hop * TAU * 2.0)) * 3.0) if Effects.on("ui_animations") else 0.0
	var width := Art.text_width(quota) + (13.0 if met else 4.0)
	var at := Vector2(size.x - 5.0 - width, 5.0 - lift)
	if met:
		var badge := Rect2(at - Vector2(2, 1), Vector2(width + 2, 13))
		Art.patch(self, "ui/quota_met", badge)
		Icons.draw(self, "check", at + Vector2(0, 1), UITheme.GOOD, 1, false)
	_write(at + Vector2(11 if met else 0, 0), quota, Color.WHITE if met else INK)
	if cards.is_empty():
		draw_multiline_string(Art.font(), Vector2(12, HEADER + 30), Texts.t("hud.no_tasks"),
			HORIZONTAL_ALIGNMENT_CENTER, size.x - 24, Art.FONT_SIZE, 4, PENCIL)
	for card in cards:
		_draw_card(card)
	_draw_helper()


func _helper_height() -> float:
	return 0.0 if not office.assistant else 14.0 + office.assistant.capacity() * SLOT


## The assistant's lines: how many assignments he can hold, what each is and how its deadline
## stands; the first of them is the one he is busy with.
func _draw_helper() -> void:
	var helper: RefCounted = office.assistant
	if not helper:
		return
	var top := SIZE.y - 5.0 - _helper_height()
	draw_rect(Rect2(6, top, size.x - 12, 1), Color(HELP, 0.7))
	Icons.draw(self, "person", Vector2(9, top + 3), HELP, 1, false)
	_write(Vector2(21, top + 2), Texts.t("assistant.board", {"k": helper.queue.size(), "n": helper.capacity()}), HELP)
	_write(Vector2(0, top + 2), Texts.t("assistant.key"), PENCIL, size.x - 9.0, HORIZONTAL_ALIGNMENT_RIGHT)
	for slot in helper.capacity():
		var y: float = top + 13.0 + slot * SLOT
		if slot >= helper.queue.size():
			_write(Vector2(12, y), Texts.t("assistant.empty"), Color(PENCIL, 0.7))
			continue
		var task: Dictionary = helper.queue[slot]
		var name_of: String = Texts.t("assistant.types." + str(task["type"]))
		_write(Vector2(12, y), name_of, INK if slot == 0 else PENCIL, 76.0)
		var part: float = clampf(float(task["time_left"]) / float(task["time"]), 0.0, 1.0)
		var color := Color("d8203c") if part <= URGENT else Color("2f8fd0")
		UITheme.bar(self, Rect2(92, y + 3, size.x - 101.0, 5), part, color)
		if slot == 0 and helper.working:   # how far the piece in hand has got
			draw_rect(Rect2(92, y + 9, (size.x - 101.0) * (1.0 - helper.left / helper.total), 1), HELP)


func _draw_card(card: Dictionary) -> void:
	var task: Dictionary = card["task"]
	var animated := Effects.on("ui_animations")
	var state: String = card["state"]
	var gone: float = card["gone"]
	var x := 0.0
	var alpha := 1.0
	if animated and state != "live":
		var away := clampf((gone - STAMP_SECONDS) / (LEAVE_SECONDS - STAMP_SECONDS), 0.0, 1.0)
		x = roundf(away * away * size.x)
		alpha = 1.0 - away
	elif animated and card["age"] < 0.25:  # a new line comes in from the right
		x = roundf(30.0 * pow(1.0 - card["age"] / 0.25, 2.0))
		alpha = card["age"] / 0.25
	var top := roundf(card["y"])
	var height := _height(card)
	var carried: bool = task.get("with_assistant", false)
	var part: float = card["part"]
	var urgent := state == "live" and part <= URGENT and not carried
	var rush: bool = task.get("rush", false)
	var box := Rect2(4 + x, top, size.x - 8, height)
	if state == "done":
		_light(box, Color(0.45, 0.85, 0.5, 0.75 * alpha))
	elif state != "live":
		_light(box, Color(0.95, 0.5, 0.5, 0.75 * alpha))
	elif urgent:
		_light(box, Color(1.0, 0.45, 0.4, 0.5 if _blink() else 0.3))
		var tab := Rect2(box.position, Vector2(3, height))
		Art.patch(self, "ui/card_urgent", tab)
	elif animated and card["light"] > 0.0:
		_light(box, Color(1.0, 0.83, 0.2, 0.55 * card["light"] / LIGHT_SECONDS))
	if rush:
		Icons.draw(self, "bolt", Vector2(size.x - 16.0 + x, top + 2), Color(RUSH, alpha), 1, false)
	draw_multiline_string(Art.font(), Vector2(9 + x, top + 10), card["title"], HORIZONTAL_ALIGNMENT_LEFT,
		_text_width(card), Art.FONT_SIZE, _title_lines(card), Color(INK, alpha))
	var foot := top + _title_lines(card) * LINE + 2.0
	var line_x := 9.0 + x
	if carried and state == "live":
		Icons.draw(self, "person", Vector2(line_x, foot + 1), Color("2b6ab0", alpha), 1, false)
		_write(Vector2(line_x + 12, foot), Texts.t("hud.carried"), Color("2b6ab0", alpha))
	else:
		# what the task pays; once it is finished these are the earned amounts
		var rep := "+%d" % int(task["rep"])
		var pay := Texts.t("hud.money", {"n": int(task["pay"])})
		Icons.draw(self, "star", Vector2(line_x, foot + 1), Color("c77f00", alpha), 1, false)
		_write(Vector2(line_x + 11, foot), rep, Color(INK, alpha))
		line_x += 15.0 + Art.text_width(rep)
		Icons.draw(self, "coin", Vector2(line_x, foot + 1), Color("23824d", alpha), 1, false)
		_write(Vector2(line_x + 11, foot), pay, Color(INK, alpha))
		line_x += 15.0 + Art.text_width(pay)
	if state == "live":
		var from := maxf(line_x + 2.0, 100.0 + x)
		var color := Color("2f8fd0") if carried else Color("35a35a")
		if urgent:
			color = Color("ffb020") if _blink() else Color("d8203c")
		elif part < 0.6 and not carried:
			color = Color("d89a18")
		var bar := Rect2(from, foot + 3, maxf(8.0, size.x - 9.0 + x - from), 5)
		UITheme.bar(self, bar, part, color)
	else:
		if state == "given":
			Icons.draw(self, "person", Vector2(size.x - 40.0 + x, top + height / 2.0 - 13.0), Color(HELP, alpha), 3, false)
			draw_rect(Rect2(8 + x, top + height, size.x - 16, 1), Color(INK, 0.22 * alpha))
			return
		var good := state == "done"
		var grow := 3 if not animated or gone > 0.12 else 4
		Icons.draw(self, "check" if good else "cross", Vector2(size.x - 40.0 + x, top + height / 2.0 - grow * 4.5),
			Color(Color("1f8a48") if good else Color("c8102e"), alpha), grow, false)
	draw_rect(Rect2(8 + x, top + height, size.x - 16, 1), Color(INK, 0.22 * alpha))


## The coloured light behind a card.
func _light(box: Rect2, color: Color) -> void:
	Art.patch(self, "ui/card", box, 0, color)
