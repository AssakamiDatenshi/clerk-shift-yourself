extends "res://scripts/activities/activity.gd"
## Dishes slide along three shelves of the counter, from right to left. The hero moves his
## tray between the shelves with up and down and takes the dishes of his own order with the
## action key as they pass it. A foreign dish taken costs quality, one of his own let go is
## simply missing. A dish picture may be replaced by assets/sprites/lunch/dish_<name>.png.

const NAMES := ["soup", "cutlet", "steak", "salad", "cake", "compote", "tea", "bun"]
const SHELVES := [146.0, 190.0, 234.0]
const START_X := 404.0   # where a dish appears
const TRAY_X := 128.0
const END_X := 68.0      # and where it leaves the counter
const LEAD := 0.3        # seconds before the first dish
const LINGER := 0.5      # seconds after the last dish of the order has been settled

var meal := "cheap"
var order: Array = []     # names of the dishes ordered
var got: Array = []       # names already on the tray
var dishes: Array = []    # {"name", "mine", "shelf", "at" (seconds), "taken", "passed"}
var time := 0.0
var shelf := 1
var settled := 0.0


func setup() -> void:
	order = (Balance.LUNCH_DISHES[meal] as Array).duplicate()
	total = order.size()
	var others := NAMES.filter(func(dish): return not order.has(dish))
	for dish in order:
		dishes.append({"name": dish, "mine": true})
	for i in Balance.LUNCH_GAME_DECOYS:
		dishes.append({"name": others.pick_random(), "mine": false})
	dishes.shuffle()
	for i in dishes.size():
		dishes[i].merge({"shelf": randi() % SHELVES.size(), "at": LEAD + i * Balance.LUNCH_GAME_GAP,
			"taken": false, "passed": false})


func title() -> String:
	return Texts.t("lunch.game.title", {"a": count, "b": total})


func note() -> String:
	return Texts.t("lunch.game.note")


func quality() -> float:
	return clampf(float(count) / total - penalty, 0.0, 1.0)


## Where a dish is now.
func x_of(dish: Dictionary) -> float:
	return START_X - (time - float(dish["at"])) * Balance.LUNCH_GAME_SPEED


func _on_counter(dish: Dictionary) -> bool:
	return not dish["taken"] and time >= float(dish["at"]) and x_of(dish) > END_X


## The dish the tray could take now, or empty.
func _in_reach() -> Dictionary:
	for dish in dishes:
		if dish["shelf"] == shelf and _on_counter(dish) \
				and absf(x_of(dish) - TRAY_X) <= Balance.LUNCH_GAME_REACH:
			return dish
	return {}


func press(action: String) -> void:
	if action == "move_up" or action == "move_down":
		shelf = clampi(shelf + (-1 if action == "move_up" else 1), 0, SHELVES.size() - 1)
		Sound.play("paper")
	elif action == "action":
		var dish := _in_reach()
		if dish.is_empty():
			return
		dish["taken"] = true
		spot = Vector2(TRAY_X, SHELVES[shelf])
		if dish["mine"]:
			got.append(dish["name"])
			advance("paper")
		else:
			mistake(Balance.LUNCH_GAME_WRONG)


func update(delta: float) -> void:
	time += delta
	var waiting := false
	for dish in dishes:
		if not dish["mine"] or dish["taken"]:
			continue
		if x_of(dish) < TRAY_X - Balance.LUNCH_GAME_REACH:
			if not dish["passed"]:
				dish["passed"] = true
				window.bad(0)
		else:
			waiting = true
	if not waiting:
		settled += delta
		if settled >= LINGER:
			window.close(true)


## The next dish of the order that can still be taken decides what a flawless player does.
func hint() -> String:
	for dish in dishes:
		if not dish["mine"] or dish["taken"] or x_of(dish) < TRAY_X - Balance.LUNCH_GAME_REACH * 0.6:
			continue
		if dish["shelf"] != shelf:
			return "move_up" if dish["shelf"] < shelf else "move_down"
		if time >= float(dish["at"]) and absf(x_of(dish) - TRAY_X) <= Balance.LUNCH_GAME_REACH * 0.6:
			return "action"
		return ""
	return ""


# ---------------------------------------------------------------- the picture

func draw() -> void:
	_draw_order()
	for i in SHELVES.size():
		var y: float = SHELVES[i]
		Art.blit(window, "lunch/shelf", Vector2(62, y - 20), 1 if i == shelf else 0)
		# the belt runs with the dishes
		var shift := fposmod(-time * Balance.LUNCH_GAME_SPEED, 24.0)
		for step in 15:
			var x := 62.0 + step * 24.0 + shift
			if x < 416.0:
				Art.blit(window, "lunch/belt", Vector2(roundf(x), y + 13))
	# the tray
	var at: float = SHELVES[shelf]
	var reach := Balance.LUNCH_GAME_REACH
	var ready := not _in_reach().is_empty()
	frame_box(Rect2(TRAY_X - reach, at - 19, reach * 2.0, 34), Color.WHITE if ready else GOLD)
	Art.blit(window, "lunch/tray", Vector2(TRAY_X, at + 8).round())
	for dish in dishes:
		if _on_counter(dish):
			_dish(Vector2(roundf(x_of(dish)), SHELVES[dish["shelf"]]), dish["name"])
	if shelf > 0:
		key_cap(Vector2(80, at - 14), ARROWS["move_up"], false, 20)
	if shelf < SHELVES.size() - 1:
		key_cap(Vector2(80, at + 12), ARROWS["move_down"], false, 20)
	key_cap(Vector2(TRAY_X + reach + 14, at - 8), Texts.t("keys.action"), ready, 20)


## The order along the top; what is on the tray is ticked in green.
func _draw_order() -> void:
	var wide := 352.0 / order.size()
	for i in order.size():
		var dish: String = order[i]
		var left := 64.0 + i * wide
		var taken := got.has(dish)
		var cell := Rect2(left + 1, 103, wide - 3, 22)
		Art.patch(window, "lunch/order_cell", Rect2(cell.position.round(), cell.size.round()), 1 if taken else 0)
		_dish(Vector2(left + 17, 114), dish, 0.75)
		window.draw_string(Art.font(), Vector2(left + 33, 118).round(), Texts.t("lunch.dish." + dish),
			HORIZONTAL_ALIGNMENT_LEFT, wide - 36, Art.text_size(9), GOOD if taken else TEXT)


## A dish standing around the point "at", about 28x24 pixels at full size.
func _dish(at: Vector2, dish: String, scale: float = 1.0) -> void:
	var size := Vector2(32, 32) * scale
	window.draw_texture_rect(Art.need("lunch/dish_" + dish), Rect2((at - size / 2.0).round(), size), false)
