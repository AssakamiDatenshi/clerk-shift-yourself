extends Node
## The scene in the alley: art for every possible target and every look of the hero, the order
## of the shots, skipping at any moment, the time scale, the "blood" setting and the evening
## that goes on afterwards. Never touches the player's files.
## godot --headless --path . res://tests/check_cutscene.tscn --quit-after 40000
## godot --path . res://tests/check_cutscene.tscn --quit-after 20000 -- <folder>          pictures
## godot --path . res://tests/check_cutscene.tscn --quit-after 20000 -- <folder> sheets   faces only

const Reprisal := preload("res://scripts/reprisal.gd")
const Portrait := preload("res://scripts/cutscene_portrait.gd")
const Shops := preload("res://scripts/shops.gd")
const Staff := preload("res://scripts/staff.gd")
const Thieves := preload("res://scripts/thieves.gd")
const Suspicion := preload("res://scripts/suspicion.gd")
const Looks := preload("res://scripts/looks.gd")

const EXPRESSIONS := {"hero": ["calm", "smirk", "wild"], "victim": ["calm", "surprise", "fear"]}
const WITH_BACK := [3, 5, 6, 10, 11, 12, 13]

var failures := 0
var folder := ""
var settings: Dictionary


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		folder = args[0]
		DirAccess.make_dir_recursive_absolute(folder)
	Config.path = "user://agent_cutscene_settings.json"
	SaveManager.path = "user://agent_cutscene_run.json"
	Stats.path = "user://agent_cutscene_stats.json"
	_clean()
	Stats.data = Stats.defaults()
	Texts.load_language("ru")
	Effects.set_quality("high")   # the player's own choice was read at the start
	settings = JSON.parse_string(FileAccess.get_file_as_string(Reprisal.SETTINGS))
	GameState.new_run("Test")
	GameState.run["seed"] = 7
	if not folder.is_empty() and args.size() > 1:
		_sheets()
	elif not folder.is_empty():
		await _pictures()
	else:
		_art()
		_timing()
		await _targets()
		await _skipping()
		await _real_time()
		await _evening()
	_clean()
	print("check_cutscene: ", "OK" if failures == 0 else "%d FAILED" % failures)
	Sound.quit_game(0 if failures == 0 else 1)


