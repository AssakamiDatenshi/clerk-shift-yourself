-- The second look of the scene in the alley (scripts/reprisal.gd): heavier, more real
-- proportions and a manga thriller staging - bold double outlines, hard flat shadows (clean
-- shapes, no hatching), a real fire axe of painted steel on an ash handle, a hand that grips
-- it, shadows on the wall in strong poses and speed lines for the swing. Same colours as the
-- first look.
-- The first look (make_cutscene.lua, art_src/cutscene/*) stays as it is; whatever is not drawn
-- here again is still taken from it.
-- Output: art_src/cutscene/v2/*.aseprite -> assets/sprites/cutscene/v2/...
--   powershell -ExecutionPolicy Bypass -File tools\aseprite\generate.ps1 -Name cutscene_v2
-- The face layers are 128x150 in the key colours of data/cutscene.json, like the first ones
-- (scripts/cutscene_portrait.gd puts them together): eyes at (49, 63) and (79, 63), so the
-- glasses, hair and clothes of the first look still fit.
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")

local floor, sqrt, abs = math.floor, math.sqrt, math.abs

local file = assert(io.open(A.join(A.root, "data", "cutscene.json"), "rb"))
local settings = json.decode(file:read("a"))
file:close()
local function key(material) return A.ramp(A.hex(settings.keys[material])) end
local skin, hair, shirt, inner, lip = key("skin"), key("hair"), key("shirt"), key("inner"), key("lip")

local H = A.hex
local ink = A.color("ink")
local pure = A.color("pure_white")
local mouth_dark, teeth, teeth_shade = H("#2a0c14"), H("#f6f1e4"), H("#b8ada0")
local iris, pupil, eye_white, eye_shadow = H("#3a2c4e"), H("#0d0912"), H("#eeeaf2"), H("#b9b2c8")

local FW, FH = 128, 150

local function hash(x, y) return ((x * 73856093) ~ (y * 19349663)) % 997 end

-- ---------------------------------------------------------------- helpers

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

local function flip(points)
	local out = {}
	for i = 1, #points, 2 do out[i], out[i + 1] = FW - points[i], points[i + 1] end
	return out
end

local function stroke(c, points, width, color)
	for i = 1, #points - 3, 2 do
		local x0, y0, x1, y1 = points[i], points[i + 1], points[i + 2], points[i + 3]
		local steps = math.max(abs(x1 - x0), abs(y1 - y0), 1)
		for s = 0, steps do
			local x = floor(x0 + (x1 - x0) * s / steps + 0.5)
			local y = floor(y0 + (y1 - y0) * s / steps + 0.5)
			if width <= 1 then c:px(x, y, color)
			elseif width == 2 then c:rect(x, y, 2, 2, color)
			else c:disc(x, y, width // 2, color) end
		end
	end
end

--- A shape with a heavy outline: the polygon drawn in ink one pixel bigger every way first.
local function heavy(c, points, color)
	for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
		c:shift(d[1], d[2], function() c:poly(points, ink) end)
	end
	c:poly(points, color)
end

local function outlined(c) c:outline(ink, { diagonal = true }) end

-- ---------------------------------------------------------------- the head

local MALE = { 38, 34, 44, 28, 52, 25, 76, 25, 84, 28, 90, 34, 94, 44, 95, 58, 94, 70, 92, 80, 88, 90, 81, 98,
	72, 104, 64, 106, 56, 104, 47, 98, 40, 90, 36, 80, 34, 70, 33, 58, 34, 44 }
local FEMALE = { 39, 34, 45, 28, 52, 25, 76, 25, 83, 28, 89, 34, 93, 44, 94, 58, 92, 72, 88, 84, 81, 95, 72, 103,
	64, 106, 56, 103, 47, 95, 40, 84, 36, 72, 34, 58, 35, 44 }

local function head(c, female)
	-- ears with their folds
	for _, e in ipairs({ { 33, -1 }, { 95, 1 } }) do
		c:ellipse(e[1], 67, 5, 10, ink)
		c:ellipse(e[1], 67, 4, 9, skin.base)
		c:ellipse(e[1] + e[2], 68, 2, 6, skin.shade)
		c:vline(e[1] + e[2] * 2, 62, 10, skin.dark)
	end
	heavy(c, female and FEMALE or MALE, skin.base)
	-- the far side of the face and the temples in hard shadow
	local side = female and { 80, 40, 93, 44, 94, 58, 92, 72, 88, 84, 81, 95, 72, 103, 76, 92, 82, 78, 84, 62, 84, 48 }
		or { 80, 40, 94, 44, 95, 58, 94, 70, 92, 80, 88, 90, 81, 98, 72, 104, 78, 92, 84, 78, 86, 62, 85, 48 }
	c:poly(side, skin.shade)
	c:poly({ 35, 44, 40, 40, 40, 56, 36, 60 }, skin.shade)
	-- the brow ridge and deep sockets
	c:poly({ 38, 53, 60, 53, 61, 57, 58, 61, 40, 59 }, skin.shade)
	c:poly({ 68, 53, 90, 53, 89, 59, 70, 61, 67, 57 }, skin.shade)
	c:poly({ 58, 54, 62, 52, 66, 52, 70, 54, 66, 60, 62, 60 }, skin.base)
	c:ellipse(49, 64, 12, 8, skin.shade)
	c:ellipse(79, 64, 12, 8, skin.shade)
	-- cheekbones catch the light, the hollows below them fall into shadow
	stroke(c, { 39, 70, 46, 74, 52, 75 }, 2, skin.light)
	stroke(c, { 89, 70, 83, 74, 77, 75 }, 2, skin.base)
	if female then
		c:poly({ 41, 77, 47, 80, 48, 85, 44, 84 }, skin.shade)
		c:poly({ 87, 77, 81, 80, 80, 85, 84, 84 }, skin.shade)
	else
		c:poly({ 38, 76, 50, 79, 52, 92, 42, 90 }, skin.shade)
		c:poly({ 90, 76, 78, 79, 76, 92, 86, 90 }, skin.shade)
		stroke(c, { 55, 81, 52, 87, 51, 92 }, 1, skin.dark)   -- the folds from the nose
		stroke(c, { 73, 81, 76, 87, 77, 92 }, 1, skin.dark)
	end
	-- the nose: a long lit bridge, the far side in shadow, a lit tip and the nostrils
	c:poly({ 65, 58, 68, 58, 71, 74, 72, 79, 66, 79 }, skin.shade)
	c:rect(62, 60, 2, 15, skin.light)
	c:ellipse(64, 77, 4, 3, skin.base)
	c:rect(62, 76, 3, 2, skin.shine)
	c:rect(58, 80, 3, 2, skin.dark):rect(67, 80, 3, 2, skin.dark)
	stroke(c, { 57, 77, 58, 80 }, 1, skin.dark)
	stroke(c, { 71, 77, 70, 80 }, 1, skin.dark)
	c:rect(58, 82, 12, 2, skin.shade)
	c:rect(62, 84, 1, 3, skin.shade):rect(66, 84, 1, 3, skin.shade)
	-- chin and jaw
	c:rect(57, 95, 14, 2, skin.shade)
	c:ellipse(62, 100, 5, 2, skin.light)
	if not female then
		c:rect(63, 102, 2, 3, skin.shade)
		stroke(c, { 40, 88, 48, 98, 58, 104 }, 1, skin.shade)
	end
	c:ellipse(56, 34, 14, 5, skin.light)
end

tagged("cutscene/v2/head", FW, FH, {
	{ "male", function(c) head(c, false) end },
	{ "female", function(c) head(c, true) end },
}, outlined)

-- ---------------------------------------------------------------- eyes

local function eye(c, cx, side, kind, female)
	local function lid(points, width) stroke(c, points, width, ink) end
	if kind == "calm" or kind == "smirk" then
		local top = kind == "smirk" and 62 or 60
		c:poly({ cx - 10, 64, cx - 6, top, cx, top - 1, cx + 6, top, cx + 10, 64, cx + 6, 67, cx, 68, cx - 6, 67 }, eye_white)
		c:disc(cx - side, 64, 3, iris)
		c:disc(cx - side, 64, 1, pupil)
		c:px(cx - side - 2, 62, pure)
		c:hline(cx - 8, top + 1, 17, eye_shadow)
		-- a heavy upper lid, the crease above, a thin lower lid and the bag under it
		lid({ cx - 11, 64, cx - 6, top - 1, cx, top - 2, cx + 6, top - 1, cx + 11, 64 }, 3)
		stroke(c, { cx - 8, top - 4, cx, top - 5, cx + 8, top - 4 }, 1, skin.dark)
		stroke(c, { cx - 8, 68, cx, 69, cx + 8, 68 }, 1, skin.dark)
		stroke(c, { cx - 6, 72, cx + 5, 72 }, 1, skin.shade)
		if kind == "smirk" then c:hline(cx - 7, 67, 15, skin.dark) end
	else
		local rx, ry = 10, kind == "surprise" and 7 or 6
		c:ellipse(cx, 63, rx, ry, eye_white)
		if kind == "surprise" then
			c:disc(cx, 63, 3, iris)
			c:disc(cx, 63, 1, pupil)
			c:rect(cx - 2, 61, 2, 1, pure)
		elseif kind == "wild" then
			-- pupils shrunk to points: the stare of the scene
			c:disc(cx - side * 2, 63, 2, iris)
			c:px(cx - side * 2, 63, pupil)
			c:px(cx - side * 2 - 1, 62, pure)
			for i = -1, 1, 2 do stroke(c, { cx + i * 9, 63, cx + i * 6, 62 }, 1, H("#d06a7a")) end
		else
			c:disc(cx - side, 64, 1, pupil)
			c:px(cx - side - 1, 63, pure)
			c:hline(cx - 6, 69, 13, H("#d8e4f0"))   -- wet lower lid
		end
		lid({ cx - rx - 1, 63, cx - 6, 63 - ry - 1, cx, 63 - ry - 2, cx + 6, 63 - ry - 1, cx + rx + 1, 63 }, 2)
		stroke(c, { cx - rx, 64, cx - 5, 63 + ry, cx + 5, 63 + ry, cx + rx, 64 }, 1, ink)
		stroke(c, { cx - 8, 63 - ry - 5, cx, 63 - ry - 6, cx + 8, 63 - ry - 5 }, 1, skin.dark)
		for i = 0, 2 do stroke(c, { cx - 7 + i * 5, 73, cx - 5 + i * 5, 75 }, 1, skin.dark) end
	end
	if female then
		local x = cx + 10 * side
		stroke(c, { x, 62, x + 4 * side, 57 }, 2, ink)
		stroke(c, { x - 4 * side, 59, x - 2 * side, 55 }, 1, ink)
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
tagged("cutscene/v2/eyes", FW, FH, eyes)

-- ---------------------------------------------------------------- brows: thick and sharp

local function brows(c, left, right)
	for _, points in ipairs({ left, right or flip(left) }) do
		c:poly(points, hair.dark)
		c:shift(0, 1, function() c:poly(points, hair.dark) end)
		-- single hairs on the upper edge
		local x0, y0 = points[1], points[2]
		for i = 0, 4 do c:px(x0 + 2 + i * 4, y0 - 1 + (i % 2), hair.base) end
	end
end

tagged("cutscene/v2/brows", FW, FH, {
	{ "calm", function(c) brows(c, { 37, 54, 47, 49, 61, 51, 61, 55, 47, 53, 38, 57 }) end },
	{ "calm_grim", function(c) brows(c, { 37, 49, 50, 49, 61, 56, 60, 59, 49, 53, 37, 53 }) end },
	{ "smirk", function(c)
		brows(c, { 37, 53, 50, 52, 61, 54, 61, 57, 50, 56, 37, 57 },
			{ 67, 50, 78, 41, 92, 45, 92, 49, 79, 45, 68, 54 })
	end },
	{ "wild", function(c) brows(c, { 35, 41, 48, 43, 62, 53, 60, 56, 47, 48, 36, 46 }) end },
	{ "surprise", function(c) brows(c, { 36, 47, 47, 39, 60, 42, 60, 46, 47, 43, 37, 51 }) end },
	{ "fear", function(c) brows(c, { 36, 51, 48, 47, 59, 38, 62, 43, 50, 51, 37, 55 }) end },
})

-- ---------------------------------------------------------------- mouths

local function lips(c, line, low_y, low_w)
	stroke(c, line, 2, lip.dark)
	if low_y then
		c:rect(64 - low_w // 2, low_y, low_w, 3, lip.base)
		c:rect(62 - low_w // 4, low_y, low_w // 2, 1, lip.light)
		c:rect(64 - low_w // 2 + 2, low_y + 4, low_w - 4, 1, skin.dark)
	end
end

tagged("cutscene/v2/mouth", FW, FH, {
	{ "calm", function(c) lips(c, { 53, 89, 58, 88, 62, 89, 66, 89, 70, 88, 75, 89 }, 91, 14) end },
	{ "calm_smile", function(c)
		lips(c, { 52, 86, 57, 90, 64, 91, 71, 90, 76, 86 }, 93, 12)
		stroke(c, { 50, 84, 52, 87 }, 1, skin.dark)
		c:px(77, 85, skin.dark)
	end },
	{ "calm_grim", function(c) lips(c, { 52, 92, 58, 88, 64, 88, 70, 88, 76, 92 }, 91, 12) end },
	{ "smirk", function(c)
		lips(c, { 53, 91, 60, 90, 66, 90, 72, 87, 77, 83 }, 92, 12)
		stroke(c, { 79, 79, 81, 84, 79, 88 }, 1, skin.dark)
	end },
	{ "wild", function(c)
		-- a clenched grin: both rows of teeth, the gums barely, deep corners
		c:poly({ 42, 82, 52, 86, 64, 87, 76, 86, 86, 82, 81, 94, 72, 100, 56, 100, 47, 94 }, mouth_dark)
		c:poly({ 46, 84, 54, 87, 64, 88, 74, 87, 82, 84, 80, 91, 48, 91 }, teeth)
		c:poly({ 50, 93, 78, 93, 72, 98, 56, 98 }, teeth)
		for x = 50, 78, 4 do
			c:vline(x, 87, 4, teeth_shade)
			c:vline(x + 1, 93, 4, teeth_shade)
		end
		c:hline(48, 92, 32, mouth_dark)
		stroke(c, { 42, 82, 52, 86, 64, 87, 76, 86, 86, 82 }, 2, ink)
		stroke(c, { 42, 82, 47, 94, 56, 100, 72, 100, 81, 94, 86, 82 }, 2, ink)
		stroke(c, { 39, 77, 42, 82, 40, 86 }, 1, skin.dark)
		stroke(c, { 89, 77, 86, 82, 88, 86 }, 1, skin.dark)
	end },
	{ "surprise", function(c)
		c:ellipse(64, 92, 7, 8, lip.base)
		c:ellipse(64, 92, 5, 6, mouth_dark)
		c:rect(60, 86, 9, 2, teeth)
		stroke(c, { 57, 86, 64, 84, 71, 86 }, 1, lip.dark)
	end },
	{ "fear", function(c)
		c:poly({ 49, 89, 57, 84, 71, 84, 79, 89, 77, 101, 69, 98, 59, 98, 51, 101 }, mouth_dark)
		c:poly({ 53, 87, 58, 85, 70, 85, 75, 87, 74, 90, 54, 90 }, teeth)
		c:poly({ 56, 95, 72, 95, 70, 98, 58, 98 }, teeth_shade)
		c:ellipse(64, 97, 5, 2, H("#7a2638"))   -- the tongue
		for x = 58, 70, 4 do c:vline(x, 85, 5, teeth_shade) end
		stroke(c, { 51, 101, 49, 89, 57, 84, 71, 84, 79, 89, 77, 101 }, 1, lip.dark)
		stroke(c, { 51, 101, 59, 98, 69, 98, 77, 101 }, 1, lip.base)
	end },
})

-- ---------------------------------------------------------------- the fire axe

-- A real fire axe: a long ash handle with a swell at its end, a smallish painted head - a
-- curved blade with a band of bare ground steel along the edge on one side, a pick on the
-- other. The axe lies along the handle from the bottom up to the upper right. (u, v): u along
-- the handle (up), v across it (to the lower right, where the blade is). The canvas is wider
-- than the shot so that the arm comes in from outside the picture.
local AXE_W, AXE_H = 260, 180
local P0 = { 196, 26 }                 -- the eye of the head
local D = { 0.45, -0.893 }
local N = { 0.893, 0.45 }
local function at(u, v) return floor(P0[1] + u * D[1] + v * N[1] + 0.5), floor(P0[2] + u * D[2] + v * N[2] + 0.5) end
local function local_poly(list, k)
	k = k or 1
	local out = {}
	for i = 1, #list, 2 do
		local x, y = at(list[i] * k, list[i + 1] * k)
		out[#out + 1] = x
		out[#out + 1] = y
	end
	return out
end
local function local_line(c, list, width, color) stroke(c, local_poly(list), width, color) end

local RED = { base = H("#c8102e"), shade = H("#8e0a24"), dark = H("#5a0616"), light = H("#ee2a3a"), shine = H("#ff8a9a") }
local STEEL = { dark = H("#3a3a48"), shade = H("#6a7084"), base = H("#a8b0c4"), light = H("#d8deea") }
local WOOD = { dark = H("#4a2c16"), shade = H("#6e4428"), base = H("#9a6838"), light = H("#c89058") }

-- the head round its eye: the blade fans out to +v and ends in a curved edge, the pick tapers
-- to -v and droops a little
local BLADE = { -7, 7, 7, 7, 13, 20, 16, 25, 10, 27, 0, 28, -10, 27, -16, 25, -13, 20 }
local CHEEK = { -7, -7, 7, -7, 7, 7, -7, 7 }
local PICK = { 6, -7, 2, -22, -2, -31, -4, -24, -6, -7 }
local EDGE = { 14, 22, 16, 25, 10, 27, 0, 28, -10, 27, -16, 25, -14, 22, 0, 23 }   -- the bare steel

local GRIP = -96       -- u of the top of the fist (the index finger)
local HEAD_K = 1.25    -- the head is drawn this much larger than its numbers: it must read in the shot
local KNOB = -130      -- u of the end of the handle

local function axe_head(c, color)
	c:poly(local_poly(BLADE, HEAD_K), color)
	c:poly(local_poly(CHEEK, HEAD_K), color)
	c:poly(local_poly(PICK, HEAD_K), color)
end

A.sprite("cutscene/v2/axe", { w = AXE_W, h = AXE_H }, function(s)
	local c = s:canvas(1)
	-- the ash handle: straight, a little thicker towards its end, the swell of the knob, grain
	c:poly(local_poly({ 10, -4, 10, 4, KNOB + 26, 5, KNOB + 8, 6, KNOB + 2, 8, KNOB, 7, KNOB, -7, KNOB + 2, -8, KNOB + 8, -6, KNOB + 26, -5 }), WOOD.base)
	c:poly(local_poly({ 10, 1, 10, 4, KNOB + 26, 5, KNOB + 8, 6, KNOB + 2, 8, KNOB, 7, KNOB, 2, KNOB + 26, 2 }), WOOD.shade)
	local_line(c, { 8, -2, KNOB + 6, -3 }, 1, WOOD.light)
	for i = 0, 9 do
		local u0 = -14 - i * 11
		local v0 = (i % 3) - 1
		local_line(c, { u0, v0, u0 - 7, v0 }, 1, WOOD.dark)
	end
	local_line(c, { KNOB + 1, -6, KNOB + 1, 6 }, 1, WOOD.dark)
	-- the painted head: lit from above, its lower half and the underside of the pick in shadow
	axe_head(c, RED.base)
	c:poly(local_poly({ -7, -7, 7, -7, 7, 7, 13, 20, 16, 25, 10, 21, 3, 9, 3, -7 }, HEAD_K), RED.light)
	c:poly(local_poly({ -7, 7, -13, 20, -16, 25, -10, 21, -5, 9 }, HEAD_K), RED.shade)
	c:poly(local_poly({ -6, -7, -4, -24, -2, -31, -3, -20, -2, -7 }, HEAD_K), RED.shade)
	c:poly(local_poly({ -7, -7, -7, 7, -5, 7, -5, -7 }, HEAD_K), RED.dark)
	-- the bare steel of the edge and of the tip of the pick
	c:poly(local_poly(EDGE, HEAD_K), STEEL.base)
	c:poly(local_poly({ -14, 22, -16, 25, -10, 27, 0, 28, 0, 25, -8, 24 }, HEAD_K), STEEL.shade)
	stroke(c, local_poly({ 15, 26, 9, 28, 0, 29, -9, 28, -15, 26 }, HEAD_K), 1, STEEL.light)
	c:poly(local_poly({ 1, -25, -2, -31, -4, -25 }, HEAD_K), STEEL.base)
	-- where the handle comes through the eye: its top end with the wedge driven into it
	local ex, ey = at(8 * HEAD_K, 0)
	c:rect(ex - 3, ey - 2, 6, 4, WOOD.shade):hline(ex - 3, ey - 2, 6, WOOD.light)
	c:px(ex, ey - 1, WOOD.dark):px(ex, ey, WOOD.dark)
	-- worn paint: a few chips of steel showing through, and a hard highlight along the top
	for _, chip in ipairs({ { 4, 15 }, { -9, 18 }, { 2, -15 } }) do
		local x, y = at(chip[1] * HEAD_K, chip[2] * HEAD_K)
		c:rect(x, y, 2, 1, STEEL.shade)
	end
	stroke(c, local_poly({ 6, -6, 12, 19 }, HEAD_K), 1, RED.shine)
	stroke(c, local_poly({ 6, -6, 6, 4 }, HEAD_K), 1, pure)
	c:outline(ink, { diagonal = true })
end)

-- the steel and the paint of the head in white: where the glint of the shader runs
A.sprite("cutscene/v2/axe_blade", { w = AXE_W, h = AXE_H }, function(s)
	axe_head(s:canvas(1), pure)
end)

-- A fist round the handle seen from the fingers' side: four fingers across the handle (the
-- knuckles on the far side, the middle joints creased, the tips tucked under), the thumb
-- wrapped over the index and middle fingers, the back of the hand and the wrist going down
-- to the lower left into the white cuff and the sleeve, out of the picture.
A.sprite("cutscene/v2/axe_hand", { w = AXE_W, h = AXE_H }, function(s)
	local c = s:canvas(1)
	-- the forearm: along this way out of the picture, from the wrist under the fist
	local fx, fy = -0.83, 0.56
	local px, py = -fy, fx      -- across the forearm
	local wx, wy = at(GRIP - 30, -4)
	local function arm(along, across) return floor(wx + fx * along + px * across + 0.5), floor(wy + fy * along + py * across + 0.5) end
	local function arm_poly(list)
		local out = {}
		for i = 1, #list, 2 do
			local x, y = arm(list[i], list[i + 1])
			out[#out + 1] = x
			out[#out + 1] = y
		end
		return out
	end
	-- the sleeve of the jacket, with a fold, then the white cuff
	c:poly(arm_poly({ 14, -16, 120, -22, 120, 24, 14, 17 }), shirt.base)
	c:poly(arm_poly({ 14, 8, 120, 12, 120, 24, 14, 17 }), shirt.shade)
	stroke(c, arm_poly({ 18, -14, 70, -18 }), 2, shirt.light)
	stroke(c, arm_poly({ 40, 2, 58, 6, 76, 3 }), 1, shirt.dark)
	c:poly(arm_poly({ 8, -14, 16, -15, 16, 16, 8, 14 }), inner.base)
	c:poly(arm_poly({ 8, 6, 16, 7, 16, 16, 8, 14 }), inner.shade)
	-- the wrist and the back of the hand, the tendons catching the light
	c:poly(arm_poly({ -16, -13, 9, -12, 9, 13, -12, 13 }), skin.base)
	c:poly(arm_poly({ -12, 5, 9, 6, 9, 13, -12, 13 }), skin.shade)
	c:poly(local_poly({ GRIP + 2, -14, GRIP - 4, -16, GRIP - 30, -15, GRIP - 30, -6, GRIP - 2, -9 }), skin.base)
	stroke(c, local_poly({ GRIP - 6, -13, GRIP - 26, -12 }), 1, skin.light)
	stroke(c, local_poly({ GRIP - 12, -15, GRIP - 28, -14 }), 1, skin.light)
	-- four fingers across the handle, top to bottom: index, middle, ring, little. Each is its
	-- own rounded cylinder with an ink seam to the next: lit along its upper side, in shadow
	-- below, the knuckle bulging on the far side, the tucked tip rounded on the near side.
	local heights = { 7, 7, 7, 6 }
	local top = GRIP
	local fingers = {}
	for k, height in ipairs(heights) do
		local bottom = top - height
		local mid = (top + bottom) / 2
		local near = k == 4 and 10 or 12
		local far = k == 4 and -12 or -14
		fingers[k] = { top = top, bottom = bottom, mid = mid, near = near, far = far }
		top = bottom
	end
	-- the little finger first: each finger above lies over the one below it
	for k = #fingers, 1, -1 do
		local f = fingers[k]
		local shape = local_poly({ f.top, f.far + 3, f.top, f.near - 2, f.top - 1, f.near, f.mid, f.near + 1,
			f.bottom + 1, f.near, f.bottom, f.near - 2, f.bottom, f.far + 3, f.bottom + 1, f.far + 1, f.mid, f.far,
			f.top - 1, f.far + 1 })
		heavy(c, shape, skin.base)
		c:poly(local_poly({ f.mid, f.far + 1, f.mid, f.near, f.bottom + 1, f.near - 1, f.bottom + 1, f.far + 2 }), skin.shade)
		stroke(c, local_poly({ f.top - 1, f.far + 3, f.top - 1, f.near - 2 }), 1, skin.light)
		-- the knuckle: a hard lit bump
		local kx, ky = at(f.mid + 1, f.far + 2)
		c:rect(kx - 1, ky - 1, 3, 2, skin.light):px(kx, ky - 1, skin.shine)
		-- the middle joint: a short crease with its fold of light
		stroke(c, local_poly({ f.top - 1, 2, f.bottom + 1, 3 }), 1, skin.dark)
		stroke(c, local_poly({ f.top - 1, 3, f.mid, 3 }), 1, skin.light)
		-- the tucked tip, darker as it turns under
		stroke(c, local_poly({ f.top - 2, f.near - 1, f.bottom + 2, f.near - 1 }), 1, skin.dark)
	end
	local last = fingers[#fingers]
	-- the heel of the palm under the little finger, round the handle
	heavy(c, local_poly({ last.bottom, -11, last.bottom - 5, -10, last.bottom - 7, 1, last.bottom - 4, 9, last.bottom, 9 }), skin.shade)
	-- the thumb: frontmost and lightest, wrapped over the index and middle fingers, its nail
	-- on the near side
	local thumb = { GRIP + 3, -16, GRIP + 4, -10, GRIP + 1, 0, GRIP - 3, 8, GRIP - 7, 13, GRIP - 12, 14, GRIP - 15, 11,
		GRIP - 14, 5, GRIP - 10, -3, GRIP - 6, -12, GRIP - 2, -18 }
	heavy(c, local_poly(thumb), skin.light)
	c:poly(local_poly({ GRIP - 6, -12, GRIP - 10, -3, GRIP - 14, 5, GRIP - 15, 11, GRIP - 11, 6, GRIP - 7, -3, GRIP - 3, -12 }), skin.base)
	stroke(c, local_poly({ GRIP + 3, -14, GRIP + 3, -9, GRIP, 0, GRIP - 4, 7 }), 1, skin.shine)
	stroke(c, local_poly({ GRIP - 2, -6, GRIP - 7, -3 }), 1, skin.dark)          -- the joint of the thumb
	-- the nail: a lit plate with its pale tip
	c:poly(local_poly({ GRIP - 5, 8, GRIP - 7, 12, GRIP - 11, 12, GRIP - 10, 7, GRIP - 7, 6 }), skin.shine)
	stroke(c, local_poly({ GRIP - 6, 12, GRIP - 10, 12 }), 1, skin.shade)
	local nx, ny = at(GRIP - 8, 9)
	c:px(nx, ny, pure)
	c:outline(ink, { diagonal = true })
end)

-- ---------------------------------------------------------------- shadows on the wall

local black = H("#05020a")

local function limb(c, points, width) stroke(c, points, width, black) end

--- A limb that narrows from w0 to w1 pixels along its points: thigh to ankle, shoulder to wrist.
local function taper(c, points, w0, w1)
	local total = 0
	for i = 1, #points - 3, 2 do
		total = total + sqrt((points[i + 2] - points[i]) ^ 2 + (points[i + 3] - points[i + 1]) ^ 2)
	end
	local gone = 0
	for i = 1, #points - 3, 2 do
		local x0, y0, x1, y1 = points[i], points[i + 1], points[i + 2], points[i + 3]
		local l = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		local steps = math.max(1, floor(l))
		for k = 0, steps do
			local t = (gone + l * k / steps) / math.max(1, total)
			local r = (w0 + (w1 - w0) * t) / 2
			c:disc(floor(x0 + (x1 - x0) * k / steps + 0.5), floor(y0 + (y1 - y0) * k / steps + 0.5), math.max(1, floor(r + 0.5)), black)
		end
		gone = gone + l
	end
end

--- An arm: shoulder, elbow, wrist; the upper arm thicker than the forearm, a fist at the end.
local function arm(c, sx, sy, ex, ey, hx, hy)
	taper(c, { sx, sy, ex, ey }, 10, 8)
	taper(c, { ex, ey, hx, hy }, 8, 6)
	c:disc(hx, hy, 4, black)
end

--- A leg: hip, knee, ankle, and a shoe pointing "way" (1 right, -1 left).
local function leg(c, hx, hy, kx, ky, ax, ay, way)
	taper(c, { hx, hy, kx, ky }, 15, 11)
	taper(c, { kx, ky, ax, ay }, 11, 7)
	c:poly({ ax - way * 4, ay - 3, ax + way * 3, ay - 4, ax + way * 13, ay, ax + way * 13, ay + 3, ax - way * 5, ay + 3 }, black)
end

--- The torso: sloping shoulders from the neck, the chest, a narrower waist, the hips; the neck
--- up to the chin.
local function torso(c, neck, sl, sr, wl, wr, hl, hr)
	taper(c, { neck[1], neck[2], neck[3], neck[4] }, 7, 9)
	local nx, ny = neck[3], neck[4]
	c:poly({ nx - 4, ny - 1, nx + 4, ny - 1,
		sr[1] - 2, sr[2] - 1, sr[1] + 1, sr[2] + 2, sr[1] + 1, sr[2] + 8,   -- the round of the right shoulder
		wr[1], wr[2], hr[1], hr[2], hl[1], hl[2], wl[1], wl[2],
		sl[1] - 1, sl[2] + 8, sl[1] - 1, sl[2] + 2, sl[1] + 2, sl[2] - 1 }, black)
end

-- a body for a shadow; the game puts the head into slice "head" (a portrait of 128x108
-- squeezed to its size: small, for grown-up proportions)
local function shadow(path, head, draw)
	A.sprite(path, { w = 150, h = 180 }, function(s)
		draw(s:canvas(1))
		s:slice("head", head[1], head[2], 34, 29)
	end)
end

--- An open hand thrown up: the palm, four splayed fingers and the thumb.
local function open_hand(c, x, y, way)
	c:ellipse(x, y, 4, 5, black)
	for i = -2, 1 do taper(c, { x + i * 2, y - 3, x + i * 3 + way, y - 11 + abs(i) }, 3, 2) end
	taper(c, { x - way * 3, y, x - way * 9, y - 4 }, 3, 2)
end

--- The silhouette of the axe: a long handle with its end below the hands (hx, hy), the head
--- at (ex, ey) - a curved blade to one side, the pick to the other. side: 1 blade to the right
--- of the way from the hands to the head, -1 to the left.
local function axe_shape(c, hx, hy, ex, ey, side)
	side = side or 1
	local dx, dy = ex - hx, ey - hy
	local l = sqrt(dx * dx + dy * dy)
	local ux, uy = dx / l, dy / l
	local nx, ny = -uy * side, ux * side
	local function p(u, v) return floor(ex + ux * u + nx * v + 0.5), floor(ey + uy * u + ny * v + 0.5) end
	local kx, ky = p(-l - 8, 0)
	limb(c, { kx, ky, ex, ey }, 3)
	c:disc(kx, ky, 2, black)
	local pts = {}
	for _, q in ipairs({ { 4, 0 }, { 5, 4 }, { 8, 13 }, { 3, 15 }, { -4, 15 }, { -7, 13 }, { -4, 4 }, { -4, 0 },
			{ -3, -6 }, { -1, -14 }, { 1, -7 } }) do
		local x, y = p(q[1], q[2])
		pts[#pts + 1] = x
		pts[#pts + 1] = y
	end
	c:poly(pts, black)
end

-- winding up: leaning back, both arms high, the axe behind the head
shadow("cutscene/v2/shadow_raise", { 58, 26 }, function(c)
	torso(c, { 74, 50, 73, 60 }, { 60, 60 }, { 90, 58 }, { 64, 96 }, { 86, 94 }, { 62, 114 }, { 90, 112 })
	arm(c, 88, 62, 102, 38, 84, 14)
	arm(c, 62, 64, 50, 40, 80, 12)
	axe_shape(c, 82, 13, 34, 6, -1)
	leg(c, 68, 112, 54, 144, 42, 174, -1)
	leg(c, 86, 110, 98, 142, 104, 174, 1)
end)

-- the blow: a lunge forward, arms thrown out, the axe coming down ahead of him
shadow("cutscene/v2/shadow_strike", { 50, 26 }, function(c)
	torso(c, { 67, 50, 70, 60 }, { 58, 64 }, { 88, 60 }, { 60, 98 }, { 86, 96 }, { 58, 116 }, { 88, 114 })
	arm(c, 86, 63, 104, 74, 120, 86)
	arm(c, 60, 67, 88, 86, 117, 88)
	axe_shape(c, 119, 87, 138, 114, 1)
	leg(c, 82, 114, 106, 140, 112, 172, 1)
	leg(c, 64, 116, 52, 146, 36, 170, -1)
end)

-- afterwards: standing, head down, the axe hanging from one hand
shadow("cutscene/v2/shadow_stand", { 56, 22 }, function(c)
	torso(c, { 73, 46, 75, 56 }, { 58, 58 }, { 92, 58 }, { 63, 96 }, { 87, 96 }, { 61, 114 }, { 89, 114 })
	arm(c, 60, 62, 54, 88, 54, 114)
	arm(c, 90, 62, 100, 88, 108, 114)
	axe_shape(c, 108, 115, 120, 166, 1)
	leg(c, 68, 112, 66, 146, 64, 176, -1)
	leg(c, 84, 112, 88, 146, 92, 176, 1)
end)

-- the other one recoils: leaning away, hands up before the face
shadow("cutscene/v2/shadow_victim", { 64, 28 }, function(c)
	torso(c, { 81, 52, 80, 62 }, { 68, 64 }, { 96, 64 }, { 70, 100 }, { 94, 100 }, { 72, 120 }, { 98, 120 })
	taper(c, { 70, 66, 50, 60 }, 10, 8)
	taper(c, { 50, 60, 40, 44 }, 8, 6)
	open_hand(c, 38, 40, -1)
	taper(c, { 94, 68, 74, 82 }, 10, 8)
	taper(c, { 74, 82, 56, 66 }, 8, 6)
	open_hand(c, 54, 62, -1)
	leg(c, 78, 120, 72, 150, 62, 176, -1)
	leg(c, 94, 120, 106, 150, 116, 176, 1)
end)

-- ---------------------------------------------------------------- speed lines

-- slanted streaks across the whole shot, for the swing
A.sprite("cutscene/v2/speed_side", { w = 320, h = 180, frames = 2 }, function(s)
	for frame = 1, 2 do
		local c = s:canvas(frame)
		for i = 0, 55 do
			local y = (hash(i, frame * 5) % 220) - 20
			local x = hash(frame, i * 3) % 320 - 60
			local l = 50 + hash(i, 11) % 120
			local color = A.alpha(i % 4 == 0 and H("#ff3ea5") or H("#f4f0ff"), 0.35 + (hash(i, 9) % 40) / 100)
			stroke(c, { x, y, x + l, y + floor(l * 0.35) }, 1 + (i % 5 == 0 and 1 or 0), color)
		end
	end
end)

A.done()
