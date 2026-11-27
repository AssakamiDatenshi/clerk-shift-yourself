extends RefCounted
## The line of houses and the things standing on the pavement, in world pixels. PNG files
## (bottom centre on the ground line): street/office, street/<place id>, street/alley,
## street/house_<sign or number>; street props: street/lamp, street/<prop>.

const Map := preload("res://scripts/street_map.gd")

const SIGN_Y := Map.GROUND - 58.0     # top of the neon sign of every shop


static func override_name(house: Dictionary, index: int) -> String:
	if house.has("id"):
		return "street/" + str(house["id"])
	return "street/house_" + str(house.get("sign", index))


## A PNG standing with its bottom centre (or its origin slice) on "at".
static func _picture(ci: CanvasItem, sprite_name: String, at: Vector2, frame: int = 0) -> void:
	var found: RefCounted = Art.sprite(sprite_name)
	if found:
		found.draw(ci, at, mini(frame, found.frames - 1), Color.WHITE,
			Vector2(found.size.x / 2.0, found.size.y))


## One house of the line. open: false for a place the hero cannot enter yet.
static func house(ci: CanvasItem, data: Dictionary, index: int, open: bool) -> void:
	var middle := float(data["x"]) + float(data["w"]) / 2.0
	# frame 0: open, frame 1: a place not open to the hero yet
	_picture(ci, override_name(data, index), Vector2(middle, Map.GROUND), 0 if open else 1)


## The dark passage between two houses.
static func alley(ci: CanvasItem) -> void:
	var area := Map.ALLEY
	_picture(ci, "street/alley", Vector2(area.position.x + area.size.x / 2.0, Map.GROUND))


# ---------------------------------------------------------------- on the pavement

## Drawn from the point where the thing stands.
static func lamp(ci: CanvasItem) -> void:
	_picture(ci, "street/lamp", Vector2.ZERO)


static func traffic_light(ci: CanvasItem, state: int) -> void:
	_picture(ci, "street/traffic_light_%d" % state, Vector2.ZERO)


static func prop(ci: CanvasItem, kind: String) -> void:
	_picture(ci, "street/" + kind, Vector2.ZERO)
