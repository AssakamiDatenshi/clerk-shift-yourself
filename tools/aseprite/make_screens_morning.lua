-- The morning screen (morning.gd): the sky over the city and the street in front of the
-- office, drifting clouds, the office tower and the red banner of an announcement (the smoke
-- of the old car is fx/smoke of make_fx.lua).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local S = dofile(here .. "lib/screens.lua")(A)

local H = A.hex
local INK = A.color("ink")
local U = S.U

A.sprite("screens/morning_sky", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	local dawn = { "14163a", "1c1b44", "28214e", "382656", "4c2d5c", "653660", "8a4562", "b85c62",
		"e08460", "f6ac6a" }
	for i, hex in ipairs(dawn) do
		local y = (i - 1) * 27
		c:rect(0, y, 640, 27, H(hex))
		if i > 1 then
			for col = 0, 159 do c:rect(col * 4 + ((i - 1) % 2) * 2, y - 2, 2, 2, H(hex)) end
			for col = 0, 79 do c:rect(col * 8 + 3, y - 5, 2, 1, H(hex)) end
		end
	end
	for i = 0, 23 do   -- the last stars
		local x, y = (i * 167) % 640, 8 + (i * 53) % 110
		c:px(x, y, S.a("ffffff", 0.7))
		if i % 5 == 0 then
			c:px(x - 1, y, S.a("ffffff", 0.3)); c:px(x + 1, y, S.a("ffffff", 0.3))
			c:px(x, y - 1, S.a("ffffff", 0.3)); c:px(x, y + 1, S.a("ffffff", 0.3))
		end
	end
	-- the sun behind the roofs, cut by the stripes of the eighties
	S.glow(c, 132, 232, 78, 62, "ffb070", 0.35, 5)
	c:on("color"):disc(132, 232, 28, H("ffc878"))
	c:disc(132, 230, 26, H("ffe2a0"))
	c:disc(127, 224, 15, H("fff0c4"))
	for stripe = 0, 3 do c:rect(102, 224 + stripe * 8, 62, 1 + stripe, H("e08460")) end
	-- a flock of birds
	for _, b in ipairs({ { 214, 96 }, { 228, 104 }, { 244, 92 }, { 452, 118 }, { 466, 112 } }) do
		c:hline(b[1], b[2], 2, H("241a40")); c:px(b[1] + 2, b[2] + 1, H("241a40"))
		c:hline(b[1] + 3, b[2], 2, H("241a40"))
	end
end)

