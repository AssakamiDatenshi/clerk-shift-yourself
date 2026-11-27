-- Backdrops of the loading screen, the promotion (with its rays and stage) and the
-- boss's desk under the letter and the wheel of fate.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local S = dofile(here .. "lib/screens.lua")(A)

local H = A.hex
local INK = A.color("ink")
local U = S.U
local THEMES = { "menu", "1", "2", "3", "4", "5" }

-- ---------------------------------------------------------------- loading, 640x360
-- The office at night behind the nerd: the desk and the hero are sprites of their own.

A.sprite("screens/loading", { w = 640, h = 360, groups = THEMES }, function(s)
	for _, theme in ipairs(THEMES) do
		local c = s:canvas { group = theme }
		local bg, bg2 = A.ui(theme, "bg"), A.ui(theme, "bg2")
		local accent, accent2 = A.ui(theme, "accent"), A.ui(theme, "accent2")
		c:rect(0, 0, 640, 270, bg2)
		for x = 0, 639, 40 do
			c:vline(x, 0, 262, A.darken(bg2, 0.16)); c:vline(x + 1, 0, 262, A.lighten(bg2, 0.03))
		end
		S.grain(c, 0, 0, 640, 262, bg2, 0.06, 14)
		-- a window with blinds over the sleeping city
		local function window(x, y, seed)
			c:rect(x - 3, y - 3, 102, 126, INK)
			c:rect(x - 2, y - 2, 100, 124, A.lighten(bg, 0.14))
			U.gradient(c, x, y, 96, 120, { A.darken(bg2, 0.45), A.mix(bg, accent2, 0.22) })
			for i = 0, 4 do
				local h = 24 + ((i + seed) * 37) % 50
				S.tower(c, x + i * 19, y + 120, 19, h, A.darken(bg2, 0.5), A.darken(bg2, 0.2),
					A.mix(accent, bg2, 0.45), i + seed, 2, 3, 6, 8)
			end
			for line = 0, 40, 5 do
				c:hline(x, y + line, 96, A.lighten(bg, 0.1)); c:hline(x, y + line + 1, 96, A.darken(bg, 0.2))
			end
			c:vline(x + 20, y, 52, A.lighten(bg, 0.24)); c:vline(x + 76, y, 52, A.lighten(bg, 0.24))
			c:rect(x + 47, y, 2, 120, A.lighten(bg, 0.08))
			c:rect(x - 6, y + 123, 108, 5, A.lighten(bg, 0.12)); c:hline(x - 6, y + 123, 108, A.lighten(bg, 0.28))
		end
		window(24, 96, 1)
		-- shelves of binders
		for row = 0, 2 do
			local y = 126 + row * 42
			for i = 0, 10 do
				local x = 506 + i * 10
				local tall = 24 + S.hash(i, row) % 8
				local tones = { A.mix(accent, bg2, 0.6), A.mix(accent2, bg2, 0.62), A.lighten(bg, 0.14), A.darken(bg, 0.1) }
				local tone = tones[S.hash(row + 2, i) % 4 + 1]
				if not (row == 1 and i > 7) then
					c:rect(x, y - tall, 9, tall, INK); c:rect(x + 1, y - tall + 1, 7, tall - 1, tone)
					c:vline(x + 1, y - tall + 1, tall - 1, A.lighten(tone, 0.18))
					c:rect(x + 3, y - tall + 5, 3, 7, A.mix(H("e8e4d8"), bg2, 0.5))
				end
			end
			c:rect(500, y, 118, 4, A.lighten(bg, 0.12)); c:hline(500, y, 118, A.lighten(bg, 0.3))
			c:hline(500, y + 4, 118, A.darken(bg2, 0.35))
		end
		-- a clock and a chart
		S.obj(c, 456, 88, 27, 27, function(o)
			o:disc(13, 13, 13, A.lighten(bg, 0.18)); o:disc(13, 13, 11, A.mix(H("e8e4d8"), bg2, 0.35))
			o:vline(13, 5, 9, INK); o:hline(13, 13, 7, INK)
			for _, p in ipairs({ { 13, 3 }, { 23, 13 }, { 13, 23 }, { 3, 13 } }) do o:px(p[1], p[2], INK) end
		end)
		S.obj(c, 146, 100, 56, 44, function(o)
			o:rect(0, 0, 56, 44, A.mix(H("e8e4d8"), bg2, 0.55))
			o:vline(6, 6, 32, A.darken(bg, 0.2)); o:hline(6, 37, 44, A.darken(bg, 0.2))
			for i = 0, 4 do o:rect(11 + i * 8, 14 + i * 5, 5, 23 - i * 5, A.mix(accent2, bg2, 0.3)) end
			o:line(10, 10, 48, 33, A.mix(accent, bg2, 0.2))
		end)
		-- a soft light over the desk
		S.glow(c, 320, 190, 190, 130, string.format("%02x%02x%02x", app.pixelColor.rgbaR(accent),
			app.pixelColor.rgbaG(accent), app.pixelColor.rgbaB(accent)), 0.1, 4)
		c:on("color")
		-- skirting, floor and the strip under it
		c:rect(0, 262, 640, 8, A.darken(bg2, 0.2)); c:hline(0, 262, 640, A.lighten(bg, 0.12))
		S.wood(c, 0, 270, 640, 36, bg, 9)
		c:hline(0, 270, 640, accent); c:hline(0, 271, 640, A.mix(accent, bg, 0.55))
		c:rect(0, 306, 640, 54, bg2)
		S.grain(c, 0, 308, 640, 52, bg2, 0.06, 14)
		c:hline(0, 306, 640, A.darken(bg2, 0.4))
	end
end)

