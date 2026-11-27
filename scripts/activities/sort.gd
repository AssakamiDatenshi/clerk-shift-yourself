extends "res://scripts/activities/activity.gd"
## Sorting papers into coloured folders: left, up or right.

const KEYS := ["move_left", "move_up", "move_right"]
const COLORS := [Color("d64045"), Color("3a78d6"), Color("e6c229")]
const SHEET := Vector2(240, 166)

var current := 0       # colour of the document on the table
var _bin := 0          # the folder pressed and the colour the document had
var _document := 0


func setup() -> void:
	total = int(Balance.SORT_DOCUMENTS[level])
	current = randi() % 3


func press(action: String) -> void:
	if not KEYS.has(action):
		return
	_bin = KEYS.find(action)
	_document = current
	spot = _folder(_bin).get_center() - Vector2(0, 20)
	var right := _bin == current
	current = randi() % 3
	if right:
		advance()
	else:
		mistake(Balance.SORT_MISTAKE_COST, Balance.SORT_MISTAKE_PENALTY)


func hint() -> String:
	return KEYS[current]


func _folder(i: int) -> Rect2:
	return Rect2(90 + i * 110, 226, 80, 36)


func draw() -> void:
	var animated := Effects.on("ui_animations")
	var part: float = window.answer_part()   # 1 right after an answer, 0 when it is over
	for i in 3:
		var folder := _folder(i)
		if part > 0.0 and i == _bin and animated:
			folder.position.y += roundf(4.0 * part)  # the pressed folder dips
		if not pic("sort_folder", folder.position, i):
			box(Rect2(folder.position - Vector2(0, 5), Vector2(30, 5)), COLORS[i].darkened(0.25))
			box(folder, COLORS[i])
		text(folder.position + Vector2(0, 26), ARROWS[KEYS[i]], folder.size.x, NIGHT, 15)
		if part > 0.0 and not window.flash_good and i == _bin:
			frame_box(folder.grow(3), BAD)
	var at := SHEET
	if part > 0.0 and not window.flash_good:
		at.x += window.tremble()
	elif part > 0.0 and animated:
		at.y -= roundf(8.0 * maxf(0.0, part - 0.5))   # the next sheet slides in from above
	sheet(at, Vector2(48, 64), COLORS[current])
	if part > 0.4 and window.flash_good and animated:
		# the sorted sheet flies into its folder
		var way := (1.0 - part) / 0.6
		sheet(SHEET.lerp(_folder(_bin).get_center(), way), Vector2(48, 64) * (1.0 - 0.7 * way), COLORS[_document], false)
