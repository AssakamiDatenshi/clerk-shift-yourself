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
		if not Art.blit(window, "lunch/shelf", Vector2(62, y - 20), 1 if i == shelf else 0):
			box(Rect2(62, y - 20, 356, 36), Color(0.12, 0.1, 0.18) if i == shelf else Color(0.09, 0.08, 0.14))
			box(Rect2(62, y + 10, 356, 6), Color("7c8494"))
			box(Rect2(62, y + 10, 356, 2), Color("c9d1de"))
		# the belt runs with the dishes
		var shift := fposmod(-time * Balance.LUNCH_GAME_SPEED, 24.0)
		for step in 15:
			var x := 62.0 + step * 24.0 + shift
			if x < 416.0 and not Art.blit(window, "lunch/belt", Vector2(roundf(x), y + 13)):
				box(Rect2(roundf(x), y + 13, 2, 3), Color("4a5060"))
	# the tray
	var at: float = SHELVES[shelf]
	var reach := Balance.LUNCH_GAME_REACH
	var ready := not _in_reach().is_empty()
	frame_box(Rect2(TRAY_X - reach, at - 19, reach * 2.0, 34), Color.WHITE if ready else GOLD)
	if not Art.blit(window, "lunch/tray", Vector2(TRAY_X, at + 8).round()):
		box(Rect2(TRAY_X - 19, at + 8, 38, 5), Color("a85a32"))
		box(Rect2(TRAY_X - 19, at + 8, 38, 1), Color("e0915c"))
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
		var framed := Art.patch(window, "lunch/order_cell", Rect2(cell.position.round(), cell.size.round()),
			1 if taken else 0)
		if not framed:
			box(cell, Color("1d4a2e") if taken else DARK)
		_dish(Vector2(left + 17, 114), dish, 0.75)
		window.draw_string(Art.font(), Vector2(left + 33, 118).round(), Texts.t("lunch.dish." + dish),
			HORIZONTAL_ALIGNMENT_LEFT, wide - 36, Art.text_size(9), GOOD if taken else TEXT)
		if taken and not framed:
			frame_box(cell, GOOD, 1.0)


## A dish standing around the point "at", about 28x24 pixels at full size.
func _dish(at: Vector2, dish: String, scale: float = 1.0) -> void:
	var picture: Texture2D = Art.texture("lunch/dish_" + dish)
	if not picture:
		Art.missing("lunch/dish_" + dish)
	if picture:
		var size := Vector2(32, 32) * scale
		window.draw_texture_rect(picture, Rect2((at - size / 2.0).round(), size), false)
		return
	var r := func(x: float, y: float, w: float, h: float, color: String) -> void:
		window.draw_rect(Rect2((at + Vector2(x, y) * scale).round(), (Vector2(w, h) * scale).round()), Color(color))
	match dish:
		"soup":
			r.call(-13, -3, 26, 3, "0d0814")
			r.call(-12, -2, 24, 3, "e8863a")
			r.call(-5, -2, 4, 2, "f6d35a")
			r.call(4, -2, 3, 2, "5fae4a")
			r.call(-12, 1, 24, 5, "5a86c8")
			r.call(-9, 6, 18, 3, "3f629c")
			r.call(-5, -11, 2, 5, "cfd6e6")
			r.call(3, -9, 2, 4, "cfd6e6")
		"cutlet":
			_plate(r)
			r.call(-10, -4, 10, 8, "7a4524")
			r.call(-8, -5, 6, 2, "a8673a")
			r.call(1, -3, 10, 7, "f2dc8a")
			r.call(3, -5, 6, 2, "fbeeb4")
		"steak":
			_plate(r)
			r.call(-10, -5, 20, 9, "8a3226")
			r.call(-7, -7, 13, 3, "a8483a")
			for i in 3:
				r.call(-7 + i * 6, -5, 2, 8, "3c140f")
			r.call(6, -2, 3, 3, "f0e6d8")
		"salad":
			r.call(-11, -4, 7, 6, "5fae4a")
			r.call(-5, -8, 9, 9, "86cc5a")
			r.call(3, -5, 8, 7, "3f8a3a")
			r.call(-3, -4, 4, 4, "e0443a")
			r.call(5, -2, 3, 3, "e0443a")
			r.call(-13, 1, 26, 3, "f4f1e4")
			r.call(-10, 4, 20, 5, "c4bfae")
		"cake":
			r.call(-13, 6, 26, 3, "f4f1e4")
			r.call(-10, -2, 20, 8, "e8a0b4")
			r.call(-10, 1, 20, 2, "7a4524")
			r.call(-10, -5, 20, 3, "fbe4ec")
			r.call(-2, -10, 5, 5, "d02838")
			r.call(0, -12, 2, 2, "5fae4a")
		"compote":
			r.call(-7, -9, 14, 19, "bcd8e8")
			r.call(-6, -5, 12, 14, "c43a5a")
			r.call(-3, -1, 4, 4, "8a1c34")
			r.call(1, 3, 3, 3, "f0a040")
			r.call(-5, -5, 2, 12, "e88aa0")
		"tea":
			r.call(-13, 7, 24, 3, "f4f1e4")
			r.call(-9, -3, 16, 10, "e8ecf4")
			r.call(7, -1, 5, 2, "e8ecf4")
			r.call(10, 0, 2, 5, "e8ecf4")
			r.call(7, 4, 4, 2, "e8ecf4")
			r.call(-8, -3, 14, 3, "a8602c")
			r.call(-5, -11, 2, 5, "cfd6e6")
			r.call(1, -9, 2, 4, "cfd6e6")
		"bun":
			r.call(-9, -5, 18, 4, "e8a850")
			r.call(-12, -1, 24, 8, "c8802c")
			r.call(-10, 7, 20, 2, "8a5420")
			for i in 4:
				r.call(-8 + i * 5, -3 + (i % 2) * 2, 2, 2, "fbeeb4")


func _plate(r: Callable) -> void:
	r.call(-14, 1, 28, 6, "f4f1e4")
	r.call(-10, 7, 20, 2, "a8a396")
