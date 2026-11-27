extends "res://scripts/shop_window.gd"
## The watch shop and the atelier: what the position asks for, the model in the shop window
## and on the hero, its name, price and reputation bonus, and all models in a row to flip
## through with left and right (or the mouse).

const Wardrobe := preload("res://scripts/wardrobe.gd")
const WatchFace := preload("res://scripts/watch_face.gd")
const Confirm := preload("res://scripts/cabinet_confirm.gd")
const ShopArt := preload("res://scripts/shop_art.gd")
const BOX := Rect2(8, 7, 624, 346)     # the whole window
const SHOWCASE := Rect2(16, 70, 208, 168)
const FITTING := Rect2(234, 70, 168, 168)
const INFO := Rect2(412, 70, 212, 168)
const SHOWN_TIME := 610                # 10:10, as in every advertisement
const MANNEQUIN := Color("d8c4a0")

var street: Node
var place := ""
var kind := ""
var models: Array = []
var picked := 0
var thumbs: Array = []    # Rect2 of every model in the row
var _info: Array = []     # labels of the right panel: name, level, price, bonus, state, fit
var _picture: Node2D


static func show_shop(owner_street: Node, shop: String, what: String, neon: Color) -> Control:
	var window: Control = load("res://scripts/shop_wardrobe.gd").new()
	attach(owner_street, window)
	window.street = owner_street
	window.place = shop
	window.kind = what
	window.accent = neon
	window._open_shop()
	return window


## The model shown first: one that helps with the promotion, otherwise the next better one.
func _first_choice() -> int:
	var needed := Wardrobe.required(kind) if Wardrobe.missing().has(kind) else 0
	var worn := Wardrobe.tier(kind)
	for affordable in [true, false]:
		for i in models.size():
			var id: String = models[i]["id"]
			var tier: int = models[i]["tier"]
			if tier > worn and tier >= needed and not Wardrobe.owns(kind, id) \
					and (not affordable or GameState.can_pay(Wardrobe.price_of(kind, id))):
				return i
	for i in models.size():
		if models[i]["id"] == Wardrobe.equipped(kind):
			return i
	return 0


func _open_shop() -> void:
	models = Wardrobe.models(kind)
	picked = _first_choice()
	_chrome(BOX.position, BOX.size, Texts.t("street.%s_title" % place))
	_layout_row()
	_picture = DrawNode.make(self, _draw_picture)
	var need := _need_lines()
	var missing := Wardrobe.missing().has(kind)
	var edge := UITheme.BAD if missing else UITheme.GOOD
	DrawNode.make(self, func(ci: CanvasItem):
		UITheme.plate(ci, Rect2(16, 33, 608, 32), edge)
		Icons.draw(ci, "lock" if missing else "check", Vector2(23, 44), edge))
	UI.label(self, need[0], Vector2(38, 36), Vector2(0, 0), 11, UITheme.TEXT)
	UI.label(self, need[1], Vector2(38, 49), Vector2(0, 0), 11, edge.lightened(0.25))
	UI.label(self, Texts.t("shops.window"), SHOWCASE.position + Vector2(0, 5), Vector2(SHOWCASE.size.x, 12), 11,
		accent.lightened(0.45), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, Texts.t("shops.on_you"), FITTING.position + Vector2(0, 5), Vector2(FITTING.size.x, 12), 11,
		accent.lightened(0.45), HORIZONTAL_ALIGNMENT_CENTER)
	var tops := [8, 42, 60, 78, 104, 134]
	for i in tops.size():
		var height := 32.0 if i == 0 else 28.0 if i >= 3 else 13.0
		_info.append(UI.label(self, "", INFO.position + Vector2(8, tops[i]), Vector2(INFO.size.x - 14, height), 11))
	UI.keys(self, Vector2(BOX.position.x, 338), BOX.size.x, [["← →", Texts.t("shops.flip")],
		[Texts.t("keys.updown"), Texts.t("keys.select")], [Texts.t("keys.action"), Texts.t("keys.choose")],
		[Texts.t("keys.esc"), Texts.t("keys.back")]])
	_show_model()
	_appear()


