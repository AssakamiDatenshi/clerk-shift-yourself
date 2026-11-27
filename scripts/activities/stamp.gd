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
	pic("stamp_form", MIDDLE - Vector2(85, 68))
	var part: float = window.answer_part()
	if part > 0.0:
		var good: bool = _mark == _mark_box
		var print_at := MIDDLE + Vector2(_mark) * STEP - Vector2(18, 12)
		pic("stamp_print", print_at, 0 if good else 1, Color(1, 1, 1, part))
	var spot_box := Rect2(MIDDLE + Vector2(target) * STEP - Vector2(20, 14), Vector2(40, 28))
	pic("stamp_target", spot_box.position)
	# the stamp held over the paper
	var here := MIDDLE + Vector2(at) * STEP
	var over := Rect2(here - Vector2(18, 12), Vector2(36, 24))
	pic("stamp_over", over.position, 0 if at == target else 1)
	pic("stamp_tool", here + Vector2(-10, -33))
