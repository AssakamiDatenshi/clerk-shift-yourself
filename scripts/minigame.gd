extends Control
## Work mini-games: "sort" (archive), "report" (computer), "meeting".

const UI := preload("res://scripts/ui.gd")
const ARROWS := {"move_left": "←", "move_up": "↑", "move_down": "↓", "move_right": "→"}
const SORT_KEYS := ["move_left", "move_up", "move_right"]
const SORT_COLORS := [Color("d64045"), Color("3a78d6"), Color("e6c229")]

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
	body = UI.label(self, "", Vector2(70, 150), Vector2(340, 60), 18, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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
	if mode == "meeting":
		marker += marker_way * float(Balance.MEETING_SPEED[level]) * delta
		if marker >= 1.0 or marker <= 0.0:
			marker = clampf(marker, 0.0, 1.0)
			marker_way = -marker_way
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
	if good:
		count += 1
		Sound.play("type" if mode == "report" else "paper")
	else:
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
				_answer(SORT_KEYS.find(action) == current, Balance.SORT_MISTAKE_PENALTY)
		"report":
			if ARROWS.has(action):
				_answer(sequence[count] == action, Balance.REPORT_MISTAKE_PENALTY)
		"meeting":
			if action == "action":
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


func _draw() -> void:
	draw_rect(Rect2(50, 76, 380, 224), Color(0.07, 0.07, 0.11, 0.96))
	var border := UI.ACCENT.darkened(0.35)
	if flash > 0.0:
		border = Color.GREEN if flash_good else Color.RED
	draw_rect(Rect2(50, 76, 380, 224), border, false, 2.0)
	if mode == "sort":
		for i in 3:
			draw_rect(Rect2(90 + i * 110, 208, 80, 36), SORT_COLORS[i])
		draw_rect(Rect2(216, 122, 48, 64), Color("f4f1e4"))
		draw_rect(Rect2(216, 122, 48, 14), SORT_COLORS[current])
		for i in 5:
			draw_rect(Rect2(222, 144 + i * 8, 36, 2), Color("8d8d99"))
	elif mode == "meeting":
		draw_rect(Rect2(90, 180, 300, 18), Color(0.2, 0.2, 0.28))
		draw_rect(Rect2(90 + zone * 300, 180, zone_width() * 300, 18), Color("2f9e55"))
		draw_rect(Rect2(88 + marker * 300, 172, 4, 34), Color.WHITE)