## Two lines: what the position asks for, and which models satisfy it.
func _need_lines() -> Array:
	var position_name := GameState.position_name()
	if GameState.is_top():
		return [Texts.t("shops.top", {"position": position_name}), Texts.t("shops.top_bonus")]
	var tier := Wardrobe.required(kind)
	if tier <= 0:
		return [Texts.t("shops.need_none_" + kind, {"position": position_name}), Texts.t("shops.better")]
	var first := Texts.t("shops.need_" + kind, {"position": position_name, "n": tier})
	if not Wardrobe.missing().has(kind):
		return [first, Texts.t("shops.satisfied_" + kind, {"item": Wardrobe.title(kind, Wardrobe.equipped(kind))})]
	var names: Array = []
	for model in models:
		if int(model["tier"]) == tier:
			names.append(Texts.t("shops.quoted", {"item": Wardrobe.title(kind, model["id"])}))
	return [first, Texts.t("shops.fit_list", {"list": ", ".join(names), "n": Wardrobe.prices(kind)[tier]})]


func _layout_row() -> void:
	thumbs = []
	if kind == "suit":
		var left := 320.0 - models.size() * 50.0 / 2.0
		for i in models.size():
			thumbs.append(Rect2(left + i * 50.0, 243, 46, 52))
	else:
		var first := ceili(models.size() / 2.0)
		for i in models.size():
			var row := 0 if i < first else 1
			var count := first if row == 0 else models.size() - first
			var left := 320.0 - count * 104.0 / 2.0
			thumbs.append(Rect2(left + (i - row * first) * 104.0 + 2, 242 + row * 27, 100, 25))


func _show_model() -> void:
	var id: String = models[picked]["id"]
	var tier: int = models[picked]["tier"]
	var worn := Wardrobe.equipped(kind) == id
	var owned := Wardrobe.owns(kind, id)
	var price := Wardrobe.price_of(kind, id)
	var full: int = Wardrobe.prices(kind)[tier]
	var rate: float = Balance.SUIT_REP_BONUS if kind == "suit" else Balance.WATCH_REP_BONUS
	var bonus := roundi(maxi(0, tier - Wardrobe.required(kind)) * rate * 100.0)
	var needed := 0 if GameState.is_top() else Wardrobe.required(kind)
	_say(0, Wardrobe.title(kind, id), UITheme.accent())
	_say(1, Texts.t("shops.tier", {"n": tier, "max": Wardrobe.prices(kind).size() - 1}), UITheme.DIM)
	_say(2, Texts.t("shops.owned") if owned else Texts.t("shops.price", {"n": full}),
		UITheme.GOOD if owned or GameState.can_pay(price) else UITheme.BAD)
	_say(3, Texts.t("shops.bonus", {"n": bonus}) if bonus > 0 else Texts.t("shops.bonus_none"),
		UITheme.GOLD if bonus > 0 else UITheme.DIM)
	var state := ""
	if worn:
		state = Texts.t("shops.worn")
	elif not GameState.can_pay(price):
		state = Texts.t("shops.short", {"n": price - int(GameState.run["money"])})
	_say(4, state, UITheme.TEXT if worn else UITheme.BAD)
	var fit := ""
	if needed > 0:
		fit = Texts.t("shops.fits" if tier >= needed else "shops.too_low")
	_say(5, fit, UITheme.GOOD if tier >= needed else UITheme.WARN)
	var action := Texts.t("shops.buy", {"n": price})
	if worn:
		action = Texts.t("shops.worn_option")
	elif owned:
		action = Texts.t("shops.wear")
	if menu:
		remove_child(menu)
		menu.queue_free()
	_make_menu([{"text": action, "enabled": not worn and GameState.can_pay(price), "call": _take.bind(id)},
		{"text": Texts.t("common.back")}], Vector2(170, 296), 300, 3, true)
	_picture.queue_redraw()


func _say(line: int, text: String, color: Color) -> void:
	_info[line].text = text
	_info[line].add_theme_color_override("font_color", color)


## Buys (if needed) and puts on; this is the action of the evening at this place. A model the
## hero owns is put on at once, a new one is asked about first.
func _take(id: String) -> void:
	# the window is closing: what comes later must not depend on it
	var on_street := street
	var shop := place
	var what := kind
	var neon := accent
	var shown := picked
	var wear := func():
		if Wardrobe.wear(what, id):
			on_street.mark_visited(shop)
			Sound.play("done")
			on_street.show_toast(Texts.t("shops.done", {"item": Wardrobe.title(what, id)}))
	if Wardrobe.owns(what, id):
		wear.call()
		return
	if not GameState.can_pay(Wardrobe.price_of(what, id)):
		return
	on_street.modal = Confirm.buy(on_street, Texts.t("wardrobe.buy_" + what, {"item": Wardrobe.title(what, id)}),
		Wardrobe.price_of(what, id), wear, func():
			var again: Control = load("res://scripts/shop_wardrobe.gd").show_shop(on_street, shop, what, neon)
			again.flip(shown - int(again.picked))
			on_street.modal = again)


