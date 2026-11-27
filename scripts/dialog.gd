extends Control
## Modal window with a title, a text and options. Closes itself before running an option.
## The same window serves talks, shops, the canteen, pause and settings.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const WIDTH := 460.0
const NARROW := 300.0     # a window without text is as narrow as its options allow
const HEADER := 24.0      # title strip
const FOOTER := 20.0      # key hints
const MAX_HEIGHT := 352.0

signal closed

static var _closed_at := -1000     # a window opened right after another one does not pop up again


## options: see choice_menu.gd. An option without "call" just closes the window.
static func open(parent: Node, title: String, body: String, options: Array) -> Control:
	var dialog: Control = load("res://scripts/dialog.gd").new()
	var layer := CanvasLayer.new()
	layer.layer = 10
	parent.add_child(layer)
	layer.add_child(dialog)
	dialog.tree_exited.connect(layer.queue_free)
	dialog._build(title, body, options)
	return dialog


func _build(title: String, body: String, options: Array) -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	var fresh := Time.get_ticks_msec() - _closed_at > 120
	# the dim reaches past the screen, so that the window may move while it appears
	UI.rect(self, Vector2(-24, -24), size + Vector2(48, 48), Color(0.01, 0.0, 0.04, 0.66))
	var width := WIDTH
	if body.is_empty():
		var longest := Art.text_width(title) + 60.0
		for option in options:
			longest = maxf(longest, Art.text_width(str(option["text"])) + 60.0)
		width = clampf(longest, NARROW, WIDTH)
	var body_height := 0.0
	if not body.is_empty():
		var measured := Art.font().get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, width - 24,
			Art.FONT_SIZE)
		body_height = measured.y + measured.y / Art.FONT_SIZE + 6.0  # plus line spacing
	# long lists move their lines closer together
	var padding := ChoiceMenu.PADDING
	var gap := 1
	var menu_height := _menu_height(options, width - 16, padding, gap)
	while HEADER + body_height + menu_height + FOOTER > MAX_HEIGHT and padding > 1:
		if gap > 0:
			gap = 0
		else:
			padding -= 1
		menu_height = _menu_height(options, width - 16, padding, gap)
	var height := HEADER + body_height + menu_height + FOOTER
	var origin := Vector2(floorf((640 - width) / 2.0), maxf(4.0, floorf((360 - height) / 2.0)))
	var title_width := Art.text_width(title)
	DrawNode.make(self, func(ci: CanvasItem):
		var box := Rect2(origin - Vector2(3, 3), Vector2(width + 6, height + 6))
		UITheme.window(ci, box)
		var colors := UITheme.colors()
		var strip := Rect2(origin + Vector2(0, 3), Vector2(width, 18))
		if not Art.patch(ci, "ui/title_bar_" + UITheme.theme_name(), strip):
			ci.draw_rect(Rect2(strip.position, Vector2(width, 17)), colors["bg2"])
			ci.draw_rect(Rect2(origin + Vector2(0, 20), Vector2(width, 1)), colors["accent"])
		UITheme.stripes(ci, Rect2(origin + Vector2(title_width + 22, 6), Vector2(width - title_width - 34, 10)))
		ci.draw_rect(Rect2(origin + Vector2(8, height - FOOTER + 3), Vector2(width - 16, 1)),
			Color(colors["accent"], 0.35)))
	UI.label(self, title, origin + Vector2(12, 6), Vector2(width - 24, 12), 11, UITheme.accent())
	UI.label(self, body, origin + Vector2(12, HEADER + 1), Vector2(width - 24, body_height), 11)
	var wrapped: Array = []
	for option in options:
		var copy: Dictionary = option.duplicate()
		copy["call"] = _pick.bind(option.get("call", Callable()))
		wrapped.append(copy)
	var menu := ChoiceMenu.new()
	add_child(menu)
	menu.position = origin + Vector2(8, HEADER + body_height)
	menu.size = Vector2(width - 16, 0)
	menu.setup(wrapped, 11, padding, gap)
	var hints: Array = [[Texts.t("keys.action"), Texts.t("keys.choose")]]
	if options.size() > 1:
		hints.push_front([Texts.t("keys.updown"), Texts.t("keys.select")])
	UI.keys(self, origin + Vector2(0, height - FOOTER + 7), width, hints)
	if fresh and Effects.on("transitions"):
		_appear()


func _menu_height(options: Array, width: float, padding: int, gap: int) -> float:
	var total := 0.0
	for option in options:
		total += ChoiceMenu.row_height(str(option["text"]), width, 11, padding) + gap
	return total


## The window rises into place while the darkness gathers.
func _appear() -> void:
	modulate.a = 0.0
	position.y = 10.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.14)
	tween.parallel().tween_property(self, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)


func _pick(callback: Callable) -> void:
	if is_queued_for_deletion():
		return
	_closed_at = Time.get_ticks_msec()
	hide()
	queue_free()
	closed.emit()
	if callback.is_valid():
		callback.call()
