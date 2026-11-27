extends "res://scripts/activities/activity.gd"
## A meeting: press E while the marker is in the green zone.

const BAR := Rect2(90, 188, 300, 18)
const HAIR := [Color("4a3728"), Color("8a8a92"), Color("c9772e"), Color("211a1a")]
const SHIRT := [Color("3a78d6"), Color("2f9e55"), Color("b3261e"), Color("7a4fa3")]

var marker := 0.0        # 0..1
var way := 1.0
var zone := 0.4
var _hit := 0.0          # where the marker was stopped and where the zone was
var _hit_zone := 0.0


func setup() -> void:
	total = int(Balance.MEETING_HITS[level])
	_new_zone()


func zone_width() -> float:
	return float(Balance.MEETING_ZONE[level])


func _new_zone() -> void:
	zone = randf_range(0.05, 0.95 - zone_width())


func update(delta: float) -> void:
	marker += way * float(Balance.MEETING_SPEED[level]) * delta
	if marker >= 1.0 or marker <= 0.0:
		marker = clampf(marker, 0.0, 1.0)
		way = -way


func press(action: String) -> void:
	if action != "action":
		return
	_hit = marker
	_hit_zone = zone
	spot = Vector2(BAR.position.x + marker * BAR.size.x, BAR.position.y)
	if marker >= zone and marker <= zone + zone_width():
		_new_zone()
		advance("paper")
	else:
		mistake(Balance.MEETING_MISS_COST, Balance.MEETING_MISS_PENALTY)


func hint() -> String:
	var margin := zone_width() * 0.15
	return "action" if marker >= zone + margin and marker <= zone + zone_width() - margin else ""


func draw() -> void:
	# the people round the table nod when a point goes home
	var nod := 0.0
	var part: float = window.answer_part()
	if part > 0.0 and window.flash_good and Effects.on("ui_animations"):
		nod = roundf(sin(part * PI * 2.0) * 3.0)
	if not pic("meeting_table", Vector2(130, 148)):
		box(Rect2(130, 148, 220, 14), Color("6b4a2f"))
	for i in 4:
		var x := 150.0 + i * 54
		if not pic("meeting_head", Vector2(x - 1, 123 + nod), i):
			box(Rect2(x, 126 + nod, 20, 18), Color("e8b894"))
			box(Rect2(x, 124 + nod, 20, 6), HAIR[i])
		if not pic("meeting_body", Vector2(x - 4, 143), i):
			box(Rect2(x - 3, 144, 26, 8), SHIRT[i])
	gauge(BAR, marker, zone, zone_width())
	if part > 0.0:
		var color := GOOD if window.flash_good else BAD
		var under := Rect2(BAR.position.x + _hit_zone * BAR.size.x, 210, zone_width() * BAR.size.x, 3)
		if not patch("meeting_hit", under, 0, Color(color, part)):
			box(under, Color(color, part))
		var grow := roundf(6.0 * (1.0 - part)) if Effects.on("ui_animations") else 0.0
		frame_box(Rect2(BAR.position.x - 2 + _hit * BAR.size.x, 180, 4, 34).grow(grow), Color(color, part))
	key_cap(Vector2(240, 242), "E", hint() != "", 30)
