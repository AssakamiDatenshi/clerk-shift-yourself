extends Node
## Frame rate of the office or the evening street at a chosen quality, in a real window.
## Never touches the player's files.
## godot --path . --disable-vsync res://tests/fps_probe.tscn --quit-after 100000 -- <high|medium> <office|street> [level] [seconds]
## Prints "FPS <place> <quality> level <n>: average <a>, slowest 1% <b> (<frames> frames)".

const WARMUP := 2.0   # seconds before counting: loading and the first uneven frames

var files := ["user://agent_fps_stats.json", "user://agent_fps_run.json", "user://agent_fps_settings.json"]
var deltas: Array = []
var counting := false
var seconds := 10.0
var label := ""


func _ready() -> void:
	Engine.set_meta("bot", true)   # a bot is never offered the tutorial
	Stats.path = files[0]
	SaveManager.path = files[1]
	Config.path = files[2]
	_clean()
	var args := OS.get_cmdline_user_args()
	var quality := str(args[0]) if args.size() > 0 else "high"
	var place := str(args[1]) if args.size() > 1 else "office"
	var level := int(args[2]) if args.size() > 2 else 0
	seconds = float(args[3]) if args.size() > 3 else 10.0
	Engine.max_fps = 0
	Effects.set_quality(quality)
	GameState.new_run("Test")
	GameState.run["level"] = level
	GameState.run["day"] = 5
	SaveManager.save_run()
	var scene: Node = load("res://scenes/%s.tscn" % ("office" if place == "office" else "night_street")).instantiate()
	add_child(scene)
	label = "%s %s level %d" % [place, quality, level]
	await get_tree().create_timer(WARMUP).timeout
	counting = true
	await get_tree().create_timer(seconds).timeout
	counting = false
	deltas.sort()
	var total := 0.0
	for delta in deltas:
		total += delta
	var slow: Array = deltas.slice(int(deltas.size() * 0.99))
	var slow_mean := 0.0
	for delta in slow:
		slow_mean += delta
	slow_mean /= maxi(1, slow.size())
	print("FPS %s: average %.0f, slowest 1%% %.0f (%d frames)" % [label, deltas.size() / maxf(total, 0.001),
		1.0 / maxf(slow_mean, 0.0001), deltas.size()])
	_clean()
	Sound.quit_game()


func _process(delta: float) -> void:
	if counting:
		deltas.append(delta)


func _clean() -> void:
	for file in files:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
