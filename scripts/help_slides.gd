extends Control
## "How to play" as slides: one mechanic of the game on each, a small living picture made of the
## game's own sprites and a few lines of text. The list on the left jumps to a mechanic, Back
## and Next turn the pages, Esc closes. Opened by scripts/help_window.gd from the main menu and
## the pause menus; while it is open the office stands still (it is the office's "modal").
## Only what the game really does is described here; the numbers come from data/balance.gd.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const ShopArt := preload("res://scripts/shop_art.gd")
const ShopWindow := preload("res://scripts/shop_window.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const SLIDES := ["move", "shark", "tasks", "minigames", "quota", "reputation", "thieves", "lunch", "rush",
	"assistant", "evening", "haircut", "suspicion", "alley", "save"]
const WIDTH := 604.0
const HEIGHT := 326.0
const HEADER := 26.0
const FOOTER := 22.0
const LIST_WIDTH := 150.0
const DEMO := Vector2(300, 150)
const ACCENT := Color("33e1ff")
const NEON := Color("ff297a")   # the Shark's frame, as on the office floor

var page := 0
var back := Callable()
var menu: VBoxContainer
var time := 0.0            # time of the current slide's picture, from 0 on every page
var _origin := Vector2.ZERO
var _demo_area := Rect2()
var _demo_node: Control    # clips the picture to its frame
var _title: Label
var _text: Label
var _count: Label
var _buttons: Array = []   # [label, step, plate]
var _hero := {}
var _shark := {}
var _colleague := {}
var _thief := {}


static func open(owner: Node, on_back: Callable = Callable(), first: int = 0) -> Control:
	var window: Control = load("res://scripts/help_slides.gd").new()
	window.back = on_back
	window.page = clampi(first, 0, SLIDES.size() - 1)
	ShopWindow.attach(owner, window)
	window._build()
	if "modal" in owner:
		owner.modal = window
	return window


## The text of a slide with the numbers of the balance put in.
static func text_of(id: String) -> String:
	return Texts.t("help.slides.%s.text" % id, {
		"max": Balance.MAX_WARNINGS, "a": _clock(Balance.LUNCH_START), "b": _clock(Balance.LUNCH_END),
		"lunch_from": GameState.position_name(Balance.LUNCH_FROM_LEVEL),
		"rush_from": GameState.position_name(Balance.RUSH_FROM_LEVEL),
		"assistant_from": GameState.position_name(Balance.ASSISTANT_FROM_LEVEL),
		"cars_from": GameState.position_name(int(Balance.UNLOCK_LEVEL["cars"])),
		"snacks": Balance.SNACKS_PER_DAY, "days": Balance.HAIRCUT_EVERY, "decay": Balance.SUSPICION_DAILY_DECAY,
		"wage": Difficulty.price(Balance.ASSISTANT_WAGE), "event_day": Balance.DAY_EVENT_FROM_DAY,
		"rep": roundi((Balance.SHARK_REP - 1.0) * 100.0)})


