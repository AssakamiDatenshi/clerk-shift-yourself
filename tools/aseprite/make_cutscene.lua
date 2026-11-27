-- The art of the scene in the alley (scripts/reprisal.gd).
-- Output: art_src/cutscene/*.aseprite -> assets/sprites/cutscene/...
--   powershell -ExecutionPolicy Bypass -File tools\aseprite\generate.ps1 -Name cutscene
-- The layers of the close-up faces (head, hair, eyes ... body, extra, axe_hand) are drawn in
-- the key colours of data/cutscene.json and their shades; the game swaps them for the colours
-- of the person (scripts/cutscene_portrait.gd). Their shapes follow the small sprites of
-- scripts/char_painter.gd: the same fourteen hair styles, five kinds of glasses, nine tops
-- and nine suits. All of them are 128x150 and lie on top of each other.
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")

local sqrt, floor, random = math.sqrt, math.floor, math.random

local file = assert(io.open(A.join(A.root, "data", "cutscene.json"), "rb"))
local settings = json.decode(file:read("a"))
file:close()
local function key(material) return A.ramp(A.hex(settings.keys[material])) end
local skin, hair, shirt, accent = key("skin"), key("hair"), key("shirt"), key("accent")
local inner, tie, lip, extra = key("inner"), key("tie"), key("lip"), key("extra")

local ink = A.color("ink")
local white, pure = A.color("white"), A.color("pure_white")
local gold, gold_light = A.color("gold"), A.color("gold_light")
local mouth_dark, teeth, teeth_shade = A.hex("#35101a"), A.hex("#f6f1e4"), A.hex("#c9bfb4")
local iris, pupil, eye_white = A.hex("#3a2c4e"), A.hex("#0d0912"), A.hex("#eeeaf2")
local blood = { A.hex("#c8102e"), A.hex("#8e0a24"), A.hex("#ee2a3a") }
local neon_pink, neon_cyan, neon_orange = A.color("neon_pink"), A.color("neon_cyan"), A.color("neon_orange")

local FW, FH = 128, 150

-- ---------------------------------------------------------------- helpers

-- one tagged file whose frames are drawn by the functions of "list" = { {tag, draw}, ... }
local function tagged(path, w, h, list, after)
	local tags = {}
	for _, item in ipairs(list) do tags[#tags + 1] = { item[1], 1 } end
	A.sprite(path, { w = w, h = h, tags = tags }, function(s)
		for _, item in ipairs(list) do
			local c = s:canvas({ tag = item[1], frame = 1 })
			item[2](c)
			if after then after(c) end
		end
	end)
end

-- points mirrored about the middle of a portrait
local function flip(points)
	local out = {}
	for i = 1, #points, 2 do
		out[i], out[i + 1] = FW - points[i], points[i + 1]
	end
	return out
end

-- a polyline of the given thickness
local function stroke(c, points, width, color)
	for i = 1, #points - 3, 2 do
		local x0, y0, x1, y1 = points[i], points[i + 1], points[i + 2], points[i + 3]
		local steps = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
		for s = 0, steps do
			local x = floor(x0 + (x1 - x0) * s / steps + 0.5)
			local y = floor(y0 + (y1 - y0) * s / steps + 0.5)
			if width <= 1 then
				c:px(x, y, color)
			elseif width == 2 then
				c:rect(x, y, 2, 2, color)
			else
				c:disc(x, y, width // 2, color)
			end
		end
	end
end

local function outlined(c) c:outline(ink) end

-- ---------------------------------------------------------------- head

local MALE = { 38, 34, 44, 28, 52, 25, 76, 25, 84, 28, 90, 34, 94, 44, 95, 62, 93, 78, 89, 91, 80, 101, 72, 106,
	56, 106, 48, 101, 39, 91, 35, 78, 33, 62, 34, 44 }
local FEMALE = { 39, 34, 45, 28, 52, 25, 76, 25, 83, 28, 89, 34, 93, 44, 94, 62, 91, 76, 85, 89, 75, 101, 68, 105,
	60, 105, 53, 101, 43, 89, 37, 76, 34, 62, 35, 44 }

local function head(c, female)
	-- ears first, the face covers their inner edge
	for _, x in ipairs({ 33, 95 }) do
		c:ellipse(x, 68, 5, 10, skin.base)
		c:ellipse(x, 68, 2, 5, skin.shade)
	end
	c:poly(female and FEMALE or MALE, skin.base)
	-- the sides of the face turning away, the hollows of the cheeks
	local left = female and { 35, 46, 38, 52, 38, 74, 44, 88, 53, 100, 43, 89, 37, 76, 34, 62 }
		or { 34, 46, 38, 52, 38, 76, 43, 90, 52, 100, 39, 91, 35, 78, 33, 62 }
	c:poly(left, skin.shade)
	c:poly(flip(left), skin.shade)
	if not female then
		stroke(c, { 41, 76, 46, 84 }, 2, skin.shade)
		stroke(c, { 87, 76, 81, 84 }, 2, skin.shade)
		c:rect(59, 101, 10, 2, skin.shade)   -- the cleft of the chin
	else
		c:dither(41, 74, 8, 5, A.mix(skin.base, skin.shade, 1), 0, true)
		c:dither(79, 74, 8, 5, skin.shade, 1, true)
	end
	-- sockets, forehead, nose
	c:rect(40, 55, 19, 2, skin.shade)
	c:rect(69, 55, 19, 2, skin.shade)
	c:ellipse(58, 36, 12, 4, skin.light)
	stroke(c, { 67, 58, 69, 74, 70, 76 }, 2, skin.shade)
	c:rect(64, 66, 2, 9, skin.light)
	c:rect(58, 77, 12, 2, skin.shade)
	c:rect(59, 76, 3, 2, skin.dark)
	c:rect(67, 76, 3, 2, skin.dark)
	c:rect(63, 74, 3, 2, skin.shine)
	c:rect(60, 99, 8, 1, skin.light)
end

tagged("cutscene/head", FW, FH, {
	{ "male", function(c) head(c, false) end },
	{ "female", function(c) head(c, true) end },
}, outlined)

-- ---------------------------------------------------------------- eyes

-- one eye around (cx, 63); side -1 is the left one of the picture
local function eye(c, cx, side, kind, female)
	local function opening(points)
		c:poly(points, eye_white)
	end
	if kind == "calm" or kind == "smirk" then
		local top = (kind == "smirk" and 61 or 60)
		opening({ cx - 10, 63, cx - 5, top, cx + 5, top, cx + 10, 63, cx + 5, 67, cx - 5, 67 })
		c:rect(cx - 3, top, 7, 67 - top, iris)
		c:rect(cx - 1, top + 1, 3, 4, pupil)
		c:rect(cx - 2, top + 2, 2, 1, pure)
		stroke(c, { cx - 10, 62, cx - 5, top - 1, cx + 5, top - 1, cx + 10, 62 }, 2, ink)
		stroke(c, { cx - 8, top - 4, cx + 7, top - 4 }, 1, skin.shade)
		stroke(c, { cx - 6, 68, cx + 6, 68 }, 1, skin.dark)
		if kind == "smirk" then c:rect(cx - 6, 66, 13, 1, skin.shade) end
	else
		local ry = kind == "wild" and 8 or kind == "surprise" and 9 or 9
		local rx = kind == "fear" and 11 or 10
		c:ellipse(cx, 63, rx + 1, ry + 1, ink)
		c:ellipse(cx, 63, rx, ry - 1, eye_white)
		if kind == "surprise" then
			c:disc(cx, 63, 4, iris)
			c:disc(cx, 63, 2, pupil)
			c:rect(cx - 3, 60, 2, 2, pure)
		elseif kind == "wild" then
			c:disc(cx - side, 63, 3, iris)
			c:disc(cx - side, 63, 1, pupil)
			c:px(cx - side - 2, 61, pure)
			stroke(c, { cx - 8, 73, cx + 8, 73 }, 1, skin.dark)
		else
			c:disc(cx - side, 62, 1, pupil)
			c:px(cx - side - 1, 61, pure)
			stroke(c, { cx - 9, 73, cx - 4, 75, cx, 73, cx + 4, 75, cx + 9, 73 }, 1, skin.dark)
			c:rect(cx - 6, 70, 13, 1, A.hex("#d8d4e0"))
		end
		stroke(c, { cx - rx, 53, cx, 51, cx + rx, 53 }, 1, skin.shade)
	end
	if female then
		local x = cx + 10 * side
		stroke(c, { x, 61, x + 4 * side, 57 }, 2, ink)
		stroke(c, { x - 3 * side, 59, x, 55 }, 1, ink)
	end
end

local eyes = {}
for _, kind in ipairs({ "calm", "smirk", "wild", "surprise", "fear" }) do
	for _, female in ipairs({ false, true }) do
		eyes[#eyes + 1] = { kind .. (female and "_f" or ""), function(c)
			eye(c, 49, -1, kind, female)
			eye(c, 79, 1, kind, female)
		end }
	end
end
tagged("cutscene/eyes", FW, FH, eyes)

-- ---------------------------------------------------------------- brows

local function brows(c, left, right)
	c:poly(left, hair.dark)
	c:poly(right or flip(left), hair.dark)
end

tagged("cutscene/brows", FW, FH, {
	{ "calm", function(c) brows(c, { 38, 53, 47, 49, 60, 51, 60, 54, 47, 53, 38, 56 }) end },
	{ "calm_grim", function(c) brows(c, { 38, 48, 50, 49, 60, 55, 59, 58, 49, 53, 38, 52 }) end },
	{ "smirk", function(c)
		brows(c, { 38, 53, 50, 52, 60, 53, 60, 56, 50, 55, 38, 56 },
			{ 68, 49, 78, 42, 91, 45, 91, 49, 79, 46, 69, 53 })
	end },
	{ "wild", function(c) brows(c, { 36, 42, 48, 43, 61, 51, 59, 54, 47, 47, 37, 46 }) end },
	{ "surprise", function(c) brows(c, { 37, 47, 47, 40, 59, 43, 59, 46, 47, 44, 38, 51 }) end },
	{ "fear", function(c) brows(c, { 37, 50, 48, 47, 58, 39, 61, 43, 50, 51, 38, 54 }) end },
})

-- ---------------------------------------------------------------- mouths

local function closed(c, line, low)
	stroke(c, line, 2, lip.dark)
	if low then c:rect(58, low, 13, 2, lip.base) end
	if low then c:rect(60, low + 3, 9, 1, skin.shade) end
end

tagged("cutscene/mouth", FW, FH, {
	{ "calm", function(c) closed(c, { 53, 89, 63, 88, 74, 89 }, 91) end },
	{ "calm_smile", function(c)
		closed(c, { 52, 86, 57, 90, 64, 91, 70, 90, 75, 86 }, 93)
		c:px(51, 85, skin.dark)
		c:px(77, 85, skin.dark)
	end },
	{ "calm_grim", function(c) closed(c, { 53, 92, 58, 88, 64, 87, 70, 88, 74, 92 }, 91) end },
	{ "smirk", function(c)
		closed(c, { 54, 90, 63, 90, 70, 88, 76, 84 }, 92)
		stroke(c, { 79, 80, 80, 84, 78, 87 }, 1, skin.dark)
		c:rect(62, 89, 8, 1, lip.light)
	end },
	{ "wild", function(c)
		c:poly({ 44, 82, 53, 86, 64, 87, 75, 86, 84, 82, 79, 93, 71, 99, 57, 99, 49, 93 }, mouth_dark)
		c:poly({ 48, 85, 56, 87, 64, 88, 72, 87, 80, 85, 77, 91, 51, 91 }, teeth)
		c:poly({ 55, 96, 73, 96, 70, 98, 58, 98 }, teeth_shade)
		for x = 55, 73, 6 do c:rect(x, 88, 1, 3, teeth_shade) end
		stroke(c, { 44, 82, 53, 86, 64, 87, 75, 86, 84, 82 }, 1, lip.dark)
		stroke(c, { 44, 82, 49, 93, 57, 99, 71, 99, 79, 93, 84, 82 }, 2, lip.dark)
		stroke(c, { 41, 78, 43, 83 }, 1, skin.dark)
		stroke(c, { 87, 78, 85, 83 }, 1, skin.dark)
	end },
	{ "surprise", function(c)
		c:ellipse(64, 91, 8, 8, lip.base)
		c:ellipse(64, 91, 5, 6, mouth_dark)
		c:rect(61, 86, 7, 2, teeth)
	end },
	{ "fear", function(c)
		c:poly({ 50, 89, 57, 85, 71, 85, 78, 89, 76, 100, 68, 97, 60, 97, 52, 100 }, mouth_dark)
		c:poly({ 54, 88, 58, 86, 70, 86, 74, 88, 73, 90, 55, 90 }, teeth)
		c:rect(57, 94, 15, 3, teeth_shade)
		for x = 58, 70, 5 do
			c:rect(x, 86, 1, 4, teeth_shade)
			c:rect(x, 94, 1, 3, mouth_dark)
		end
		stroke(c, { 52, 100, 50, 89, 57, 85, 71, 85, 78, 89, 76, 100 }, 1, lip.base)
	end },
})

-- ---------------------------------------------------------------- glasses and beards

local function temples(c, color)
	stroke(c, { 37, 59, 31, 62 }, 2, color)
	stroke(c, { 90, 59, 96, 62 }, 2, color)
end

tagged("cutscene/glasses", FW, FH, {
	{ "g1", function(c)
		local frame, lens = A.hex("#2b1f33"), A.hex("#dff4ff2c")
		for _, x in ipairs({ 36, 67 }) do
			c:rect(x + 3, 55, 19, 17, lens)
			c:rect(x, 52, 25, 4, frame)
			c:rect(x, 72, 25, 3, frame)
			c:rect(x, 55, 3, 18, frame)
			c:rect(x + 22, 55, 3, 18, frame)
			stroke(c, { x + 5, 69, x + 10, 58 }, 1, A.hex("#ffffff70"))
		end
		c:rect(61, 58, 6, 3, frame)
		temples(c, frame)
	end },
	{ "g2", function(c)
		local frame, lens = A.hex("#aab0c8"), A.hex("#dff4ff1c")
		for _, x in ipairs({ 37, 68 }) do
			c:rect(x + 1, 55, 22, 18, lens)
			c:frame(x, 54, 24, 20, frame)
			stroke(c, { x + 4, 69, x + 9, 58 }, 1, A.hex("#ffffff80"))
		end
		stroke(c, { 61, 58, 67, 58 }, 1, frame)
		temples(c, frame)
	end },
	{ "g3", function(c)
		local black = A.hex("#07060c")
		c:poly({ 35, 54, 62, 54, 61, 66, 55, 73, 43, 73, 37, 67 }, black)
		c:poly(flip({ 35, 54, 62, 54, 61, 66, 55, 73, 43, 73, 37, 67 }), black)
		c:rect(58, 55, 12, 3, black)
		temples(c, black)
		for _, x in ipairs({ 40, 72 }) do
			stroke(c, { x, 66, x + 9, 57 }, 2, A.hex("#8fa4e0"))
			stroke(c, { x + 6, 69, x + 11, 64 }, 1, neon_pink)
		end
		c:rect(36, 54, 25, 1, A.hex("#5a5870"))
		c:rect(67, 54, 25, 1, A.hex("#5a5870"))
	end },
	{ "g4", function(c)
		local frame, lens = A.hex("#8a3a2a"), A.hex("#dff4ff22")
		for _, x in ipairs({ 49, 79 }) do
			c:disc(x, 63, 12, lens)
			for step = 0, 359, 3 do
				local a = math.rad(step)
				c:rect(floor(x + math.cos(a) * 12.4), floor(63 + math.sin(a) * 12.4), 2, 2, frame)
			end
			stroke(c, { x - 8, 66, x - 3, 56 }, 1, A.hex("#ffffff80"))
		end
		stroke(c, { 61, 60, 67, 60 }, 2, frame)
		temples(c, frame)
	end },
	{ "g5", function(c)
		local bar, rim, lens = A.hex("#ffd23f"), A.hex("#d6a42c"), A.hex("#7a3f6a8c")
		local left = { 37, 56, 61, 56, 60, 67, 53, 74, 43, 72, 38, 65 }
		c:poly(left, lens)
		c:poly(flip(left), lens)
		for _, points in ipairs({ left, flip(left) }) do
			local closed_line = {}
			for i, v in ipairs(points) do closed_line[i] = v end
			closed_line[#closed_line + 1] = points[1]
			closed_line[#closed_line + 1] = points[2]
			stroke(c, closed_line, 1, rim)
		end
		c:rect(36, 53, 56, 2, bar)
		c:rect(61, 60, 6, 2, rim)
		temples(c, rim)
		for _, x in ipairs({ 42, 72 }) do stroke(c, { x, 66, x + 7, 58 }, 1, A.hex("#ffd7ef")) end
	end },
})

tagged("cutscene/beard", FW, FH, {
	{ "b1", function(c)
		c:poly({ 49, 88, 56, 80, 64, 82, 72, 80, 79, 88, 71, 86, 64, 86, 57, 86 }, hair.base)
		stroke(c, { 54, 83, 62, 83 }, 1, hair.light)
		stroke(c, { 66, 85, 74, 84 }, 1, hair.shade)
	end },
	{ "b2", function(c)
		c:poly({ 35, 68, 40, 76, 50, 82, 58, 79, 64, 81, 70, 79, 78, 82, 88, 76, 93, 68, 92, 88, 83, 102, 74, 112,
			54, 112, 45, 102, 36, 88 }, hair.base)
		for i = 0, 40 do
			local x, y = 40 + (i * 23) % 48, 86 + (i * 11) % 22
			stroke(c, { x, y, x + (x < 64 and 1 or -1), y + 3 }, 1, i % 3 == 0 and hair.light or hair.shade)
		end
		c:outline(ink)
	end },
	{ "b3", function(c)
		local jaw = { 38, 76, 48, 82, 64, 80, 80, 82, 90, 76, 88, 91, 78, 101, 70, 104, 58, 104, 50, 101, 40, 91 }
		local scratch = A.canvas(FW, FH)
		scratch:poly(jaw, skin.shade)
		for y = 76, 104 do
			for x = 36, 92 do
				if scratch:covered(x, y) and (x + y) % 2 == 0 and (x * 7 + y * 3) % 5 ~= 0 then
					c:px(x, y, (x + y) % 6 == 0 and skin.dark or skin.shade)
				end
			end
		end
	end },
})

-- ---------------------------------------------------------------- hair

local function lock(c, points) c:poly(points, hair.base) end
local function shine(c, points) stroke(c, points, 2, hair.light) end
local function fold(c, points) stroke(c, points, 2, hair.shade) end
local function curls(c, list)
	for _, p in ipairs(list) do c:disc(p[1], p[2], p[3], hair.base) end
	for i, p in ipairs(list) do
		stroke(c, { p[1] - p[3] // 2, p[2] - 1, p[1], p[2] - p[3] // 2 - 1, p[1] + p[3] // 2, p[2] - 1 }, 1,
			i % 2 == 0 and hair.light or hair.shade)
	end
end

local hair_front = {
	function(c)  -- 0 bowl: a round dome and a ruler-straight fringe
		lock(c, { 28, 68, 28, 38, 34, 24, 48, 15, 64, 13, 80, 15, 94, 24, 100, 38, 100, 68, 91, 64, 91, 42, 37, 42, 37, 64 })
		shine(c, { 40, 24, 52, 19, 66, 18 })
		shine(c, { 34, 36, 40, 28 })
		fold(c, { 37, 39, 90, 39 })
		for x = 42, 86, 9 do stroke(c, { x, 30, x + 1, 38 }, 1, hair.shade) end
	end,
	function(c)  -- 1 neat
		lock(c, { 31, 60, 31, 34, 42, 22, 64, 18, 86, 22, 97, 34, 97, 56, 91, 56, 90, 40, 80, 34, 58, 36, 44, 39, 39, 45, 37, 60 })
		shine(c, { 44, 28, 60, 23, 74, 25 })
		fold(c, { 80, 28, 92, 38 })
	end,
	function(c)  -- 2 slick: combed straight back, a high shine
		lock(c, { 32, 62, 31, 35, 39, 21, 54, 13, 76, 12, 91, 19, 98, 34, 97, 58, 91, 56, 89, 37, 79, 30, 66, 31, 60, 28, 48, 32, 40, 38, 38, 48, 37, 62 })
		shine(c, { 44, 24, 58, 18, 78, 18, 90, 28 })
		shine(c, { 52, 26, 66, 23, 80, 25 })
		fold(c, { 38, 34, 48, 26, 62, 22 })
		fold(c, { 62, 28, 78, 27, 92, 40 })
	end,
	function(c)  -- 3 long
		lock(c, { 28, 42, 36, 24, 52, 17, 76, 17, 92, 24, 100, 42, 103, 80, 99, 110, 91, 100, 92, 58, 88, 42, 74, 32, 66, 40, 52, 35, 40, 46, 36, 60, 37, 100, 29, 110, 25, 80 })
		shine(c, { 40, 28, 54, 22, 70, 23 })
		fold(c, { 31, 50, 30, 84, 33, 102 })
		fold(c, { 97, 50, 98, 84, 95, 100 })
	end,
	function(c)  -- 4 bald: tufts over the ears and a shine on top
		local tuft = { 31, 54, 36, 43, 40, 46, 38, 56, 38, 70, 34, 72, 30, 66 }
		lock(c, tuft)
		lock(c, flip(tuft))
		stroke(c, { 55, 30, 62, 27, 72, 29 }, 1, hair.base)
		stroke(c, { 58, 33, 68, 31 }, 1, hair.shade)
		c:rect(48, 33, 7, 2, skin.shine)
		c:rect(50, 31, 3, 1, pure)
	end,
	function(c)  -- 5 bun
		c:ellipse(64, 15, 17, 12, hair.base)
		lock(c, { 31, 60, 32, 36, 43, 23, 64, 19, 85, 23, 96, 36, 97, 60, 91, 56, 88, 39, 76, 31, 64, 34, 52, 31, 40, 39, 37, 56 })
		shine(c, { 55, 9, 66, 7 })
		shine(c, { 42, 29, 56, 24 })
		fold(c, { 52, 22, 64, 25, 76, 22 })
	end,
	function(c)  -- 6 curly
		curls(c, { { 36, 34, 10 }, { 48, 24, 11 }, { 64, 20, 12 }, { 80, 24, 11 }, { 92, 34, 10 }, { 31, 48, 9 },
			{ 97, 48, 9 }, { 29, 62, 8 }, { 99, 62, 8 }, { 54, 31, 8 }, { 74, 31, 8 } })
	end,
	function(c)  -- 7 messy
		lock(c, { 31, 62, 27, 42, 35, 37, 30, 24, 43, 27, 45, 11, 56, 22, 67, 7, 73, 21, 88, 13, 87, 27, 101, 26, 93, 37, 101, 44, 96, 62, 91, 52, 86, 40, 78, 44, 72, 34, 62, 42, 54, 34, 45, 43, 38, 40, 36, 62 })
		shine(c, { 46, 20, 52, 28 })
		shine(c, { 66, 16, 68, 28 })
		fold(c, { 82, 24, 90, 36 })
		fold(c, { 36, 32, 40, 38 })
	end,
	function(c)  -- 8 parted: a side parting with a sweep to one side
		lock(c, { 31, 62, 30, 37, 39, 23, 52, 18, 50, 26, 62, 13, 84, 15, 97, 27, 99, 58, 91, 56, 90, 43, 82, 36, 70, 41, 56, 38, 49, 30, 42, 36, 37, 46, 37, 62 })
		stroke(c, { 50, 18, 49, 30 }, 2, hair.dark)
		shine(c, { 58, 24, 72, 19, 86, 24 })
		shine(c, { 60, 32, 74, 28, 86, 33 })
		fold(c, { 36, 34, 45, 26 })
	end,
	function(c)  -- 9 crew cut
		lock(c, { 33, 56, 34, 34, 43, 25, 85, 25, 94, 34, 95, 56, 91, 54, 89, 38, 80, 35, 48, 35, 39, 39, 37, 54 })
		c:dither(40, 27, 48, 7, hair.light, 0, true)
		fold(c, { 44, 34, 84, 34 })
	end,
	function(c)  -- 10 mullet: short on top, long at the neck
		lock(c, { 31, 62, 31, 34, 38, 22, 46, 24, 50, 14, 60, 20, 68, 12, 76, 20, 86, 16, 90, 26, 97, 34, 97, 62, 91, 56, 87, 39, 70, 34, 52, 37, 40, 41, 37, 62 })
		shine(c, { 50, 20, 52, 28 })
		shine(c, { 68, 18, 70, 28 })
		shine(c, { 84, 22, 86, 30 })
	end,
	function(c)  -- 11 perm: very big
		curls(c, { { 30, 38, 13 }, { 42, 22, 14 }, { 62, 16, 15 }, { 84, 22, 14 }, { 98, 38, 13 }, { 24, 58, 12 },
			{ 104, 58, 12 }, { 23, 78, 11 }, { 105, 78, 11 }, { 28, 94, 9 }, { 100, 94, 9 }, { 52, 30, 9 },
			{ 76, 30, 9 } })
	end,
	function(c)  -- 12 ponytail
		lock(c, { 31, 60, 31, 36, 42, 23, 64, 19, 86, 23, 97, 36, 97, 58, 91, 56, 89, 40, 76, 33, 56, 37, 44, 36, 38, 46, 37, 60 })
		shine(c, { 44, 28, 58, 24, 70, 25 })
		fold(c, { 62, 22, 84, 30, 94, 42 })
		c:disc(97, 34, 6, A.hex("#ff5d73"))
		c:disc(96, 32, 2, A.hex("#ffa8b4"))
	end,
	function(c)  -- 13 bob: sharp, with a straight edge
		lock(c, { 26, 90, 27, 42, 38, 23, 64, 16, 90, 23, 101, 42, 102, 90, 90, 90, 91, 46, 82, 38, 62, 40, 44, 38, 37, 46, 38, 90 })
		shine(c, { 40, 28, 56, 21, 74, 22 })
		fold(c, { 32, 50, 31, 86 })
		fold(c, { 96, 50, 97, 86 })
		fold(c, { 44, 37, 84, 36 })
	end,
}

local list = {}
for i, draw in ipairs(hair_front) do list[#list + 1] = { "s" .. (i - 1), draw } end
tagged("cutscene/hair", FW, FH, list, outlined)

local function back(c, points)
	c:poly(points, hair.shade)
end
local function strands(c, from, to, top, bottom)
	for x = from, to, 7 do stroke(c, { x, top, x + (x < 64 and -3 or 3), bottom }, 1, hair.dark) end
end

tagged("cutscene/hair_back", FW, FH, {
	{ "s3", function(c)
		back(c, { 26, 44, 42, 18, 86, 18, 102, 44, 112, 104, 108, 142, 88, 148, 80, 100, 48, 100, 40, 148, 20, 142, 16, 104 })
		strands(c, 24, 42, 70, 136)
		strands(c, 88, 108, 70, 136)
	end },
	{ "s5", function(c) back(c, { 30, 40, 98, 40, 100, 66, 92, 82, 36, 82, 28, 66 }) end },
	{ "s6", function(c)
		curls(c, { { 28, 52, 13 }, { 100, 52, 13 }, { 26, 72, 12 }, { 102, 72, 12 }, { 34, 90, 10 }, { 94, 90, 10 },
			{ 44, 24, 12 }, { 84, 24, 12 }, { 64, 20, 14 } })
	end },
	{ "s10", function(c)
		back(c, { 28, 54, 100, 54, 110, 98, 105, 128, 96, 120, 90, 134, 80, 100, 48, 100, 38, 134, 32, 120, 23, 128, 18, 98 })
		strands(c, 24, 42, 78, 120)
		strands(c, 88, 108, 78, 120)
	end },
	{ "s11", function(c)
		curls(c, { { 24, 50, 18 }, { 104, 50, 18 }, { 18, 76, 16 }, { 110, 76, 16 }, { 24, 102, 15 }, { 104, 102, 15 },
			{ 38, 114, 12 }, { 90, 114, 12 }, { 36, 28, 17 }, { 92, 28, 17 }, { 64, 22, 20 } })
	end },
	{ "s12", function(c)
		back(c, { 90, 28, 108, 34, 118, 56, 119, 92, 112, 112, 100, 120, 106, 92, 102, 66, 92, 52 })
		stroke(c, { 106, 44, 112, 70, 110, 104 }, 2, hair.base)
	end },
	{ "s13", function(c)
		back(c, { 28, 48, 100, 48, 105, 99, 92, 102, 36, 102, 23, 99 })
		strands(c, 28, 42, 66, 94)
		strands(c, 86, 100, 66, 94)
	end },
}, outlined)

-- ---------------------------------------------------------------- clothes

local TORSO = { 14, 150, 18, 130, 28, 119, 49, 108, 79, 108, 100, 119, 110, 130, 114, 150 }

local function neck(c)
	c:poly({ 51, 86, 77, 86, 78, 114, 70, 122, 58, 122, 50, 114 }, skin.base)
	c:poly({ 51, 86, 77, 86, 77, 108, 70, 112, 58, 112, 51, 108 }, skin.shade)
	c:rect(52, 96, 6, 10, skin.dark)
end

local function body(c, color, shade, points)
	neck(c)
	c:poly(points or TORSO, color)
	stroke(c, { 34, 132, 31, 149 }, 2, shade)
	stroke(c, { 94, 132, 97, 149 }, 2, shade)
	stroke(c, { 22, 132, 30, 122, 48, 112 }, 1, shade)
end

-- the V of a shirt under a jacket
local function vee(c, width, depth, color)
	c:poly({ 64 - width, 108, 64 + width, 108, 66, 108 + depth, 62, 108 + depth }, color)
end

local function collar(c, color, edge)
	local left = { 50, 104, 63, 116, 55, 124, 47, 111 }
	c:poly(left, color)
	c:poly(flip(left), color)
	stroke(c, { 47, 111, 55, 123, 63, 116 }, 1, edge)
	stroke(c, { 81, 111, 73, 123, 65, 116 }, 1, edge)
end

local function necktie(c, ramp, wide, bottom, lean)
	lean = lean or 0
	c:poly({ 60 - wide // 3, 114, 68 + wide // 3, 114, 66, 122, 62, 122 }, ramp.shade)
	c:poly({ 62, 121, 66, 121, 66 + wide + lean, bottom - 6, 64 + lean, bottom, 62 - wide + lean, bottom - 6 }, ramp.base)
	stroke(c, { 63, 123, 62 - wide // 2 + lean, bottom - 8 }, 1, ramp.light)
end

local function lapels(c, color, edge)
	local left = { 49, 108, 42, 112, 38, 124, 45, 126, 41, 130, 61, 150, 62, 142, 52, 118 }
	c:poly(left, color)
	c:poly(flip(left), color)
	stroke(c, { 49, 108, 42, 112, 38, 124, 45, 126, 41, 130, 61, 149 }, 1, edge)
	stroke(c, { 79, 108, 86, 112, 90, 124, 83, 126, 87, 130, 67, 149 }, 1, edge)
end

local function stripes(c, color, step, width)
	for x = 22, 108, step do
		for y = 110, 149 do
			for dx = 0, width - 1 do
				if c:get(x + dx, y, "color") == shirt.base then c:px(x + dx, y, color) end
			end
		end
	end
end

local WIDE = { 6, 150, 10, 128, 22, 115, 49, 108, 79, 108, 106, 115, 118, 128, 122, 150 }
local BAGGY = { 10, 150, 16, 136, 24, 124, 48, 110, 80, 110, 104, 124, 112, 136, 118, 150 }

local function button(c, x, y, color)
	c:disc(x, y, 2, color)
	c:px(x - 1, y - 1, pure)
end

local clothes = {
	{ "shirt", function(c)
		body(c, shirt.base, shirt.shade)
		vee(c, 9, 10, skin.base)
		necktie(c, tie, 6, 149)
		collar(c, shirt.light, shirt.dark)
		for y = 132, 146, 7 do button(c, 76, y, shirt.shade) end
	end },
	{ "stripes", function(c)
		body(c, shirt.base, shirt.shade)
		stripes(c, accent.base, 9, 3)
		vee(c, 9, 10, inner.base)
		necktie(c, tie, 6, 149)
		collar(c, inner.light, inner.shade)
	end },
	{ "check", function(c)
		body(c, shirt.base, shirt.shade)
		stripes(c, accent.base, 14, 2)
		for y = 120, 148, 10 do
			for x = 14, 114 do
				local under = c:get(x, y, "color")
				if under == shirt.base then c:rect(x, y, 1, 2, accent.base)
				elseif under == accent.base then c:rect(x, y, 1, 2, accent.dark) end
			end
		end
		vee(c, 9, 12, inner.base)
		necktie(c, tie, 5, 149)
		collar(c, shirt.light, shirt.dark)
	end },
	{ "vest", function(c)
		body(c, inner.base, inner.shade)
		c:poly({ 30, 150, 36, 124, 48, 110, 56, 110, 64, 132, 72, 110, 80, 110, 92, 124, 98, 150 }, shirt.base)
		stroke(c, { 30, 149, 36, 124, 48, 110 }, 2, accent.base)
		stroke(c, { 97, 149, 91, 124, 80, 110 }, 2, accent.base)
		stroke(c, { 55, 110, 64, 133, 73, 110 }, 2, accent.base)
		necktie(c, tie, 4, 132)
		collar(c, inner.light, inner.shade)
		c:rect(34, 141, 61, 2, accent.base)
	end },
	{ "cardigan", function(c)
		body(c, shirt.base, shirt.shade)
		c:poly({ 50, 108, 78, 108, 74, 150, 54, 150 }, inner.base)
		stroke(c, { 49, 109, 54, 149 }, 3, accent.base)
		stroke(c, { 79, 109, 74, 149 }, 3, accent.base)
		stroke(c, { 55, 109, 64, 118, 73, 109 }, 2, inner.shade)
		for y = 124, 144, 10 do button(c, 51 + (y - 124) // 6, y, A.hex("#f2d9a0")) end
	end },
	{ "jacket", function(c)
		body(c, shirt.base, shirt.shade)
		vee(c, 13, 36, inner.base)
		necktie(c, tie, 5, 142)
		collar(c, inner.light, inner.shade)
		lapels(c, accent.base, accent.dark)
		button(c, 64, 147, accent.light)
		stroke(c, { 28, 140, 40, 139 }, 2, accent.base)
	end },
	{ "suspenders", function(c)
		body(c, shirt.base, shirt.shade)
		vee(c, 9, 12, inner.base)
		necktie(c, tie, 5, 149)
		collar(c, shirt.light, shirt.dark)
		for _, x in ipairs({ 36, 84 }) do
			c:poly({ x + 2, 111, x + 10, 111, x + 8, 150, x - 1, 150 }, accent.base)
			stroke(c, { x + 4, 113, x + 2, 148 }, 1, accent.light)
			c:rect(x, 136, 8, 5, A.hex("#ffd23f"))
		end
	end },
	{ "sweater", function(c)
		body(c, shirt.base, shirt.shade)
		c:poly({ 48, 100, 80, 100, 83, 113, 72, 119, 56, 119, 45, 113 }, shirt.shade)
		stroke(c, { 48, 106, 58, 111, 70, 111, 80, 106 }, 1, shirt.dark)
		for x = 20, 104, 8 do
			stroke(c, { x, 138, x + 4, 132, x + 8, 138 }, 2, accent.base)
			c:rect(x + 3, 142, 3, 3, accent.light)
		end
	end },
	{ "blouse", function(c)
		body(c, shirt.base, shirt.shade)
		c:poly({ 52, 107, 76, 107, 64, 128 }, skin.base)
		c:poly({ 49, 107, 54, 106, 64, 128, 57, 128, 45, 114 }, inner.base)
		c:poly(flip({ 49, 107, 54, 106, 64, 128, 57, 128, 45, 114 }), inner.base)
		for y = 134, 146, 6 do button(c, 64, y, accent.base) end
		stroke(c, { 24, 147, 54, 145 }, 2, accent.base)
		stroke(c, { 74, 145, 104, 147 }, 2, accent.base)
	end },

	-- the nine suits of the hero
	{ "suit_start", function(c)   -- baggy, a crooked short tie, a patch pocket and a pen
		body(c, shirt.base, shirt.shade, BAGGY)
		vee(c, 14, 28, inner.base)
		necktie(c, tie, 5, 134, 5)
		collar(c, inner.light, inner.shade)
		stroke(c, { 48, 110, 62, 138, 62, 149 }, 2, shirt.dark)
		stroke(c, { 80, 110, 66, 138 }, 2, shirt.dark)
		c:frame(84, 132, 17, 13, shirt.dark)
		c:rect(95, 125, 2, 8, A.hex("#3a6ad8"))
		button(c, 62, 144, A.hex("#3c3420"))
		c:rect(25, 140, 11, 9, A.hex("#6f7a44"))
		c:frame(25, 140, 11, 9, shirt.dark)
	end },
	{ "suit_grey", function(c)
		body(c, shirt.base, shirt.shade)
		vee(c, 13, 34, inner.base)
		necktie(c, tie, 5, 141)
		collar(c, inner.light, inner.shade)
		lapels(c, shirt.shade, shirt.dark)
		button(c, 64, 147, A.hex("#2a2c38"))
		stroke(c, { 27, 140, 39, 140 }, 2, shirt.dark)
		stroke(c, { 89, 140, 101, 140 }, 2, shirt.dark)
	end },
	{ "suit_corduroy", function(c)   -- a roll neck and leather lapels
		body(c, shirt.base, shirt.shade)
		stripes(c, shirt.shade, 6, 2)
		vee(c, 13, 34, inner.base)
		c:poly({ 49, 99, 79, 99, 81, 112, 72, 118, 56, 118, 47, 112 }, inner.base)
		stroke(c, { 49, 106, 58, 110, 70, 110, 79, 106 }, 1, inner.shade)
		lapels(c, A.hex("#5c3a1e"), A.hex("#3c2416"))
		button(c, 64, 146, A.hex("#7a4a26"))
		c:rect(26, 138, 13, 9, A.hex("#5c3a1e"))
	end },
	{ "suit_navy", function(c)
		body(c, shirt.base, shirt.shade)
		vee(c, 13, 34, inner.base)
		necktie(c, tie, 6, 141)
		collar(c, inner.light, inner.shade)
		lapels(c, shirt.light, shirt.dark)
		c:poly({ 87, 135, 91, 128, 95, 134, 99, 129, 101, 136 }, white)
		stroke(c, { 86, 136, 103, 136 }, 2, shirt.dark)
		button(c, 64, 147, A.hex("#dfe6ff"))
	end },
	{ "suit_pinstripe", function(c)
		body(c, shirt.base, shirt.shade)
		stripes(c, A.hex("#9aa6d8"), 7, 1)
		vee(c, 13, 34, inner.base)
		necktie(c, tie, 6, 141)
		collar(c, inner.light, inner.shade)
		lapels(c, shirt.shade, A.hex("#9aa6d8"))
		c:poly({ 87, 135, 91, 128, 95, 134, 99, 129, 101, 136 }, A.hex("#ffd23f"))
		stroke(c, { 86, 136, 103, 136 }, 2, shirt.dark)
		button(c, 64, 147, A.hex("#151722"))
	end },
	{ "suit_charcoal", function(c)   -- double-breasted with shoulder pads
		body(c, shirt.base, shirt.shade, WIDE)
		vee(c, 13, 22, inner.base)
		necktie(c, tie, 5, 130)
		collar(c, inner.light, inner.shade)
		lapels(c, shirt.light, shirt.dark)
		c:poly({ 50, 130, 78, 126, 80, 150, 50, 150 }, shirt.base)
		stroke(c, { 78, 126, 80, 149 }, 2, shirt.dark)
		for _, y in ipairs({ 134, 144 }) do
			button(c, 54, y, A.hex("#ffd86a"))
			button(c, 73, y, A.hex("#ffd86a"))
		end
		stroke(c, { 12, 127, 23, 117, 46, 110 }, 2, shirt.light)
		stroke(c, { 116, 127, 105, 117, 82, 110 }, 2, shirt.light)
	end },
	{ "suit_burgundy", function(c)   -- an open jacket over a golden waistcoat
		body(c, shirt.base, shirt.shade)
		c:poly({ 46, 112, 82, 112, 80, 150, 48, 150 }, A.hex("#d6a448"))
		vee(c, 12, 22, inner.base)
		necktie(c, tie, 5, 130)
		collar(c, inner.light, inner.shade)
		lapels(c, shirt.light, shirt.dark)
		stroke(c, { 54, 122, 64, 134, 74, 122 }, 1, A.hex("#8a6424"))
		for _, y in ipairs({ 139, 147 }) do button(c, 64, y, A.hex("#5a1626")) end
	end },
	{ "suit_black", function(c)   -- slim black: a wide white front, a thin red tie, satin lapels
		body(c, shirt.base, shirt.shade, WIDE)
		vee(c, 14, 40, pure)
		necktie(c, tie, 3, 148)
		collar(c, pure, A.hex("#b8b8cc"))
		lapels(c, A.hex("#5b5878"), A.hex("#8a86b0"))
		c:rect(88, 133, 13, 3, pure)
		stroke(c, { 12, 127, 23, 117, 46, 110 }, 2, A.hex("#5b5878"))
		stroke(c, { 116, 127, 105, 117, 82, 110 }, 2, A.hex("#5b5878"))
	end },
	{ "suit_white", function(c)   -- resort: an open turquoise shirt and a gold chain
		body(c, shirt.base, shirt.shade)
		vee(c, 14, 40, inner.base)
		c:poly({ 54, 107, 74, 107, 64, 130 }, skin.base)
		collar(c, inner.light, inner.shade)
		stroke(c, { 55, 110, 58, 118, 64, 123, 70, 118, 73, 110 }, 2, gold)
		c:disc(64, 125, 2, gold_light)
		lapels(c, A.hex("#c4bda6"), A.hex("#8f8872"))
		c:poly({ 88, 135, 93, 128, 97, 134, 101, 136 }, A.hex("#ff5d9e"))
		button(c, 64, 147, A.hex("#c4bda6"))
	end },
}
tagged("cutscene/body", FW, FH, clothes, outlined)

-- ---------------------------------------------------------------- small things

tagged("cutscene/extra", FW, FH, {
	{ "freckles", function(c)
		for _, p in ipairs({ { 42, 74 }, { 46, 77 }, { 50, 73 }, { 53, 77 }, { 45, 71 }, { 75, 77 }, { 78, 73 },
			{ 82, 76 }, { 86, 73 }, { 80, 70 } }) do
			c:rect(p[1], p[2], 2, 2, skin.shade)
		end
	end },
	{ "tired", function(c)
		for _, x in ipairs({ 49, 79 }) do
			stroke(c, { x - 8, 71, x - 3, 73, x + 4, 73, x + 8, 71 }, 1, skin.shade)
			stroke(c, { x - 5, 75, x + 5, 75 }, 1, skin.shade)
		end
	end },
	{ "scarf", function(c)
		c:poly({ 46, 103, 54, 108, 74, 108, 82, 103, 89, 115, 70, 123, 58, 123, 39, 115 }, extra.base)
		c:poly({ 73, 117, 86, 115, 92, 148, 78, 150 }, extra.base)
		stroke(c, { 43, 113, 58, 119, 70, 119, 85, 113 }, 1, extra.shade)
		stroke(c, { 78, 122, 83, 147 }, 2, extra.light)
		c:outline(ink)
	end },
	{ "bowtie", function(c)
		c:poly({ 50, 108, 63, 114, 63, 118, 50, 124 }, tie.base)
		c:poly(flip({ 50, 108, 63, 114, 63, 118, 50, 124 }), tie.base)
		c:rect(61, 112, 6, 8, tie.shade)
		c:outline(ink)
	end },
	{ "badge", function(c)
		c:rect(86, 131, 16, 13, white)
		c:rect(86, 131, 16, 4, A.hex("#e63946"))
		c:rect(89, 138, 10, 1, A.hex("#9a9aa8"))
		c:rect(89, 141, 7, 1, A.hex("#9a9aa8"))
		c:outline(ink)
	end },
	{ "headband", function(c)
		c:poly({ 32, 40, 44, 30, 64, 27, 84, 30, 96, 40, 96, 47, 84, 37, 64, 34, 44, 37, 32, 47 }, extra.base)
		stroke(c, { 44, 32, 64, 29, 82, 32 }, 1, extra.light)
		c:outline(ink)
	end },
	{ "earrings", function(c)
		for _, x in ipairs({ 33, 95 }) do
			c:disc(x, 81, 3, gold)
			c:px(x - 1, 80, gold_light)
		end
	end },
	{ "pencil", function(c)
		stroke(c, { 90, 51, 107, 80 }, 3, A.hex("#ffcf33"))
		c:disc(90, 51, 2, A.hex("#e86a8a"))
		stroke(c, { 107, 80, 110, 85 }, 1, A.hex("#e8c8a0"))
		c:px(111, 86, ink)
		c:outline(ink)
	end },
	{ "sweat", function(c)
		for _, p in ipairs({ { 41, 44 }, { 89, 68 } }) do
			c:poly({ p[1], p[2], p[1] + 4, p[2] + 7, p[1] - 3, p[2] + 7 }, A.hex("#a8e4ff"))
			c:disc(p[1], p[2] + 8, 3, A.hex("#a8e4ff"))
			c:rect(p[1] - 2, p[2] + 7, 2, 2, pure)
		end
	end },
})

-- ---------------------------------------------------------------- blood (stylised pixels)

local function drop(c, x, y, r, color)
	if r <= 0 then c:px(x, y, color) else c:disc(x, y, r, color) end
end

A.sprite("cutscene/face_splash", { w = FW, h = FH }, function(s)
	local c = s:canvas(1)
	math.randomseed(77)
	-- a slanted spray across one side of the face and the collar
	for _, spot in ipairs({ { 44, 47, 3 }, { 40, 78, 4 }, { 84, 38, 2 }, { 52, 117, 3 }, { 88, 86, 1 } }) do
		local x, y, r = spot[1], spot[2], spot[3]
		drop(c, x, y, r, blood[1])
		c:px(x - 1, y - 1, blood[3])
		for _ = 1, 9 do
			local d = random(r + 2, r + 12)
			local a = random() * 6.283
			drop(c, floor(x + math.cos(a) * d), floor(y + math.sin(a) * d * 0.7), random(0, 3) // 3,
				blood[random(1, 2)])
		end
	end
	stroke(c, { 44, 49, 43, 62 }, 2, blood[1])
	c:disc(43, 64, 2, blood[2])
	stroke(c, { 40, 81, 41, 91 }, 1, blood[2])
	stroke(c, { 56, 36, 46, 45 }, 2, blood[1])
	stroke(c, { 36, 68, 31, 73 }, 1, blood[3])
end)

local splats = {}
for index = 0, 3 do
	splats[#splats + 1] = { "s" .. index, function(c)
		math.randomseed(300 + index * 17)
		for _ = 1, 9 do
			drop(c, 40 + random(-9, 9), 36 + random(-8, 8), random(4, 9), blood[1])
		end
		for _ = 1, 16 do
			local a = random() * 6.283
			local reach = random(16, 36)
			local x1, y1 = floor(40 + math.cos(a) * reach), floor(36 + math.sin(a) * reach * 0.85)
			local x0, y0 = floor(40 + math.cos(a) * 9), floor(36 + math.sin(a) * 8)
			if random() < 0.6 then stroke(c, { x0, y0, (x0 + x1) // 2, (y0 + y1) // 2 }, 2, blood[1]) end
			drop(c, x1, y1, random(0, 2), blood[random(1, 2)])
			drop(c, x1 + random(-6, 6), y1 + random(-6, 6), 0, blood[1])
		end
		for _ = 1, 4 do   -- drips
			local x, y = 40 + random(-12, 12), 40 + random(0, 6)
			local long = random(10, 30)
			c:rect(x, y, 2, long, blood[1])
			c:disc(x, y + long, 2, blood[2])
		end
		for _ = 1, 14 do drop(c, 40 + random(-6, 6), 34 + random(-6, 4), 1, blood[random(2, 3)]) end
	end }
end
tagged("cutscene/splat", 80, 80, splats)

-- ---------------------------------------------------------------- the red axe

local HEAD_RED = { 96, 30, 112, 25, 128, 16, 148, 4, 160, 24, 166, 50, 160, 78, 146, 98, 133, 76, 116, 64, 98, 67, 88, 50 }
local EDGE = { 148, 4, 160, 24, 166, 50, 160, 78, 146, 98, 144, 78, 149, 51, 145, 28, 138, 11 }
local SPIKE = { 96, 30, 66, 38, 88, 52 }

A.sprite("cutscene/axe", { w = 180, h = 180 }, function(s)
	local c = s:canvas(1)
	-- the handle
	c:poly({ 101, 52, 117, 61, 55, 180, 36, 180 }, A.hex("#6e1220"))
	stroke(c, { 104, 57, 42, 177 }, 3, A.hex("#b01a2c"))
	stroke(c, { 114, 62, 53, 179 }, 2, A.hex("#3c0812"))
	for i = 0, 5 do stroke(c, { 55 - i * 3, 144 + i * 6, 70 - i * 3, 152 + i * 6 }, 2, A.hex("#26141c")) end
	-- the head
	c:poly(SPIKE, A.hex("#8a0e1e"))
	c:poly(HEAD_RED, A.hex("#d6142a"))
	c:poly({ 96, 30, 112, 25, 128, 16, 140, 10, 142, 24, 118, 36, 96, 40 }, A.hex("#f2384a"))
	c:poly({ 98, 67, 116, 64, 133, 76, 146, 98, 142, 70, 122, 55, 94, 55 }, A.hex("#920c1e"))
	c:poly(EDGE, A.hex("#c8d0e0"))
	stroke(c, { 150, 8, 160, 26, 164, 50, 159, 76, 148, 94 }, 2, pure)
	stroke(c, { 139, 13, 145, 29, 149, 51, 144, 77 }, 2, A.hex("#7e88a4"))
	c:disc(106, 47, 4, A.hex("#4a0814"))
	c:disc(105, 46, 1, A.hex("#e0e6f0"))
	c:outline(ink, { diagonal = true })
end)

A.sprite("cutscene/axe_blade", { w = 180, h = 180 }, function(s)
	local c = s:canvas(1)
	c:poly(SPIKE, pure)
	c:poly(HEAD_RED, pure)
end)

A.sprite("cutscene/axe_hand", { w = 180, h = 180 }, function(s)
	local c = s:canvas(1)
	-- the sleeve goes on to the lower edge, the hand holds the handle higher up
	c:poly({ 0, 140, 34, 118, 62, 122, 70, 150, 44, 180, 0, 180 }, shirt.base)
	c:shift(10, -20, function()
		-- the cuff from the lower left corner
		c:poly({ 0, 142, 24, 134, 52, 140, 66, 166, 52, 180, 0, 180 }, shirt.base)
		c:poly({ 0, 166, 40, 168, 56, 176, 52, 180, 0, 180 }, shirt.shade)
		stroke(c, { 2, 146, 24, 138, 48, 142 }, 2, shirt.light)
		c:poly({ 44, 138, 54, 136, 68, 164, 60, 170 }, inner.base)
		-- the fist round the handle
		c:poly({ 48, 134, 62, 122, 76, 122, 86, 134, 84, 146, 72, 162, 60, 164, 50, 150 }, skin.base)
		for i = 0, 2 do
			stroke(c, { 62 + i * 1 - i * 3, 130 + i * 9, 76 + i - i * 3, 136 + i * 9, 84 - i * 4, 134 + i * 9 }, 2, skin.dark)
			stroke(c, { 66 - i * 4, 127 + i * 9, 78 - i * 4, 132 + i * 9 }, 2, skin.light)
		end
		c:poly({ 56, 130, 66, 142, 70, 156, 64, 160, 54, 148, 50, 136 }, skin.shade)
		c:poly({ 58, 128, 70, 138, 76, 148, 72, 152, 62, 142, 54, 134 }, skin.base)
end)
	c:outline(ink, { diagonal = true })
end)

-- ---------------------------------------------------------------- shadows on the wall

local black = A.hex("#05020a")

local function limb(c, points, width)
	stroke(c, points, width, black)
end

-- a body for a shadow; place is the 64x54 rectangle the game puts the head into
local function shadow(path, place, draw)
	A.sprite(path, { w = 150, h = 180 }, function(s)
		draw(s:canvas(1))
		s:slice("head", place[1], place[2], 64, 54)
	end)
end

local function open_hand(c, x, y, way)
	c:disc(x, y, 6, black)
	for i = -2, 2 do limb(c, { x, y, x + i * 4 + way * 3, y - 14 + math.abs(i) * 2 }, 3) end
end

shadow("cutscene/shadow_raise", { 50, 30 }, function(c)
	c:poly({ 52, 94, 70, 78, 94, 78, 114, 92, 120, 134, 112, 180, 54, 180, 48, 130 }, black)
	limb(c, { 60, 94, 30, 70, 38, 36 }, 13)
	limb(c, { 106, 94, 112, 48, 66, 28 }, 13)
	c:disc(42, 32, 8, black)
	c:disc(58, 28, 8, black)
	limb(c, { 80, 30, 22, 16 }, 6)
	c:poly({ 6, 0, 34, 4, 42, 14, 30, 22, 28, 40, 14, 44, 2, 30, 0, 14 }, black)
end)

shadow("cutscene/shadow_strike", { 52, 40 }, function(c)
	c:poly({ 34, 112, 60, 88, 94, 86, 112, 100, 104, 142, 96, 180, 28, 180, 26, 140 }, black)
	limb(c, { 48, 104, 78, 126, 114, 94 }, 14)
	limb(c, { 100, 98, 120, 90, 118, 94 }, 14)
	c:disc(117, 93, 9, black)
	limb(c, { 98, 84, 140, 102 }, 6)
	c:poly({ 128, 80, 147, 84, 149, 116, 138, 134, 128, 118, 134, 106, 124, 98 }, black)
end)

shadow("cutscene/shadow_stand", { 42, 18 }, function(c)
	c:poly({ 36, 82, 62, 66, 88, 66, 114, 82, 110, 132, 106, 180, 46, 180, 40, 130 }, black)
	limb(c, { 44, 84, 30, 118, 34, 148 }, 13)
	limb(c, { 106, 84, 124, 106, 124, 94 }, 13)
	c:disc(124, 92, 8, black)
	limb(c, { 122, 104, 132, 56 }, 5)
	c:poly({ 128, 46, 146, 40, 149, 72, 138, 78, 132, 66, 118, 66 }, black)
end)

shadow("cutscene/shadow_victim", { 46, 34 }, function(c)
	c:poly({ 54, 98, 68, 84, 96, 86, 116, 100, 124, 140, 130, 180, 68, 180, 62, 136 }, black)
	limb(c, { 62, 100, 30, 108, 24, 70 }, 12)
	limb(c, { 104, 102, 70, 124, 42, 98 }, 12)
	open_hand(c, 24, 64, -1)
	open_hand(c, 41, 93, -1)
end)

-- ---------------------------------------------------------------- the places

local function rgb(c) return app.pixelColor.rgbaR(c), app.pixelColor.rgbaG(c), app.pixelColor.rgbaB(c) end

local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
local function bayer(x, y) return (BAYER[y % 4 + 1][x % 4 + 1] + 0.5) / 16 end

-- a value cut into steps with an ordered dither between them
local function steps(v, n, x, y)
	local s = v * n
	local low = floor(s)
	if s - low > bayer(x, y) then low = low + 1 end
	return math.max(0, math.min(n, low)) / n
end

local function near(x, y, cx, cy, rx, ry)
	local d = sqrt(((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2)
	return math.max(0, 1 - d)
end

A.sprite("cutscene/wall", { w = 320, h = 180 }, function(s)
	local c = s:canvas(1)
	local dark, lit = A.hex("#170a1a"), A.hex("#b0607a")
	local mortar_dark, mortar_lit = A.hex("#0a040e"), A.hex("#4a2438")
	for y = 0, 179 do
		for x = 0, 319 do
			local row = y // 11
			local bx = x + (row % 2) * 13
			local column = bx // 26
			local light = near(x, y, 196, 66, 190, 130)
			local joint = y % 11 == 0 or bx % 26 == 0
			local color = A.mix(joint and mortar_dark or dark, joint and mortar_lit or lit, steps(light, 7, x, y))
			if not joint then
				local tone = (column * 7 + row * 5) % 9
				if tone < 2 then color = A.darken(color, 0.16)
				elseif tone == 8 then color = A.lighten(color, 0.07) end
				if y % 11 == 1 then color = A.lighten(color, 0.1) end
			end
			color = A.mix(color, neon_pink, steps(near(x, y, 0, 90, 110, 150) * 0.4, 8, x, y))
			color = A.mix(color, neon_cyan, steps(near(x, y, 320, 100, 100, 140) * 0.36, 8, x, y))
			c:px(x, y, color)
		end
	end
	-- a drain pipe, a vent, the foot of the wall
	c:rect(8, 0, 9, 168, A.hex("#120a18"))
	c:rect(10, 0, 2, 168, A.hex("#6a3a60"))
	for y = 20, 140, 46 do c:rect(6, y, 13, 4, A.hex("#2a1830")) end
	c:rect(276, 24, 30, 22, A.hex("#0c0612"))
	for y = 27, 43, 4 do c:rect(279, y, 24, 2, A.hex("#2a1c34")) end
	c:rect(0, 168, 320, 12, A.hex("#0c0712"))
	for x = 0, 319, 3 do c:rect(x, 171 + (x * 7) % 7, 5, 1, A.hex("#2c1c3c")) end
end)

A.sprite("cutscene/wall_blur", { w = 320, h = 180 }, function(s)
	local c = s:canvas(1)
	local discs = { { 30, 44, 24, neon_pink, 0.55 }, { 62, 80, 11, neon_orange, 0.5 }, { 14, 108, 15, neon_pink, 0.3 },
		{ 92, 30, 9, neon_cyan, 0.4 }, { 286, 56, 28, neon_cyan, 0.5 }, { 254, 100, 13, neon_cyan, 0.3 },
		{ 305, 122, 18, neon_pink, 0.35 }, { 226, 34, 10, neon_orange, 0.45 }, { 130, 22, 6, A.hex("#ffd166"), 0.6 },
		{ 196, 18, 8, neon_pink, 0.35 }, { 54, 140, 20, neon_cyan, 0.18 }, { 270, 150, 24, neon_orange, 0.16 } }
	for y = 0, 179 do
		for x = 0, 319 do
			local color = A.mix(A.hex("#0d0618"), A.hex("#2c1446"), steps(near(x, y, 160, 110, 220, 150), 10, x, y))
			-- soft upright shapes of pipes and corners
			for _, bar in ipairs({ { 44, 14 }, { 112, 24 }, { 214, 18 }, { 270, 10 } }) do
				local away = math.abs(x - bar[1]) / bar[2]
				if away < 1 then color = A.darken(color, 0.4 * steps(1 - away, 4, x, y)) end
			end
			for _, d in ipairs(discs) do
				local dist = sqrt((x - d[1]) ^ 2 + (y - d[2]) ^ 2)
				if dist < d[3] + 5 then
					local soft = math.min(1, (d[3] + 5 - dist) / 10)
					color = A.mix(color, d[4], d[5] * steps(soft, 4, x, y))
				end
			end
			c:px(x, y, color)
		end
	end
end)

-- the alley itself: two walls running into the distance, the sky between them, wet ground
local SIGNS = {
	-- a cocktail glass on the left wall, a star and bars on the right, a tube over the far door
	{ neon_pink, { { 34, 34, 74, 38, 56, 56, 34, 34 }, { 56, 56, 57, 74 }, { 46, 74, 68, 75 }, { 62, 30, 70, 22 } } },
	{ neon_orange, { { 82, 56, 82, 84 }, { 88, 59, 88, 81 } } },
	{ neon_cyan, { { 262, 32, 267, 46, 282, 46, 270, 55, 275, 70, 262, 61, 249, 70, 254, 55, 242, 46, 257, 46, 262, 32 } } },
	{ neon_pink, { { 232, 66, 232, 90 } } },
	{ neon_cyan, { { 146, 74, 174, 74 } } },
}

A.sprite("cutscene/alley", { w = 320, h = 180 }, function(s)
	local c = s:canvas(1)
	local FAR_L, FAR_R, FOOT = 108, 212, 132
	-- how far down the wall reaches at x: the foot lines meet the far wall
	local function foot(x)
		if x < FAR_L then return FOOT + (FAR_L - x) * 0.34 end
		if x > FAR_R then return FOOT + (x - FAR_R) * 0.34 end
		return FOOT
	end
	for y = 0, 179 do
		for x = 0, 319 do
			local color
			if y >= foot(x) then   -- wet asphalt
				color = A.mix(A.hex("#0b0814"), A.hex("#231b38"), steps(math.min(1, (y - 128) / 60), 6, x, y))
				if (x * 13 + y * 29) % 31 == 0 then color = A.lighten(color, 0.14) end
			elseif x < FAR_L or x > FAR_R then   -- the side walls, bricks in perspective
				local side = x < FAR_L and FAR_L - x or x - FAR_R
				local depth = side + 52
				local row = floor((y - 90) * 520 / depth / 9)
				local run = floor(5200 / depth + (row % 2) * 4)
				local joint = floor((y - 90) * 520 / depth) % 9 == 0 or run % 9 == 0
				color = joint and A.hex("#0e0714") or ((run // 9 * 5 + row * 3) % 7 < 2 and A.hex("#24101f")
					or A.hex("#2f1628"))
				color = A.darken(color, 0.45 * steps(math.max(0, 1 - side / 110), 5, x, y))
				if x < FAR_L then
					color = A.mix(color, neon_pink, steps(near(x, y, 54, 52, 70, 74) * 0.55, 8, x, y))
				else
					color = A.mix(color, neon_cyan, steps(near(x, y, 262, 50, 66, 70) * 0.48, 8, x, y))
				end
			elseif y < 52 then   -- the sky
				color = A.mix(A.hex("#0c0a26"), A.hex("#4a1c60"), steps(y / 52, 8, x, y))
				if (x * 37 + y * 91) % 173 == 0 and y < 34 then color = A.hex("#cfd8ff") end
			else   -- the blind end of the alley
				local row = y // 6
				local joint = y % 6 == 0 or (x + row % 2 * 5) % 11 == 0
				color = joint and A.hex("#0c0814") or A.hex("#1e1228")
				color = A.mix(color, A.hex("#5a2a5a"), steps(near(x, y, 160, 94, 60, 52) * 0.6, 6, x, y))
			end
			c:px(x, y, color)
		end
	end
	-- the far city over the end of the alley
	local roofs = { { 108, 34, 16 }, { 124, 22, 14 }, { 138, 40, 12 }, { 150, 28, 18 }, { 168, 38, 10 },
		{ 178, 18, 16 }, { 194, 32, 18 } }
	for i, b in ipairs(roofs) do
		c:rect(b[1], b[2], b[3], 52 - b[2], A.hex("#1a1038"))
		for y = b[2] + 3, 48, 5 do
			for x = b[1] + 2, b[1] + b[3] - 3, 4 do
				if (x * 3 + y * 7 + i) % 5 < 2 then
					c:rect(x, y, 2, 2, (x + y) % 3 == 0 and neon_pink or A.hex("#ffd166"))
				end
			end
		end
	end
	c:rect(108, 51, 105, 2, A.hex("#3a2448"))
	-- the far door and its light, crates beside it
	c:rect(149, 88, 22, 44, A.hex("#08040e"))
	c:rect(151, 90, 18, 42, A.hex("#2a2a58"))
	c:rect(153, 93, 14, 13, A.hex("#5ac8e0"))
	c:rect(159, 93, 2, 13, A.hex("#2a2a58"))
	c:rect(180, 116, 18, 16, A.hex("#160e1c"))
	c:rect(180, 116, 18, 2, A.hex("#4a3050"))
	c:rect(186, 104, 12, 12, A.hex("#120a18"))
	-- corners of the walls
	c:rect(FAR_L - 1, 0, 2, FOOT, A.hex("#07030c"))
	c:rect(FAR_R, 0, 2, FOOT, A.hex("#07030c"))
	-- lit windows, a pipe, the fire escape
	for _, w in ipairs({ { 6, 18, 14, 22, "#ffb055" }, { 90, 24, 8, 13, "#33261f" }, { 292, 14, 15, 22, "#2a2c44" },
		{ 220, 24, 9, 14, "#ffd166" }, { 96, 96, 7, 12, "#241a30" } }) do
		c:rect(w[1] - 1, w[2] - 1, w[3] + 2, w[4] + 2, A.hex("#07030c"))
		c:rect(w[1], w[2], w[3], w[4], A.hex(w[5]))
		c:rect(w[1] + w[3] // 2, w[2], 1, w[4], A.hex("#07030c"))
		c:rect(w[1], w[2] + w[4] // 2, w[3], 1, A.hex("#07030c"))
	end
	c:rect(100, 0, 3, 134, A.hex("#07030c"))
	c:rect(101, 0, 1, 134, A.hex("#5a2a52"))
	for i = 0, 2 do
		local y = 30 + i * 30
		c:rect(284, y, 36, 3, A.hex("#07030c"))
		stroke(c, { 288, y + 3, 316, y + 30 }, 2, A.hex("#07030c"))
		for x = 286, 316, 6 do c:rect(x, y - 11, 1, 11, A.hex("#07030c")) end
		c:rect(285, y - 12, 35, 1, A.hex("#4a6a80"))
	end
	-- the signs
	for _, sign in ipairs(SIGNS) do
		for _, line in ipairs(sign[2]) do
			stroke(c, line, 2, sign[1])
		end
		for _, line in ipairs(sign[2]) do
			stroke(c, line, 1, A.lighten(sign[1], 0.6))
		end
	end
	-- reflections: broken strips under every light
	for _, glow in ipairs({ { 56, 163, 22, neon_pink }, { 84, 148, 8, neon_orange }, { 260, 160, 24, neon_cyan },
		{ 232, 146, 6, neon_pink }, { 160, 135, 14, A.hex("#5ac8e0") } }) do
		for y = floor(foot(glow[1])) + 2, 179, 2 do
			local spread = glow[3] * (0.45 + (y - 130) / 90)
			local wobble = ((y * 17) % 9) - 4
			local strength = math.max(0.15, 0.75 - math.abs(y - glow[2]) / 50)
			for x = floor(glow[1] - spread + wobble), floor(glow[1] + spread + wobble) do
				if (x + y * 3) % 11 > 2 and x >= 0 and x < 320 then
					local under = c:get(x, y, "color")
					local fade = 1 - math.abs(x - glow[1] - wobble) / (spread + 1)
					c:px(x, y, A.mix(under, glow[4], steps(strength * fade, 5, x, y)))
				end
			end
		end
	end
	-- a dumpster on the left, bags on the right, the steam grate, litter
	c:poly({ 2, 132, 44, 126, 46, 160, 4, 170 }, A.hex("#132c2a"))
	c:poly({ 0, 128, 46, 121, 47, 127, 0, 135 }, A.hex("#24504a"))
	for x = 10, 38, 9 do stroke(c, { x, 137, x + 1, 164 }, 2, A.hex("#0a1818")) end
	stroke(c, { 45, 128, 46, 159 }, 1, neon_pink)
	for _, bag in ipairs({ { 296, 158, 13 }, { 311, 164, 12 }, { 280, 163, 8 } }) do
		c:disc(bag[1], bag[2], bag[3], A.hex("#100c18"))
		stroke(c, { bag[1] - bag[3] + 3, bag[2] - 3, bag[1] - 3, bag[2] - bag[3] + 2 }, 1, A.hex("#3a6a80"))
		c:disc(bag[1] + 2, bag[2] - bag[3], 2, A.hex("#100c18"))
	end
	c:rect(206, 151, 27, 7, A.hex("#050309"))
	for x = 208, 230, 4 do c:rect(x, 152, 2, 5, A.hex("#3a2c50")) end
	for i = 0, 26 do
		local x, y = 60 + (i * 83) % 210, 140 + (i * 31) % 38
		c:rect(x, y, 2 + i % 3, 1, A.hex(i % 4 == 0 and "#8a88a8" or "#3a3050"))
	end
end)

A.sprite("cutscene/alley_glow", { w = 320, h = 180 }, function(s)
	local c = s:canvas(1)
	local halos = { { 56, 50, 40, 36, neon_pink }, { 85, 70, 14, 26, neon_orange }, { 262, 50, 36, 34, neon_cyan },
		{ 232, 78, 12, 24, neon_pink }, { 160, 74, 34, 14, neon_cyan }, { 56, 160, 36, 14, neon_pink },
		{ 260, 160, 36, 14, neon_cyan } }
	for y = 0, 179 do
		for x = 0, 319 do
			for _, h in ipairs(halos) do
				local v = steps(near(x, y, h[1], h[2], h[3], h[4]), 5, x, y)
				if v > 0 then c:px(x, y, A.alpha(h[5], v * 0.3)) end
			end
		end
	end
end)

A.sprite("cutscene/vignette", { w = 320, h = 180 }, function(s)
	local c = s:canvas(1)
	local shade = A.hex("#04010a")
	for y = 0, 179 do
		for x = 0, 319 do
			local d = sqrt(((x - 159.5) / 160) ^ 2 + ((y - 89.5) / 84) ^ 2)
			local v = steps(math.max(0, math.min(1, (d - 0.55) / 0.6)), 12, x, y)
			if v > 0 then c:px(x, y, A.alpha(shade, v)) end
		end
	end
end)

A.sprite("cutscene/puff", { w = 16, h = 16 }, function(s)
	local c = s:canvas(1)
	for y = 0, 15 do
		for x = 0, 15 do
			local v = steps(near(x, y, 7.5, 7.5, 8, 7), 3, x, y)
			if v > 0 then c:px(x, y, A.alpha(white, 0.2 + v * 0.7)) end
		end
	end
end)

A.done()
