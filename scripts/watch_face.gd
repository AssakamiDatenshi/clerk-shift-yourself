extends RefCounted
## The clock of the top bar: the face of the watch the hero wears, or a plain gauge of the
## working day while he has none. Every model shows the time, how much of the day is left and
## (from the floor with lunches) the lunch window. The case of a model is
## assets/sprites/watches/<id>.png (SIZE or smaller, "none" is the gauge without a watch); its
## slices say where the moving parts go (see _assemble and docs/ART_PIPELINE.md).

const SIZE := Vector2(96, 22)


## area: where to draw; id: watch model ("" for no watch); minutes: game time;
## day_left: share of the working day that remains, 0..1.
static func draw(ci: CanvasItem, area: Rect2, id: String, minutes: int, day_left: float) -> void:
	var o := (area.position + (area.size - SIZE) / 2.0).round()
	var case_art: RefCounted = Art.sprite("watches/" + (id if id != "" else "none"))
	if not case_art:
		ci.draw_texture_rect(Art.error_texture(), Rect2(o, SIZE), false)
		return
	_assemble(ci, o + ((SIZE - case_art.size) / 2.0).round(), case_art, id, minutes, clampf(day_left, 0.0, 1.0))


## A watch from PNG pieces. The case watches/<id>.png has two frames (the usual one and the
## lunch one). Slices of the case say where the moving parts go, all optional:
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
	if GameState.level() >= Balance.LUNCH_FROM_LEVEL and Art.find("watches/%s_marks" % id):
		Art.find("watches/%s_marks" % id).draw(ci, at)
	if case_art.has_slice("dial"):
		var dial: Rect2 = case_art.slice("dial")
		var centre := at + dial.position + (dial.size / 2.0).floor()
		for hand in [["hours", (minutes % 720) / 720.0], ["minutes", (minutes % 60) / 60.0]]:
			var sheet: RefCounted = Art.sprite("watches/%s_%s" % [id, hand[0]])
			if sheet:
				_hand_frame(ci, sheet, centre, hand[1])
		var sweep: RefCounted = Art.find("watches/%s_seconds" % id)
		if sweep:
			_hand_frame(ci, sweep, centre, (minutes * 7 % 60) / 60.0)
	if case_art.has_slice("time") or case_art.has_slice("seconds"):
		var digits: RefCounted = Art.sprite("watches/%s_digits" % id)
		for item in [["time", "%02d:%02d" % [minutes / 60, minutes % 60]],
				["seconds", "" if lunch else "%02d" % (minutes * 13 % 60)]]:
			if not case_art.has_slice(item[0]) or item[1] == "":
				continue
			var box: Rect2 = case_art.slice(item[0])
			# the running seconds may have smaller figures of their own
			var small: RefCounted = Art.find("watches/%s_small" % id) if item[0] == "seconds" else null
			if small or digits:
				_print_digits(ci, at + box.position, box.size, small if small else digits, item[1], lunch)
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
