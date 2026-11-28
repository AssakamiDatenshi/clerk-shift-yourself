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
	await tap(KEY_ESCAPE)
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


func wheel_gone_to_promotion(outcome: String) -> bool:
	return outcome == "promote"
