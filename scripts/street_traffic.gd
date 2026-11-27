extends RefCounted
## The evening traffic: a fixed pool of cars on two lanes and the traffic lights of the
## zebras. Cars follow each other, stop at red lights and for people on a zebra, honk and
## drive with their lights on. A car that leaves the neighbourhood of the camera is used
## again on the other side, always out of sight.

const Map := preload("res://scripts/street_map.gd")
const DrawNode := preload("res://scripts/draw_node.gd")

const GREEN := 0
const YELLOW := 1
const RED := 2
const GREEN_SECONDS := 7.0
const YELLOW_SECONDS := 1.4
const RED_SECONDS := 7.0
const CYCLE := GREEN_SECONDS + YELLOW_SECONDS + RED_SECONDS
const ACCEL := 55.0
const BRAKE := 70.0            # the braking a driver plans with, px/s2
const CRUISE := Vector2(60, 105)
const GAP := 10.0              # between a car and the one in front
const LINE_GAP := 5.0          # between the stop line and the zebra
const BEFORE := 200.0          # cars live this far left of the camera
const AFTER := 520.0           # and this far right of its left edge
const SPAWN_CLEAR := 90.0      # no car appears closer than this to a stop line ahead of it
const HONK_PAUSE := 5.0        # one horn for the whole street at most this often

var cars: Array = []           # the pool, see _new_car
var limit := 10                # how many of the pool may drive
var time := 0.0
var camera := 0.0
var people: Array = [0, 0, 0, 0]   # people on every zebra right now, kept by the crowd
var all_green := false         # the drive from the office: nobody steps onto the road
var lanes_on := [true, true]
var stops := 0                 # how many times a car came to a halt before a zebra
var honks := 0
var rng := RandomNumberGenerator.new()
var _honk_wait := 3.0
var _beam: Texture2D
var _tail: Texture2D
var _unshaded := CanvasItemMaterial.new()


