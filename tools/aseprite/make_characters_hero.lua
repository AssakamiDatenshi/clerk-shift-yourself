-- The hero: layers the game puts on top of each other (scripts/character_art.gd):
--   art_src/characters/hero/<suit>.aseprite   groups @body @front @pads
--   art_src/characters/hero/head.aseprite     groups @neutral @smile @smug @tired
--   art_src/characters/hero/{hair,glasses,watch,car}_<x>.aseprite
-- Skin is painted with the ramp of skin_1: the game swaps it for other skins and the dummy.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local C = dofile(here .. "lib/characters.lua").init(A)

local ink = C.ink
-- a warmer, brighter rim than everybody else's: the hero is found at first sight
local RIM = A.hex("#ffe58a78")

-- [jacket, trousers, shoes, tie, shirt] as in scripts/looks.gd (SUITS); "" = no tie
local SUITS = {
	suit_start = { "a8925a", "5f5640", "6a4a2e", "5f7a3a", "e6e0c4" },
	suit_grey = { "9298aa", "6c7288", "2b2630", "2d3b6b", "f4f4f8" },
	suit_corduroy = { "a2673a", "8a8258", "4a2c1c", "", "e8d8b0" },
	suit_navy = { "25448c", "1d3266", "1c1418", "d63044", "f4f4f8" },
	suit_pinstripe = { "343a60", "2b3050", "100e16", "ffd23f", "dfe8ff" },
	suit_charcoal = { "44434f", "33323c", "0d0b10", "21b6b0", "f4f4f8" },
	suit_burgundy = { "8c1f3c", "3a1c28", "2a0f14", "f4e6b0", "fff4e0" },
	suit_black = { "1b1925", "14121c", "08070b", "ee1f3c", "ffffff" },
	suit_white = { "f4f0e0", "e2dcc6", "fbf7ea", "", "35d6d0" },
}
local HAIR = { [0] = "5a3820", "4a2c1a", "17141c" }   -- bowl, parted, slicked back
local WATCHES = { "watch_plastic_red", "watch_plastic_blue", "watch_digital", "watch_calculator",
	"watch_steel", "watch_gold", "watch_chrono" }
local ANCHOR_SUIT = "suit_grey"

local function hero(over)
	local o = over or {}
	local cloth = SUITS[o.suit or ANCHOR_SUIT]
	local look = {
		skin = "#f0c29a", hair = "#" .. HAIR[o.hair or 0], style = 0, hw = 7,
		shirt = "#" .. cloth[1], pants = "#" .. cloth[2], shoes = "#" .. cloth[3],
		tie = cloth[4] ~= "" and ("#" .. cloth[4]) or nil, inner = "#" .. cloth[5],
		glasses = o.glasses or 0, mood = o.mood or "neutral", posture = o.posture or "",
		face_always = true, female = false, desk = 0,
	}
	return C.spec("hero", look, {
		suit = o.suit or ANCHOR_SUIT, hero_style = o.hair or 0, face_shape = "round", eyes = 0, brows = 0,
		nose = 0, pocket = 1, trim = 1, folder = 0, mole = false, blush = false, gesture = "open",
		brow = A.hex("#4a2c1a"), watch = o.watch, car = o.car or 0,
	})
end

local PARTS = { "body", "pads", "head", "hair", "glasses", "front", "watch", "key", "case", "pin" }

local function render(spec, action, way, index)
	local P = { hero = true }
	for _, name in ipairs(PARTS) do P[name] = A.canvas(32, 32) end
	C.frame(P, spec, action, way == "right" and "left" or way, index)
	return P
end

local function alpha(canvas, layer, x, y)
	local img = canvas.images[layer]
	if not img then return 0 end
	return app.pixelColor.rgbaA(img:getPixel(x, y))
end

