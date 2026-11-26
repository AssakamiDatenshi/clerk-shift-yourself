extends Control
## Work mini-games: "sort" (archive), "report" (computer), "meeting".
## Every answer is shown at once: a tick or a cross, the progress strip and a small motion.

const UI := preload("res://scripts/ui.gd")
const ARROWS := {"move_left": "←", "move_up": "↑", "move_down": "↓", "move_right": "→"}
const SORT_KEYS := ["move_left", "move_up", "move_right"]
const SORT_COLORS := [Color("d64045"), Color("3a78d6"), Color("e6c229")]
const GOOD := Color("7dff9a")
const BAD := Color("ff4d4d")
const ANSWER_SECONDS := 0.35
const BODY_POS := Vector2(70, 150)

signal finished(success: bool)

var mode := "sort"
var level := 0            # difficulty grows with the floor
var total := 1
var count := 0
var sequence: Array = []
var current := 0          # colour of the document to sort
var marker := 0.0         # meeting marker 0..1
var marker_way := 1.0
var zone := 0.4
var flash := 0.0
var flash_good := true
var title: Label
var body: Label
var answer_time := 0.0    # seconds left of the reaction to the last answer
var lost := 0             # steps taken back by the last mistake
var sparks: Array = []
var _bin := 0             # sort: the folder pressed and the colour the document had
var _document := 0
var _typed := ""          # report: the arrow pressed
var _hit := 0.0           # meeting: where the marker was stopped and where the zone was
var _hit_zone := 0.0


