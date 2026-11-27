extends "res://scripts/activities/activity.gd"
## Stamps: move the stamp over the dotted box with the arrows and press E. The closer to
## the box, the better; a print cannot be taken back.

const STEP := 12.0
const REACH := Vector2i(4, 3)    # cells the stamp can move from the middle of the page
const MIDDLE := Vector2(240, 192)

var target := Vector2i.ZERO
var at := Vector2i.ZERO
var _mark := Vector2i.ZERO       # the last print and where its box was
var _mark_box := Vector2i.ZERO


func setup() -> void:
	total = int(Balance.STAMP_DOCUMENTS[level])
	_deal()


## The stamp starts in the middle of the page, the box somewhere else.
func _deal() -> void:
	at = Vector2i.ZERO
	target = at
	while absi(target.x) + absi(target.y) < 2:
		target = Vector2i(randi_range(-REACH.x, REACH.x), randi_range(-REACH.y, REACH.y))


func press(action: String) -> void:
	if WAYS.has(action):
		at = (at + WAYS[action]).clamp(-REACH, REACH)
		Sound.play("tick")
	elif action == "action":
		var off := absi(at.x - target.x) + absi(at.y - target.y)
		_mark = at
		_mark_box = target
		spot = MIDDLE + Vector2(target) * STEP
		_deal()
		if off == 0:
			advance("click")
		else:
			spoil(mini(off, 2) * Balance.STAMP_MISS_COST)


func hint() -> String:
	if at.x != target.x:
		return "move_left" if at.x > target.x else "move_right"
	if at.y != target.y:
		return "move_up" if at.y > target.y else "move_down"
	return "action"


func draw() -> void:
	if not pic("stamp_form", MIDDLE - Vector2(85, 68)):
		sheet(MIDDLE, Vector2(170, 136), INK, false)
		for i in 5:
			box(Rect2(166, 144 + i * 10, 148 - (i % 2) * 30, 2), Color("c9c6b8"))
	var part: float = window.answer_part()
	if part > 0.0:
		var good: bool = _mark == _mark_box
		var print_at := MIDDLE + Vector2(_mark) * STEP - Vector2(18, 12)
		if not pic("stamp_print", print_at, 0 if good else 1, Color(1, 1, 1, part)):
			frame_box(Rect2(print_at, Vector2(36, 24)), Color(Color("2f9e55") if good else Color("b3261e"), part))
	var spot_box := Rect2(MIDDLE + Vector2(target) * STEP - Vector2(20, 14), Vector2(40, 28))
	if not pic("stamp_target", spot_box.position):
		var blue := Color("3a4fd6")
		for x in range(0, 40, 8):
			box(Rect2(spot_box.position + Vector2(x, 0), Vector2(4, 2)), blue)
			box(Rect2(spot_box.position + Vector2(x, 26), Vector2(4, 2)), blue)
		for y in range(0, 28, 8):
			box(Rect2(spot_box.position + Vector2(0, y), Vector2(2, 4)), blue)
			box(Rect2(spot_box.position + Vector2(38, y), Vector2(2, 4)), blue)
	# the stamp held over the paper
	var here := MIDDLE + Vector2(at) * STEP
	var over := Rect2(here - Vector2(18, 12), Vector2(36, 24))
	if not pic("stamp_over", over.position, 0 if at == target else 1):
		box(over, Color(0.7, 0.1, 0.15, 0.35))
		frame_box(over, Color("2f9e55") if at == target else Color("b3261e"))
	if not pic("stamp_tool", here + Vector2(-10, -33)):
		box(Rect2(here + Vector2(-5, -28), Vector2(10, 18)), Color("6b4a2f"))
		box(Rect2(here + Vector2(-9, -32), Vector2(18, 8)), Color("8a6140"))
