extends Node
## State of the current run and the rules that change it.

const SCENES := "res://scenes/%s.tscn"

var run: Dictionary = {}
var positions: Array = []


func _ready() -> void:
	positions = JSON.parse_string(FileAccess.get_file_as_string("res://data/positions.json"))
	_setup_input()


func _setup_input() -> void:
	var map := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"action": [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], "pause": [KEY_ESCAPE],
	}
	for action in map:
		InputMap.add_action(action)
		for key in map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func go(scene: String) -> void:
	var path := SCENES % scene
	if not ResourceLoader.exists(path):
		push_warning("Scene is not made yet: " + scene)
		path = SCENES % "menu"
	get_tree().change_scene_to_file.call_deferred(path)


func new_run(hero_name: String) -> void:
	run = {
		"name": hero_name, "level": 0, "rep": 0, "money": 0, "suspicion": 0, "day": 1,
		"relations": {}, "dead": [], "talked": [], "watch": false,
		"card": {"paper": 0, "font": 0, "emboss": 0},
		"suit": 0, "look": {"hair": 0, "glasses": 0, "care": 0},
		"car": 0, "car_model": "",
		"pending_kill": "", "roulette": false, "news": [],
		"counters": {"tasks": 0, "ontime": 0, "late": 0, "failed": 0, "lunches": 0,
			"missed_lunch": 0, "bars": 0, "kills": 0},
	}
	Stats.run_started()


func level() -> int:
	return int(run.get("level", 0))


func position_id(at_level: int = -1) -> String:
	return positions[level() if at_level < 0 else at_level]["id"]


func position_floor(at_level: int = -1) -> String:
	return positions[level() if at_level < 0 else at_level]["floor"]


func position_name(at_level: int = -1) -> String:
	return Texts.t("positions." + position_id(at_level))
