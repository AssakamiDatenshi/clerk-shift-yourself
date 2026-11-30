extends RefCounted
## Who looks how: the hero by his purchases and position, every colleague by type, floor and
## place in the staff list. The dictionaries are read by scripts/character_art.gd (the layers
## of the hero) and scripts/cutscene_portrait.gd; the generators of tools/aseprite draw the
## colleagues by the same values.

# hair styles (the numbers of cutscene/hair/s<n> and of tools/aseprite)
const Grooming := preload("res://scripts/grooming.gd")
const Mask := preload("res://scripts/mask.gd")
const BOWL := 0
const NEAT := 1
const SLICK := 2
const LONG := 3
const BALD := 4
const BUN := 5
const CURLY := 6
const MESSY := 7
const PARTED := 8
const CREW := 9
const MULLET := 10
const PERM := 11
const PONY := 12
const BOB := 13
# what a person does at the desk (frames of the "desk" animation of the generators)
const DESK_TYPE := 0
const DESK_PROP := 1    # chin on the hand
const DESK_READ := 2    # a sheet held up
const DESK_PHONE := 3
const DESK_WRITE := 4
const DESK_SIP := 5
const DESK_RELAX := 6   # hands behind the head
const Wardrobe := preload("res://scripts/wardrobe.gd")

## Cloth of the hero's suits: [jacket, trousers, shoes, tie (alpha 0 = none), shirt].
const SUITS := {
	"suit_start": ["a8925a", "5f5640", "6a4a2e", "5f7a3a", "e6e0c4"],
	"suit_grey": ["9298aa", "6c7288", "2b2630", "2d3b6b", "f4f4f8"],
	"suit_corduroy": ["a2673a", "8a8258", "4a2c1c", "00000000", "e8d8b0"],
	"suit_navy": ["25448c", "1d3266", "1c1418", "d63044", "f4f4f8"],
	"suit_pinstripe": ["343a60", "2b3050", "100e16", "ffd23f", "dfe8ff"],
	"suit_charcoal": ["44434f", "33323c", "0d0b10", "21b6b0", "f4f4f8"],
	"suit_burgundy": ["8c1f3c", "3a1c28", "2a0f14", "f4e6b0", "fff4e0"],
	"suit_black": ["1b1925", "14121c", "08070b", "ee1f3c", "ffffff"],
	"suit_white": ["f4f0e0", "e2dcc6", "fbf7ea", "00000000", "35d6d0"],
}
const HERO_HAIR := ["5a3820", "4a2c1a", "17141c"]   # bowl, parted, slicked back
const HERO_STYLE := [BOWL, PARTED, SLICK]
const HERO_GLASSES := [1, 2, 5]

const SKINS := ["f0c29a", "e0a87c", "c98d62", "f6d3b3", "a66a45", "ebb592"]
const HAIRS := ["3b2618", "6b4423", "1c1c24", "b8863b", "8d8d95", "8a2f1d", "d6672f", "e8cf78", "2a1a2e"]
const PANTS := ["35364a", "4a3b46", "2f4446", "5a4a34", "24283c"]
const SHOES := ["231b24", "4a2c1c", "17141c"]
const MUGS := ["e63946", "3a86ff", "ffd23f", "2fae74", "ffffff", "ff7ac8"]
const MALE_HAIR := [NEAT, PARTED, BALD, MULLET, CREW, SLICK,
	MESSY, CURLY]
const FEMALE_HAIR := [LONG, BUN, PERM, PONY, BOB, CURLY]
const MALE_TOPS := ["shirt", "vest", "suspenders", "jacket", "check", "sweater", "stripes", "cardigan"]
const FEMALE_TOPS := ["blouse", "cardigan", "jacket", "sweater", "stripes", "shirt", "vest"]
## Clothes colours by type, so that the types stay readable.
const CLOTHES := {
	"sycophant": ["e2739f", "ef955a", "c873dc", "f2c443", "ff6f7d"],
	"workaholic": ["e4e7ef", "a9c0e0", "cfd8c0", "d8c8b0", "8fa8b8"],
	"gossip": ["4fae9f", "9072da", "d9a93c", "d0603c", "5f9a48"],
}
const GLASSES := [0, 0, 2, 4, 0, 1, 0]
const DESKS := [DESK_TYPE, DESK_PHONE, DESK_READ, DESK_WRITE,
	DESK_PROP, DESK_SIP]
