-- The pictures in the windows of the night street (shop_art.gd). Walls are drawn from the
-- top of the picture area (the game cuts them to its height, 176..292), counters and floors
-- stand on its bottom; people and cars are sprites of their own, signs are text.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local S = dofile(here .. "lib/screens.lua")(A)

local H = A.hex
local INK = A.color("ink")
local U = S.U
local floor, sqrt, cos, sin, pi, min, max = math.floor, math.sqrt, math.cos, math.sin, math.pi, math.min, math.max
local W, TALL = 212, 292

local function wall(c, w, base)
	c:rect(0, 0, w, TALL, base)
	S.grain(c, 0, 0, w, TALL, base, 0.09, 18)
end

--- A wooden shelf with two brackets.
local function shelf(c, x, y, w, base)
	c:rect(x - 1, y - 1, w + 2, 5, INK)
	c:rect(x, y, w, 3, base); c:hline(x, y, w, A.lighten(base, 0.28)); c:hline(x, y + 2, w, A.darken(base, 0.25))
	for _, bx in ipairs({ x + 8, x + w - 12 }) do
		c:poly({ bx, y + 4, bx + 4, y + 4, bx, y + 9 }, A.darken(base, 0.4))
	end
end

-- ---------------------------------------------------------------- the bar

A.sprite("shops/bar_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, H("2a0f2e"))
	for x = 4, W, 16 do c:vline(x, 0, TALL, H("35143a")); c:vline(x + 1, 0, TALL, H("220b26")) end
	S.glow(c, 106, 15, 58, 17, "ff3ea5", 0.22, 4)
	c:on("color")
	local colors = { "4fd0a0", "ffb347", "e8486a", "7aa8ff" }
	for _, y in ipairs({ 52, 78 }) do
		for i = 0, 12 do
			local color = H(colors[(i * 3 + y) % 4 + 1])
			local tall = 12 + (i * 7 + y) % 7
			local x = 12 + i * 14
			S.obj(c, x, y - tall - 4, 7, tall + 4, function(o)
				local glass = A.darken(color, 0.25)
				o:rect(2, 1, 3, 4, glass); o:rect(2, 0, 3, 1, H(i % 3 == 0 and "e0b050" or "c8c4d4"))
				o:rect(0, 5, 7, tall - 1, glass); o:rect(1, 4, 5, 1, glass)
				o:vline(1, 6, tall - 4, A.lighten(color, 0.5)); o:vline(3, 1, 3, A.lighten(color, 0.3))
				o:vline(6, 5, tall - 1, A.darken(color, 0.5)); o:vline(5, 5, tall - 1, A.darken(color, 0.38))
				if i % 4 ~= 2 then
					local ly = 4 + tall // 2
					o:rect(0, ly, 7, 4, H("efe4c8")); o:hline(1, ly + 1, 4, A.darken(color, 0.3))
					o:hline(5, ly, 2, H("c0b498")); o:hline(2, ly + 2, 2, H("8a7a68"))
				end
			end)
		end
		shelf(c, 6, y, W - 12, H("7a4a2e"))
	end
	-- glasses hanging from a brass rail and a dartboard lower on the wall
	c:rect(22, 86, 72, 1, H("e0b050")); c:rect(118, 86, 72, 1, H("e0b050"))
	for _, from in ipairs({ 26, 122 }) do
		for i = 0, 4 do
			local x = from + i * 14
			c:vline(x + 4, 87, 3, S.a("bfe8ff", 0.7))
			c:poly({ x + 2, 90, x + 7, 90, x + 9, 96, x, 96 }, S.a("bfe8ff", 0.35))
			c:hline(x, 96, 9, S.a("e8f8ff", 0.7)); c:px(x + 2, 93, H("ffffff"))
		end
	end
	for _, x in ipairs({ 8, 204 }) do S.glow(c, x, 112, 22, 30, "ffb070", 0.2, 3) end
	c:on("color")
	for y = 140, TALL - 1, 24 do c:hline(0, y, W, H("3a163e")); c:hline(0, y + 1, W, H("1c0820")) end
end)

-- Counter with two mugs of beer, the top-left corner at (0, h - 54).
A.sprite("shops/bar_counter", { w = W, h = 54 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 17, W, 1, INK)
	S.wood(c, 0, 22, W, 32, H("5a2c1c"), 40)
	c:rect(0, 18, W, 4, H("b46a3a")); c:hline(0, 18, W, H("e0985c")); c:hline(0, 21, W, H("7a4024"))
	c:hline(0, 22, W, H("2c120a"))
	for x = 8, W - 1, 30 do
		c:rect(x, 28, 2, 22, H("40190f")); c:vline(x + 2, 28, 22, H("7a4024"))
		c:frame(x + 7, 29, 18, 20, H("48200f")); c:hline(x + 8, 48, 17, H("7a4024"))
	end
	c:rect(0, 50, W, 4, H("3a180c")); c:hline(0, 50, W, H("e0b050"))
	for _, x in ipairs({ 88, 114 }) do
		S.obj(c, x - 1, 1, 14, 17, function(o)
			o:rect(1, 3, 10, 14, H("f2b134")); o:vline(3, 6, 10, H("ffd878")); o:vline(8, 5, 11, H("c8861c"))
			o:vline(9, 4, 13, H("c8861c")); o:hline(1, 16, 10, H("a86a10"))
			o:px(6, 12, H("fff0b0")); o:px(5, 9, H("fff0b0")); o:px(7, 7, H("fff0b0"))
			o:rect(0, 0, 12, 4, H("fff8e0")); o:rect(2, 4, 3, 2, H("fff8e0")); o:hline(0, 3, 12, H("e0d4b0"))
			o:rect(11, 7, 3, 2, H("d8d8e8")); o:rect(12, 9, 2, 4, H("d8d8e8")); o:rect(11, 12, 3, 2, H("b0b0c4"))
		end)
	end
	for _, x in ipairs({ 82, 128 }) do c:hline(x, 20, 4, H("8a4a28")) end
end)

