extends RefCounted
## The clock of the top bar: the face of the watch the hero wears, or a plain gauge of the
## working day while he has none. Every model is drawn pixel by pixel in SIZE; each shows the
## time, how much of the day is left and (from the floor with lunches) the lunch window.
## A file assets/sprites/watches/<id>.png (SIZE or smaller) replaces the case of a model
## ("none" is the gauge without a watch). Its slices say where the moving parts go (see
## _assemble and docs/ART_PIPELINE.md); without any slice the time and the day bar are printed
## in the free field TEXT_FIELD on top of it.

const SIZE := Vector2(96, 22)
const TEXT_FIELD := Rect2(42, 4, 52, 15)
const INK := Color("100b18")
const LUNCH := Color("ff9a2c")
# 3x5 digits, rows from the top, three bits a row
const SMALL := ["75557", "26227", "71747", "71717", "55711", "74717", "74757", "71122", "75757", "75717"]
# lit segments of a seven-segment digit: a b c d e f g
const SEGMENTS := ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abcdfg"]


## area: where to draw; id: watch model ("" for no watch); minutes: game time;
## day_left: share of the working day that remains, 0..1.
static func draw(ci: CanvasItem, area: Rect2, id: String, minutes: int, day_left: float) -> void:
	var o := (area.position + (area.size - SIZE) / 2.0).round()
	var left := clampf(day_left, 0.0, 1.0)
	var custom: RefCounted = Art.sprite("watches/" + (id if id != "" else "none"))
	if custom:
		_assemble(ci, o + ((SIZE - custom.size) / 2.0).round(), custom, id, minutes, left)
		return
	if id.is_empty():
		_plain(ci, o, left)
		return
	match id:
		"watch_plastic_red":
			_plastic_red(ci, o, minutes, left)
		"watch_plastic_blue":
			_plastic_blue(ci, o, minutes, left)
		"watch_digital":
			_digital(ci, o, minutes, left)
		"watch_calculator":
			_calculator(ci, o, minutes, left)
		"watch_steel":
			_steel(ci, o, minutes, left)
		"watch_gold":
			_gold(ci, o, minutes, left)
		"watch_chrono":
			_chrono(ci, o, minutes, left)
		_:
			_readout(ci, o + TEXT_FIELD.position, minutes, left, Color("14101c"), Color("fff3d0"), Color("6a5a80"))


