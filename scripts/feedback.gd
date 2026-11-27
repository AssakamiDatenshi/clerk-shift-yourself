extends Control
## Reactions to what happens during a working day: coloured frames, shakes, sparks and floating
## numbers. It only watches the office and changes nothing there. A child of the HUD.

const UI := preload("res://scripts/ui.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const SCREEN := Rect2(0, 0, 640, 360)
const GOOD := Color("7dff9a")
const BAD := Color("ff4d4d")
const GOLD := Color("ffe45c")
const WARNING := Color("ff9a3c")
const PAPER := Color("f4f1e4")
const FLOAT_SECONDS := 1.1
const FLOAT_RISE := 8.0
const GRAVITY := 280.0
# flash: colour, seconds and strength; shake: pixels and seconds. "whole": the frame goes round
# the whole screen (over the window with the day's summary), not only round the floor.
const EVENTS := {
	"done": {"color": GOOD, "flash": 0.35, "strength": 0.45, "pixels": 1.5, "seconds": 0.12},
	"late": {"color": BAD, "flash": 0.6, "strength": 0.75, "pixels": 3.0, "seconds": 0.3},
	"lunch": {"color": BAD, "flash": 0.7, "strength": 0.75, "pixels": 3.0, "seconds": 0.35},
	"quota": {"color": GOLD, "flash": 0.9, "strength": 0.8, "pixels": 2.0, "seconds": 0.25},
	"promotion": {"color": GOLD, "flash": 1.2, "strength": 0.8, "pixels": 2.0, "seconds": 0.25},
	"warning": {"color": WARNING, "flash": 1.2, "strength": 0.85, "pixels": 4.0, "seconds": 0.45, "whole": true},
	"fired": {"color": BAD, "flash": 2.0, "strength": 1.0, "pixels": 6.0, "seconds": 0.7, "whole": true},
}

var office: Node
var overlay: Node2D           # draws the frames above the floor and above windows
var flashes: Array = []
var sparks: Array = []
var floats: Array = []
var history: Array = []       # names of the events that happened today, for checks
var _seen: Dictionary = {}    # what the office looked like a frame ago


func setup(owner_office: Node) -> void:
	office = owner_office
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 11  # above the dialogs (10), below the fade between screens
	add_child(layer)
	overlay = DrawNode.make(layer, _draw_flashes)


func _exit_tree() -> void:
	Effects.stop_shake()


## One of EVENTS: frame and shake.
func react(event: String) -> void:
	history.append(event)
	var rules: Dictionary = EVENTS[event]
	if Effects.on("flash"):
		flashes.append({"color": rules["color"], "time": rules["flash"], "left": rules["flash"],
			"strength": rules["strength"], "rect": SCREEN if rules.get("whole", false) else office.VIEW})
	Effects.shake(rules["pixels"], rules["seconds"])


## Pieces of paper and confetti fly from a point of the screen ("particles" effect).
func burst(at: Vector2, count: int, colors: Array = [PAPER, GOOD, PAPER, GOLD]) -> void:
	if not Effects.on("particles"):
		return
	for i in count:
		sparks.append({"pos": at, "speed": Vector2(randf_range(-90.0, 90.0), randf_range(-160.0, -50.0)),
			"left": randf_range(0.45, 0.85), "color": colors[i % colors.size()],
			"size": Vector2(3, 3) if i % 3 else Vector2(4, 2)})


## A number that appears next to a scale and drifts away ("ui_animations" effect).
func float_number(text: String, at: Vector2, color: Color, rise: float = FLOAT_RISE) -> void:
	if not Effects.on("ui_animations"):
		return
	# two changes at once stand side by side
	for other in floats:
		if other["from"].distance_to(at) < 20.0 and other["left"] > FLOAT_SECONDS - 0.4:
			at.x = other["from"].x + other["label"].get_minimum_size().x + 6.0
	var label := UI.label(self, text, at, Vector2.ZERO, 11, color)
	UI.outline(label)
	floats.append({"label": label, "from": at, "rise": rise, "left": FLOAT_SECONDS})


func _hero_on_screen() -> Vector2:
	return office.to_screen(office.player.pos + Vector2(0, -16))


## Compares the office with the last frame and reacts to what has changed.
func _watch() -> void:
	var done: int = office.tasks.done
	var now := {"done": done, "late": office.tasks.late, "missed": office.lunch.missed,
		"over": office.day_over, "warnings": GameState.warnings(), "quota": done >= office.quota(),
		"promotion": GameState.can_promote()}
	if _seen.is_empty():
		_seen = now
		return
	var before := _seen
	_seen = now
	var quota_reached: bool = now["quota"] and not before["quota"]
	var promotion_reached: bool = now["promotion"] and not before["promotion"]
	var lunch_lost: bool = now["missed"] and not before["missed"]
	if now["over"]:
		# the end of the day gets one reaction, the most important one
		if before["over"]:
			return
		if now["warnings"] != before["warnings"]:  # a demotion takes them back to zero
			react("fired" if office.fired else "warning")
		elif quota_reached:
			react("quota")
		elif promotion_reached:
			react("promotion")
		elif lunch_lost:
			react("lunch")
		return
	if lunch_lost:
		react("lunch")
	if now["late"] > before["late"]:
		react("late")
	if quota_reached:
		react("quota")
		burst(_hero_on_screen(), 36)
	elif now["done"] > before["done"]:
		react("done")
		burst(_hero_on_screen(), 14)
	if promotion_reached:
		react("promotion")
		burst(Vector2(125, 30), 20, [GOLD, PAPER, UI.ACCENT])


func _process(delta: float) -> void:
	if not office:
		return
	_watch()
	for flash in flashes:
		flash["left"] -= delta
	flashes = flashes.filter(func(flash): return flash["left"] > 0.0)
	for spark in sparks:
		spark["left"] -= delta
		spark["speed"] += Vector2(0, GRAVITY * delta)
		spark["pos"] += spark["speed"] * delta
	sparks = sparks.filter(func(spark): return spark["left"] > 0.0)
	for item in floats.duplicate():
		item["left"] -= delta
		var label: Label = item["label"]
		if item["left"] <= 0.0:
			label.queue_free()
			floats.erase(item)
			continue
		var age: float = 1.0 - item["left"] / FLOAT_SECONDS
		label.position = (item["from"] + Vector2(0, -item["rise"] * age)).round()
		label.modulate.a = clampf(item["left"] * 3.0, 0.0, 1.0)
	queue_redraw()
	overlay.queue_redraw()


func _draw() -> void:
	if not Effects.on("particles"):
		return
	for spark in sparks:
		# the pieces stay on the floor part of the window
		if office.VIEW.grow(-4).has_point(spark["pos"]) or spark["pos"].y < office.VIEW.position.y + 24:
			var frame := 0 if spark["size"].x == spark["size"].y else 1   # a square or a flat scrap
			if not Art.blit(self, "fx/spark", spark["pos"].round(), frame, spark["color"]):
				draw_rect(Rect2(spark["pos"].round(), spark["size"]), spark["color"])


func _draw_flashes(ci: CanvasItem) -> void:
	if not Effects.on("flash"):
		return
	for flash in flashes:
		var power: float = flash["strength"] * flash["left"] / flash["time"]
		var rect: Rect2 = flash["rect"]
		var color: Color = flash["color"]
		# a frame that thins out towards the middle
		for i in 7:
			ci.draw_rect(rect.grow(-1.0 - i * 2.0), Color(color, power * (1.0 - i / 7.0)), false, 2.0)
		if rect != SCREEN:
			ci.draw_rect(rect, Color(color, power * 0.12))