-- ---------------------------------------------------------------- the pharmacy

A.sprite("shops/pharmacy_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, H("123028"))
	for y = 8, TALL - 1, 14 do c:hline(0, y, W, H("17392f")) end
	for x = 6, W - 1, 18 do c:vline(x, 0, TALL, H("17392f")) end
	S.glow(c, 106, 19, 34, 26, "4dff7a", 0.2, 4)
	c:on("color")
	local colors = { "d8e8e0", "7ab8ff", "ffb4a0", "ffe08a" }
	for _, y in ipairs({ 40, 66 }) do
		for i = 0, 9 do
			local box = H(colors[(i * 3 + y) % 4 + 1])
			local tall = 9 + (i * 5 + y) % 8
			local x = 10 + i * 18
			S.obj(c, x, y - tall, 12, tall, function(o)
				if (i + y) % 5 == 0 then   -- a jar between the boxes
					o:rect(3, 0, 6, 3, H("c8c4d4")); o:rect(1, 3, 10, tall - 3, A.darken(box, 0.2))
					o:vline(2, 4, tall - 5, A.lighten(box, 0.4)); o:rect(3, 5, 7, 3, H("f6f3e6"))
				else
					o:rect(0, 0, 12, tall, A.darken(box, 0.35)); o:hline(0, 0, 12, A.darken(box, 0.12))
					o:vline(0, 1, tall - 1, A.darken(box, 0.18)); o:rect(10, 1, 2, tall - 1, A.darken(box, 0.5))
					o:rect(3, 3, 6, 2, box)
					if tall > 11 then o:hline(3, 7, 6, A.darken(box, 0.12)); o:hline(3, 9, 4, A.darken(box, 0.12)) end
				end
			end)
		end
		shelf(c, 6, y, W - 12, H("4a7a68"))
	end
	for y = 96, TALL - 1, 28 do c:hline(0, y, W, H("0e261f")) end
end)

-- The green cross: frame 0 the sign, frame 1 its white glow (the game pulses it). Top-left
-- corner at (w / 2 - 12, 4).
A.sprite("shops/pharmacy_cross", { w = 24, h = 30, frames = 2 }, function(s)
	local c = s:canvas(1)
	c:rect(6, 1, 12, 28, H("0c1c18")); c:rect(1, 11, 22, 8, H("0c1c18"))
	c:rect(9, 5, 6, 20, H("4dff7a")); c:rect(2, 12, 20, 6, H("4dff7a"))
	c:vline(9, 5, 20, H("b8ffcc")); c:hline(2, 12, 20, H("b8ffcc")); c:vline(14, 18, 7, H("28c854"))
	c:hline(2, 17, 7, H("28c854")); c:hline(15, 17, 7, H("28c854")); c:rect(10, 13, 4, 4, H("84ffa4"))
	local g = s:canvas(2)
	g:rect(9, 5, 6, 20, H("ffffff")); g:rect(2, 12, 20, 6, H("ffffff"))
end)

A.sprite("shops/pharmacy_counter", { w = W, h = 46 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, W, 46, H("2c5648"))
	c:rect(0, 0, W, 4, H("8fd8b8")); c:hline(0, 0, W, H("d0fff0")); c:hline(0, 3, W, H("5aa888")); c:hline(0, 4, W, H("14302a"))
	for x = 4, W - 30, 52 do
		c:frame(x, 10, 48, 30, H("1c3e34")); c:hline(x + 1, 11, 46, H("4a7a68")); c:vline(x + 1, 12, 27, H("3c6a58"))
		c:rect(x + 17, 17, 14, 3, H("c8e8d8")); c:hline(x + 17, 20, 14, H("14302a"))
	end
	c:rect(0, 43, W, 3, H("183a30"))
end)

-- The three medicines: a sleeping moon, a bolt and a sun.
A.sprite("shops/pharmacy_med", { w = 36, h = 52, frames = 3 }, function(s)
	for i, hex in ipairs({ "7ab8ff", "ff7a5a", "ffd23f" }) do
		local c = s:canvas(i)
		local color = H(hex)
		c:rect(8, 0, 20, 11, H("07110e"))
		c:rect(9, 1, 18, 9, H("e8e8f0")); c:hline(9, 1, 18, H("ffffff")); c:rect(23, 2, 4, 8, H("b4b4c8"))
		for x = 11, 23, 3 do c:vline(x, 3, 6, H("c4c4d8")) end
		U.chamfer(c, 4, 9, 28, 43, H("07110e"), 3)
		U.chamfer(c, 6, 11, 24, 39, A.darken(color, 0.15), 2)
		c:rect(6, 13, 3, 34, A.darken(color, 0.02)); c:rect(25, 12, 4, 37, A.darken(color, 0.34))
		c:hline(8, 47, 20, A.darken(color, 0.4))
		c:rect(6, 22, 24, 17, H("f6f3e6")); c:rect(25, 22, 5, 17, H("d4d0c0")); c:hline(6, 38, 24, H("b8b4a4"))
		c:vline(9, 13, 34, S.a("ffffff", 0.35)); c:vline(10, 13, 34, S.a("ffffff", 0.35)); c:vline(11, 14, 30, S.a("ffffff", 0.2))
		c:hline(13, 42, 9, A.darken(color, 0.42)); c:hline(14, 45, 7, A.darken(color, 0.42))
		if i == 1 then
			c:disc(17, 30, 6, H("2a4a8a")); c:disc(20, 28, 5, H("f6f3e6"))
			c:hline(22, 24, 3, H("2a4a8a")); c:px(23, 25, H("2a4a8a")); c:hline(22, 26, 3, H("2a4a8a"))
		elseif i == 2 then
			c:poly({ 21, 22, 12, 32, 17, 32, 14, 39, 25, 28, 19, 28 }, H("c8301c"))
			c:line(20, 23, 14, 30, H("ff7058"))
		else
			c:disc(17, 30, 4, H("d89000")); c:disc(16, 29, 2, H("ffc020"))
			for ray = 0, 7 do
				local a = ray * pi / 4
				c:line(17.5 + cos(a) * 6 - 0.5, 30.5 + sin(a) * 6 - 0.5, 17.5 + cos(a) * 8 - 0.5, 30.5 + sin(a) * 8 - 0.5, H("d89000"))
			end
		end
	end
end)

