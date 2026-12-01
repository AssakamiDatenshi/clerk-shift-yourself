extends Control
## The tutorial: one step for each mechanic, shown the first time that mechanic is there. The
## screen dims except a window of light over the thing explained; a callout beside it, with an
## arrow, shows a moving picture (the pictures of "How to play", help_slides.gd) and a sentence
## or two. Next / Back / Skip tutorial. While a callout is up it is the screen's modal window,
## so the clock, the deadlines and hunger stand still (office.gd and night_street.gd stop under
## a modal). Some steps then let the player do the thing ("try"): a line at the bottom says
## what, and the step ends when it is done.
##
## Asked at the start of a new game ("Would you like a tutorial?"). Its state lives in the run
## (GameState.run["tutorial"] = {"on", "done"}), so it is saved with it; the main menu can
## start it for the next game played ("tutorial_next" in Config) and the pause menu restarts it.

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Dialog := preload("res://scripts/dialog.gd")
const HelpSlides := preload("res://scripts/help_slides.gd")
const Mask := preload("res://scripts/mask.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const Layout := preload("res://scripts/layout.gd")

# step -> picture of "How to play", whether the player then does it, the order they come in
const STEPS := {
	"move": {"demo": "move", "try": true},
	"tasks": {"demo": "tasks", "try": true},
	"deadline": {"demo": "rush", "try": false},
	"minigames": {"demo": "minigames", "try": false},
	"money": {"demo": "reputation", "try": false},
	"clock": {"demo": "quota", "try": false},
	"hunger": {"demo": "lunch", "try": false},
	"shark": {"demo": "shark", "try": true},
	"suspicion": {"demo": "suspicion", "try": false},
	"evening": {"demo": "evening", "try": false},
}
const OFFICE_ORDER := ["move", "tasks", "deadline", "minigames", "money", "clock", "hunger", "shark", "suspicion"]
const PAD := 8.0
const DEMO := Vector2(300, 150)
const CALLOUT := Vector2(316, 250)
const DIM := Color(0.02, 0.0, 0.06, 0.62)
const LIGHT := Color("33e1ff")
const MOVE_PIXELS := 64.0
const SHARK_SECONDS := 0.5     # the mask worn this long ends the "try" of the Shark
const SETTLE := 0.8            # a new screen is left alone this long before a step shows

var owner_scene: Node          # the office or the night street
var in_office := false
var step := ""                 # the step on screen or being tried, "" if none
var trying := false
var history: Array = []        # the steps shown, for Back
var time := 0.0
var since_start := 0.0
var callout: Control
var banner: Label
var slides: Control            # draws the moving pictures
var overlay: Node2D            # the dark and the window of light
var _start_pos := Vector2.INF
var _shark_for := 0.0
var _asked := false


# ---------------------------------------------------------------- state in the run

static func state() -> Dictionary:
	var run: Dictionary = GameState.run
	if run.is_empty():
		return {}
	var value: Variant = run.get("tutorial", {})
	return value if value is Dictionary else {}


static func is_on() -> bool:
	return bool(state().get("on", false))


static func is_done(id: String) -> bool:
	return str(id) in state().get("done", [])


## Turns the tutorial on for the run being played, from its first step.
static func start() -> void:
	if not GameState.run.is_empty():
		GameState.run["tutorial"] = {"on": true, "done": []}


static func stop() -> void:
	if not GameState.run.is_empty():
		var now := state()
		GameState.run["tutorial"] = {"on": false, "done": now.get("done", [])}


static func _mark(id: String) -> void:
	var now := state()
	var done: Array = now.get("done", []).duplicate()
	if not id in done:
		done.append(id)
	GameState.run["tutorial"] = {"on": now.get("on", false), "done": done}


# ---------------------------------------------------------------- set up

func setup(scene: Node, office: bool) -> void:
	owner_scene = scene
	in_office = office
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	slides = HelpSlides.new()
	slides._looks()
	banner = UI.label(self, "", Vector2(Layout.VIEW.position.x + 16, 300), Vector2(Layout.VIEW.size.x - 32, 28), 11,
		Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.visible = false
	overlay = DrawNode.make(self, _draw_overlay)
	overlay.z_index = -1
	# the main menu asked for the tutorial in the game played next
	if bool(Config.get_value("tutorial_next")):
		Config.set_value("tutorial_next", false)
		start()
		_asked = true


func _exit_tree() -> void:
	if is_instance_valid(slides):
		slides.free()


func _busy() -> bool:
	return owner_scene.busy()


# ---------------------------------------------------------------- the steps

## The first step not yet done whose mechanic is there now, or "".
func _due() -> String:
	if not in_office:
		return "" if is_done("evening") else "evening"
	var office := owner_scene
	for id in OFFICE_ORDER:
		if is_done(id):
			continue
		match id:
			"move":
				return id
			"tasks":
				if office.tasks.active.is_empty() and not office.tasks.offers.is_empty() and _on_screen(id):
					return id
				if not office.tasks.active.is_empty():
					_mark(id)   # taken without a word: nothing to say any more
					continue
			"deadline":
				if not office.tasks.active.is_empty():
					return id
			"minigames":
				if _game_object() != Vector2i(-1, -1) and _on_screen(id):
					return id
			"money", "clock":
				if office.tasks.done >= 1:
					return id
			"hunger":
				var lunch_open: bool = office.lunch.applies() and office.lunch.is_open(office.clock())
				if DayEffects.fatigue() >= 1 or lunch_open or office.day_part() > 0.45:
					return id
			"shark":
				if office.tasks.done >= 1 and is_done("clock"):
					return id
			"suspicion":
				if float(GameState.run.get("suspicion", 0.0)) > 0.0:
					return id
	return ""


## Whether the thing a step points at is on the floor shown now (people and things can be
## out of sight: the step waits until the hero comes near).
func _on_screen(id: String) -> bool:
	return Layout.VIEW.grow(-6).encloses(_target(id))


## The cell of the thing the first task's next mini-game is played at, or (-1, -1).
func _game_object() -> Vector2i:
	var office := owner_scene
	for task in office.tasks.active:
		var now: Dictionary = office.tasks.step_of(task)
		if now.has("game") and now.has("object"):
			var cells: Array = office.map.cells_of(now["object"])
			if not cells.is_empty():
				var best: Vector2i = cells[0]
				for cell in cells:
					if office.player.pos.distance_to(office.map.center(cell)) < office.player.pos.distance_to(office.map.center(best)):
						best = cell
				return best
	return Vector2i(-1, -1)


## Where the thing a step explains is on the screen.
func _target(id: String) -> Rect2:
	if not in_office:
		var street := owner_scene
		var at: Vector2 = street.hero_on_screen() if street.has_method("hero_on_screen") else Vector2(320, 200)
		return Rect2(at - Vector2(26, 54), Vector2(52, 62))
	var office := owner_scene
	match id:
		"move":
			return Rect2(office.to_screen(office.player.pos) - Vector2(18, 50), Vector2(36, 58))
		"tasks":
			var best: Variant = null
			for offer in office.tasks.offers:
				for employee in office.people:
					if employee.info["id"] == offer["giver"]:
						if best == null or office.player.pos.distance_to(employee.pos) < office.player.pos.distance_to(best.pos):
							best = employee
			if best != null:
				return Rect2(office.to_screen(best.pos) - Vector2(18, 62), Vector2(36, 70))
			return Rect2(office.to_screen(office.player.pos) - Vector2(18, 50), Vector2(36, 58))
		"deadline":
			return Rect2(482, 66, 156, 64)
		"minigames":
			var cell := _game_object()
			var middle: Vector2 = office.to_screen(office.map.center(cell))
			return Rect2(middle - Vector2(34, 42), Vector2(68, 64))
		"money":
			return Rect2(1, 0, 298, 23)
		"clock":
			return Rect2(300, 0, 180, 23)
		"hunger":
			return Rect2(228, 10, 72, 13)
		"shark":   # the light at the hero's feet
			return Rect2(office.to_screen(office.player.pos) - Vector2(34, 52), Vector2(68, 74))
		"suspicion":
			return Rect2(480, 0, 159, 23)
	return Rect2(Vector2(320, 180), Vector2.ZERO)


func _process(delta: float) -> void:
	time += delta
	since_start += delta
	if not is_instance_valid(owner_scene):
		return
	if not _asked and in_office and state().get("ask", false) and not state().has("on") and since_start > SETTLE:
		if _busy():
			return
		_ask()
		return
	if trying:
		_check_try(delta)
		overlay.queue_redraw()
		return
	if step != "" or not is_on() or since_start < SETTLE or _busy():
		overlay.queue_redraw()
		return
	var id := _due()
	if id != "":
		_show(id)
	overlay.queue_redraw()


func _ask() -> void:
	_asked = true
	owner_scene.modal = Dialog.open(owner_scene, Texts.t("tutorial.ask_title"), Texts.t("tutorial.ask_text"), [
		{"text": Texts.t("tutorial.yes"), "call": start},
		{"text": Texts.t("tutorial.skip"), "call": func():
			GameState.run["tutorial"] = {"on": false, "done": []}},
	])


func _show(id: String) -> void:
	step = id
	trying = false
	banner.visible = false
	if history.is_empty() or history[-1] != id:
		history.append(id)
	if is_instance_valid(callout):
		callout.queue_free()
	callout = _build_callout(id)
	add_child(callout)
	owner_scene.modal = callout
	Sound.play("click")


## Next: a step to try leaves the screen to the player, the others are done.
func _next() -> void:
	if step == "":
		return
	_close_callout()
	if STEPS[step]["try"]:
		trying = true
		_start_pos = owner_scene.player.pos if in_office else Vector2.INF
		_shark_for = 0.0
		banner.text = Texts.t("tutorial.steps.%s.try" % step) + "  " + Texts.t("tutorial.try_later")
		banner.visible = true
	else:
		_finish()


func _back() -> void:
	if history.size() < 2:
		return
	history.pop_back()
	var previous: String = history.pop_back()
	_close_callout()
	_show(previous)


func _skip_all() -> void:
	_close_callout()
	banner.visible = false
	trying = false
	step = ""
	stop()


func _finish() -> void:
	_mark(step)
	step = ""
	trying = false
	banner.visible = false


func _close_callout() -> void:
	if is_instance_valid(callout):
		callout.queue_free()
	callout = null
	if is_instance_valid(owner_scene):
		owner_scene.modal = null


func _check_try(delta: float) -> void:
	var office := owner_scene
	var done := false
	match step:
		"move":
			done = office.player.pos.distance_to(_start_pos) >= MOVE_PIXELS
		"tasks":
			done = not office.tasks.active.is_empty()
		"shark":
			_shark_for = _shark_for + delta if Mask.on else 0.0
			done = _shark_for >= SHARK_SECONDS or Mask.hungry
	if done:
		Sound.play("done")
		_finish()


# ---------------------------------------------------------------- drawing

func _draw_overlay(ci: CanvasItem) -> void:
	if trying and banner.visible:
		# a plate under the line of the "try", so that it reads on any floor
		var plate := Rect2(banner.position - Vector2(6, 4), banner.size + Vector2(12, 6))
		ci.draw_rect(plate, Color(0.02, 0.0, 0.06, 0.82))
		ci.draw_rect(plate, Color(LIGHT, 0.8), false, 1.0)
	if step == "" or trying or not is_instance_valid(callout):
		return
	var hole := _target(step).grow(3).intersection(Rect2(Vector2.ZERO, size))
	# the dark around the window of light: four rectangles
	ci.draw_rect(Rect2(0, 0, size.x, hole.position.y), DIM)
	ci.draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), DIM)
	ci.draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), DIM)
	ci.draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), DIM)
	var pulse := 0.6 + 0.4 * sin(time * 5.0) if Effects.on("ui_animations") else 1.0
	ci.draw_rect(hole, Color(LIGHT, pulse), false, 2.0)
	# the arrow from the callout to the window
	var box := Rect2(callout.position, callout.size)
	var from := box.get_center()
	var to := hole.get_center()
	var tip := _edge_point(hole, from)
	var base := _edge_point(box, to)
	ci.draw_line(base, tip, LIGHT, 2.0)
	var way := (tip - base).normalized()
	if way != Vector2.ZERO:
		var side := Vector2(-way.y, way.x)
		ci.draw_colored_polygon(PackedVector2Array([tip, tip - way * 9 + side * 5, tip - way * 9 - side * 5]), LIGHT)