static func _clock(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _build() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	_origin = Vector2(floorf((640 - WIDTH) / 2.0), floorf((360 - HEIGHT) / 2.0))
	_looks()
	UI.rect(self, Vector2(-24, -24), size + Vector2(48, 48), Color(0.01, 0.0, 0.04, 0.72))
	DrawNode.make(self, _draw_chrome)
	UI.label(self, Texts.t("help.title"), _origin + Vector2(12, 7), Vector2.ZERO, 11, ACCENT.lightened(0.35))
	var options: Array = []
	for i in SLIDES.size():
		options.append({"text": Texts.t("help.slides.%s.title" % SLIDES[i]), "call": _go.bind(i)})
	menu = ChoiceMenu.new()
	add_child(menu)
	menu.position = _origin + Vector2(8, HEADER + 6)
	menu.size = Vector2(LIST_WIDTH, 0)
	menu.setup(options, 11, 3, 1)
	var right := _origin.x + LIST_WIDTH + 26.0
	var column := WIDTH - LIST_WIDTH - 38.0
	_demo_area = Rect2(Vector2(right + floorf((column - DEMO.x) / 2.0), _origin.y + HEADER + 8), DEMO)
	_demo_node = Control.new()
	_demo_node.clip_contents = true
	_demo_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_demo_node.position = _demo_area.position
	_demo_node.size = _demo_area.size
	_demo_node.draw.connect(func(): _draw_demo(_demo_node))
	add_child(_demo_node)
	_title = UI.label(self, "", Vector2(right, _demo_area.end.y + 6), Vector2(column, 16), 13, Color.WHITE,
		HORIZONTAL_ALIGNMENT_CENTER)
	_text = UI.label(self, "", Vector2(right, _demo_area.end.y + 24), Vector2(column, 66), 11)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buttons_y := _origin.y + HEIGHT - FOOTER - 24
	for pair: Array in [[Texts.t("help.back"), -1, right], [Texts.t("help.next"), 1, right + column - 90.0]]:
		var plate := Rect2(Vector2(pair[2], buttons_y), Vector2(90, 18))
		var label := UI.label(self, pair[0], plate.position + Vector2(0, 3), Vector2(90, 12), 11, Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		var step: int = pair[1]
		label.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_turn(step))
		_buttons.append([label, step, plate])
	_count = UI.label(self, "", Vector2(right + 90, buttons_y + 3), Vector2(column - 180, 12), 11, UITheme.DIM,
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.keys(self, _origin + Vector2(0, HEIGHT - FOOTER + 6.0), WIDTH, [
		[Texts.t("keys.updown"), Texts.t("help.keys_list")], [Texts.t("keys.leftright"), Texts.t("help.keys_pages")],
		[Texts.t("keys.esc"), Texts.t("keys.back")]])
	_go(page)
	if Effects.on("transitions"):
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.14)


## Looks of the people in the pictures: the hero as he is now (or as a run starts him).
func _looks() -> void:
	var run: Dictionary = GameState.run
	if run.is_empty() or not run.has("look"):
		GameState.run = {}
	_hero = Art.hero_look({"shark": false})
	_shark = Art.hero_look({"shark": true})
	GameState.run = run
	_colleague = Art.person_look({"id": "f0_2", "type": "workaholic"})
	_thief = Art.person_look({"id": "f1_5", "type": "slacker"})


func _go(i: int) -> void:
	page = wrapi(i, 0, SLIDES.size())
	time = 0.0
	if menu.index != page:
		menu.index = page
		menu._refresh()
	var id: String = SLIDES[page]
	_title.text = Texts.t("help.slides.%s.title" % id)
	_text.text = text_of(id)
	_count.text = "%d / %d" % [page + 1, SLIDES.size()]


func _turn(step: int) -> void:
	Sound.play("click")
	_go(page + step)


func _close() -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	if back.is_valid():
		back.call()


func _process(delta: float) -> void:
	time += delta
	if menu.index != page:   # moved through the list
		_go(menu.index)
	_demo_node.queue_redraw()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or not is_visible_in_tree():
		return
	if event.is_action("pause"):
		get_viewport().set_input_as_handled()
		Sound.play("click")
		_close()
	elif event.is_action("move_left") or event.is_action("move_right"):
		get_viewport().set_input_as_handled()
		_turn(-1 if event.is_action("move_left") else 1)


func _draw_chrome(ci: CanvasItem) -> void:
	var area := Vector2(WIDTH, HEIGHT)
	UITheme.window(ci, Rect2(_origin - Vector2(3, 3), area + Vector2(6, 6)), ACCENT)
	ci.draw_rect(Rect2(_origin + Vector2(2, 3), Vector2(area.x - 4, 19)), ACCENT.darkened(0.72))
	ci.draw_rect(Rect2(_origin + Vector2(2, 22), Vector2(area.x - 4, 1)), ACCENT)
	ci.draw_rect(Rect2(_origin + Vector2(LIST_WIDTH + 14, HEADER + 4), Vector2(1, HEIGHT - HEADER - FOOTER - 8)),
		Color(ACCENT, 0.35))
	ci.draw_rect(Rect2(_origin + Vector2(8, area.y - FOOTER + 2), Vector2(area.x - 16, 1)), Color(ACCENT, 0.35))
	for pair: Array in _buttons:
		UITheme.plate(ci, pair[2], ACCENT)
	UITheme.chamfer(ci, _demo_area.grow(2), UITheme.OUTLINE, 3)
	UITheme.chamfer(ci, _demo_area.grow(1), ACCENT.darkened(0.25), 2)


# ---------------------------------------------------------------- the living pictures

func _draw_demo(ci: CanvasItem) -> void:
	var area := Rect2(Vector2.ZERO, DEMO)
	ci.draw_rect(area, Color("140f22"))
	var id: String = SLIDES[page]
	call("_demo_" + id, ci, area, time)
	ci.draw_set_transform(Vector2.ZERO)


## A strip of office floor in the lower part of the picture, drawn twice as large.
func _floor(ci: CanvasItem, area: Rect2, level: int = 0) -> void:
	ci.draw_set_transform(area.position, 0.0, Vector2(2, 2))
	for x in range(0, int(area.size.x / 2.0), 32):
		for y in range(0, int(area.size.y / 2.0) + 32, 32):
			Art.draw_tile(ci, "floor", Vector2(x, y), level, (x / 32 + y / 32) % 2)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_rect(Rect2(area.position, Vector2(area.size.x, 6)), Color(0, 0, 0, 0.35))


## A person twice as large; at is the feet in the picture, in screen pixels.
func _person(ci: CanvasItem, at: Vector2, look: Dictionary, anim: String, t: float, fps: float = 6.0) -> void:
	var all := Art.frames(look)
	if not all.has_animation(anim):
		anim = "idle_down"
	var frame := int(t * fps) % all.get_frame_count(anim)
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(at + Vector2(-22, -8), Vector2(44, 14)), false)
	ci.draw_texture_rect(all.get_frame_texture(anim, frame), Rect2(at - Vector2(32, 60), Vector2(64, 64)), false)