-- The light round the chosen medicine (tinted).
A.sprite("shops/pharmacy_halo", { w = 60, h = 60 }, function(s)
	s:origin(30, 30)
	s:tint()
	local c = s:canvas(1)
	for y = 0, 59 do
		for x = 0, 59 do
			local d = sqrt((x + 0.5 - 30) ^ 2 + (y + 0.5 - 30) ^ 2)
			if d <= 30 then c:px(x, y, S.a("ffffff", d < 20 and 1 or d < 26 and 0.82 or 0.55)) end
		end
	end
end)

-- The tick over a medicine already bought; its origin is the left end of the tick.
A.sprite("shops/pharmacy_taken", { w = 26, h = 24 }, function(s)
	s:origin(5, 12)
	local c = s:canvas(1)
	local function stroke(r, color)
		for _, part in ipairs({ { 0, 0, 5, 6 }, { 5, 6, 15, -7 } }) do
			for step = 0, 40 do
				local t = step / 40
				local x, y = part[1] + (part[3] - part[1]) * t, part[2] + (part[4] - part[2]) * t
				c:disc(floor(5 + x + 0.5), floor(12 + y + 0.5), r, color)
			end
		end
	end
	stroke(3, H("07110e"))
	stroke(1, H("7dff9a"))
	c:line(6, 11, 10, 16, H("d4ffe0")); c:line(11, 15, 19, 5, H("d4ffe0"))
end)

-- ---------------------------------------------------------------- the diner

A.sprite("shops/diner_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, H("3a1c18"))
	for x = 0, W - 1, 18 do c:vline(x, 34, TALL - 34, H("4c261e")); c:vline(x + 1, 34, TALL - 34, H("2e1410")) end
	-- the striped awning round the sign
	c:rect(0, 0, W, 30, H("2a100e"))
	S.glow(c, 106, 15, 54, 15, "ff9f45", 0.24, 4)
	c:on("color")
	for i = 0, W // 12 do
		local tone = H(i % 2 == 0 and "d8382f" or "f4e8d8")
		c:rect(i * 12, 29, 12, 4, tone); c:rect(i * 12 + 2, 33, 8, 2, A.darken(tone, 0.2))
		c:hline(i * 12 + 4, 35, 4, A.darken(tone, 0.35))
	end
	c:hline(0, 28, W, H("e0b050"))
	-- the menu board
	c:rect(135, 37, 68, 54, INK)
	c:rect(136, 38, 66, 52, H("8a5a30")); c:hline(136, 38, 66, H("c08a50"))
	c:rect(138, 40, 62, 48, H("14201c"))
	S.grain(c, 138, 40, 62, 48, H("14201c"), 0.16, 60)
	for i = 0, 3 do
		local y = 47 + i * 10
		local length = 30 + (i * 11) % 16
		for x = 0, length - 1 do
			if (x + i * 3) % 7 ~= 5 then
				c:px(144 + x, y, H("d8e8d0")); if S.hash(x, i) % 3 ~= 0 then c:px(144 + x, y + 1, H("98aa94")) end
			end
		end
		c:rect(188, y, 6, 2, H("ffd23f"))
	end
	c:rect(150, 91, 38, 2, H("c08a50")); c:rect(154, 89, 5, 2, H("f4f0e8"))
	-- a lamp over the counter
	c:vline(22, 35, 17, INK)
	S.glow(c, 22, 66, 28, 22, "ffd890", 0.25, 4)
	S.obj(c, 12, 52, 21, 10, function(o)
		o:poly({ 6, 0, 15, 0, 21, 8, 0, 8 }, H("c8782c")); o:line(6, 1, 2, 7, H("ffb060")); o:rect(7, 8, 7, 2, H("fff2b0"))
	end)
end)

