extends Control
## The reprisal in the alley as a short scene of five shots over the street: the wide shot of
## the two on the wet asphalt, their faces, the red axe, the blow (a flash, a freeze, slow
## motion, shadows on the wall, pixel blood) and the face of the hero before the dark. A
## thriller of the eighties: no wounds and no body is shown. Black cinema bars and a dark
## edge all the time, no text, one key skips it. With the "blood" setting off the splashes
## are replaced by a white flash and black silhouettes. All values: data/cutscene.json.
## Pictures: assets/sprites/cutscene (tools/aseprite/make_cutscene.lua).
##
## The shots are painted in a 320x180 field; the camera shows it twice as large or closer.

const Staff := preload("res://scripts/staff.gd")
const ShopWindow := preload("res://scripts/shop_window.gd")
const DrawNode := preload("res://scripts/draw_node.gd")
const Portrait := preload("res://scripts/cutscene_portrait.gd")

const SETTINGS := "res://data/cutscene.json"
const SCREEN := Vector2(640, 360)
const FIELD := Vector2(320, 180)
const MAX_STEP := 0.1     # a hitch does not swallow a shot
const FEET := 150.0       # where the two stand in the wide shot
const WALKER_SCALE := 1.5 # their usual sprites, a little enlarged
const PINK := Color("ff3ea5")
const CYAN := Color("33e1ff")
const BLOOD := [Color("c8102e"), Color("8e0a24"), Color("ee2a3a")]
const BLOOD_GROUP := "cutscene_blood"
## Places of the splashes: on the wall (centre, size) and on the picture itself (screen).
const WALL_SPLATS := [[Vector2(236, 70), 1.0], [Vector2(262, 104), 0.75], [Vector2(196, 58), 0.6],
	[Vector2(282, 62), 0.5], [Vector2(214, 108), 0.5]]
const LENS_SPLATS := [[Vector2(556, 96), 2.0], [Vector2(78, 262), 2.0], [Vector2(420, 290), 1.0],
	[Vector2(150, 70), 1.0]]
const GLINT := "shader_type canvas_item;
uniform float sweep = -1.0;
uniform vec4 shine : source_color = vec4(1.0);
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 cell = (floor(UV * size) + 0.5) / size;
	float away = abs(cell.x * 0.75 + cell.y * 0.9 - sweep);
	float band = step(away, 0.03) + 0.45 * step(away, 0.085);
	COLOR = vec4(shine.rgb, texture(TEXTURE, UV).a * clamp(band, 0.0, 1.0));
}"

var time := 0.0           # seconds of real time since the start, slow motion or not
var length := 0.0
var done := false
var blood := true
var shot := ""            # "wide", "faces", "axe", "impact", "reaction", "shadow"
var settings: Dictionary
var _after: Callable
var _target := ""
var _looks: Dictionary = {}     # "hero" and "victim" -> look
var _faces: Dictionary = {}     # "hero calm" -> ImageTexture
var _shadows: Dictionary = {}   # name of the body picture -> ImageTexture with the head
var _portraits: RefCounted
var _events: Array = []         # [time, Callable], in order
var _next := 0
var _factor := 1.0              # what the scene itself does to the time scale
var _base := 1.0
var _ambience := ""
var _shot_start := 0.0
var _world: Node2D
var _stage: Node2D
var _lens: Node2D
var _flash: ColorRect
var _dark: ColorRect
var _flash_frames := 0
var _shake_left := 0.0
var _glint: ShaderMaterial
var _flickering: Array = []     # [node, own alpha]
var _rng := RandomNumberGenerator.new()
var _tilt := 0.0                # the slant of the camera in this shot, radians
var _words: Node2D              # sound words over the picture, in screen pixels
var _beat: Sprite2D             # the word that beats like a heart while the faces look


## Plays the scene over parent; after() is called when it ends or is skipped. The victim is
## the person planned for the night (run["pending_kill"]) unless another id is given.
static func open(parent: Node, after: Callable, target: String = "") -> Control:
	var scene: Control = load("res://scripts/reprisal.gd").new()
	scene._after = after
	scene._target = target
	ShopWindow.attach(parent, scene)
	return scene