## The point on the border of a rectangle towards another point.
func _edge_point(rect: Rect2, toward: Vector2) -> Vector2:
	var middle := rect.get_center()
	var way := toward - middle
	if way == Vector2.ZERO:
		return middle
	var half := rect.size / 2.0
	var scale := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	return middle + way * minf(scale, 1.0)


## Where the callout goes: beside the target, wholly on the screen and clear of the target.
func place(target: Rect2, box: Vector2) -> Vector2:
	var screen := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var gap := 14.0
	var tries := [
		Vector2(target.get_center().x - box.x / 2.0, target.end.y + gap),            # below
		Vector2(target.end.x + gap, target.get_center().y - box.y / 2.0),            # right
		Vector2(target.position.x - gap - box.x, target.get_center().y - box.y / 2.0),  # left
		Vector2(target.get_center().x - box.x / 2.0, target.position.y - gap - box.y),  # above
	]
	var best: Vector2 = tries[0]
	var least := INF
	for at: Vector2 in tries:
		var fitted := Vector2(clampf(at.x, screen.position.x, screen.end.x - box.x),
			clampf(at.y, screen.position.y, screen.end.y - box.y))
		var cover := Rect2(fitted, box).intersection(target.grow(2)).get_area()
		var moved := fitted.distance_to(at)
		var cost := cover * 100.0 + moved
		if cost < least:
			least = cost
			best = fitted
	return best.round()


