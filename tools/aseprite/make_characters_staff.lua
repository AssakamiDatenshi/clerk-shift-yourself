-- Key people, colleagues, the assistant and the passers-by: one source per person,
-- art_src/characters/<id>.aseprite -> assets/sprites/characters/<id>/<animation>.png.
-- Their looks are those of scripts/looks.gd (copied to data/characters.json); the features
-- below only exist in the art. Mrs. Grimsby has her own generator.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local C = dofile(here .. "lib/characters.lua").init(A)

local file = assert(io.open(A.join(A.root, "tools", "aseprite", "data", "characters.json"), "rb"))
local looks = json.decode(file:read("a"))
file:close()

local H = A.hex

-- hand-set features of the key people
local OWN = {
	gene = { face_shape = "narrow", nose = 3, brows = 1, eyes = 2, pattern = 3, wrinkles = true },
	brooks = { face_shape = "square", moustache = "walrus", nose = "red", brows = 1, mug_band = H("#3a86ff") },
	max = { face_shape = "narrow", brows = 2, eyes = 0, trim = 1, tooth_gold = true, pocket_square = H("#ff4fa0") },
	paula = { face_shape = "narrow", lips = H("#c4263a"), brows = 0, eyes = 0, trim = 1,
		pocket_square = H("#f4f4f8"), necklace = H("#ffc928"), mole = true },
	edward = { face_shape = "square", eyes = 1, nose = 2, trim = 0, pocket_square = H("#ffd23f") },
	sterling = { face_shape = "square", wrinkles = true, brows = 1, nose = 2, tooth_gold = true,
		pocket_square = H("#ffd23f"), brow = H("#8a86a0") },
	inga = { face_shape = "narrow", lips = H("#8e3a62"), eyes = 2, brows = 0, trim = 2,
		necklace = H("#d5dbe6"), earring_color = H("#d5dbe6"), brow = H("#8a93a8") },
	howard = { face_shape = "round", wrinkles = true, brows = 1, nose = 3, brow = H("#b8b4c4"),
		beard_color = H("#f0eef2"), pocket_square = H("#b3121f") },
	roman = { face_shape = "square", brows = 1, nose = 1, eyes = 2, pocket_square = H("#d3182c"),
		brow = H("#2a0c08") },
	assistant = { face_shape = "round", eyes = 1, freckles = true, nose = 1, blush = true, trim = 2,
		pocket = 2, badge = true, gesture = "open" },
}

-- a few passers-by wear something on their heads
local HATS = {
	passerby_0 = { "fedora", "#5a4630", "#2a1c10" },
	passerby_3 = { "phones", "#e63946" },
	passerby_5 = { "flatcap", "#4a5a46" },
	passerby_7 = { "beret", "#d3304a" },
	passerby_9 = { "cap", "#2f6fd8" },
	passerby_10 = { "beanie", "#ffd23f" },
	passerby_13 = { "flatcap", "#7a6a58" },
	passerby_14 = { "phones", "#33e1ff" },
	passerby_16 = { "beret", "#2fae74" },
	passerby_18 = { "fedora", "#3a3a52", "#ffd23f" },
	passerby_19 = { "cap", "#e63946" },
}

local function features(id, look)
	local s = C.spec(id, look)
	local pick = s.pick
	local extra = {}
	local grey = look.hair == "#8d8d95ff" or look.hair == "#cfd0daff"
	extra.wrinkles = grey and pick(3, 6) ~= 0
	extra.pattern = pick(3, 1)
	extra.confident_pads = look.posture == "confident"
	if look.female then
		if pick(3, 7) == 1 then extra.necklace = H(pick(2, 2) == 0 and "#ffc928" or "#f4f4f8") end
		if pick(4, 8) == 2 then extra.stockings = H("#4a3640") end
		if look.style == 5 then extra.hairpin = H("#ffc928") end
		extra.hair_tie = H(({ "#ff5d73", "#33e1ff", "#ffd23f", "#2fae74" })[pick(4, 3) + 1])
	else
		extra.wide = pick(5, 7) == 1
		if pick(3, 9) == 1 then extra.buckle = H("#d5dbe6") end
		if look.top == "jacket" and pick(2, 3) == 0 then
			extra.pocket_square = H(({ "#f4f4f8", "#ffd23f", "#ff7ac8", "#33e1ff" })[pick(4, 6) + 1])
		end
	end
	if pick(3, 5) == 1 then extra.mug_band = H("#f4f4f8") end
	extra.phone_color = H(({ "#2c2838", "#b3202c", "#d8ccb0", "#2c2838" })[pick(4, 2) + 1])
	local hat = HATS[id]
	if hat then
		extra.hat, extra.hat_color = hat[1], H(hat[2])
		extra.hat_band = hat[3] and H(hat[3])
	end
	for k, v in pairs(OWN[id] or {}) do extra[k] = v end
	return C.spec(id, look, extra)
end

local ids = {}
for id in pairs(looks) do
	if id ~= "grimsby" then ids[#ids + 1] = id end
end
table.sort(ids)

for _, id in ipairs(ids) do
	local tags = {}
	for i, tag in ipairs(C.TAGS) do tags[i] = tag end
	if id == "assistant" then tags[#tags + 1] = { "raise_down", 3, 6 } end
	A.sprite("characters/" .. id, { w = 32, h = 32, tags = tags }, function(sheet)
		local s = features(id, looks[id])
		for _, tag in ipairs(tags) do
			local action, way = C.split(tag[1])
			for index = 0, tag[2] - 1 do
				C.draw_person(sheet:canvas { tag = tag[1], frame = index + 1 }, s, action, way, index)
			end
		end
	end)
end

A.done()
