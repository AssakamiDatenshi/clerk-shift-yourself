extends Control
## Statistics of all runs: big totals, how many runs reached each position, the best result
## and the latest runs.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Backdrop := preload("res://scripts/title_backdrop.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const TILES := [["runs", "case", "35dcff"], ["finals", "trophy", "ffe45c"], ["fired", "cross", "ff5d63"],
	["demotions", "warn", "ffb347"]]
const GROW_SECONDS := 0.8
const COLUMNS := [26.0, 214.0, 380.0, 470.0]   # name, position, days, result

var time := 0.0
var _numbers: Array = []     # [label, value]: they count up as the screen opens
var _bars: Node2D


func _ready() -> void:
	var data: Dictionary = Stats.data
	var backdrop := Backdrop.new()
	backdrop.dim = 0.72
	add_child(backdrop)
	var head := UI.label(self, Texts.t("stats.title"), Vector2(0, 6), Vector2(640, 24), 20, Color("ff9ad2"),
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(head)
	for i in TILES.size():
		var at := Vector2(13 + i * 155, 34)
		var color := Color(str(TILES[i][2]))
		UI.window(self, at, Vector2(149, 52), color.darkened(0.25))
		UI.icon(self, TILES[i][1], at + Vector2(10, 12), color, 3)
		var number := UI.label(self, "0", at + Vector2(46, 7), Vector2(96, 24), 20, color)
		UI.label(self, Texts.t("stats.tile_" + TILES[i][0]), at + Vector2(46, 33), Vector2(98, 12), 11, UITheme.TEXT)
		_numbers.append([number, int(data[TILES[i][0]])])
	# how often each position was reached
	UI.window(self, Vector2(13, 92), Vector2(336, 130))
	UI.label(self, Texts.t("stats.reached"), Vector2(24, 99), Vector2(316, 12), 11, UITheme.accent())
	for level in GameState.positions.size():
		var y := 119.0 + level * 19.0
		UI.label(self, GameState.position_name(level), Vector2(24, y), Vector2(80, 12), 11, UITheme.TEXT)
		UI.label(self, str(int(data["reached"][level])), Vector2(298, y), Vector2(40, 12), 11, UITheme.GOLD,
			HORIZONTAL_ALIGNMENT_RIGHT)
	_bars = DrawNode.make(self, _draw_bars)
	# the best result and what all the runs added up to
	UI.window(self, Vector2(355, 92), Vector2(272, 130))
	UI.label(self, Texts.t("stats.record"), Vector2(366, 99), Vector2(250, 12), 11, UITheme.accent())
	UI.icon(self, "trophy", Vector2(367, 117), UITheme.GOLD, 3)
	UI.label(self, GameState.position_name(int(data["best_level"])), Vector2(402, 116), Vector2(216, 24), 20,
		UITheme.GOLD)
	var fastest: int = data["best_days"]
	UI.label(self, Texts.t("stats.fastest", {"n": fastest}) if fastest > 0 else Texts.t("stats.no_final"),
		Vector2(402, 140), Vector2(216, 12), 11, UITheme.DIM)
	var y := 164.0
	for key in ["days", "tasks", "kills"]:
		UI.label(self, Texts.t("stats." + key, {"n": int(data[key])}), Vector2(366, y), Vector2(252, 12), 11,
			UITheme.TEXT)
		y += 17.0
	# the latest runs as a table
	UI.window(self, Vector2(13, 228), Vector2(614, 94))
	UI.label(self, Texts.t("stats.history"), Vector2(24, 234), Vector2(180, 12), 11, UITheme.accent())
	var history: Array = data["history"]
	if history.is_empty():
		UI.label(self, Texts.t("stats.none"), Vector2(0, 270), Vector2(640, 12), 11, UITheme.DIM,
			HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var titles := ["col_position", "col_days", "col_result"]
		for i in titles.size():
			UI.label(self, Texts.t("stats." + titles[i]), Vector2(COLUMNS[i + 1], 234), Vector2(110, 12), 11,
				UITheme.DIM)
	for row in history.size():
		var item: Dictionary = history[row]
		var line := 248.0 + row * 14.0
		if row % 2 == 0:
			UI.rect(self, Vector2(19, line - 1), Vector2(602, 14), Color(1, 1, 1, 0.05))
		var result := str(item["result"])
		var cells := [str(item["name"]), GameState.position_name(int(item["level"])), str(int(item["days"])),
			Texts.t("stats.result_" + result)]
		var tone: Color = {"fired": UITheme.BAD, "final": UITheme.GOLD, "abandoned": UITheme.DIM}[result]
		for i in cells.size():
			UI.label(self, cells[i], Vector2(COLUMNS[i], line), Vector2(150, 12), 11,
				tone if i == 3 else UITheme.TEXT)
	var menu := ChoiceMenu.new()
	menu.centered = true
	add_child(menu)
	menu.position = Vector2(250, 326)
	menu.size = Vector2(140, 0)
	menu.setup([{"text": Texts.t("common.back"), "call": func(): GameState.go("menu")}], 11, 6)
	UI.keys(self, Vector2(430, 329), 200, [[Texts.t("keys.esc"), Texts.t("keys.back")]])
	_count_up(0.0 if Effects.on("ui_animations") else 1.0)


func _count_up(part: float) -> void:
	for entry in _numbers:
		entry[0].text = str(roundi(entry[1] * part))


func _draw_bars(ci: CanvasItem) -> void:
	var data: Dictionary = Stats.data
	var most := 1
	for count in data["reached"]:
		most = maxi(most, int(count))
	var grown := 1.0 if not Effects.on("ui_animations") else ease(clampf(time / GROW_SECONDS, 0.0, 1.0), 0.4)
	for level in GameState.positions.size():
		var color: Color = [Color("b6d089"), Color("86e0b2"), Color("5fd4ea"), Color("f2b45c"),
			Color("ff4fd8")][level % 5]
		UITheme.bar(ci, Rect2(108, 121 + level * 19, 186, 8), float(data["reached"][level]) / most * grown, color, 6)


func _process(delta: float) -> void:
	var before := time
	time += delta
	if before < GROW_SECONDS and Effects.on("ui_animations"):
		_count_up(clampf(time / GROW_SECONDS, 0.0, 1.0))
		_bars.queue_redraw()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		GameState.go("menu")
