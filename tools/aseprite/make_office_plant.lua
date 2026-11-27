-- The potted plant (map letter P): the finished sample of a tile with floor variants.
-- Output: art_src/tiles/plant.aseprite, layer groups @1..@5 (floors), two frames (looks):
-- a leafy bush and a palm. 32x40, the 32x32 cell starts 8 pixels from the top.
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")

-- single leaves: o = the vein side in shadow, # body, + lit edge
local LEAF_LEFT = {
	"..++++...",
	".+++####.",
	"++##oo###",
	".####oooo",
	"..#####oo",
	"....###..",
}
local LEAF_UP = {
	"...+...",
	"..++#..",
	".++o##.",
	".++o##.",
	"++#o###",
	".+#o##.",
	".##o##.",
	"..#o#..",
	"...o...",
}
local LEAF_SMALL = {
	"..++..",
	".++##.",
	"++oo##",
	".##oo#",
	"..###.",
}

local function mirrored(rows)
	local out = {}
	for i, row in ipairs(rows) do out[i] = row:reverse() end
	return out
end

local function pot(c, p, gold)
	local pot_color = A.ramp(p("pot"))
	local ink = A.color("ink")
	-- a tapered pot with a thick rim, lit from the upper left
	c:on("color"):poly({ 10, 29, 22, 29, 20, 39, 12, 39 }, pot_color.base)
	c:rect(9, 27, 14, 3, pot_color.base)
	c:on("shade")
	c:poly({ 18, 30, 22, 30, 20, 39, 17, 39 }, pot_color.shade)
	c:hline(10, 30, 12, pot_color.dark)
	c:hline(13, 38, 7, pot_color.shade)
	c:hline(18, 27, 5, A.mix(pot_color.base, pot_color.shade, 0.5))
	c:hline(9, 29, 14, pot_color.shade)
	c:on("light")
	c:hline(9, 27, 9, pot_color.shine)
	c:vline(12, 31, 5, pot_color.light)
	c:px(13, 36, pot_color.light)
	if gold then
		local band = p("gold")
		c:on("color"):hline(11, 33, 10, band)
		c:on("shade"):hline(18, 33, 3, A.darken(band, 0.25))
		c:on("shade"):hline(11, 34, 10, A.darken(band, 0.4))
		c:on("light"):hline(12, 33, 3, A.lighten(band, 0.55))
		c:on("light"):px(10, 27, A.lighten(band, 0.4)):px(21, 27, band)
	end
	c:on("outline")
	c:frame(8, 26, 16, 1, ink)
	c:erase(8, 26, 16, 1)
	c:on("color")
end

-- each leaf gets its own dark rim, so that the leaves stay apart from one another
local function leaf(c, x, y, rows, base, light)
	local legend = { ["#"] = base, ["+"] = light, o = A.darken(base, 0.28) }
	local rim = A.darken(base, 0.6)
	c:on("color")
	for j, row in ipairs(rows) do
		for i = 1, #row do
			if row:sub(i, i) ~= "." then
				for _, s in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
					local nx, ny = i + s[1], j + s[2]
					local other = rows[ny] and rows[ny]:sub(nx, nx) or ""
					if (other == "" or other == ".") and c:covered(x + nx - 1, y + ny - 1) then
						c:px(x + nx - 1, y + ny - 1, rim)
					end
				end
			end
		end
	end
	c:map(x, y, rows, legend)
end

