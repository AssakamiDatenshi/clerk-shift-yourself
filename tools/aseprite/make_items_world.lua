-- Loose items: the sheet of paper (tiles/paper) and the red axe of the finale (tiles/axe).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local I = dofile(here .. "lib/items.lua")(A)
local hex = A.hex

-- one sheet for every floor: it flies on the title, loading and ending screens
I.piece("tiles/paper", 32, 32, { origin = { 0, 0 } }, function(c)
	local f = A.floor(1)
	local paper, ink = f("paper"), f("paper_ink")
	local r = A.ramp(paper)
	c:on("color"):poly({ 8, 6, 19, 6, 24, 11, 24, 26, 8, 26 }, paper)
	c:on("shade"):vline(23, 11, 15, r.shade):hline(9, 25, 15, r.shade):hline(10, 24, 12, A.darken(paper, 0.08))
	c:on("light"):hline(8, 6, 11, A.lighten(paper, 0.7)):vline(8, 7, 18, A.lighten(paper, 0.7))
	-- the turned corner
	c:on("color"):poly({ 19, 6, 24, 11, 19, 11 }, r.shade)
	c:on("outline"):line(19, 6, 23, 10, I.ink):vline(18, 6, 5, A.darken(paper, 0.4)):hline(19, 11, 5, A.darken(paper, 0.4))
	-- a letterhead, lines of typing, a stamp and a signature
	c:on("shade"):rect(10, 8, 6, 2, hex("#8c2f3c"))
	for i, w in ipairs({ 11, 12, 9, 11 }) do
		local y = 11 + i * 2
		c:hline(10, y, w, ink)
		c:px(10 + (i * 3) % 7 + 2, y, paper)
	end
	c:hline(10, 22, 4, hex("#2b3a8a")):px(14, 21, hex("#2b3a8a")):px(15, 23, hex("#2b3a8a"))
	c:frame(18, 21, 4, 3, hex("#6a78d0"))
	c:outline(I.ink)
end)

-- 20x36, the layout of the drawing in ending.gd: blade to the left, haft down the middle
I.piece("tiles/axe", 20, 36, {}, function(c)
	local wood, red = hex("#8a5a30"), hex("#d00012")
	-- haft
	c:on("color"):rect(9, 3, 3, 32, wood)
	c:rect(8, 33, 5, 2, wood)
	c:on("shade"):vline(11, 3, 32, A.darken(wood, 0.4))
	c:on("light"):vline(9, 3, 32, A.lighten(wood, 0.3))
	c:on("shade"):px(10, 15, A.darken(wood, 0.25)):vline(10, 17, 4, A.darken(wood, 0.2)):px(10, 22, A.darken(wood, 0.25))
	-- the wrapped grip
	for y = 25, 31, 2 do
		c:on("color"):hline(9, y, 3, hex("#3c2416"))
		c:on("light"):px(9, y, hex("#7a5236"))
	end
	-- blade: widens towards the edge on the left
	c:on("color"):poly({ 1, 1, 3, 2, 6, 5, 9, 6, 9, 13, 6, 13, 3, 16, 1, 17, 0.5, 13, 0.5, 5 }, red)
	-- the eye and the butt
	c:rect(9, 5, 4, 9, hex("#a8000e")):rect(13, 6, 4, 7, red)
	c:on("shade"):poly({ 3, 12, 9, 11, 9, 13, 6, 13, 3, 16, 1, 17 }, hex("#8c000c"))
	c:hline(13, 11, 4, hex("#8c000c")):hline(13, 12, 4, hex("#6a0009"))
	c:vline(12, 5, 9, hex("#6a0009"))
	-- the ground edge
	c:on("light"):vline(1, 2, 14, hex("#ff9a9a")):vline(2, 3, 12, hex("#ff5a5a")):px(1, 4, hex("#ffffff"))
	c:px(1, 5, hex("#ffffff")):px(2, 4, hex("#ffd0d0"))
	c:hline(9, 6, 4, hex("#ff5a5a")):hline(13, 6, 4, hex("#ff5a5a"))
	c:line(4, 4, 8, 6, hex("#f03040"))
	I.screw(c, 10, 8, hex("#8a8a96"))
	c:outline(I.ink)
end)

A.done()