func _ready() -> void:
	size = SCREEN
	mouse_filter = Control.MOUSE_FILTER_STOP
	settings = _load_settings()
	blood = bool(Config.get_value("blood"))
	_base = Engine.time_scale
	_rng.seed = 1984
	_portraits = Portrait.new(settings["keys"])
	_looks = _make_looks()
	_make_faces()
	_make_layers()
	_make_timeline()
	_ambience = Sound.current
	Sound.ambience("")
	Sound.hush()
	_advance(0.0)


# The finale (scripts/finale_scene.gd) turns the scene round through these three.
func _load_settings() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))


func _make_looks() -> Dictionary:
	return {"hero": Art.hero_look(), "victim": Art.person_look(_victim_info())}


func _faces_wanted() -> Dictionary:
	return {"hero": ["calm", "smirk", "wild"], "victim": ["calm", "surprise", "fear"]}


func _victim_info() -> Dictionary:
	var id: String = _target if not _target.is_empty() else str(GameState.run.get("pending_kill", ""))
	var info := Staff.find(id) if not id.is_empty() else {}
	if info.is_empty():
		info = Staff.alive(GameState.level())[0]
	_target = info["id"]
	return info


## Every face and shadow is put together before the scene starts, so no shot has to wait.
func _make_faces() -> void:
	var wanted := _faces_wanted()
	for who: String in wanted:
		var rim: Color = CYAN if who == "hero" else PINK
		var side := -1 if who == "hero" else 1
		for expression: String in wanted[who]:
			var image: Image = _portraits.compose(_looks[who], expression, rim, side)
			_faces[who + " " + expression] = ImageTexture.create_from_image(image)
	for body: String in ["shadow_raise", "shadow_strike", "shadow_stand", "shadow_victim"]:
		_shadows[body] = _shadow_texture("victim" if body == "shadow_victim" else "hero", body)


func _make_layers() -> void:
	_rect(self, Rect2(Vector2.ZERO, SCREEN), Color.BLACK)
	_world = Node2D.new()
	add_child(_world)
	_lens = Node2D.new()
	add_child(_lens)
	_words = Node2D.new()
	add_child(_words)
	var vignette := _sprite(self, "vignette", Vector2.ZERO, 2.0)
	vignette.modulate.a = float(settings["frame"]["vignette"])
	_flash = _rect(self, Rect2(Vector2.ZERO, SCREEN), Color.WHITE)
	_flash.hide()
	var bars := float(settings["frame"]["bars"])
	_rect(self, Rect2(0, 0, SCREEN.x, bars), Color.BLACK)
	_rect(self, Rect2(0, SCREEN.y - bars, SCREEN.x, bars), Color.BLACK)
	_dark = _rect(self, Rect2(Vector2.ZERO, SCREEN), Color.BLACK)


## The order of everything that happens, from the durations of the settings.
func _make_timeline() -> void:
	var at := 0.0
	_at(at, _wide)
	at += float(settings["wide"]["seconds"])
	for cut: Dictionary in settings["faces"]["cuts"]:
		_at(at, _face_cut.bind(cut))
		at += float(cut["seconds"])
	_at(at, _axe)
	at += float(settings["axe"]["seconds"])
	var blow: Dictionary = settings["impact"]
	var strike := at + float(blow["at"])
	_at(at, _impact)
	_at(strike - float(blow["swing"]), _swing)
	_at(strike, _strike)
	_at(strike + float(blow["freeze"]), _slow_motion)
	_at(strike + float(blow["freeze"]) + float(blow["slow"]), _slow.bind(1.0))
	at += float(blow["seconds"])
	var reaction: Dictionary = settings["reaction"]
	_at(at, _reaction)
	_at(at + float(reaction["face"]), _wall_shadow)
	at += float(reaction["face"]) + float(reaction["shadow"])
	length = at


func _at(moment: float, what: Callable) -> void:
	var index := _events.size()
	while index > 0 and float(_events[index - 1][0]) > moment:
		index -= 1
	_events.insert(index, [moment, what])


func _process(delta: float) -> void:
	if done:
		return
	# the clock of the shots runs in real time: delta comes slowed by the scene itself
	_advance(minf(delta / _factor, MAX_STEP))


