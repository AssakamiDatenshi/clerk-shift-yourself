extends Node
## Visual effects settings and the two effects of the whole screen: the fade between screens and
## the shake of the world. Presets live in data/effects.json, the chosen quality in Config. Every
## effect in the game asks Effects.on("name") before running.

signal changed

const PRESETS := "res://data/effects.json"
const FADE_SECONDS := 0.35
const SHAKE_SPEED := 70.0   # how fast the picture trembles, radians per second
const SHAKE_EFFECTS := ["shake"]          # off with the "screen_shake" setting
const BRIGHT_EFFECTS := ["flash"]   # off with the "bright_effects" setting

var presets: Dictionary = {}
var quality := "high"
var shake_offset := Vector2.ZERO   # current shift of the world, for things drawn above it
var _fade: ColorRect
var _fade_tween: Tween
var _shake_pixels := 0.0
var _shake_length := 0.0
var _shake_left := 0.0


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PRESETS))
	presets = data["presets"]
	load_choice()
	set_process(false)


func load_choice() -> void:
	var saved := str(Config.get_value("quality"))
	if saved == "low":  # the name of this preset in earlier versions
		saved = "medium"
	if presets.has(saved):
		quality = saved


func on(effect: String) -> bool:
	if not presets[quality].has(effect):
		push_error("Unknown effect: " + effect)
		return false
	# the player's own switches win over any quality
	if effect in SHAKE_EFFECTS and not bool(Config.get_value("screen_shake")):
		return false
	if effect in BRIGHT_EFFECTS and not bool(Config.get_value("bright_effects")):
		return false
	return presets[quality][effect]


## The settings "Screen shake" and "Bright effects": switch them and tell every listener.
func toggle_setting(key: String) -> void:
	Config.set_value(key, not bool(Config.get_value(key)))
	if key == "screen_shake":
		stop_shake()
	changed.emit()


## Is a bright Shark (neon frame, glow, shockwave) allowed: "shark_tint" and the player's switch.
func shark_bright() -> bool:
	return on("shark_tint") and bool(Config.get_value("bright_effects"))


func set_quality(value: String) -> void:
	quality = value
	Config.set_value("quality", quality)
	changed.emit()


func toggle() -> void:
	set_quality("medium" if quality == "high" else "high")


## A new screen appears out of darkness ("transitions" effect). Input is never blocked.
func fade_in() -> void:
	stop_shake()  # a new screen always starts still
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
	if _fade_tween:
		_fade_tween.kill()
	_fade.color = Color(0.02, 0.0, 0.05, 1.0)
	_fade.show()
	_fade_tween = create_tween()
	# eases in: the new screen can be read almost at once
	_fade_tween.tween_property(_fade, "color:a", 0.0, FADE_SECONDS).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
	_fade_tween.tween_callback(_fade.hide)


## Shakes the world (canvas layer 0 only: the interface and the windows stand still), dying
## away over the given time ("shake" effect). A weaker shake does not cut a stronger one short.
func shake(pixels: float, seconds: float) -> void:
	if not on("shake") or pixels <= 0.0 or seconds <= 0.0:
		return
	if _shake_left > 0.0 and _shake_pixels * _shake_left / _shake_length > pixels:
		return
	_shake_pixels = pixels
	_shake_length = seconds
	_shake_left = seconds
	set_process(true)


func shaking() -> bool:
	return _shake_left > 0.0


func stop_shake() -> void:
	_shake_left = 0.0
	set_process(false)
	_shift(Vector2.ZERO)


func _process(delta: float) -> void:
	_shake_left -= delta
	if _shake_left <= 0.0 or not on("shake"):
		stop_shake()
		return
	var phase := (_shake_length - _shake_left) * SHAKE_SPEED
	var power := _shake_pixels * _shake_left / _shake_length
	_shift((Vector2(cos(phase * 1.3), sin(phase + 1.0)) * power).round())


func _shift(offset: Vector2) -> void:
	if offset == shake_offset or not is_inside_tree():
		return
	shake_offset = offset
	get_viewport().canvas_transform = Transform2D(0.0, offset)


## Menu line that shows and switches the quality.
func menu_text() -> String:
	return Texts.t("menu.quality", {"q": Texts.t("menu.quality_" + quality)})
