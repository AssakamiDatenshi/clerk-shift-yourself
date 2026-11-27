-- Pieces of the screens that belong to the interface kit: the boss's letter with its
-- envelope (roulette.gd), the wheel of fate, the employee form, its name field and the pass
-- (name_input.gd). The wedges of the wheel follow the odds and are computed by the game.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local H = A.hex
local INK = A.color("ui_outline")
local PAPER = A.color("ui_paper")
local PEN = A.color("ui_ink")
local WHITE = A.color("pure_white")
local floor, sqrt, cos, sin, pi, abs = math.floor, math.sqrt, math.cos, math.sin, math.pi, math.abs

local function hash(x, y) return ((x * 73856093) ~ (y * 19349663)) % 997 end

--- A sheet of paper with grain and a soft darkening towards the lower right.
local function paper(c, x, y, w, h)
	c:rect(x, y, w, h, PAPER)
	for py = y, y + h - 1 do
		for px = x, x + w - 1 do
			local v = hash(px, py)
			if v < 14 then c:px(px, py, A.darken(PAPER, 0.045))
			elseif v > 990 then c:px(px, py, A.lighten(PAPER, 0.3)) end
		end
	end
	c:hline(x, y, w, A.lighten(PAPER, 0.5))
	c:vline(x, y + 1, h - 1, A.lighten(PAPER, 0.35))
	c:hline(x, y + h - 1, w, A.darken(PAPER, 0.18))
	c:vline(x + w - 1, y + 1, h - 1, A.darken(PAPER, 0.14))
end