func _advance(step: float) -> void:
	time += step
	if _flash_frames > 0 and step > 0.0:
		_flash_frames -= 1
		if _flash_frames == 0:
			_flash.hide()
	while _next < _events.size() and time >= float(_events[_next][0]):
		_next += 1
		(_events[_next - 1][1] as Callable).call()
	_shaking(step)
	_flicker()
	if _glint:
		_sweep()
	var fade_in := float(settings["frame"]["fade_in"])
	var fade_out := float(settings["reaction"]["fade"])
	_dark.color.a = maxf(1.0 - time / maxf(0.01, fade_in), (time - (length - fade_out)) / maxf(0.01, fade_out))
	_dark.color.a = clampf(_dark.color.a, 0.0, 1.0)
	if time >= length:
		finish()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if time >= float(settings["frame"]["deaf"]) and event.pressed and not event.echo \
			and (event.is_action("action") or event.is_action("pause")):
		finish()


func finish() -> void:
	if done:
		return
	done = true
	_slow(1.0)
	Sound.hush()
	Sound.ambience(_ambience)
	hide()
	queue_free()
	if _after.is_valid():
		_after.call()


## Leaving the screen in the middle of the scene must not leave the game slowed down.
func _exit_tree() -> void:
	_slow(1.0)


func _slow(factor: float) -> void:
	if is_equal_approx(factor, _factor):
		return
	_factor = maxf(0.01, factor)
	Engine.time_scale = _base * _factor


# ---------------------------------------------------------------- shot 1: the wide shot

func _wide() -> void:
	var own: Dictionary = settings["wide"]
	_street()
	var stop := float(own["stop"])
	_walker("hero", 56.0, 126.0, stop, "right", CYAN)
	_walker("victim", 270.0, 196.0, stop * 0.82, "left", PINK)
	_camera(own["zoom"], own["focus"], float(own["seconds"]))
	Sound.play("alley_steps")


## The empty alley of the first shot, with its lights and its rain.
func _street() -> void:
	_new_stage("wide")
	_sprite(_stage, "alley")
	if Effects.on("glow"):
		var glow := _additive(_sprite(_stage, "alley_glow"))
		_flickering.append([glow, 1.0])
	if Effects.on("particles"):
		DrawNode.make(_stage, _draw_ripples)
		_steam(_stage, Vector2(219, 153))
	if Effects.on("particles"):
		_rain(_stage)
		(_stage.get_child(-1) as Node2D).z_index = 1   # it falls in front of whoever comes


## One of the two with the sprite he has in the office and in the street, so he is known at
## once: walks to his place and stands there.
func _walker(who: String, from: float, to: float, seconds: float, way: String, rim: Color) -> void:
	var frames: SpriteFrames = Art.frames(_looks[who])
	var figure := Node2D.new()
	figure.position = Vector2(from, FEET)
	_stage.add_child(figure)
	DrawNode.make(figure, func(ci: CanvasItem):
		ci.draw_rect(Rect2(-11, -2, 22, 4), Color(0, 0, 0, 0.5))
		ci.draw_rect(Rect2(-7, -3, 14, 6), Color(0, 0, 0, 0.35)))
	var sprites: Array = []
	# the reflection in the wet asphalt, then the neon rims, then the figure itself
	var mirrored := _animated(figure, frames, Vector2(0, 0))
	mirrored.scale = Vector2(WALKER_SCALE, -0.7 * WALKER_SCALE)
	mirrored.modulate = Color(rim.lerp(Color.WHITE, 0.4), 0.2)
	sprites.append(mirrored)
	if Effects.on("lights"):
		var behind := -1.0 if way == "right" else 1.0
		var edge := _additive(_animated(figure, frames, Vector2(behind * 1.0, -0.5)))
		edge.modulate = Color(rim, 0.75)
		sprites.append(edge)
	var body := _animated(figure, frames, Vector2.ZERO)
	body.modulate = Color(0.7, 0.62, 0.86)
	sprites.append(body)
	for sprite: AnimatedSprite2D in sprites:
		sprite.play("walk_" + way)
	var tween := figure.create_tween()
	tween.tween_property(figure, "position:x", to, seconds)
	tween.tween_callback(func():
		for sprite: AnimatedSprite2D in sprites:
			sprite.play("idle_" + way))


