-- The title screen (scripts/menu_backdrop.gd), back to front: the neon sky, drifting clouds,
-- the far city, two near buildings (the left one with the lit window of the hero, whose
-- silhouette is a sprite of its own), neon signs that flicker (frame 1 dark, frame 2 lit),
-- the road, and the desk in the foreground with its lamp, mug, papers and the dark edge of
-- the whole picture. The screen is 640x360; clouds and the far city repeat sideways.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local H = A.hex
local WHITE = A.color("pure_white")
local floor, sqrt, abs, max, min = math.floor, math.sqrt, math.abs, math.max, math.min

local function a(hex, alpha) return A.alpha(H(hex), alpha) end

-- a fixed scatter: the same picture every time
local function scatter(i, m) return (i * 7919 + 1237) % m end

-- ---------------------------------------------------------------- sky

A.sprite("ui/menu_sky", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	local bands = { "#070420", "#0c062c", "#12083a", "#1c0a49", "#2a0d57", "#3e1062", "#5a136b", "#7c1a6e",
		"#a32670", "#cf3c72", "#ef6274", "#ff8a6e" }
	local bottom = 268
	local high = bottom / #bands
	for y = 0, 359 do
		local t = min(y, bottom - 1) / high
		local band = min(#bands, floor(t) + 1)
		local part = t - floor(t)
		for x = 0, 639 do
			local color = H(bands[band])
			if band < #bands and part > 0.55 and (part - 0.55) / 0.45 > U.threshold(x, y) then
				color = H(bands[band + 1])
			end
			c:px(x, y, color)
		end
	end
	-- the thin crescent, high on the right
	for y = 20, 66 do
		for x = 556, 604 do
			local d = sqrt((x - 580) ^ 2 + (y - 42) ^ 2)
			if d <= 22 then U.over(c, x, y, 1, 1, a("#ffd9f0", d <= 17 and 0.14 or 0.06)) end
		end
	end
	c:disc(580, 42, 11, H("#fdeaf8"))
	c:disc(575, 38, 10, H("#12083a"))
	-- beams of searchlights, very faint
	for _, beam in ipairs({ { 214, 262, 168, 0 }, { 452, 262, 520, 0 } }) do
		for y = 0, beam[2] do
			local t = 1 - y / beam[2]
			local mid = floor(beam[1] + (beam[3] - beam[1]) * t)
			local half = floor(1 + 16 * t)
			for x = mid - half, mid + half do
				if U.threshold(x, y) < 0.5 then U.over(c, x, y, 1, 1, a("#b9a6ff", 0.045 * (1 - t * 0.7))) end
			end
		end
	end
end)

A.sprite("ui/menu_clouds", { w = 640, h = 150 }, function(s)
	local c = s:canvas(1)
	for i = 0, 15 do
		local x, y = scatter(i, 640), 8 + scatter(i * 3 + 1, 126)
		local w = 46 + scatter(i * 5 + 2, 90)
		local strength = 0.10 + (y / 150) * 0.16
		for dx = 0, w - 1 do
			local px = (x + dx) % 640
			local lift = (dx < 8 or dx > w - 9) and 0 or 1
			U.over(c, px, y, 1, 1, a("#ff6fae", strength))
			if lift == 1 then U.over(c, px, y - 1, 1, 1, a("#ffa4d0", strength * 0.55)) end
			if dx > 12 and dx < w - 18 then U.over(c, px, y + 1, 1, 1, a("#2c0b48", 0.42)) end
			if dx > 20 and dx < w - 30 then U.over(c, px, y - 2, 1, 1, a("#ffc6e2", strength * 0.3)) end
		end
	end
end)

-- ---------------------------------------------------------------- the far city (y 128..268)

A.sprite("ui/menu_far", { w = 640, h = 140 }, function(s)
	local c = s:canvas(1)
	local function tower(x, w, h, body, edge)
		for dx = 0, w - 1 do c:vline((x + dx) % 640, 140 - h, h, body) end
		for dx = 0, w - 1 do c:px((x + dx) % 640, 140 - h, edge) end
		for row = 0, (h - 8) // 7 do
			for column = 0, (w - 6) // 6 do
				local k = scatter(x + row * 13 + column * 31, 11)
				if k < 3 then
					local px, py = (x + 3 + column * 6) % 640, 140 - h + 5 + row * 7
					c:rect(px, py, 2, 2, k == 0 and H("#ffcf8a") or k == 1 and H("#8fe6ff") or H("#ff8ac4"))
				end
			end
		end
	end
	for i = 0, 25 do
		tower(i * 25 + scatter(i, 9), 18 + scatter(i * 2, 12), 28 + scatter(i * 7, 66), H("#2e1150"), H("#6a2a82"))
	end
	for i = 0, 15 do
		tower(i * 40 + 11, 26, 20 + scatter(i * 11, 40), H("#230c40"), H("#4e1e68"))
	end
	-- the haze over the horizon
	for y = 116, 139 do
		for x = 0, 639 do
			if U.threshold(x, y) < (y - 112) / 40 then U.over(c, x, y, 1, 1, a("#ff5c96", 0.18)) end
		end
	end
end)

-- ---------------------------------------------------------------- the two near buildings

local function facade(c, w, h, body, trim, dark)
	c:rect(0, 0, w, h, body)
	c:rect(0, 0, w, 4, trim)
	c:hline(0, 0, w, A.lighten(trim, 0.35))
	c:rect(0, 4, w, 2, dark)
	c:vline(0, 6, h - 6, A.lighten(body, 0.14))
	c:vline(w - 1, 6, h - 6, dark)
	c:vline(w - 2, 6, h - 6, A.darken(body, 0.2))
end

local function pane(c, x, y, w, h, lit)
	c:rect(x - 1, y - 1, w + 2, h + 2, H("#0b0620"))
	local glass = lit == 1 and H("#ffcf7a") or lit == 2 and H("#7fdcff") or H("#2a2058")
	c:rect(x, y, w, h, glass)
	c:hline(x, y, w, A.lighten(glass, lit == 0 and 0.12 or 0.45))
	if lit == 0 then c:line(x + 2, y + h - 3, x + w // 2, y + 1, H("#3a2e74")) end
	c:vline(x + w // 2, y, h, H("#0b0620"))
	c:hline(x - 2, y + h + 1, w + 4, H("#5c4c96"))
end

-- 156x176, its top left at (6,118); the window of the hero is the rectangle (30,30,96,64)
A.sprite("ui/menu_block_left", { w = 156, h = 176 }, function(s)
	local c = s:canvas(1)
	facade(c, 156, 176, H("#241b4a"), H("#6f5aa8"), H("#120c2c"))
	for row = 0, 5 do
		for column = 0, 5 do
			local x, y = 8 + column * 25, 12 + row * 28
			local over_room = x + 14 > 28 and x < 128 and y + 16 > 26 and y < 98
			if not over_room then pane(c, x, y, 14, 16, ({ 0, 0, 1, 0, 0, 2, 0 })[scatter(row * 9 + column, 7) + 1]) end
		end
	end
	-- the big window: warm lamp light, shelves with binders, a blind half drawn
	c:rect(27, 27, 102, 70, H("#0b0620"))
	c:rect(28, 28, 100, 68, H("#ffcf7a"))
	c:rect(30, 30, 96, 64, H("#e8a860"))
	for y = 30, 93 do
		for x = 30, 125 do
			local d = sqrt((x - 100) ^ 2 + ((y - 42) * 1.4) ^ 2)
			if d < 52 and U.threshold(x, y) < 1 - d / 52 then c:px(x, y, H("#ffe0a0")) end
		end
	end
	for shelf = 0, 1 do
		local y = 58 + shelf * 16
		for i = 0, 4 do
			local tall = 9 + (i + shelf) % 4
			c:rect(34 + i * 6, y - tall, 5, tall, H(({ "#a8743c", "#8c5c30", "#c08a48" })[(i + shelf) % 3 + 1]))
			c:vline(34 + i * 6, y - tall, tall, H("#d8a060"))
		end
		c:rect(32, y, 36, 2, H("#7a4c24"))
	end
	for y = 30, 44, 4 do c:rect(30, y, 96, 2, H("#c8884c")) end
	c:vline(78, 30, 15, H("#9a6434"))
	c:rect(24, 98, 108, 5, H("#6f5aa8"))
	c:hline(24, 98, 108, H("#a48ad8"))
end)

-- the hero at the window, a dark shape against the light: he types (two frames)
A.sprite("ui/menu_silhouette", { w = 60, h = 50, frames = 2 }, function(s)
	for f = 1, 2 do
		local c = s:canvas(f)
		local body = H("#2a1030")
		local dy = f - 1
		-- chair, back, head with the bowl cut and glasses
		c:rect(4, 24, 5, 26, body)
		c:poly({ 10, 50, 11, 30, 16, 24, 28, 24, 33, 31, 33, 50 }, body)
		c:rect(18, 20 + dy, 8, 6, body)
		c:ellipse(22, 14 + dy, 10, 9, body)
		c:rect(12, 12 + dy, 20, 6, body)
		c:rect(30, 14 + dy, 5, 4, body)
		c:rect(31, 15 + dy, 3, 2, H("#ffcf7a"))
		-- the arm to the keys
		c:poly({ 26, 30, 40, 38 + dy, 40, 42 + dy, 24, 38 }, body)
		-- the machine and the desk
		c:rect(36, 42 + dy, 8, 3, body)
		c:rect(46, 22, 14, 16, body)
		c:rect(48, 24, 10, 10, H("#8fe6ff"))
		for y = 26, 32, 2 do c:hline(49, y, 4 + (y + f) % 5, H("#3a7ac0")) end
		c:rect(50, 38, 6, 6, body)
		c:rect(34, 44, 26, 6, body)
		-- the rim light of the lamp on his back
		c:line(13, 12 + dy, 18, 6 + dy, H("#ffe0a0"))
		c:line(11, 30, 15, 25, H("#ffb86b"))
	end
end)

-- 160x168, its top left at (476,126)
A.sprite("ui/menu_block_right", { w = 160, h = 168 }, function(s)
	local c = s:canvas(1)
	c:shift(0, 14, function()
		facade(c, 160, 154, H("#1c1a44"), H("#2f8fa8"), H("#0c0a26"))
		for row = 0, 5 do
			for column = 0, 8 do
				local x, y = 8 + column * 17, 62 + row * 15
				pane(c, x, y, 9, 8, ({ 0, 0, 0, 1, 2, 0, 0, 0 })[scatter(row * 5 + column * 3, 8) + 1])
			end
		end
		-- the panel the signs hang on
		c:rect(8, 10, 144, 42, H("#0d0b28"))
		c:frame(8, 10, 144, 42, H("#3a3478"))
	end)
	-- a mast on the roof
	c:vline(124, 0, 14, H("#2f8fa8"))
	c:hline(118, 4, 13, H("#2f8fa8"))
	c:px(124, 0, H("#ff3048"))
end)

-- ---------------------------------------------------------------- neon signs, 2 frames

local function sign(name, w, h, hex, draw)
	A.sprite("ui/menu_sign_" .. name, { w = w, h = h, frames = 2 }, function(s)
		for f = 1, 2 do
			local c = s:canvas(f)
			local tube = f == 2 and H(hex) or A.mix(H(hex), H("#1c1a44"), 0.72)
			local core = f == 2 and A.lighten(H(hex), 0.6) or tube
			draw(c, tube, core, f == 2)
		end
	end)
end

local function neon(c, x0, y0, x1, y1, tube, core, lit)
	if lit then
		c:on("light")
		for _, d in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
			c:line(x0 + d[1], y0 + d[2], x1 + d[1], y1 + d[2], A.alpha(tube, 90))
		end
		c:on("color")
	end
	c:line(x0, y0, x1, y1, tube)
	if lit then c:px((x0 + x1) // 2, (y0 + y1) // 2, core) end
end

sign("glass", 28, 32, "#ff3ea5", function(c, t, k, lit)
	neon(c, 3, 3, 24, 3, t, k, lit); neon(c, 3, 3, 13, 15, t, k, lit); neon(c, 24, 3, 14, 15, t, k, lit)
	neon(c, 13, 16, 13, 27, t, k, lit); neon(c, 14, 16, 14, 27, t, k, lit); neon(c, 7, 28, 20, 28, t, k, lit)
	neon(c, 17, 6, 22, 1, t, k, lit)
end)

sign("star", 32, 32, "#33e1ff", function(c, t, k, lit)
	local p = { 16, 2, 19, 12, 29, 12, 21, 19, 25, 29, 16, 23, 7, 29, 11, 19, 3, 12, 13, 12 }
	for i = 1, #p, 2 do
		local j = (i + 1) % #p + 1
		neon(c, p[i], p[i + 1], p[j], p[j + 1], t, k, lit)
	end
end)

sign("number", 40, 26, "#ffd23f", function(c, t, k, lit)
	-- 84, the year of the paper
	local x = 3
	neon(c, x, 3, x + 12, 3, t, k, lit); neon(c, x, 12, x + 12, 12, t, k, lit); neon(c, x, 22, x + 12, 22, t, k, lit)
	neon(c, x, 3, x, 22, t, k, lit); neon(c, x + 12, 3, x + 12, 22, t, k, lit)
	x = 23
	neon(c, x, 3, x, 13, t, k, lit); neon(c, x, 13, x + 13, 13, t, k, lit); neon(c, x + 12, 3, x + 12, 22, t, k, lit)
end)

sign("bolt", 20, 30, "#5dffb0", function(c, t, k, lit)
	neon(c, 12, 2, 4, 15, t, k, lit); neon(c, 4, 15, 11, 15, t, k, lit); neon(c, 11, 15, 6, 28, t, k, lit)
	neon(c, 6, 28, 16, 12, t, k, lit); neon(c, 16, 12, 10, 12, t, k, lit); neon(c, 10, 12, 15, 2, t, k, lit)
	neon(c, 12, 2, 15, 2, t, k, lit)
end)

-- ---------------------------------------------------------------- the road, from y 258

A.sprite("ui/menu_road", { w = 640, h = 102 }, function(s)
	local c = s:canvas(1)
	c:rect(0, 0, 640, 102, H("#0b0718"))
	c:rect(0, 0, 640, 3, H("#3b2160"))
	c:hline(0, 0, 640, H("#ff4ea8"))
	c:hline(0, 3, 640, H("#150d2a"))
	for i = 0, 120 do
		local x, y = scatter(i, 634), 6 + scatter(i * 3, 36)
		c:hline(x, y, 3 + i % 6, H(({ "#3a2064", "#561e56", "#1d3258" })[i % 3 + 1]))
	end
	for x = 0, 639, 56 do c:rect(x, 22, 26, 1, H("#6a4a98")) end
end)

-- ---------------------------------------------------------------- the foreground

-- the desk, its top edge at y 296
A.sprite("ui/menu_desk", { w = 640, h = 64 }, function(s)
	local c = s:canvas(1)
	local wood = H("#4a2638")
	c:rect(0, 0, 640, 64, A.darken(wood, 0.45))
	c:rect(0, 0, 640, 22, wood)
	c:hline(0, 0, 640, H("#d46a78"))
	c:hline(0, 1, 640, H("#8e3e56"))
	for i = 0, 90 do
		local x, y = scatter(i, 600), 3 + scatter(i * 7, 18)
		c:hline(x, y, 14 + scatter(i * 11, 40), i % 2 == 0 and H("#572c40") or H("#401f31"))
	end
	c:rect(0, 22, 640, 3, H("#6c3148"))
	c:hline(0, 25, 640, H("#1c0c16"))
	-- two drawers at the sides
	for _, x in ipairs({ 24, 476 }) do
		c:frame(x, 32, 140, 26, H("#3a1c2c"))
		c:rect(x + 54, 42, 32, 4, H("#c89018"))
		c:hline(x + 54, 42, 32, H("#f4d060"))
	end
end)

-- the lamp of the clerk, 84x76, its foot on the desk
A.sprite("ui/menu_lamp", { w = 84, h = 76 }, function(s)
	local c = s:canvas(1)
	local metal, light = H("#1f6a58"), H("#37a584")
	c:ellipse(22, 68, 18, 6, metal)
	c:rect(6, 65, 32, 3, light)
	c:line(20, 64, 12, 36, metal); c:line(21, 64, 13, 36, metal); c:line(22, 64, 14, 36, light)
	c:line(13, 36, 40, 15, metal); c:line(13, 37, 41, 16, metal); c:line(14, 35, 40, 14, light)
	c:disc(13, 36, 3, H("#c89018"))
	c:poly({ 34, 8, 58, 6, 80, 28, 76, 36, 42, 30, 32, 18 }, metal)
	c:poly({ 36, 10, 56, 8, 70, 21, 38, 17 }, light)
	c:poly({ 44, 29, 76, 35, 70, 39, 50, 36 }, H("#fff4c0"))
	c:on("color"):outline(H("#12081a"), { diagonal = true })
end)

-- the cone of light under the lamp, added to the picture
A.sprite("ui/menu_lamp_light", { w = 170, h = 80 }, function(s)
	local c = s:canvas(1)
	for y = 0, 79 do
		for x = 0, 169 do
			local half = 20 + y * 0.95
			local d = abs(x - (62 + y * 0.18)) / half
			if d < 1 then
				local strength = (1 - d) * (1 - y / 95)
				local level = floor(strength * 5 + U.threshold(x, y))
				if level > 0 then c:px(x, y, A.alpha(H("#ffdf8a"), level * 17)) end
			end
		end
	end
end)

A.sprite("ui/menu_mug", { w = 34, h = 32 }, function(s)
	local c = s:canvas(1)
	local body = H("#c8324a")
	c:rect(4, 8, 20, 21, body)
	c:rect(4, 8, 4, 21, A.lighten(body, 0.3))
	c:rect(19, 8, 5, 21, A.darken(body, 0.3))
	c:rect(5, 29, 18, 1, A.darken(body, 0.45))
	c:ellipse(14, 8, 10, 3, A.lighten(body, 0.18))
	c:ellipse(14, 8, 8, 2, H("#3a1c10"))
	c:frame(23, 12, 8, 12, body); c:frame(24, 13, 6, 10, A.darken(body, 0.2))
	c:rect(9, 16, 10, 8, H("#f6f3e6"))
	c:rect(11, 18, 6, 1, H("#3a86ff")); c:rect(11, 21, 4, 1, H("#3a86ff"))
	c:on("color"):outline(H("#12081a"), { diagonal = true })
end)

A.sprite("ui/menu_papers", { w = 132, h = 58 }, function(s)
	local c = s:canvas(1)
	local paper = H("#e9e2d2")
	local function stack(x, base, count, w, lean)
		for i = 0, count - 1 do
			local px = x + (i * lean) % 5 - 2
			local y = base - i * 4
			c:rect(px, y - 4, w, 5, paper)
			c:hline(px, y - 4, w, H("#fffaf0"))
			c:hline(px, y, w, H("#9a8fa0"))
			if i % 3 == 1 then c:rect(px + w - 6, y - 3, 6, 3, H(({ "#ff6fae", "#5fd4ea", "#ffd23f" })[i % 3 + 1])) end
		end
		local top = base - count * 4
		for line = 0, 2 do c:hline(x + 6, top + line, w - 16 - line * 5, H("#8c86a0")) end
	end
	stack(8, 54, 10, 52, 3)
	stack(68, 54, 6, 56, 2)
	-- a pencil across the lower stack
	c:poly({ 74, 27, 118, 20, 119, 23, 75, 30 }, H("#ffb02e"))
	c:poly({ 118, 20, 126, 20, 119, 23 }, H("#f0d0a0"))
	c:on("color"):outline(H("#12081a"), { diagonal = true })
end)

-- the soft dark edge of the whole picture
A.sprite("ui/menu_vignette", { w = 640, h = 360 }, function(s)
	local c = s:canvas(1)
	for y = 0, 359 do
		for x = 0, 639 do
			local dx, dy = (x - 319.5) / 360, (y - 179.5) / 225
			local d = sqrt(dx * dx + dy * dy)
			if d > 0.66 then
				local level = floor((d - 0.66) * 11 + U.threshold(x, y))
				if level > 0 then c:px(x, y, A.rgb(6, 2, 16, min(190, level * 32))) end
			end
		end
	end
end)

A.done()