--- Outlines a part and keeps its outline from painting over what lies under it.
--- below: list of canvases under it. keep_ink: a thing in front keeps its dark outline.
local function finish(target, part, below, options)
	target:paste(part, 0, 0)
	if options.outline ~= false then target:outline(ink, { rim = options.rim ~= false and RIM or nil }) end
	for y = 0, 31 do
		for x = 0, 31 do
			local solid, any = false, false
			for _, under in ipairs(below) do
				if alpha(under, "color", x, y) > 0 or alpha(under, "shade", x, y) > 0 then solid = true end
				if alpha(under, "color", x, y) > 0 or alpha(under, "outline", x, y) > 0 then any = true end
			end
			local own = alpha(target, "color", x, y) > 0 or alpha(target, "shade", x, y) > 0
			if solid and not own and not options.keep_ink then
				local img = target.images.outline
				if img then img:drawPixel(x, y, A.clear) end
			end
			if (solid or any) and not own then
				local img = target.images.shadow
				if img then img:drawPixel(x, y, A.clear) end
			end
		end
	end
end

--- Draws every frame of one source. groups: { name, spec, part, below = {...}, options }.
local function source(path, groups)
	local names
	if groups[1].name ~= "" then
		names = {}
		for i, g in ipairs(groups) do names[i] = g.name end
	end
	A.sprite("characters/hero/" .. path, { w = 32, h = 32, tags = C.TAGS, groups = names }, function(sheet)
		for _, tag in ipairs(C.TAGS) do
			local action, way = C.split(tag[1])
			for index = 0, tag[2] - 1 do
				local cache = {}
				for _, g in ipairs(groups) do
					local P = cache[g.spec] or render(g.spec, action, way, index)
					cache[g.spec] = P
					local target = sheet:canvas { tag = tag[1], frame = index + 1, group = g.name ~= "" and g.name or nil }
					local below = {}
					for _, part in ipairs(g.below or {}) do
						-- what lies under, with its own outline
						local under = A.canvas(32, 32)
						under:paste(P[part], 0, 0)
						under:outline(ink)
						below[#below + 1] = under
					end
					finish(target, P[g.part], below, g)
					if way == "right" then target:flip() end
				end
			end
		end
	end)
end

local names = {}
for suit in pairs(SUITS) do names[#names + 1] = suit end
table.sort(names)
for _, suit in ipairs(names) do
	local spec = hero { suit = suit }
	source(suit, {
		{ name = "body", spec = spec, part = "body" },
		{ name = "front", spec = spec, part = "front", below = { "body", "head" }, keep_ink = true },
		{ name = "pads", spec = spec, part = "pads", below = { "body" } },
	})
end

source("head", {
	{ name = "neutral", spec = hero { mood = "neutral" }, part = "head", below = { "body" } },
	{ name = "smile", spec = hero { mood = "smile" }, part = "head", below = { "body" } },
	{ name = "smug", spec = hero { mood = "smug" }, part = "head", below = { "body" } },
	{ name = "tired", spec = hero { mood = "tired", posture = "tired" }, part = "head", below = { "body" } },
})

for kind = 0, 2 do
	source("hair_" .. kind, {
		{ name = "", spec = hero { hair = kind }, part = "hair", below = { "body", "head" } },
	})
end

for _, kind in ipairs({ 1, 2, 3, 5 }) do
	source("glasses_" .. kind, {
		{ name = "", spec = hero { glasses = kind }, part = "glasses", outline = false },
	})
end

for _, watch in ipairs(WATCHES) do
	source(watch, {
		{ name = "", spec = hero { watch = watch }, part = "watch", below = { "body" }, keep_ink = true, rim = false },
	})
end

source("car_1", { { name = "", spec = hero { car = 3 }, part = "key", outline = false } })
source("car_2", { { name = "", spec = hero { car = 3 }, part = "case", below = { "body" }, keep_ink = true } })
source("car_3", { { name = "", spec = hero { car = 3 }, part = "pin", outline = false } })

A.done()
