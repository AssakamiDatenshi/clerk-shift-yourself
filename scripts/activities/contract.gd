extends "res://scripts/activities/activity.gd"
## A contract: read the clauses (accept what is within our limit, refuse the rest), then
## sign it - one arrow per stroke of the pen.

const KINDS := ["price", "term", "share"]
const STROKES := {"move_left": Vector2(-7, -4), "move_up": Vector2(8, -16), "move_down": Vector2(8, 16),
	"move_right": Vector2(20, 0)}

var clauses: Array = []   # {"kind", "value", "limit"}
var sequence: Array = []  # the signature
var signing := false
var line := PackedVector2Array()
var _blot := false


func setup() -> void:
	for i in int(Balance.CONTRACT_CLAUSES[level]):
		var kind: String = KINDS[i % KINDS.size()]
		var numbers: Array = Balance.CONTRACT_LIMITS[kind]   # [step, lowest limit, highest limit]
		var limit: int = randi_range(numbers[1], numbers[2]) * int(numbers[0])
		var value: int = limit + randi_range(1, 3) * int(numbers[0]) * (1 if randf() < 0.5 else -1)
		clauses.append({"kind": kind, "value": value, "limit": limit})
	for _i in int(Balance.CONTRACT_STROKES[level]):
		# the pen mostly moves on to the right
		sequence.append(["move_up", "move_down", "move_right", "move_up", "move_down", "move_left"].pick_random())
	total = clauses.size() + sequence.size()
	line = PackedVector2Array([Vector2(150, 214)])


func title() -> String:
	if signing:
		return Texts.t("work.game.contract.title_sign", {"a": count - clauses.size(), "b": sequence.size()})
	return Texts.t("work.game.contract.title_clause", {"a": count + 1, "b": clauses.size()})


func note() -> String:
	return Texts.t("work.game.contract.note_sign" if signing else "work.game.contract.note_clause")


func _acceptable(clause: Dictionary) -> bool:
	return clause["value"] <= clause["limit"]


func press(action: String) -> void:
	if not signing:
		if action != "move_left" and action != "move_right":
			return
		var right := (action == "move_right") == _acceptable(clauses[count])
		spot = Vector2(150 if action == "move_left" else 330, 240)
		if right:
			advance("paper")
		else:
			spoil(Balance.CONTRACT_CLAUSE_COST)
		signing = count >= clauses.size()
		return
	if not ARROWS.has(action):
		return
	if sequence[count - clauses.size()] == action:
		var next: Vector2 = line[line.size() - 1] + STROKES[action]
		next = next.clamp(Vector2(132, 190), Vector2(350, 230))
		line.append(next)
		spot = next
		_blot = false
		advance("type")
	else:
		_blot = true
		mistake(Balance.CONTRACT_BLOT_COST)


func hint() -> String:
	if signing:
		return sequence[count - clauses.size()]
	return "move_right" if _acceptable(clauses[count]) else "move_left"


func draw() -> void:
	if not pic("contract_sheet", Vector2(100, 122)):
		sheet(Vector2(240, 188), Vector2(280, 132), Color("6b4a2f"), false)
	if not signing:
		var clause: Dictionary = clauses[count]
		var shake: float = window.tremble() if window.answer_part() > 0.0 and not window.flash_good else 0.0
		text(Vector2(100 + shake, 174), Texts.t("work.game.contract." + str(clause["kind"]), {"n": clause["value"]}),
			280, NIGHT, 15)
		text(Vector2(100, 204), Texts.t("work.game.contract.limit_" + str(clause["kind"]), {"n": clause["limit"]}),
			280, Color("3a4fd6"))
		for side in [[164.0, "move_left", "refuse", BAD], [316.0, "move_right", "accept", GOOD]]:
			var card := Rect2(side[0] - 56, 228, 112, 20)
			if not pic("contract_card", card.position, 1 if side[2] == "accept" else 0):
				box(card, DARK)
			text(card.position + Vector2(0, 14), "%s %s" % [ARROWS[side[1]], Texts.t("work.game.contract." + side[2])],
				112, side[3])
		return
	if not pic("contract_rule", Vector2(130, 236)):
		box(Rect2(130, 236, 220, 2), NIGHT)
	text(Vector2(106, 238), "×", 20, NIGHT, 15)
	if line.size() > 1:
		window.draw_polyline(line, Color("1b2a8a"), 2.0)
	if _blot and window.answer_part() > 0.0:
		var at := line[line.size() - 1]
		if not pic("contract_blot", at - Vector2(6, 5)):
			box(Rect2(at - Vector2(5, 4), Vector2(11, 9)), Color("1b2a8a"))
	var done := count - clauses.size()
	for i in mini(6, sequence.size() - done):
		key_cap(Vector2(140 + i * 40, 156), ARROWS[sequence[done + i]], i == 0, 28)
