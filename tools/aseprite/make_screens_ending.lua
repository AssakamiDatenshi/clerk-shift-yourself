-- The finale (ending.gd): the boss's office, the red chair and the huge desk. The same
-- places and sizes as before; the people and the axe are sprites of their own.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local S = dofile(here .. "lib/screens.lua")(A)

local H = A.hex
local U = S.U

A.sprite("screens/ending_room", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, 640, 360, H("38161e"))
	S.grain(c, 0, 0, 640, 244, H("38161e"), 0.1, 40)
	for i = 0, 19 do   -- wood panels
		local x = i * 32
		c:rect(x, 0, 2, 250, H("240c14")); c:rect(x + 2, 0, 2, 250, H("4c222a"))
		for k = 0, 6 do
			local gx, gy = x + 8 + S.hash(i, k) % 18, S.hash(k + 3, i) % 220
			c:vline(gx, gy, 8 + S.hash(i * 7, k) % 26, H(k % 2 == 0 and "2c1018" or "441c26"))
		end
	end
	-- the wide window over the night city
	c:rect(50, 10, 540, 200, H("160408"))
	c:rect(52, 12, 536, 196, H("c89a48")); c:hline(52, 12, 536, H("f2d488")); c:vline(52, 13, 195, H("e0b860"))
	c:hline(53, 207, 535, H("7a5624")); c:vline(587, 13, 195, H("8a6430"))
	c:rect(56, 16, 528, 188, H("0d0716"))
	local sky = { "120830", "26104a", "45185c", "742566", "b03a6c", "ee5e7c" }
	for i, hex in ipairs(sky) do
		local y = 20 + (i - 1) * 30
		c:rect(60, y, 520, 30, H(hex))
		if i > 1 then
			for col = 0, 129 do c:rect(60 + col * 4, y - 2, 2, 2, H(hex)) end
			for col = 0, 64 do c:rect(62 + col * 8, y - 5, 2, 1, H(hex)) end
		end
	end
	for i = 0, 35 do
		local x, y = 64 + (i * 149) % 512, 24 + (i * 31) % 70
		c:rect(x, y, 1, 1, S.a("ffffff", 0.8))
		if i % 4 == 0 then c:rect(x + 1, y, 1, 1, S.a("ffffff", 0.35)); c:rect(x, y + 1, 1, 1, S.a("ffffff", 0.35)) end
	end
	S.glow(c, 140, 62, 34, 34, "ffe6f4", 0.28, 4)
	c:on("color"):disc(140, 62, 15, H("ffeef8")); c:disc(137, 59, 9, H("ffffff"))
	for _, m in ipairs({ { 133, 57, 3 }, { 146, 68, 2 }, { 143, 55, 1 }, { 135, 71, 1 } }) do
		c:disc(m[1], m[2], m[3], H("f0c8e4"))
	end
	for i = 0, 17 do   -- far towers
		local h = 30 + (i * 53) % 74
		local x = 60 + i * 29
		local wide = math.min(24, 580 - x)
		c:rect(x, 200 - h, wide, h, H("3c1648")); c:hline(x, 200 - h, wide, H("66286a"))
		for row = 0, h // 10 - 1 do
			for col = 0, 2 do
				if (i + row * 3 + col * 5) % 6 == 0 then c:rect(x + 4 + col * 7, 204 - h + row * 10, 2, 3, H("a04a78")) end
			end
		end
	end
	for i = 0, 12 do
		local h = 40 + (i * 37) % 90
		local x, y = 64 + i * 40, 200 - h
		c:rect(x, y, 34, h, H("170a2b")); c:rect(x, y, 34, 2, H("4a2260")); c:vline(x, y + 2, h - 2, H("2c1244"))
		if i % 3 == 0 then   -- masts with red lights
			c:rect(x + 15, y - 12, 3, 12, H("170a2b")); c:rect(x + 15, y - 14, 3, 3, H("ff3040"))
			c:px(x + 15, y - 14, H("ffb0b8")); c:hline(x + 12, y - 6, 9, H("170a2b"))
		end
		for row = 0, h // 14 - 1 do
			for col = 0, 2 do
				local wx, wy = x + 6 + col * 9, y + 8 + row * 13
				if (i * 5 + row * 3 + col * 7) % 4 == 0 then
					local tone = H((i + row) % 3 ~= 0 and "ffd166" or "7fd8ff")
					c:rect(wx, wy, 5, 6, tone); c:hline(wx, wy, 5, A.lighten(tone, 0.4))
					c:vline(wx + 2, wy + 1, 5, A.darken(tone, 0.25))
				elseif wy + 6 < 200 then
					c:rect(wx, wy, 5, 6, H("221038"))
				end
			end
		end
	end
	c:rect(60, 197, 520, 3, H("0d0716"))
	for _, x in ipairs({ 60, 232, 404, 576 }) do
		c:rect(x, 20, 4, 180, H("0d0716")); c:vline(x + 3, 20, 180, H("3a2430"))
	end
	c:rect(60, 20, 520, 3, S.a("ffffff", 0.12))
	for _, x in ipairs({ 90, 262, 434 }) do   -- reflections on the panes
		for k = 0, 2 do c:line(x + k * 14, 120 - k * 8, x + 34 + k * 14, 40 - k * 8, S.a("ffffff", 0.07)) end
	end
	-- heavy curtains with golden ties
	for _, side in ipairs({ 24, 568 }) do
		c:rect(side - 1, 6, 50, 239, H("160408"))
		c:rect(side, 6, 48, 238, H("6e0f22"))
		for fold = 0, 3 do
			local x = side + fold * 12
			c:rect(x + 4, 6, 4, 238, H("8c1830")); c:vline(x + 5, 8, 234, H("aa2842"))
			c:rect(x + 10, 6, 2, 238, H("460814")); c:vline(x + 12, 6, 238, H("5a0a1a"))
			c:hline(x + 2, 242 - fold % 2 * 3, 9, H("460814"))
		end
		c:rect(side - 3, 155, 54, 10, H("160408"))
		c:rect(side - 2, 156, 52, 8, H("e0b050")); c:hline(side - 2, 156, 52, H("fff0a8")); c:hline(side - 2, 163, 52, H("8a6420"))
		for x = side + 2, side + 44, 6 do c:vline(x, 157, 6, H("a87c30")) end
		c:rect(side + 20, 164, 8, 12, H("e0b050")); c:rect(side + 21, 176, 1, 5, H("c89a48")); c:rect(side + 26, 176, 1, 5, H("c89a48"))
	end
	-- the cornice
	c:rect(16, 0, 608, 10, H("c89a48")); c:hline(16, 0, 608, H("f2d488")); c:rect(16, 8, 608, 3, H("7a5624"))
	for x = 20, 620, 12 do c:rect(x, 3, 6, 4, H("a87c34")); c:hline(x, 3, 6, H("e8c874")) end
	for _, side in ipairs({ 0, 624 }) do   -- wall lamps
		S.glow(c, side + 8, 100, 34, 44, "ffc878", 0.32, 4)
		c:on("color"):rect(side + 4, 106, 8, 10, H("c89a48")); c:vline(side + 4, 106, 10, H("f2d488"))
		c:rect(side, 94, 16, 12, H("ffe29a")); c:hline(side + 2, 95, 12, H("fff8dc")); c:hline(side, 105, 16, H("c89a48"))
	end
	-- the rail, the floor boards and the red rug
	c:rect(0, 244, 640, 8, H("c89a48")); c:hline(0, 244, 640, H("f2d488")); c:hline(0, 251, 640, H("7a5624"))
	S.wood(c, 0, 252, 640, 108, H("3a1a14"), 15)
	c:rect(70, 278, 500, 82, H("1a0806"))
	c:rect(72, 280, 496, 80, H("e0b050")); c:hline(72, 280, 496, H("fff0a8"))
	c:rect(78, 285, 484, 75, H("7d0c1c")); c:rect(88, 294, 464, 66, H("c89a48")); c:rect(92, 297, 456, 63, H("660a18"))
	S.grain(c, 92, 298, 456, 62, H("660a18"), 0.14, 60)
	for x = 94, 540, 14 do   -- the pattern of the rug
		c:poly({ x + 5, 286, x + 9, 290, x + 5, 293, x + 1, 289 }, H("c89a48"))
		c:poly({ x + 5, 340, x + 11, 347, x + 5, 354, x - 1, 347 }, H("8c1830"))
		c:px(x + 4, 346, H("e0b050"))
	end
	for y = 281, 358, 4 do c:hline(66, y, 6, H("c89a48")); c:hline(568, y, 6, H("c89a48")) end