## Key characters: each drawn by hand. Colours are "html" strings, converted in person().
const KEYS := {
	"grimsby": {"skin": "f6d3b3", "hair": "a9a6b4", "style": BUN, "top": "cardigan", "shirt": "74486e",
		"accent": "4a2c4a", "inner": "eadfc8", "glasses": 4, "mood": "grumpy", "earrings": true,
		"desk": DESK_READ},
	"gene": {"skin": "ebb592", "hair": "b09a6a", "style": MESSY, "top": "sweater", "shirt": "948a70",
		"accent": "6a6250", "glasses": 0, "mood": "tired", "freckles": true, "beard": 3, "mug": "b59a6a",
		"desk": DESK_PROP},
	"brooks": {"skin": "eaa486", "hair": "4a2c1c", "style": BALD, "top": "suspenders", "shirt": "e8e0c4",
		"accent": "93302a", "tie": "6a4128", "glasses": 0, "mood": "grumpy", "beard": 1, "belly": true,
		"mug": "ffffff", "desk": DESK_SIP},
	"max": {"skin": "f0c29a", "hair": "14121a", "style": SLICK, "top": "jacket", "shirt": "1f97a8",
		"accent": "86ecf0", "tie": "ff4fa0", "glasses": 0, "mood": "smug", "desk": DESK_PHONE},
	"paula": {"skin": "f6d3b3", "hair": "1c1c24", "style": BOB, "top": "jacket", "shirt": "86233f",
		"accent": "d56a80", "glasses": 2, "mood": "stern", "earrings": true, "desk": DESK_WRITE},
	"edward": {"skin": "f6d3b3", "hair": "f0d474", "style": PARTED, "top": "jacket", "shirt": "3f66c4",
		"accent": "22366e", "tie": "ffd23f", "glasses": 0, "mood": "smile", "badge": true,
		"desk": DESK_READ},
	"sterling": {"skin": "e0a87c", "hair": "d5d0dc", "style": SLICK, "top": "jacket", "shirt": "4c2a66",
		"accent": "ffd23f", "tie": "ffc928", "glasses": 5, "mood": "smug", "desk": DESK_RELAX},
	"inga": {"skin": "f6d3b3", "hair": "dfe4ee", "style": BOB, "top": "jacket", "shirt": "6e809c",
		"accent": "d8e0ee", "inner": "20242c", "glasses": 0, "mood": "stern", "earrings": true,
		"desk": DESK_PHONE},
	"howard": {"skin": "ebb592", "hair": "f0eef2", "style": BALD, "top": "jacket", "shirt": "2a2634",
		"accent": "7a7290", "tie": "b3121f", "bowtie": true, "glasses": 4, "mood": "stern", "beard": 2,
		"desk": DESK_RELAX},
	"roman": {"skin": "e0a87c", "hair": "43180f", "style": NEAT, "top": "jacket", "shirt": "17151f",
		"accent": "d3182c", "inner": "7c1220", "glasses": 0, "mood": "smug", "beard": 3,
		"desk": DESK_WRITE},
}
const COLOR_KEYS := ["skin", "hair", "shirt", "accent", "inner", "tie", "mug"]


## preview may hold "suit", "watch" (model ids), "messy" (0..2) or "look" ({"hair", "glasses", "care"}) to
## show something the hero does not wear yet.
static func hero(preview: Dictionary = {}) -> Dictionary:
	var run: Dictionary = GameState.run
	var suit: String = preview.get("suit", run.get("suit", "suit_start"))
	if not SUITS.has(suit):
		suit = "suit_start"
	var watch: String = preview.get("watch", run.get("watch", ""))
	var bought: Dictionary = preview.get("look", run.get("look", {"hair": 0, "glasses": 0, "care": 0}))
	var hair := clampi(int(bought["hair"]), 0, 2)
	var care := int(bought["care"])
	var level := GameState.level()
	var cloth: Array = SUITS[suit]
	var group := ceili(Wardrobe.tier_of("suit", suit) / 2.0)
	var posture := ""
	if level >= 3:
		posture = "confident"
	elif level <= 1 and care == 0:
		posture = "tired"
	# the Shark (Shift): the boss he will be - black shades, hair slicked back, a smug face
	var shark: bool = preview.get("shark", Mask.worn())
	if shark:
		hair = 2
		posture = "confident"
	return {
		"skin": Color(SKINS[3] if care == 0 else SKINS[0]),
		"hair": Color(HERO_HAIR[hair]), "style": HERO_STYLE[hair], "hw": 7,
		"suit": suit, "shirt": Color(cloth[0]), "pants": Color(cloth[1]), "shoes": Color(cloth[2]),
		"tie": Color(cloth[3]), "inner": Color(cloth[4]), "watch": watch,
		# the boss always wears black shades
		"glasses": 3 if level >= 4 or shark else HERO_GLASSES[clampi(int(bought["glasses"]), 0, 2)],
		"mood": "smug" if shark else "smile" if care >= 2 else "smug" if level >= 3 else "neutral",
		"posture": posture, "face_always": true, "female": false, "car": int(run.get("car", 0)),
		"sprites": ["hero_" + suit, "hero_suit%d" % group, "hero"],
		# the layers of characters/hero (scripts/character_art.gd)
		"face": "smug" if shark else "tired" if posture == "tired" else "smile" if care >= 2 			else "smug" if level >= 3 else "neutral",
		"hair_kind": hair,
		"messy": clampi(int(preview.get("messy", Grooming.stage(run))), 0, 2) if not run.is_empty() else 0,
	}


