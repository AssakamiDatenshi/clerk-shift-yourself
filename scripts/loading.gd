extends Control
## Loading screen: papers rain on a nerd sitting at a computer.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const DURATION := 4.0
const NEXT_SCENE := "office"

var time := 0.0
var papers: Array = []
var done := false


func _ready() -> void:
	Sound.ambience("office")
	var tips: Array = Texts.raw("loading.tips")
	# a window keeps the words readable among the falling papers
	var head: Node2D = DrawNode.make(self, func(ci: CanvasItem):
		UITheme.window(ci, Rect2(100, 12, 440, 58))
		UITheme.stripes(ci, Rect2(112, 22, 44, 10))
		UITheme.stripes(ci, Rect2(484, 22, 44, 10)))
	head.z_index = 1
	var words: Array = [
		UI.label(self, Texts.t("loading.title"), Vector2(0, 19), Vector2(640, 20), 16, UITheme.accent(),
			HORIZONTAL_ALIGNMENT_CENTER),
		UI.label(self, tips.pick_random(), Vector2(0, 49), Vector2(640, 14), 11, UITheme.TEXT,
			HORIZONTAL_ALIGNMENT_CENTER),
		UI.label(self, Texts.t("loading.skip"), Vector2(0, 336), Vector2(640, 14), 11, UITheme.DIM,
			HORIZONTAL_ALIGNMENT_CENTER)]
	for word in words:
		word.z_index = 2
	for i in 46:
		papers.append({"x": 200.0 + randf() * 210.0, "y": -40.0 - i * 24.0 * randf() - i * 6.0,
			"speed": 90.0 + randf() * 70.0, "rest": 262.0 - minf(i * 1.6, 80.0) + randf() * 14.0, "landed": false,
			"turn": randf_range(-0.5, 0.5)})
	if not Effects.on("particles"):
		for paper in papers:
			paper["y"] = paper["rest"]


func _process(delta: float) -> void:
	time += delta
	for paper in papers:
		if paper["y"] < paper["rest"]:
			paper["y"] += paper["speed"] * delta
		elif not paper["landed"]:
			paper["landed"] = true
			Sound.play("paper")
	queue_redraw()
	if time >= DURATION:
		_finish()


func _finish() -> void:
	if not done:
		done = true
		GameState.go(NEXT_SCENE)


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed and not event.is_echo() 			and time > 0.4:
		get_viewport().set_input_as_handled()
		_finish()


func _draw() -> void:
	var colors := UITheme.colors()
	if not Art.blit(self, "screens/loading_" + UITheme.theme_name(), Vector2.ZERO):
		draw_rect(Rect2(0, 0, 640, 360), colors["bg2"])
		draw_rect(Rect2(0, 270, 640, 36), colors["bg"])
		draw_rect(Rect2(0, 270, 640, 1), colors["accent"])
	var shake := Vector2(2, 0) if int(time * 6) % 2 == 0 else Vector2.ZERO
	# the nerd and the desk, drawn at triple size
	draw_set_transform(Vector2(260, 128), 0.0, Vector2(3, 3))
	# the nerd sits behind the monitor, facing us
	Art.draw_character(self, Vector2(0, -2) + shake / 2.0, Art.hero_look(), "desk", int(time * 6.0))
	Art.draw_tile(self, "desk", Vector2(0, 24))
	Art.draw_tile(self, "desk", Vector2(-40, 24), 0, 1)
	draw_set_transform(Vector2.ZERO)
	for paper in papers:
		var flying: bool = not paper["landed"] and Effects.on("particles")
		var sway := sin(time * 4.0 + paper["x"]) * 12.0 if flying else 0.0
		var turn: float = time * 5.0 * paper["turn"] * 2.0 if flying else paper["turn"]
		var width := maxf(0.25, absf(cos(time * 6.0 + paper["x"]))) if flying else 1.0
		draw_set_transform(Vector2(paper["x"] + sway + 16, paper["y"] + 16).round(), turn, Vector2(width, 1))
		Art.draw_tile(self, "paper", Vector2(-16, -16))
	draw_set_transform(Vector2.ZERO)
	UITheme.bar(self, Rect2(172, 314, 296, 8), time / DURATION, colors["accent"], 12)
