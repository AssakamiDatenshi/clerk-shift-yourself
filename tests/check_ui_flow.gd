extends "res://tests/playthrough.gd"
## The interface screens by keyboard only: menu, form, loading, pause, settings, morning,
## letter, wheel, promotion, statistics.


func _ready() -> void:
	Stats.path = "user://agent_ui_flow_stats.json"
	SaveManager.path = "user://agent_ui_flow_run.json"
	Config.path = "user://agent_ui_flow_settings.json"
	_remove_files()
	Stats.load_stats()
	Texts.load_language(Config.get_value("language"))
	Effects.load_choice()
	_start.call_deferred()


func _second_run() -> void:
	pass


func _play() -> void:
	if not await scene("menu"):
		return
	# "How to play" of the main menu: the slides turn and Esc returns to the menu
	var menu_screen := get_tree().current_scene
	for way in ["pages", "esc"]:
		await pick("menu.help")
		check(_help_open(), "help: no window in the main menu (%s)" % way)
		if way == "pages":
			await _turn_pages()
		await tap(KEY_ESCAPE)
		check(not _help_open() and get_tree().current_scene == menu_screen, "help: %s does not close it" % way)
	menu_of(menu_screen).index = 0
	await tap(KEY_ENTER)
	if not await scene("difficulty"):
		return
	# one step to the right and back: the base difficulty is chosen
	await tap(KEY_RIGHT)
	check(get_tree().current_scene.index == 1, "difficulty: the cursor does not move")
	await tap(KEY_LEFT)
	await tap(KEY_ENTER)
	if not await scene("name_input"):
		return
	for letter in "Max":
		await tap(KEY_A, letter.unicode_at(0))
	await tap(KEY_ENTER)
	var office := await _skip_loading()
	if not office:
		return
	check(GameState.run["name"] == "Max", "name")
	# "How to play" of the pause menu: the day waits and the pause menu comes back
	await tap(KEY_ESCAPE)
	for way in ["pages", "esc"]:
		await pick("menu.help")
		var since: float = office.elapsed
		await frames(10)
		check(_help_open() and office.elapsed == since, "help: the day goes on (%s)" % way)
		if way == "pages":
			await _turn_pages()
			check(office.elapsed == since, "help: the day goes on while the pages turn")
		await tap(KEY_ESCAPE)
		check(not _help_open() and office.busy() and _has_line("office.pause_resume"),
			"help: %s does not return to the pause" % way)
	# the hints done so far are forgotten from the settings
	Config.set_value("hints_done", ["move", "pause"])
	office.hud.hints.learned = {"move": true, "pause": true}
	await pick("menu.settings")
	await pick("settings.hints_reset")
	check(Config.get_value("hints_done") == [] and office.hud.hints.learned.is_empty()
		and _has_line("settings.hints_fresh"), "settings: the hints are not shown again")
	await pick("common.back")
	await pick("menu.settings")
	var debug_before: bool = Config.get_value("debug_panel")
	await pick("settings.debug_off")
	check(Config.get_value("debug_panel") != debug_before, "debug line does not switch")
	await pick("settings.debug_on")
	await pick("common.back")
	await pick("office.pause_resume")
	check(not office.busy(), "pause stays")
	await tap(KEY_ESCAPE)
	await pick("office.pause_quit")
	if not await scene("menu"):
		return
	# the saved run is selected at once
	await tap(KEY_ENTER)
	if not await scene("morning"):
		return
	GameState.run["letter"] = {"reason": "routine"}
	await tap(KEY_ENTER)
	var wheel := await scene("roulette")
	if not wheel:
		return
	await tap(KEY_ENTER)
	check(wheel.at_wheel and wheel.outcome == "", "the letter does not lead to the wheel")
	await tap(KEY_ENTER)
	check(wheel.outcome != "" and GameState.run["letter"].is_empty() or wheel.outcome == "fire", "no spin")
	wheel.free()
	GameState.leaving = false
	for outcome_roll in [["promote"], ["nothing"]]:
		GameState.new_run("Max")
		GameState.run["letter"] = {"reason": "praise"}
		GameState.go("roulette")
		wheel = await scene("roulette")
		if not wheel:
			return
		var share: Dictionary = wheel.share
		wheel.spin(0.0 if outcome_roll[0] == "nothing" else 0.99999)
		wheel.time = wheel.SPIN_SECONDS - 0.01
		await get_tree().create_timer(0.3).timeout
		await tap(KEY_ENTER)
		var next := await scene("promotion" if wheel_gone_to_promotion(outcome_roll[0]) else "office")
		if not next:
			return
		if outcome_roll[0] == "promote":
			await tap(KEY_ENTER)
			if not await scene("office"):
				return
			check(GameState.level() == 1 and not GameState.run["welcome"], "welcome stays")
	GameState.go("menu")
	if not await scene("menu"):
		return
	await pick("menu.stats")
	if not await scene("stats"):
		return
	check(Stats.data["reached"][1] == 1, "reached: %s" % str(Stats.data["reached"]))
	await tap(KEY_ENTER)
	await scene("menu")


## Has the topmost list of the screen a line with this text?
func _has_line(text_key: String) -> bool:
	var menu := menu_of(get_tree().current_scene)
	return menu != null and menu.options.any(func(option): return str(option["text"]) == Texts.t(text_key))


## Next, Next, a topic down the list, Back: every slide that shows says what it should.
func _turn_pages() -> void:
	var slides: Node = get_tree().root.find_children("*", "Control", true, false).filter(func(node):
		return node.get_script() == load("res://scripts/help_slides.gd"))[0]
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	check(slides.page == 2, "help: Next does not turn the page")
	await tap(KEY_DOWN)
	check(slides.page == 3, "help: the list does not choose the topic")
	await tap(KEY_LEFT)
	check(slides.page == 2 and slides._text.text == slides.text_of(slides.SLIDES[2]), "help: Back does not turn back")


func _help_open() -> bool:
	var first: String = load("res://scripts/help_slides.gd").text_of("move").get_slice("\n", 0)
	var labels := get_tree().current_scene.find_children("*", "Label", true, false)
	return labels.any(func(label): return label.text.begins_with(first) and label.is_visible_in_tree() \
		and not label.get_parent().is_queued_for_deletion())


func wheel_gone_to_promotion(outcome: String) -> bool:
	return outcome == "promote"