-- The counter with a hot plate and a bottle of ketchup, the top-left corner at (0, h - 60).
A.sprite("shops/diner_counter", { w = W, h = 60 }, function(s)
	local c = s:canvas(1)
	c:hline(0, 19, W, INK)
	c:rect(0, 20, W, 40, H("8a3a2a"))
	for x = 0, W - 1, 24 do
		c:rect(x, 30, 12, 26, S.a("e8dcc8", 1))
		U.over(c, x, 30, 12, 26, S.a("8a3a2a", 0.82))
		c:vline(x, 30, 26, H("b8685a")); c:vline(x + 12, 30, 26, H("66261a"))
	end
	c:rect(0, 20, W, 4, H("e0885a")); c:hline(0, 20, W, H("ffc098")); c:hline(0, 23, W, H("a85438")); c:hline(0, 24, W, H("5a2014"))
	c:rect(0, 26, W, 2, H("d8d8e4")); c:hline(0, 28, W, H("7a7a90"))
	c:rect(0, 56, W, 4, H("4a1c12"))
	-- the plate
	S.obj(c, 98, 14, 56, 6, function(o)
		o:rect(2, 0, 52, 2, H("f4f0e8")); o:rect(0, 1, 56, 3, H("f4f0e8")); o:rect(6, 4, 44, 2, H("c8c0b4"))
		o:hline(4, 1, 48, H("ffffff")); o:hline(2, 3, 52, H("d8d2c6"))
	end)
	S.obj(c, 106, 7, 24, 8, function(o)
		o:ellipse(12, 4, 12, 4, H("c87832")); o:hline(5, 1, 12, H("f0a854")); o:hline(4, 2, 5, H("f0a854"))
		o:hline(4, 6, 17, H("8a4a18")); for x = 7, 19, 4 do o:line(x, 3, x - 2, 5, H("7a3c10")) end
	end)
	S.obj(c, 130, 9, 14, 6, function(o)
		o:disc(3, 3, 3, H("5aae4a")); o:disc(9, 2, 2, H("78cc5c")); o:disc(11, 4, 2, H("3c8a34"))
		o:px(2, 1, H("b0f090")); o:px(8, 1, H("b0f090")); o:rect(5, 4, 3, 2, H("e8484a"))
	end)
	S.obj(c, 158, 2, 10, 18, function(o)
		o:rect(3, 0, 4, 4, H("f4f0e8")); o:rect(1, 4, 8, 2, H("d8382f")); o:rect(0, 6, 10, 12, H("d8382f"))
		o:vline(2, 7, 10, H("ff7a68")); o:vline(8, 6, 12, H("9c1c18")); o:rect(0, 9, 10, 5, H("f4e8d8"))
		o:rect(3, 10, 4, 3, H("d8382f"))
	end)
	-- a fork
	c:vline(90, 12, 8, H("d8d8e4")); c:hline(88, 11, 5, H("d8d8e4"))
	for x = 88, 92, 2 do c:vline(x, 7, 4, H("d8d8e4")) end
end)

A.sprite("shops/steam", { w = 4, h = 7 }, function(s)
	s:origin(1, 1)
	local c = s:canvas(1)
	c:rect(1, 1, 2, 5, H("ffffff")); c:px(2, 0, S.a("ffffff", 0.5)); c:px(0, 4, S.a("ffffff", 0.5))
	c:px(3, 2, S.a("ffffff", 0.5)); c:px(1, 6, S.a("ffffff", 0.5))
end)

-- ---------------------------------------------------------------- business cards

local FELT = H("1d3a34")

A.sprite("shops/card_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, FELT)
	for y = 6, TALL - 1, 12 do c:hline(0, y, W, H("25463e")) end
	S.glow(c, 106, 84, 130, 96, "fff0c0", 0.09, 4)
	c:on("color")
	-- a pen and a little stack of blanks at the top
	S.obj(c, 22, 10, 80, 7, function(o)
		o:rect(8, 1, 62, 5, H("202848")); o:hline(8, 1, 62, H("5a68a0")); o:rect(54, 1, 3, 5, H("e0b050"))
		o:poly({ 8, 1, 8, 6, 0, 4, 0, 3 }, H("e0b050")); o:hline(2, 3, 5, H("fff0a8"))
		o:rect(70, 2, 8, 3, H("e0b050")); o:rect(58, 0, 18, 1, H("c89a48"))
	end)
	S.obj(c, 152, 7, 40, 15, function(o)
		for i = 2, 0, -1 do
			o:rect(i * 3, i * 2, 32, 11, H(i == 0 and "f4ecd4" or i == 1 and "d8cfb4" or "bcb298"))
			o:hline(i * 3, i * 2 + 10, 32, H("8a8268"))
		end
		o:hline(4, 3, 18, H("5a5468")); o:hline(4, 6, 12, H("9a94a8"))
	end)
end)

-- The card itself, 188x108 with its shadow: 0 thin office paper, 1 cream stock, 2 bright board.
A.sprite("shops/card_paper", { w = 194, h = 115, frames = 3 }, function(s)
	s:origin(0, 0)
	for i, hex in ipairs({ "dfe0e4", "f4e6c2", "fffaf0" }) do
		local c = s:canvas(i)
		local stock = H(hex)
		c:rect(5, 6, 188, 108, S.a("000000", 0.4))
		c:rect(0, 0, 188, 108, stock)
		if i == 1 then
			S.grain(c, 0, 0, 188, 108, stock, 0.04, 30)
			c:hline(0, 107, 188, H("c0c1ca")); c:vline(187, 0, 108, H("cdced6"))
			for k = 0, 8 do   -- the bent corner
				c:hline(179 + k, k, 9 - k, FELT)
				if k > 0 then c:hline(179, k, k, H("b9bac4")); c:px(179 + k - 1, k, H("90919e")) end
			end
			c:hline(179, 9, 10, S.a("000000", 0.22))
		elseif i == 2 then
			for k = 0, 59 do c:px((k * 47) % 184 + 2, (k * 29) % 104 + 2, A.darken(stock, 0.1)) end
			S.grain(c, 0, 0, 188, 108, stock, 0.03, 20)
			c:hline(0, 0, 188, H("fff8e2")); c:vline(0, 1, 106, H("fcf0d4"))
			c:hline(0, 107, 188, H("cdba90")); c:vline(187, 1, 107, H("dccaa0"))
		else
			c:hline(0, 0, 188, H("ffffff")); c:vline(0, 1, 105, H("ffffff"))
			c:rect(0, 106, 188, 2, H("d8cfb4")); c:vline(187, 1, 105, H("e8e0c8"))
		end
	end
end)