func _build_callout(id: String) -> Control:
	var box := Control.new()
	box.size = CALLOUT
	box.position = place(_target(id), CALLOUT)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var chrome := DrawNode.make(box, func(ci: CanvasItem):
		UITheme.plate(ci, Rect2(Vector2.ZERO, CALLOUT), LIGHT)
		ci.draw_rect(Rect2(Vector2(PAD, PAD), DEMO), Color("140f22")))
	chrome.z_index = 0
	var picture := Control.new()
	picture.position = Vector2(PAD, PAD)
	picture.size = DEMO
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func():
		slides.call("_demo_" + STEPS[id]["demo"], picture, Rect2(Vector2.ZERO, DEMO), time)
		picture.draw_set_transform(Vector2.ZERO))
	picture.set_process(true)
	box.add_child(picture)
	var tick := Timer.new()
	tick.wait_time = 1.0 / 30.0
	tick.autostart = true
	tick.timeout.connect(picture.queue_redraw)
	box.add_child(tick)
	var title := UI.label(box, Texts.t("tutorial.steps.%s.title" % id), Vector2(PAD, PAD + DEMO.y + 4),
		Vector2(CALLOUT.x - 2 * PAD, 14), 11, LIGHT.lightened(0.3))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := UI.label(box, Texts.t("tutorial.steps.%s.text" % id), Vector2(PAD, PAD + DEMO.y + 18),
		Vector2(CALLOUT.x - 2 * PAD, 40), 11, UITheme.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var buttons := [[Texts.t("tutorial.back"), _back], [Texts.t("tutorial.skip_all"), _skip_all],
		[Texts.t("tutorial.next"), _next]]
	var width := (CALLOUT.x - 2 * PAD - 8.0) / 3.0
	for i in buttons.size():
		var at := Vector2(PAD + i * (width + 4.0), CALLOUT.y - PAD - 16.0)
		var plate := ColorRect.new()
		plate.position = at
		plate.size = Vector2(width, 16)
		plate.color = Color(LIGHT, 0.28) if i == 2 else Color(1, 1, 1, 0.08)
		plate.mouse_filter = Control.MOUSE_FILTER_STOP
		box.add_child(plate)
		var label := UI.label(plate, buttons[i][0], Vector2(0, 2), Vector2(width, 12), 11, Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var call: Callable = buttons[i][1]
		plate.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				call.call())
		if i == 0 and history.size() < 2:
			plate.modulate.a = 0.35
	return box


func _input(event: InputEvent) -> void:
	if trying and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_finish()   # the player would rather not try it now
		get_viewport().set_input_as_handled()
		return
	if step == "" or trying or not is_instance_valid(callout):
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	var key: Key = event.keycode
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E, KEY_RIGHT, KEY_D]:
		_next()
	elif key in [KEY_BACKSPACE, KEY_LEFT, KEY_A]:
		_back()
	elif key == KEY_ESCAPE:
		_skip_all()
	get_viewport().set_input_as_handled()