## parent: the node the cars are sorted in by their lane.
func setup(parent: Node, pool: int, seed_value: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_unshaded.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_beam = _light_picture("street/headlight", Color(1.0, 0.93, 0.65), 52, 22)
	_tail = _light_picture("street/taillight", Color(1.0, 0.15, 0.1), 12, 10)
	var names: Array = Art.TRAFFIC.keys()
	for i in pool:
		cars.append(_new_car(parent, str(names[i % names.size()])))
	limit = pool


func _new_car(parent: Node, model: String) -> Dictionary:
	var node := Node2D.new()
	var shadow := Sprite2D.new()
	var image := Art.traffic_car(model)
	var size := image.get_size()
	shadow.texture = Art.shadow_texture()
	shadow.scale = Vector2(size.x / 20.0, 1.4)
	shadow.position = Vector2(0, -3)
	node.add_child(shadow)
	var beam := Sprite2D.new()
	beam.texture = _beam
	beam.centered = false
	beam.position = Vector2(size.x / 2.0 - 4, -22)
	beam.material = _unshaded
	node.add_child(beam)
	var body := Sprite2D.new()
	body.texture = image
	body.centered = false
	body.position = Vector2(-size.x / 2.0, -size.y)
	node.add_child(body)
	var tail := Sprite2D.new()
	tail.texture = _tail
	tail.centered = false
	tail.flip_h = true
	tail.position = Vector2(-size.x / 2.0 - 9, -19)
	tail.material = _unshaded
	node.add_child(tail)
	var horn := DrawNode.make(parent, func(_ci): pass)
	horn.painter = _draw_horn.bind(horn)
	horn.visible = false
	horn.z_index = 5
	node.visible = false
	parent.add_child(node)
	return {"node": node, "shadow": shadow, "horn": horn, "half": size.x / 2.0, "model": model,
		"active": false, "lane": 0, "x": 0.0, "speed": 0.0, "cruise": 80.0, "committed": -1,
		"stuck": 0.0, "patience": 3.0, "react": 0.0, "held": false, "horn_time": 0.0}


## The light of a lamp: its PNG, otherwise the wedge painted here.
func _light_picture(sprite_name: String, color: Color, width: int, height: int) -> Texture2D:
	var picture: RefCounted = Art.sprite(sprite_name)
	return picture.frame_texture() if picture else _glow_cone(color, width, height)


## A soft wedge of light going to the right.
func _glow_cone(color: Color, width: int, height: int) -> ImageTexture:
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for x in width:
		var far := float(x) / width
		var spread := lerpf(2.0, height / 2.0, far)
		for y in height:
			var off := absf(y + 0.5 - height / 2.0 - far * 3.0) / spread
			if off < 1.0:
				image.set_pixel(x, y, Color(color, 0.55 * (1.0 - far) * (1.0 - off * off)))
	return ImageTexture.create_from_image(image)


func _draw_horn(ci: CanvasItem, node: Node2D) -> void:
	if node.visible:
		var word := Texts.t("street.honk")
		Art.draw_text(ci, Vector2(-50, 0), word, 100, Color("ffe36e"))
		var strokes: RefCounted = Art.sprite("street/horn")
		if strokes:    # frame 0 left of the word, frame 1 right of it
			var reach := roundf(Art.text_width(word) / 2.0) + 8.0
			for side in 2:
				strokes.draw(ci, Vector2(reach if side else -reach, -4), side)


# ---------------------------------------------------------------- the lights

func light(index: int) -> int:
	if all_green:
		return GREEN
	var phase := fposmod(time + index * 5.3, CYCLE)
	if phase < GREEN_SECONDS:
		return GREEN
	return YELLOW if phase < GREEN_SECONDS + YELLOW_SECONDS else RED


## Seconds people may still start and finish crossing, 0 while cars have the road.
func walk_left(index: int) -> float:
	if light(index) != RED:
		return 0.0
	return CYCLE - fposmod(time + index * 5.3, CYCLE)


## No car stands on the zebra or is too fast to stop before it.
func clear(index: int) -> bool:
	var middle: float = Map.CROSSINGS[index]
	for car in cars:
		if not car["active"]:
			continue
		if absf(car["x"] - middle) < car["half"] + Map.CROSS_HALF + 2.0:
			return false
		if car["committed"] == index and _to_line(car, index) > -(Map.CROSS_HALF * 2.0 + car["half"] * 2.0 + 12.0):
			return false
	return true


## How far the front of a car is from the stop line of a zebra (negative: past it).
func _to_line(car: Dictionary, index: int) -> float:
	var dir: int = Map.LANE_DIRS[car["lane"]]
	var line: float = float(Map.CROSSINGS[index]) - dir * (Map.CROSS_HALF + LINE_GAP)
	return (line - (car["x"] + dir * car["half"])) * dir


# ---------------------------------------------------------------- driving

func active_count() -> int:
	return cars.filter(func(car): return car["active"]).size()


## Fills the street around the camera at once, at the start of the evening.
func fill(at_camera: float) -> void:
	camera = at_camera
	for car in cars:
		_remove(car)
	for i in mini(limit, cars.size()):
		_spawn(cars[i], true)


func step(delta: float, at_camera: float) -> void:
	camera = at_camera
	time += delta
	_honk_wait -= delta
	var lanes: Array = [[], []]
	var driving := 0
	for car in cars:
		if not car["active"]:
			continue
		var gone: bool = car["x"] + car["half"] < camera - BEFORE or car["x"] - car["half"] > camera + AFTER
		# after the quality was lowered the extra cars leave as soon as nobody sees them
		if gone or (driving >= limit and not _seen(car["x"], car["half"])):
			_remove(car)
			continue
		driving += 1
		lanes[car["lane"]].append(car)
	for lane in 2:
		var dir: int = Map.LANE_DIRS[lane]
		lanes[lane].sort_custom(func(a, b): return a["x"] * dir > b["x"] * dir)  # leader first
		var leader: Dictionary = {}
		for car in lanes[lane]:
			_drive(car, leader, delta)
			leader = car
	for car in cars:
		if driving >= limit:
			break
		if not car["active"] and _spawn(car, false):
			driving += 1


func _seen(x: float, half: float) -> bool:
	return x + half > camera - 8.0 and x - half < camera + Map.SEEN.x + 8.0


func _drive(car: Dictionary, leader: Dictionary, delta: float) -> void:
	var dir: int = Map.LANE_DIRS[car["lane"]]
	var speed: float = car["speed"]
	var room := 100000.0    # how far the car may go before it has to stand
	if not leader.is_empty():
		room = (leader["x"] - car["x"]) * dir - leader["half"] - car["half"] - GAP
	var at_zebra := false
	for i in Map.CROSSINGS.size():
		var distance := _to_line(car, i)
		if distance < -0.5 or distance > 220.0:
			continue
		var braking := speed * speed / (2.0 * BRAKE * 1.6)
		var red := light(i) != GREEN
		if red and car["committed"] != i and speed > 1.0 and distance < braking:
			car["committed"] = i    # too late to stop: it drives through
		var halt: bool = people[i] > 0 or (red and car["committed"] != i)
		# never stop on the zebra: wait before it while there is no room behind it
		if not halt and not leader.is_empty() and leader["speed"] < 10.0 and distance >= braking:
			var beyond: float = (leader["x"] - dir * leader["half"] - float(Map.CROSSINGS[i])) * dir - Map.CROSS_HALF
			halt = beyond < car["half"] * 2.0 + GAP
		if halt and distance < room:
			room = maxf(0.0, distance)
			at_zebra = true
	var target := minf(car["cruise"], sqrt(2.0 * BRAKE * maxf(0.0, room)))
	if speed < 1.0 and target > 1.0:
		car["react"] -= delta    # some drivers are slow to start
		if car["react"] > 0.0:
			target = 0.0
	if target < speed:
		speed = maxf(target, speed - BRAKE * 2.5 * delta)
	else:
		speed = minf(target, speed + ACCEL * delta)
	var way := minf(speed * delta, maxf(0.0, room))
	if way < speed * delta:
		speed = way / maxf(delta, 0.0001)
	car["x"] += way * dir
	car["speed"] = speed
	var held := speed < 1.0 and room < 3.0
	if held and not car["held"]:
		car["react"] = rng.randf_range(0.0, 1.4)
		if at_zebra:
			stops += 1
	car["held"] = held
	car["stuck"] = car["stuck"] + delta if speed < 1.0 else 0.0
	if car["stuck"] > car["patience"] and not leader.is_empty() and _honk_wait <= 0.0 and _seen(car["x"], 0.0):
		honk(car)
	car["horn_time"] -= delta
	var node: Node2D = car["node"]
	node.position = Vector2(roundf(car["x"]), Map.LANES[car["lane"]])
	var horn: Node2D = car["horn"]
	horn.visible = car["horn_time"] > 0.0
	if horn.visible:
		horn.position = node.position + Vector2(0, -42)


func honk(car: Dictionary) -> void:
	honks += 1
	_honk_wait = HONK_PAUSE + rng.randf() * 4.0
	car["stuck"] = 0.0
	car["horn_time"] = 0.9
	car["horn"].queue_redraw()
	Sound.play("horn")


func _remove(car: Dictionary) -> void:
	car["active"] = false
	car["node"].visible = false
	car["horn"].visible = false


## Puts a car of the pool on a lane: anywhere at the start, later only out of sight.
func _spawn(car: Dictionary, anywhere: bool) -> bool:
	var counts := [0, 0]
	for other in cars:
		if other["active"]:
			counts[other["lane"]] += 1
	var first := 0 if counts[0] <= counts[1] else 1
	for lane in [first, 1 - first]:
		if not lanes_on[lane]:
			continue
		var dir: int = Map.LANE_DIRS[lane]
		var half: float = car["half"]
		var left := Vector2(camera - BEFORE + half, camera - half - 12.0)
		var right := Vector2(camera + Map.SEEN.x + half + 12.0, camera + AFTER - half)
		var bands: Array = [left, right] if dir > 0 else [right, left]
		if anywhere:
			bands = [Vector2(left.x, right.y), Vector2(left.x, right.y)]
		for band: Vector2 in bands:
			for _try in 6:
				var x := rng.randf_range(band.x, band.y)
				if not _free(lane, x, half):
					continue
				car["active"] = true
				car["lane"] = lane
				car["x"] = x
				car["cruise"] = rng.randf_range(CRUISE.x, CRUISE.y)
				car["speed"] = 0.0 if anywhere else car["cruise"] * 0.6
				car["committed"] = -1
				car["stuck"] = 0.0
				car["held"] = false
				car["react"] = 0.0
				car["patience"] = rng.randf_range(1.5, 5.0)
				car["horn_time"] = 0.0
				var node: Node2D = car["node"]
				node.visible = true
				node.scale.x = dir
				node.position = Vector2(roundf(x), Map.LANES[lane])
				car["shadow"].visible = Effects.on("blob_shadows")
				return true
	return false


func _free(lane: int, x: float, half: float) -> bool:
	for other in cars:
		if other["active"] and other["lane"] == lane and absf(other["x"] - x) < half + other["half"] + GAP + 24.0:
			return false
	var dir: int = Map.LANE_DIRS[lane]
	for i in Map.CROSSINGS.size():
		# how far the zebra's middle is ahead of the car
		var ahead: float = (float(Map.CROSSINGS[i]) - x) * dir
		if ahead > -(half + Map.CROSS_HALF + 4.0) and ahead < half + Map.CROSS_HALF + LINE_GAP + SPAWN_CLEAR:
			return false
	return true
