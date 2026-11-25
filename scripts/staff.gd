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
			"female": key["female"], "card": int(key["card"]),
			"spot": letters[i], "cell": map.key_spots[letters[i]]})
	var names: Array = Texts.raw("staff_names")
	var types: Array = data["types"]
	var spots: Array = []
	for cell in map.seats:
		spots.append(["seat", cell])
	for cell in map.walker_spots:
		spots.append(["walk", cell])
	for i in spots.size():
		var person_name: String = names[(level * 19 + i) % names.size()]
		var type: String = types[i % types.size()]
		result.append({"id": "f%d_%d" % [level, i], "name": person_name,
			"role": Texts.t("roles." + type), "type": type, "key": false,
			"female": person_name.ends_with("а"), "card": clampi(level + (i % 3) - 1, 0, 6),
			"spot": spots[i][0], "cell": spots[i][1]})
	return result


static func alive(level: int) -> Array:
	var dead: Array = GameState.run.get("dead", [])
	return list(level).filter(func(person): return not dead.has(person["id"]))


static func find(id: String) -> Dictionary:
	for level in GameState.positions.size():
		for person in list(level):
			if person["id"] == id:
				return person
	return {}
