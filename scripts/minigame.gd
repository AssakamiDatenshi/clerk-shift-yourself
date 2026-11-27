extends Control
## The window of a work mini-game: frame, deadline of the task, progress strip, keys and the
## reaction to every answer (tick or cross, sparks, a shaking mistake). The rules and the
## picture of each activity are in scripts/activities/<mode>.gd. The day clock keeps running.

const UI := preload("res://scripts/ui.gd")
const ACTIVITIES := {
	"sort": preload("res://scripts/activities/sort.gd"),
	"file": preload("res://scripts/activities/file.gd"),
	"copier": preload("res://scripts/activities/copier.gd"),
	"report": preload("res://scripts/activities/report.gd"),
	"phone": preload("res://scripts/activities/phone.gd"),
	"coffee": preload("res://scripts/activities/coffee.gd"),
	"paper": preload("res://scripts/activities/paper.gd"),
	"jam": preload("res://scripts/activities/jam.gd"),
	"stamp": preload("res://scripts/activities/stamp.gd"),
	"meeting": preload("res://scripts/activities/meeting.gd"),
	"contract": preload("res://scripts/activities/contract.gd"),
}
const KEYS := ["move_left", "move_up", "move_right", "move_down", "action"]
const PANEL := Rect2(50, 56, 380, 258)
const GOOD := Color("7dff9a")
const BAD := Color("ff4d4d")
const ANSWER_SECONDS := 0.35

signal finished(success: bool)

var mode := "sort"
var level := 0
var task: Dictionary = {}     # the task worked on; {"local": true} when there is none
var game: RefCounted          # the activity
var count: int:
	get:
		return game.count
var total: int:
	get:
		return game.total
var flash := 0.0
var flash_good := true
var answer_time := 0.0        # seconds left of the reaction to the last answer
var lost := 0                 # steps taken back by the last mistake
var sparks: Array = []
var title: Label
var note: Label