--- A rubber stamp: two worn rings round (cx, cy).
local function rings(c, cx, cy, outer, inner, color, alpha)
	for py = cy - outer - 2, cy + outer + 1 do
		for px = cx - outer - 2, cx + outer + 1 do
			local d = sqrt((px + 0.5 - cx) ^ 2 + (py + 0.5 - cy) ^ 2)
			local on = abs(d - outer) < 1.1 or abs(d - inner) < 0.6
			-- the dashes between the rings stand for the lettering of the seal
			if not on and d > inner + 1.5 and d < outer - 2 then
				local angle = math.floor((math.atan(py + 0.5 - cy, px + 0.5 - cx) + pi) / (2 * pi) * 48)
				on = angle % 3 ~= 0 and hash(px // 2, py // 2) < 520
			end
			if on and hash(px, py) > 90 then U.over(c, px, py, 1, 1, A.alpha(color, alpha)) end
		end
	end
end

--- An icon of 9x9, three times its size, in one translucent colour.
local function big_mark(c, x, y, rows, color, alpha)
	for j, row in ipairs(rows) do
		for i = 1, #row do
			local mark = row:sub(i, i)
			if mark ~= "." then
				local tone = mark == "+" and A.lighten(color, 0.3) or mark == "o" and A.darken(color, 0.25) or color
				for dy = 0, 2 do
					for dx = 0, 2 do
						local px, py = x + (i - 1) * 3 + dx, y + (j - 1) * 3 + dy
						if hash(px, py) > 60 then U.over(c, px, py, 1, 1, A.alpha(tone, alpha)) end
					end
				end
			end
		end
	end
end

local STAR = { "....+....", "...+##...", "...+##...", "++++###oo", ".++###oo.", "..+####..", "..###oo..",
	".##o..oo.", ".o.....o." }
local CASE = { ".........", "...++#...", "...+.o...", "++++####o", "+#######o", "oooo+oooo", "+##ooo##o",
	"########o", "ooooooooo" }

-- ---------------------------------------------------------------- the letter, 400x222

A.sprite("screens/letter_paper", { w = 408, h = 232 }, function(s)
	s:origin(1, 1)
	local c = s:canvas(1)
	c:shift(1, 1, function()
		c:on("shadow"):rect(6, 8, 400, 222, U.black(0.45))
		c:on("color"):rect(-1, -1, 402, 224, INK)
		paper(c, 0, 0, 400, 222)
		-- the letterhead: a red band over a gold line, with the studs of the house
		local red = H("#b8243c")
		c:rect(0, 14, 400, 8, red)
		c:hline(0, 14, 400, A.lighten(red, 0.25))
		c:hline(0, 21, 400, A.darken(red, 0.3))
		for x = 12, 384, 12 do
			c:rect(x, 17, 2, 2, A.lighten(red, 0.35))
			c:px(x + 1, 18, A.darken(red, 0.3))
		end
		c:rect(0, 24, 400, 2, H("#e0a526"))
		c:hline(0, 24, 400, H("#f6cc62"))
		for i = 0, 6 do c:hline(30, 80 + i * 13, 340, A.mix(PAPER, H("#594c80"), 0.14)) end
		-- the folds of a letter that came in an envelope
		for _, y in ipairs({ 74, 148 }) do
			U.over(c, 1, y, 398, 1, A.alpha(H("#8a7c5c"), 0.16))
			U.over(c, 1, y + 1, 398, 1, A.alpha(WHITE, 0.45))
		end
		-- the envelope with its wax seal
		local x, y = 340, 36
		c:on("shadow")
		c:rect(x + 2, y + 3, 32, 22, U.black(0.18))
		c:on("color")
		c:rect(x - 1, y - 1, 34, 24, H("#6a3040"))
		local env = H("#f8f2de")
		c:rect(x, y, 32, 22, env)
		c:poly({ x, y + 22, x + 16, y + 9, x + 32, y + 22 }, A.darken(env, 0.08))
		c:line(x, y + 21, x + 14, y + 11, H("#c4b494"))
		c:line(x + 31, y + 21, x + 17, y + 11, H("#c4b494"))
		c:poly({ x, y, x + 32, y, x + 16, y + 14 }, A.darken(env, 0.03))
		c:line(x, y, x + 15, y + 13, red)
		c:line(x + 31, y, x + 16, y + 13, red)
		c:line(x, y + 1, x + 15, y + 14, H("#d8a0a0"))
		c:line(x + 31, y + 1, x + 16, y + 14, H("#d8a0a0"))
		c:disc(x + 16, y + 13, 5, H("#7a1024"))
		c:disc(x + 16, y + 12, 4, red)
		c:disc(x + 15, y + 11, 1, H("#e86878"))
		c:px(x + 17, y + 13, H("#7a1024"))
		c:px(x + 16, y + 14, H("#7a1024"))
		-- the red stamp of the office
		rings(c, 328, 168, 30, 22, red, 0.82)
		big_mark(c, 315, 155, STAR, red, 0.82)
	end)
end)

-- ---------------------------------------------------------------- the wheel, radius 100

--- Calls paint(dx, dy, distance, angle) for every pixel of a picture centred on its middle.
local function around(c, size_x, size_y, mx, my, paint)
	for py = 0, size_y - 1 do
		for px = 0, size_x - 1 do
			local dx, dy = px + 0.5 - mx, py + 0.5 - my
			local color = paint(px, py, dx, dy, sqrt(dx * dx + dy * dy))
			if color then c:px(px, py, color) end
		end
	end
end

-- cosine of the angle to the light from the upper left
local function lit(dx, dy, d) return d > 0 and (-dx - dy) / (d * sqrt(2)) or 0 end

-- the disc behind the wedges and its shadow
A.sprite("screens/wheel_back", { w = 234, h = 236 }, function(s)
	s:origin(115, 115)
	local c = s:canvas(1)
	c:on("shadow")
	around(c, 234, 236, 118, 120, function(_, _, _, _, d) if d <= 113 then return U.black(0.45) end end)
	c:on("color")
	around(c, 234, 236, 115, 115, function(_, _, _, _, d) if d <= 113 then return H("#3a2440") end end)
end)

-- light on the wedges: a darker edge and a gleam in the upper left
A.sprite("screens/wheel_gloss", { w = 200, h = 200 }, function(s)
	s:origin(100, 100)
	local c = s:canvas(1)
	around(c, 200, 200, 100, 100, function(px, py, dx, dy, d)
		if d > 100 then return nil end
		local facing = lit(dx, dy, d)
		if d > 93 then return U.black(0.20 - facing * 0.10) end
		if d > 88 and U.threshold(px, py) < (d - 88) / 5 then return U.black(0.14) end
		if d > 76 and d <= 83 and facing > 0.72 then
			return A.rgb(255, 255, 255, floor((facing - 0.72) / 0.28 * 70))
		end
		if d > 30 and d < 32 then return A.rgb(255, 255, 255, 36) end
		return nil
	end)
end)

A.sprite("screens/wheel_rim", { w = 226, h = 226 }, function(s)
	s:origin(113, 113)
	local c = s:canvas(1)
	local cream, wood = H("#f4f1e4"), H("#3a2440")
	around(c, 226, 226, 113, 113, function(px, py, dx, dy, d)
		if d < 98.5 or d > 113 then return nil end
		local facing = lit(dx, dy, d)
		if d < 99.4 then return H("#6a5a48") end
		if d < 101.6 then
			return facing > 0.35 and WHITE or facing < -0.45 and H("#c8bca0") or cream
		end
		if d < 102.8 then return H("#140a1c") end
		if d >= 112 then return INK end
		if d >= 110.4 then
			-- the gilded outer band
			return facing > 0.3 and H("#ffd86a") or facing < -0.4 and H("#8a5c18") or H("#d59a1e")
		end
		if d >= 109.4 then return H("#2a1830") end
		if facing > 0.5 and U.threshold(px, py) < (facing - 0.5) * 1.4 then return A.lighten(wood, 0.18) end
		if facing < -0.5 and U.threshold(px, py) < (-facing - 0.5) * 1.4 then return A.darken(wood, 0.25) end
		return wood
	end)
	-- sockets of the lamps and the studs between them
	for i = 0, 23 do
		local angle = i * 2 * pi / 24
		local x, y = floor(113 + cos(angle) * 108 + 0.5), floor(113 + sin(angle) * 108 + 0.5)
		c:disc(x, y, 3, H("#1c0e24"))
		local between = angle + pi / 24
		local bx, by = floor(113 + cos(between) * 106), floor(113 + sin(between) * 106)
		c:px(bx, by, H("#d59a1e"))
	end
end)

-- frame 1 dark, frame 2 lit
A.sprite("screens/wheel_lamp", { w = 7, h = 7, frames = 2 }, function(s)
	s:origin(3, 3)
	for frame = 1, 2 do
		local c = s:canvas(frame)
		local glass = frame == 2 and H("#fff2a0") or H("#8a6438")
		c:disc(3, 3, 3, A.darken(glass, 0.35))
		c:disc(3, 3, 2, glass)
		c:px(2, 2, frame == 2 and WHITE or H("#c89c62"))
		c:px(3, 2, frame == 2 and WHITE or H("#a87e4a"))
	end
end)

A.sprite("screens/wheel_hub", { w = 23, h = 23 }, function(s)
	s:origin(11, 11)
	local c = s:canvas(1)
	local cream = H("#f4f1e4")
	c:disc(11, 11, 11, INK)
	c:disc(11, 11, 10, H("#b07e18"))
	c:disc(10, 10, 9, H("#ffd86a"))
	c:disc(11, 11, 8, H("#c8bca0"))
	c:disc(11, 11, 7, cream)
	c:disc(9, 9, 3, A.lighten(cream, 0.6))
	c:map(7, 7, STAR, { ["#"] = H("#d59a1e"), ["+"] = H("#ffd86a"), o = H("#9a6c10") })
end)

-- the pointer: three frames, wider on every kick; the origin is its tip
A.sprite("screens/wheel_pointer", { w = 37, h = 29, frames = 3 }, function(s)
	s:origin(18, 26)
	for frame = 1, 3 do
		local kick = (frame - 1) * 3
		local c = s:canvas(frame)
		local shape = { 18.5, 26.5, 18.5 - 10 - kick, 2, 18.5 + 10 + kick, 2 }
		for py = 0, 28 do
			for px = 0, 36 do
				local d, inside = U.poly_distance(shape, px + 0.5, py + 0.5)
				if inside then
					local color = px < 18 and WHITE or H("#d8d4ec")
					if d < 1.3 then color = px < 18 and H("#ece8fa") or H("#a8a0c8") end
					if py < 5 then color = H("#ffd86a") end
					c:px(px, py, color)
				elseif d <= 1.4 then
					c:px(px, py, INK)
				end
			end
		end
		c:disc(18, 10, 3, H("#7a1024"))
		c:disc(18, 9, 2, H("#e63946"))
		c:px(17, 8, H("#ffb0b8"))
	end
end)

-- ---------------------------------------------------------------- the employee form, 340x224

A.sprite("screens/name_form", { w = 346, h = 239 }, function(s)
	s:origin(1, 8)
	local c = s:canvas(1)
	c:shift(1, 8, function()
		c:on("shadow"):rect(5, 7, 340, 224, U.black(0.45))
		c:on("color"):rect(-1, -1, 342, 226, INK)
		paper(c, 0, 0, 340, 224)
		local head = H("#2b2450")
		c:rect(10, 8, 320, 20, head)
		c:hline(10, 8, 320, A.lighten(head, 0.25))
		c:hline(10, 27, 320, A.darken(head, 0.35))
		for _, x in ipairs({ 14, 322 }) do
			for y = 12, 22, 4 do c:hline(x, y, 4, H("#6a5ca8")) end
		end
		c:rect(10, 29, 320, 2, H("#ff3ea5"))
		c:hline(10, 29, 320, H("#ff86c8"))
		-- the lines to be filled in
		for _, y in ipairs({ 141, 167 }) do U.over(c, 108, y, 210, 1, A.alpha(PEN, 0.35)) end
		-- a dashed rule where the stub is torn off, and the margin
		for x = 24, 316, 8 do U.over(c, x, 108, 4, 1, A.alpha(PEN, 0.16)) end
		U.over(c, 17, 36, 1, 182, A.alpha(H("#d8505a"), 0.25))
		-- holes of the folder
		for _, y in ipairs({ 56, 156 }) do
			c:disc(9, y, 5, H("#c8bc98"))
			c:disc(9, y, 4, H("#1b1136"))
			c:hline(7, y + 3, 5, H("#37245c"))
		end
		-- the paper clip
		local wire, gleam, dim = H("#9aa0b8"), H("#e2e6f4"), H("#6a708c")
		c:frame(304, -7, 14, 26, wire)
		c:frame(305, -6, 12, 24, dim)
		c:vline(304, -6, 24, gleam)
		c:hline(305, -7, 12, gleam)
		c:frame(308, -2, 6, 16, H("#c9cede"))
		c:vline(308, -1, 14, WHITE)
		U.over(c, 306, 20, 12, 1, U.black(0.15))
		-- a stamp waiting for its owner
		rings(c, 286, 190, 24, 18, H("#b8243c"), 0.55)
		big_mark(c, 273, 177, CASE, H("#b8243c"), 0.55)
	end)
end)

-- the field of the name (a style box): cream with a red line under it
A.sprite("screens/name_field", { w = 12, h = 12 }, function(s)
	s:patch(3, 3, 3, 3)
	local c = s:canvas(1)
	local field = H("#fffae6")
	c:rect(0, 0, 12, 12, field)
	c:hline(0, 0, 12, H("#d8ccb0"))
	c:hline(0, 1, 12, H("#f2e8d0"))
	c:vline(0, 1, 9, H("#e4d8bc"))
	c:rect(0, 10, 12, 2, H("#b8243c"))
	c:hline(0, 10, 12, H("#d84860"))
end)

-- ---------------------------------------------------------------- the pass, 164x188

A.sprite("screens/name_badge", { w = 170, h = 275 }, function(s)
	s:origin(1, 80)
	local c = s:canvas(1)
	c:shift(1, 80, function()
		-- the two ribbons of the cord
		for _, from in ipairs({ 42, 122 }) do
			for y = -80, 0 do
				local x = floor(from + (82 - from) * (y + 80) / 80 + 0.5)
				c:px(x - 2, y, H("#8a1458"))
				c:hline(x - 1, y, 3, H("#ff3ea5"))
				c:px(x - 1, y, H("#ff8ac8"))
				c:px(x + 2, y, H("#8a1458"))
				if (y + 80) % 7 == 0 then c:px(x, y, H("#ffd0ea")) end
			end
		end
		c:on("shadow")
		U.chamfer(c, 5, 7, 164, 188, U.black(0.45), 5)
		c:on("color")
		U.chamfer(c, -1, -1, 166, 190, INK, 5)
		local card = H("#f4f1e4")
		U.chamfer(c, 0, 0, 164, 188, card, 5)
		c:hline(5, 0, 154, WHITE)
		c:vline(0, 5, 178, WHITE)
		c:vline(163, 5, 178, H("#d0ccbc"))
		c:hline(5, 187, 154, H("#bcb8a8"))
		local band = H("#2b2450")
		c:rect(0, 10, 164, 22, band)
		c:hline(0, 10, 164, A.lighten(band, 0.25))
		c:hline(0, 31, 164, A.darken(band, 0.35))
		c:hline(0, 33, 164, H("#ff3ea5"))
		for i = 0, 2 do
			c:hline(8, 15 + i * 5, 24 - i * 4, ({ H("#ff3ea5"), H("#b06ac8"), H("#35dcff") })[i + 1])
			c:hline(132 + i * 4, 15 + i * 5, 24 - i * 4, ({ H("#ff3ea5"), H("#b06ac8"), H("#35dcff") })[i + 1])
		end
		-- the metal grip of the cord
		c:rect(72, -5, 20, 11, INK)
		c:rect(73, -4, 18, 9, H("#9aa0b8"))
		c:hline(73, -4, 18, H("#e2e6f4"))
		c:hline(73, 4, 18, H("#6a708c"))
		c:rect(77, -1, 10, 3, H("#1b1136"))
		c:hline(78, 2, 8, H("#c9cede"))
		-- the frame of the photograph; the game puts the hero into it
		c:rect(46, 38, 72, 84, PEN)
		c:rect(48, 40, 68, 80, H("#8fd8ee"))
		for y = 0, 79 do
			for x = 0, 67 do
				if U.threshold(48 + x, 40 + y) < (y - 30) / 70 then c:px(48 + x, 40 + y, H("#6cbcd8")) end
			end
		end
		c:line(52, 60, 68, 44, H("#c4f0fc"))
		c:line(52, 66, 74, 44, H("#aae6f6"))
		-- the bar code
		for i = 0, 23 do c:rect(floor(40 + i * 3.5), 157, 1 + (i % 3) // 2, 9, PEN) end
		c:hline(36, 183, 92, H("#d8d4c4"))
	end)
end)

A.done()