## A sprite drawn "by" times larger; at is where its top-left lands.
func _big(ci: CanvasItem, sprite_name: String, at: Vector2, by: float, frame: int = 0, tint: Color = Color.WHITE) -> void:
	ci.draw_set_transform(at.round(), 0.0, Vector2(by, by))
	Art.blit(ci, sprite_name, Vector2.ZERO, frame, tint)
	ci.draw_set_transform(Vector2.ZERO)


## An interface icon (scripts/icons.gd) "by" times larger; the frame argument is unused.
func _icon(ci: CanvasItem, icon: String, at: Vector2, by: float, _frame: int = 0, tint: Color = Color.WHITE) -> void:
	ci.draw_set_transform(at.round(), 0.0, Vector2(by, by))
	Icons.draw(ci, icon, Vector2.ZERO, tint)
	ci.draw_set_transform(Vector2.ZERO)


## A walk from a to b and back, "period" seconds each way; returns [x, facing right].
func _patrol(a: float, b: float, period: float, t: float) -> Array:
	var phase := fmod(t, period * 2.0)
	if phase < period:
		return [lerpf(a, b, phase / period), true]
	return [lerpf(b, a, (phase - period) / period), false]


func _demo_move(ci: CanvasItem, area: Rect2, t: float) -> void:
	_floor(ci, area)
	var walk := _patrol(area.position.x + 50, area.end.x - 110, 2.2, t)
	_person(ci, Vector2(walk[0], area.end.y - 22), _hero, "walk_right" if walk[1] else "walk_left", t)
	var keys := area.end - Vector2(84, 66)
	UITheme.key_cap(ci, keys + Vector2(22, 0), "W")
	UITheme.key_cap(ci, keys + Vector2(8, 16), "A")
	UITheme.key_cap(ci, keys + Vector2(22, 16), "S")
	UITheme.key_cap(ci, keys + Vector2(36, 16), "D")
	UITheme.key_cap(ci, keys + Vector2(58, 16), "E")
	UITheme.key_cap(ci, keys + Vector2(54, 36), "Esc")