end)

-- The chair, its top-left corner at (210, 86) of the screen.
A.sprite("screens/ending_chair", { w = 220, h = 200 }, function(s)
	local c = s:canvas(1)
	local ink = H("160408")
	c:shift(-210, -86, function()
		for _, b in ipairs({ { 276, 90, 88, 20 }, { 256, 102, 128, 20 }, { 244, 114, 152, 168 } }) do
			c:rect(b[1] - 4, b[2] - 4, b[3] + 8, b[4] + 8, ink)
		end
		c:rect(276, 90, 88, 20, H("c0192a")); c:rect(256, 102, 128, 20, H("c0192a"))
		c:rect(244, 114, 152, 168, H("8c0d1a")); c:rect(260, 112, 120, 154, H("c0192a"))
		-- rounded shoulders and highlights
		for _, p in ipairs({ { 276, 90 }, { 362, 90 }, { 256, 102 }, { 382, 102 }, { 244, 114 }, { 394, 114 } }) do
			c:rect(p[1], p[2], 2, 2, ink)
		end
		c:rect(280, 94, 80, 4, H("e8344a")); c:rect(284, 98, 72, 4, H("d6223a")); c:hline(292, 94, 34, H("ff6a76"))
		c:rect(264, 106, 40, 4, H("e8344a")); c:hline(266, 106, 22, H("ff6a76")); c:rect(344, 106, 32, 4, H("d6223a"))
		c:rect(246, 118, 4, 80, H("a81422")); c:rect(390, 118, 4, 80, H("66080f"))
		c:rect(378, 114, 2, 150, H("8c0d1a")); c:rect(260, 114, 2, 150, H("e02a40"))
		-- the tufted leather: creases towards brass buttons
		for row = 0, 4 do
			for col = 0, 4 - row % 2 do
				local x, y = 270 + col * 24 + (row % 2) * 12, 122 + row * 28
				for k = 3, 11 do
					if k < 12 and x + 2 - k > 261 then c:px(x + 2 - k, y + 2 + k + 1, H("9c1020")) end
					if x + 2 + k < 379 then c:px(x + 2 + k, y + 2 + k + 1, H("9c1020")) end
					if x + 2 - k > 261 then c:px(x + 2 - k, y + 2 + k, H("d82c42")) end
				end
				c:rect(x - 4, y - 4, 12, 4, H("a01222")); c:rect(x - 2, y - 1, 8, 1, H("7c0a16"))
				c:rect(x - 1, y - 1, 6, 6, H("5a0610")); c:rect(x, y, 4, 4, H("8a0c18")); c:px(x + 1, y + 1, H("ff8a90"))
				c:rect(x, y + 5, 4, 3, H("e8344a"))
			end
		end
		for i = 0, 7 do   -- brass studs
			for _, x in ipairs({ 250, 386 }) do
				c:rect(x, 122 + i * 9, 4, 4, H("ffd23f")); c:px(x, 122 + i * 9, H("fff4b8")); c:rect(x + 2, 125 + i * 9, 2, 1, H("a07010"))
			end
		end
		for _, x in ipairs({ 214, 372 }) do   -- rolled arms
			c:rect(x - 4, 200, 62, 68, ink); c:rect(x + 4, 188, 46, 12, ink); c:rect(x, 196, 54, 4, ink)
			c:rect(x, 204, 54, 60, H("8c0d1a")); c:rect(x + 8, 192, 38, 8, H("d6223a")); c:rect(x + 2, 197, 50, 7, H("d6223a"))
			c:rect(x, 200, 54, 16, H("d6223a")); c:hline(x + 8, 192, 38, H("e8344a"))
			c:rect(x + 12, 195, 30, 4, H("f05468")); c:hline(x + 16, 195, 18, H("ff8a94"))
			c:rect(x, 214, 54, 2, H("a81422")); c:rect(x, 216, 54, 4, H("5a0610"))
			c:rect(x + 2, 222, 4, 40, H("a81422")); c:rect(x + 48, 222, 6, 40, H("66080f"))
			for i = 0, 4 do
				c:rect(x + 5 + i * 11, 224, 4, 4, H("ffd23f")); c:px(x + 5 + i * 11, 224, H("fff4b8"))
				c:rect(x + 7 + i * 11, 227, 2, 1, H("a07010"))
			end
		end
	end)
end)

