extends Control
## Taking the job: the hero's name goes into an employee form, and the pass beside it shows
## the name while it is typed.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Icons := preload("res://scripts/icons.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const Backdrop := preload("res://scripts/title_backdrop.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const MAX_LENGTH := 14     # longer names run into the name plate of the office screen
const FORM := Rect2(52, 44, 340, 224)
const BADGE := Rect2(430, 76, 164, 188)

var edit: LineEdit
var time := 0.0
var _badge_name: Label
var _badge: Node2D


func _ready() -> void:
	var backdrop := Backdrop.new()
	backdrop.dim = 0.6
	add_child(backdrop)
	var head := UI.label(self, Texts.t("name.title"), Vector2(0, 8), Vector2(640, 24), 20, Color("ff9ad2"),
		HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(head)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	DrawNode.make(page, _draw_form)
	var left := FORM.position.x + 22.0
	var inner := FORM.size.x - 44.0
	UI.label(page, Texts.t("name.form"), Vector2(left, FORM.position.y + 12), Vector2(inner, 12), 11,
		Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(page, Texts.t("name.company"), Vector2(left, FORM.position.y + 36), Vector2(inner, 12), 11,
		Color("7a6a8c"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(page, Texts.t("name.field") + ":", Vector2(left, 112), Vector2(60, 12), 11, UITheme.INK)
	UI.label(page, Texts.t("name.limit", {"n": MAX_LENGTH}), Vector2(left, 138), Vector2(inner, 12), 11,
		Color("8d7fa0"), HORIZONTAL_ALIGNMENT_RIGHT)
	var rows: Array = [["name.position", Texts.t("positions." + GameState.position_id(0))],
		["name.department", Texts.t("floors." + GameState.position_id(0))]]
	for i in rows.size():
		var y := 172.0 + i * 26.0
		UI.label(page, Texts.t(rows[i][0]) + ":", Vector2(left, y), Vector2(80, 12), 11, UITheme.INK)
		UI.label(page, rows[i][1], Vector2(left + 86, y), Vector2(inner - 86, 12), 11, Color("23518c"))
	edit = LineEdit.new()
	edit.max_length = MAX_LENGTH
	edit.placeholder_text = Texts.t("name.placeholder")
	edit.context_menu_enabled = false
	edit.caret_blink = true
	edit.add_theme_font_size_override("font_size", Art.text_size(16))
	edit.add_theme_font_override("font", Art.font())
	edit.add_theme_color_override("font_color", Color("23518c"))
	edit.add_theme_color_override("font_placeholder_color", Color("23518c", 0.35))
	edit.add_theme_color_override("caret_color", Color("b8243c"))
	edit.add_theme_color_override("selection_color", Color("ffd34d", 0.6))
	var line := StyleBoxFlat.new()
	line.bg_color = Color("fffaE6")
	line.border_color = Color("b8243c")
	line.border_width_bottom = 2
	line.content_margin_left = 8
	line.content_margin_right = 8
	var picture: RefCounted = Art.sprite("screens/name_field")
	var style: StyleBox = line
	if picture:
		var box := StyleBoxTexture.new()
		box.texture = picture.texture
		for side in 4:  # left, top, right, bottom in both lists
			box.set_texture_margin(side, picture.patch[side])
		box.content_margin_left = 8
		box.content_margin_right = 8
		style = box
	edit.add_theme_stylebox_override("normal", style)
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	page.add_child(edit)
	edit.position = Vector2(left + 56, 102)
	edit.size = Vector2(inner - 56, 32)
	edit.text_submitted.connect(_submit)
	edit.text_changed.connect(_typed)
	edit.grab_focus.call_deferred()
	_badge = DrawNode.make(self, _draw_badge)
	_badge_name = UI.label(_badge, "", BADGE.position + Vector2(8, 128), Vector2(BADGE.size.x - 16, 12), 11,
		UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_badge, GameState.position_name(0), BADGE.position + Vector2(8, 142),
		Vector2(BADGE.size.x - 16, 12), 11, Color("23518c"), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_badge, Texts.t("name.number"), BADGE.position + Vector2(8, 168),
		Vector2(BADGE.size.x - 16, 12), 11, Color("7a6a8c"), HORIZONTAL_ALIGNMENT_CENTER)
	_typed("")
	UI.slide_in(page, 0.05, Vector2(-60, 0))
	# the same two choices for the mouse
	UI.window(self, Vector2(168, 281), Vector2(304, 50))
	var menu := ChoiceMenu.new()
	menu.centered = true
	menu.mouse_only = true
	add_child(menu)
	menu.position = Vector2(176, 288)
	menu.size = Vector2(288, 0)
	menu.setup([{"text": Texts.t("name.take"), "call": func(): _submit(edit.text)},
		{"text": Texts.t("common.back"), "call": func(): GameState.go("menu")}], 11, 6)
	UI.keys(self, Vector2(0, 340), 640, [[Texts.t("keys.enter"), Texts.t("name.hint_enter")],
		[Texts.t("keys.esc"), Texts.t("name.hint_back")]])


func _typed(text: String) -> void:
	var typed := text.strip_edges()
	_badge_name.text = typed if not typed.is_empty() else Texts.t("name.placeholder")
	if not text.is_empty():
		Sound.play("type")


func _draw_form(ci: CanvasItem) -> void:
	if Art.blit(ci, "screens/name_form", FORM.position):
		return
	ci.draw_rect(Rect2(FORM.position + Vector2(5, 7), FORM.size), Color(0, 0, 0, 0.45))
	ci.draw_rect(FORM.grow(1), UITheme.OUTLINE)
	ci.draw_rect(FORM, UITheme.PAPER)
	ci.draw_rect(Rect2(FORM.position + Vector2(10, 8), Vector2(FORM.size.x - 20, 20)), Color("2b2450"))
	ci.draw_rect(Rect2(FORM.position + Vector2(10, 29), Vector2(FORM.size.x - 20, 2)), Color("ff3ea5"))
	for y in [185.0, 211.0]:
		ci.draw_rect(Rect2(FORM.position.x + 108, y, FORM.size.x - 130, 1), Color("2b2238", 0.35))
	# holes of the folder and a paper clip
	for y in [100.0, 200.0]:
		ci.draw_circle(Vector2(FORM.position.x + 9, y), 4, Color("1b1136"))
	var clip := FORM.position + Vector2(FORM.size.x - 36, -7)
	ci.draw_rect(Rect2(clip, Vector2(14, 26)), Color("9aa0b8"), false, 2.0)
	ci.draw_rect(Rect2(clip + Vector2(4, 5), Vector2(6, 16)), Color("c9cede"), false, 1.0)
	# a stamp waiting for its owner
	var stamp := FORM.position + Vector2(FORM.size.x - 54, 190)
	ci.draw_arc(stamp, 24, 0.0, TAU, 32, Color("b8243c", 0.5), 2.0)
	Icons.draw(ci, "case", stamp - Vector2(13, 13), Color("b8243c", 0.55), 3, false)


## The pass on its cord, swinging a little.
func _draw_badge(ci: CanvasItem) -> void:
	var photo := Rect2(BADGE.position + Vector2(48, 40), Vector2(68, 80))
	if Art.blit(ci, "screens/name_badge", BADGE.position):
		Art.draw_text(ci, BADGE.position + Vector2(0, 24), Texts.t("name.badge"), BADGE.size.x, Color("ffd34d"))
		_draw_photo(ci, photo)
		return
	var top := BADGE.position + Vector2(BADGE.size.x / 2.0, 0)
	ci.draw_line(Vector2(top.x - 40, -4), top, Color("ff3ea5"), 3.0)
	ci.draw_line(Vector2(top.x + 40, -4), top, Color("ff3ea5"), 3.0)
	ci.draw_rect(Rect2(BADGE.position + Vector2(5, 7), BADGE.size), Color(0, 0, 0, 0.45))
	UITheme.chamfer(ci, BADGE.grow(1), UITheme.OUTLINE, 5)
	UITheme.chamfer(ci, BADGE, Color("f4f1e4"), 5)
	ci.draw_rect(Rect2(BADGE.position + Vector2(0, 10), Vector2(BADGE.size.x, 22)), Color("2b2450"))
	ci.draw_rect(Rect2(top - Vector2(9, 4), Vector2(18, 9)), Color("9aa0b8"))
	ci.draw_rect(Rect2(top - Vector2(5, 1), Vector2(10, 3)), Color("1b1136"))
	Art.draw_text(ci, BADGE.position + Vector2(0, 24), Texts.t("name.badge"), BADGE.size.x, Color("ffd34d"))
	ci.draw_rect(photo.grow(2), UITheme.INK)
	ci.draw_rect(photo, Color("8fd8ee"))
	_draw_photo(ci, photo)
	for i in 24:  # a bar code
		ci.draw_rect(Rect2(BADGE.position.x + 40 + i * 3.5, BADGE.position.y + 157, 1 + i % 3 / 2, 9), UITheme.INK)


## The photograph: head and shoulders.
func _draw_photo(ci: CanvasItem, photo: Rect2) -> void:
	var frames := Art.frames(Art.hero_look({"suit": "suit_start", "watch": "",
		"look": {"hair": 0, "glasses": 0, "care": 0}}))
	var texture := frames.get_frame_texture("idle_down", 0)
	ci.draw_texture_rect_region(texture.atlas if texture is AtlasTexture else texture, photo.grow(-2),
		Rect2((texture.region.position if texture is AtlasTexture else Vector2.ZERO) + Vector2(5, 0),
			Vector2(22, 26)))


func _process(delta: float) -> void:
	time += delta
	if Effects.on("ui_animations"):
		_badge.position.x = roundf(sin(time * 1.6) * 3.0)
		_badge_name.modulate.a = 1.0
	_badge.queue_redraw()


func _submit(text: String) -> void:
	var hero_name := text.strip_edges()
	if hero_name.is_empty():
		hero_name = Texts.t("name.placeholder")
	# a previous unfinished run goes to the statistics
	if SaveManager.load_run():
		Stats.run_ended(GameState.run, "abandoned")
		SaveManager.delete_run()
	Sound.play("done")
	GameState.new_run(hero_name)
	SaveManager.save_run()
	GameState.go("loading")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		GameState.go("menu")