func _demo_tasks(ci: CanvasItem, area: Rect2, t: float) -> void:
	_floor(ci, area)
	var loop := fmod(t, 5.0)
	var desk := Vector2(area.end.x - 80, area.end.y - 22)
	_person(ci, desk, _colleague, "idle_down", t)
	var reached := loop > 2.4
	var x := lerpf(area.position.x + 40, desk.x - 62, clampf(loop / 2.4, 0.0, 1.0))
	_person(ci, Vector2(x, area.end.y - 18), _hero, "idle_right" if reached else "walk_right", t)
	if not reached:
		_big(ci, "markers/offer", desk + Vector2(-9, -96 + sin(t * 6.0) * 3.0), 1.5)
		_big(ci, "markers/arrow", Vector2(x + 30, area.end.y - 60), 1.0)
	else:   # the task goes into the notepad with its deadline
		var card := Rect2(area.position + Vector2(10, 10), Vector2(120, 30))
		UITheme.plate(ci, card, UITheme.GOOD)
		Icons.draw(ci, "case", card.position + Vector2(6, 5), UITheme.GOLD)
		Icons.draw(ci, "clock", card.position + Vector2(6, 17), UITheme.TEXT)
		UITheme.bar(ci, Rect2(card.position + Vector2(20, 19), Vector2(92, 5)), 1.0 - (loop - 2.4) / 2.6, UITheme.GOOD)
		Icons.draw(ci, "coin", card.position + Vector2(20, 5), UITheme.GOLD)


func _demo_minigames(ci: CanvasItem, area: Rect2, t: float) -> void:
	var loop := fmod(t, 3.0)
	var form := area.position + Vector2(area.size.x / 2.0 - 86, 6)
	ci.draw_set_transform(form, 0.0, Vector2(1, 1))
	Art.blit(ci, "activities/stamp_form", Vector2.ZERO)
	ci.draw_set_transform(Vector2.ZERO)
	var target := form + Vector2(110, 86)
	Art.blit(ci, "activities/stamp_target", target)
	if loop > 1.6:
		Art.blit(ci, "activities/stamp_print", target + Vector2(2, 2), 0)
	var hover := clampf(loop / 1.2, 0.0, 1.0)
	var tool := (form + Vector2(20, 20)).lerp(target + Vector2(10, -4), hover)
	if loop > 1.2 and loop < 1.6:
		tool.y += 8.0
	Art.blit(ci, "activities/stamp_tool", tool)
	if loop > 1.6:
		Icons.draw(ci, "check", target + Vector2(44, 0), UITheme.GOOD)


func _demo_quota(ci: CanvasItem, area: Rect2, t: float) -> void:
	var loop := fmod(t, 6.0)
	var quota := 6
	var done := mini(quota, int(loop / 0.6))
	var row := area.position + Vector2(area.size.x / 2.0 - quota * 13, 30)
	for i in quota:
		var box := Rect2(row + Vector2(i * 26, 0), Vector2(20, 20))
		UITheme.plate(ci, box, UITheme.GOOD if i < done else UITheme.DIM)
		if i < done:
			Icons.draw(ci, "check", box.position + Vector2(5, 5), UITheme.GOOD)
	if done >= quota:
		_big(ci, "ui/quota_met", row + Vector2(quota * 26 + 4, 0), 2.0)
	var warn := area.position + Vector2(area.size.x / 2.0 - 39, 84)
	var lit := int(fmod(t, 6.0) / 2.0) + 1
	for i in 3:
		var colour := UITheme.BAD if i < lit else Color(UITheme.DIM, 0.4)
		if i == 2 and lit == 3 and fmod(t, 0.5) < 0.25:
			colour = Color.WHITE
		_icon(ci, "warn", warn + Vector2(i * 30, 0), 2.0, 0, colour)