-- The city and the street in front of the sky (the clouds drift between the two).
A.sprite("screens/morning_city", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	for i = 0, 16 do   -- far towers
		local h = 22 + (i * 29) % 46
		local x = i * 39 - 6
		c:rect(x, 268 - h, 30, h, H("3d2a52"))
		c:hline(x, 268 - h, 30, H("5c3c66"))
		c:vline(x, 269 - h, h - 1, H("4c3260"))
		if i % 3 == 1 then c:rect(x + 8, 264 - h, 10, 4, H("3d2a52")) end
		for row = 0, h // 9 - 1 do
			for col = 0, 3 do
				if (i * 5 + row * 3 + col) % 7 == 0 then c:rect(x + 5 + col * 6, 272 - h + row * 9, 2, 3, H("c07a68")) end
			end
		end
	end
	for i = 0, 11 do   -- near towers
		local h = 30 + (i * 37) % 52
		local x = i * 56
		S.tower(c, x, 268, 40, h, H("1c1a30"), H("4a3a62"), H("ffcf7a"), i, 4, 5, 9, 11)
		c:vline(x + 39, 269 - h, h - 1, H("120f22"))
		if i % 3 == 0 then   -- a water tank
			c:rect(x + 24, 258 - h, 10, 8, H("1c1a30")); c:hline(x + 23, 257 - h, 12, H("4a3a62"))
			c:vline(x + 25, 266 - h, 2, H("1c1a30")); c:vline(x + 32, 266 - h, 2, H("1c1a30"))
		else
			c:rect(x + 18, 262 - h, 3, 6, H("1c1a30")); c:px(x + 19, 261 - h, H("ff5060"))
		end
	end
	-- the pavement: slabs, kerb and road
	c:rect(0, 268, 640, 48, H("37344a"))
	S.grain(c, 0, 270, 640, 46, H("37344a"), 0.1, 30)
	for row, y in ipairs({ 270, 293 }) do
		for i = 0, 21 do
			local x = i * 32 - (row - 1) * 16
			c:vline(x, y, 22, H("2a2840")); c:vline(x + 1, y, 22, H("454260"))
			c:hline(x + 2, y, 30, H("454260"))
		end
	end
	c:rect(0, 268, 640, 2, H("6a6288"))
	c:hline(0, 292, 640, H("2a2840"))
	c:rect(0, 314, 640, 2, H("2a2840"))
	c:rect(0, 316, 640, 3, H("c9c9d6"))
	c:hline(0, 318, 640, H("8a8aa0"))
	for i = 0, 639, 24 do c:vline(i, 316, 3, H("6a6a80")) end
	c:rect(0, 319, 640, 41, H("1f1e2a"))
	S.grain(c, 0, 320, 640, 40, H("1f1e2a"), 0.14, 45)
	c:hline(0, 319, 640, H("12111a"))
	for i = 0, 10 do
		c:rect(i * 64 + 10, 340, 30, 3, H("d8d0a0"))
		c:hline(i * 64 + 10, 342, 30, H("9a9270"))
	end
	S.over(c, 90, 322, 120, 3, S.a("f6ac6a", 0.12))
	S.over(c, 120, 328, 70, 2, S.a("f6ac6a", 0.1))
	-- a street lamp that is still on
	S.glow(c, 201, 222, 30, 22, "ffe8b0", 0.3, 4)
	S.obj(c, 189, 210, 26, 86, function(o)
		o:rect(11, 4, 3, 78, H("26233a")); o:vline(11, 4, 78, H("4a4668"))
		o:rect(3, 0, 19, 5, H("2e2a44")); o:hline(3, 0, 19, H("605a80"))
		o:rect(6, 6, 13, 3, H("fff0c0")); o:hline(7, 6, 11, H("ffffff"))
		o:rect(9, 72, 7, 8, H("26233a")); o:hline(9, 72, 7, H("4a4668"))
		o:rect(6, 82, 13, 4, H("2e2a44")); o:hline(6, 82, 13, H("4a4668"))
	end)
	-- a bush in a tub
	S.obj(c, 232, 284, 32, 31, function(o)
		for _, leaf in ipairs({ { 8, 10, 8 }, { 19, 8, 9 }, { 25, 13, 6 }, { 14, 12, 8 } }) do
			o:disc(leaf[1], leaf[2], leaf[3] - 1, H("2f6a4c"))
		end
		for i = 0, 70 do
			local x, y = 2 + S.hash(i, 3) % 28, 1 + S.hash(7, i) % 17
			if o:covered(x, y, "color") then
				local up = y < 10 and x < 24
				o:px(x, y, H(up and "58a272" or "1f4c38")); o:px(x + 1, y, H(up and "58a272" or "1f4c38"))
			end
		end
		o:rect(4, 17, 22, 13, H("7a4a34")); o:rect(3, 16, 24, 3, H("9a6244"))
		o:hline(3, 16, 24, H("c08462")); o:rect(20, 19, 6, 11, H("5e3628")); o:rect(5, 19, 2, 10, H("96603f"))
		o:hline(6, 24, 18, H("5e3628"))
	end)
end)

