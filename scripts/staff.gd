extends RefCounted
## Who works on each floor. Ids: key characters by their id, others "f<level>_<n>".

const FloorMap := preload("res://scripts/floor_map.gd")


static func floor_data(level: int) -> Dictionary:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/staff.json"))
	return all[level]


## Every person of a floor (including the ones already gone), keys first.
## Fields: id, name, role, type, key, female, card, spot ("a", "b", "seat", "walk"), cell
static func list(level: int) -> Array:
	var map := FloorMap.new()
	map.load_floor(GameState.position_floor(level))
	var data := floor_data(level)
	var result: Array = []
	var letters := ["a", "b"]
	for i in data["keys"].size():
		var key: Dictionary = data["keys"][i]
		var id: String = key["id"]
		result.append({"id": id, "name": Texts.t("key_people.%s.name" % id),
			"role": Texts.t("key_people.%s.role" % id), "type": "key", "key": true,
			"female": key.get("female", false), "card": int(Balance.KEY_CARDS[id]),
			"spot": letters[i], "cell": map.key_spots[letters[i]]})
	var names: Array = Texts.raw("staff_names")
	var types: Array = data["types"]
	var spots: Array = []
	for cell in map.seats:
		spots.append(["seat", cell])
	for cell in map.walker_spots:
		spots.append(["walk", cell])
	for i in spots.size():
		var name_index: int = (level * 19 + i) % names.size()
		var person_name: String = names[name_index]
		var type: String = types[i % types.size()]
		result.append({"id": "f%d_%d" % [level, i], "name": person_name,
			"role": Texts.t("roles." + type), "type": type, "key": false,
			# every second name in the lists is a woman's (needed for looks and Russian grammar)
			"female": name_index % 2 == 1, "card": _staff_card(level, i),
			"spot": spots[i][0], "cell": spots[i][1]})
	return result


## Business card points of an ordinary employee: around the level's average.
static func _staff_card(level: int, index: int) -> int:
	var spread: int = Balance.STAFF_CARD_SPREAD
	var offset := index % (spread * 2 + 1) - spread
	return clampi(int(Balance.STAFF_CARD_BY_LEVEL[level]) + offset, 0, Balance.CARD_MAX)


static func alive(level: int) -> Array:
	var dead: Array = GameState.run.get("dead", [])
	return list(level).filter(func(person): return not dead.has(person["id"]))


static func find(id: String) -> Dictionary:
	for level in GameState.positions.size():
		for person in list(level):
			if person["id"] == id:
				return person
	return {}