func _demo_reputation(ci: CanvasItem, area: Rect2, t: float) -> void:
	var loop := fmod(t, 6.0)
	var bar := Rect2(area.position + Vector2(30, 60), Vector2(area.size.x - 60, 10))
	var lock_at := 0.7
	var bought := loop > 3.0
	var part := minf(loop / 2.0, lock_at) if not bought else lerpf(lock_at, 1.0, clampf((loop - 3.4) / 1.4, 0.0, 1.0))
	UITheme.bar(ci, bar, part, UITheme.GOLD)
	var lock := Vector2(bar.position.x + bar.size.x * lock_at - 9, bar.position.y - 24)
	if not bought:
		_icon(ci, "lock", lock, 2.0, 0, UITheme.BAD if part >= lock_at else UITheme.TEXT)
	else:
		_icon(ci, "check", lock, 2.0, 0, UITheme.GOOD)
	var shelf := area.position + Vector2(area.size.x / 2.0 - 48, 94)
	for i in 3:
		var shown := bought or fmod(t, 1.0) < 0.6
		_icon(ci, ["clock", "suit", "case"][i], shelf + Vector2(i * 36, 0), 3.0, 0,
			UITheme.GOLD if bought else Color(UITheme.TEXT, 1.0 if shown else 0.5))
	if part >= 1.0:
		_icon(ci, "star", bar.end + Vector2(-8, -34), 2.0, 0, UITheme.GOLD)


func _demo_thieves(ci: CanvasItem, area: Rect2, t: float) -> void:
	_floor(ci, area, 1)
	var loop := fmod(t, 5.0)
	var thief_x := lerpf(area.position.x + 60, area.end.x - 90, clampf(loop / 2.5, 0.0, 1.0))
	var caught := loop > 3.6
	var feet := Vector2(thief_x, area.end.y - 30)
	_person(ci, feet, _thief, "idle_down" if caught or loop > 2.5 else "walk_right", t)
	if not caught:
		_big(ci, "markers/thief", feet + Vector2(-18, -110), 1.5, int(t * 4.0) % 2)
	var hero_x := lerpf(area.position.x + 10, thief_x - 56, clampf((loop - 1.0) / 1.8, 0.0, 1.0))
	_person(ci, Vector2(hero_x, area.end.y - 20), _hero, "walk_right" if loop < 2.8 else "idle_right", t)
	if loop > 2.8 and not caught:
		var fill := clampf((loop - 2.8) / 0.8, 0.0, 1.0)
		UITheme.bar(ci, Rect2(feet + Vector2(-24, -78), Vector2(48, 5)), fill, UITheme.BAD)
		UITheme.key_cap(ci, Vector2(hero_x - 4, area.end.y - 102), "E")
	if caught:
		Icons.draw(ci, "check", feet + Vector2(-5, -84), UITheme.GOOD)


func _demo_lunch(ci: CanvasItem, area: Rect2, t: float) -> void:
	var shelf := area.position + Vector2(0, 40)
	ci.draw_texture_rect_region(Art.need("lunch/shelf"), Rect2(shelf, Vector2(area.size.x, 36)),
		Rect2(Vector2.ZERO, Vector2(area.size.x, 36)))
	var dishes := ["dish_soup", "dish_salad", "dish_cutlet", "dish_tea", "dish_bun"]
	for i in dishes.size():
		var x := fposmod(area.size.x - t * 40.0 + i * 70.0, area.size.x + 40.0) - 36.0
		Art.blit(ci, "lunch/" + dishes[i], shelf + Vector2(x, -6))
	var clock := area.position + Vector2(10, 8)
	Icons.draw(ci, "clock", clock, UITheme.GOLD)
	_text_at(ci, "%s - %s" % [_clock(Balance.LUNCH_START), _clock(Balance.LUNCH_END)], clock + Vector2(14, 9))
	var satiety := 0.25 + 0.75 * absf(sin(t * 0.6))
	Icons.draw(ci, "fork", area.position + Vector2(10, area.size.y - 28), UITheme.TEXT)
	UITheme.bar(ci, Rect2(area.position + Vector2(26, area.size.y - 26), Vector2(area.size.x - 40, 6)), satiety,
		UITheme.GOOD if satiety > 0.5 else UITheme.WARN)


## A line of text in the picture (numbers only, they do not need translating).
func _text_at(ci: CanvasItem, text: String, at: Vector2) -> void:
	Art.draw_text(ci, at, text, 0, UITheme.TEXT, 11)


