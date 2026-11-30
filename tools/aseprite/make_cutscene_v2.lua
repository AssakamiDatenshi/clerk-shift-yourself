-- The second look of the scene in the alley (scripts/reprisal.gd): heavier, more real
-- proportions and a manga thriller staging - bold double outlines, hard shadows laid with
-- hatching, a real fire axe of painted steel on an ash handle, a hand that grips it, shadows on
-- the wall in strong poses, speed lines and big sound words. Same colours as the first look.
-- The first look (make_cutscene.lua, art_src/cutscene/*) stays as it is; whatever is not drawn
-- here again is still taken from it.
-- Output: art_src/cutscene/v2/*.aseprite -> assets/sprites/cutscene/v2/...
--   powershell -ExecutionPolicy Bypass -File tools\aseprite\generate.ps1 -Name cutscene_v2
-- The face layers are 128x150 in the key colours of data/cutscene.json, like the first ones
-- (scripts/cutscene_portrait.gd puts them together): eyes at (49, 63) and (79, 63), so the
-- glasses, hair and clothes of the first look still fit.
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")

local floor, sqrt, abs, cos, sin, pi = math.floor, math.sqrt, math.abs, math.cos, math.sin, math.pi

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

--- Hatching: inside the rectangle, every pixel of colour "from" on a diagonal line every
--- "step" pixels becomes "line". way 1 runs down to the right, -1 down to the left.
local function hatch(c, x0, y0, w, h, from, line, step, way)
	way = way or 1
	for y = y0, y0 + h - 1 do
		for x = x0, x0 + w - 1 do
			if c:get(x, y, "color") == from and (x * way + y) % step == 0 then c:px(x, y, line) end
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
	-- the shadows hatched like ink drawings
	if female then   -- only the far side: hatching on a woman's cheeks reads as stubble
		hatch(c, 78, 30, 24, 80, skin.shade, skin.dark, 4, 1)
	else
		hatch(c, 30, 30, 70, 80, skin.shade, skin.dark, 4, 1)
	end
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

-- The axe lies along a handle from the lower left corner up to the right. (u, v): u along the
-- handle (up), v across it (to the lower right, where the blade is).
local P0 = { 104, 66 }
local D = { 0.48, -0.88 }
local N = { 0.88, 0.48 }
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

-- the painted head: cheek round the eye, the fan of the blade, the pick behind
local HEAD = { -9, -8, 9, -8, 10, 8, 22, 36, 24, 46, -24, 48, -22, 36, -10, 8 }
local BEVEL = { 23, 38, 24, 46, 12, 49, 0, 50, -12, 49, -24, 48, -23, 38, 0, 40 }
local PICK = { -7, -8, 7, -8, 3, -30, -2, -46, -5, -30 }

local BIG_HEAD = 1.3   -- the head is drawn this much larger than its numbers

local function axe_head(c, color)
	c:poly(local_poly(HEAD, BIG_HEAD), color)
	c:poly(local_poly(PICK, BIG_HEAD), color)
end

A.sprite("cutscene/v2/axe", { w = 180, h = 180 }, function(s)
	local c = s:canvas(1)
	-- the ash handle, a little thicker towards the swell of its end, grain along it
	c:poly(local_poly({ 4, -6, 4, 6, -140, 7, -150, 9, -150, -8, -140, -7 }), WOOD.base)
	c:poly(local_poly({ 4, 2, 4, 6, -140, 7, -150, 9, -150, 3, -140, 2 }), WOOD.shade)
	local_line(c, { 2, -3, -146, -4 }, 1, WOOD.light)
	for i = 0, 9 do
		local u0 = -10 - i * 13
		local_line(c, { u0, (i % 3) - 1, u0 - 9, (i % 3) - 1 }, 1, WOOD.dark)
	end
	-- the head: red paint, the bevel of bare ground steel, chips where the paint has gone
	axe_head(c, RED.base)
	c:poly(local_poly({ -9, -8, 9, -8, 10, 2, -10, 2 }, BIG_HEAD), RED.light)
	c:poly(local_poly({ 10, 8, 22, 36, 23, 38, 6, 30 }, BIG_HEAD), RED.shade)
	c:poly(local_poly({ 3, -30, -2, -46, -5, -30 }, BIG_HEAD), RED.shade)
	c:poly(local_poly(BEVEL, BIG_HEAD), STEEL.base)
	c:poly(local_poly({ 23, 38, 24, 46, 12, 49, 12, 41 }, BIG_HEAD), STEEL.shade)
	local_line(c, { 31, 61, 0, 66, -31, 64 }, 2, STEEL.light)
	local_line(c, { 26, 64, -23, 65 }, 1, pure)
	for _, chip in ipairs({ { -18, 34 }, { 5, 23 }, { -8, 44 }, { 16, 39 }, { 0, -26 } }) do
		local x, y = at(chip[1], chip[2])
		c:rect(x, y, 3, 2, STEEL.dark):px(x + 1, y, STEEL.shade)
	end
	-- the eye with the wedge of the handle, a hard white highlight across the cheek
	local ex, ey = at(0, -2)
	c:rect(ex - 3, ey - 2, 6, 4, WOOD.shade):hline(ex - 3, ey - 2, 6, WOOD.light)
	local_line(c, { 10, -8, -10, 31 }, 1, RED.shine)
	local_line(c, { 8, -8, -8, 23 }, 1, pure)
	-- hatching on the side away from the light
	hatch(c, 40, 0, 140, 180, RED.shade, RED.dark, 3, -1)
	hatch(c, 0, 40, 180, 140, WOOD.shade, WOOD.dark, 3, -1)
	c:outline(ink, { diagonal = true })
end)

-- the steel and the paint of the head in white: where the glint of the shader runs
A.sprite("cutscene/v2/axe_blade", { w = 180, h = 180 }, function(s)
	axe_head(s:canvas(1), pure)
end)

-- the fist round the handle: four fingers across it, the thumb over them, the wrist going down
-- into the cuff and the sleeve in the lower left corner
A.sprite("cutscene/v2/axe_hand", { w = 180, h = 180 }, function(s)
	local c = s:canvas(1)
	c:poly({ 0, 118, 36, 110, 70, 148, 60, 180, 0, 180 }, shirt.base)
	c:poly({ 0, 150, 44, 150, 62, 168, 58, 180, 0, 180 }, shirt.shade)
	c:shift(10, -18, function()
	c:poly({ 0, 138, 30, 124, 56, 132, 62, 162, 44, 180, 0, 180 }, shirt.base)
	c:poly({ 0, 160, 40, 164, 56, 172, 48, 180, 0, 180 }, shirt.shade)
	stroke(c, { 2, 142, 28, 130, 50, 134 }, 2, shirt.light)
	c:poly({ 40, 132, 56, 128, 64, 156, 52, 162 }, inner.base)
	c:poly({ 52, 130, 56, 128, 64, 156, 60, 158 }, inner.shade)
	-- the back of the hand and the wrist
	c:poly(local_poly({ -78, -16, -98, -16, -104, -12 }), skin.base)
	c:poly({ 50, 132, 60, 120, 70, 128, 66, 150, 56, 152 }, skin.base)
	c:poly({ 58, 140, 66, 132, 66, 150, 58, 152 }, skin.shade)
	-- four fingers wrapped round the handle
	for k = 0, 3 do
		local u = -78 - k * 6
		local f = local_poly({ u, -10, u - 5, -10, u - 6, 10, u - 4, 12, u + 1, 12, u + 1, -9 })
		c:poly(f, skin.base)
		local_line(c, { u - 5, -8, u - 5, 10 }, 1, skin.dark)            -- the gap to the next finger
		local_line(c, { u, -9, u, 2 }, 1, skin.light)                      -- light on the top of the finger
		local kx, ky = at(u - 2, 5)
		c:rect(kx, ky, 2, 1, skin.dark)                                     -- the middle joint
		local nx, ny = at(u - 2, 11)
		c:rect(nx - 1, ny - 1, 3, 2, skin.shade)                            -- the finger tip
	end
	-- the thumb over the first two fingers
	c:poly(local_poly({ -76, -14, -70, -12, -73, 6, -79, 8, -81, -4 }), skin.base)
	local_line(c, { -71, -10, -74, 4 }, 1, skin.light)
	local tx, ty = at(-77, 6)
	c:rect(tx - 1, ty - 1, 3, 3, skin.light):px(tx, ty, skin.shine)       -- the nail
	local_line(c, { -79, -6, -80, 6 }, 1, skin.dark)
	end)
	hatch(c, 40, 110, 100, 70, skin.shade, skin.dark, 3, -1)
	hatch(c, 0, 120, 70, 60, shirt.shade, shirt.dark, 3, -1)
	c:outline(ink, { diagonal = true })
end)

-- ---------------------------------------------------------------- shadows on the wall

local black = H("#05020a")

local function limb(c, points, width) stroke(c, points, width, black) end

-- a body for a shadow; the game puts the head into slice "head" (a portrait of 128x108
-- squeezed to its size: small, for grown-up proportions)
local function shadow(path, head, draw)
	A.sprite(path, { w = 150, h = 180 }, function(s)
		draw(s:canvas(1))
		s:slice("head", head[1], head[2], 34, 29)
	end)
end

local function open_hand(c, x, y, way)
	c:disc(x, y, 4, black)
	for i = -2, 2 do limb(c, { x, y, x + i * 3 + way * 2, y - 10 + abs(i) * 2 }, 2) end
	limb(c, { x, y, x + way * 7, y + 2 }, 2)
end

local function axe_shape(c, hx, hy, ex, ey)
	-- handle from the hands (hx, hy) to the head at (ex, ey)
	limb(c, { hx, hy, ex, ey }, 3)
	local dx, dy = ex - hx, ey - hy
	local l = sqrt(dx * dx + dy * dy)
	local ux, uy = dx / l, dy / l
	local nx, ny = -uy, ux
	local function p(u, v) return floor(ex + ux * u + nx * v + 0.5), floor(ey + uy * u + ny * v + 0.5) end
	local pts = {}
	for _, q in ipairs({ { 6, 0 }, { 8, 6 }, { 14, 20 }, { -10, 22 }, { -6, 6 }, { -6, 0 }, { -2, -14 }, { 2, -14 } }) do
		local x, y = p(q[1], q[2])
		pts[#pts + 1] = x
		pts[#pts + 1] = y
	end
	c:poly(pts, black)
end

-- winding up: leaning back, both arms high, the axe behind the head
shadow("cutscene/v2/shadow_raise", { 58, 26 }, function(c)
	c:poly({ 58, 58, 88, 54, 94, 66, 90, 96, 88, 122, 60, 124, 58, 100, 52, 72 }, black)
	limb(c, { 70, 50, 74, 58 }, 7)
	limb(c, { 88, 58, 102, 36, 84, 14 }, 8)
	limb(c, { 58, 60, 46, 38, 78, 12 }, 8)
	c:disc(81, 13, 5, black)
	axe_shape(c, 81, 13, 34, 4)
	limb(c, { 64, 120, 48, 150, 36, 180 }, 11)
	limb(c, { 84, 120, 96, 150, 104, 180 }, 11)
end)

-- the blow: a lunge forward, arms thrown out, the axe coming down ahead of him
shadow("cutscene/v2/shadow_strike", { 50, 26 }, function(c)
	c:poly({ 50, 66, 76, 56, 92, 68, 94, 96, 86, 126, 58, 128, 50, 102, 46, 78 }, black)
	limb(c, { 64, 52, 68, 60 }, 7)
	limb(c, { 78, 62, 102, 74, 120, 84 }, 8)
	limb(c, { 52, 68, 82, 88, 118, 88 }, 8)
	c:disc(119, 86, 5, black)
	axe_shape(c, 119, 86, 138, 112)
	limb(c, { 80, 124, 104, 150, 112, 180 }, 11)
	limb(c, { 62, 126, 52, 152, 36, 180 }, 11)
end)

-- afterwards: standing, head down, the axe hanging from one hand
shadow("cutscene/v2/shadow_stand", { 56, 22 }, function(c)
	c:poly({ 58, 54, 92, 54, 96, 70, 92, 104, 90, 126, 62, 128, 58, 104, 54, 70 }, black)
	limb(c, { 74, 48, 75, 56 }, 7)
	limb(c, { 58, 58, 50, 90, 52, 118 }, 8)
	limb(c, { 92, 58, 104, 88, 110, 114 }, 8)
	c:disc(110, 115, 5, black)
	axe_shape(c, 110, 115, 120, 166)
	limb(c, { 68, 126, 66, 154, 64, 180 }, 11)
	limb(c, { 86, 126, 90, 154, 92, 180 }, 11)
end)

-- the other one recoils: leaning away, hands up before the face
shadow("cutscene/v2/shadow_victim", { 64, 28 }, function(c)
	c:poly({ 66, 60, 94, 62, 102, 78, 100, 110, 98, 130, 72, 130, 68, 106, 62, 78 }, black)
	limb(c, { 80, 54, 80, 62 }, 7)
	limb(c, { 68, 64, 48, 62, 38, 42 }, 8)
	limb(c, { 94, 66, 76, 80, 56, 66 }, 8)
	open_hand(c, 37, 38, -1)
	open_hand(c, 54, 62, -1)
	limb(c, { 76, 128, 70, 154, 60, 180 }, 11)
	limb(c, { 94, 128, 106, 154, 116, 180 }, 11)
end)

-- ---------------------------------------------------------------- speed lines

-- rays round the middle of the shot (two frames: they flicker)
A.sprite("cutscene/v2/speed_radial", { w = 320, h = 180, frames = 2 }, function(s)
	for frame = 1, 2 do
		local c = s:canvas(frame)
		for i = 0, 89 do
			local a = (i + (hash(i, frame) % 100) / 100) / 90 * pi * 2
			local from = 70 + hash(frame, i) % 40
			local width = 1 + (hash(i, 7) % 3 == 0 and 1 or 0)
			local color = A.alpha(i % 3 == 0 and H("#ffd6ec") or H("#f4f0ff"), 0.55 + (hash(i, 3) % 30) / 100)
			stroke(c, { floor(160 + cos(a) * from), floor(90 + sin(a) * from * 0.62),
				floor(160 + cos(a) * 260), floor(90 + sin(a) * 260 * 0.62) }, width, color)
		end
	end
end)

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

-- ---------------------------------------------------------------- sound words

-- chunky capitals, 6x8, one string per row
local BIG = {
	A = { ".####.", "##..##", "##..##", "######", "##..##", "##..##", "##..##", "##..##" },
	B = { "#####.", "##..##", "##..##", "#####.", "##..##", "##..##", "##..##", "#####." },
	D = { "#####.", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", "#####." },
	G = { ".#####", "##....", "##....", "##.###", "##..##", "##..##", "##..##", ".####." },
	H = { "##..##", "##..##", "##..##", "######", "##..##", "##..##", "##..##", "##..##" },
	I = { "######", "..##..", "..##..", "..##..", "..##..", "..##..", "..##..", "######" },
	K = { "##..##", "##.##.", "####..", "###...", "####..", "##.##.", "##..##", "##..##" },
	M = { "##..##", "######", "######", "##..##", "##..##", "##..##", "##..##", "##..##" },
	N = { "##..##", "###.##", "######", "##.###", "##..##", "##..##", "##..##", "##..##" },
	O = { ".####.", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####." },
	P = { "#####.", "##..##", "##..##", "#####.", "##....", "##....", "##....", "##...." },
	R = { "#####.", "##..##", "##..##", "#####.", "####..", "##.##.", "##..##", "##..##" },
	S = { ".#####", "##....", "##....", ".####.", "....##", "....##", "....##", "#####." },
	U = { "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####." },
	W = { "##..##", "##..##", "##..##", "##..##", "######", "######", "###.##", "##..##" },
	["-"] = { "......", "......", "......", "######", "######", "......", "......", "......" },
	["!"] = { "..##..", "..##..", "..##..", "..##..", "..##..", "......", "..##..", "..##.." },
}

--- A sound word: big slanted letters, a gradient from "top" to "bottom", a white then an ink
--- rim and a deep extrusion down to the right. by: pixels per cell; slant: shift per row.
local function sound(path, text, by, top, bottom, back)
	local cells = 0
	for i = 1, #text do cells = cells + (text:sub(i, i) == " " and 3 or 7) end
	local w = cells * by + 8 * by + 16
	local h = 8 * by + 16
	A.sprite(path, { w = w, h = h }, function(s)
		s:origin(floor(w / 2), floor(h / 2))
		local c = s:canvas(1)
		local function letters(dx, dy, color_of)
			local x = 6 + 8 * by // 2
			for i = 1, #text do
				local ch = text:sub(i, i)
				local rows = BIG[ch]
				if rows then
					for row = 1, 8 do
						local lean = floor((8 - row) * by * 0.45)
						for col = 1, 6 do
							if rows[row]:sub(col, col) == "#" then
								c:rect(x + (col - 1) * by + lean + dx, 6 + (row - 1) * by + dy, by, by, color_of(row))
							end
						end
					end
					x = x + 7 * by
				else
					x = x + 3 * by
				end
			end
		end
		for d = by, 1, -1 do letters(d, d, function() return back end) end
		letters(0, 0, function(row) return A.mix(top, bottom, (row - 1) / 7) end)
		c:on("light")
		letters(0, 0, function(row) return row == 1 and A.alpha(pure, 0.7) or nil end)
		c:outline(pure, { diagonal = true })
		-- and round the white rim a rim of ink, on the shadow layer
		local rim = {}
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				if not c:get(x, y) and not c:get(x, y, "outline") then
					for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }) do
						if c:get(x + d[1], y + d[2], "outline") then
							rim[#rim + 1] = { x, y }
							break
						end
					end
				end
			end
		end
		c:on("shadow")
		for _, p in ipairs(rim) do c:px(p[1], p[2], ink) end
	end)
end

sound("cutscene/v2/sfx_badump", "BA-DUMP", 4, H("#ffd6ec"), H("#ff3ea5"), H("#3a0a3e"))
sound("cutscene/v2/sfx_shing", "SHING!", 4, H("#ffffff"), H("#33e1ff"), H("#0c2a4a"))
sound("cutscene/v2/sfx_whoosh", "WHOOSH", 4, H("#f4f0ff"), H("#b56bff"), H("#22104a"))
sound("cutscene/v2/sfx_krak", "KRAK!", 6, H("#ffe0a0"), H("#e0143a"), H("#2a0410"))

A.done()