## A watch from PNG pieces. The case watches/<id>.png has two frames (the usual one and the
## lunch one). Slices of the case, all optional:
##   dial     odd-sized square round the centre of the hands: sheets <id>_hours and
##            <id>_minutes (one frame per position of a turn, starting at twelve, centred),
##            an optional <id>_seconds sheet for a sweeping hand
##   time     where "HH:MM" is printed with <id>_digits (frames 0-9, colon; 11 more frames
##            for the colours of the lunch hours)
##   seconds  the running seconds of a digital watch, same digits (or <id>_small)
##   bar      the day bar from <id>_bar: frames spent, rest, lunch, lunch over, cursor (the
##            cursor stands one pixel above and below the bar)
##   track    only "none": the path of the sun (watches/none_sun), filled with
##            watches/none_bar (frames walked, left) if there is one
## <id>_marks is an optional overlay with the lunch hours, shown from the floor with lunches.
static func _assemble(ci: CanvasItem, at: Vector2, case_art: RefCounted, id: String, minutes: int,
		left: float) -> void:
	var lunch := id != "" and is_lunch(minutes)
	case_art.draw(ci, at, 1 if lunch and case_art.frames > 1 else 0)
	if id.is_empty():
		var track: Rect2 = case_art.slice("track")
		var way: RefCounted = Art.find("watches/none_bar")   # frames: walked, left
		if way:
			var done := roundf((1.0 - left) * track.size.x)
			way.draw_area(ci, Rect2(at + track.position, Vector2(done, track.size.y)), 0)
			way.draw_area(ci, Rect2(at + track.position + Vector2(done, 0), Vector2(track.size.x - done, track.size.y)), 1)
		var sun: RefCounted = Art.sprite("watches/none_sun")
		if sun:
			sun.draw(ci, at + track.position + Vector2(roundf((1.0 - left) * track.size.x), floorf(track.size.y / 2.0)),
				0, Color.WHITE, (sun.size / 2.0).floor())
		return
	if case_art.slices.is_empty():
		_readout(ci, at + TEXT_FIELD.position, minutes, left, Color("14101c"), Color("fff3d0"), Color("6a5a80"))
		return
	if GameState.level() >= Balance.LUNCH_FROM_LEVEL and Art.find("watches/%s_marks" % id):
		Art.find("watches/%s_marks" % id).draw(ci, at)
	if case_art.has_slice("dial"):
		var dial: Rect2 = case_art.slice("dial")
		var centre := at + dial.position + (dial.size / 2.0).floor()
		var radius := int(dial.size.x / 2.0)
		for hand in [["hours", (minutes % 720) / 720.0], ["minutes", (minutes % 60) / 60.0]]:
			var sheet: RefCounted = Art.sprite("watches/%s_%s" % [id, hand[0]])
			if sheet:
				_hand_frame(ci, sheet, centre, hand[1])
			else:
				var short: bool = hand[0] == "hours"
				_hand(ci, centre, 0, 0, hand[1], radius * 0.55 if short else radius - 1.5, INK, 2 if short else 1)
		var sweep: RefCounted = Art.find("watches/%s_seconds" % id)
		if sweep:
			_hand_frame(ci, sweep, centre, (minutes * 7 % 60) / 60.0)
	if case_art.has_slice("time") or case_art.has_slice("seconds"):
		var digits: RefCounted = Art.sprite("watches/%s_digits" % id)
		var tint := LUNCH if lunch else Color.WHITE
		for item in [["time", "%02d:%02d" % [minutes / 60, minutes % 60]],
				["seconds", "" if lunch else "%02d" % (minutes * 13 % 60)]]:
			if not case_art.has_slice(item[0]) or item[1] == "":
				continue
			var box: Rect2 = case_art.slice(item[0])
			# the running seconds may have smaller figures of their own
			var small: RefCounted = Art.find("watches/%s_small" % id) if item[0] == "seconds" else null
			if small:
				_print_digits(ci, at + box.position, box.size, small, item[1], lunch)
			elif digits:
				_print_digits(ci, at + box.position, box.size, digits, item[1], lunch)
			else:
				_small(ci, at + box.position, 0, 0, item[1], tint if lunch else INK, 1)
	if case_art.has_slice("bar"):
		_png_bar(ci, at, case_art.slice("bar"), id, left)


static func _hand_frame(ci: CanvasItem, sheet: RefCounted, centre: Vector2, turn: float) -> void:
	sheet.draw(ci, centre, int(floorf(turn * sheet.frames + 0.001)), Color.WHITE, (sheet.size / 2.0).floor())


## Digits side by side (a frame carries its own spacing), centred in the box.
static func _print_digits(ci: CanvasItem, at: Vector2, box: Vector2, digits: RefCounted, text: String,
		lunch: bool) -> void:
	var from := (at + ((box - Vector2(text.length() * digits.size.x, digits.size.y)) / 2.0)).floor()
	var shift := 11 if lunch and digits.frames >= 22 else 0
	for i in text.length():
		var frame := 10 if text[i] == ":" else int(text[i])
		digits.draw(ci, from + Vector2(i * digits.size.x, 0), frame + shift)


static func _png_bar(ci: CanvasItem, at: Vector2, area: Rect2, id: String, left: float) -> void:
	var pieces: RefCounted = Art.sprite("watches/%s_bar" % id)
	var o := at + area.position
	var w := area.size.x
	var done := roundf((1.0 - left) * w)
	if not pieces:
		_day_bar(ci, o, 0, 0, int(w), left, Color.WHITE, INK)
		return
	pieces.draw_area(ci, Rect2(o, area.size), 0)
	pieces.draw_area(ci, Rect2(o + Vector2(done, 0), Vector2(w - done, area.size.y)), 1)
	if GameState.level() >= Balance.LUNCH_FROM_LEVEL:
		var day := float(Balance.DAY_END - Balance.DAY_START)
		var from := roundf((Balance.LUNCH_START - Balance.DAY_START) / day * w)
		var to := roundf((Balance.LUNCH_END - Balance.DAY_START) / day * w)
		pieces.draw_area(ci, Rect2(o + Vector2(from, 0), Vector2(to - from, area.size.y)), 2 if done < to else 3)
	pieces.draw_area(ci, Rect2(o + Vector2(clampf(done, 0.0, w - 1.0), -1), Vector2(1, area.size.y + 2)), 4)


