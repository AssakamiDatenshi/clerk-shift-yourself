extends Control
## The player types the hero's name.

const UI := preload("res://scripts/ui.gd")

var edit: LineEdit


func _ready() -> void:
	UI.label(self, Texts.t("name.title"), Vector2(0, 100), Vector2(640, 30), 20, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	edit = LineEdit.new()
	edit.max_length = 16
	edit.placeholder_text = Texts.t("name.placeholder")
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_size_override("font_size", Art.text_size(16))
	edit.add_theme_font_override("font", Art.font())
	add_child(edit)
	edit.position = Vector2(200, 160)
	edit.size = Vector2(240, 30)
	edit.text_submitted.connect(_submit)
	edit.grab_focus.call_deferred()
	UI.label(self, Texts.t("name.confirm"), Vector2(0, 210), Vector2(640, 20), 10, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER)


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