## Stable look of a staff member: the type decides the colours and habits, the floor the
## posture, the place in the staff list everything else, so neighbours never match.
static func person(info: Dictionary) -> Dictionary:
	var id: String = info["id"]
	var type: String = info.get("type", "workaholic")
	var female: bool = info.get("female", false)
	var level := GameState.level()
	var n := absi(hash(id)) % 12
	var match_id := id.split("_")
	if match_id.size() == 2 and match_id[0].begins_with("f") and match_id[1].is_valid_int():
		level = int(match_id[0].substr(1))
		n = int(match_id[1])
	elif KEYS.has(id):
		level = KEYS.keys().find(id) / 2
	var turn := n / 2   # men and women alternate in the staff list
	var look := {
		"skin": Color(SKINS[(n * 5 + level) % SKINS.size()]),
		"hair": Color(HAIRS[(n * 4 + level * 2) % HAIRS.size()]),
		"style": FEMALE_HAIR[(turn + level * 2) % FEMALE_HAIR.size()] if female
			else MALE_HAIR[(turn + level * 3) % MALE_HAIR.size()],
		"top": FEMALE_TOPS[(turn + level) % FEMALE_TOPS.size()] if female
			else MALE_TOPS[(turn + level * 2) % MALE_TOPS.size()],
		"pants": Color(PANTS[(n + level) % PANTS.size()]),
		"shoes": Color(SHOES[(n + level) % SHOES.size()]),
		"tie": Color(0, 0, 0, 0),
		"glasses": GLASSES[(n + level * 2) % GLASSES.size()],
		"mood": "neutral", "female": female,
		"desk": DESKS[(n + level) % DESKS.size()],
		"posture": "tired" if level <= 1 else "confident" if level >= 3 else "",
		"sprites": [id, "staff_" + type, "staff"],
	}
	if KEYS.has(id):
		var own: Dictionary = KEYS[id]
		for key in own:
			look[key] = Color(str(own[key])) if key in COLOR_KEYS else own[key]
		return look
	var colors: Array = CLOTHES.get(type, CLOTHES["workaholic"])
	look["shirt"] = Color(colors[(n / 3 + n + level) % colors.size()])
	look["accent"] = (look["shirt"] as Color).darkened(0.38)
	if n % 3 == 0:
		look["mug"] = Color(MUGS[(n / 3 + level) % MUGS.size()])
	if n % 5 == 2:
		look["pencil"] = true
	if n % 4 == 1:
		look["badge"] = true
	if female:
		look["earrings"] = (n + level) % 3 != 0
		if (turn + level) % 4 == 3:
			look["headband"] = Color(MUGS[(n + 2) % MUGS.size()])
	else:
		look["beard"] = [0, 1, 0, 0, 3, 2][(turn * 5 + level) % 6]
		if look["top"] in ["shirt", "stripes", "suspenders", "check", "vest"] and (n + level) % 3 != 0:
			look["tie"] = Color(["8a2f3a", "2d4a8a", "2f6a4a", "6a3a7a", "c07a20"][(n + level * 2) % 5])
	look["freckles"] = (n + level) % 7 == 3
	if level >= 3:
		look["mood"] = "smug" if n % 2 == 0 else "neutral"
	elif level <= 1 and n % 2 == 0:
		look["mood"] = "tired"
	match type:
		"sycophant":  # bright clothes, a wide smile, often a bow tie
			look["mood"] = "smile"
			if not female:
				look["tie"] = Color("ffd23f") if turn % 2 == 0 else Color("e0243c")
				look["bowtie"] = turn % 2 == 1
		"workaholic":  # rolled sleeves, a loose tie, a tired face on every floor but the last
			look["rolled"] = level < 3
			look["mood"] = "tired" if level < 3 else "stern"
			if not female:
				look["tie"] = Color("3d4f7a")
			if look["desk"] == DESK_PROP:
				look["desk"] = DESK_WRITE
		"gossip":  # a bright scarf and an open mouth
			look["scarf"] = Color(["ff5d73", "ffd23f", "45d0ff", "b06aff"][(n + level) % 4])
			look["mood"] = "chatty"
			if n % 2 == 0:
				look["desk"] = DESK_PHONE
	if level >= 3 and look["desk"] == DESK_PROP:
		look["desk"] = DESK_RELAX
	return look