func setup(new_mode: String) -> void:
	mode = new_mode
	level = GameState.level()
	size = Vector2(480, 360)
	z_index = 40
	match mode:
		"sort":
			total = Balance.SORT_DOCUMENTS[level]
			current = randi() % 3
		"report":
			total = Balance.REPORT_KEYS[level]
			for _i in total:
				sequence.append(ARROWS.keys().pick_random())
		"meeting":
			total = Balance.MEETING_HITS[level]
			_new_zone()
	title = UI.label(self, "", Vector2(0, 88), Vector2(480, 20), 15, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	body = UI.label(self, "", BODY_POS, Vector2(340, 60), 18, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("minigame.%s_hint" % mode), Vector2(0, 258), Vector2(480, 16), 10, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("minigame.cancel"), Vector2(0, 276), Vector2(480, 16), 9, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_refresh()


func _new_zone() -> void:
	zone = randf_range(0.05, 0.95 - zone_width())


## Width of the green zone on this floor.
func zone_width() -> float:
	return float(Balance.MEETING_ZONE[level])


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	answer_time = maxf(0.0, answer_time - delta)
	for spark in sparks:
		spark["left"] -= delta
		spark["speed"] += Vector2(0, 260.0 * delta)
		spark["pos"] += spark["speed"] * delta
	sparks = sparks.filter(func(spark): return spark["left"] > 0.0)
	if mode == "meeting":
		marker += marker_way * float(Balance.MEETING_SPEED[level]) * delta
		if marker >= 1.0 or marker <= 0.0:
			marker = clampf(marker, 0.0, 1.0)
			marker_way = -marker_way
	# a mistake makes the text of the report tremble
	var wrong := answer_time > 0.0 and not flash_good
	body.position = BODY_POS + Vector2(_tremble() if wrong else 0.0, 0)
	body.modulate = Color("ff8080") if wrong else Color.WHITE
	queue_redraw()


func _refresh() -> void:
	title.text = Texts.t("minigame.%s_title" % mode, {"a": count, "b": total})
	if mode == "report":
		var shown: Array = []
		for i in range(count, mini(count + 6, total)):
			shown.append("[%s]" % ARROWS[sequence[i]] if i == count else ARROWS[sequence[i]])
		body.text = "  ".join(shown)
	else:
		body.text = ""


func _answer(good: bool, penalty: int) -> void:
	flash = 0.2
	flash_good = good
	answer_time = ANSWER_SECONDS
	lost = 0
	if good:
		count += 1
		Sound.play("type" if mode == "report" else "paper")
		_sparkle()
	else:
		lost = mini(count, penalty)
		count = maxi(0, count - penalty)
		Sound.play("fail")
	if count >= total:
		close(true)
		return
	if mode == "sort":
		current = randi() % 3
	elif mode == "meeting" and good:
		_new_zone()
	_refresh()


## Presses an input action; used by the keyboard and by the tests.
func press(action: String) -> void:
	match mode:
		"sort":
			if SORT_KEYS.has(action):
				_bin = SORT_KEYS.find(action)
				_document = current
				_answer(_bin == current, Balance.SORT_MISTAKE_PENALTY)
		"report":
			if ARROWS.has(action):
				_typed = ARROWS[action]
				_answer(sequence[count] == action, Balance.REPORT_MISTAKE_PENALTY)
		"meeting":
			if action == "action":
				_hit = marker
				_hit_zone = zone
				_answer(marker >= zone and marker <= zone + zone_width(), Balance.MEETING_MISS_PENALTY)


func close(success: bool) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	finished.emit(success)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.is_action("pause"):
		get_viewport().set_input_as_handled()
		close(false)
		return
	for action in ARROWS.keys() + ["action"]:
		if event.is_action(action):
			get_viewport().set_input_as_handled()
			press(action)
			return


# ---------------------------------------------------------------- reactions

## Pieces fly from the place of a right answer ("particles" effect).
func _sparkle() -> void:
	if not Effects.on("particles"):
		return
	var at := Vector2(240, 150)
	if mode == "sort":
		at = Vector2(130 + _bin * 110, 208)
	elif mode == "meeting":
		at = Vector2(90 + _hit * 300, 178)
	for i in 10:
		sparks.append({"pos": at, "speed": Vector2(randf_range(-70.0, 70.0), randf_range(-120.0, -40.0)),
			"left": randf_range(0.25, 0.5), "color": GOOD if i % 2 else Color.WHITE})


## Sideways shift of something that shows a mistake ("ui_animations" effect).
func _tremble() -> float:
	if not Effects.on("ui_animations"):
		return 0.0
	return roundf(sin(answer_time * 60.0) * 5.0 * answer_time / ANSWER_SECONDS)


func _draw() -> void:
	draw_rect(Rect2(50, 76, 380, 224), Color(0.07, 0.07, 0.11, 0.96))
	var border := UI.ACCENT.darkened(0.35)
	if flash > 0.0:
		border = Color.GREEN if flash_good else Color.RED
		if Effects.on("flash"):
			draw_rect(Rect2(50, 76, 380, 224), Color(border, 0.7 * flash))
	draw_rect(Rect2(50, 76, 380, 224), border, false, 2.0)
	_draw_progress()
	var part := answer_time / ANSWER_SECONDS    # 1 right after the answer, 0 when it is over
	if mode == "sort":
		_draw_sort(part)
	elif mode == "meeting":
		_draw_meeting(part)
	elif answer_time > 0.0 and flash_good and Effects.on("ui_animations"):
		# the typed arrow flies up from the line
		draw_string(Art.font(), Vector2(140, 146 - roundf(14.0 * (1.0 - part))).round(), _typed,
			HORIZONTAL_ALIGNMENT_CENTER, 200, Art.text_size(18), Color(GOOD, part))
	if answer_time > 0.0:
		_draw_verdict(Vector2(398, 86), flash_good)
	for spark in sparks:
		draw_rect(Rect2(spark["pos"].round(), Vector2(3, 3)), spark["color"])


## One piece per step; the steps just lost blink red.
func _draw_progress() -> void:
	var width := 300.0 / total
	for i in total:
		var color := Color(0.2, 0.2, 0.28)
		if i < count:
			color = Color("2f9e55")
			if i == count - 1 and answer_time > 0.0 and flash_good:
				color = GOOD
		elif i < count + lost and answer_time > 0.0:
			color = BAD
		draw_rect(Rect2(90 + roundf(i * width), 115, maxf(1.0, roundf(width) - 2), 5), color)


## A large tick or cross in the corner of the panel.
func _draw_verdict(at: Vector2, good: bool) -> void:
	var blocks: Array = [[0, 3], [1, 4], [2, 5], [3, 4], [4, 3], [5, 2], [6, 1]] if good \
		else [[0, 0], [1, 1], [2, 2], [3, 3], [4, 4], [5, 5], [6, 6], [6, 0], [5, 1], [4, 2], [2, 4], [1, 5], [0, 6]]
	for block in blocks:
		draw_rect(Rect2(at + Vector2(block[0], block[1]) * 3.0, Vector2(4, 4)), GOOD if good else BAD)


func _draw_document(at: Vector2, scale_by: float, color: Color) -> void:
	var page := Vector2(48, 64) * scale_by
	var corner := (at - page / 2.0).round()
	draw_rect(Rect2(corner, page), Color("f4f1e4"))
	draw_rect(Rect2(corner, Vector2(page.x, 14 * scale_by)), color)
	for i in 5:
		draw_rect(Rect2(corner + Vector2(6, 22 + i * 8) * scale_by, Vector2(36, 2) * scale_by), Color("8d8d99"))


func _draw_sort(part: float) -> void:
	var animated := Effects.on("ui_animations")
	for i in 3:
		var folder := Rect2(90 + i * 110, 208, 80, 36)
		if answer_time > 0.0 and i == _bin and animated:
			folder.position.y += roundf(4.0 * part)  # the pressed folder dips
		draw_rect(folder, SORT_COLORS[i])
		if answer_time > 0.0 and not flash_good and i == _bin:
			draw_rect(folder.grow(3), BAD, false, 2.0)
	var at := Vector2(240, 154)
	if answer_time > 0.0 and not flash_good:
		at.x += _tremble()
	elif answer_time > 0.0 and animated:
		# the next sheet slides in from above
		at.y -= roundf(8.0 * maxf(0.0, part - 0.5))
	_draw_document(at, 1.0, SORT_COLORS[current])
	if answer_time > 0.0 and flash_good and animated and part > 0.4:
		# the sorted sheet flies into its folder
		var way := (1.0 - part) / 0.6
		_draw_document(Vector2(240, 154).lerp(Vector2(130 + _bin * 110, 224), way), 1.0 - 0.7 * way,
			SORT_COLORS[_document])


func _draw_meeting(part: float) -> void:
	draw_rect(Rect2(90, 180, 300, 18), Color(0.2, 0.2, 0.28))
	draw_rect(Rect2(90 + zone * 300, 180, zone_width() * 300, 18), Color("2f9e55"))
	if answer_time > 0.0:
		var color := GOOD if flash_good else BAD
		# where the marker was stopped, and the zone it had to hit
		draw_rect(Rect2(90 + _hit_zone * 300, 200, zone_width() * 300, 3), Color(color, part))
		var grow := roundf(6.0 * (1.0 - part)) if Effects.on("ui_animations") else 0.0
		draw_rect(Rect2(88 + _hit * 300, 172, 4, 34).grow(grow), Color(color, part), false, 2.0)
	draw_rect(Rect2(88 + marker * 300, 172, 4, 34), Color.WHITE)
