extends "res://scripts/activities/activity.gd"
## The printer is out of paper: fill the tray up to the mark and close it.
## Up adds a bundle, right adds one packet, down takes one out.

const TRAY := Rect2(180, 130, 120, 124)

var loaded := 0
var wanted := 0
var most := 0


func setup() -> void:
	total = 1
	wanted = randi_range(int(Balance.PAPER_PACKETS[0]), int(Balance.PAPER_PACKETS[1]))
	most = int(Balance.PAPER_PACKETS[1]) + 3


func title() -> String:
	return Texts.t("work.game.paper.title", {"a": loaded, "b": wanted})


func press(action: String) -> void:
	match action:
		"move_up":
			loaded = mini(most, loaded + int(Balance.PAPER_BUNDLE))
			Sound.play("paper")
		"move_right":
			loaded = mini(most, loaded + 1)
			Sound.play("paper")
		"move_down":
			loaded = maxi(0, loaded - 1)
			Sound.play("tick")
		"action":
			spot = TRAY.get_center()
			if loaded == wanted:
				advance("done")
			else:
				spoil(minf(1.0, absi(loaded - wanted) * Balance.PAPER_MISS_COST))


func hint() -> String:
	if loaded == wanted:
		return "action"
	if wanted - loaded >= int(Balance.PAPER_BUNDLE):
		return "move_up"
	return "move_right" if loaded < wanted else "move_down"


func draw() -> void:
	var step := (TRAY.size.y - 10.0) / most
	if not pic("paper_tray", TRAY.position - Vector2(6, 6)):
		box(TRAY.grow(6), Color("9b988c"))
		box(TRAY, Color("2a2a34"))
	for i in loaded:
		var packet := Rect2(TRAY.position.x + 8, roundf(TRAY.end.y - (i + 1) * step), TRAY.size.x - 16, step - 1)
		if not patch("paper_packet", packet):
			box(packet, PAPER)
			box(Rect2(packet.position, Vector2(packet.size.x, 1)), INK)
	var mark := roundf(TRAY.end.y - wanted * step)
	if not pic("paper_mark", Vector2(TRAY.position.x - 26, mark - 4), 1 if loaded == wanted else 0):
		box(Rect2(TRAY.position.x - 22, mark - 1, TRAY.size.x + 44, 2), GOOD if loaded == wanted else GOLD)
	text(Vector2(TRAY.end.x + 26, mark + 5), str(wanted), 30, GOLD)
	var rows := [["move_up", "+%d" % int(Balance.PAPER_BUNDLE)], ["move_right", "+1"], ["move_down", "-1"]]
	for i in rows.size():
		key_cap(Vector2(106, 160 + i * 30), ARROWS[rows[i][0]])
		text(Vector2(120, 166 + i * 30), rows[i][1], 34)
	key_cap(Vector2(376, 232), "E", loaded == wanted, 30)
