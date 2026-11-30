extends Control
## The catalogue of cars and haircuts: every model with its picture, name, price and what
## opens it, whether or not the hero can afford it. It opens from the main menu (browsing only,
## base prices), the pause menus and the car dealer and the barber. It buys only when opened
## by the place that sells the tab's things ("seller"); a model the hero cannot afford stays on
## view, only its purchase is shut and the missing sum is shown.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const ShopArt := preload("res://scripts/shop_art.gd")
const ShopWindow := preload("res://scripts/shop_window.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const WIDTH := 604.0
const HEIGHT := 300.0
const HEADER := 26.0
const FOOTER := 22.0
const LIST_WIDTH := 180.0
const ART := Vector2(212, 176)    # the size of the shop pictures (shops/showroom_back, mirror_back)
const SIDE := 166.0                # the column right of the picture
const TABS := ["cars", "hair"]
const PLACE := {"cars": "cars", "hair": "barber"}       # where the things of a tab are sold
const ACCENT := {"cars": Color("ff7a2f"), "hair": Color("5dffb0")}

var tab := "cars"
var seller := ""          # the place that opened the catalogue; "" means browsing only
var browsing := false     # opened from the main menu: no run, base prices
var back := Callable()    # called when the catalogue closes without a purchase
var buy := Callable()     # buy.call(entry): the seller takes over after the catalogue closes
var menu: VBoxContainer
var entries: Array = []
var time := 0.0
var _origin := Vector2.ZERO
var _parts: Array = []    # nodes of the current tab, built anew on a switch
var _tabs: Array = []     # [label, tab id]
var _art_node: Node2D
var _name: Label
var _info: Label
var _status: Label
var _money: Label
var _button: Label


## owner: the node that shows the catalogue; if it has a "modal" variable (office, street)
## the catalogue is stored there so that the game waits.
static func open(owner: Node, first_tab: String = "cars", on_back: Callable = Callable(),
		from_place: String = "", on_buy: Callable = Callable(), browse: bool = false) -> Control:
	var window: Control = load("res://scripts/catalog.gd").new()
	window.tab = first_tab if first_tab in TABS else TABS[0]
	window.seller = from_place
	window.back = on_back
	window.buy = on_buy
	window.browsing = browse
	ShopWindow.attach(owner, window)
	window._build()
	if "modal" in owner:
		owner.modal = window
	return window


# ---------------------------------------------------------------- what is in it

## Every model of a tab: {"tab", "tier", "model", "name", "base"}.
static func list(of_tab: String) -> Array:
	var result: Array = []
	if of_tab == "cars":
		for tier in range(1, Balance.CAR_PRICES.size()):
			var models: Array = GameState.TOP_CARS if tier == Balance.CAR_PRICES.size() - 1 else [""]
			for model: String in models:
				var name := str(Texts.raw("street.car_items")[tier]) if model == "" else Texts.t("street.car_" + model)
				result.append({"tab": of_tab, "tier": tier, "model": model, "name": name,
					"base": int(Balance.CAR_PRICES[tier])})
	else:
		var names: Array = Texts.raw("street.look_items.hair")
		for tier in (Balance.LOOK_PRICES["hair"] as Array).size():
			result.append({"tab": of_tab, "tier": tier, "model": "", "name": str(names[tier]),
				"base": int(Balance.LOOK_PRICES["hair"][tier])})
	return result


func _run() -> Dictionary:
	return {} if browsing else GameState.run


func price(entry: Dictionary) -> int:
	return int(entry["base"]) if browsing else Difficulty.price(int(entry["base"]))


## The tier the hero has of this tab now.
func _have(of_tab: String) -> int:
	var run := _run()
	if run.is_empty():
		return 0
	return int(run.get("car", 0)) if of_tab == "cars" else int(run.get("look", {}).get("hair", 0))


func owned(entry: Dictionary) -> bool:
	if _run().is_empty():
		return entry["tab"] == "hair" and entry["tier"] == 0
	var have := _have(entry["tab"])
	if entry["model"] == "" or have < int(entry["tier"]):
		return have >= int(entry["tier"])
	var mine := str(_run().get("car_model", ""))
	return entry["model"] == (mine if mine != "" else GameState.TOP_CARS[0])


## Why a model cannot be bought now ("" if it can be), and whether the reason is the money.
func blocker(entry: Dictionary) -> String:
	var run := _run()
	if owned(entry):
		return Texts.t("catalog.owned")
	if run.is_empty():
		return Texts.t("catalog.no_run")
	var tier := int(entry["tier"])
	var have := _have(entry["tab"])
	if have >= tier:
		return Texts.t("catalog.other_top")
	var opens := int(Balance.UNLOCK_LEVEL[PLACE[entry["tab"]]])
	if GameState.level() < opens:
		return Texts.t("catalog.opens_at", {"s": GameState.position_name(opens)})
	if have < tier - 1:
		return Texts.t("catalog.first", {"item": _name_of(entry["tab"], tier - 1)})
	if seller != PLACE[entry["tab"]]:
		return Texts.t("catalog.buy_at", {"place": Texts.t("catalog.places." + PLACE[entry["tab"]])})
	return ""


func can_buy(entry: Dictionary) -> bool:
	return blocker(entry).is_empty() and buy.is_valid() and GameState.can_pay(price(entry))


## The rules that open a model, in a few lines.
func conditions(entry: Dictionary) -> String:
	var place: String = PLACE[entry["tab"]]
	var lines: Array = []
	var tier := int(entry["tier"])
	if entry["tab"] == "hair" and tier == 0:
		lines.append(Texts.t("catalog.starter"))
	else:
		lines.append(Texts.t("catalog.sold_at", {"place": Texts.t("catalog.places." + place),
			"s": GameState.position_name(int(Balance.UNLOCK_LEVEL[place]))}))
		lines.append(Texts.t("catalog.after", {"item": _name_of(entry["tab"], tier - 1)}) if tier > 1 \
			or entry["tab"] == "hair" else Texts.t("catalog.first_one"))
	if entry["model"] != "":
		lines.append(Texts.t("catalog.one_of_two"))
	return "\n".join(lines)


func _name_of(of_tab: String, tier: int) -> String:
	if of_tab == "cars":
		return str(Texts.raw("street.car_items")[tier])
	return str(Texts.raw("street.look_items.hair")[tier])


# ---------------------------------------------------------------- the window

func _build() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	_origin = Vector2(floorf((640 - WIDTH) / 2.0), floorf((360 - HEIGHT) / 2.0))
	UI.rect(self, Vector2(-24, -24), size + Vector2(48, 48), Color(0.01, 0.0, 0.04, 0.72))
	DrawNode.make(self, _draw_chrome)
	UI.label(self, Texts.t("catalog.title"), _origin + Vector2(12, 7), Vector2.ZERO, 11, Color.WHITE)
	if not browsing:
		var cash := Texts.t("common.money", {"n": GameState.run.get("money", 0)})
		UI.label(self, cash, _origin + Vector2(WIDTH - Art.text_width(cash) - 12, 7), Vector2.ZERO, 11, UITheme.GOOD)
	var x := 12.0 + Art.text_width(Texts.t("catalog.title")) + 20.0
	for id: String in TABS:
		var label := UI.label(self, Texts.t("catalog.tabs." + id), _origin + Vector2(x, 7), Vector2.ZERO, 11)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_switch(id))
		_tabs.append([label, id])
		x += Art.text_width(Texts.t("catalog.tabs." + id)) + 22.0
	UI.keys(self, _origin + Vector2(0, HEIGHT - FOOTER + 6.0), WIDTH, [
		[Texts.t("keys.updown"), Texts.t("keys.select")], [Texts.t("keys.leftright"), Texts.t("catalog.keys_tab_text")],
		[Texts.t("keys.action"), Texts.t("catalog.keys_buy")], [Texts.t("keys.esc"), Texts.t("keys.back")]])
	_fill()
	if Effects.on("transitions"):
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.14)