func flip(step: int) -> void:
	picked = wrapi(picked + step, 0, models.size())
	Sound.play("click")
	_show_model()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventKey and event.pressed:
		for way in [["move_left", -1], ["move_right", 1]]:
			if event.is_action(way[0]):
				get_viewport().set_input_as_handled()
				flip(way[1])
				return
	super(event)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in thumbs.size():
			if (thumbs[i] as Rect2).has_point(event.position):
				accept_event()
				flip(i - picked)
				return


func _process(delta: float) -> void:
	time += delta
	_picture.queue_redraw()


# ---------------------------------------------------------------- pictures

func _panel(ci: CanvasItem, area: Rect2, fill: Color) -> void:
	UITheme.chamfer(ci, area.grow(2), UITheme.OUTLINE, 3)
	UITheme.chamfer(ci, area.grow(1), accent.darkened(0.35), 2)
	ci.draw_rect(area, fill)


## The suit on a headless tailor's dummy: everything below the neck of the hero's sprite.
func _dummy(ci: CanvasItem, at: Vector2, id: String, scale_by: int, crop: Rect2) -> void:
	var look := Art.hero_look({"suit": id, "watch": ""})
	look["skin"] = MANNEQUIN
	look["car"] = 0
	look["mannequin"] = true
	var picture := Art.frames(look).get_frame_texture("idle_down", 0)
	ci.draw_texture_rect_region(picture, Rect2(at, crop.size * scale_by), crop)


func _draw_picture(ci: CanvasItem) -> void:
	var id: String = models[picked]["id"]
	_draw_showcase(ci, id)
	_draw_fitting(ci, id)
	_panel(ci, INFO, UITheme.colors()["bg2"])
	for i in thumbs.size():
		_draw_thumb(ci, thumbs[i], i)


func _draw_showcase(ci: CanvasItem, id: String) -> void:
	_panel(ci, SHOWCASE, Color("190f2c"))
	var middle := SHOWCASE.position.x + SHOWCASE.size.x / 2.0
	if not Art.blit(ci, "shops/showcase_" + kind, SHOWCASE.position):
		_paint_showcase(ci)
	if kind == "suit":
		_dummy(ci, Vector2(middle - 96, SHOWCASE.position.y + 50), id, 6, Rect2(0, 17, 32, 15))
	else:
		var at := Vector2(middle - WatchFace.SIZE.x, SHOWCASE.position.y + 78)
		ci.draw_set_transform(at, 0.0, Vector2(2, 2))
		WatchFace.draw(ci, Rect2(Vector2.ZERO, WatchFace.SIZE), id, SHOWN_TIME, 0.85)
		ci.draw_set_transform(Vector2.ZERO)
	if not Art.blit(ci, "shops/showcase_glass", SHOWCASE.position):
		for i in 3:  # glints on the glass
			ci.draw_line(Vector2(SHOWCASE.position.x + 12 + i * 9, SHOWCASE.position.y + 64 - i * 6),
				Vector2(SHOWCASE.position.x + 34 + i * 9, SHOWCASE.position.y + 24 - i * 6), Color(1, 1, 1, 0.09), 2.0)
	if fmod(time, 1.6) < 0.5 and Effects.on("particles"):
		ShopArt.glint(ci, SHOWCASE.position + Vector2(40 + int(time / 1.6) * 53 % 130,
			44 + int(time / 1.6) * 31 % 80))


## The spotlight, the shelf and the dummy's neck or the cushion.
func _paint_showcase(ci: CanvasItem) -> void:
	var middle := SHOWCASE.position.x + SHOWCASE.size.x / 2.0
	for i in 4:  # a spotlight from above
		var half := 34.0 + i * 16.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(middle - 14, SHOWCASE.position.y + 18),
			Vector2(middle + 14, SHOWCASE.position.y + 18), Vector2(middle + half, SHOWCASE.end.y - 22),
			Vector2(middle - half, SHOWCASE.end.y - 22)]), Color(1.0, 0.93, 0.75, 0.05))
	ci.draw_rect(Rect2(SHOWCASE.position.x, SHOWCASE.end.y - 24, SHOWCASE.size.x, 24), Color("5a2440"))
	ci.draw_rect(Rect2(SHOWCASE.position.x, SHOWCASE.end.y - 24, SHOWCASE.size.x, 2), accent.darkened(0.1))
	if kind == "suit":
		var top := SHOWCASE.position.y + 50
		ci.draw_rect(Rect2(middle - 6, top - 22, 12, 6), Color("8a5a30"))   # knob and neck of the dummy
		ci.draw_rect(Rect2(middle - 12, top - 16, 24, 20), MANNEQUIN.darkened(0.12))
	else:
		var cushion := Rect2(middle - 100, SHOWCASE.position.y + 64, 200, 72)
		UITheme.chamfer(ci, cushion, Color("0c0716"), 6)
		UITheme.chamfer(ci, cushion.grow(-2), Color("3a1c5a"), 5)


