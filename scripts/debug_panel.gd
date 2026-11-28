extends CanvasLayer
## Hidden panel for testing: skip a day, add reputation, money and suspicion, jump to a floor.
## Works only while "debug_panel" is true in the settings; the flag is read on every key press,
## so without it the panel does not exist for the player. F12 or ` opens and closes it.

const Dialog := preload("res://scripts/dialog.gd")
const UI := preload("res://scripts/ui.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
## Screens of a running day cycle; everywhere else the keys do nothing.
const SCREENS := ["office", "night_street", "morning"]
const LAYER := 110  # above the windows of the game and the fade between screens

var window: Control           # the open panel, null while it is closed
var seed_field: LineEdit      # while the seed is asked for
var _was_paused := false
var _open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the panel works while the game is paused


func enabled() -> bool:
	return bool(Config.get_value("debug_panel"))


func is_open() -> bool:
	return _open


## Name of the current screen if the panel may be used on it, otherwise an empty string.
func screen() -> String:
	var current := get_tree().current_scene
	if not current:
		return ""
	var file := current.scene_file_path.get_file().get_basename()
	return file if SCREENS.has(file) else ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var toggle: bool = event.keycode == KEY_F12 or event.physical_keycode == KEY_QUOTELEFT
	if _open:
		# while the seed is typed the keys belong to the field
		if toggle and not (is_instance_valid(seed_field) and event.keycode != KEY_F12) or event.is_action("pause"):
			get_viewport().set_input_as_handled()
			close()
	elif toggle and enabled() and screen() != "" and not GameState.run.is_empty():
		get_viewport().set_input_as_handled()
		open()


func open() -> void:
	if _open or not enabled() or screen() == "" or GameState.run.is_empty():
		return
	_open = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	_show(0)


func close() -> void:
	if not _open:
		return
	_open = false
	_remove_window()
	get_tree().paused = _was_paused


func _remove_window() -> void:
	if is_instance_valid(window) and not window.is_queued_for_deletion():
		window.hide()
		window.queue_free()
	window = null


## A fired hero has no run any more: nothing may be changed or saved for him.
func _run_over() -> bool:
	return GameState.warnings() >= Balance.MAX_WARNINGS


func _show(selected: int) -> void:
	_remove_window()
	var alive := not _run_over()
	var options: Array = [
		{"text": Texts.t("debug.skip_day"), "enabled": alive, "call": skip_day},
		{"text": Texts.t("debug.add_rep", {"n": Balance.DEBUG_REP}), "enabled": alive,
			"call": _again.bind(add_rep, 1)},
		{"text": Texts.t("debug.add_money", {"n": Balance.DEBUG_MONEY}), "enabled": alive,
			"call": _again.bind(add_money, 2)},
		{"text": Texts.t("debug.suspicion", {"n": Balance.DEBUG_SUSPICION}), "enabled": alive,
			"call": _again.bind(add_suspicion, 3)},
	]
	for level in GameState.positions.size():
		options.append({"text": Texts.t("debug.floor", {"s": GameState.position_name(level)}), "enabled": alive,
			"call": go_to_floor.bind(level)})
	options.append({"text": Texts.t("debug.seed", {"n": GameState.run["seed"]}), "enabled": alive,
		"call": ask_seed})
	options.append({"text": Texts.t("debug.close"), "call": close})
	window = Dialog.open(self, Texts.t("debug.title"), Texts.t("debug.open_hint"), options)
	(window.get_parent() as CanvasLayer).layer = LAYER
	var menu := window.find_children("*", "VBoxContainer", true, false)[0]
	if options[selected].get("enabled", true):  # otherwise the list has picked a usable line
		menu.index = selected
		menu._refresh()


## Runs an action and shows the panel again with the same line selected.
func _again(action: Callable, selected: int) -> void:
	action.call()
	_show(selected)


# ---------------------------------------------------------------- actions

## Straight to the next morning. Everything that happens overnight happens as usual (news,
## suspicion, the planned disappearance, the save); the unfinished day costs nothing.
func skip_day() -> void:
	close()
	GameState.start_new_day()
	SaveManager.save_run()
	GameState.go("morning")


func add_rep() -> void:
	# exactly this much, without the status bonuses
	GameState.run["rep"] = int(GameState.run["rep"]) + Balance.DEBUG_REP
	_keep_morning()


func add_money() -> void:
	GameState.add_money(Balance.DEBUG_MONEY)
	_keep_morning()


func add_suspicion() -> void:
	GameState.add_suspicion(Balance.DEBUG_SUSPICION)
	_keep_morning()


## The game saves in the morning only: on that screen the changes go into today's save, during
## the day they will be saved with the next morning.
func _keep_morning() -> void:
	if screen() == "morning":
		SaveManager.save_run()


## A field for the number the floors of the run are built from, to look at a floor again.
## Enter sets it (an empty field draws a new one) and the next morning begins; Esc cancels.
func ask_seed() -> void:
	_remove_window()
	var box := Control.new()
	box.size = Vector2(640, 360)
	add_child(box)
	window = box
	UI.rect(box, Vector2.ZERO, box.size, Color(0, 0, 0, 0.6))
	UI.window(box, Vector2(190, 130), Vector2(260, 92))
	UI.label(box, Texts.t("debug.seed_title"), Vector2(200, 140), Vector2(240, 24), 11, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	seed_field = LineEdit.new()
	seed_field.max_length = 10
	seed_field.text = str(GameState.run["seed"])
	seed_field.add_theme_font_override("font", Art.font())
	seed_field.add_theme_font_size_override("font_size", Art.text_size(11))
	box.add_child(seed_field)
	seed_field.position = Vector2(240, 166)
	seed_field.size = Vector2(160, 22)
	seed_field.text_submitted.connect(set_seed)
	seed_field.select_all()
	seed_field.grab_focus.call_deferred()
	UI.label(box, Texts.t("debug.seed_hint"), Vector2(200, 198), Vector2(240, 12), 11, UI.DIM,
		HORIZONTAL_ALIGNMENT_CENTER)


## Sets the seed of the run (digits; anything else draws a random one) and starts the morning.
func set_seed(text: String) -> void:
	close()
	var wanted := text.strip_edges()
	GameState.run["seed"] = wanted.to_int() if wanted.is_valid_int() else int(randi())
	GameState.run["news_data"] = []
	GameState.write_news()
	SaveManager.save_run()
	GameState.go("morning")


## The hero starts a morning on the chosen floor with the reputation of that position.
func go_to_floor(level: int) -> void:
	close()
	var run: Dictionary = GameState.run
	run["level"] = level
	run["rep"] = GameState.threshold(level)
	run["welcome"] = false
	# whoever reached this floor had what the floor below asks for
	for kind in Wardrobe.KINDS:
		if level > 0 and Wardrobe.tier(kind) < Wardrobe.required(kind, level - 1):
			var id := Wardrobe.cheapest(kind, Wardrobe.required(kind, level - 1))
			if not Wardrobe.owns(kind, id):
				run[Wardrobe.OWNED[kind]].append(id)
			run[kind] = id
	run["talked"] = []
	run["news_data"] = []
	GameState.write_news()  # yesterday's news belong to another floor
	Stats.reached_level(level)
	SaveManager.save_run()
	GameState.go("morning")
