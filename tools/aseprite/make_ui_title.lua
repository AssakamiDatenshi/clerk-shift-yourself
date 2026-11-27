-- The living background of the main menu (scripts/title_backdrop.gd): the sky with the far
-- city, the road, the office block, the lit window of the hero (back and front layer) and
-- the small things the game moves or switches: stars, windows, lamps, car lights.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local H = A.hex
local WHITE = A.color("pure_white")
local floor, sqrt = math.floor, math.sqrt
local HORIZON = 292

local function a(hex, alpha) return A.alpha(H(hex), alpha) end

-- ---------------------------------------------------------------- sky and far city

A.sprite("ui/title_back", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	local bands = { "#0b0624", "#11082f", "#190b3d", "#260e4c", "#3a1159", "#551463", "#771a6a", "#9c2570",
		"#c43a72", "#e65c72" }
	local high = HORIZON / #bands
	for y = 0, 359 do
		local t = y / high
		local band = math.min(#bands, floor(t) + 1)
		local part = t - floor(t)
		for x = 0, 639 do
			local color = H(bands[band])
			-- the last rows of a band dissolve into the next one
			if band < #bands and part > 0.62 and (part - 0.62) / 0.38 > U.threshold(x, y) then
				color = H(bands[band + 1])
			end
			c:px(x, y, color)
		end
	end
	-- thin clouds lit from below
	for _, cloud in ipairs({ { 40, 118, 90 }, { 66, 123, 60 }, { 404, 74, 110 }, { 436, 79, 54 },
			{ 250, 152, 76 }, { 520, 168, 96 } }) do
		local x, y, w = table.unpack(cloud)
		U.over(c, x, y, w, 1, a("#ff6fae", 0.16))
		U.over(c, x + 8, y - 1, w - 22, 1, a("#ff9ac8", 0.10))
		U.over(c, x + 14, y + 1, w - 20, 1, a("#3a0f55", 0.35))
	end
	-- the moon with its halo
	for y = 22, 66 do
		for x = 566, 610 do
			local d = sqrt((x - 588) ^ 2 + (y - 44) ^ 2)
			if d <= 21.4 then U.over(c, x, y, 1, 1, a("#ffd9f0", d <= 17.4 and 0.17 or 0.08)) end
		end
	end
	c:disc(588, 44, 12, H("#ffeefa"))
	c:disc(590, 47, 8, H("#f6d8ee"))
	c:disc(581, 39, 10, H("#150a35"))
	c:px(592, 50, H("#d8b4d8"))
	c:rect(595, 42, 2, 2, H("#e4c2e2"))
	c:px(589, 53, H("#d8b4d8"))
	-- the striped sun of the posters, half behind the city
	local sx, sy = 170, 250
	for y = sy - 72, sy + 10 do
		for x = sx - 76, sx + 76 do
			local d = sqrt((x - sx) ^ 2 + (y - sy) ^ 2)
			if d > 66 and d < 76 and U.threshold(x, y) < (76 - d) / 22 then c:px(x, y, H("#ff5c84")) end
		end
	end
	for row = 0, 32 do
		local y = sy - 66 + row * 2
		local half = floor(sqrt(math.max(0, 66 * 66 - (y - sy) ^ 2)))
		if not (row > 14 and row % 5 < (row - 12) // 7) then
			local color = A.mix(H("#ffe36b"), H("#ff3e86"), row / 33)
			c:rect(sx - half, y, half * 2, 2, color)
			c:rect(sx - half, y, half * 2, 1, A.lighten(color, 0.12))
		end
	end
	-- far towers
	for i = 0, 20 do
		local h = 34 + (i * 41) % 62
		local x = i * 32 - 6
		c:rect(x, HORIZON - h, 28, h, H("#35134f"))
		c:hline(x, HORIZON - h, 28, H("#5a2270"))
		c:vline(x, HORIZON - h + 1, h - 1, H("#43185c"))
		c:vline(x + 27, HORIZON - h + 1, h - 1, H("#280d3e"))
		if i % 4 == 2 then
			c:rect(x + 8, HORIZON - h - 5, 12, 5, H("#35134f"))
			c:hline(x + 8, HORIZON - h - 5, 12, H("#5a2270"))
		end
		for w = 0, 5 do
			if (i * 5 + w * 3) % 4 == 0 then
				local wx, wy = i * 32 + (w % 2) * 10, HORIZON - h + 6 + (w // 2) * 11
				U.over(c, wx, wy, 3, 3, a("#ffb86b", 0.55))
				U.over(c, wx, wy, 1, 1, a("#ffe0a8", 0.5))
			end
		end
	end
	-- near towers; their windows and mast lamps are switched by the game
	for i = 0, 11 do
		local h = 38 + (i * 59) % 80
		local x, y = i * 56 - 8, HORIZON - h
		c:rect(x, y, 46, h, H("#150a2c"))
		c:rect(x, y, 46, 2, H("#56277a"))
		c:hline(x, y, 46, H("#7a3a9c"))
		c:vline(x, y + 2, h - 2, H("#2a1248"))
		c:vline(x + 45, y + 2, h - 2, H("#0c051c"))
		for row = 0, (h - 8) // 12 - 1 do
			c:hline(x + 2, y + 17 + row * 12, 42, H("#1d0e3a"))
			for column = 0, 3 do
				c:hline(x + 4 + column * 10, y + 14 + row * 12, 7, H("#2c1650"))
			end
		end
		if i % 3 == 1 then
			c:rect(x + 22, y - 14, 2, 14, H("#150a2c"))
			c:vline(x + 22, y - 14, 14, H("#2a1248"))
			c:hline(x + 19, y - 8, 8, H("#150a2c"))
			c:rect(x + 18, y - 3, 10, 3, H("#1d0e3a"))
		elseif i % 3 == 2 then
			c:rect(x + 8, y - 4, 14, 4, H("#150a2c"))
			c:hline(x + 8, y - 4, 14, H("#56277a"))
		end
	end
end)

A.sprite("ui/title_star", { w = 3, h = 3, frames = 2 }, function(s)
	s:origin(1, 1)
	s:canvas(1):px(1, 1, WHITE)
	local c = s:canvas(2)
	c:px(1, 1, WHITE)
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		c:px(1 + d[1], 1 + d[2], A.rgb(255, 220, 245, 90))
	end
end)

-- a window of a near tower: dark, warm, cold
A.sprite("ui/title_window", { w = 5, h = 6, frames = 3 }, function(s)
	for frame, hex in ipairs({ "#2a1650", "#ffd166", "#6fe6ff" }) do
		local c = s:canvas(frame)
		local color = H(hex)
		c:rect(0, 0, 5, 6, color)
		c:hline(0, 0, 5, A.lighten(color, frame == 1 and 0.08 or 0.45))
		c:hline(0, 5, 5, A.darken(color, 0.3))
		c:vline(2, 1, 4, A.darken(color, frame == 1 and 0.2 or 0.18))
	end
end)

A.sprite("ui/title_lamp", { w = 4, h = 3 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, 4, 3, H("#ff3048"))
	c:hline(1, 0, 2, H("#ffb0b8"))
	c:px(0, 2, H("#a01028"))
	c:px(3, 2, H("#a01028"))
end)

-- ---------------------------------------------------------------- the road, from y 292

A.sprite("ui/title_road", { w = 640, h = 68 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, 640, 68, H("#0a0616"))
	c:rect(0, 0, 640, 2, H("#ff3ea5"))
	c:hline(0, 0, 640, H("#ff86c8"))
	U.over(c, 0, 2, 640, 2, a("#ff3ea5", 0.3))
	for x = 0, 639 do U.over(c, x, 4 + x % 2, 1, 1, a("#ff3ea5", 0.14)) end
	c:hline(0, 7, 640, H("#1a1030"))
	c:hline(0, 29, 640, H("#140c26"))
	c:hline(0, 30, 640, H("#2a1a4a"))
	-- wet asphalt: short reflections of the city and grain
	for i = 0, 63 do
		local x, y = (i * 97) % 636, 6 + (i * 29) % 44
		local tone = ({ "#35205c", "#4a1c52", "#1c2c54" })[i % 3 + 1]
		c:hline(x, y, 3 + i % 5, H(tone))
	end
	for i = 0, 220 do c:px((i * 211) % 640, 5 + (i * 67) % 62, H("#150e26")) end
end)

A.sprite("ui/title_dash", { w = 24, h = 1 }, function(s)
	local c = s:canvas(1)
	c:hline(0, 0, 24, H("#4a2c78"))
	c:hline(2, 0, 20, H("#5c3a90"))
end)

-- the lights of a passing car with their trail: frame 1 drives right, frame 2 left
A.sprite("ui/title_light", { w = 34, h = 2, frames = 2 }, function(s)
	for frame, hex in ipairs({ "#ff4458", "#fff0b8" }) do
		local c = s:canvas(frame)
		local color = H(hex)
		for i = 0, 29 do
			local strength = 0.06 + 0.34 * (1 - i / 29)
			local x = frame == 1 and 29 - i or 4 + i
			c:px(x, 0, A.alpha(color, strength))
		end
		local head = frame == 1 and 30 or 0
		c:rect(head, 0, 4, 2, color)
		c:hline(head + 1, 0, 2, A.lighten(color, 0.55))
	end
end)

-- ---------------------------------------------------------------- the office block

-- 270x192; the origin is the top left corner of the body (362,104 on the screen)
A.sprite("ui/title_block", { w = 270, h = 192 }, function(s)
	s:origin(4, 2)
	local c = s:canvas(1)
	c:shift(4, 2, function()
		local w, h = 262, HORIZON - 104
		c:rect(-2, -2, w + 4, h + 4, H("#08041a"))
		c:rect(0, 0, w, h, H("#2b2450"))
		-- piers between the windows
		for column = 0, 9 do
			local x = 4 + column * 28
			c:vline(x, 8, h - 8, H("#362d62"))
			c:vline(x + 1, 8, h - 8, H("#322a5a"))
			c:vline(x + 2, 8, h - 8, H("#221c42"))
		end
		for y = 36, h - 6, 12 do c:hline(0, y, w, H("#251f46")) end
		c:vline(0, 8, h - 8, H("#42386e"))
		c:vline(w - 1, 8, h - 8, H("#1a1434"))
		-- the roof and its ledge
		c:rect(0, 0, w, 5, H("#6f5aa8"))
		c:hline(0, 0, w, H("#a48ad8"))
		c:rect(-4, 5, w + 8, 3, H("#463a7a"))
		c:hline(-4, 5, w + 8, H("#5c4c96"))
		c:hline(-2, 8, w + 4, H("#150f2c"))
		for x = 2, w - 6, 8 do c:rect(x, 8, 3, 2, H("#463a7a")) end
		for column = 0, 8 do
			for row = 0, 1 do
				local x, y = 10 + column * 28, 12 + row * 148
				c:rect(x - 1, y - 1, 20, 18, H("#120c28"))
				c:hline(x - 2, y + 17, 22, H("#6f5aa8"))
				c:hline(x - 1, y + 18, 20, H("#150f2c"))
				c:hline(x - 1, y - 3, 20, H("#463a7a"))
			end
		end
	end)
end)

-- a window of the block (20x18): dark, lit, somebody works late
A.sprite("ui/title_pane", { w = 20, h = 18, frames = 3 }, function(s)
	for frame = 1, 3 do
		local c = s:canvas(frame)
		c:rect(0, 0, 20, 18, H("#120c28"))
		local glass = frame == 1 and H("#44396c") or H("#ffcf7a")
		c:rect(1, 1, 18, 16, glass)
		c:hline(1, 1, 18, A.lighten(glass, frame == 1 and 0.12 or 0.4))
		if frame == 1 then
			c:line(3, 12, 8, 3, H("#554a80"))
			c:line(12, 14, 17, 6, H("#4d4276"))
		else
			c:rect(1, 12, 18, 5, H("#f2b45c"))
			for y = 3, 9, 3 do c:hline(1, y, 18, H("#ffe0a0")) end
		end
		if frame == 3 then
			local body = H("#4a2c3c")
			c:rect(3, 9, 6, 8, body)
			c:rect(4, 5, 4, 4, body)
			c:hline(4, 4, 3, body)
			c:rect(2, 11, 8, 6, body)
			c:rect(11, 12, 5, 4, A.darken(body, 0.2))
			c:hline(12, 13, 3, H("#9ae4ff"))
		end
		c:rect(9, 1, 2, 16, H("#120c28"))
	end
end)

-- ---------------------------------------------------------------- the window of the hero

-- both layers are 242x131; the origin is the top left of the room (380,142 on the screen)
local RW, RH = 224, 118

A.sprite("ui/title_room", { w = 242, h = 131 }, function(s)
	s:origin(9, 5)
	local c = s:canvas(1)
	c:shift(9, 5, function()
		c:rect(-5, -5, RW + 10, RH + 10, H("#08041a"))
		c:rect(-3, -3, RW + 6, RH + 6, H("#ffcf7a"))
		c:hline(-3, -3, RW + 6, H("#ffeabc"))
		c:hline(-3, RH + 2, RW + 6, H("#c8903c"))
		c:frame(-1, -1, RW + 2, RH + 2, H("#8a5c28"))
		local upper, lower = H("#8d9a78"), H("#7d8a6c")
		c:rect(0, 0, RW, RH, lower)
		c:rect(0, 0, RW, 62, upper)
		-- wallpaper and the panelling below it
		for x = 5, RW - 1, 9 do
			c:vline(x, 0, 62, H("#899673"))
		end
		c:hline(0, 62, RW, H("#a4b08e"))
		c:hline(0, 63, RW, H("#5c6a4c"))
		for x = 14, RW - 1, 28 do
			c:vline(x, 66, RH - 66, H("#6c795c"))
			c:vline(x + 1, 66, RH - 66, H("#8a9778"))
		end
		c:rect(0, 0, RW, 2, H("#6c795c"))
		-- the cone of the lamp
		for i = 0, 7 do
			local x, y, w = 128 - i * 7, 8 + i * 9, 40 + i * 14
			c:on("light"):rect(x, y, math.min(w, RW - x), 9, a("#fff0b0", 0.075))
			c:dither(x - 2, y, 2, 9, a("#fff0b0", 0.075), 0)
		end
		c:on("color")
		-- shelves with binders
		for shelf = 0, 1 do
			local y = 26 + shelf * 24
			for i = 0, 8 do
				local tone = H(({ "#c3ddc2", "#8faf93", "#c6c997", "#7f968a" })[(i + shelf * 2) % 4 + 1])
				local tall = 14 + (i * 3 + shelf) % 5
				local x = 8 + i * 7
				c:rect(x, y - tall, 6, tall, tone)
				c:vline(x, y - tall, tall, A.lighten(tone, 0.3))
				c:vline(x + 5, y - tall, tall, A.darken(tone, 0.35))
				c:hline(x + 1, y - tall, 4, A.lighten(tone, 0.45))
				c:rect(x + 2, y - tall + 3, 2, 4, H("#f0f2e0"))
				c:px(x + 2, y - 4, A.darken(tone, 0.5))
				c:px(x + 3, y - 4, A.darken(tone, 0.5))
			end
			c:rect(5, y, 70, 3, H("#4c5a40"))
			c:hline(5, y, 70, H("#6c7c58"))
			U.over(c, 6, y + 3, 69, 1, a("#1c2414", 0.35))
			for _, x in ipairs({ 9, 68 }) do c:rect(x, y + 3, 2, 3, H("#4c5a40")) end
		end
		-- the clock; its hands are drawn by the game
		c:disc(196, 24, 11, H("#33402c"))
		c:disc(196, 24, 9, H("#eef3e4"))
		c:disc(195, 23, 7, H("#f8fcf0"))
		for _, t in ipairs({ { 0, -7 }, { 0, 7 }, { -7, 0 }, { 7, 0 } }) do
			c:px(196 + t[1], 24 + t[2], H("#33402c"))
		end
		U.over(c, 190, 36, 13, 1, a("#1c2414", 0.3))
		-- the hanging lamp
		c:rect(150, 0, 3, 18, H("#33402c"))
		c:vline(150, 0, 18, H("#52624a"))
		c:poly({ 143, 15, 161, 15, 168, 24, 136, 24 }, H("#e6d66a"))
		c:hline(143, 15, 18, H("#fff4a8"))
		c:hline(137, 23, 30, H("#b8a03c"))
		c:line(143, 17, 139, 22, H("#fff4a8"))
		c:hline(144, 24, 16, H("#fffbe0"))
		c:frame(143, 14, 18, 1, H("#33402c"))
	end)
end)

A.sprite("ui/title_room_front", { w = 242, h = 131 }, function(s)
	s:origin(9, 5)
	local c = s:canvas(1)
	c:shift(9, 5, function()
		c:rect(0, RH - 4, RW, 4, H("#4c5a40"))
		c:hline(0, RH - 4, RW, H("#6c7c58"))
		-- a growing pile of paper
		for i = 0, 2 do
			local x, y = 18 + i % 2 * 3, RH - 12 - i * 6
			c:frame(x - 1, y - 1, 32, 7, H("#3a462e"))
			c:rect(x, y, 30, 5, H("#eef2e0"))
			c:hline(x, y, 30, H("#ffffff"))
			c:hline(x, y + 2, 30, H("#c8d2bc"))
			c:hline(x, y + 4, 30, H("#8a9985"))
			c:hline(x + 4, y + 1, 12, H("#aab6a0"))
		end
		-- the middle bar of the window, a reflection and the sill
		U.over(c, 111, 0, 2, RH, a("#2b2450", 0.55))
		U.over(c, 6, 4, 3, 50, a("#ffffff", 0.14))
		U.over(c, 11, 4, 1, 34, a("#ffffff", 0.10))
		c:rect(-9, RH + 3, RW + 18, 5, H("#6f5aa8"))
		c:hline(-9, RH + 3, RW + 18, H("#a48ad8"))
		c:hline(-9, RH + 7, RW + 18, H("#463a7a"))
	end)
end)

A.done()