-- ---------------------------------------------------------------- promotion, 640x360

A.sprite("screens/promotion", { w = 640, h = 360, groups = THEMES }, function(s)
	for _, theme in ipairs(THEMES) do
		local c = s:canvas { group = theme }
		local bg, bg2 = A.ui(theme, "bg"), A.ui(theme, "bg2")
		local accent, accent2 = A.ui(theme, "accent"), A.ui(theme, "accent2")
		U.gradient(c, 0, 0, 640, 256, { A.darken(bg2, 0.2), bg2, bg2, A.mix(bg2, bg, 0.7) })
		for i = 0, 70 do   -- tiny stars of the show
			local x, y = S.hash(i, 11) % 640, S.hash(23, i) % 240
			c:px(x, y, A.mix(bg2, i % 3 == 0 and accent or accent2, 0.5))
			if i % 9 == 0 then
				c:px(x - 1, y, A.mix(bg2, accent, 0.25)); c:px(x + 1, y, A.mix(bg2, accent, 0.25))
				c:px(x, y - 1, A.mix(bg2, accent, 0.25)); c:px(x, y + 1, A.mix(bg2, accent, 0.25))
			end
		end
		-- the stage: boards, a bright edge and footlights
		S.wood(c, 0, 256, 640, 104, A.mix(bg, accent2, 0.1), 13)
		c:rect(0, 254, 640, 2, accent); c:rect(0, 256, 640, 2, A.mix(accent, bg2, 0.55))
		c:rect(0, 316, 640, 44, bg2); c:rect(0, 314, 640, 2, A.mix(accent, bg2, 0.5))
		S.grain(c, 0, 318, 640, 42, bg2, 0.06, 14)
		for x = 14, 626, 36 do
			S.obj(c, x - 4, 317, 9, 4, function(o)
				o:rect(1, 0, 7, 4, A.darken(bg, 0.1)); o:rect(2, 0, 5, 2, accent); o:px(3, 0, H("ffffff"))
			end)
		end
		-- velvet curtains at both sides
		local velvet = A.mix(H("7c1030"), bg, 0.35)
		for _, side in ipairs({ 0, 1 }) do
			for y = 0, 255 do
				local wide = y < 150 and 22 - y // 16 or y < 166 and 9 or 9 + (y - 166) // 7
				for i = 0, wide - 1 do
					local fold = (i + (y // 40) % 2) % 7
					local tone = fold < 2 and A.lighten(velvet, 0.14) or fold > 4 and A.darken(velvet, 0.35) or velvet
					if i == wide - 1 then tone = A.darken(velvet, 0.55) end
					c:px(side == 0 and i or 639 - i, y, tone)
				end
			end
			local x = side == 0 and 0 or 628
			c:rect(x, 154, 12, 5, H("e0b050")); c:hline(x, 154, 12, H("fff0a8")); c:hline(x, 158, 12, H("8a6420"))
		end
	end
end)

-- One ray behind the title: the game turns it and tints it. Starts at its origin.
A.sprite("screens/promotion_ray", { w = 462, h = 76 }, function(s)
	s:origin(0, 0)
	s:tint()
	local c = s:canvas(1)
	c:poly({ 0, 0, 461, 0, 455, 74 }, H("ffffff"))
	c:on("shade"):poly({ 90, 3, 461, 0, 460, 12 }, S.a("ffffff", 0.7))
	c:poly({ 90, 13, 456, 62, 455, 74 }, S.a("ffffff", 0.7))
end)

-- The round podium under the hero, its top-left corner at (4, 244).
A.sprite("screens/promotion_stage", { w = 96, h = 20 }, function(s)
	local c = s:canvas(1)
	c:ellipse(48, 12, 46, 8, S.a("000000", 0.35))
	S.obj(c, 10, 1, 76, 15, function(o)
		o:ellipse(38, 8, 38, 7, H("8a6420"))
		o:rect(0, 6, 76, 2, H("8a6420"))
		o:ellipse(38, 6, 37, 6, H("e0b050"))
		o:ellipse(38, 6, 32, 4, H("a01c34"))
		o:ellipse(36, 5, 22, 2, H("c4304a"))
		for x = 8, 68, 10 do o:px(x, 11 + (x > 14 and x < 62 and 2 or 0), H("fff2a0")) end
	end)
end)

-- ---------------------------------------------------------------- the boss's desk

A.sprite("screens/desk", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, 640, 360, H("150b22"))
	for y = 3, 359, 23 do
		c:hline(0, y, 640, H("100819")); c:hline(0, y + 1, 640, H("1c102e"))
		for i = 0, 22 do
			local x = (S.hash(i, y) * 3 + i * 31) % 640
			c:hline(x, y + 5 + S.hash(y, i) % 14, 8 + S.hash(i * 5, y) % 26, i % 2 == 0 and H("1a0e2a") or H("110920"))
		end
	end
	for i = 0, 8 do   -- the pink glow of the blinds on the lower half
		c:rect(0, 200 + i * 18, 640, 1 + i // 3, S.a("ff4c8c", 0.05 + i * 0.008))
	end
	-- the leather pad under everything
	for _, line in ipairs({ { 4, "2c1844" }, { 6, "0c0614" } }) do c:frame(line[1], 30, 640 - line[1] * 2, 326, H(line[2])) end
	-- a coffee ring
	for a = 0, 119 do
		local t = a / 120 * math.pi * 2
		if a % 17 > 2 then c:px(math.floor(76 + math.cos(t) * 17), math.floor(318 + math.sin(t) * 15), H("3a1c34")) end
	end
	-- a mug of coffee seen from above
	S.obj(c, 26, 296, 44, 34, function(o)
		o:disc(16, 16, 16, H("c4304a")); o:disc(15, 15, 14, H("e8586c")); o:disc(16, 16, 12, H("8c1c30"))
		o:disc(16, 17, 11, H("3a1c10")); o:disc(13, 14, 4, H("6a3a1c")); o:hline(10, 12, 4, H("a86a3c"))
		o:rect(31, 11, 10, 11, H("c4304a")); o:rect(32, 14, 6, 5, H("150b22")); o:hline(31, 11, 10, H("e8586c"))
	end)
	-- two folders and loose sheets
	S.obj(c, 548, 296, 80, 56, function(o)
		o:poly({ 6, 8, 70, 2, 76, 46, 12, 54 }, H("3c6a8c")); o:line(7, 9, 69, 3, H("6a9cbc"))
		o:poly({ 2, 14, 64, 14, 64, 55, 2, 55 }, H("c89a48")); o:hline(2, 14, 62, H("ecc87c"))
		o:rect(8, 8, 22, 6, H("c89a48")); o:rect(58, 16, 6, 39, H("a07830"))
		o:rect(12, 24, 38, 18, H("efe8cf")); o:hline(16, 28, 28, H("7a6a8c")); o:hline(16, 32, 22, H("7a6a8c"))
		o:hline(16, 36, 30, H("7a6a8c")); o:rect(38, 40, 10, 6, H("b8243c"))
	end)
	-- a fountain pen and a pencil
	S.obj(c, 20, 168, 12, 92, function(o)
		o:poly({ 6, 0, 11, 2, 5, 74, 0, 73 }, H("20202c")); o:line(7, 4, 2, 70, H("5a5a78"))
		o:poly({ 5, 20, 10, 20, 9, 25, 4, 24 }, H("e0b050"))
		o:poly({ 0, 74, 5, 75, 1, 88 }, H("e0b050")); o:vline(2, 76, 8, H("8a6420"))
	end)
	S.obj(c, 623, 120, 14, 96, function(o)
		o:poly({ 0, 4, 6, 2, 13, 82, 7, 84 }, H("e8b020")); o:line(2, 6, 9, 82, H("ffe070"))
		o:poly({ 7, 84, 13, 82, 12, 94 }, H("e8c8a0")); o:rect(11, 91, 2, 3, H("20202c"))
		o:poly({ 0, 4, 6, 2, 5, 0, 0, 0 }, H("e86a8c"))
	end)
	-- a green banker's lamp in the corner
	S.glow(c, 52, 30, 62, 40, "ffe29a", 0.14, 4)
	S.obj(c, 24, 6, 56, 38, function(o)
		o:poly({ 6, 3, 46, 3, 54, 18, 0, 18 }, H("1f7a52")); o:hline(7, 4, 38, H("6ad8a0"))
		o:line(6, 4, 1, 17, H("4fc08a")); o:rect(0, 16, 55, 3, H("14503a")); o:rect(8, 19, 39, 2, H("fff0c0"))
		o:rect(25, 21, 4, 11, H("e0b050")); o:vline(25, 21, 11, H("fff0a8"))
		o:rect(14, 31, 27, 5, H("c89a48")); o:hline(14, 31, 27, H("fff0a8"))
	end)
	-- a black telephone
	S.obj(c, 556, 8, 62, 40, function(o)
		o:poly({ 8, 12, 52, 12, 60, 38, 0, 38 }, H("24202e")); o:hline(9, 13, 42, H("5a5470"))
		o:rect(4, 3, 52, 8, H("2c2838")); o:rect(0, 1, 14, 13, H("2c2838")); o:rect(46, 1, 14, 13, H("2c2838"))
		o:hline(6, 4, 46, H("6a6484")); o:hline(1, 2, 12, H("6a6484")); o:hline(47, 2, 12, H("6a6484"))
		o:disc(30, 25, 10, H("c8c4d4")); o:disc(30, 25, 4, H("e0b050"))
		for i = 0, 7 do
			local t = i / 8 * math.pi * 2
			o:rect(math.floor(30 + math.cos(t) * 7), math.floor(25 + math.sin(t) * 7), 2, 2, H("24202e"))
		end
	end)
	-- paper clips
	for _, p in ipairs({ { 96, 282 }, { 546, 262 }, { 84, 120 }, { 112, 342 } }) do
		c:frame(p[1], p[2], 5, 11, H("8d86ab")); c:vline(p[1] + 2, p[2] + 2, 7, H("8d86ab")); c:px(p[1], p[2] + 10, H("150b22"))
	end
end)

-- The light over the letter or the wheel (effect "lights"), centred on its origin.
A.sprite("screens/desk_light", { w = 380, h = 380 }, function(s)
	s:origin(190, 190)
	local c = s:canvas(1)
	for ring = 0, 4 do c:disc(190, 190, 189 - ring * 30, nil) end
	for y = 0, 379 do
		for x = 0, 379 do
			local d = math.sqrt((x - 190) ^ 2 + (y - 190) ^ 2)
			local level = math.min(5, math.floor((190 - d) / 30 + 1 + (U.threshold(x, y) - 0.5) * 0.5))
			if d < 190 and level > 0 then c:px(x, y, S.a("9959cc", 1 - (1 - 0.035) ^ level)) end
		end
	end
end)

-- The red glow round the wheel (effect "lights"), centred on its origin.
A.sprite("screens/wheel_glow", { w = 246, h = 246 }, function(s)
	s:origin(123, 123)
	local c = s:canvas(1)
	for y = 0, 245 do
		for x = 0, 245 do
			local d = math.sqrt((x + 0.5 - 123) ^ 2 + (y + 0.5 - 123) ^ 2)
			local level = 0
			for ring = 0, 3 do
				if d <= 122 - ring * 4 then level = level + 1 end
			end
			if level > 0 then c:px(x, y, S.a("ff667f", 1 - (1 - 0.045) ^ level)) end
		end
	end
end)

A.done()