-- Embossing over the card: 0 a silver line, 1 a double gold frame.
A.sprite("shops/card_emboss", { w = 188, h = 108, frames = 2 }, function(s)
	s:origin(0, 0)
	local c = s:canvas(1)
	c:frame(6, 6, 176, 96, H("a0a4b8")); c:frame(7, 7, 176, 96, S.a("ffffff", 0.75))
	local g = s:canvas(2)
	local gold = H("c89018")
	g:frame(5, 5, 178, 98, gold); g:frame(8, 8, 172, 92, gold)
	g:hline(6, 6, 176, S.a("fff0a0", 0.8)); g:hline(9, 9, 170, S.a("fff0a0", 0.6))
	for _, p in ipairs({ { 5, 5 }, { 178, 5 }, { 5, 98 }, { 178, 98 } }) do
		g:rect(p[1], p[2], 5, 5, gold); g:rect(p[1] + 1, p[2] + 1, 3, 3, H("f4d060")); g:px(p[1] + 1, p[2] + 1, H("fff8d0"))
	end
end)

-- The rule under the name (tinted): 0 a plain line, 1 with two ornaments.
A.sprite("shops/card_rule", { w = 72, h = 3, frames = 2 }, function(s)
	s:origin(6, 1)
	s:tint()
	for f = 1, 2 do
		local c = s:canvas(f)
		c:hline(6, 1, 60, H("ffffff"))
		if f == 2 then c:rect(0, 0, 3, 3, H("ffffff")); c:rect(69, 0, 3, 3, H("ffffff")); c:px(4, 1, H("ffffff")); c:px(67, 1, H("ffffff")) end
	end
end)

-- A glint on gold and glass.
A.sprite("shops/spark", { w = 7, h = 7 }, function(s)
	s:origin(3, 3)
	local c = s:canvas(1)
	c:hline(1, 3, 5, H("ffffff")); c:vline(3, 1, 5, H("ffffff"))
	for _, p in ipairs({ { 0, 3 }, { 6, 3 }, { 3, 0 }, { 3, 6 } }) do c:px(p[1], p[2], S.a("ffffff", 0.55)) end
	for _, p in ipairs({ { 2, 2 }, { 4, 2 }, { 2, 4 }, { 4, 4 } }) do c:px(p[1], p[2], S.a("fff4c0", 0.6)) end
end)

-- ---------------------------------------------------------------- the barber

A.sprite("shops/mirror_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, H("123a3c"))
	for x = 0, W - 1, 16 do c:vline(x, 0, TALL, H("1b4c4c")); c:vline(x + 1, 0, TALL, H("0e3032")) end
	for y = 15, TALL - 1, 16 do c:hline(0, y, W, H("1b4c4c")) end
end)

-- The mirror in its gilt frame, a nine-patch.
A.sprite("shops/mirror_frame", { w = 48, h = 48 }, function(s)
	s:patch(14, 14, 14, 14)
	local c = s:canvas(1)
	U.chamfer(c, 0, 0, 48, 48, INK, 11)
	U.chamfer(c, 1, 1, 46, 46, H("d6a448"), 10)
	c:hline(11, 1, 26, H("fff0a8")); c:vline(1, 11, 26, H("f2d070")); c:hline(11, 46, 26, H("8a6420")); c:vline(46, 11, 26, H("a87c2c"))
	U.chamfer(c, 3, 3, 42, 42, H("8a6420"), 9)
	U.chamfer(c, 4, 4, 40, 40, H("9fd4e0"), 8)
	c:hline(12, 4, 24, H("6aa4b8")); c:vline(4, 12, 24, H("7cb4c6")); c:hline(12, 43, 24, H("d4f4fa")); c:vline(43, 12, 24, H("bce8f0"))
end)

A.sprite("shops/mirror_glare", { w = 56, h = 64 }, function(s)
	local c = s:canvas(1)
	for i = 0, 2 do
		for d = 0, 2 do
			c:line(8 + i * 8 + d, 60 - i * 4, 36 + i * 8 + d, 12 - i * 4, S.a("ffffff", d == 1 and 0.45 or 0.25))
		end
	end
end)

A.sprite("shops/mirror_lamp", { w = 11, h = 11 }, function(s)
	s:origin(5, 5)
	local c = s:canvas(1)
	c:disc(5, 5, 5, S.a("fff2b0", 0.2)); c:disc(5, 5, 3, S.a("fff2b0", 0.55))
	c:disc(5, 5, 2, H("fff6cc")); c:px(4, 4, H("ffffff")); c:px(6, 7, H("e8cc70"))
end)

