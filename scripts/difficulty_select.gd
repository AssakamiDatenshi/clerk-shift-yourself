extends Control
## The screen between "New game" and the name: four cards, one for every difficulty, with a
## badge, a few words and the record of that difficulty. The panel below lists what the
## highlighted one changes, counted from Balance.DIFFICULTY.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Backdrop := preload("res://scripts/title_backdrop.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const COLORS := {"intern": Color("5dffb0"), "employee": Color("33e1ff"), "careerist": Color("ffd23f"),
	"shark": Color("ff3ea5")}
const CARD := Vector2(148, 196)
const FIRST := Vector2(13, 50)
const STEP := 155.0
const LIFT := 5.0

var index := 0
var cards: Array = []      # one Control per difficulty
var _frames: Array = []    # their drawn frames
var _changes: Label
var _time := 0.0
var _chosen := false


func _ready() -> void:
	index = Balance.DIFFICULTIES.find(Difficulty.valid(GameState.next_difficulty))
	var backdrop := Backdrop.new()
	backdrop.dim = 0.62
	add_child(backdrop)
	var head := UI.label(self, Texts.t("difficulty.title"), Vector2(0, 6), Vector2(640, 24), 20, Color("ff9ad2"),
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(head)
	var note := UI.label(self, Texts.t("difficulty.note"), Vector2(0, 31), Vector2(640, 12), 11, UITheme.DIM,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(note)
	for i in Balance.DIFFICULTIES.size():
		_add_card(i, str(Balance.DIFFICULTIES[i]))
	UI.window(self, Vector2(13, 253), Vector2(614, 66))
	UI.label(self, Texts.t("difficulty.changes"), Vector2(24, 259), Vector2(200, 12), 11, UITheme.accent())
	_changes = UI.label(self, "", Vector2(24, 273), Vector2(592, 42), 11, UITheme.TEXT)
	var menu := ChoiceMenu.new()   # for the mouse
	menu.centered = true
	menu.mouse_only = true
	add_child(menu)
	menu.position = Vector2(13, 326)
	menu.size = Vector2(110, 0)
	menu.setup([{"text": Texts.t("common.back"), "call": _back}], 11, 6)
	UI.keys(self, Vector2(150, 329), 480, [[Texts.t("keys.leftright"), Texts.t("difficulty.move")],
		[Texts.t("keys.action"), Texts.t("difficulty.choose")], [Texts.t("keys.esc"), Texts.t("keys.back")]])
	_refresh()


func _add_card(i: int, id: String) -> void:
	var card := Control.new()
	card.position = FIRST + Vector2(i * STEP, 0)
	card.size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_entered.connect(_point.bind(i))
	card.gui_input.connect(_clicked.bind(i))
	add_child(card)
	var color: Color = COLORS[id]
	var frame: Node2D = DrawNode.make(card, _draw_card.bind(i, id))
	_frames.append(frame)
	var title := UI.label(card, Difficulty.title(id), Vector2(4, 78), Vector2(CARD.x - 8, 14), 13, color,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(title)
	UI.label(card, Texts.t("difficulty.about." + id), Vector2(9, 98), Vector2(CARD.x - 18, 64), 11, UITheme.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	var record: Dictionary = Stats.record(id)
	var lines: Array = [Texts.t("difficulty.never")]
	if int(record["runs"]) > 0:
		lines = [Texts.t("difficulty.best", {"position": GameState.position_name(int(record["best_level"]))})]
		if int(record["best_days"]) > 0:
			lines.append(Texts.t("difficulty.finale", {"n": record["best_days"]}))
	UI.label(card, "\n".join(lines), Vector2(5, 164), Vector2(CARD.x - 10, 28), 11, UITheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER)
	cards.append(card)
	UI.slide_in(card, 0.05 + i * 0.07, Vector2(0, 40))


func _draw_card(ci: CanvasItem, i: int, id: String) -> void:
	var color: Color = COLORS[id]
	var chosen := i == index
	UITheme.window(ci, Rect2(Vector2.ZERO, CARD), color if chosen else color.darkened(0.55))
	if chosen:
		var pulse := 0.16 + (0.08 * sin(_time * 4.0) if Effects.on("ui_animations") else 0.0)
		ci.draw_rect(Rect2(4, 4, CARD.x - 8, 72), Color(color, pulse))
	var badge := Art.need("screens/difficulty_" + id)
	var at := Vector2(floorf((CARD.x - 64) / 2.0), 8)
	if chosen and Effects.on("ui_animations"):
		at.y += roundf(sin(_time * 3.0) * 2.0)
	ci.draw_texture(badge, at, Color.WHITE if chosen else Color(0.7, 0.7, 0.78))
	ci.draw_rect(Rect2(14, 94, CARD.x - 28, 1), Color(color, 0.6))
	# one mark for every step of the difficulty
	for step in Balance.DIFFICULTIES.size():
		ci.draw_rect(Rect2(CARD.x / 2.0 - 19 + step * 10, 158, 8, 3),
			color if step <= i else Color(1, 1, 1, 0.14))


## What the highlighted difficulty changes, counted from the base one.
func changes(id: String) -> Array:
	var result: Array = []
	for key: String in Balance.DIFFICULTY:
		if key == "quota_add":   # a list by floor: the most it adds is told
			var more: Array = Balance.DIFFICULTY[key][Balance.DIFFICULTIES.find(id)]
			if more.max() > 0:
				result.append(Texts.t("difficulty.lines." + key, {"n": more.max()}))
			continue
		var mine := Difficulty.value(key, id)
		var base := Difficulty.value(key, str(Balance.DIFFICULTIES[0]))
		if is_equal_approx(mine, base):
			continue
		var args := {"p": roundi(absf(mine - base) * 100.0), "n": roundi(mine - base),
			"x": String.num(mine, 2 if not is_equal_approx(mine * 10.0, roundf(mine * 10.0)) else 1)}
		result.append(Texts.t("difficulty.lines." + key, args))
	return result


func _refresh() -> void:
	for i in cards.size():
		var card: Control = cards[i]
		card.position.y = FIRST.y - (LIFT if i == index else 0.0)
		card.modulate = Color.WHITE if i == index else Color(0.82, 0.82, 0.88)
		_frames[i].queue_redraw()
	var lines := changes(str(Balance.DIFFICULTIES[index]))
	_changes.text = Texts.t("difficulty.base") if lines.is_empty() else " · ".join(lines)


func _process(delta: float) -> void:
	_time += delta
	if Effects.on("ui_animations") and index < _frames.size():
		_frames[index].queue_redraw()


func select(i: int) -> void:
	var next := wrapi(i, 0, Balance.DIFFICULTIES.size())
	if next == index:
		return
	index = next
	Sound.play("tick")
	_refresh()


func confirm() -> void:
	if _chosen:
		return
	_chosen = true
	GameState.next_difficulty = str(Balance.DIFFICULTIES[index])
	Sound.play("click")
	GameState.go("name_input")


func _back() -> void:
	GameState.go("menu")


func _point(i: int) -> void:
	select(i)


func _clicked(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		select(i)
		confirm()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.is_action("move_left"):
		get_viewport().set_input_as_handled()
		select(index - 1)
	elif event.is_action("move_right"):
		get_viewport().set_input_as_handled()
		select(index + 1)
	elif event.is_action("action"):
		get_viewport().set_input_as_handled()
		confirm()
	elif event.is_action("pause"):
		get_viewport().set_input_as_handled()
		_back()
