extends Node
## Characters, watches and shops. Headless: checks only. Windowed with a folder after "--":
## also saves contact sheets and shop screens there.
## godot --path . res://tests/check_characters.tscn --quit-after 20000 -- <folder>

const WatchFace := preload("res://scripts/watch_face.gd")
const Staff := preload("res://scripts/staff.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const FILES := ["user://agent_characters_settings.json", "user://agent_characters_run.json",
	"user://agent_characters_stats.json"]

var folder := ""
var failures := 0


func _ready() -> void:
	Config.path = FILES[0]
	SaveManager.path = FILES[1]
	Stats.path = FILES[2]
	Stats.load_stats()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		folder = args[0]
	GameState.new_run("Артур")
	_check_looks()
	await _check_shops()
	if folder != "":
		await _sheet("hero.png", Vector2i(660, 520), _draw_hero)
		await _sheet("staff.png", Vector2i(660, 700), _draw_staff)
		await _sheet("watches.png", Vector2i(420, 380), _draw_watches)
		await _office_shots()
	for path in FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("check_characters: ", "OK" if failures == 0 else "%d FAILURES" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func check(condition: bool, text: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + text)


func _check_looks() -> void:
	var seen := {}
	for model in Balance.SUITS:
		var look: Dictionary = Art.hero_look({"suit": model["id"]})
		var key := _pixels(look, "idle_down")
		check(not seen.has(key), "suit looks like another: " + model["id"])
		seen[key] = true
	for model in Balance.WATCHES:
		var look: Dictionary = Art.hero_look({"watch": model["id"]})
		for anim in ["idle_down", "walk_left", "carry_down"]:
			var key := _pixels(look, anim)
			check(not seen.has(key), "watch not seen on the wrist: %s %s" % [model["id"], anim])
			seen[key] = true
	for level in 5:
		GameState.run["level"] = level
		var pictures := {}
		for person in Staff.list(level):
			var look: Dictionary = Art.person_look(person)
			var key := _pixels(look, "idle_down")
			check(not pictures.has(key), "twins on floor %d: %s" % [level + 1, person["id"]])
			pictures[key] = true
			Art.frames(look)
	GameState.run["level"] = 0
	Art.frames(Art.assistant_look())


## All frames of one animation of a look, as the game shows it.
func _pixels(look: Dictionary, anim: String) -> String:
	var frames := Art.frames(look)
	var result := ""
	for i in frames.get_frame_count(anim):
		result += frames.get_frame_texture(anim, i).get_image().get_data().hex_encode()
	return result


## The hero and the staff where they are really seen.
func _office_shots() -> void:
	for level in [0, 3]:
		GameState.new_run("Артур")
		GameState.run["level"] = level
		GameState.run["watch"] = "watch_digital" if level == 0 else "watch_gold"
		GameState.run["watches"] = [GameState.run["watch"]]
		GameState.run["suit"] = "suit_start" if level == 0 else "suit_burgundy"
		var office: Node = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await _shot("office_%d.png" % level)
		office.queue_free()
		await get_tree().process_frame


func _menu(window: Node) -> Node:
	return window.find_children("*", "VBoxContainer", true, false)[0]


func _shot(file: String) -> void:
	if folder == "":
		return
	for _i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(file))


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame


## Every place opens, buys with its first option, closes with Esc and flips with the arrows.
func _check_shops() -> void:
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await get_tree().process_frame
	for language in ["ru", "en"]:
		Texts.load_language(language)
		for place in street.PLACES:
			var id: String = place[0]
			GameState.new_run("Артур" if language == "ru" else "Arthur")
			GameState.run["level"] = 2
			GameState.run["money"] = 100000 if id != "atelier" else 300
			street.visited = []
			street.pos.x = place[1]
			street.dim = 0.0
			street.enter(id)
			check(street.busy(), "nothing opens: " + id)
			if not street.busy():
				continue
			await _shot("shop_%s_%s.png" % [id, language])
			await _key(KEY_ESCAPE)
			check(not street.busy(), "Esc does not close " + id)
			street.enter(id)
			await get_tree().process_frame
			if id in ["watch", "atelier"]:
				var window: Node = street.modal
				var first: int = window.picked
				await _key(KEY_D)
				check(window.picked != first, "no flipping: " + id)
				await _key(KEY_LEFT)
				check(window.picked == first, "no flipping back: " + id)
				await _key(KEY_D)
				await _key(KEY_D)
				await _shot("shop_%s_flip_%s.png" % [id, language])
				await _key(KEY_A)
				await _key(KEY_A)
			if id == "home":
				street.modal.queue_free()
				await get_tree().process_frame
				continue
			await _key(KEY_E)
			if id == "alley" and street.busy():
				_menu(street.modal).index = 1
				await _shot("shop_alley_confirm_%s.png" % language)
				_menu(street.modal).choose()
				await get_tree().process_frame
				street.modal.finish()   # the scene in the alley
			await get_tree().process_frame
			if street.busy() and street.modal.has_meta("confirm"):   # every purchase asks first
				check(_menu(street.modal).index == 0, "yes is selected first: " + id)
				_menu(street.modal).index = 1
				_menu(street.modal).choose()
				await get_tree().process_frame
			check(street.visited.has(id), "nothing bought: " + id)
			if id == "pharmacy":   # it stays open for the other medicines
				await _key(KEY_ESCAPE)
			check(not street.busy(), "window stays after buying: " + id)
			street.dim = 0.0
	_check_hint_widths(street)
	# no money at all: the window must still be left with one key
	Texts.load_language("ru")
	GameState.new_run("Артур")
	for id in ["watch", "atelier"]:
		street.visited = []
		street.modal = load("res://scripts/shops.gd").open(street, id)
		await _shot("shop_%s_poor.png" % id)
		_menu(street.modal).choose()
		await get_tree().process_frame
		check(not street.busy() and street.visited.is_empty(), "poor hero stuck in " + id)
	GameState.run["level"] = 4
	GameState.run["money"] = 100000
	GameState.run["car"] = 2
	for id in ["watch", "cars", "barber"]:
		street.modal = load("res://scripts/shops.gd").open(street, id)
		await _shot("shop_%s_top.png" % id)
		street.modal.queue_free()
		await get_tree().process_frame
	street.queue_free()
	await get_tree().process_frame
	GameState.new_run("Артур")


