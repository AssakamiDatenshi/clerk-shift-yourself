-- The four badges of the difficulty screen (scripts/difficulty_select.gd), 64x64: a mug on
-- a pile of paper (intern), a briefcase (employee), a ladder up to a star (careerist) and a
-- shark fin that cuts the water (shark).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")

local ink = A.color("ink")
local paper = A.color("paper")
local line = A.color("paper_ink")
local gold = A.color("gold")
local glint = A.color("gold_light")
local white = A.color("white")

local function badge(name, draw)
	A.sprite("screens/difficulty_" .. name, { w = 64, h = 64 }, function(s)
		local c = s:canvas(1)
		draw(c)
		c:on("color"):outline(ink, { diagonal = true })
	end)
end

badge("intern", function(c)
	local green = A.color("green")
	c:on("color")
	-- three sheets, a little askew
	c:poly({ 8, 48, 54, 45, 56, 57, 10, 60 }, A.darken(paper, 0.18))
	c:poly({ 10, 43, 55, 44, 54, 54, 9, 53 }, A.darken(paper, 0.08))
	c:poly({ 9, 39, 53, 37, 55, 48, 11, 50 }, paper)
	for i = 0, 2 do c:line(14, 41 + i * 3, 30, 40 + i * 3, line) end
	-- the mug stands on them
	c:rect(24, 22, 20, 22, green)
	c:rect(25, 44, 18, 1, A.darken(green, 0.3))
	c:rect(24, 22, 4, 22, A.lighten(green, 0.25))
	c:rect(39, 22, 5, 22, A.darken(green, 0.22))
	c:rect(26, 21, 16, 3, A.color("hair_brown"))
	c:rect(26, 21, 16, 1, A.darken(A.color("hair_brown"), 0.35))
	c:frame(43, 27, 8, 12, green)
	c:frame(44, 28, 6, 10, green)
	c:rect(29, 30, 8, 6, paper)
	c:rect(31, 32, 4, 2, A.color("red"))
	-- steam
	c:on("light")
	for _, p in ipairs({ { 29, 16 }, { 28, 13 }, { 29, 10 }, { 30, 8 }, { 37, 17 }, { 39, 14 }, { 38, 11 },
			{ 36, 9 }, { 36, 6 } }) do
		c:rect(p[1], p[2], 2, 2, A.alpha(white, 190))
	end
	c:on("color")
end)

badge("employee", function(c)
	local leather = A.rgb(122, 70, 42)
	c:on("color")
	-- the handle
	c:rect(23, 12, 18, 4, A.darken(leather, 0.25))
	c:rect(23, 16, 4, 7, A.darken(leather, 0.25))
	c:rect(37, 16, 4, 7, A.darken(leather, 0.25))
	c:rect(25, 13, 14, 1, A.lighten(leather, 0.2))
	-- the case
	c:rect(8, 22, 48, 32, leather)
	c:rect(8, 22, 48, 3, A.lighten(leather, 0.28))
	c:rect(8, 49, 48, 5, A.darken(leather, 0.3))
	c:rect(52, 25, 4, 24, A.darken(leather, 0.18))
	c:rect(8, 25, 3, 24, A.lighten(leather, 0.12))
	c:rect(8, 34, 48, 2, A.darken(leather, 0.4))
	for _, x in ipairs({ 17, 41 }) do
		c:rect(x, 30, 7, 10, gold)
		c:rect(x, 30, 7, 2, glint)
		c:rect(x + 2, 34, 3, 3, ink)
	end
	-- corners of brass
	for _, p in ipairs({ { 8, 22 }, { 52, 22 }, { 8, 50 }, { 52, 50 } }) do c:rect(p[1], p[2], 4, 4, gold) end
	-- a corner of a document that did not fit
	c:poly({ 44, 22, 52, 15, 56, 22 }, paper)
end)

badge("careerist", function(c)
	local wood = A.rgb(190, 130, 64)
	local blue = A.color("blue")
	c:on("color")
	-- the ladder leans to the upper right
	for _, rail in ipairs({ 8, 24 }) do
		c:poly({ rail, 60, rail + 5, 60, rail + 27, 18, rail + 22, 18 }, wood)
		c:line(rail + 1, 59, rail + 22, 19, A.lighten(wood, 0.28))
	end
	for i = 0, 4 do
		local y = 54 - i * 8
		local x = 14 + i * 4
		c:rect(x, y, 15, 3, A.darken(wood, 0.12))
		c:rect(x, y, 15, 1, A.lighten(wood, 0.2))
	end
	-- the star at the top
	c:poly({ 45, 2, 49, 11, 59, 12, 51, 18, 54, 28, 45, 22, 36, 28, 39, 18, 31, 12, 41, 11 }, gold)
	c:poly({ 45, 6, 47, 13, 41, 13 }, glint)
	-- the tie of the one who climbs
	c:poly({ 52, 38, 58, 38, 57, 42, 60, 54, 55, 60, 50, 54, 53, 42 }, blue)
	c:rect(52, 38, 6, 3, A.lighten(blue, 0.25))
	c:line(53, 46, 58, 51, A.lighten(blue, 0.35))
end)

badge("shark", function(c)
	local fin = A.rgb(108, 120, 150)
	local sea = A.rgb(26, 62, 118)
	local foam = A.color("neon_cyan")
	local red = A.color("red")
	c:on("color")
	-- a red evening sun behind it
	c:disc(44, 22, 15, A.darken(red, 0.12))
	for i = 0, 3 do c:rect(29, 22 + i * 4, 31, 1, A.darken(red, 0.45)) end
	-- the fin
	c:poly({ 10, 46, 16, 30, 24, 18, 34, 9, 42, 6, 37, 16, 36, 28, 39, 38, 46, 46 }, fin)
	c:poly({ 14, 44, 20, 28, 30, 15, 38, 9, 30, 20, 24, 32, 21, 44 }, A.lighten(fin, 0.25))
	c:poly({ 36, 28, 39, 38, 46, 46, 34, 46 }, A.darken(fin, 0.3))
	-- the water
	c:rect(3, 45, 58, 15, sea)
	c:rect(3, 54, 58, 6, A.darken(sea, 0.3))
	for _, w in ipairs({ { 4, 45, 9 }, { 16, 44, 12 }, { 38, 44, 13 }, { 54, 46, 6 }, { 8, 50, 8 },
			{ 26, 52, 14 }, { 46, 50, 9 }, { 14, 56, 7 }, { 40, 57, 8 } }) do
		c:rect(w[1], w[2], w[3], 2, foam)
		c:rect(w[1] + 2, w[2], 3, 1, white)
	end
end)

A.done()