A.sprite("screens/morning_cloud", { w = 112, h = 9, frames = 3 }, function(s)
	s:origin(1, 4)   -- the top-left of the long strip of the cloud
	for i, width in ipairs({ 90, 70, 110 }) do
		local c = s:canvas(i)
		c:rect(2, 4, width - 2, 3, S.a("ffc2a8", 0.28))
		c:rect(1, 5, 1, 2, S.a("ffc2a8", 0.18))
		c:rect(width, 5, 2, 2, S.a("ffc2a8", 0.18))
		c:rect(6, 7, width - 14, 1, S.a("a85a78", 0.34))
		c:rect(15, 1, width - 34, 3, S.a("ffc2a8", 0.2))
		c:rect(22, 0, width // 3, 1, S.a("ffe0c8", 0.24))
		c:rect(17, 1, width - 40, 1, S.a("ffe0c8", 0.2))
		c:rect(width // 2, 8, width // 3, 1, S.a("ffc2a8", 0.14))
	end
end)

-- The office tower, its top-left corner at (496, 160) of the screen.
A.sprite("screens/morning_tower", { w = 144, h = 158 }, function(s)
	local c = s:canvas(1)
	local function at(x, y) return x - 496, y - 160 end
	c:rect(2, 16, 142, 142, INK)
	c:rect(4, 20, 140, 136, H("4a4f63"))
	S.grain(c, 4, 22, 140, 90, H("4a4f63"), 0.08, 20)
	c:vline(4, 22, 134, H("6c7390")); c:vline(5, 22, 134, H("5a607a"))
	c:rect(138, 22, 6, 134, H("3a3e52"))
	-- cornice, antenna and the red beacon
	c:rect(0, 15, 144, 8, INK)
	c:rect(1, 16, 143, 5, H("7a819c")); c:hline(1, 16, 143, H("a8b0cc")); c:hline(1, 20, 143, H("565c74"))
	for i = 0, 11 do c:rect(6 + i * 12, 21, 6, 2, H("2e3044")) end
	c:rect(64, 4, 3, 12, INK); c:vline(65, 5, 11, H("7a819c")); c:hline(60, 9, 11, INK)
	c:rect(61, 0, 9, 5, INK); c:rect(62, 0, 7, 5, H("e63946")); c:hline(63, 1, 3, H("ff9aa4"))
	c:rect(104, 9, 18, 7, INK); c:rect(105, 10, 16, 5, H("565c74")); c:hline(105, 10, 16, H("7a819c"))
	for row = 0, 2 do
		for col = 0, 3 do
			local x, y = at(508 + col * 32, 188 + row * 22)
			local lit = (row + col) % 3 ~= 0
			c:rect(x - 2, y - 2, 28, 20, H("23233a"))
			c:hline(x - 2, y + 18, 28, H("8890ac"))
			if lit then
				U.gradient(c, x, y, 24, 16, { H("ffe9ae"), H("ffd98a"), H("f2b866") })
			else
				U.gradient(c, x, y, 24, 16, { H("7c88aa"), H("5c6484") })
				c:line(x + 2, y + 13, x + 9, y + 5, H("98a6c8")); c:line(x + 15, y + 13, x + 19, y + 8, H("98a6c8"))
			end
			if lit and (row * 5 + col) % 4 == 1 then   -- somebody is already at the desk
				c:rect(x + 3, y + 10, 8, 6, H("4a3a52")); c:rect(x + 5, y + 5, 5, 5, H("4a3a52"))
				c:px(x + 5, y + 5, H("f2b866")); c:px(x + 9, y + 5, H("f2b866"))
				c:rect(x + 15, y + 10, 6, 4, H("4a3a52")); c:rect(x + 14, y + 14, 8, 1, H("4a3a52"))
			elseif lit and (row + col * 2) % 5 == 0 then   -- a half-lowered blind
				for line = 0, 5, 2 do c:hline(x, y + line, 24, H("c89458")) end
			end
			c:rect(x + 11, y, 2, 16, H("23233a"))
			c:hline(x, y + 3, 24, S.a("ffffff", 0.3))
		end
	end
	-- the canopy over the door
	local x, y = at(528, 252)
	c:rect(x - 1, y - 1, 62, 10, INK)
	c:rect(x, y, 60, 8, H("8c1c30")); c:hline(x, y, 60, H("d04a62")); c:hline(x, y + 6, 60, H("66101e"))
	for stripe = 0, 5 do
		c:rect(x + stripe * 10, y + 8, 8, 3, H("b8324a")); c:hline(x + stripe * 10 + 1, y + 10, 6, H("7c1a2c"))
	end
	x, y = at(536, 263)
	c:rect(x, y, 44, 53, INK)
	for _, door in ipairs({ 539, 560 }) do
		local dx, dy = at(door, 266)
		U.gradient(c, dx, dy, 17, 50, { H("5a86a4"), H("40607a"), H("2c4258") })
		c:rect(dx + 3, dy + 3, 3, 40, S.a("ffffff", 0.22)); c:vline(dx + 8, dy + 6, 28, S.a("ffffff", 0.14))
		c:frame(dx, dy, 17, 50, H("8890ac")); c:hline(dx + 1, dy + 44, 15, H("8890ac"))
	end
	for _, knob in ipairs({ 554, 561 }) do
		local kx, ky = at(knob, 290)
		c:rect(kx, ky, 3, 6, H("ffd23f")); c:px(kx, ky, H("fff4b8")); c:px(kx + 2, ky + 5, H("a07810"))
	end
	-- lamps beside the door and the step
	for _, lamp in ipairs({ 524, 586 }) do
		local lx, ly = at(lamp, 270)
		c:rect(lx - 1, ly - 1, 8, 11, INK); c:rect(lx, ly, 6, 9, H("ffe29a")); c:rect(lx + 1, ly + 1, 2, 4, H("fff8dc"))
	end
	x, y = at(526, 314)
	c:rect(x, y, 64, 4, H("8d8d99")); c:hline(x, y, 64, H("b8b8c4")); c:hline(x, y + 3, 64, H("5c5c6a"))
end)

-- The banner of an announcement, a nine-patch: frame 0 the red strip, frame 1 the two lines
-- the game lets pulse.
A.sprite("screens/morning_banner", { w = 64, h = 24, frames = 2 }, function(s)
	s:patch(24, 5, 24, 5)
	local c = s:canvas(1)
	c:rect(0, 2, 64, 20, S.a("7a0d18", 0.97))
	c:rect(0, 2, 64, 1, S.a("b82434", 0.97)); c:rect(0, 3, 64, 1, S.a("90141f", 0.97))
	c:rect(0, 20, 64, 2, S.a("4e0610", 0.97))
	for _, x in ipairs({ 4, 52 }) do
		c:rect(x, 4, 8, 16, S.a("c8222e", 0.97))
		c:rect(x, 4, 1, 16, S.a("ff6a70", 0.97))
		c:rect(x + 7, 4, 1, 16, S.a("5a0812", 0.97))
	end
	for _, x in ipairs({ 15, 47 }) do c:rect(x, 4, 2, 16, S.a("a81a26", 0.97)) end
	local l = s:canvas(2)
	for _, y in ipairs({ 0, 22 }) do
		l:rect(0, y, 64, 1, H("ff5a68")); l:rect(0, y + 1, 64, 1, H("e0182c"))
	end
end)

A.done()
