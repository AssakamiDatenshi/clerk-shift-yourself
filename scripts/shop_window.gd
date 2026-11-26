extends Control
## The window of a place on the night street: a neon title strip with the money, a picture
## of the place, a text and the options. It closes itself before running an option, Esc
## closes it. The picture follows the highlighted option.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const WIDTH := 604.0
const HEADER := 26.0
const FOOTER := 22.0
const MAX_HEIGHT := 348.0

var menu: VBoxContainer
var time := 0.0
var accent := Color("33e1ff")
var _art: Callable       # draw(ci, rect, highlighted option, time)
var _art_node: Node2D


## spec: "title", "body", "options" (see choice_menu.gd; one without "call" only closes),
## "accent", "art" (see _art), "art_size", "art_right".
static func open(parent: Node, spec: Dictionary) -> Control:
	var window: Control = load("res://scripts/shop_window.gd").new()
	attach(parent, window)
	window._build(spec)
	return window


static func attach(parent: Node, window: Control) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	parent.add_child(layer)
	layer.add_child(window)
	window.tree_exited.connect(layer.queue_free)


func _build(spec: Dictionary) -> void:
	accent = spec.get("accent", accent)
	_art = spec.get("art", Callable())
	var art_size: Vector2 = spec.get("art_size", Vector2(212, 176)) if _art.is_valid() else Vector2.ZERO
	var column := WIDTH - 24.0 - (art_size.x + 12.0 if art_size.x > 0 else 0.0)
	var body: String = spec.get("body", "")
	var body_height := 0.0 if body.is_empty() else UI.text_height(body, column) + 10.0
	var options: Array = spec["options"]
	var padding := ChoiceMenu.PADDING
	var menu_height := _menu_height(options, column, padding)
	while HEADER + body_height + menu_height + FOOTER > MAX_HEIGHT and padding > 1:
		padding -= 1
		menu_height = _menu_height(options, column, padding)
	var inner := maxf(art_size.y + 8.0, body_height + menu_height + 8.0)
	var height := HEADER + inner + FOOTER
	var origin := Vector2(floorf((640 - WIDTH) / 2.0), floorf((360 - height) / 2.0))
	_chrome(origin, Vector2(WIDTH, height), spec["title"])
	var column_x := 12.0
	if art_size.x > 0:
		var art_x := WIDTH - 12.0 - art_size.x if spec.get("art_right", false) else 12.0
		if not spec.get("art_right", false):
			column_x = art_size.x + 24.0
		var area := Rect2(origin + Vector2(art_x, HEADER + 4.0), Vector2(art_size.x, inner - 8.0))
		_art_node = DrawNode.make(self, func(ci: CanvasItem):
			UITheme.chamfer(ci, area.grow(2), UITheme.OUTLINE, 3)
			UITheme.chamfer(ci, area.grow(1), accent.darkened(0.25), 2)
			_art.call(ci, area, menu.index if menu else 0, time))
	if not body.is_empty():
		UI.label(self, body, origin + Vector2(column_x, HEADER + 6.0), Vector2(column, body_height), 11)
	_make_menu(options, origin + Vector2(column_x - 4.0, HEADER + body_height + 4.0), column + 8.0, padding)
	var hints: Array = [[Texts.t("keys.action"), Texts.t("keys.choose")],
		[Texts.t("keys.esc"), Texts.t("keys.back")]]
	if options.size() > 1:
		hints.push_front([Texts.t("keys.updown"), Texts.t("keys.select")])
	UI.keys(self, origin + Vector2(0, height - FOOTER + 6.0), WIDTH, hints)
	_appear()


## Darkness, frame, title strip in the neon colour of the place and the money.
func _chrome(origin: Vector2, area: Vector2, title: String) -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	UI.rect(self, Vector2(-24, -24), size + Vector2(48, 48), Color(0.01, 0.0, 0.04, 0.7))
	var title_width := Art.text_width(title)
	var cash := Texts.t("common.money", {"n": GameState.run["money"]})
	var cash_width := Art.text_width(cash)
	DrawNode.make(self, func(ci: CanvasItem):
		UITheme.window(ci, Rect2(origin - Vector2(3, 3), area + Vector2(6, 6)), accent)
		ci.draw_rect(Rect2(origin + Vector2(2, 3), Vector2(area.x - 4, 19)), accent.darkened(0.72))
		UITheme.stripes(ci, Rect2(origin + Vector2(title_width + 26, 7),
			Vector2(maxf(0.0, area.x - title_width - cash_width - 66), 10)))
		ci.draw_rect(Rect2(origin + Vector2(2, 22), Vector2(area.x - 4, 1)), accent)
		UITheme.plate(ci, Rect2(origin + Vector2(area.x - cash_width - 28, 5), Vector2(cash_width + 22, 15)))
		Icons.draw(ci, "coin", origin + Vector2(area.x - cash_width - 24, 8), UITheme.GOLD)
		ci.draw_rect(Rect2(origin + Vector2(8, area.y - FOOTER + 2), Vector2(area.x - 16, 1)),
			Color(accent, 0.35)))
	UI.label(self, title, origin + Vector2(12, 7), Vector2(0, 0), 11, accent.lightened(0.35))
	UI.label(self, cash, origin + Vector2(area.x - cash_width - 12, 7), Vector2(0, 0), 11, UITheme.GOOD)


func _menu_height(options: Array, width: float, padding: int) -> float:
	var total := 0.0
	for option in options:
		total += ChoiceMenu.row_height(str(option["text"]), width + 8.0, 11, padding) + 1.0
	return total


func _make_menu(options: Array, at: Vector2, width: float, padding: int = ChoiceMenu.PADDING,
		centered: bool = false) -> void:
	var wrapped: Array = []
	for option in options:
		var copy: Dictionary = option.duplicate()
		copy["call"] = _pick.bind(option.get("call", Callable()))
		wrapped.append(copy)
	menu = ChoiceMenu.new()
	menu.centered = centered
	add_child(menu)
	menu.position = at
	menu.size = Vector2(width, 0)
	menu.setup(wrapped, 11, padding)


func _appear() -> void:
	if not Effects.on("transitions"):
		return
	modulate.a = 0.0
	position.y = 10.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.14)
	tween.parallel().tween_property(self, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	time += delta
	if _art_node:
		_art_node.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action("pause") \
			and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		Sound.play("click")
		_pick(Callable())


func _pick(callback: Callable) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	if callback.is_valid():
		callback.call()