func _demo_rush(ci: CanvasItem, area: Rect2, t: float) -> void:
	_floor(ci, area, 1)
	var feet := Vector2(area.position.x + area.size.x / 2.0, area.end.y - 24)
	_person(ci, feet, _colleague, "idle_down", t)
	var pulse := 1.0 + 0.15 * sin(t * 10.0)
	_big(ci, "markers/rush", feet + Vector2(-16 * pulse, -112), 2.0 * pulse)
	var card := Rect2(area.position + Vector2(10, 10), Vector2(110, 30))
	UITheme.plate(ci, card, Color("ff4fb8"))
	Icons.draw(ci, "bolt", card.position + Vector2(6, 5), Color("ff4fb8"))
	Icons.draw(ci, "coin", card.position + Vector2(20, 5), UITheme.GOLD)
	Icons.draw(ci, "coin", card.position + Vector2(30, 5), UITheme.GOLD)
	UITheme.bar(ci, Rect2(card.position + Vector2(8, 20), Vector2(94, 5)), 1.0 - fmod(t, 3.0) / 3.0, Color("ff4fb8"))


func _demo_assistant(ci: CanvasItem, area: Rect2, t: float) -> void:
	_floor(ci, area, 2)
	_person(ci, Vector2(area.position.x + 50, area.end.y - 24), _hero, "idle_right", t)
	UITheme.key_cap(ci, Vector2(area.position.x + 42, area.end.y - 104), "Q")
	var walk := _patrol(area.position.x + 110, area.end.x - 40, 2.0, t)
	_person(ci, Vector2(walk[0], area.end.y - 30), Art.assistant_look(), "carry_right" if walk[1] else "walk_left", t)