## The parts of the current tab: the list, the picture, the text and the button.
func _fill() -> void:
	for part: Node in _parts:
		part.queue_free()
	_parts.clear()
	entries = list(tab)
	for pair: Array in _tabs:
		pair[0].add_theme_color_override("font_color", ACCENT[tab].lightened(0.3) if pair[1] == tab else UITheme.DIM)
	var options: Array = []
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var mark := Texts.t("catalog.yours_mark") if owned(entry) else ""
		options.append({"text": "%s%s" % [entry["name"], mark], "call": _try_buy.bind(i)})
	menu = ChoiceMenu.new()
	add_child(menu)
	menu.position = _origin + Vector2(8, HEADER + 8)
	menu.size = Vector2(LIST_WIDTH, 0)
	menu.setup(options, 11, 6, 2)
	menu.index = _first_wanted()
	menu._refresh()
	_parts.append(menu)
	var area := Rect2(_origin + Vector2(LIST_WIDTH + 26, HEADER + 7), ART)
	_art_node = DrawNode.make(self, func(ci: CanvasItem): _draw_art(ci, area))
	_parts.append(_art_node)
	var side := area.end.x + 12
	_name = UI.label(self, "", Vector2(side, area.position.y), Vector2(SIDE, 44), 13, Color.WHITE)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status = UI.label(self, "", Vector2(side, area.position.y + 64), Vector2(SIDE, 52), 11)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_money = UI.label(self, "", Vector2(side, area.position.y + 118), Vector2(SIDE, 28), 11, UITheme.DIM)
	_money.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info = UI.label(self, "", Vector2(area.position.x, area.end.y + 8), Vector2(ART.x + 12 + SIDE, 64), 11, UITheme.DIM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button = UI.label(self, "", Vector2(side, area.end.y - 20), Vector2(SIDE, 20), 11,
		Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_try_buy(menu.index))
	_parts.append_array([_name, _info, _status, _money, _button])
	_update_text()


## The first model the hero does not have yet, or the last one.
func _first_wanted() -> int:
	for i in entries.size():
		if not owned(entries[i]):
			return i
	return entries.size() - 1


func _update_text() -> void:
	if not is_instance_valid(menu) or entries.is_empty():
		return
	var entry: Dictionary = entries[clampi(menu.index, 0, entries.size() - 1)]
	var cost := price(entry)
	_name.text = "%s\n%s" % [entry["name"], Texts.t("catalog.free") if cost <= 0 else Texts.t("common.money", {"n": cost})]
	_info.text = conditions(entry)
	var why := blocker(entry)
	_status.text = why
	_status.add_theme_color_override("font_color", UITheme.GOOD if owned(entry) else UITheme.WARN)
	if browsing:
		_money.text = Texts.t("catalog.base_prices")
	else:
		var money := int(GameState.run.get("money", 0))
		var short := cost > money and not owned(entry)
		_money.text = Texts.t("catalog.short", {"n": cost - money}) if short else Texts.t("catalog.money_ok", {"n": money})
		_money.add_theme_color_override("font_color", UITheme.BAD if short else UITheme.DIM)
	_button.text = Texts.t("catalog.buy", {"n": cost}) if not owned(entry) else Texts.t("catalog.owned")
	_button.add_theme_color_override("font_color", Color.WHITE if can_buy(entry) else Color("6d6a82"))


func _try_buy(i: int) -> void:
	if i < 0 or i >= entries.size():
		return
	var entry: Dictionary = entries[i]
	if not can_buy(entry):
		Sound.play("fail")
		menu._nudge = 1.0
		return
	_close(func(): buy.call(entry))


func _switch(id: String) -> void:
	if id == tab:
		return
	tab = id
	Sound.play("click")
	_fill()


func _close(then: Callable) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	if then.is_valid():
		then.call()


func _process(delta: float) -> void:
	time += delta
	if is_instance_valid(_art_node):
		_art_node.queue_redraw()
	_update_text()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or not is_visible_in_tree():
		return
	if event.is_action("pause"):
		get_viewport().set_input_as_handled()
		Sound.play("click")
		_close(back)
	elif event.is_action("move_left") or event.is_action("move_right"):
		get_viewport().set_input_as_handled()
		var step := -1 if event.is_action("move_left") else 1
		_switch(TABS[wrapi(TABS.find(tab) + step, 0, TABS.size())])


# ---------------------------------------------------------------- drawing

func _draw_chrome(ci: CanvasItem) -> void:
	var accent: Color = ACCENT[tab]
	var area := Vector2(WIDTH, HEIGHT)
	UITheme.window(ci, Rect2(_origin - Vector2(3, 3), area + Vector2(6, 6)), accent)
	ci.draw_rect(Rect2(_origin + Vector2(2, 3), Vector2(area.x - 4, 19)), accent.darkened(0.72))
	ci.draw_rect(Rect2(_origin + Vector2(2, 22), Vector2(area.x - 4, 1)), accent)
	if not browsing:
		var cash := Texts.t("common.money", {"n": GameState.run.get("money", 0)})
		var cash_width := Art.text_width(cash)
		UITheme.plate(ci, Rect2(_origin + Vector2(area.x - cash_width - 28, 5), Vector2(cash_width + 22, 15)))
		Icons.draw(ci, "coin", _origin + Vector2(area.x - cash_width - 24, 8), UITheme.GOLD)
	# the line under the selected tab
	for pair: Array in _tabs:
		if pair[1] == tab:
			var label: Label = pair[0]
			ci.draw_rect(Rect2(label.position + Vector2(-2, 13), Vector2(Art.text_width(label.text) + 4, 2)),
				accent.lightened(0.2))
	ci.draw_rect(Rect2(_origin + Vector2(LIST_WIDTH + 14, HEADER + 4), Vector2(1, HEIGHT - HEADER - FOOTER - 8)),
		Color(accent, 0.35))
	ci.draw_rect(Rect2(_origin + Vector2(8, area.y - FOOTER + 2), Vector2(area.x - 16, 1)), Color(accent, 0.35))
	if is_instance_valid(_button):
		var entry: Dictionary = entries[clampi(menu.index, 0, entries.size() - 1)] if not entries.is_empty() else {}
		var lit := not entry.is_empty() and can_buy(entry)
		UITheme.plate(ci, Rect2(_button.position, _button.size), accent if lit else Color(UITheme.DIM, 0.5))


func _draw_art(ci: CanvasItem, area: Rect2) -> void:
	var accent: Color = ACCENT[tab]
	UITheme.chamfer(ci, area.grow(2), UITheme.OUTLINE, 3)
	UITheme.chamfer(ci, area.grow(1), accent.darkened(0.25), 2)
	if entries.is_empty() or not is_instance_valid(menu):
		return
	var entry: Dictionary = entries[clampi(menu.index, 0, entries.size() - 1)]
	if tab == "cars":
		ShopArt.showroom(ci, area, int(entry["tier"]), str(entry["model"]), time)
	else:
		var look := {"hair": int(entry["tier"]), "glasses": 0, "care": 0}
		if not browsing:
			var mine: Dictionary = GameState.run.get("look", {})
			look["glasses"] = int(mine.get("glasses", 0))
			look["care"] = int(mine.get("care", 0))
		var hero: Dictionary
		if browsing:   # the hero as a new run starts him, whatever run is in memory
			var run: Dictionary = GameState.run
			GameState.run = {}
			hero = Art.hero_look({"look": look, "messy": 0})
			GameState.run = run
		else:
			hero = Art.hero_look({"look": look, "messy": 0})
		ShopArt.mirror(ci, area, hero, time)
