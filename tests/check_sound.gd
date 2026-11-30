extends Node
## Checks of the sound: every placeholder renders, the music has its own volume (old
## settings without it still load), the right track plays in each place, and the signals of
## the day sound where they should: a deadline running out, a thief, the canteen opening,
## a purchase, the end of the day and a new morning.
## godot --headless --path . res://tests/check_sound.tscn --quit-after 20000

const Synth := preload("res://scripts/synth.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Lunch := preload("res://scripts/lunch.gd")
const Shops := preload("res://scripts/shops.gd")
const Thieves := preload("res://scripts/thieves.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const NEW_SOUNDS := ["morning", "hurry", "thief", "lunch", "buy", "day_end", "rush"]

var failures: Array = []
var heard: Array = []


func _ready() -> void:
	Stats.path = "user://agent_sound_stats.json"
	SaveManager.path = "user://agent_sound_run.json"
	Config.path = "user://agent_sound_settings.json"
	_remove_files()
	Stats.load_stats()
	Texts.load_language("ru")
	Sound.played.connect(func(sound: String): heard.append(sound))
	_run.call_deferred()


func _run() -> void:
	_check_placeholders()
	_check_music_volume()
	_check_tracks()
	_check_crossfade()
	_check_deadline()
	_check_lunch()
	await _check_office()
	await _check_morning()
	await _check_shops()
	_remove_files()
	for failure in failures:
		printerr("FAIL: " + failure)
	print("check_sound: %s (%d failures)" % ["OK" if failures.is_empty() else "FAILED", failures.size()])
	Sound.quit_game(0 if failures.is_empty() else 1)


func _remove_files() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func check(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


## How often the sound has been heard so far.
func _count(sound: String) -> int:
	return heard.count(sound)


func _check_placeholders() -> void:
	for sound in NEW_SOUNDS:
		check(Sound.VOLUME.has(sound), "no mix level: " + sound)
	var synth := Synth.new()
	for sound in Sound.VOLUME:
		check(synth.has_method("_make_" + sound), "no placeholder: " + sound)
		var data: PackedFloat32Array = Synth.new().samples(sound, Sound.LOOPS.has(sound))
		var peak := 0.0
		for value in data:
			peak = maxf(peak, absf(value))
		check(data.size() > 0 and peak > 0.1 and peak <= Synth.PEAK + 0.001, "placeholder level: " + sound)
		# the signals of the day are short, so that they do not grate when heard often
		if sound in NEW_SOUNDS:
			check(data.size() <= Synth.RATE * 2, "too long: " + sound)


func _check_music_volume() -> void:
	check(int(Config.defaults.get("music_volume", -1)) == 70, "no default music volume")
	# settings saved before the music had a volume of its own
	_store("{\"volume\": 50, \"muted\": false, \"language\": \"ru\"}")
	check(Config.get_value("music_volume") == 70 and Config.get_value("volume") == 50,
		"old settings: music volume")
	_store("{\"music_volume\": \"loud\"}")
	check(Config.get_value("music_volume") == 70, "damaged settings: music volume")
	_store("{\"music_volume\": 400}")
	check(Config.get_value("music_volume") == 100, "damaged settings: music volume range")
	_store("{}")
	var bus := AudioServer.get_bus_index(Sound.MUSIC_BUS)
	check(bus > 0 and AudioServer.get_bus_send(bus) == "Master", "no music bus")
	check(Sound.music_player.bus == Sound.MUSIC_BUS, "the tracks are not on the music bus")
	check(Sound._loops["music"].bus == Sound.MUSIC_BUS and Sound._loops["hum"].bus == "Master",
		"the disco of the street is not music, or the hum is")
	Sound.set_music_volume(40)
	check(Config.get_value("music_volume") == 40 and Sound.music_volume == 40, "music volume not remembered")
	check(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.4))
		and not AudioServer.is_bus_mute(bus), "music volume not applied")
	check(Sound.music_text() == Texts.t("settings.music", {"n": 40}), "music volume line")
	var master := AudioServer.get_bus_volume_db(0)
	Sound.set_music_volume(20)
	Sound.cycle_music()
	check(Sound.music_volume == 0 and AudioServer.is_bus_mute(bus), "music cannot be switched off")
	check(Sound.music_text() == Texts.t("settings.music_off"), "music off line")
	check(AudioServer.get_bus_volume_db(0) == master and not Config._saved().has("volume"),
		"the music volume changes the master volume")
	Sound.cycle_music()
	check(Sound.music_volume == 100 and not AudioServer.is_bus_mute(bus), "music does not come back")
	Sound.set_music_volume(70)


func _store(content: String) -> void:
	var file := FileAccess.open(Config.path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


## The menu theme on the menu screens, the theme of the day in the office, none elsewhere;
## a track that is left dies away before the next one rises.
func _check_tracks() -> void:
	Sound.music_wanted = false
	Sound.ambience("office")
	check(Sound.wanted_track() == Sound.WORK_THEME, "no theme of the day in the office")
	Sound._fade_music(0.1)
	check(Sound.music_track == Sound.WORK_THEME and Sound.music_level > 0.0, "the theme of the day does not start")
	Sound._fade_music(Sound.MUSIC_IN)
	check(Sound.music_level == 1.0, "the theme of the day does not rise")
	Sound.music_wanted = true
	check(Sound.wanted_track() == Sound.MENU_THEME, "no menu theme on a menu screen")
	Sound._fade_music(Sound.MUSIC_OUT * 0.5)
	check(Sound.music_track == Sound.WORK_THEME and Sound.music_level < 1.0, "the theme of the day is cut off")
	Sound._fade_music(Sound.MUSIC_OUT)
	Sound._fade_music(0.1)
	check(Sound.music_track == Sound.MENU_THEME, "the menu theme does not follow")
	Sound.music_wanted = false
	Sound.ambience("street")
	check(Sound.wanted_track() == "", "a theme on the street")
	Sound._fade_music(Sound.MUSIC_OUT * 2.0)
	check(Sound.music_track == "" and not Sound.music_player.playing, "the music goes on on the street")
	Sound.ambience("")


## Office to street: the hum dies away while the street rises, nothing is cut off at once.
func _check_crossfade() -> void:
	Sound.ambience("office")
	Sound._fade_loops(Sound.LOOP_IN + 0.1)
	var hum: AudioStreamPlayer = Sound._loops["hum"]
	var crowd: AudioStreamPlayer = Sound._loops["crowd"]
	check(hum.playing and Sound._loop_level["hum"] == 1.0, "the office hum does not rise")
	Sound.ambience("street")
	Sound._fade_loops(Sound.LOOP_OUT * 0.5)
	check(hum.playing and Sound._loop_level["hum"] < 1.0 and Sound._loop_level["hum"] > 0.0,
		"the office hum is cut off instead of dying away")
	check(crowd.playing and Sound._loop_level["crowd"] > 0.0 and Sound._loop_level["crowd"] < 1.0,
		"the street does not rise")
	Sound._fade_loops(Sound.LOOP_IN)
	check(not hum.playing and Sound._loop_level["crowd"] == 1.0, "the cross-over does not end")
	Sound.ambience("")
	Sound._fade_loops(Sound.LOOP_OUT + 0.1)
	check(not crowd.playing, "the street goes on in silence")


## Once per task, when its deadline turns red; never for the assistant's work.
func _check_deadline() -> void:
	GameState.new_run("Проверка")
	var tasks := TaskManager.new()
	tasks.offer_timer = 1000000.0
	var own := tasks.make_task("deliver", "a")
	var helped := tasks.make_task("deliver", "b")
	helped["with_assistant"] = true
	tasks.active = [own, helped]
	var before := _count("hurry")
	tasks.update(float(own["time"]) * 0.2)
	check(_count("hurry") == before, "hurry: too early")
	tasks.update(float(own["time"]) * (0.8 - TaskManager.URGENT) / DayEffects.deadline_mult() + 0.01)
	check(_count("hurry") == before + 1, "hurry: not heard when the deadline runs short")
	tasks.update(0.5)
	check(_count("hurry") == before + 1, "hurry: heard more than once")


## With a watch at the opening; without one when the stomach speaks.
func _check_lunch() -> void:
	for watch in ["watch_chrono", ""]:
		GameState.new_run("Проверка")
		GameState.run["level"] = Balance.LUNCH_FROM_LEVEL
		GameState.run["watch"] = watch
		if watch != "":
			GameState.run["watches"] = [watch]
		var lunch := Lunch.new()
		lunch.level = Balance.LUNCH_FROM_LEVEL
		var before := _count("lunch")
		lunch.update(Balance.LUNCH_START - 1)
		check(_count("lunch") == before, "lunch: heard before the opening")
		lunch.update(Balance.LUNCH_START + (0 if watch != "" else Balance.LUNCH_HUNGER_AFTER))
		lunch.update(Balance.LUNCH_START + Balance.LUNCH_HUNGER_AFTER + 1)
		check(_count("lunch") == before + 1, "lunch: not heard once (watch: %s)" % watch)


## A thief starts at the hero's papers; the day ends.
func _check_office() -> void:
	GameState.new_run("Проверка")
	var office: Node = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	await frames(3)
	office.process_mode = Node.PROCESS_MODE_DISABLED   # only the calls below move it
	check(not office.thieves.crew.is_empty(), "thief: nobody on the first floor")
	if not office.thieves.crew.is_empty():
		var task: Dictionary = office.tasks.make_task("deliver", office.people[0].info["id"])
		office.tasks.active = [task]
		var thief: Dictionary = office.thieves.crew[0]
		thief["phase"] = Thieves.APPROACH
		thief["kind"] = Thieves.PAPERS
		thief["goal"] = thief["who"].pos
		thief["face"] = thief["who"].pos + Vector2(8, 0)
		thief["time"] = Balance.THIEF_PATIENCE
		office.player.pos = thief["who"].pos + Vector2(400, 0)
		var before := _count("thief")
		office.thieves._approach(thief, 0.1)
		check(thief["phase"] == Thieves.STEAL and _count("thief") == before + 1, "thief: not heard")
	var before_end := _count("day_end")
	office.end_day()
	check(_count("day_end") == before_end + 1, "day end: not heard")
	office.queue_free()
	await frames(2)


func _check_morning() -> void:
	GameState.new_run("Проверка")
	var before := _count("morning")
	var morning: Node = load("res://scenes/morning.tscn").instantiate()
	add_child(morning)
	await frames(2)
	check(_count("morning") == before + 1, "morning: not heard")
	check(Sound.wanted_track() == Sound.WORK_THEME, "morning: no theme of the day")
	morning.queue_free()
	await frames(2)


## A medicine at the pharmacy, and a purchase that asks "are you sure?" first.
func _check_shops() -> void:
	GameState.new_run("Проверка")
	GameState.run["level"] = 2
	GameState.run["money"] = 1000
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await frames(3)
	var before := _count("buy")
	Shops._buy_med(street, "sedative")
	check(_count("buy") == before + 1, "buy: not heard at the pharmacy")
	var bought := []
	var option: Dictionary = Shops._purchase(street, "bar", "x", "y", 5, func(): bought.append(true))
	option["call"].call()
	await frames(2)
	var menu: Node = street.modal.find_children("*", "VBoxContainer", true, false)[0]
	menu.index = 1
	menu.choose()
	await frames(2)
	check(bought.size() == 1 and _count("buy") == before + 2, "buy: not heard after yes")
	street.queue_free()
	await frames(2)