func _demo_evening(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_texture_rect_region(Art.need("street/sky"), area, Rect2(Vector2.ZERO, area.size))
	var ground := area.end.y - 22
	ci.draw_rect(Rect2(Vector2(area.position.x, ground), Vector2(area.size.x, 22)), Color("2a2238"))
	var x := area.position.x + 66
	for place in ["bar", "barber", "cars"]:
		Art.blit(ci, "street/" + place, Vector2(x, ground), int(t * 2.0) % 2)
		x += 112
	var walk := _patrol(area.position.x + 20, area.end.x - 20, 3.0, t)
	_person(ci, Vector2(walk[0], area.end.y - 4), _hero, "walk_right" if walk[1] else "walk_left", t)


## The clerk walks his slow way, then Shift is held: the Shark in shades strides across a
## brighter floor in a neon frame while the bar of suspicion creeps up.
func _demo_shark(ci: CanvasItem, area: Rect2, t: float) -> void:
	var loop := fmod(t, 7.0)
	if loop >= 5.0:   # hungry: Shift is pressed, nothing comes of it
		_floor(ci, area, 0)
		_person(ci, Vector2(area.position.x + area.size.x / 2.0, area.end.y - 22), _hero, "idle_down", t, 3.0)
		UITheme.key_cap(ci, area.position + Vector2(36, 10), "Shift")
		_icon(ci, "shark", area.position + Vector2(10, 8), 2.0, 0, Color(UITheme.DIM, 0.8))
		_icon(ci, "cross", area.position + Vector2(14, 12), 1.0, 0, UITheme.BAD)
		_icon(ci, "fork", area.position + Vector2(area.size.x / 2.0 - 9, 30), 2.0, 0, UITheme.WARN)
		return
	var shark := loop >= 2.5
	_floor(ci, area, 4 if shark else 0)
	var part := clampf((loop - 2.5) / 2.5, 0.0, 1.0) if shark else 0.0
	var x := lerpf(area.position.x + 40, area.end.x - 40, part) if shark \
		else lerpf(area.position.x + 40, area.position.x + 130, loop / 2.5)
	_person(ci, Vector2(x, area.end.y - 22), _shark if shark else _hero, "walk_right", t, 9.0 if shark else 5.0)
	var keys := area.position + Vector2(12, 10)
	var width := UITheme.key_cap(ci, keys, "Shift")
	if shark:
		ci.draw_rect(Rect2(keys - Vector2(2, 2), Vector2(width + 4, 17)), NEON, false, 2.0)
		for i in 3:   # the neon frame of the floor, in whole pixels
			ci.draw_rect(area.grow(-1.0 - i * 2.0), Color(NEON, 0.55 - i * 0.15), false, 2.0)
	var bar := Rect2(area.position + Vector2(area.size.x - 128, 14), Vector2(100, 8))
	_icon(ci, "eye", bar.position + Vector2(-22, -5), 2.0, 0, UITheme.BAD)
	UITheme.bar(ci, bar, 0.2 + part * 0.5, UITheme.BAD)


func _demo_haircut(ci: CanvasItem, area: Rect2, t: float) -> void:
	var run: Dictionary = GameState.run
	GameState.run = {"look": {"hair": 0, "glasses": 0, "care": 0}, "haircut_day": 0, "day": 0}
	var shaggy: Dictionary = Art.hero_look({"messy": 2})
	var neat: Dictionary = Art.hero_look({"messy": 0})
	GameState.run = run
	ci.draw_texture_rect_region(Art.need("shops/mirror_back"), area, Rect2(Vector2.ZERO, area.size))
	var cut := fmod(t, 4.0) > 2.0     # the days go by, then the barber
	_person(ci, area.position + Vector2(90, area.size.y - 24), shaggy, "idle_down", t, 3.0)
	_person(ci, area.position + Vector2(area.size.x - 90, area.size.y - 24), neat, "idle_down", t, 3.0)
	_big(ci, "markers/arrow", area.position + Vector2(area.size.x / 2.0 - 14, area.size.y / 2.0 - 8), 1.0, 0,
		Color.WHITE if cut else Color(1, 1, 1, 0.4))
	Icons.draw(ci, "clock", area.position + Vector2(84, 14), UITheme.WARN)
	_text_at(ci, "%d+" % Balance.HAIRCUT_EVERY, area.position + Vector2(96, 23))


func _demo_suspicion(ci: CanvasItem, area: Rect2, t: float) -> void:
	var loop := fmod(t, 6.0)
	var part := clampf(loop / 3.0, 0.0, 1.0) * 0.85
	var bar := Rect2(area.position + Vector2(40, 40), Vector2(area.size.x - 80, 10))
	_icon(ci, "eye", bar.position + Vector2(-30, -6), 2.0, 0, UITheme.BAD)
	UITheme.bar(ci, bar, part, UITheme.BAD)
	if loop > 3.3:   # a letter from the boss, then the wheel
		_icon(ci, "mail", area.position + Vector2(area.size.x / 2.0 - 60, 76), 4.0, 0, UITheme.PAPER)
	if loop > 4.3:
		ci.draw_set_transform(area.position + Vector2(area.size.x / 2.0 + 50, 104), (loop - 4.3) * 6.0, Vector2(0.45, 0.45))
		var rim: RefCounted = Art.sprite("screens/wheel_rim")
		if rim:
			ci.draw_texture(rim.frame_texture(), -rim.frame_texture().get_size() / 2.0)
		ci.draw_set_transform(Vector2.ZERO)


func _demo_alley(ci: CanvasItem, area: Rect2, t: float) -> void:
	ShopArt.alley(ci, Rect2(area.position + Vector2(area.size.x / 2.0 - 106, -26), Vector2(212, 176)), {}, t)


func _demo_save(ci: CanvasItem, area: Rect2, t: float) -> void:
	# the morning screen, scaled down to the picture
	var whole := Rect2(area.position + Vector2(0, area.size.y - 169), Vector2(300, 169))
	ci.draw_texture_rect(Art.need("screens/morning_sky"), whole, false)
	ci.draw_texture_rect(Art.need("screens/morning_city"), whole, false)
	ci.draw_texture_rect(Art.need("screens/morning_tower"), Rect2(whole.position + Vector2(232, 75), Vector2(68, 74)), false)
	var rise := clampf(fmod(t, 4.0) / 2.0, 0.0, 1.0)
	_icon(ci, "sunrise", area.position + Vector2(area.size.x / 2.0 - 18, 64 - rise * 30), 4.0, 0, UITheme.GOLD)
	if fmod(t, 4.0) > 2.2:
		UITheme.plate(ci, Rect2(area.end - Vector2(32, 30), Vector2(24, 22)), UITheme.GOOD)
		Icons.draw(ci, "check", area.end - Vector2(24, 23), UITheme.GOOD)