-- The desk with the banker's lamp, the telephone and the papers, top-left corner at (108, 196).
A.sprite("screens/ending_desk", { w = 424, h = 140 }, function(s)
	local c = s:canvas(1)
	local ink = H("1c0a06")
	c:shift(-108, -196, function()
		c:rect(108, 232, 424, 34, ink); c:rect(124, 262, 392, 74, ink)
		c:rect(128, 262, 384, 70, H("55231a"))
		S.wood(c, 112, 236, 416, 16, H("7a3a24"), 8)
		c:rect(112, 236, 416, 2, H("c0704a")); c:hline(112, 236, 416, H("e09468"))
		c:rect(112, 252, 416, 2, H("e0b050")); c:hline(112, 252, 416, H("fff0a8"))
		c:rect(112, 254, 416, 8, H("9a4e30")); c:hline(112, 255, 416, H("b86440")); c:rect(112, 260, 416, 2, H("66301c"))
		c:rect(128, 262, 384, 4, H("2c100a"))
		for i = 0, 8 do c:rect(124 + i * 46, 240 + (i * 5) % 9, 28, 1, H("a4563a")) end
		for _, panel in ipairs({ { 136, 110 }, { 256, 126 }, { 394, 110 } }) do
			local x, w = panel[1], panel[2]
			c:rect(x, 270, w, 54, H("8a4430")); c:rect(x + 4, 274, w - 4, 50, H("3c160e"))
			c:rect(x + 4, 274, w - 8, 46, H("6e3020")); c:rect(x + 16, 282, w - 32, 28, H("3c160e"))
			c:rect(x + 17, 283, w - 33, 27, H("5a2418")); c:rect(x + 16, 308, w - 32, 2, H("a8603c"))
			c:vline(x + w - 18, 284, 24, H("8a4430"))
			for k = 0, 7 do
				c:hline(x + 20 + S.hash(x, k) % (w - 56), 285 + k * 3, 8 + S.hash(k, x) % 14, H(k % 2 == 0 and "682c1c" or "4a1c12"))
			end
			local mid = x + w // 2
			c:rect(mid - 11, 291, 22, 8, ink); c:rect(mid - 10, 292, 20, 6, H("e0b050")); c:hline(mid - 10, 292, 20, H("fff0a8"))
			c:rect(mid - 6, 295, 12, 1, H("8a6420"))
		end
		c:rect(128, 330, 384, 2, H("2c100a"))
		-- the banker's lamp
		S.glow(c, 174, 224, 42, 28, "ffe29a", 0.3, 4)
		c:on("color")
		c:rect(150, 208, 48, 16, ink); c:rect(151, 207, 46, 1, ink)
		c:rect(154, 210, 40, 12, H("1f7a52")); c:rect(152, 214, 44, 8, H("1f7a52")); c:hline(158, 211, 28, H("8ce8c0"))
		c:rect(158, 212, 28, 2, H("4fc08a")); c:rect(152, 220, 44, 2, H("14503a")); c:rect(154, 222, 40, 3, H("fff0c0"))
		c:hline(160, 222, 28, H("ffffff"))
		c:rect(171, 225, 6, 17, ink); c:rect(172, 225, 4, 18, H("e0b050")); c:vline(172, 225, 18, H("fff0a8"))
		c:rect(159, 240, 30, 7, ink); c:rect(160, 241, 28, 5, H("e0b050")); c:hline(160, 241, 28, H("fff0a8"))
		c:vline(192, 224, 8, H("c89a48")); c:px(192, 232, H("fff0a8"))
		-- papers, the name plate
		c:rect(211, 237, 38, 14, ink); c:rect(212, 238, 36, 12, H("eee8dc")); c:hline(212, 249, 36, H("b8b0a0"))
		c:rect(217, 241, 24, 1, H("8d8d99")); c:rect(217, 243, 20, 1, H("8d8d99")); c:rect(217, 245, 18, 1, H("8d8d99"))
		c:rect(236, 245, 7, 4, H("b8243c")); c:line(222, 249, 244, 239, H("20202c"))
		c:rect(288, 240, 64, 12, ink); c:rect(290, 242, 60, 8, H("e0b050")); c:hline(290, 242, 60, H("fff0a8"))
		c:hline(290, 249, 60, H("8a6420")); c:rect(300, 245, 40, 2, H("6a4a18"))
		for x = 304, 334, 6 do c:vline(x, 245, 2, H("e0b050")) end
		c:px(293, 245, H("6a4a18")); c:px(346, 245, H("6a4a18"))
		-- the black telephone and a glass of whisky
		c:rect(446, 230, 44, 18, ink); c:rect(448, 232, 40, 14, H("20202c")); c:hline(448, 232, 40, H("4c4c64"))
		c:rect(441, 221, 54, 10, ink); c:rect(442, 222, 52, 7, H("20202c")); c:rect(446, 223, 20, 2, H("6a6a84"))
		c:rect(442, 228, 10, 4, H("20202c")); c:rect(484, 228, 10, 4, H("20202c"))
		c:rect(461, 236, 12, 8, H("a8a4b8")); c:rect(462, 237, 10, 6, H("e8e4da"))
		for i = 0, 2 do c:px(464 + i * 3, 238, ink); c:px(464 + i * 3, 241, ink) end
		c:line(486, 244, 500, 250, H("20202c"))
		c:rect(403, 231, 16, 20, S.a("1c0a06", 0.7)); c:rect(404, 232, 14, 18, S.a("bfe8ff", 0.55))
		c:rect(406, 241, 10, 7, H("d08a30")); c:hline(406, 241, 10, H("f2b860")); c:rect(409, 243, 4, 3, H("f8d89a"))
		c:vline(406, 234, 12, S.a("ffffff", 0.8)); c:hline(404, 232, 14, H("e8f8ff")); c:hline(405, 249, 12, H("8ab0c8"))
	end)
end)

A.done()