func setup(new_mode: String, for_task: Dictionary = {}) -> void:
	mode = new_mode
	level = GameState.level()
	task = for_task if not for_task.is_empty() else {"local": true}
	size = Vector2(480, 360)
	z_index = 40
	game = ACTIVITIES[mode].new()
	title = UI.label(self, "", Vector2(PANEL.position.x, 64), Vector2(PANEL.size.x, 24), 15, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	note = UI.label(self, "", Vector2(PANEL.position.x + 6, 272), Vector2(PANEL.size.x - 12, 24), 10, UI.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	note.max_lines_visible = 2
	UI.label(self, Texts.t("minigame.cancel"), Vector2(PANEL.position.x, 297), Vector2(PANEL.size.x, 16), 9, UI.DIM,
		HORIZONTAL_ALIGNMENT_CENTER)
	game.start(self)
	_refresh()


func _refresh() -> void:
	title.text = game.title()
	note.text = game.note()


func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	flash = maxf(0.0, flash - delta)
	answer_time = maxf(0.0, answer_time - delta)
	for spark in sparks:
		spark["left"] -= delta
		spark["speed"] += Vector2(0, 260.0 * delta)
		spark["pos"] += spark["speed"] * delta
	sparks = sparks.filter(func(spark): return spark["left"] > 0.0)
	game.update(delta)
	if not is_queued_for_deletion():
		_refresh()
		queue_redraw()


## Presses an input action; used by the keyboard and by checks.
func press(action: String) -> void:
	if is_queued_for_deletion():
		return
	game.press(action)
	if not is_queued_for_deletion():
		_refresh()
		queue_redraw()


## The key a flawless player would press now, "" to wait (for the bots in tests/).
func hint() -> String:
	return game.hint()


## How well the work was done, 0..1.
func quality() -> float:
	return game.quality()


func close(success: bool) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	finished.emit(success)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or is_queued_for_deletion():
		return
	if event.is_action("pause"):
		get_viewport().set_input_as_handled()
		close(false)
		return
	for action in KEYS:
		if event.is_action(action):
			get_viewport().set_input_as_handled()
			press(action)
			return


# ---------------------------------------------------------------- reactions

## A right answer: a green frame, a tick and pieces flying from the spot.
func good(sound: String, spot: Vector2) -> void:
	_react(true, 0)
	Sound.play(sound)
	if Effects.on("particles"):
		for i in 10:
			sparks.append({"pos": spot, "speed": Vector2(randf_range(-70.0, 70.0), randf_range(-120.0, -40.0)),
				"left": randf_range(0.25, 0.5), "color": GOOD if i % 2 else Color.WHITE})


## A mistake: a red frame and a cross; lost_steps blink on the progress strip.
func bad(lost_steps: int) -> void:
	_react(false, lost_steps)
	Sound.play("fail")


func _react(success: bool, lost_steps: int) -> void:
	flash = 0.2
	flash_good = success
	answer_time = ANSWER_SECONDS
	lost = lost_steps


## 1 right after an answer, 0 when the reaction is over.
func answer_part() -> float:
	return answer_time / ANSWER_SECONDS


## Sideways shift of something that shows a mistake ("ui_animations" effect).
func tremble() -> float:
	if not Effects.on("ui_animations"):
		return 0.0
	return roundf(sin(answer_time * 60.0) * 5.0 * answer_part())


func _draw() -> void:
	if not Art.blit(self, "activities/window", PANEL.position):
		draw_rect(PANEL, Color(0.07, 0.07, 0.11, 0.96))
	var border := UI.ACCENT.darkened(0.35)
	if flash > 0.0:
		border = Color.GREEN if flash_good else Color.RED
		if Effects.on("flash"):
			draw_rect(PANEL, Color(border, 0.7 * flash))
	if not Art.blit(self, "activities/window_frame", PANEL.position, 0, border):
		draw_rect(PANEL, border, false, 2.0)
	_draw_deadline()
	_draw_progress()
	game.draw()
	if answer_time > 0.0:
		_draw_verdict(Vector2(402, 68), flash_good)
	for spark in sparks:
		if not Art.blit(self, "fx/spark", spark["pos"].round(), 0, spark["color"]):
			draw_rect(Rect2(spark["pos"].round(), Vector2(3, 3)), spark["color"])


## The deadline of the task runs along the top of the window; it blinks when it is short.
func _draw_deadline() -> void:
	if not task.has("time_left"):
		return
	var part := clampf(float(task["time_left"]) / float(task["time"]), 0.0, 1.0)
	var color := GOOD
	var frame := 0   # of deadline_fill: enough, blinking, short
	if part <= 0.35:
		var blink := Effects.on("ui_animations") and int(Time.get_ticks_msec() / 200) % 2 == 0
		color = Color("ffe45c") if blink else BAD
		frame = 1 if blink else 2
	var at := PANEL.position + Vector2(4, 4)
	if not Art.blit(self, "activities/deadline_back", at):
		draw_rect(Rect2(at, Vector2(PANEL.size.x - 8, 4)), Color(0.2, 0.2, 0.28))
	var left := Rect2(at, Vector2(roundf((PANEL.size.x - 8) * part), 4))
	if not Art.patch(self, "activities/deadline_fill", left, frame):
		draw_rect(left, color)


## One piece per step; the steps just lost blink red.
func _draw_progress() -> void:
	var width := 300.0 / total
	for i in game.total:
		var color := Color(0.2, 0.2, 0.28)
		var frame := 0   # of the step picture: to do, done, just answered, lost
		if i < game.count:
			color = Color("2f9e55")
			frame = 1
			if i == game.count - 1 and answer_time > 0.0:
				color = GOOD if flash_good else BAD
				frame = 2 if flash_good else 3
		elif i < game.count + lost and answer_time > 0.0:
			color = BAD
			frame = 3
		var piece := Rect2(90 + roundf(i * width), 94, maxf(1.0, roundf(width) - 2), 5)
		if not Art.patch(self, "activities/step", piece, frame):
			draw_rect(piece, color)


## A large tick or cross in the corner of the panel.
func _draw_verdict(at: Vector2, success: bool) -> void:
	if Art.blit(self, "activities/verdict", at, 0 if success else 1):
		return
	var blocks: Array = [[0, 3], [1, 4], [2, 5], [3, 4], [4, 3], [5, 2], [6, 1]] if success \
		else [[0, 0], [1, 1], [2, 2], [3, 3], [4, 4], [5, 5], [6, 6], [6, 0], [5, 1], [4, 2], [2, 4], [1, 5], [0, 6]]
	for block in blocks:
		draw_rect(Rect2(at + Vector2(block[0], block[1]) * 3.0, Vector2(4, 4)), GOOD if success else BAD)
