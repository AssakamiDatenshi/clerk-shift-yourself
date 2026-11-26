extends Node
## Visual effects settings. Presets live in data/effects.json, the player's choice in
## user://settings.json. Every effect in the game asks Effects.on("name") before running.

signal changed

const PRESETS := "res://data/effects.json"

var path := "user://settings.json"
var presets: Dictionary = {}
var quality := "high"
var _fade: ColorRect


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PRESETS))
	presets = data["presets"]
	quality = data["default"]
	load_choice()


func load_choice() -> void:
	if FileAccess.file_exists(path):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(path))
		if saved is Dictionary and presets.has(saved.get("quality", "")):
			quality = saved["quality"]


func on(effect: String) -> bool:
	if not presets[quality].has(effect):
		push_error("Unknown effect: " + effect)
		return false
	return presets[quality][effect]


func set_quality(value: String) -> void:
	quality = value
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"quality": quality}))
	changed.emit()


func toggle() -> void:
	set_quality("low" if quality == "high" else "high")


## A new screen appears out of darkness ("transitions" effect).
func fade_in() -> void:
	if not on("transitions"):
		return
	if not _fade:
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		_fade = ColorRect.new()
		_fade.size = Vector2(640, 360)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_fade)
	_fade.color = Color(0.02, 0.0, 0.05, 1.0)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.4)


## Menu line that shows and switches the quality.
func menu_text() -> String:
	return Texts.t("menu.quality", {"q": Texts.t("menu.quality_" + quality)})
