-- Cars of the eighties, facing right, wheels on the bottom row. Every make is made up: no
-- real names, badges or emblems. The hero's cars (96x48): car_breeze the chipped blue compact
-- (Yorimi Breeze), car_2 the used saloon (Falkenwerk Ritter), car_rossetti and car_castellan
-- the two wedges. car_1, the old rusty sedan, is no longer bought in the game. The
-- traffic (80x40): sedans, hatchbacks and vans, a taxi among them, each with its driver.
-- Output: art_src/street/car_*.aseprite and traffic_*.aseprite.
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")
local hex, mix, light, dark = A.hex, A.mix, A.lighten, A.darken
local a = A.alpha
local floor, sqrt = math.floor, math.sqrt

local INK = hex("#120c1a")
local CHROME = hex("#d5dbe6")
local CHROME_DARK = hex("#8a8ea8")
local DARK = hex("#2a2634")
local GLASS = hex("#8fd8ee")

local function white(al) return A.rgb(255, 255, 255, floor(al * 255 + 0.5)) end

--- Paints the pixels of the body colour in the rows y0..y1 anew.
local function band(c, y0, y1, from, to)
	for y = y0, y1 do
		for x = 0, c.w - 1 do
			if c:get(x, y, "color") == from then c:image("color"):drawPixel(x, y, to) end
		end
	end
end

