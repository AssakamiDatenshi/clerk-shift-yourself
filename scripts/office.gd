extends Node2D
## One working day on an office floor.

const UI := preload("res://scripts/ui.gd")
const Dialog := preload("res://scripts/dialog.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const Player := preload("res://scripts/player.gd")
const Employee := preload("res://scripts/employee.gd")
const GradeShader := preload("res://scripts/color_grade.gdshader")
const VIEW := Rect2(0, 24, 480, 336)  # part of the window that shows the floor

var level := 0
var map := FloorMap.new()
var player := Player.new()
var people: Array = []
var camera := Vector2.ZERO
var modal: Control
var prompt: Label
var time := 0.0


func _ready() -> void:
	level = GameState.level()
	map.load_floor(GameState.position_floor(level))
	player.pos = map.center(map.spawn)
	for person in Staff.alive(level):
		var employee := Employee.new()
		employee.setup(person, map)
		people.append(employee)
	_add_grade()
	prompt = UI.label(self, "", Vector2(0, 342), Vector2(480, 16), 10, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 4)
	UI.rect(self, Vector2.ZERO, Vector2(640, 24), Color(0.05, 0.05, 0.08))
	UI.rect(self, Vector2(480, 24), Vector2(160, 336), Color(0.07, 0.07, 0.11))
	UI.label(self, "%s — %s" % [GameState.run["name"], GameState.position_name()],
		Vector2(8, 4), Vector2(300, 16), 11, UI.ACCENT)
	UI.label(self, Texts.t("floors." + GameState.position_id()), Vector2(486, 30), Vector2(150, 30), 10, UI.DIM)
	Sound.ambience("office")
	_update_camera()


func _add_grade() -> void:
	var grade := ColorRect.new()
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.position = VIEW.position
	grade.size = VIEW.size
	var material_grade := ShaderMaterial.new()
	material_grade.shader = GradeShader
	material_grade.set_shader_parameter("saturation", GameState.positions[level]["saturation"])
	material_grade.set_shader_parameter("brightness", GameState.positions[level]["brightness"])
	grade.material = material_grade
	add_child(grade)


func busy() -> bool:
	return is_instance_valid(modal) and not modal.is_queued_for_deletion()


func _process(delta: float) -> void:
	time += delta
	if not busy():
		var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		player.update(delta, input, map)
		for employee in people:
			employee.update(delta, map, player.pos)
	var target := nearest()
	prompt.text = "" if target.is_empty() or busy() else "[E] " + str(target["label"])
	_update_camera()
	queue_redraw()


func _update_camera() -> void:
	var limit := (map.pixel_size() - VIEW.size).max(Vector2.ZERO)
	camera = (player.pos - VIEW.size / 2.0).clamp(Vector2.ZERO, limit).round()


## The closest thing the action button would use: {"kind", "label", ...} or empty.
func nearest() -> Dictionary:
	var best: Dictionary = {}
	var best_distance: float = Balance.INTERACT_RADIUS
	for employee in people:
		var distance: float = player.pos.distance_to(employee.pos)
		if distance < best_distance:
			best_distance = distance
			best = {"kind": "person", "person": employee,
				"label": Texts.t("office.prompt_talk", {"name": employee.info["name"]})}
	return best


func _unhandled_input(event: InputEvent) -> void:
	if busy() or not (event is InputEventKey) or event.echo or not event.pressed:
		return
	if event.is_action("pause"):
		_pause_menu()
	elif event.is_action("action"):
		interact(nearest())


func interact(target: Dictionary) -> void:
	if target.is_empty():
		return
	if target["kind"] == "person":
		var info: Dictionary = target["person"].info
		modal = Dialog.open(self, info["name"], str(info["role"]), [{"text": Texts.t("common.close")}])


func _pause_menu() -> void:
	modal = Dialog.open(self, Texts.t("office.pause_title"), "", [
		{"text": Texts.t("office.pause_resume")},
		{"text": Texts.t("office.pause_quit"), "call": func(): GameState.go("menu")},
	])


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var offset := VIEW.position - camera
	draw_set_transform(offset)
	var from := map.cell_of(camera)
	var to := map.cell_of(camera + VIEW.size) + Vector2i(1, 1)
	var visible_y := range(maxi(0, from.y - 1), mini(map.height, to.y + 1))
	var visible_x := range(maxi(0, from.x), mini(map.width, to.x))
	for y in visible_y:
		for x in visible_x:
			var cell := Vector2i(x, y)
			Art.draw_tile(self, map.grounds[cell], Vector2(cell * 32), level, (x * 7 + y * 3) % 8)
	var actors := _actors()
	var next_actor := 0
	for y in visible_y:
		for x in visible_x:
			var cell := Vector2i(x, y)
			if map.objects.has(cell):
				Art.draw_tile(self, map.objects[cell], Vector2(cell * 32), level, (x * 5 + y) % 8)
		# characters standing in this row are drawn over it and under the next one
		while next_actor < actors.size() and actors[next_actor]["y"] < (y + 1) * 32:
			var actor: Dictionary = actors[next_actor]
			Art.draw_character(self, actor["pos"] - Vector2(16, 22), actor["look"], actor["dir"], actor["frame"])
			next_actor += 1
	_draw_markers()
	draw_set_transform(Vector2.ZERO)


func _actors() -> Array:
	var actors: Array = [{"y": player.pos.y, "pos": player.pos, "look": Art.hero_look(),
		"dir": player.dir, "frame": player.frame()}]
	for employee in people:
		var sit: Vector2 = Vector2.ZERO if employee.walker else Vector2(0, 6)
		var bob: Vector2 = Vector2.ZERO if employee.walker else Vector2(0, employee.frame())
		actors.append({"y": employee.pos.y, "pos": employee.pos + sit + bob, "look": employee.look,
			"dir": employee.dir, "frame": employee.frame() if employee.walker else 0})
	actors.sort_custom(func(a, b): return a["y"] < b["y"])
	return actors


## Name tags over key characters.
func _draw_markers() -> void:
	var font := ThemeDB.fallback_font
	for employee in people:
		if employee.info["key"]:
			draw_string(font, employee.pos + Vector2(-60, -24), str(employee.info["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, 120, 8, UI.ACCENT)
