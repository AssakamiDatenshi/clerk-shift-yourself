extends Control
## The player types the hero's name.

const UI := preload("res://scripts/ui.gd")
const ChoiceMenu := preload("res://scripts/choice_menu.gd")
const MAX_LENGTH := 14     # longer names run into the reputation bar of the office screen

var edit: LineEdit


func _ready() -> void:
	UI.label(self, Texts.t("name.title"), Vector2(0, 88), Vector2(640, 26), 20, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	edit = LineEdit.new()
	edit.max_length = MAX_LENGTH
	edit.placeholder_text = Texts.t("name.placeholder")
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.context_menu_enabled = false
	edit.add_theme_font_size_override("font_size", Art.text_size(16))
	edit.add_theme_font_override("font", Art.font())
	add_child(edit)
	edit.position = Vector2(200, 140)
	edit.size = Vector2(240, 34)
	edit.text_submitted.connect(_submit)
	edit.grab_focus.call_deferred()
	UI.label(self, Texts.t("name.confirm"), Vector2(0, 188), Vector2(640, 14), 11, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	# the same two choices for the mouse
	var menu := ChoiceMenu.new()
	menu.centered = true
	menu.mouse_only = true
	add_child(menu)
	menu.position = Vector2(170, 224)
	menu.size = Vector2(300, 0)
	menu.setup([{"text": Texts.t("name.take"), "call": func(): _submit(edit.text)},
		{"text": Texts.t("common.back"), "call": func(): GameState.go("menu")}], 15)


func _submit(text: String) -> void:
	var hero_name := text.strip_edges()
	if hero_name.is_empty():
		hero_name = Texts.t("name.placeholder")
	# a previous unfinished run goes to the statistics
	if SaveManager.load_run():
		Stats.run_ended(GameState.run, "abandoned")
		SaveManager.delete_run()
	GameState.new_run(hero_name)
	SaveManager.save_run()
	GameState.go("loading")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		GameState.go("menu")