static func is_lunch(minutes: int) -> bool:
	return GameState.level() >= Balance.LUNCH_FROM_LEVEL \
		and minutes >= Balance.LUNCH_START and minutes <= Balance.LUNCH_END


# ---------------------------------------------------------------- shared pieces

static func _r(ci: CanvasItem, o: Vector2, x: int, y: int, w: int, h: int, color: Color) -> void:
	ci.draw_rect(Rect2(o.x + x, o.y + y, w, h), color)


## A box with cut corners.
static func _round(ci: CanvasItem, o: Vector2, x: int, y: int, w: int, h: int, color: Color, cut: int = 2) -> void:
	for i in cut:
		_r(ci, o, x + cut - i, y + i, w - (cut - i) * 2, 1, color)
		_r(ci, o, x + cut - i, y + h - 1 - i, w - (cut - i) * 2, 1, color)
	_r(ci, o, x, y + cut, w, h - cut * 2, color)


## A disc of radius r around the pixel (cx, cy), made of whole rows.
static func _disc(ci: CanvasItem, o: Vector2, cx: int, cy: int, r: int, color: Color) -> void:
	for row in range(-r, r + 1):
		var half := int(sqrt(float(r * r - row * row)) + 0.45)
		_r(ci, o, cx - half, cy + row, half * 2 + 1, 1, color)


## A crisp line of single pixels from (cx, cy) in a direction, thick 1 or 2.
static func _hand(ci: CanvasItem, o: Vector2, cx: int, cy: int, turn: float, length: float, color: Color,
		thick: int = 1) -> void:
	var way := Vector2.from_angle(turn * TAU - PI / 2.0)
	var steps := int(length * 2.0)
	for i in steps + 1:
		var at := way * (length * i / maxi(1, steps))
		var x := cx + roundi(at.x)
		var y := cy + roundi(at.y)
		_r(ci, o, x, y, 1, 1, color)
		if thick > 1:
			_r(ci, o, x + (1 if absf(way.y) > absf(way.x) else 0), y + (0 if absf(way.y) > absf(way.x) else 1),
				1, 1, color)


## The two hands, with the lunch hours (13 to 15) marked along the rim of the dial.
static func _hands(ci: CanvasItem, o: Vector2, cx: int, cy: int, r: int, minutes: int, hour: Color,
		minute: Color) -> void:
	if GameState.level() >= Balance.LUNCH_FROM_LEVEL:
		var from := (Balance.LUNCH_START % 720) / 720.0
		var to := from + (Balance.LUNCH_END - Balance.LUNCH_START) / 720.0
		for i in 13:
			var at := Vector2.from_angle(lerpf(from, to, i / 12.0) * TAU - PI / 2.0) * (r - 0.3)
			_r(ci, o, cx + roundi(at.x), cy + roundi(at.y), 1, 1, LUNCH)
	_hand(ci, o, cx, cy, (minutes % 720) / 720.0, r * 0.55, hour, 2)
	_hand(ci, o, cx, cy, (minutes % 60) / 60.0, r - 1.5, minute)
	_r(ci, o, cx, cy, 1, 1, INK)


static func _small(ci: CanvasItem, o: Vector2, x: int, y: int, text: String, color: Color, scale: int = 1) -> void:
	for letter in text:
		if letter == ":":
			_r(ci, o, x, y + scale, scale, scale, color)
			_r(ci, o, x, y + scale * 3, scale, scale, color)
			x += scale * 2
			continue
		var bits: String = SMALL[int(letter)]
		for row in 5:
			var value := int(bits[row])
			for column in 3:
				if value & (4 >> column):
					_r(ci, o, x + column * scale, y + row * scale, scale, scale, color)
		x += scale * 4