## The hero wearing the model: he turns round to show a suit, and holds still for a watch,
## with the wrist magnified beside him.
func _draw_fitting(ci: CanvasItem, id: String) -> void:
	_panel(ci, FITTING, Color("2a2244"))
	if not Art.blit(ci, "shops/fitting", FITTING.position):
		for i in 7:  # a mirror wall
			ci.draw_rect(Rect2(FITTING.position.x + 6 + i * 24, FITTING.position.y + 20, 12, 122), Color("352c56"))
		ci.draw_rect(Rect2(FITTING.position.x, FITTING.end.y - 26, FITTING.size.x, 26), Color("6a4a52"))
	var look := Art.hero_look({kind: id})
	var turns := ["idle_down", "walk_left", "walk_down", "walk_right"]
	var anim: String = turns[int(time / 1.7) % turns.size()] if kind == "suit" else "idle_down"
	var all := Art.frames(look)
	var frame := all.get_frame_texture(anim, int(time * (7.0 if anim.begins_with("walk") else 2.5))
		% all.get_frame_count(anim))
	var scale_by := 5 if kind == "suit" else 4
	var x := FITTING.position.x + (4.0 if kind == "suit" else -8.0)
	var feet := FITTING.end.y - 6.0
	var at := Vector2(x, feet - 31 * scale_by)
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(at + Vector2(5, 27) * scale_by, Vector2(22, 8) * scale_by), false)
	ci.draw_texture_rect(frame, Rect2(at, Vector2(32, 32) * scale_by), false)
	if kind == "watch":
		var lens := Rect2(FITTING.end - Vector2(70, 96), Vector2(64, 64))
		if not Art.blit(ci, "shops/lens", lens.position):
			var wrist := at + Vector2(22.5, 21.5) * scale_by
			ci.draw_line(wrist + Vector2(6, 0), lens.position + Vector2(0, 40), accent, 1.0)
			UITheme.chamfer(ci, lens.grow(3), UITheme.OUTLINE, 8)
			UITheme.chamfer(ci, lens.grow(2), accent, 7)
			ci.draw_rect(lens, Color("4a3e6c"))
		ci.draw_texture_rect_region(frame, lens, Rect2(18, 17, 8, 8))


func _draw_thumb(ci: CanvasItem, area: Rect2, i: int) -> void:
	var id: String = models[i]["id"]
	var chosen := i == picked
	UITheme.chamfer(ci, area.grow(1) if chosen else area, UITheme.OUTLINE, 2)
	UITheme.chamfer(ci, area if chosen else area.grow(-1), accent if chosen else accent.darkened(0.6), 1)
	ci.draw_rect(area.grow(-2), Color("3a2c5c") if chosen else Color("1c1430"))
	if kind == "suit":
		_dummy(ci, area.position + Vector2(5, 10), id, 2, Rect2(7, 17, 18, 15))
		if not Art.blit(ci, "shops/dummy_knob", area.position + Vector2(19, 4)):
			ci.draw_rect(Rect2(area.position + Vector2(19, 4), Vector2(8, 6)), MANNEQUIN.darkened(0.15))
	else:
		WatchFace.draw(ci, Rect2(area.position + Vector2(2, 1.5), WatchFace.SIZE), id, SHOWN_TIME, 0.85)
	# marks: what is worn, what is owned, what satisfies the position
	if Wardrobe.equipped(kind) == id:
		ci.draw_rect(Rect2(area.position + Vector2(2, area.size.y - 4), Vector2(area.size.x - 4, 2)), UITheme.GOLD)
	elif Wardrobe.owns(kind, id):
		ci.draw_rect(Rect2(area.position + Vector2(2, area.size.y - 4), Vector2(area.size.x - 4, 2)),
			UITheme.GOLD.darkened(0.5))
	if not GameState.is_top() and Wardrobe.required(kind) > 0 and int(models[i]["tier"]) >= Wardrobe.required(kind):
		ci.draw_rect(Rect2(area.position, Vector2(11, 11)), UITheme.OUTLINE)
		Icons.draw(ci, "check", area.position + Vector2(1, 1), UITheme.GOOD, 1, false)
