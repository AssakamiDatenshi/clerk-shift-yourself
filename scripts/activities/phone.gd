extends "res://scripts/activities/activity.gd"
## A phone call: pick up with E, then send every caller to the right department.

const KEYS := ["move_left", "move_up", "move_right"]

var answered := false
var calls: Array = []      # {"need": text, "options": [3 department names], "right": index}
var picked := -1


func setup() -> void:
	var needs: Array = (Texts.raw("work.phone") as Array).duplicate()
	needs.shuffle()
	var amount := int(Balance.PHONE_CALLS[level])
	total = amount + 1
	for i in amount:
		var wrong: Array = needs.filter(func(other): return other["to"] != needs[i]["to"])
		wrong.shuffle()
		var options: Array = [needs[i]["to"], wrong[0]["to"], wrong[1]["to"]]
		options.shuffle()
		calls.append({"need": needs[i]["need"], "options": options, "right": options.find(needs[i]["to"])})


func title() -> String:
	if not answered:
		return Texts.t("work.game.phone.title_ring")
	return Texts.t("work.game.phone.title_talk", {"a": count, "b": calls.size()})


func note() -> String:
	return Texts.t("work.game.phone.note_talk" if answered else "work.game.phone.note_ring")


func _call() -> Dictionary:
	return calls[clampi(count - 1, 0, calls.size() - 1)]


func press(action: String) -> void:
	if not answered:
		if action == "action":
			answered = true
			advance("click")
		return
	if not KEYS.has(action):
		return
	picked = KEYS.find(action)
	spot = Vector2(120 + picked * 120, 238)
	if picked == int(_call()["right"]):
		advance("done")
	else:
		spoil(Balance.PHONE_MISTAKE_COST)   # the caller does not wait for a second try


func hint() -> String:
	return KEYS[int(_call()["right"])] if answered else "action"


func draw() -> void:
	var shake := 0.0
	if not answered and Effects.on("ui_animations") and int(Time.get_ticks_msec() / 500) % 2 == 0:
		shake = roundf(sin(Time.get_ticks_msec() * 0.05) * 3.0)
	var at := Vector2(108, 160) if answered else Vector2(240 + shake, 190)
	pic("phone_base", at)
	var handset := at + Vector2(0, -24 if answered else -14)
	pic("phone_handset", handset)
	if not answered:
		for side in [-1, 1]:
			pic("phone_ring", at + Vector2(-70 if side < 0 else 48, -11), 0 if side < 0 else 1)
		key_cap(Vector2(240, 248), "E", true, 30)
		return
	# what the caller says
	pic("phone_bubble", Vector2(151, 123))
	paragraph(Vector2(174, 148), str(_call()["need"]), 234, NIGHT, 3)
	var options: Array = _call()["options"]
	for i in 3:
		var card := Rect2(62 + i * 120, 224, 116, 38)
		patch("card", card)
		if window.answer_part() > 0.0 and i == picked:
			frame_box(card.grow(2), GOOD if window.flash_good else BAD)
		text(card.position + Vector2(0, -6), ARROWS[KEYS[i]], 116, GOLD, 15)
		paragraph(card.position + Vector2(3, 17), str(options[i]), 110, TEXT, 2)