## Time in LCD digits, 6x11 each. ghost colours the unlit segments.
static func _lcd(ci: CanvasItem, o: Vector2, x: int, y: int, minutes: int, color: Color, ghost: Color) -> void:
	var digits := "%02d%02d" % [minutes / 60, minutes % 60]
	var places := {"a": [1, 0, 4, 1], "b": [5, 1, 1, 4], "c": [5, 6, 1, 4], "d": [1, 10, 4, 1],
		"e": [0, 6, 1, 4], "f": [0, 1, 1, 4], "g": [1, 5, 4, 1]}
	for i in 4:
		var at := x + i * 8 + (4 if i >= 2 else 0)
		var lit: String = SEGMENTS[int(digits[i])]
		for segment in places:
			var box: Array = places[segment]
			var wide: int = 1 if box[2] > 1 else 0   # thicken towards the inside
			var tint := color if lit.contains(segment) else ghost
			_r(ci, o, at + box[0], y + box[1], box[2], box[3], tint)
			if wide == 0:
				_r(ci, o, at + box[0] + (1 if box[0] == 0 else -1), y + box[1], 1, box[3], tint)
			else:
				_r(ci, o, at + box[0], y + box[1] + (-1 if box[1] == 10 else 1), box[2], 1, tint)
	_r(ci, o, x + 16, y + 2, 2, 2, color)
	_r(ci, o, x + 16, y + 7, 2, 2, color)


## What is left of the day: a strip filling the width, lunch marked in orange.
static func _day_bar(ci: CanvasItem, o: Vector2, x: int, y: int, w: int, left: float, rest: Color,
		spent: Color) -> void:
	var done := roundi((1.0 - left) * w)
	_r(ci, o, x, y, w, 2, spent)
	_r(ci, o, x + done, y, w - done, 2, rest)
	if GameState.level() >= Balance.LUNCH_FROM_LEVEL:
		var day := float(Balance.DAY_END - Balance.DAY_START)
		var from := roundi((Balance.LUNCH_START - Balance.DAY_START) / day * w)
		var to := roundi((Balance.LUNCH_END - Balance.DAY_START) / day * w)
		_r(ci, o, x + from, y, to - from, 2, LUNCH if done < to else LUNCH.darkened(0.55))
	_r(ci, o, x + clampi(done, 0, w - 1), y - 1, 1, 4, Color.WHITE)


## The small plate beside an analog dial: the time in figures and the day bar. During lunch
## the plate turns orange and a cup appears.
static func _readout(ci: CanvasItem, at: Vector2, minutes: int, left: float, plate: Color, text: Color,
		spent: Color) -> void:
	var lunch := is_lunch(minutes)
	_round(ci, at, -1, -1, 52, 17, INK)
	_round(ci, at, 0, 0, 50, 15, LUNCH if lunch else plate)
	var ink := INK if lunch else text
	var x := 5 if lunch else 11
	_small(ci, at, x, 1, "%02d:%02d" % [minutes / 60, minutes % 60], ink, 2)
	if lunch:
		_cup(ci, at, 42, 3, ink)
	_day_bar(ci, at, 3, 12, 44, left, ink, spent)


static func _cup(ci: CanvasItem, o: Vector2, x: int, y: int, color: Color) -> void:
	_r(ci, o, x, y + 3, 5, 4, color)
	_r(ci, o, x + 5, y + 4, 1, 2, color)
	_r(ci, o, x + 1, y, 1, 2, color)
	_r(ci, o, x + 3, y, 1, 2, color)


## A metal bracelet of links.
static func _links(ci: CanvasItem, o: Vector2, x: int, w: int, base: Color, middle: Color) -> void:
	_r(ci, o, x, 3, w, 17, INK)
	_r(ci, o, x, 4, w, 15, base)
	_r(ci, o, x, 8, w, 7, middle)
	for i in range(x, x + w, 5):
		_r(ci, o, i, 4, 1, 4, base.darkened(0.45))
		_r(ci, o, i + 2, 8, 1, 7, middle.darkened(0.45))
		_r(ci, o, i, 15, 1, 4, base.darkened(0.45))
	_r(ci, o, x, 4, w, 1, base.lightened(0.55))
	_r(ci, o, x, 18, w, 1, base.darkened(0.35))