func _animated(parent: Node, frames: SpriteFrames, at: Vector2) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.offset = Vector2(-16, -30)   # the feet of a 32x32 frame
	sprite.scale = Vector2(WALKER_SCALE, WALKER_SCALE)
	sprite.position = at
	parent.add_child(sprite)
	return sprite


## Short strips of neon that tremble on the wet ground.
func _draw_ripples(ci: CanvasItem) -> void:
	var tick := floorf(time * 6.0)
	for i in 26:
		var x := fposmod(i * 47.0 + sin(tick + i * 2.1) * 3.0, 190.0) + 66.0
		var y := 134.0 + fposmod(i * 11.0, 34.0)
		var color := PINK if x < 160.0 else CYAN
		ci.draw_rect(Rect2(roundf(x), roundf(y), 3 + i % 6, 1), Color(color, 0.12 + 0.1 * float(int(tick + i) % 3)))


# ---------------------------------------------------------------- shot 2: the faces

func _face_cut(cut: Dictionary) -> void:
	var own: Dictionary = settings["faces"]
	var who: String = cut["who"]
	var first := shot != "faces"
	_new_stage("faces")
	var wall := _sprite(_stage, "wall_blur")
	wall.modulate = Color(0.7, 0.95, 1.1) if who == "hero" else Color(1.1, 0.8, 1.0) if who == "victim" \
		else Color.WHITE
	if Effects.on("particles"):
		_rain(_stage)
	_speed_lines("speed_radial")
	var times := float(own["pair_scale"] if who == "pair" else own["close_scale"])
	var focus := Vector2(160, 90)
	if who == "pair":
		_face("hero", cut["hero"], Vector2(78, 31), times)
		_face("victim", cut["victim"], Vector2(242, 31), times)
		# the cut between them: a black slanted strip with a neon edge on each side
		DrawNode.make(_stage, func(ci: CanvasItem):
			ci.draw_colored_polygon(PackedVector2Array([Vector2(166, 0), Vector2(176, 0), Vector2(154, 180),
				Vector2(144, 180)]), Color("07040c"))
			ci.draw_line(Vector2(165.5, 0), Vector2(143.5, 180), Color(CYAN, 0.8), 1.0)
			ci.draw_line(Vector2(176.5, 0), Vector2(154.5, 180), Color(PINK, 0.8), 1.0))
	else:
		var x := 146.0 if who == "hero" else 174.0
		var face := _face(who, cut[who], Vector2(x, -18), times)
		if cut.has("then"):
			var tween := face.create_tween()
			tween.tween_interval(float(cut["after"]))
			tween.tween_callback(func(): face.texture = _faces[who + " " + str(cut["then"])])
			# the face starts back as the feeling changes
			if str(cut["then"]) != "smirk":
				tween.tween_property(face, "position", face.position + Vector2(5, -3), 0.07)
				tween.tween_property(face, "position", face.position + Vector2(3, 0), 0.2)
		focus = Vector2(150 if who == "hero" else 170, 78)
	_camera(own["zoom"], [[160, 90], [focus.x, focus.y]], float(cut["seconds"]))
	if who == "victim":
		_beat = _word("sfx_badump", Vector2(160, 290), 0.12)
	else:
		_beat = _word("sfx_badump", Vector2(480, 76), -0.18)
	if first:
		Sound.play("breath")