## The two lines of the shop hint fit their plate on every position in both languages.
func _check_hint_widths(street: Node) -> void:
	for language in ["ru", "en"]:
		Texts.load_language(language)
		for level in 5:
			for owned in [false, true]:
				GameState.new_run("Test")
				GameState.run["level"] = level
				if owned:
					GameState.run["watch"] = "watch_calculator"
					GameState.run["suit"] = "suit_burgundy"
				for id in ["watch", "atelier"]:
					var window: Control = load("res://scripts/shops.gd").open(street, id)
					for line in window._need_lines():
						check(Art.text_width(line) <= 580.0, "hint too wide: " + line)
					window.free()
	Texts.load_language("ru")


## Renders a drawing of any size into a PNG.
func _sheet(file: String, size: Vector2i, drawing: Callable) -> void:
	var view := SubViewport.new()
	view.size = size
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	DrawNode.make(view, drawing)
	for _i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(folder.path_join(file))
	view.queue_free()


func _person(ci: CanvasItem, at: Vector2, look: Dictionary, anim: String, frame: int = 0, scale: int = 2) -> void:
	var all := Art.frames(look)
	ci.draw_texture_rect(Art.shadow_texture(), Rect2(at + Vector2(5, 27) * scale, Vector2(22, 8) * scale), false)
	ci.draw_texture_rect(all.get_frame_texture(anim, frame), Rect2(at, Vector2(32, 32) * scale), false)


func _draw_hero(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, 660, 260), Art.color(0, "floor"))
	ci.draw_rect(Rect2(0, 260, 660, 260), Art.color(4, "floor"))
	GameState.run["level"] = 2
	var anims := ["idle_down", "walk_left", "carry_down", "idle_up"]
	for i in Balance.SUITS.size():
		var watch: String = "" if i == 0 else Balance.WATCHES[(i - 1) % 7]["id"]
		var look: Dictionary = Art.hero_look({"suit": Balance.SUITS[i]["id"], "watch": watch})
		for row in anims.size():
			_person(ci, Vector2(6 + i * 72, 4 + row * 64), look, anims[row])
	# watches on the wrist, three times larger
	for i in Balance.WATCHES.size():
		var look: Dictionary = Art.hero_look({"suit": "suit_navy", "watch": Balance.WATCHES[i]["id"]})
		_person(ci, Vector2(4 + i * 93, 262), look, "idle_down", 0, 3)
	for i in 3:
		var look: Dictionary = Art.hero_look({"look": {"hair": i, "glasses": i, "care": i}})
		_person(ci, Vector2(6 + i * 72, 372), look, "idle_down")
		_person(ci, Vector2(6 + i * 72, 440), look, "walk_right")
	GameState.run["level"] = 0
	_person(ci, Vector2(240, 360), Art.hero_look(), "idle_down", 0, 4)
	_person(ci, Vector2(380, 360), Art.hero_look(), "desk", 0, 4)
	GameState.run["level"] = 4
	GameState.run["car"] = 3
	_person(ci, Vector2(510, 360), Art.hero_look({"suit": "suit_black", "watch": "watch_gold",
		"look": {"hair": 2, "glasses": 2, "care": 2}}), "idle_down", 0, 4)
	GameState.run["car"] = 0
	GameState.run["level"] = 0


func _draw_staff(ci: CanvasItem) -> void:
	for level in 5:
		GameState.run["level"] = level
		ci.draw_rect(Rect2(0, level * 140, 660, 140), Art.color(level, "floor" if level < 2 else "carpet"))
		var people := Staff.list(level)
		for i in people.size():
			var look: Dictionary = Art.person_look(people[i])
			_person(ci, Vector2(2 + i * 65, level * 140 + 2), look, "idle_down")
			_person(ci, Vector2(2 + i * 65, level * 140 + 70), look, "desk", 3 if look.get("desk") == 5 else 0)
	GameState.run["level"] = 0


func _draw_watches(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, 420, 380), Color("12101c"))
	GameState.run["level"] = 2
	var ids := [""]
	for model in Balance.WATCHES:
		ids.append(model["id"])
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	for i in ids.size():
		WatchFace.draw(ci, Rect2(Vector2(4, 1 + i * 23), WatchFace.SIZE), ids[i], 605, 0.88)
		WatchFace.draw(ci, Rect2(Vector2(108, 1 + i * 23), WatchFace.SIZE), ids[i], 827, 0.47)
	ci.draw_set_transform(Vector2.ZERO)
	GameState.run["level"] = 0