# ---------------------------------------------------------------- no watch

## A strip of sky: the sun walks from morning to evening. No figures, no lunch.
static func _plain(ci: CanvasItem, o: Vector2, left: float) -> void:
	_round(ci, o, 0, 3, 96, 16, INK)
	_round(ci, o, 1, 4, 94, 14, Color("2a2840"))
	var done := roundi((1.0 - left) * 66)
	_r(ci, o, 15, 9, 66, 4, Color("14121f"))
	_r(ci, o, 15 + done, 10, 66 - done, 2, Color("59d0ff"))
	_r(ci, o, 15, 10, done, 2, Color("4a4668"))
	# the moon waits at the end of the day
	_disc(ci, o, 89, 11, 4, Color("b9c2f0"))
	_disc(ci, o, 87, 9, 3, Color("2a2840"))
	var sun := Color("ffd23f").lerp(Color("ff6a3c"), 1.0 - left)
	var x := 15 + done
	_disc(ci, o, x, 11, 4, INK)
	_disc(ci, o, x, 11, 3, sun)
	_r(ci, o, x - 1, 9, 2, 1, sun.lightened(0.55))
	for ray in [[0, -6], [0, 6], [-6, 0], [6, 0]]:
		_r(ci, o, x + ray[0], 11 + ray[1], 1, 1, sun)
	# sunrise
	_r(ci, o, 4, 12, 9, 1, Color("ffb35c"))
	_disc(ci, o, 8, 11, 2, Color("ffb35c"))
	_r(ci, o, 4, 13, 9, 3, Color("2a2840"))


# ---------------------------------------------------------------- analog models