## A portrait with the middle of its top edge at "top".
func _face(who: String, expression: String, top: Vector2, times: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _faces[who + " " + expression]
	sprite.centered = false
	sprite.scale = Vector2(times, times)
	sprite.position = top - Vector2(Portrait.SIZE.x * times / 2.0, 0)
	sprite.set_meta("face", who + " " + expression)
	_stage.add_child(sprite)
	return sprite


# ---------------------------------------------------------------- shot 3: the axe

func _axe() -> void:
	var own: Dictionary = settings["axe"]
	_new_stage("axe")
	var wall := _sprite(_stage, "wall_blur")
	var dim := float(own["backdrop"])
	wall.modulate = Color(dim, dim * 0.8, dim)
	var axe := Node2D.new()
	axe.position = Vector2(70, 176)
	_stage.add_child(axe)
	_sprite(axe, "axe")
	var hand := Sprite2D.new()
	hand.centered = false
	hand.texture = _hand()
	axe.add_child(hand)
	var steel := _sprite(axe, "axe_blade")
	var shader := Shader.new()
	shader.code = GLINT
	_glint = ShaderMaterial.new()
	_glint.shader = shader
	steel.material = _glint
	var tween := axe.create_tween()
	tween.tween_property(axe, "position:y", 14.0, float(own["rise"])).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(axe, "position:y", 11.0, maxf(0.1, float(own["seconds"]) - float(own["rise"])))
	_camera(own["zoom"], [[160, 90], [172, 82]], float(own["seconds"]))
	_sweep()
	Sound.play("tension")
	var shing := create_tween()
	shing.tween_interval(float(own["glint_at"]))
	shing.tween_callback(func():
		if shot == "axe":
			_word("sfx_shing", Vector2(470, 96), -0.22))


## The hand on the handle, in the sleeve and the skin of the hero.
func _hand() -> ImageTexture:
	var picture := Art.need(picture_name("axe_hand"))
	return ImageTexture.create_from_image(_portraits.hand(_looks["hero"], picture.get_image()))


## The light that runs along the blade: pink, then once more in cyan.
func _sweep() -> void:
	if shot != "axe":
		return
	var own: Dictionary = settings["axe"]
	var run := float(own["glint_seconds"])
	var passed := time - _shot_start - float(own["glint_at"])
	var second := passed - run - float(own["glint_again"])
	var colour := Color("ff9ad2")
	if second >= 0.0:
		passed = second
		colour = Color("d6fbff")
	_glint.set_shader_parameter("shine", colour)
	_glint.set_shader_parameter("sweep", lerpf(0.0, 1.8, passed / run) if passed >= 0.0 and passed <= run else -1.0)


# ---------------------------------------------------------------- shot 4: the blow

func _impact() -> void:
	var own: Dictionary = settings["impact"]
	_new_stage("impact")
	_sprite(_stage, "wall").name = "Wall"
	var white := _rect(_stage, Rect2(Vector2(-20, -20), FIELD + Vector2(40, 40)), Color("f4eef8"))
	white.name = "White"
	white.hide()
	var splats := Node2D.new()
	splats.name = "Splats"
	_stage.add_child(splats)
	_shadow("shadow_victim", Vector2(166, 26)).name = "Victim"
	var hero := _shadow("shadow_raise", Vector2(36, 34))
	hero.name = "Hero"
	var tween := hero.create_tween()
	tween.tween_property(hero, "position", hero.position + Vector2(-5, -5),
		maxf(0.05, float(own["at"]) - float(own["swing"])))
	_camera(own["zoom"], [[160, 90], [172, 90]], float(own["at"]) + 0.1)


## The shadow of one of the two with his own head.
func _shadow(body: String, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.position = at
	sprite.texture = _shadows[body]
	sprite.modulate.a = 0.86 if blood else 1.0
	_stage.add_child(sprite)
	return sprite


func _shadow_texture(who: String, body: String) -> Texture2D:
	var art = Art.sprite(picture_name(body))
	if not art:
		return Art.error_texture()
	var image: Image = art.texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var place := Rect2i(art.slice("head"))
	return ImageTexture.create_from_image(_portraits.shadow(_looks[who], image, place))


func _swing() -> void:
	var hero: Sprite2D = _stage.get_node_or_null("Hero")
	if hero:
		hero.texture = _shadows["shadow_strike"]
		var tween := hero.create_tween()
		tween.tween_property(hero, "position", Vector2(56, 22), float(settings["impact"]["swing"])) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_speed_lines("speed_side")
		_word("sfx_whoosh", Vector2(190, 84), -0.12)
	Sound.play("swing")


## The blow itself: nothing of it is seen but the flash, then the splashes or the silhouettes.
func _strike() -> void:
	var own: Dictionary = settings["impact"]
	Sound.hush()
	Sound.play("hit")
	_flash_now(int(own["flash_frames"]))
	_slow(float(own["freeze_scale"]))
	if Effects.on("shake"):
		_shake_left = float(own["shake_seconds"])
	if shot != "impact":
		return
	for word in _words.get_children():
		word.queue_free()
	_word("sfx_krak", Vector2(330, 150), 0.1, 1.0)
	if not blood:
		(_stage.get_node("White") as ColorRect).show()
		for who in ["Hero", "Victim"]:
			(_stage.get_node(who) as Sprite2D).modulate.a = 1.0
		return
	var splats: Node2D = _stage.get_node("Splats")
	for i in mini(int(own["splats"]), WALL_SPLATS.size()):
		var spot: Array = WALL_SPLATS[i]
		_splat(splats, i, spot[0], spot[1])
	for i in mini(int(own["lens"]), LENS_SPLATS.size()):
		var spot: Array = LENS_SPLATS[i]
		var drop := _splat(_lens, i + 2, spot[0], spot[1])
		# it creeps down the glass
		drop.create_tween().tween_property(drop, "position:y", drop.position.y + 7.0, 1.2)
	if Effects.on("particles"):
		_spray(_stage, Vector2(214, 74), int(own["drops"]), Vector2(-0.8, -0.6), 170.0)
		_spray(_stage, Vector2(226, 78), int(own["drops"]) / 3, Vector2(0.5, -0.9), 120.0)


func _splat(parent: Node, number: int, centre: Vector2, times: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.need("cutscene/splat/s%d" % (number % 4))
	sprite.position = centre
	sprite.scale = Vector2(times, times)
	sprite.add_to_group(BLOOD_GROUP)
	parent.add_child(sprite)
	return sprite


## Square drops of blood thrown from one point.
func _spray(parent: Node, at: Vector2, amount: int, way: Vector2, speed: float) -> void:
	if amount <= 0:
		return
	var drops := _particles(parent, at, amount, 1.6)
	drops.one_shot = true
	drops.explosiveness = 0.96
	drops.preprocess = 0.14     # already in the air when the picture freezes
	drops.direction = way
	drops.spread = 55.0
	drops.gravity = Vector2(0, 220)
	drops.initial_velocity_min = speed * 0.25
	drops.initial_velocity_max = speed
	drops.scale_amount_min = 1.0
	drops.scale_amount_max = 2.4
	var shades := Gradient.new()
	shades.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	shades.colors = PackedColorArray(BLOOD)
	drops.color_initial_ramp = shades
	drops.texture = _dot(Vector2i(2, 2))
	drops.add_to_group(BLOOD_GROUP)
	drops.emitting = true


func _slow_motion() -> void:
	var own: Dictionary = settings["impact"]
	_slow(float(own["slow_scale"]))
	if shot != "impact":
		return
	# only the shadow tells what became of him: it sinks out of the picture
	var victim: Sprite2D = _stage.get_node("Victim")
	var seconds := float(own["slow"]) * float(own["slow_scale"]) + 0.2
	var tween := victim.create_tween()
	tween.tween_property(victim, "position", victim.position + Vector2(26, 150), seconds) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_camera(own["zoom"], [[172, 90], [160, 94]], seconds)


# ---------------------------------------------------------------- shot 5: afterwards

func _reaction() -> void:
	var own: Dictionary = settings["reaction"]
	_slow(1.0)
	_new_stage("reaction")
	for child in _lens.get_children():
		child.free()
	var wall := _sprite(_stage, "wall_blur")
	wall.modulate = Color(1.0, 0.55, 0.75) if blood else Color(0.75, 0.85, 1.0)
	var face := _face("hero", str(own.get("expression", "wild")), Vector2(160, -22), float(own["face_scale"]))
	if blood:
		var splash := _sprite(face, "face_splash")
		splash.add_to_group(BLOOD_GROUP)
	else:
		var white := _rect(_stage, Rect2(Vector2(-20, -20), FIELD + Vector2(40, 40)), Color("f4eef8"))
		_stage.move_child(white, face.get_index())
		face.modulate = Color(0, 0, 0)
		var tween := face.create_tween()
		tween.tween_interval(float(own["silhouette"]))
		tween.tween_callback(white.hide)
		tween.tween_callback(func(): face.modulate = Color.WHITE)
		_flash_now(int(settings["impact"]["flash_frames"]))
	_camera(own["zoom"], [[160, 90], [160, 72]], float(own["face"]))


func _wall_shadow() -> void:
	var own: Dictionary = settings["reaction"]
	_new_stage("shadow")
	var wall := _sprite(_stage, "wall")
	wall.modulate = Color(0.85, 0.75, 0.85)
	var hero := _shadow("shadow_stand", Vector2(86, 14))
	_flickering.append([hero, hero.modulate.a])
	_flickering.append([wall, 1.0])
	_camera([1.12, 1.0], [[160, 80], [160, 90]], float(own["shadow"]))


# ---------------------------------------------------------------- the camera and the tools

func _new_stage(name_of_shot: String) -> void:
	if _stage:
		_stage.hide()
		_stage.queue_free()
	shot = name_of_shot
	_shot_start = time
	_glint = null
	_flickering = []
	_stage = Node2D.new()
	_world.add_child(_stage)
	_tilt = float((_style("tilt") as Dictionary).get(name_of_shot, 0.0))
	_beat = null
	for word in _words.get_children():
		word.queue_free()
	_aim(1.0, FIELD / 2.0)


## A smooth move of the camera: zooms [from, to], focuses [[x, y], [x, y]].
func _camera(zooms: Array, focuses: Array, seconds: float) -> void:
	var from := Vector2(focuses[0][0], focuses[0][1])
	var to := Vector2(focuses[1][0], focuses[1][1])
	var near := float(zooms[0])
	var far := float(zooms[1])
	if _stage.has_meta("camera"):
		(_stage.get_meta("camera") as Tween).kill()
		near = _stage.scale.x / 2.0
	_aim(near, from)
	var tween := _stage.create_tween()
	tween.tween_method(func(way: float): _aim(lerpf(near, far, way), from.lerp(to, way)), 0.0, 1.0,
		maxf(0.05, seconds)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage.set_meta("camera", tween)


## Shows the field closer; the view never leaves the picture, even slanted.
func _aim(zoom: float, focus: Vector2) -> void:
	zoom = maxf(maxf(1.0, zoom), cos(_tilt) + SCREEN.x / SCREEN.y * sin(absf(_tilt)) * 0.62)
	var half := FIELD / 2.0 / zoom
	focus = focus.clamp(half, FIELD - half)
	_stage.scale = Vector2(2, 2) * zoom
	_stage.position = (SCREEN / 2.0 - focus * zoom * 2.0).round()


func _style(key: String) -> Variant:
	var style: Dictionary = settings.get("style", {})
	return style.get(key, {} if key == "tilt" else null)


## Lines that rush out of the middle or across the shot, flickering between two frames.
func _speed_lines(picture: String) -> void:
	var strength: Variant = _style("speed")
	var art: RefCounted = Art.sprite("cutscene/v2/" + picture)
	if strength == null or float(strength) <= 0.0 or not art:
		return
	var frames := SpriteFrames.new()
	for i in int(art.frames):
		frames.add_frame("default", art.frame_texture(i))
	frames.set_animation_speed("default", 14.0)
	var lines := AnimatedSprite2D.new()
	lines.sprite_frames = frames
	lines.centered = false
	lines.modulate.a = float(strength)
	_additive(lines)
	_stage.add_child(lines)
	lines.play()


## A sound word that jumps out over the picture at a screen point, slanted by "turn".
func _word(picture: String, at: Vector2, turn: float, times: float = 0.8) -> Sprite2D:
	var art: RefCounted = Art.sprite("cutscene/v2/" + picture)
	if not _style("words") or not art:
		return null
	var word := Sprite2D.new()
	word.texture = art.frame_texture()
	word.position = at
	word.rotation = turn
	word.set_meta("size", times)
	word.set_meta("born", time)
	_words.add_child(word)
	var pop := float(_style("word_pop"))
	word.scale = Vector2.ONE * times * 2.2
	word.modulate.a = 0.0
	var tween := word.create_tween()
	tween.tween_property(word, "scale", Vector2.ONE * times, pop).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(word, "modulate:a", 1.0, pop * 0.5)
	return word


## The heartbeat of BA-DUMP: two quick swells every beat.
func _beating() -> void:
	if not is_instance_valid(_beat) or time - float(_beat.get_meta("born")) < float(_style("word_pop")) + 0.02:
		return
	var phase := fmod((time - _shot_start) * float(_style("beat")), 1.0)
	var swell := 0.12 if phase < 0.12 else 0.07 if phase > 0.22 and phase < 0.32 else 0.0
	_beat.scale = Vector2.ONE * float(_beat.get_meta("size")) * (1.0 + swell)


func _flash_now(frames: int) -> void:
	_flash.color = Color(1, 1, 1, 1.0 if Effects.on("flash") else float(settings["soft_flash"]))
	_flash.show()
	_flash_frames = maxi(1, frames)


func _shaking(step: float) -> void:
	# the slant turns the picture round the middle of the screen
	var middle := SCREEN / 2.0
	_world.rotation = _tilt
	var still := middle - middle.rotated(_tilt)
	_beating()
	if _shake_left <= 0.0:
		_world.position = still
		_words.position = Vector2.ZERO
		return
	_shake_left -= step
	var own: Dictionary = settings["impact"]
	var power := float(own["shake"]) * clampf(_shake_left / maxf(0.01, float(own["shake_seconds"])), 0.0, 1.0)
	_world.position = still + (Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * power).round()
	_words.position = (Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * power * 0.5).round()


## Neon and lamps that cannot make up their minds ("flicker" effect).
func _flicker() -> void:
	if not Effects.on("flicker"):
		return
	var light := 0.9 + 0.1 * sin(time * 23.0) * sin(time * 7.0)
	if fmod(time, 1.7) > 1.55 and fmod(time, 0.09) > 0.05:
		light = 0.45
	for item: Array in _flickering:
		(item[0] as CanvasItem).self_modulate.a = float(item[1]) * light


func _rect(parent: Node, area: Rect2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = area.position
	rect.size = area.size
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


## The picture of the second look if there is one (art_src/cutscene/v2), else of the first.
static func picture_name(picture: String) -> String:
	return "cutscene/v2/" + picture if Art.texture("cutscene/v2/" + picture) else "cutscene/" + picture


func _sprite(parent: Node, picture: String, at: Vector2 = Vector2.ZERO, times: float = 1.0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.need(picture_name(picture))
	sprite.centered = false
	sprite.position = at
	sprite.scale = Vector2(times, times)
	parent.add_child(sprite)
	return sprite


func _additive(item: CanvasItem) -> CanvasItem:
	var material_add := CanvasItemMaterial.new()
	material_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	item.material = material_add
	return item


func _dot(of: Vector2i) -> ImageTexture:
	var image := Image.create_empty(of.x, of.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)


func _particles(parent: Node, at: Vector2, amount: int, lifetime: float) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.emitting = false
	particles.amount = maxi(1, amount)
	particles.lifetime = lifetime
	particles.position = at
	particles.use_fixed_seed = true
	particles.seed = 1984 + int(at.x)
	parent.add_child(particles)
	return particles


func _rain(parent: Node) -> void:
	var rain := _particles(parent, Vector2(170, -6), int(settings["particles"]["rain"]), 0.75)
	rain.texture = _dot(Vector2i(1, 6))
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(180, 4)
	rain.direction = Vector2(-0.12, 1)
	rain.spread = 0.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 230.0
	rain.initial_velocity_max = 290.0
	rain.particle_flag_align_y = false
	rain.color = Color(0.72, 0.78, 1.0, 0.24)
	rain.preprocess = 1.0
	rain.emitting = true


## Steam from a grate in the ground.
func _steam(parent: Node, at: Vector2) -> void:
	var steam := _particles(parent, at, int(settings["particles"]["steam"]), 2.4)
	steam.texture = Art.need("cutscene/puff")
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	steam.emission_rect_extents = Vector2(11, 1)
	steam.direction = Vector2(-0.15, -1)
	steam.spread = 14.0
	steam.gravity = Vector2(-3, -5)
	steam.initial_velocity_min = 9.0
	steam.initial_velocity_max = 22.0
	steam.scale_amount_min = 0.8
	steam.scale_amount_max = 2.6
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(0.92, 0.9, 1.0, 0.0), Color(0.92, 0.9, 1.0, 0.2),
		Color(0.92, 0.9, 1.0, 0.0)])
	steam.color_ramp = fade
	steam.preprocess = 2.0
	steam.emitting = true