local function bush(c, p)
	local green = p("leaf")
	local light = p("leaf_light")
	local deep = A.darken(green, 0.2)
	local soil = A.hex("#4a2e22")
	c:on("color")
	c:rect(11, 25, 10, 2, soil)
	c:on("light"):px(13, 25, A.lighten(soil, 0.2)):px(18, 25, A.lighten(soil, 0.2))
	c:on("color")
	-- stems
	local stem = A.darken(green, 0.35)
	c:line(15, 26, 12, 17, stem)
	c:line(16, 26, 16, 10, stem)
	c:line(17, 26, 21, 16, stem)
	-- from the back to the front
	leaf(c, 12, 2, LEAF_UP, deep, green)
	leaf(c, 7, 6, LEAF_SMALL, deep, green)
	leaf(c, 20, 7, mirrored(LEAF_SMALL), deep, green)
	leaf(c, 4, 11, LEAF_LEFT, green, light)
	leaf(c, 19, 10, mirrored(LEAF_LEFT), green, light)
	leaf(c, 13, 9, LEAF_UP, green, light)
	leaf(c, 8, 13, LEAF_SMALL, green, light)
	leaf(c, 5, 18, LEAF_LEFT, deep, green)
	leaf(c, 18, 18, mirrored(LEAF_LEFT), green, light)
	leaf(c, 18, 15, mirrored(LEAF_SMALL), green, light)
	leaf(c, 10, 19, LEAF_SMALL, green, light)
	leaf(c, 14, 17, { "..++..", ".+++#.", "++o###", "+#o###", ".#o##.", "..##.." }, green, light)
end

-- a palm frond: a rib along the points with leaflets hanging from it
local function frond(c, points, base, light, dark)
	for i = 1, #points - 1 do
		local x0, y0 = points[i][1], points[i][2]
		local x1, y1 = points[i + 1][1], points[i + 1][2]
		local steps = math.max(math.abs(x1 - x0), math.abs(y1 - y0))
		for step = 0, steps do
			local x = math.floor(x0 + (x1 - x0) * step / steps + 0.5)
			local y = math.floor(y0 + (y1 - y0) * step / steps + 0.5)
			if (x + i) % 2 == 0 then
				c:vline(x, y + 1, 3, base)
				c:px(x, y + 4, dark)
			else
				c:vline(x, y + 1, 2, dark)
			end
			c:px(x, y, light)
			c:px(x, y - 1, step % 3 == 0 and light or base)
		end
	end
end

local function palm(c, p)
	local green = p("leaf")
	local light = p("leaf_light")
	local dark = A.darken(green, 0.3)
	local wood = A.ramp(A.darken(p("box"), 0.35))
	local soil = A.hex("#4a2e22")
	c:on("color"):rect(11, 25, 10, 2, soil)
	-- the back fronds first
	frond(c, { { 15, 9 }, { 12, 5 }, { 9, 4 } }, dark, green, A.darken(green, 0.45))
	frond(c, { { 17, 9 }, { 20, 4 }, { 23, 3 } }, dark, green, A.darken(green, 0.45))
	-- a ringed trunk, a little bent
	for y = 10, 26 do
		local x = (y < 16) and 15 or (y < 22 and 14 or 15)
		c:on("color"):hline(x, y, 3, wood.base)
		c:on("light"):px(x, y, wood.light)
		c:on("shade"):px(x + 2, y, wood.shade)
		if y % 3 == 0 then c:on("shade"):hline(x, y, 3, wood.dark) end
	end
	c:on("color")
	frond(c, { { 15, 10 }, { 11, 9 }, { 7, 11 }, { 4, 15 }, { 3, 18 } }, green, light, dark)
	frond(c, { { 17, 10 }, { 21, 9 }, { 25, 11 }, { 28, 15 }, { 29, 19 } }, green, light, dark)
	frond(c, { { 16, 8 }, { 15, 3 }, { 17, 1 } }, green, light, dark)
	frond(c, { { 16, 10 }, { 20, 13 }, { 22, 17 } }, green, light, dark)
	frond(c, { { 15, 10 }, { 12, 13 }, { 10, 16 } }, green, light, dark)
	c:disc(16, 10, 2, wood.shade)
	c:on("light"):px(15, 9, wood.light):on("color")
end

A.sprite("tiles/plant", { w = 32, h = 40, frames = 2, groups = { "1", "2", "3", "4", "5" } }, function(s)
	s:origin(0, 8)
	s:foot(6, 20)
	for floor = 1, 5 do
		local p = A.floor(floor)
		for look = 1, 2 do
			local c = s:canvas { group = floor, frame = look }
			if look == 1 then bush(c, p) else palm(c, p) end
			pot(c, p, floor >= 4)
			c:outline(A.color("ink"))
		end
	end
end)

A.done()