func _clean() -> void:
	for path in [Config.path, SaveManager.path, Stats.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


## Every layer a face can ask for exists, for everybody on every floor and every hero.
func _art() -> void:
	var portraits: RefCounted = Portrait.new(settings["keys"])
	var looks: Array = []
	for level in GameState.positions.size():
		GameState.run["level"] = level
		for info in Staff.list(level):
			looks.append([info["id"], Art.person_look(info), "victim"])
		for suit in Looks.SUITS:
			for hair in 3:
				for glasses in 3:
					for care in [0, 2]:
						looks.append(["hero %s %d" % [suit, level], Art.hero_look({"suit": suit,
							"look": {"hair": hair, "glasses": glasses, "care": care}}), "hero"])
	var missing := {}
	for item: Array in looks:
		for expression: String in EXPRESSIONS[item[2]]:
			for layer: Array in portraits.layers(item[1], expression):
				var name: String = layer[0]
				if name.begins_with("hair_back/") and not WITH_BACK.has(int(item[1]["style"])):
					continue
				if portraits.part(name).is_empty():
					missing[name] = item[0]
	check(missing.is_empty(), "no picture: %s" % str(missing))
	for name in ["alley", "alley_glow", "wall", "wall_blur", "vignette", "puff", "face_splash", "axe", "axe_blade",
			"axe_hand", "splat/s0", "splat/s1", "splat/s2", "splat/s3", "shadow_raise", "shadow_strike", "shadow_stand",
			"shadow_victim"]:
		check(Art.texture("cutscene/" + name) != null, "no picture: " + name)
	for name in ["shadow_raise", "shadow_strike", "shadow_stand", "shadow_victim"]:
		var art = Art.find("cutscene/" + name)
		check(art != null and art.slice("head").size == Vector2(64, 54), "no head place: " + name)
	# the colours of a person really reach his face
	var look := Art.person_look(Staff.list(0)[0])
	var image: Image = portraits.compose(look, "calm")
	check(_count(image, look["shirt"]) > 100 and _count(image, look["skin"]) > 500, "the colours are not swapped")
	for key: String in settings["keys"]:
		if not key.begins_with("_"):
			check(_count(image, Color(str(settings["keys"][key]))) == 0, "a key colour is left: " + key)
	print("looks checked: ", looks.size())


func _count(image: Image, color: Color) -> int:
	var found := 0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.9 and pixel.r8 == color.r8 and pixel.g8 == color.g8 and pixel.b8 == color.b8:
				found += 1
	return found


func _timing() -> void:
	var total := float(settings["wide"]["seconds"]) + float(settings["axe"]["seconds"]) \
		+ float(settings["impact"]["seconds"]) + float(settings["reaction"]["face"]) \
		+ float(settings["reaction"]["shadow"])
	for cut in settings["faces"]["cuts"]:
		total += float(cut["seconds"])
	check(total >= 10.0 and total <= 15.0, "the scene lasts %.1f s" % total)
	var blow: Dictionary = settings["impact"]
	check(float(blow["at"]) + float(blow["freeze"]) + float(blow["slow"]) <= float(blow["seconds"]),
		"the slow motion does not fit into its shot")
	print("length: %.1f s" % total)


## Opens the scene on a holder of its own; "calls" counts how often it came back.
func _open(target: String, calls: Array) -> Control:
	var holder := Node.new()
	add_child(holder)
	var scene: Control = Reprisal.open(holder, func(): calls.append(1), target)
	scene.tree_exited.connect(holder.queue_free)
	return scene


## Several targets on every floor, run through by hand, with and without blood.
func _targets() -> void:
	var played := 0
	for level in GameState.positions.size():
		GameState.run["level"] = level
		GameState.run["suit"] = Looks.SUITS.keys()[level * 2]
		var all := Staff.list(level)
		var chosen: Array = all.filter(func(person): return person["key"])
		var thieves := Thieves.ids(level)
		chosen.append_array(all.filter(func(person): return thieves.has(person["id"])).slice(0, 1))
		chosen.append_array(all.filter(func(person): return not person["key"] and not thieves.has(person["id"]))
			.slice(0, 2))
		for i in chosen.size():
			var blood := (i + level) % 2 == 0
			Config.set_value("blood", blood)
			var calls: Array = []
			var scene := _open(chosen[i]["id"], calls)
			scene.set_process(false)
			var shots := {}
			var splashed := false
			var steps := 0
			while not scene.done and steps < 600:
				scene._advance(0.05)
				shots[scene.shot] = true
				splashed = splashed or not get_tree().get_nodes_in_group(Reprisal.BLOOD_GROUP).is_empty()
				if scene.shot == "reaction":
					var faces: Array = scene.find_children("*", "Sprite2D", true, false).filter(
						func(node): return node.has_meta("face") and not node.is_queued_for_deletion())
					check(not faces.is_empty() and faces[0].get_child_count() == (1 if blood else 0),
						"reaction: the splashes on the face")
				steps += 1
				if steps % 8 == 0:
					await _frames(1)
			check(shots.size() == 6, "%s: shots %s" % [chosen[i]["id"], str(shots.keys())])
			check(splashed == blood, "%s: blood %s but splashes %s" % [chosen[i]["id"], blood, splashed])
			check(calls.size() == 1, "%s: came back %d times" % [chosen[i]["id"], calls.size()])
			check(is_equal_approx(Engine.time_scale, 1.0), "%s: the time scale stays %f" % [chosen[i]["id"],
				Engine.time_scale])
			played += 1
			await _frames(2)
	# every suit of the hero
	for suit in Looks.SUITS:
		GameState.run["level"] = 2
		GameState.run["suit"] = suit
		var calls: Array = []
		var scene := _open(Staff.list(2)[0]["id"], calls)
		scene.set_process(false)
		for moment in 320:
			if not scene.done:
				scene._advance(0.05)
		check(calls.size() == 1, suit + ": the scene does not end")
		await _frames(2)
	# medium quality: no particles at all, the splashes stay
	Effects.set_quality("medium")
	var calls_medium: Array = []
	var plain := _open(Staff.list(2)[1]["id"], calls_medium)
	plain.set_process(false)
	for moment in 320:
		if not plain.done:
			plain._advance(0.05)
			check(plain.find_children("*", "CPUParticles2D", true, false).is_empty(), "particles on medium")
	check(calls_medium.size() == 1, "medium: the scene does not end")
	await _frames(2)
	Effects.set_quality("high")
	Config.set_value("blood", true)
	check(get_tree().get_nodes_in_group(Reprisal.BLOOD_GROUP).is_empty(), "splashes are left behind")
	print("targets played: ", played)


## The key at any moment, also in the freeze and in slow motion, and leaving the screen.
func _skipping() -> void:
	GameState.run["level"] = 1
	var strike := _strike_time()
	for base in [1.0, 3.0]:
		Engine.time_scale = base
		Sound.ambience("street")
		for moment in [0.5, 4.0, 9.0, strike - 0.05, strike + 0.05, strike + 0.5, 12.5, 13.8]:
			for key in [KEY_E, KEY_ESCAPE]:
				var calls: Array = []
				var scene := _open("", calls)
				scene.set_process(false)
				while scene.time < moment and not scene.done:
					scene._advance(0.05)
				await _key(key)
				check(scene == null or not is_instance_valid(scene) or scene.done, "no skip at %.2f" % moment)
				check(calls.size() == 1, "skip at %.2f: came back %d times" % [moment, calls.size()])
				check(is_equal_approx(Engine.time_scale, base), "skip at %.2f: time scale %f, not %f" % [moment,
					Engine.time_scale, base])
				check(Sound.current == "street", "skip at %.2f: the street is silent" % moment)
		# leaving the screen in the middle of the freeze
		var calls: Array = []
		var scene := _open("", calls)
		scene.set_process(false)
		while scene.time < strike + 0.05:
			scene._advance(0.05)
		check(Engine.time_scale < base * 0.5, "no freeze")
		scene.get_parent().get_parent().queue_free()
		await _frames(3)
		check(is_equal_approx(Engine.time_scale, base) and calls.is_empty(), "leaving the screen: time scale %f"
			% Engine.time_scale)
	# the first moment does not skip: it is the key that confirmed the target
	Engine.time_scale = 1.0
	var calls: Array = []
	var scene := _open("", calls)
	await _frames(1)
	if scene.time < float(settings["frame"]["deaf"]):
		await _key(KEY_E)
		check(is_instance_valid(scene) and not scene.done or scene.time >= float(settings["frame"]["deaf"]),
			"the first moment skips")
	if is_instance_valid(scene):
		scene.finish()
	Sound.ambience("")
	await _frames(2)


func _strike_time() -> float:
	var at := float(settings["wide"]["seconds"]) + float(settings["axe"]["seconds"])
	for cut in settings["faces"]["cuts"]:
		at += float(cut["seconds"])
	return at + float(settings["impact"]["at"])


## Left alone, the scene runs as long as the settings say, slow motion and all.
func _real_time() -> void:
	var calls: Array = []
	var started := Time.get_ticks_msec()
	var scene := _open("", calls)
	print("prepared in %d ms" % (Time.get_ticks_msec() - started))
	var slowest := 1.0
	var wanted: float = scene.length
	while calls.is_empty() and Time.get_ticks_msec() - started < 30000:
		slowest = minf(slowest, Engine.time_scale)
		await get_tree().process_frame
	var took := (Time.get_ticks_msec() - started) / 1000.0
	check(calls.size() == 1 and absf(took - wanted) < 1.5, "ran %.1f s instead of %.1f" % [took, wanted])
	check(slowest < 0.1 and is_equal_approx(Engine.time_scale, 1.0), "freeze %f, afterwards %f" % [slowest,
		Engine.time_scale])
	print("ran %.2f s of %.2f" % [took, wanted])
	await _frames(2)


## From the alley menu: the scene, then the same evening as before.
func _evening() -> void:
	GameState.run["level"] = 2
	var street: Node = load("res://scenes/night_street.tscn").instantiate()
	add_child(street)
	await _frames(5)
	var target: Dictionary = Suspicion.targets(2)[0]
	var suspicion: int = GameState.run["suspicion"]
	Shops._confirm(street, target)
	await _frames(5)
	await _key(KEY_S)
	await _key(KEY_E)
	check(street.busy() and street.modal.get_script() == Reprisal, "no scene in the alley")
	if street.busy() and street.modal.get_script() == Reprisal:
		var scene: Control = street.modal
		scene.set_process(false)
		for step in 320:
			if not scene.done:
				scene._advance(0.05)
		await _frames(3)
		check(not street.busy() and street.dim > 0.0, "the evening does not go on")
		check(street.toast.text == Texts.t("street.alley_done"), "no toast")
		check(street.visited.has("alley") and GameState.run["pending_kill"] == target["id"]
			and GameState.run["suspicion"] == suspicion and not GameState.run["dead"].has(target["id"]),
			"the scene changed the rules")
		var news: Array = Suspicion.resolve()
		check(not news.is_empty() and GameState.run["dead"].has(target["id"]), "no news in the morning")
	street.queue_free()
	await _frames(3)


# ---------------------------------------------------------------- pictures

func _save(image: Image, name: String) -> void:
	image.save_png(folder.path_join(name + ".png"))


## Contact sheets of the faces: every key person with his three expressions, ordinary people
## of every floor, the hero in every suit.
func _sheets() -> void:
	var portraits: RefCounted = Portrait.new(settings["keys"])
	var rows: Array = []
	for level in GameState.positions.size():
		GameState.run["level"] = level
		for info in Staff.list(level).slice(0, 2):
			rows.append(Art.person_look(info))
	_sheet(portraits, rows, EXPRESSIONS["victim"], 2, "faces_keys")
	rows = []
	for level in GameState.positions.size():
		GameState.run["level"] = level
		for info in Staff.list(level).slice(2, 4):
			rows.append(Art.person_look(info))
	_sheet(portraits, rows, EXPRESSIONS["victim"], 2, "faces_staff")
	rows = []
	var suits: Array = Looks.SUITS.keys()
	for i in 10:
		GameState.run["level"] = 4 if i == 9 else 1
		rows.append(Art.hero_look({"suit": suits[mini(i, 8)],
			"look": {"hair": i % 3, "glasses": (i / 3) % 3, "care": 2}}))
	_sheet(portraits, rows, EXPRESSIONS["hero"], 2, "faces_hero")


func _sheet(portraits: RefCounted, looks: Array, expressions: Array, columns: int, name: String) -> void:
	var size := Portrait.SIZE
	var count := expressions.size() + 1
	var sheet := Image.create_empty(size.x * count * columns, size.y * ceili(looks.size() / float(columns)),
		false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3a2448"))
	for i in looks.size():
		var corner := Vector2i((i % columns) * size.x * count, (i / columns) * size.y)
		var small: Image = Art.frames(looks[i]).get_frame_texture("idle_down", 0).get_image()
		small.convert(Image.FORMAT_RGBA8)
		small.resize(128, 128, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(small, Rect2i(0, 0, 128, 128), corner + Vector2i(0, 16))
		for e in expressions.size():
			var face: Image = portraits.compose(looks[i], expressions[e], Color("33e1ff"), -1)
			sheet.blend_rect(face, Rect2i(Vector2i.ZERO, size), corner + Vector2i(size.x * (e + 1), 0))
	_save(sheet, name)


## Every shot in a window, with blood and without.
func _pictures() -> void:
	var strike := _strike_time()
	var faces := float(settings["wide"]["seconds"])
	var moments: Array = [["01_wide", 0.9], ["02_wide_close", faces - 0.2]]
	var at := faces
	var i := 0
	for cut in settings["faces"]["cuts"]:
		moments.append(["03_face%d" % i, at + float(cut["seconds"]) - 0.12])
		at += float(cut["seconds"])
		i += 1
	moments.append_array([["04_axe_rise", at + 0.6], ["05_axe_glint", at + float(settings["axe"]["glint_at"]) + 0.2],
		["05_axe_up", at + 2.0], ["06_raise", strike - 0.25], ["07_flash", strike], ["08_freeze", strike + 0.1],
		["09_slow", strike + 0.6], ["10_after", strike + 1.15]])
	at = strike - float(settings["impact"]["at"]) + float(settings["impact"]["seconds"])
	moments.append_array([["11_face_start", at + 0.15], ["12_face", at + 1.3],
		["13_shadow", at + float(settings["reaction"]["face"]) + 0.35],
		["14_dark", at + float(settings["reaction"]["face"]) + 0.8]])
	for run in [["blood", true, 2, 0, "suit_navy"], ["clean", false, 4, 1, "suit_black"],
			["other", true, 0, 0, "suit_start"]]:
		GameState.run["level"] = run[2]
		GameState.run["suit"] = run[4]
		Config.set_value("blood", run[1])
		var calls: Array = []
		var scene := _open(Staff.list(run[2])[run[3]]["id"], calls)
		for moment: Array in moments:
			while calls.is_empty() and scene.time < float(moment[1]):
				await get_tree().process_frame
			if not calls.is_empty():
				break
			await RenderingServer.frame_post_draw
			_save(get_viewport().get_texture().get_image(), "%s_%s" % [run[0], moment[0]])
		while calls.is_empty():
			await get_tree().process_frame
		await _frames(2)
	# the settings window with the new line
	var holder := Control.new()
	add_child(holder)
	load("res://scripts/settings_menu.gd").open(holder, func(): pass, true)
	await _frames(30)
	await RenderingServer.frame_post_draw
	_save(get_viewport().get_texture().get_image(), "settings")
