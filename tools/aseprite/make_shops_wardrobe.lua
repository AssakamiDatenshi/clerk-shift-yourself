-- The watch shop and the atelier (shop_wardrobe.gd): the shop window, the fitting corner,
-- the magnifier on the wrist and the knob of the little dummies. The dummy, the hero and the
-- watches are sprites of their own.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local S = dofile(here .. "lib/screens.lua")(A)

local H = A.hex
local INK = A.color("ink")
local U = S.U
local MANNEQUIN = H("d8c4a0")

--- The window of the shop: drapes, a spotlight and the shelf; the accent is the neon colour.
local function showcase(c, accent)
	c:rect(0, 0, 208, 168, H("190f2c"))
	for x = 0, 207, 16 do
		c:vline(x + 3, 0, 144, H("221539")); c:vline(x + 4, 0, 144, H("221539"))
		c:vline(x + 9, 0, 144, H("120a22"))
	end
	for y = 18, 145 do
		local t = (y - 18) / 128
		for x = 0, 207 do
			local level = 0
			for i = 0, 3 do
				if math.abs(x + 0.5 - 104) <= 14 + (34 + i * 16 - 14) * t then level = level + 1 end
			end
			if level > 0 then U.over(c, x, y, 1, 1, S.a("ffedbf", 1 - 0.95 ^ level)) end
		end
	end
	-- the lamp, under the caption of the window
	c:rect(89, 17, 30, 8, INK); c:rect(90, 18, 28, 4, H("55466e")); c:hline(90, 18, 28, H("8a76a8"))
	c:rect(90, 22, 28, 2, H("fff2b0")); c:hline(96, 22, 16, H("ffffff"))
	-- the shelf
	c:rect(0, 144, 208, 24, H("5a2440"))
	for x = 6, 207, 12 do c:vline(x, 150, 18, H("4a1c34")); c:vline(x + 1, 150, 18, H("6c3050")) end
	c:rect(0, 144, 208, 2, A.darken(accent, 0.1)); c:hline(0, 144, 208, A.lighten(accent, 0.3))
	c:rect(0, 146, 208, 3, H("7a3458")); c:hline(0, 149, 208, H("32102a"))
end

A.sprite("shops/showcase_suit", { w = 208, h = 168 }, function(s)
	local c = s:canvas(1)
	showcase(c, H("b56bff"))
	-- the knob and the neck of the dummy
	c:rect(97, 27, 14, 8, INK); c:rect(98, 28, 12, 6, H("8a5a30")); c:hline(99, 28, 8, H("c08a50")); c:hline(98, 33, 12, H("5c3a1c"))
	local neck = A.darken(MANNEQUIN, 0.12)
	c:rect(91, 33, 26, 22, INK); c:rect(92, 34, 24, 20, neck); c:rect(94, 34, 4, 20, MANNEQUIN)
	c:rect(110, 34, 6, 20, A.darken(MANNEQUIN, 0.28)); c:hline(92, 34, 24, A.lighten(MANNEQUIN, 0.2))
	c:ellipse(104, 153, 66, 5, S.a("000000", 0.35))
end)

A.sprite("shops/showcase_watch", { w = 208, h = 168 }, function(s)
	local c = s:canvas(1)
	showcase(c, H("33e1ff"))
	-- the velvet cushion
	c:ellipse(104, 142, 92, 6, S.a("000000", 0.35))
	U.chamfer(c, 3, 63, 202, 74, INK, 7)
	U.chamfer(c, 4, 64, 200, 72, H("0c0716"), 6)
	U.chamfer(c, 6, 66, 196, 68, H("3a1c5a"), 5)
	S.grain(c, 12, 68, 184, 64, H("3a1c5a"), 0.12, 60)
	c:hline(11, 66, 186, H("6a3c96")); c:hline(11, 67, 186, H("52287a")); c:vline(6, 71, 58, H("52287a"))
	c:hline(11, 133, 186, H("1c0c30")); c:vline(201, 71, 58, H("220f3a"))
	c:frame(10, 70, 188, 60, H("2a1244"))
	for x = 14, 192, 6 do c:px(x, 72, H("e0b050")); c:px(x, 127, H("e0b050")) end
end)

-- Glints on the glass of the window.
A.sprite("shops/showcase_glass", { w = 208, h = 168 }, function(s)
	local c = s:canvas(1)
	for i = 0, 2 do
		local wide = i == 1 and 3 or 2
		for d = 0, wide - 1 do
			c:line(12 + i * 9 + d, 64 - i * 6, 34 + i * 9 + d, 24 - i * 6, S.a("ffffff", 0.09))
		end
	end
	for d = 0, 1 do c:line(168 + d, 132, 196 + d, 82, S.a("ffffff", 0.06)) end
	c:hline(2, 1, 204, S.a("ffffff", 0.14)); c:vline(1, 2, 164, S.a("ffffff", 0.08))
end)

-- The fitting corner: a wall of mirrors and the floor.
A.sprite("shops/fitting", { w = 168, h = 168 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, 168, 142, H("2a2244"))
	for i = 0, 6 do
		local x = 6 + i * 24
		U.gradient(c, x, 20, 12, 122, { H("463a70"), H("352c56"), H("2e2650") })
		c:vline(x - 1, 20, 122, H("1c1632")); c:vline(x + 12, 20, 122, H("5a4a86"))
		c:line(x + 2, 52 + i % 3 * 9, x + 9, 38 + i % 3 * 9, H("6a5c9a"))
		c:line(x + 2, 58 + i % 3 * 9, x + 6, 50 + i % 3 * 9, H("5a4c88"))
	end
	c:rect(0, 17, 168, 3, H("c89a48")); c:hline(0, 17, 168, H("f2d488")); c:hline(0, 20, 168, H("1c1632"))
	S.wood(c, 0, 142, 168, 26, H("6a4a52"), 9)
	c:hline(0, 142, 168, H("c89a48")); c:hline(0, 143, 168, H("3c2830"))
	c:ellipse(66, 158, 54, 7, H("52304a")); c:ellipse(66, 158, 44, 5, H("7a3c5c")); c:ellipse(66, 158, 30, 3, H("8a4a6c"))
end)

-- The magnifier on the wrist with its pointer; origin: the top-left of the 64x64 glass.
A.sprite("shops/lens", { w = 80, h = 72 }, function(s)
	s:origin(12, 4)
	local c = s:canvas(1)
	local accent = H("33e1ff")
	c:line(2, 56, 12, 44, accent)
	U.chamfer(c, 9, 1, 70, 70, INK, 8)
	U.chamfer(c, 10, 2, 68, 68, accent, 7)
	c:hline(17, 2, 54, A.lighten(accent, 0.5)); c:vline(10, 9, 54, A.lighten(accent, 0.3))
	c:hline(17, 69, 54, A.darken(accent, 0.35)); c:vline(77, 9, 54, A.darken(accent, 0.25))
	c:rect(11, 3, 66, 66, INK)
	c:rect(12, 4, 64, 64, H("4a3e6c"))
end)

-- The head of the small dummies in the row of suits.
A.sprite("shops/dummy_knob", { w = 10, h = 8 }, function(s)
	s:origin(1, 1)
	local c = s:canvas(1)
	local tone = A.darken(MANNEQUIN, 0.15)
	S.obj(c, 1, 1, 8, 6, function(o)
		o:rect(1, 0, 6, 6, tone); o:rect(0, 1, 8, 4, tone); o:vline(2, 1, 3, A.lighten(tone, 0.3))
		o:vline(6, 1, 5, A.darken(tone, 0.2))
	end)
end)

A.done()