-- The dressing table with bottles, a comb and scissors, the top-left corner at (0, h - 40).
A.sprite("shops/mirror_shelf", { w = W, h = 40 }, function(s)
	local c = s:canvas(1)
	c:hline(0, 23, W, INK)
	c:rect(0, 24, W, 16, H("7a3a52")); c:rect(0, 24, W, 3, H("b0607c")); c:hline(0, 24, W, H("e898b0")); c:hline(0, 27, W, H("4a1c30"))
	for x = 8, W - 20, 50 do c:frame(x, 29, 40, 9, H("5a2438")); c:rect(x + 16, 32, 8, 2, H("e0b050")) end
	for k, b in ipairs({ { 20, 18 }, { 30, 12 }, { 174, 15 }, { 186, 10 } }) do
		local x, tall = b[1], b[2]
		local color = H(k % 2 == 1 and "ff8fb4" or "8fd8ff")
		S.obj(c, x, 24 - tall - 4, 7, tall + 4, function(o)
			o:rect(2, 1, 3, 3, H("e8e8f0")); o:hline(1, 0, 4, H("c8c4d4"))
			o:rect(0, 4, 7, tall, color); o:vline(1, 5, tall - 2, A.lighten(color, 0.5)); o:vline(5, 4, tall, A.darken(color, 0.2))
			o:vline(6, 4, tall, A.darken(color, 0.35)); o:rect(1, 4 + tall // 2, 5, 3, H("f6f3e6"))
		end)
	end
	S.obj(c, 48, 19, 20, 4, function(o)
		o:rect(0, 0, 20, 2, H("2a2030")); for x = 0, 18, 2 do o:vline(x, 2, 2, H("2a2030")) end; o:hline(0, 0, 20, H("6a5a78"))
	end)
	S.obj(c, 142, 15, 20, 8, function(o)
		o:line(0, 1, 13, 5, H("d8dce8")); o:line(0, 6, 13, 2, H("d8dce8"))
		o:frame(13, 0, 5, 4, H("e0b050")); o:frame(13, 4, 5, 4, H("e0b050"))
	end)
end)

-- ---------------------------------------------------------------- the car dealer

A.sprite("shops/showroom_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, H("1c1030"))
	for x = 10, W - 1, 34 do
		c:rect(x, 0, 2, TALL, H("33204c")); c:vline(x + 2, 0, TALL, H("120a22")); c:vline(x, 0, TALL, H("45306a"))
	end
	for i = 0, 13 do   -- a string of pennants
		local x = 2 + i * 16
		local y = 17 + floor(sin(i / 13 * pi) * 6)
		c:line(x - 8, y - (i < 7 and 1 or -1), x + 8, y, H("6a5a8a"))
		local tone = H(({ "ff7a2f", "ffd23f", "33e1ff", "ff3ea5" })[i % 4 + 1])
		c:poly({ x, y + 1, x + 9, y + 1, x + 4.5, y + 10 }, tone)
		c:line(x + 5, y + 2, x + 7, y + 4, A.lighten(tone, 0.4))
	end
	for _, lamp in ipairs({ floor(W * 0.28), floor(W * 0.72) }) do
		S.beam(c, { lamp - 6, 0, lamp + 6, 0, lamp + 82, 284, lamp - 82, 284 }, S.a("ffebb3", 0.07))
		c:on("color"):rect(lamp - 9, 0, 18, 6, INK); c:rect(lamp - 8, 0, 16, 5, H("fff2b0"))
		c:hline(lamp - 6, 1, 12, H("ffffff")); c:hline(lamp - 8, 4, 16, H("c8a850"))
		c:on("light"):hline(lamp - 6, 5, 12, S.a("fff2b0", 0.5))
		c:on("color")
	end
end)

-- The lit podium, the top-left corner at (0, h - 40).
A.sprite("shops/showroom_floor", { w = W, h = 40 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, W, 40, H("4a2a56")); c:hline(0, 0, W, H("6a447a"))
	for i = -6, 6 do c:line(106 + i * 18, 16, 106 + i * 30, 39, H("38204a")) end
	c:hline(0, 24, W, H("38204a")); c:hline(0, 33, W, H("38204a"))
	c:rect(5, 1, 202, 15, INK)
	c:rect(6, 2, 200, 10, H("8a5a96")); c:hline(6, 2, 200, H("c894d4")); c:rect(40, 4, 132, 3, H("a470b0"))
	c:rect(6, 12, 200, 3, H("ff7a2f")); c:hline(6, 12, 200, H("ffb070")); c:hline(6, 14, 200, H("c04c10"))
	for x = 12, 200, 14 do c:rect(x, 13, 2, 1, H("fff2b0")) end
end)

-- ---------------------------------------------------------------- the alley

local AW = 180

A.sprite("shops/alley_back", { w = AW, h = TALL }, function(s)
	local c = s:canvas(1)
	S.bricks(c, 0, 0, AW, TALL, H("120a14"), { H("2a141c"), H("2a141c"), H("32181f"), H("241019") }, 21, 9)
	-- a torn poster and chalk marks
	c:poly({ 148, 52, 172, 50, 173, 78, 164, 74, 158, 84, 149, 80 }, H("6a5a52"))
	c:hline(152, 56, 16, H("9a2430")); c:hline(152, 57, 16, H("9a2430")); c:hline(153, 62, 13, H("3c3030"))
	c:hline(153, 66, 10, H("3c3030")); c:line(159, 68, 163, 73, H("3c3030"))
	for i = 0, 3 do c:line(30 + i * 4, 106, 28 + i * 4, 118, H("6a4a54")) end
	c:line(26, 115, 44, 108, H("6a4a54"))
	-- the pipe
	c:rect(11, 0, 8, TALL, INK)
	c:rect(12, 0, 6, TALL, H("3a3a46")); c:vline(13, 0, TALL, H("6a6a7c")); c:vline(17, 0, TALL, H("24242e"))
	for _, y in ipairs({ 30, 90, 140 }) do
		c:rect(9, y - 1, 12, 6, INK); c:rect(10, y, 10, 4, H("55556a")); c:hline(10, y, 10, H("8a8aa4"))
		c:px(11, y + 2, INK); c:px(18, y + 2, INK)
	end
	c:vline(14, 92, 22, H("5a3028")); c:vline(15, 96, 10, H("5a3028"))
end)

-- The weak cone of the lamp (the game makes it flicker).
A.sprite("shops/alley_light", { w = AW, h = TALL }, function(s)
	local c = s:canvas(1)
	for y = 8, TALL - 1 do
		local t = (y - 8) / 160
		for x = 0, AW - 1 do
			local level = 0
			for i = 0, 2 do
				local half = 5 + (34 + i * 20 - 5) * t
				if math.abs(x + 0.5 - 90) <= half then level = level + 1 end
			end
			if level > 0 then c:px(x, y, S.a("ffbf66", 1 - (1 - 0.075) ^ level)) end
		end
	end
end)

A.sprite("shops/alley_lamp", { w = 22, h = 12 }, function(s)
	s:origin(11, 1)
	local c = s:canvas(1)
	c:rect(3, 0, 16, 9, INK); c:rect(9, 0, 4, 2, H("55556a"))
	c:rect(4, 2, 14, 6, H("ffd890")); c:hline(6, 3, 10, H("fff6d0")); c:hline(4, 7, 14, H("c89448"))
	c:vline(8, 2, 6, H("8a6030")); c:vline(13, 2, 6, H("8a6030"))
	c:on("light"):hline(5, 9, 12, S.a("ffd890", 0.5)); c:hline(7, 10, 8, S.a("ffd890", 0.25))
end)

-- Wet ground and two bins, the top-left corner at (0, h - 56).
A.sprite("shops/alley_ground", { w = AW, h = 56 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 38, AW, 18, H("17101c")); c:hline(0, 38, AW, H("30243a"))
	S.grain(c, 0, 39, AW, 17, H("17101c"), 0.16, 70)
	c:ellipse(66, 49, 26, 3, H("241c34")); c:hline(54, 48, 16, H("4a3c5c")); c:hline(72, 50, 8, H("6a4a38"))
	for _, p in ipairs({ { 20, 44 }, { 96, 52 }, { 162, 50 } }) do
		c:rect(p[1], p[2], 5, 2, H("8a8478")); c:px(p[1] + 5, p[2], H("5a544c"))
	end
	for _, bin in ipairs({ { 140, 34 }, { 114, 26 } }) do
		local x, tall = bin[1], bin[2]
		local top = 42 - tall
		S.obj(c, x - 2, top - 4, 26, tall + 4, function(o)
			o:rect(2, 4, 22, tall, H("2f4a42")); o:vline(3, 4, tall, H("476a5c")); o:rect(20, 4, 4, tall, H("203830"))
			for _, gx in ipairs({ 8, 14 }) do o:vline(gx, 9, tall - 8, H("203830")); o:vline(gx + 1, 9, tall - 8, H("40604e")) end
			o:rect(0, 0, 26, 4, H("476a5c")); o:hline(0, 0, 26, H("6c9484")); o:hline(0, 3, 26, H("24403a"))
			o:rect(10, 0, 6, 1, H("8ab0a0")); o:hline(2, tall + 3, 22, H("16241e"))
			o:px(18, tall - 2, H("7a4a2e")); o:px(19, tall - 1, H("7a4a2e")); o:px(5, 7, H("7a4a2e"))
		end)
	end
end)

-- The cat behind a bin: 0 eyes open, 1 shut. Its origin is the left eye.
A.sprite("shops/alley_cat", { w = 22, h = 22, frames = 2 }, function(s)
	s:origin(5, 9)
	for f = 1, 2 do
		local c = s:canvas(f)
		local fur = H("08050c")
		c:ellipse(11, 11, 8, 6, fur); c:poly({ 3, 10, 4, 2, 9, 6 }, fur); c:poly({ 19, 10, 18, 2, 13, 6 }, fur)
		c:ellipse(12, 18, 7, 4, fur); c:line(18, 20, 21, 14, fur)
		if f == 1 then
			for _, x in ipairs({ 5, 12 }) do
				c:rect(x, 9, 3, 2, H("d8ff6a")); c:px(x + 1, 9, H("4a6a10")); c:px(x + 1, 10, H("4a6a10"))
			end
		else
			c:hline(5, 10, 3, H("3a3048")); c:hline(12, 10, 3, H("3a3048"))
		end
		c:px(10, 13, H("6a3a48"))
	end
end)

-- The snapshot under the lamp, 100x108 with its shadow; the person is drawn on it.
A.sprite("shops/alley_photo", { w = 105, h = 114 }, function(s)
	s:origin(0, 0)
	local c = s:canvas(1)
	c:rect(4, 5, 100, 108, S.a("000000", 0.5))
	c:rect(0, 0, 100, 108, H("d8d0bc")); S.grain(c, 0, 0, 100, 108, H("d8d0bc"), 0.07, 30)
	c:hline(0, 0, 100, H("f4eedc")); c:vline(0, 1, 107, H("e8e2d0")); c:hline(0, 107, 100, H("a89e88")); c:vline(99, 1, 106, H("b8ae98"))
	U.gradient(c, 5, 5, 90, 98, { H("5c485e"), H("4a3a4e"), H("342838") })
	c:frame(5, 5, 90, 98, H("2a1e2e"))
	c:line(2, 100, 12, 106, H("b8ae98")); c:hline(66, 105, 24, H("8a8070"))
end)

A.sprite("shops/alley_pin", { w = 14, h = 14 }, function(s)
	s:origin(1, 1)
	local c = s:canvas(1)
	c:rect(1, 1, 12, 9, H("d3182c")); c:hline(1, 1, 12, H("ff6a78")); c:hline(1, 9, 12, H("8a0c1a"))
	c:rect(4, 3, 3, 3, H("ff9aa4")); c:vline(13, 2, 9, S.a("000000", 0.35)); c:hline(3, 10, 11, S.a("000000", 0.35))
end)

-- ---------------------------------------------------------------- home

A.sprite("shops/home_back", { w = W, h = TALL }, function(s)
	local c = s:canvas(1)
	wall(c, W, H("2c2450"))
	for y = 6, TALL - 1, 18 do
		for x = 6, W - 1, 18 do
			local px, py = x + (y // 18) % 2 * 9, y
			c:px(px, py - 1, H("403670")); c:hline(px - 1, py, 3, H("403670")); c:px(px, py + 1, H("403670"))
		end
	end
	-- the window over the sleeping city
	c:rect(17, 15, 98, 78, INK)
	c:rect(18, 16, 96, 76, H("cfd6ff"))
	U.gradient(c, 21, 19, 90, 70, { H("0a0d2c"), H("10143a"), H("28235a") })
	S.glow(c, 92, 36, 18, 18, "ffeec0", 0.25, 3)
	c:on("color"):disc(92, 36, 9, H("ffeec0")); c:disc(88, 33, 8, H("11153c")); c:px(97, 41, H("e0c890"))
	for i = 0, 5 do
		local tall = 14 + (i * 23) % 24
		local x = 21 + i * 15
		c:rect(x, 89 - tall, 13, tall, H("070a20")); c:hline(x, 89 - tall, 13, H("23285a"))
		c:rect(x + 3, 93 - tall, 2, 2, H("ffd166"))
		if i % 2 == 0 then c:rect(x + 8, 99 - tall, 2, 2, H("7a6a48")) end
	end
	c:rect(65, 19, 2, 70, H("cfd6ff")); c:vline(67, 19, 70, H("8a92c8"))
	c:hline(18, 91, 96, H("8a92c8")); c:rect(14, 92, 104, 4, H("a4acdc")); c:hline(14, 92, 104, H("e8ecff")); c:hline(14, 96, 104, INK)
	for _, x in ipairs({ 8, 110 }) do   -- curtains
		c:rect(x - 1, 11, 16, 83, INK); c:rect(x, 12, 14, 81, H("8a3a62"))
		for k = 2, 12, 4 do c:vline(x + k, 13, 79, H("b0547e")); c:vline(x + k + 2, 13, 79, H("62244a")) end
		c:rect(x, 62, 14, 3, H("e0b050"))
	end
	c:rect(5, 9, 122, 3, H("c89a48")); c:hline(5, 9, 122, H("f2d488"))
	-- a framed picture
	c:rect(139, 19, 46, 34, INK); c:rect(140, 20, 44, 32, H("c89a48")); c:hline(140, 20, 44, H("f2d488"))
	c:rect(143, 23, 38, 26, H("ff9a6a")); c:rect(143, 23, 38, 10, H("c8608a")); c:disc(162, 37, 6, H("ffe08a"))
	for k = 0, 2 do c:hline(143, 40 + k * 3, 38, H("5a2c6a")); c:hline(143, 41 + k * 3, 38, H("7a3c7a")) end
end)

A.sprite("shops/home_star", { w = 3, h = 3 }, function(s)
	s:origin(1, 1)
	local c = s:canvas(1)
	c:px(1, 1, H("ffffff"))
	for _, p in ipairs({ { 0, 1 }, { 2, 1 }, { 1, 0 }, { 1, 2 } }) do c:px(p[1], p[2], S.a("ffffff", 0.2)) end
end)

A.sprite("shops/home_floor", { w = W, h = 30 }, function(s)
	local c = s:canvas(1)
	S.wood(c, 0, 0, W, 30, H("4a2c3e"), 8)
	c:hline(0, 0, W, H("1c1030"))
	c:ellipse(150, 17, 44, 7, H("5a4a8a")); c:ellipse(150, 17, 36, 5, H("8a6ab0")); c:ellipse(150, 17, 24, 3, H("5a4a8a"))
end)

-- The bed, the top-left corner at (0, h - 56).
A.sprite("shops/home_bed", { w = 112, h = 46 }, function(s)
	local c = s:canvas(1)
	S.obj(c, 18, 6, 24, 10, function(o)
		o:rect(1, 0, 22, 10, H("f6f3e6")); o:rect(0, 1, 24, 8, H("f6f3e6")); o:hline(3, 2, 14, H("ffffff"))
		o:hline(2, 8, 20, H("c8c4d8")); o:line(17, 3, 20, 6, H("c8c4d8"))
	end)
	S.obj(c, 8, 2, 10, 40, function(o)
		o:rect(0, 0, 10, 40, H("7a4a2e")); o:vline(1, 1, 38, H("a86c44")); o:rect(8, 0, 2, 40, H("56301c"))
		o:rect(0, 0, 10, 3, H("a86c44")); o:hline(1, 0, 8, H("d09464"))
	end)
	S.obj(c, 14, 14, 92, 24, function(o)
		o:rect(0, 0, 92, 24, H("d85a6a")); o:rect(0, 0, 92, 4, H("f2909c")); o:hline(0, 0, 92, H("ffc0c8"))
		o:rect(0, 4, 92, 1, H("b03c50")); o:rect(0, 19, 92, 5, H("a83a4c"))
		for x = 8, 84, 14 do
			o:poly({ x + 3, 7, x + 7, 11, x + 3, 16, x - 1, 11 }, H("e87886")); o:px(x + 3, 11, H("ffc0c8"))
		end
		o:vline(30, 5, 14, H("c04c5e")); o:rect(88, 1, 4, 22, H("a83a4c"))
	end)
	for _, x in ipairs({ 16, 100 }) do c:rect(x, 39, 5, 5, INK); c:rect(x + 1, 39, 3, 4, H("56301c")) end
	c:hline(20, 41, 80, S.a("000000", 0.35))
end)

A.done()