--- Lights the upper edge of the body (every column's first body pixel).
local function top_light(c, color, from, to)
	for x = from, to do
		for y = 0, c.h - 1 do
			if c:get(x, y, "color") then
				c:px(x, y, color)
				break
			end
		end
	end
end

--- A window: sky at the top, darker towards the sill, slanted reflections.
local function window(c, points, tint, shines)
	local miny, maxy = 999, -999
	for i = 2, #points, 2 do
		miny = math.min(miny, points[i])
		maxy = math.max(maxy, points[i])
	end
	c:on("color"):poly(points, tint)
	local high, low = light(tint, 0.28), dark(tint, 0.3)
	band(c, miny, miny + 1, tint, high)
	local middle = floor((miny + maxy) / 2) + 1
	band(c, middle + 1, maxy, tint, low)
	for _, s in ipairs(shines or {}) do
		-- a stripe from (x, bottom) up and to the right
		for y = maxy - 1, miny + 1, -1 do
			local x = s[1] + (maxy - 1 - y)
			for d = 0, s[2] - 1 do
				if c:get(x + d, y, "color") then c:on("light"):px(x + d, y, white(0.6)):on("color") end
			end
		end
	end
end

--- The wheel arch: a dark hole down to the sill.
local function arch(c, cx, cy, r, floor_at)
	c:on("color")
	for y = cy - r, floor_at do
		for x = cx - r, cx + r do
			if (x - cx) ^ 2 + (y - cy) ^ 2 <= r * r + r * 0.8 then c:px(x, y, INK) end
		end
	end
end

--- A disc without the single pixels a plain one has at its four ends.
local function round_disc(c, cx, cy, r, color)
	for row = -r, r do
		local half = floor(sqrt((r + 0.35) ^ 2 - row * row))
		c:hline(cx - half, cy + row, half * 2 + 1, color)
	end
end

--- A tyre of radius r with its rim: style "cap", "alloy", "spoke" or "traffic".
local function wheel(c, cx, cy, r, style)
	c:on("color")
	round_disc(c, cx, cy, r, hex("#0e0b14"))
	round_disc(c, cx, cy, r - 1, hex("#221f2c"))
	-- the tread catches light on top, the sidewall has a ring
	c:on("light")
	for x = cx - r // 2, cx + r // 3 do c:px(x, cy - r + 1, white(0.16)) end
	c:px(cx - r + 2, cy - r // 2, white(0.12)):px(cx - r + 1, cy - r // 2 + 1, white(0.12))
	c:on("color")
	if style == "cap" then
		c:disc(cx, cy, 5, hex("#6a6878"))
		c:disc(cx, cy, 4, hex("#9a9cac"))
		c:disc(cx, cy, 2, CHROME)
		c:px(cx - 2, cy - 2, white(1)):px(cx - 1, cy - 3, CHROME)
		c:px(cx + 1, cy + 1, CHROME_DARK):px(cx, cy + 2, CHROME_DARK)
		for _, p in ipairs({ { 0, -3 }, { 3, 0 }, { 0, 3 }, { -3, 0 } }) do c:px(cx + p[1], cy + p[2], DARK) end
	elseif style == "alloy" then
		c:disc(cx, cy, 5, CHROME)
		c:disc(cx, cy, 4, hex("#b4bace"))
		for _, p in ipairs({ { -3, -1 }, { -2, -2 }, { -1, -3 }, { 3, -1 }, { 2, -2 }, { 1, -3 }, { -3, 1 }, { -2, 2 },
			{ -1, 3 }, { 3, 1 }, { 2, 2 }, { 1, 3 } }) do c:px(cx + p[1], cy + p[2], DARK) end
		c:disc(cx, cy, 1, CHROME):px(cx, cy, DARK)
		c:px(cx - 4, cy - 3, white(1)):px(cx - 3, cy - 4, white(1))
	elseif style == "spoke" then
		local big = r - 2
		c:disc(cx, cy, big, CHROME)
		c:disc(cx, cy, big - 1, DARK)
		for i = 0, 4 do
			local ang = -math.pi / 2 + i * math.pi * 2 / 5
			local ex, ey = cx + floor(math.cos(ang) * (big - 1) + 0.5), cy + floor(math.sin(ang) * (big - 1) + 0.5)
			c:line(cx, cy, ex, ey, CHROME)
			c:line(cx + (math.abs(ex - cx) > math.abs(ey - cy) and 0 or 1), cy + (math.abs(ex - cx) > math.abs(ey - cy) and 1 or 0),
				ex, ey, CHROME_DARK)
		end
		c:disc(cx, cy, 1, CHROME_DARK):px(cx, cy, CHROME)
		c:px(cx - big + 1, cy - big + 2, white(1))
	else
		c:disc(cx, cy, 3, CHROME_DARK)
		c:disc(cx, cy, 2, hex("#b8bccb"))
		c:px(cx, cy, DARK):px(cx - 1, cy - 1, white(1))
		for _, p in ipairs({ { 0, -2 }, { 2, 0 }, { 0, 2 }, { -2, 0 } }) do c:px(cx + p[1], cy + p[2], hex("#5a5868")) end
	end
end

local function handle(c, x, y)
	c:on("color"):hline(x, y, 4, CHROME):hline(x, y + 1, 4, a(INK, 0.55)):px(x, y, white(1))
end

local function car(name, w, h, draw)
	A.sprite("street/" .. name, { w = w, h = h }, function(s)
		s:origin(0, h)
		draw(s:canvas(1))
	end)
end

-- ------------------------------------------------------------------ the old rusty sedan (retired)

car("car_1", 96, 48, function(c)
	local body = hex("#a9a66a")
	c:on("color"):poly({ 3, 28, 5, 25, 25, 24, 30, 13, 32, 11, 61, 11, 63, 12, 71, 24, 89, 26, 93, 28, 93, 41, 3, 41 }, body)
	band(c, 24, 26, body, light(body, 0.14))
	band(c, 33, 36, body, dark(body, 0.12))
	band(c, 37, 41, body, dark(body, 0.3))
	top_light(c, light(body, 0.42), 4, 92)
	-- a door taken from another car
	c:rect(28, 26, 18, 7, hex("#8c9468")):rect(28, 33, 18, 4, hex("#767e58")):rect(28, 37, 18, 2, hex("#5c6446"))
	c:hline(28, 26, 18, hex("#a8b080"))
	-- windows with their frames
	c:poly({ 30, 14, 61, 14, 62, 15, 69, 25, 27, 25 }, dark(body, 0.45))
	window(c, { 32, 15, 44, 15, 44, 24, 28, 24 }, GLASS, { { 32, 3 }, { 38, 1 } })
	window(c, { 47, 15, 60, 15, 66, 24, 47, 24 }, GLASS, { { 50, 3 }, { 56, 1 } })
	c:vline(45, 14, 11, dark(body, 0.2)):vline(46, 14, 11, light(body, 0.15))
	c:line(40, 15, 40, 23, a(INK, 0.45))
	-- the head rests and the steering wheel behind the glass
	c:rect(35, 20, 3, 4, hex("#3a5a72")):rect(50, 20, 3, 4, hex("#3a5a72")):line(61, 20, 63, 23, hex("#2a3c50"))
	-- gaps of the doors, handles, chrome strip
	for _, x in ipairs({ 27, 46, 66 }) do c:vline(x, 26, 12, dark(body, 0.5)) c:vline(x + 1, 26, 12, a(white(1), 0.18)) end
	c:hline(4, 31, 88, hex("#b8bccb")):hline(4, 32, 88, dark(body, 0.35))
	handle(c, 39, 28)
	handle(c, 59, 28)
	-- the bonnet, the boot and a vent behind the rear window
	c:line(72, 25, 88, 27, dark(body, 0.25)):vline(25, 26, 5, dark(body, 0.25))
	for y = 17, 21, 2 do c:px(28, y + 3, dark(body, 0.5)) end
	-- rust eats the wings and the sills
	local rust, deep = hex("#8a4a24"), hex("#5c2c16")
	for _, r in ipairs({ { 7, 33, 6, 3 }, { 11, 31, 3, 2 }, { 80, 33, 5, 3 }, { 52, 35, 9, 2 }, { 55, 34, 3, 1 },
		{ 86, 27, 2, 2 }, { 31, 36, 4, 2 }, { 66, 37, 3, 2 }, { 74, 26, 2, 1 } }) do
		c:rect(r[1], r[2], r[3], r[4], rust)
		c:px(r[1] + 1, r[2] + r[4] - 1, deep):px(r[1] + r[3] - 1, r[2], hex("#c0702c")):px(r[1], r[2] + r[4], a(rust, 0.6))
	end
	c:vline(9, 36, 3, a(rust, 0.5)):vline(82, 36, 4, a(rust, 0.5))
	-- lamps and bumpers
	c:rect(3, 28, 3, 4, hex("#e23b34")):rect(3, 32, 3, 2, hex("#ff9a2c")):rect(3, 34, 3, 1, CHROME):px(3, 28, hex("#ff8a70"))
	c:rect(89, 28, 4, 4, hex("#fff4b0")):rect(90, 29, 2, 2, white(1)):vline(88, 27, 6, CHROME):hline(89, 32, 4, CHROME_DARK)
	c:rect(1, 36, 8, 2, CHROME):hline(1, 38, 8, CHROME_DARK):rect(87, 36, 8, 2, CHROME):hline(87, 38, 8, CHROME_DARK)
	c:rect(3, 35, 2, 4, DARK):rect(91, 35, 2, 4, DARK)
	c:rect(70, 21, 3, 2, DARK):px(71, 23, DARK):px(70, 21, CHROME)
	c:outline(INK)
	-- the roof rack with a suitcase, a bundle and rope
	c:on("color"):hline(31, 9, 31, DARK):vline(34, 9, 2, DARK):vline(46, 9, 2, DARK):vline(58, 9, 2, DARK)
	c:hline(31, 8, 2, CHROME_DARK):hline(60, 8, 2, CHROME_DARK)
	local case = hex("#8c5632")
	c:rect(36, 3, 13, 6, case):hline(36, 3, 13, light(case, 0.3)):hline(36, 8, 13, dark(case, 0.35)):vline(48, 3, 6, dark(case, 0.3))
	c:vline(39, 3, 6, hex("#5c341c")):vline(45, 3, 6, hex("#5c341c")):hline(40, 1, 5, hex("#5c341c")):vline(40, 2, 1, hex("#5c341c")):vline(44, 2, 1, hex("#5c341c"))
	c:px(37, 4, CHROME):px(47, 4, CHROME)
	local bag = hex("#4f7a72")
	c:rect(50, 5, 8, 4, bag):hline(51, 4, 6, light(bag, 0.25)):hline(50, 8, 8, dark(bag, 0.35))
	c:line(53, 4, 55, 8, hex("#d8c8a0")):px(50, 4, INK):px(57, 4, INK)
	c:on("outline"):frame(35, 2, 15, 8, a(INK, 0.9)):hline(51, 3, 6, INK):px(58, 4, INK):vline(58, 5, 4, INK)
	c:on("color"):line(68, 25, 66, 8, DARK):px(66, 7, CHROME)
	-- wheels, the exhaust hanging low
	arch(c, 20, 39, 10, 40)
	arch(c, 75, 39, 10, 40)
	wheel(c, 20, 39, 8, "cap")
	wheel(c, 75, 39, 8, "cap")
	c:rect(0, 41, 8, 2, hex("#6a6470")):hline(0, 41, 8, hex("#8d8698")):px(0, 42, INK)
	c:hline(32, 42, 32, INK):hline(33, 41, 30, hex("#201a2a"))
end)

-- ------------------------------------------------------------------ the chipped blue compact

-- A low, rounded four-door of the early nineties: a short low bonnet, a big glass house with
-- thin pillars, a short boot. Blue paint with a few white chips. No badge anywhere.
car("car_breeze", 96, 48, function(c)
	local body = hex("#3d78d4")
	c:on("color"):poly({ 3, 31, 4, 28, 7, 27, 22, 26, 29, 20, 32, 18, 35, 17, 54, 17, 57, 18, 59, 19, 68, 25,
		84, 27, 90, 29, 93, 31, 94, 34, 94, 41, 3, 41 }, body)
	band(c, 26, 28, body, light(body, 0.12))
	band(c, 34, 35, body, dark(body, 0.12))
	band(c, 36, 41, body, dark(body, 0.24))
	top_light(c, light(body, 0.5), 4, 93)
	-- the glass house: dark frame, two side windows, a small quarter light
	c:poly({ 24, 26, 30, 20, 33, 18, 54, 18, 57, 19, 66, 26 }, hex("#141c30"))
	window(c, { 34, 20, 45, 20, 45, 25, 29, 25 }, GLASS, { { 32, 3 }, { 38, 1 } })
	window(c, { 48, 20, 55, 20, 63, 25, 48, 25 }, GLASS, { { 51, 3 }, { 57, 1 } })
	window(c, { 27, 24, 29, 22, 30, 22, 30, 25, 26, 25 }, dark(GLASS, 0.15))
	c:rect(46, 19, 2, 7, hex("#1c2640"))
	c:rect(37, 22, 3, 3, hex("#32566e")):rect(51, 22, 3, 3, hex("#32566e")):line(59, 21, 61, 24, hex("#24404f"))
	c:hline(36, 17, 18, light(body, 0.6))
	-- the soft shoulder line, the rubber strip, the doors
	c:line(8, 28, 22, 27, light(body, 0.3)):line(69, 26, 84, 28, light(body, 0.3))
	c:hline(4, 32, 89, hex("#262a36")):hline(4, 33, 89, dark(body, 0.35))
	for _, x in ipairs({ 26, 47, 67 }) do c:vline(x, 27, 9, dark(body, 0.5)) c:vline(x + 1, 27, 9, white(0.14)) end
	handle(c, 40, 28)
	handle(c, 61, 28)
	-- the grey ends of the bumpers
	local grey = hex("#4a4e5e")
	c:rect(2, 35, 6, 5, grey):rect(88, 35, 7, 5, grey)
	c:hline(2, 35, 6, hex("#6a6e80")):hline(88, 35, 7, hex("#6a6e80"))
	-- slim wrap-round lamps
	c:rect(3, 29, 5, 2, hex("#e23b34")):hline(3, 29, 5, hex("#ff7a6a")):rect(3, 31, 5, 1, hex("#ff9a2c"))
	c:rect(88, 29, 5, 2, hex("#fff4c8")):hline(89, 29, 3, white(1)):rect(86, 29, 2, 2, hex("#ff9a2c"))
	c:rect(65, 22, 3, 2, DARK):px(65, 22, hex("#5a5870"))
	-- white chips in the paint
	local chip, rim = hex("#eef2f8"), hex("#b8c6dc")
	for _, p in ipairs({ { 13, 30, 2 }, { 36, 34, 1 }, { 41, 30, 2 }, { 58, 35, 1 }, { 78, 30, 2 }, { 90, 31, 1 },
		{ 74, 26, 1 }, { 18, 36, 1 } }) do
		c:hline(p[1], p[2], p[3], chip):px(p[1] + p[3], p[2], rim):px(p[1], p[2] + 1, rim)
	end
	c:outline(INK)
	arch(c, 20, 39, 10, 40)
	arch(c, 75, 39, 10, 40)
	wheel(c, 20, 39, 8, "cap")
	wheel(c, 75, 39, 8, "cap")
	c:hline(32, 42, 32, INK):hline(33, 41, 30, hex("#161224"))
	c:on("light"):hline(38, 17, 9, white(0.45)):hline(72, 26, 9, white(0.3)):on("color")
end)

-- ------------------------------------------------------------------ the used saloon

car("car_2", 96, 48, function(c)
	local body = hex("#33507e")
	c:on("color"):poly({ 2, 29, 4, 26, 7, 25, 22, 24, 33, 16, 35, 15, 57, 15, 60, 16, 72, 25, 88, 27, 92, 28, 94, 31, 94, 41, 2, 41 }, body)
	band(c, 24, 27, body, light(body, 0.1))
	band(c, 32, 34, body, dark(body, 0.14))
	top_light(c, light(body, 0.55), 3, 93)
	c:hline(5, 29, 84, light(body, 0.35)):hline(5, 30, 84, dark(body, 0.2))
	c:poly({ 34, 16, 58, 16, 70, 25, 24, 25 }, hex("#141c30"))
	window(c, { 35, 17, 45, 17, 45, 24, 26, 24 }, GLASS, { { 31, 3 }, { 37, 1 } })
	window(c, { 48, 17, 57, 17, 67, 24, 48, 24 }, GLASS, { { 51, 3 }, { 57, 1 } })
	c:rect(46, 16, 2, 9, hex("#1c2640")):vline(46, 16, 9, body)
	c:rect(36, 21, 3, 3, hex("#32566e")):rect(51, 21, 3, 3, hex("#32566e")):line(62, 20, 64, 23, hex("#24404f"))
	c:hline(25, 25, 45, CHROME):line(25, 24, 34, 17, a(CHROME, 0.9)):line(59, 17, 69, 24, a(CHROME, 0.9)):hline(36, 15, 21, light(body, 0.65))
	-- the lower cladding with a chrome strip
	local skirt = hex("#1e2a40")
	c:rect(2, 35, 92, 6, skirt):hline(2, 35, 92, hex("#4a5a7a")):hline(4, 36, 88, CHROME):hline(4, 37, 88, hex("#10182a"))
	for _, x in ipairs({ 27, 46, 68 }) do c:vline(x, 26, 9, dark(body, 0.5)) c:vline(x + 1, 26, 9, white(0.14)) end
	handle(c, 39, 28)
	handle(c, 61, 28)
	c:line(73, 26, 89, 28, dark(body, 0.2))
	-- long lamps and an indicator, twin exhaust
	c:rect(2, 29, 6, 4, hex("#e23b34")):hline(2, 31, 6, hex("#8c1620")):hline(2, 29, 6, hex("#ff7a6a")):vline(8, 29, 4, CHROME_DARK)
	c:rect(87, 30, 7, 3, hex("#fff4c8")):hline(88, 30, 5, white(1)):vline(87, 30, 3, CHROME):rect(84, 30, 2, 3, hex("#ff9a2c"))
	c:rect(93, 34, 2, 4, CHROME_DARK):rect(1, 35, 2, 4, CHROME_DARK)
	c:rect(70, 21, 4, 3, DARK):hline(70, 21, 4, hex("#5a5870")):px(71, 24, DARK)
	c:rect(12, 27, 3, 2, CHROME_DARK):px(13, 27, white(1))
	c:outline(INK)
	arch(c, 20, 39, 10, 40)
	arch(c, 75, 39, 10, 40)
	wheel(c, 20, 39, 8, "alloy")
	wheel(c, 75, 39, 8, "alloy")
	c:hline(0, 40, 6, hex("#6a6470")):hline(0, 41, 5, hex("#3a3442"))
	c:hline(32, 42, 32, INK):hline(33, 41, 30, hex("#161224"))
	c:on("light"):hline(38, 15, 8, white(0.45)):hline(76, 26, 8, white(0.3)):on("color")
end)

-- ------------------------------------------------------------------ the red wedge

car("car_rossetti", 96, 48, function(c)
	local body = hex("#e0182c")
	c:on("color"):poly({ 1, 28, 5, 25, 27, 25, 39, 19, 41, 18, 53, 18, 56, 19, 70, 28, 88, 31, 94, 35, 95, 37, 95, 42, 1, 42 }, body)
	band(c, 25, 27, body, light(body, 0.1))
	band(c, 34, 36, body, dark(body, 0.12))
	band(c, 37, 41, body, dark(body, 0.28))
	top_light(c, light(body, 0.5), 2, 93)
	c:poly({ 38, 20, 55, 20, 66, 28, 28, 28 }, hex("#3a0a14"))
	window(c, { 39, 21, 47, 21, 47, 28, 31, 28 }, dark(GLASS, 0.18), { { 35, 3 }, { 41, 1 } })
	window(c, { 50, 21, 54, 21, 64, 28, 50, 28 }, dark(GLASS, 0.18), { { 53, 2 } })
	c:rect(48, 21, 2, 7, dark(body, 0.2)):vline(48, 21, 7, light(body, 0.1))
	c:rect(40, 24, 3, 4, hex("#26424f")):line(58, 24, 60, 27, hex("#1c2c38"))
	-- a light line along the shoulder and over the nose
	c:hline(40, 19, 14, light(body, 0.65)):hline(3, 29, 24, light(body, 0.45))
	c:poly({ 66, 28, 88, 32, 88, 33, 66, 29 }, light(body, 0.5))
	c:line(56, 29, 87, 34, light(body, 0.18))
	-- the side strakes of the air intake
	c:poly({ 28, 29, 52, 29, 55, 37, 32, 37 }, dark(body, 0.3))
	for row = 0, 3 do
		c:hline(29 + row, 30 + row * 2, 24, hex("#4a040c")):hline(30 + row, 31 + row * 2, 24, light(body, 0.14))
	end
	c:vline(55, 29, 10, dark(body, 0.45)):vline(56, 29, 10, white(0.16))
	c:hline(57, 31, 4, hex("#3a0810")):px(57, 31, CHROME)
	c:rect(1, 39, 94, 3, DARK):hline(1, 39, 94, hex("#4a4458"))
	-- the black grille of the tail, the lamps and the pop-up light (no badge)
	c:rect(1, 30, 5, 6, DARK):rect(1, 31, 3, 2, hex("#ff5a3c")):rect(1, 33, 3, 1, hex("#ff9a2c")):hline(1, 35, 5, hex("#4a4458"))
	c:rect(86, 34, 8, 2, hex("#fff4c8")):hline(88, 34, 4, white(1)):rect(86, 36, 8, 1, hex("#ff9a2c"))
	c:hline(75, 31, 9, dark(body, 0.35))
	c:rect(60, 25, 4, 2, dark(body, 0.35)):px(60, 25, light(body, 0.3))
	-- slats of the engine cover
	for x = 9, 23, 4 do c:hline(x, 26, 3, dark(body, 0.45)) end
	c:outline(INK)
	arch(c, 20, 39, 10, 41)
	arch(c, 75, 39, 10, 41)
	wheel(c, 20, 39, 8, "spoke")
	wheel(c, 75, 39, 8, "spoke")
	c:hline(32, 43, 32, INK):hline(33, 42, 30, hex("#201a2a"))
	c:on("light"):hline(7, 26, 14, white(0.3)):hline(72, 30, 8, white(0.45)):px(42, 19, white(0.8)):px(43, 19, white(0.6)):on("color")
end)

-- ------------------------------------------------------------------ the yellow wedge

car("car_castellan", 96, 48, function(c)
	local body = hex("#ffc60a")
	c:on("color"):poly({ 3, 29, 22, 27, 27, 21, 38, 23, 41, 18, 52, 18, 54, 19, 75, 31, 95, 37, 95, 42, 3, 42 }, body)
	band(c, 28, 29, body, light(body, 0.12))
	band(c, 33, 35, body, dark(body, 0.09))
	band(c, 36, 41, body, dark(body, 0.22))
	top_light(c, light(body, 0.62), 4, 94)
	c:poly({ 41, 20, 52, 20, 66, 29, 35, 29 }, INK)
	window(c, { 42, 20, 51, 20, 63, 28, 37, 28 }, hex("#34607e"), { { 40, 3 }, { 46, 1 }, { 53, 2 } })
	c:line(51, 20, 47, 28, body):line(52, 21, 48, 28, dark(body, 0.2))
	c:rect(43, 25, 3, 3, hex("#1c3448"))
	c:poly({ 52, 18, 75, 31, 73, 31, 51, 19 }, light(body, 0.55))
	-- the scissor door, the air intake and the creases
	c:line(34, 29, 44, 39, dark(body, 0.45)):line(35, 29, 45, 39, light(body, 0.25))
	c:line(65, 29, 58, 39, dark(body, 0.45)):line(66, 29, 59, 39, light(body, 0.25))
	c:poly({ 24, 28, 34, 28, 31, 35, 26, 35 }, DARK)
	for y = 30, 34, 2 do c:hline(26, y, 6, hex("#5a5468")) end
	c:poly({ 27, 22, 37, 24, 36, 26, 25, 26 }, dark(body, 0.18))
	c:line(28, 23, 35, 25, dark(body, 0.4))
	c:hline(3, 31, 20, light(body, 0.45)):line(66, 32, 92, 37, light(body, 0.3))
	c:hline(50, 33, 5, dark(body, 0.5)):px(50, 33, CHROME)
	c:rect(3, 39, 92, 3, DARK):hline(3, 39, 92, hex("#4a4458"))
	c:rect(3, 32, 4, 4, hex("#e2202c")):hline(3, 32, 4, hex("#ff7a6a")):rect(3, 36, 5, 2, DARK)
	c:poly({ 82, 34, 90, 36, 89, 38, 82, 37 }, hex("#fff4c8"))
	c:hline(83, 35, 3, white(1)):rect(91, 38, 3, 1, hex("#ff9a2c"))
	c:rect(70, 33, 2, 2, DARK):px(70, 33, CHROME_DARK)
	c:outline(INK)
	-- the rear wing on its struts
	c:on("color"):poly({ 7, 19, 11, 19, 14, 29, 10, 29 }, DARK)
	c:line(8, 19, 11, 28, hex("#5a5468"))
	c:rect(1, 15, 19, 4, body):hline(1, 15, 19, light(body, 0.6)):hline(1, 18, 19, dark(body, 0.3))
	c:rect(1, 15, 3, 7, dark(body, 0.2)):vline(1, 15, 7, body)
	c:on("outline"):hline(1, 14, 19, INK):vline(0, 15, 7, INK):vline(20, 15, 4, INK):hline(4, 19, 3, INK):hline(12, 19, 8, INK)
		:hline(1, 22, 3, INK):line(6, 19, 9, 28, INK)
	-- angular arches
	c:on("color"):poly({ 7, 42, 11, 29, 29, 29, 33, 42 }, INK)
	c:poly({ 63, 42, 67, 29, 83, 29, 87, 42 }, INK)
	wheel(c, 20, 38, 9, "spoke")
	wheel(c, 75, 39, 8, "spoke")
	c:hline(33, 43, 30, INK):hline(34, 42, 28, hex("#201a2a"))
	c:on("light"):hline(55, 22, 3, white(0.5)):hline(43, 18, 7, white(0.5)):on("color")
end)

-- ------------------------------------------------------------------ the traffic

local function driver(c, x, y, shirt, hair, tall)
	local skin = hex("#c89878")
	c:rect(x, y + 1, 4, 4, skin):hline(x, y, 4, hair):vline(x, y + 1, tall and 4 or 2, hair)
	c:px(x + 3, y + 2, hex("#3a2430"))
	c:rect(x - 1, y + 5, 6, 3, shirt):px(x + 5, y + 6, hex("#2a2634")):px(x + 6, y + 5, hex("#2a2634"))
end

local function traffic(name, shape, color, options)
	car("traffic_" .. name, 80, 40, function(c)
		local body = hex(color)
		local glass = GLASS
		c:on("color")
		if shape == "sedan" then
			c:poly({ 2, 23, 4, 20, 6, 19, 18, 18, 26, 9, 28, 8, 49, 8, 51, 9, 62, 18, 74, 20, 77, 22, 78, 25, 78, 34, 2, 34 }, body)
		elseif shape == "hatch" then
			c:poly({ 5, 22, 8, 19, 11, 17, 16, 8, 18, 7, 48, 7, 50, 8, 61, 18, 72, 20, 75, 23, 75, 34, 5, 34 }, body)
		else
			c:poly({ 3, 6, 5, 4, 53, 4, 64, 7, 70, 17, 75, 19, 77, 22, 77, 34, 3, 34 }, body)
		end
		band(c, 18, 21, body, light(body, 0.1))
		band(c, 26, 28, body, dark(body, 0.12))
		band(c, 29, 33, body, dark(body, 0.3))
		top_light(c, light(body, 0.45), 3, 77)
		local frame = dark(body, 0.45)
		if shape == "sedan" then
			c:poly({ 27, 10, 50, 10, 60, 19, 19, 19 }, frame)
			window(c, { 28, 11, 37, 11, 37, 18, 21, 18 }, glass, { { 25, 2 }, { 30, 1 } })
			window(c, { 40, 11, 49, 11, 58, 18, 40, 18 }, glass, { { 43, 2 }, { 48, 1 } })
			c:rect(38, 10, 2, 9, dark(body, 0.15))
			driver(c, 46, 11, options.shirt, options.hair, options.long)
			c:hline(6, 22, 68, light(body, 0.34))
			c:vline(20, 20, 9, dark(body, 0.4)):vline(39, 20, 11, dark(body, 0.4)):vline(58, 20, 9, dark(body, 0.4))
		elseif shape == "hatch" then
			c:poly({ 18, 9, 49, 9, 59, 19, 13, 19 }, frame)
			window(c, { 19, 10, 32, 10, 32, 18, 14, 18 }, glass, { { 19, 2 }, { 24, 1 } })
			window(c, { 35, 10, 48, 10, 57, 18, 35, 18 }, glass, { { 38, 2 }, { 43, 1 } })
			c:rect(33, 9, 2, 10, dark(body, 0.15))
			driver(c, 43, 10, options.shirt, options.hair, options.long)
			c:hline(8, 22, 66, light(body, 0.34))
			c:vline(15, 20, 6, dark(body, 0.4)):vline(34, 20, 11, dark(body, 0.4)):vline(57, 20, 9, dark(body, 0.4))
		else
			c:poly({ 53, 7, 63, 8, 69, 19, 53, 19 }, frame)
			window(c, { 54, 8, 62, 9, 68, 18, 54, 18 }, glass, { { 57, 2 } })
			driver(c, 57, 10, options.shirt, options.hair, options.long)
			-- the sliding door and the painted stripes of the side
			c:rect(8, 11, 38, 9, light(body, 0.45)):hline(8, 11, 38, light(body, 0.62)):hline(8, 19, 38, dark(body, 0.15))
			c:hline(11, 14, 24, DARK):hline(11, 15, 24, DARK):hline(11, 17, 15, options.stripe):hline(38, 14, 5, options.stripe)
			c:poly({ 37, 17, 42, 12, 45, 12, 40, 17 }, options.stripe)
			c:vline(50, 6, 26, dark(body, 0.35)):vline(51, 6, 26, light(body, 0.2)):vline(5, 7, 25, dark(body, 0.2))
			c:hline(6, 7, 44, dark(body, 0.16)):hline(6, 8, 44, light(body, 0.16)):hline(6, 22, 68, light(body, 0.3))
		end
		c:hline(40, 24, 4, CHROME):hline(40, 25, 4, a(INK, 0.5))
		-- bumpers, lamps, an indicator
		c:hline(3, 30, 74, dark(body, 0.45)):rect(2, 31, 7, 2, CHROME):rect(71, 31, 8, 2, CHROME)
		c:hline(2, 33, 7, CHROME_DARK):hline(71, 33, 8, CHROME_DARK)
		local back = shape == "hatch" and 5 or 3
		c:rect(back, 23, 3, 5, hex("#e23b34")):px(back, 23, hex("#ff8a70")):hline(back, 27, 3, hex("#ff9a2c"))
		local front = shape == "hatch" and 71 or shape == "van" and 72 or 73
		c:rect(front, 24, 5 - (shape == "hatch" and 1 or 0), 4, hex("#fff6c0")):hline(front + 1, 24, 2, white(1))
		c:vline(front - 1, 24, 4, CHROME_DARK)
		local mirror = shape == "van" and 70 or shape == "hatch" and 60 or 61
		c:rect(mirror, 17, 3, 2, DARK):px(mirror + 1, 19, DARK)
		if options.extra then options.extra(c, body) end
		c:outline(INK)
		arch(c, 18, 32, 9, 33)
		arch(c, 61, 32, 9, 33)
		wheel(c, 18, 32, 7, "traffic")
		wheel(c, 61, 32, 7, "traffic")
		c:hline(28, 35, 24, INK):hline(29, 34, 22, hex("#201a2a"))
	end)
end

traffic("taxi", "sedan", "#f2c522", { shirt = hex("#4a5a8a"), hair = hex("#3b2618"), extra = function(c)
	c:on("color"):rect(33, 4, 12, 4, hex("#fff6d8")):hline(33, 4, 12, white(1)):hline(35, 6, 2, INK):hline(38, 6, 2, INK):hline(41, 6, 2, INK)
	c:on("outline"):frame(32, 3, 14, 5, INK):on("color")
	for i = 0, 13 do
		c:rect(11 + i * 4, 26 + (i % 2) * 2, 4, 2, DARK)
	end
end })

traffic("red", "hatch", "#c0343e", { shirt = hex("#e8e0d0"), hair = hex("#1c1c24"), extra = function(c, body)
	c:on("color"):hline(9, 26, 20, hex("#f4f0ff")):hline(40, 26, 14, hex("#f4f0ff")):vline(11, 20, 2, dark(body, 0.4))
end })

traffic("van", "van", "#7a5ab0", { shirt = hex("#2fae74"), hair = hex("#8d8d95"), stripe = hex("#ffd23f"), extra = function(c)
	c:on("color"):hline(12, 3, 30, DARK):vline(15, 3, 1, DARK):vline(39, 3, 1, DARK):hline(14, 2, 26, CHROME_DARK)
end })

traffic("green", "sedan", "#3f8a6a", { shirt = hex("#c0343e"), hair = hex("#6b4423"), long = true, extra = function(c)
	c:on("color"):hline(5, 27, 70, CHROME):line(8, 19, 5, 8, DARK):px(5, 7, CHROME)
end })

traffic("white", "hatch", "#d4d6e6", { shirt = hex("#3a7ac0"), hair = hex("#d6672f"), long = true, extra = function(c)
	-- a roof rack with skis
	c:on("color"):hline(19, 5, 28, DARK):vline(22, 6, 1, DARK):vline(43, 6, 1, DARK)
	c:hline(17, 3, 32, hex("#e63946")):hline(19, 4, 32, hex("#3a86ff")):px(49, 2, hex("#e63946")):px(51, 3, hex("#3a86ff"))
end })

traffic("black", "sedan", "#322e48", { shirt = hex("#9a9ab8"), hair = hex("#1c1c24"), extra = function(c)
	c:on("color"):hline(5, 27, 70, CHROME_DARK):hline(28, 8, 21, hex("#8a82b0")):rect(76, 27, 2, 3, hex("#ff9a2c"))
	c:hline(9, 17, 7, DARK):px(9, 16, DARK):px(15, 16, DARK)
end })

traffic("blue", "van", "#3a7ac0", { shirt = hex("#e07a2c"), hair = hex("#3b2618"), stripe = hex("#f4f4f8"), extra = function(c)
	c:on("color"):rect(10, 1, 36, 3, hex("#8c5632")):hline(10, 1, 36, hex("#b87c4c")):vline(18, 1, 3, DARK):vline(36, 1, 3, DARK)
	c:on("outline"):hline(10, 0, 36, INK):vline(9, 1, 3, INK):vline(46, 1, 3, INK):on("color")
end })

traffic("orange", "hatch", "#e07a2c", { shirt = hex("#7a5ab0"), hair = hex("#e8cf78"), extra = function(c)
	c:on("color"):rect(9, 28, 22, 2, DARK):hline(30, 26, 26, DARK):hline(30, 27, 26, hex("#ffd9a0"))
	-- a small spoiler over the rear window
	c:hline(12, 7, 8, DARK):hline(12, 8, 5, dark(hex("#e07a2c"), 0.3))
end })

A.done()
