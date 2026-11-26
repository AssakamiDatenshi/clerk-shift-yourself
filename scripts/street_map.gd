extends RefCounted
## Geometry of the evening street, in world pixels. The screen shows the world ZOOM times
## larger, so a part of 320 x 168 world pixels is visible under the top bar.
## Visual layout only: no gameplay numbers.

const ZOOM := 2
const TOP := 24                    # top bar on the screen, screen pixels
const SEEN := Vector2(320, 168)    # visible part of the world

const WIDTH := 1840.0
const GROUND := 84.0               # the line where the facades stand
const ROAD_TOP := 112.0            # kerb of the far pavement
const ROAD_BOTTOM := 156.0         # kerb of the near pavement
const FAR_WALK := Vector2(89, 110)    # feet of people on the far pavement: from, to
const NEAR_WALK := Vector2(160, 167)  # and on the near one
const HERO_WALK := Vector2(89, 110)
const LANES := [132.0, 151.0]      # where the wheels stand: the far lane, the near lane
const LANE_DIRS := [-1, 1]         # traffic keeps to the right
const CROSSINGS := [264.0, 710.0, 1250.0, 1610.0]   # middle of every zebra
const CROSS_HALF := 20.0
const LAMPS := [40.0, 190.0, 350.0, 530.0, 660.0, 924.0, 1070.0, 1200.0, 1430.0, 1570.0, 1780.0]

const OFFICE_DOOR := 100.0
const START := Vector2(330, 100)   # the walk from the office ends and the evening begins here
const REACH := 40.0                # how near a door the hero has to be
const ALLEY := Rect2(1490, 0, 60, 84)   # the dark passage between two houses
const ALLEY_DEPTH := 64.0          # how far up the hero can step into it
const ALLEY_MARGIN := 9.0

const PLACES := [  # id, x of the door, neon colour; "home" stays last
	["food", 245.0, Color("ff9f45")], ["bar", 440.0, Color("ff3ea5")], ["watch", 620.0, Color("33e1ff")],
	["cards", 800.0, Color("ffd23f")], ["pharmacy", 890.0, Color("4dff7a")], ["atelier", 980.0, Color("b56bff")], ["barber", 1160.0, Color("5dffb0")], ["cars", 1340.0, Color("ff7a2f")],
	["alley", 1520.0, Color("ff2b3a")], ["home", 1700.0, Color("c8d6ff")]]

## The line of houses from left to right, without gaps (the alley is the passage between two
## of them). h: height above the pavement. id: a place of PLACES or the office. sign: a shop
## that is only scenery. style: windows and walls. extra: fire escape, tank, aerial...
const BUILDINGS := [
	{"x": 0, "w": 200, "h": 132, "id": "office", "wall": "46507a", "style": "glass"},
	{"x": 200, "w": 90, "h": 98, "id": "food", "wall": "7a4a3a", "style": "plain", "extra": "escape"},
	{"x": 290, "w": 90, "h": 66, "sign": "video", "wall": "6a3f5e", "style": "brick", "neon": "33e1ff", "extra": "aerial"},
	{"x": 380, "w": 120, "h": 78, "id": "bar", "wall": "5a2f63", "style": "brick"},
	{"x": 500, "w": 60, "h": 62, "sign": "photo", "wall": "3f5a62", "style": "tile", "neon": "5dffb0", "extra": "ac"},
	{"x": 560, "w": 120, "h": 104, "id": "watch", "wall": "2f4a6e", "style": "tile", "extra": "tank"},
	{"x": 680, "w": 60, "h": 72, "wall": "6e5640", "style": "brick", "extra": "escape"},
	{"x": 740, "w": 120, "h": 68, "id": "cards", "wall": "62583a", "style": "plain", "extra": "ac"},
	{"x": 860, "w": 60, "h": 96, "id": "pharmacy", "wall": "47406e", "style": "plain", "extra": "aerial"},
	{"x": 920, "w": 120, "h": 88, "id": "atelier", "wall": "4a3470", "style": "brick", "extra": "escape"},
	{"x": 1040, "w": 60, "h": 62, "wall": "3a5a4e", "style": "tile", "extra": "tank"},
	{"x": 1100, "w": 120, "h": 76, "id": "barber", "wall": "2f5e58", "style": "tile", "extra": "aerial"},
	{"x": 1220, "w": 60, "h": 108, "sign": "post", "wall": "5e3448", "style": "brick", "neon": "ffd23f", "extra": "ac"},
	{"x": 1280, "w": 120, "h": 64, "id": "cars", "wall": "353a52", "style": "glass"},
	{"x": 1400, "w": 90, "h": 94, "wall": "463050", "style": "brick", "extra": "ac"},
	{"x": 1550, "w": 90, "h": 74, "sign": "cinema", "wall": "58305a", "style": "plain", "neon": "ff3ea5", "extra": "tank"},
	{"x": 1640, "w": 120, "h": 112, "id": "home", "wall": "3d4a74", "style": "brick", "extra": "aerial"},
	{"x": 1760, "w": 80, "h": 70, "wall": "55485a", "style": "plain", "extra": "escape"}]


## x of every door people may come out of or disappear into.
static func doors() -> Array:
	var result: Array = []
	for house in BUILDINGS:
		var id: String = house.get("id", "")
		if id == "office":
			result.append(OFFICE_DOOR)
		elif id != "":
			result.append(float(house["x"]) + float(house["w"]) / 2.0)
		else:
			result.append(float(house["x"]) + float(house["w"]) - 16.0)
	return result


static func place(id: String) -> Array:
	for entry in PLACES:
		if entry[0] == id:
			return entry
	return []


## True on the roadway, between the two kerbs.
static func on_road(y: float) -> bool:
	return y >= ROAD_TOP and y <= ROAD_BOTTOM


## The zebra a point of the road belongs to, or -1.
static func crossing_at(x: float) -> int:
	for i in CROSSINGS.size():
		if absf(x - float(CROSSINGS[i])) <= CROSS_HALF:
			return i
	return -1
