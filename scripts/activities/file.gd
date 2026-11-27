extends "res://scripts/activities/activity.gd"
## Filing into the archive: a numbered document goes into the gap of a drawer where the
## numbers stay in order. Left and right choose the gap, E puts it in.

const FIRST := 70.0     # x of the first folder
const WIDE := 340.0

var folders: Array = []  # numbers already in the drawer, in order
var number := 0          # the document in hand
var gap := 0             # 0 .. folders.size()


func setup() -> void:
	total = int(Balance.FILE_DOCUMENTS[level])
	_deal()


func _deal() -> void:
	var pool: Array = range(10, 100)
	pool.shuffle()
	number = pool.pop_back()
	folders = pool.slice(0, int(Balance.FILE_FOLDERS[level]))
	folders.sort()
	gap = folders.size() / 2


## The gap the document belongs to.
func wanted() -> int:
	return folders.filter(func(other): return other < number).size()


func press(action: String) -> void:
	match action:
		"move_left":
			gap = maxi(0, gap - 1)
			Sound.play("tick")
		"move_right":
			gap = mini(folders.size(), gap + 1)
			Sound.play("tick")
		"action":
			spot = Vector2(_gap_x(gap), 220)
			if gap == wanted():
				_deal()
				advance()
			else:
				mistake(Balance.FILE_MISTAKE_COST)


func hint() -> String:
	if gap == wanted():
		return "action"
	return "move_left" if gap > wanted() else "move_right"


func _gap_x(index: int) -> float:
	return FIRST + WIDE / folders.size() * index


func draw() -> void:
	var step := WIDE / folders.size()
	if not pic("file_drawer", Vector2(60, 214)):
		box(Rect2(60, 214, 360, 52), Color("4a3a2c"))
	for i in folders.size():
		var folder := Rect2(roundf(FIRST + step * i + 4), 224, roundf(step - 8), 36)
		if not patch("file_folder", folder):
			box(folder, Color("c9a25a"))
		var tab := Rect2(folder.position - Vector2(0, 5), Vector2(roundf(folder.size.x * 0.6), 5))
		if not patch("file_tab", tab):
			box(tab, Color("a88444"))
		text(folder.position + Vector2(0, 26), str(folders[i]), folder.size.x, NIGHT, 15)
	var x := roundf(_gap_x(gap))
	var at := Vector2(x, 160)
	if window.answer_part() > 0.0 and not window.flash_good:
		at.x += window.tremble()
	sheet(at, Vector2(46, 54), Color("3a78d6"), false)
	text(at + Vector2(-23, 14), str(number), 46, NIGHT, 15)
	# an arrow into the chosen gap
	if not pic("file_arrow", Vector2(x - 8, 191)):
		box(Rect2(x - 2, 192, 4, 12), GOLD)
		window.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 202), Vector2(x + 7, 202), Vector2(x, 212)]), GOLD)
	if not pic("file_gap", Vector2(x - 1, 214)):
		box(Rect2(x - 1, 214, 2, 48), Color(GOLD, 0.8))
