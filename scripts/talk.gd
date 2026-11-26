extends RefCounted
## Conversation with a colleague: assignments and social actions.

const Dialog := preload("res://scripts/dialog.gd")


static func open(office: Node, info: Dictionary) -> Control:
	var id: String = info["id"]
	var body := Texts.t("talk.relation", {"n": GameState.relation(id), "card": info["card"]})
	var options: Array = []
	var offer: Dictionary = office.tasks.offer_from(id)
	if not offer.is_empty():
		body += "\n\n" + office.tasks.offer_text(offer)
		options.append({"text": Texts.t("talk.take"), "call": func(): office.tasks.take(offer)})
	var done_today: bool = GameState.run["talked"].has(id)
	if done_today:
		body += "\n" + Texts.t("talk.already")
	var actions: Array = ["chat", "praise", "rude"]
	if GameState.unlocked("cards"):
		actions.append("card")
	for action in actions:
		options.append({"text": Texts.t("talk." + action), "enabled": not done_today,
			"call": _act.bind(office, info, action)})
	options.append({"text": Texts.t("talk.leave")})
	return Dialog.open(office, Texts.t("talk.title", {"name": info["name"], "role": info["role"]}), body, options)


static func _act(office: Node, info: Dictionary, action: String) -> void:
	var result := GameState.talk(info, action)
	var lines: Array = []
	if action == "card":
		if result["rel"] > 0:
			lines.append(Texts.t("talk.card_win"))
		elif result["rep"] < 0:
			lines.append(Texts.t("talk.card_lose"))
	else:
		lines.append(Texts.t("talk.quote", {"line": Texts.t("talk.lines.%s.%s" % [info["type"], action])}))
	lines.append(Texts.t("talk.result", {"rep": "%+d" % result["rep"], "rel": "%+d" % result["rel"]}))
	if result["suspicion"] != 0:
		lines.append(Texts.t("talk.result_susp", {"n": "%+d" % result["suspicion"]}))
	if info["type"] == "workaholic" and action != "rude" and randf() < Balance.TRAP_CHANCE:
		if office.tasks.trap(info["id"]):
			lines.append(Texts.t("tasks.trap"))
	office.modal = Dialog.open(office, info["name"], "\n".join(lines), [{"text": Texts.t("common.ok")}])