## Cheap red plastic: a round chunky case, a strap full of holes.
static func _plastic_red(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	var red := Color("e5323e")
	_round(ci, o, 0, 4, 96, 15, INK, 3)
	_round(ci, o, 1, 5, 94, 13, red, 3)
	_r(ci, o, 4, 6, 88, 1, red.lightened(0.4))
	for x in [3, 7]:
		_r(ci, o, x, 11, 2, 2, red.darkened(0.55))
	_r(ci, o, 33, 4, 4, 15, red.darkened(0.25))  # the keeper
	_disc(ci, o, 21, 11, 11, INK)
	_disc(ci, o, 21, 11, 10, red.darkened(0.12))
	_disc(ci, o, 21, 11, 8, Color("ffffff"))
	for tick in [[0, -6], [0, 6], [-6, 0], [6, 0]]:
		_r(ci, o, 21 + tick[0], 11 + tick[1], 1, 1, INK)
	_r(ci, o, 32, 10, 2, 3, Color("ffd23f"))  # a yellow crown
	_r(ci, o, 15, 4, 3, 1, red.lightened(0.55))
	_hands(ci, o, 21, 11, 8, minutes, INK, red.darkened(0.2))
	_readout(ci, o + Vector2(42, 4), minutes, left, Color("6a0f1c"), Color("ffffff"), Color("a8505a"))


## Cheap blue plastic: a square toy-like case and a strap with a yellow stripe.
static func _plastic_blue(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	var blue := Color("2477e8")
	_r(ci, o, 0, 5, 96, 13, INK)
	_r(ci, o, 0, 6, 96, 11, blue)
	_r(ci, o, 0, 10, 96, 3, Color("ffd23f"))
	for x in range(2, 10, 4):
		_r(ci, o, x, 11, 2, 1, INK)
	_round(ci, o, 10, 0, 23, 22, INK, 4)
	_round(ci, o, 11, 1, 21, 20, blue.darkened(0.15), 4)
	_r(ci, o, 15, 2, 13, 1, blue.lightened(0.5))
	_round(ci, o, 13, 3, 17, 16, Color("fff09a"), 2)
	for tick in [[0, -6], [0, 6], [-6, 0], [6, 0]]:
		_r(ci, o, 20 + tick[0], 10 + tick[1], 2, 2, Color("ff5d73"))
	_r(ci, o, 32, 6, 2, 3, Color("ff5d73"))
	_r(ci, o, 32, 13, 2, 3, Color("5dffb0"))
	_hands(ci, o, 21, 11, 7, minutes, Color("14336a"), Color("e0243c"))
	_readout(ci, o + Vector2(42, 4), minutes, left, Color("0e2a66"), Color("fff09a"), Color("4a6ab0"))


## A steel watch on a bracelet: white dial, blue hands.
static func _steel(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	var steel := Color("aab4c4")
	_links(ci, o, 0, 96, steel, Color("d3dae6"))
	_disc(ci, o, 21, 11, 11, INK)
	_disc(ci, o, 21, 11, 10, steel)
	_disc(ci, o, 20, 10, 9, Color("f0f5ff"))
	_disc(ci, o, 21, 11, 8, Color("ffffff"))
	for i in 12:
		var at := Vector2.from_angle(i * TAU / 12.0) * 6.4
		_r(ci, o, 21 + roundi(at.x), 11 + roundi(at.y), 1, 1, Color("7a869c"))
	_r(ci, o, 24, 10, 3, 3, Color("20304a"))  # the date window
	_r(ci, o, 25, 11, 1, 1, Color.WHITE)
	_r(ci, o, 32, 9, 3, 5, INK)
	_r(ci, o, 32, 10, 2, 3, Color("d3dae6"))
	_hands(ci, o, 21, 11, 8, minutes, Color("1d3f9a"), Color("2f66d8"))
	_readout(ci, o + Vector2(42, 4), minutes, left, Color("dfe5ef"), Color("182238"), Color("98a2b8"))


## Gold: a rectangular dress watch with a cream dial and a ruby on the crown.
static func _gold(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	var gold := Color("e8b62c")
	_links(ci, o, 0, 96, gold, Color("ffd858"))
	_round(ci, o, 9, 0, 25, 22, INK, 3)
	_round(ci, o, 10, 1, 23, 20, gold, 3)
	_r(ci, o, 13, 2, 17, 1, Color("fff4b8"))
	_r(ci, o, 12, 3, 19, 16, Color("8a5e0c"))
	_r(ci, o, 13, 4, 17, 14, Color("fff3d4"))
	for x in [20, 22]:  # twelve in roman figures
		_r(ci, o, x, 5, 1, 2, INK)
	_r(ci, o, 21, 15, 1, 2, INK)
	_r(ci, o, 14, 11, 2, 1, INK)
	_r(ci, o, 27, 11, 2, 1, INK)
	_r(ci, o, 34, 9, 2, 5, INK)
	_r(ci, o, 34, 10, 2, 3, Color("e0243c"))
	_r(ci, o, 11, 2, 2, 2, Color.WHITE)
	_hands(ci, o, 21, 11, 7, minutes, Color("2a1c08"), Color("6a4608"))
	_readout(ci, o + Vector2(42, 4), minutes, left, Color("fff0b8"), Color("3a2606"), Color("c8a64a"))


## The expensive chronometer: two-tone bracelet, a deep blue dial with three counters,
## pushers and a red sweeping hand.
static func _chrono(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	_links(ci, o, 0, 96, Color("cfd6e4"), Color("ffcf45"))
	for push in [[29, 2], [29, 17]]:
		_r(ci, o, push[0], push[1], 6, 3, INK)
		_r(ci, o, push[0] + 1, push[1] + 1, 4, 1, Color("ffd858"))
	_r(ci, o, 32, 9, 4, 5, INK)
	_r(ci, o, 32, 10, 3, 3, Color("ffd858"))
	_disc(ci, o, 21, 11, 12, INK)
	for row in [-11, 11]:
		_r(ci, o, 17, 11 + row, 9, 1, INK)
	_disc(ci, o, 21, 11, 11, Color("ffcf45"))
	_disc(ci, o, 21, 11, 9, Color("0f2258"))
	_r(ci, o, 15, 4, 3, 1, Color("7fa4ff"))
	for counter in [[-4, 0], [4, 0], [0, 4]]:
		_disc(ci, o, 21 + counter[0], 11 + counter[1], 2, Color("dfe8ff"))
		_r(ci, o, 21 + counter[0], 11 + counter[1] - 1, 1, 2, Color("0f2258"))
	for i in 12:
		var at := Vector2.from_angle(i * TAU / 12.0) * 10.0
		_r(ci, o, 21 + roundi(at.x), 11 + roundi(at.y), 1, 1, Color("3a2606"))
	_hands(ci, o, 21, 11, 9, minutes, Color("ffffff"), Color("ffffff"))
	_hand(ci, o, 21, 11, (minutes * 7 % 60) / 60.0, 8.0, Color("ff3040"))
	_r(ci, o, 21, 11, 1, 1, Color("ffd858"))
	_readout(ci, o + Vector2(42, 4), minutes, left, Color("0c1434"), Color("ffd858"), Color("3a4678"))


# ---------------------------------------------------------------- digital models

## The black resin digital of the eighties: green LCD, coloured stripes, side buttons.
static func _digital(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	var resin := Color("26242e")
	_r(ci, o, 0, 5, 96, 13, INK)
	_r(ci, o, 0, 6, 96, 11, resin)
	for x in range(2, 96, 4):
		_r(ci, o, x, 6, 1, 11, resin.lightened(0.12))
	for x in [9, 83]:
		for y in [3, 15]:
			_r(ci, o, x, y, 4, 4, INK)
			_r(ci, o, x + 1, y + 1, 2, 2, Color("b8bcc8"))
	_round(ci, o, 13, 0, 70, 22, INK, 4)
	_round(ci, o, 14, 1, 68, 20, Color("34323e"), 4)
	for stripe in [[17, Color("ff3b48")], [18, Color("ff9a2c")], [19, Color("2f8cff")]]:
		_r(ci, o, stripe[0] - 1, 5, 1, 12, stripe[1])
		_r(ci, o, 96 - stripe[0], 5, 1, 12, stripe[1])
	var lunch := is_lunch(minutes)
	var glass := LUNCH if lunch else Color("a8c492")
	_r(ci, o, 21, 2, 54, 18, INK)
	_r(ci, o, 22, 3, 52, 16, glass)
	_r(ci, o, 22, 3, 52, 1, glass.lightened(0.3))
	var dark := Color("17261a")
	_lcd(ci, o, 30, 4, minutes, dark, glass.darkened(0.09))
	if lunch:
		_cup(ci, o, 66, 6, dark)
	else:
		_small(ci, o, 66, 5, "%02d" % (minutes * 13 % 60), dark)   # running seconds
	_day_bar(ci, o, 24, 16, 48, left, dark, glass.darkened(0.25))


## The calculator watch: a steel case, a short screen and a field of tiny keys.
static func _calculator(ci: CanvasItem, o: Vector2, minutes: int, left: float) -> void:
	var strap := Color("4a4e60")
	_r(ci, o, 0, 5, 96, 13, INK)
	_r(ci, o, 0, 6, 96, 11, strap)
	for x in range(1, 96, 3):
		_r(ci, o, x, 7, 1, 9, strap.darkened(0.3))
	_round(ci, o, 4, 0, 88, 22, INK)
	_round(ci, o, 5, 1, 86, 20, Color("9aa0b2"))
	_r(ci, o, 8, 1, 80, 1, Color("e2e6f0"))
	var lunch := is_lunch(minutes)
	var glass := LUNCH if lunch else Color("c4d8bc")
	_r(ci, o, 7, 2, 49, 18, INK)
	_r(ci, o, 8, 3, 47, 16, glass)
	var dark := Color("1c2430")
	_lcd(ci, o, 10, 4, minutes, dark, glass.darkened(0.08))
	if lunch:
		_cup(ci, o, 48, 6, dark)
	_day_bar(ci, o, 10, 16, 43, left, dark, glass.darkened(0.25))
	_r(ci, o, 58, 2, 31, 18, Color("23252f"))
	for row in 3:
		for column in 5:
			var key := Color("e6e9f2")
			if column == 4:
				key = [Color("ff8a2c"), Color("ff8a2c"), Color("e2352f")][row]
			elif column == 3:
				key = Color("6fb4ff")
			_r(ci, o, 60 + column * 6, 4 + row * 5, 4, 3, key)
			_r(ci, o, 60 + column * 6, 6 + row * 5, 4, 1, key.darkened(0.35))
