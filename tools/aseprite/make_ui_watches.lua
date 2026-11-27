-- The watches of the top bar (assets/sprites/watches, scripts/watch_face.gd _assemble):
-- cases with their slices, hand sheets, digit sheets, day bars and the gauge without a watch.
-- Frame 1 of a case is the usual one, frame 2 the lunch hour.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local H = A.hex
local INK = H("#100b18")
local LUNCH = H("#ff9a2c")
local WHITE = A.color("pure_white")
local floor, cos, sin, abs, pi = math.floor, math.cos, math.sin, math.abs, math.pi
local function round(v) return v >= 0 and floor(v + 0.5) or -floor(-v + 0.5) end

local DAY_START, DAY_END, LUNCH_START, LUNCH_END = 540, 1080, 780, 870   -- data/balance.gd

-- ---------------------------------------------------------------- shared pieces

local function round_box(c, x, y, w, h, color, cut) U.chamfer(c, x, y, w, h, color, cut or 2) end

local function cup(c, x, y, color)
	c:rect(x, y + 3, 5, 4, color)
	c:rect(x + 5, y + 4, 1, 2, color)
	c:px(x + 1, y, color)
	c:px(x + 2, y + 1, color)
	c:px(x + 3, y, color)
	c:px(x + 4, y + 1, color)
	c:hline(x, y + 7, 6, color)
end

--- The plate of the time beside a dial (42,4 and 50x15 in the case).
local function readout(c, plate, lunch)
	local x, y = 42, 4
	round_box(c, x - 1, y - 1, 52, 17, INK)
	local face = lunch and LUNCH or plate
	round_box(c, x, y, 50, 15, face)
	c:hline(x + 2, y, 46, A.lighten(face, 0.28))
	c:vline(x, y + 2, 11, A.lighten(face, 0.12))
	c:vline(x + 49, y + 2, 11, A.darken(face, 0.18))
	c:hline(x + 2, y + 14, 46, A.darken(face, 0.3))
	if lunch then
		cup(c, x + 42, y + 2, INK)
		c:frame(x + 2, y + 11, 46, 4, A.darken(face, 0.35))
	else
		-- two pushed-in dots keep the plate balanced
		c:px(x + 45, y + 3, A.mix(face, A.lighten(face, 0.5), 0.7))
		c:px(x + 45, y + 8, A.mix(face, A.darken(face, 0.5), 0.5))
	end
end

--- A metal bracelet of links.
local function links(c, x, w, base, middle)
	c:rect(x, 3, w, 17, INK)
	c:rect(x, 4, w, 15, base)
	c:rect(x, 8, w, 7, middle)
	for i = x, x + w - 1, 5 do
		c:vline(i, 4, 4, A.darken(base, 0.45))
		c:vline(i + 1, 4, 4, A.lighten(base, 0.3))
		c:vline(i + 2, 8, 7, A.darken(middle, 0.45))
		c:vline(i + 3, 8, 7, A.lighten(middle, 0.35))
		c:vline(i, 15, 4, A.darken(base, 0.45))
		c:vline(i + 1, 15, 4, A.lighten(base, 0.18))
	end
	c:hline(x, 4, w, A.lighten(base, 0.55))
	c:hline(x, 7, w, A.darken(base, 0.2))
	c:hline(x, 18, w, A.darken(base, 0.35))
end

-- ---------------------------------------------------------------- the cases

local CASES = {}

function CASES.watch_plastic_red(c, lunch)
	local red = H("#e5323e")
	round_box(c, 0, 4, 96, 15, INK, 3)
	round_box(c, 1, 5, 94, 13, red, 3)
	c:hline(4, 6, 88, A.lighten(red, 0.4))
	c:hline(4, 16, 88, A.darken(red, 0.3))
	for x = 3, 9, 4 do
		c:rect(x, 10, 2, 3, A.darken(red, 0.55))
		c:px(x + 1, 12, A.lighten(red, 0.25))
	end
	c:rect(33, 4, 4, 15, A.darken(red, 0.25))
	c:vline(33, 5, 13, A.lighten(red, 0.15))
	c:vline(36, 5, 13, A.darken(red, 0.45))
	c:disc(21, 11, 11, INK)
	c:disc(21, 11, 10, A.darken(red, 0.12))
	c:disc(20, 10, 9, A.lighten(red, 0.2))
	c:disc(21, 11, 9, A.darken(red, 0.3))
	c:disc(21, 11, 8, H("#ffffff"))
	c:hline(17, 17, 9, H("#e4dce8"))
	c:hline(19, 18, 5, H("#d2c8da"))
	for _, t in ipairs({ { 0, -7 }, { 0, 7 }, { -7, 0 }, { 7, 0 } }) do c:px(21 + t[1], 11 + t[2], INK) end
	for _, t in ipairs({ { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } }) do
		c:px(21 + t[1], 11 + t[2], H("#9a8aa0"))
	end
	c:rect(32, 10, 2, 3, H("#ffd23f"))
	c:px(32, 10, H("#fff2a8"))
	c:px(33, 12, H("#b8860b"))
	c:hline(16, 2, 3, A.lighten(red, 0.55))
	readout(c, H("#6a0f1c"), lunch)
end

function CASES.watch_plastic_blue(c, lunch)
	local blue = H("#2477e8")
	c:rect(0, 5, 96, 13, INK)
	c:rect(0, 6, 96, 11, blue)
	c:hline(0, 6, 96, A.lighten(blue, 0.35))
	c:hline(0, 16, 96, A.darken(blue, 0.3))
	c:rect(0, 10, 96, 3, H("#ffd23f"))
	c:hline(0, 10, 96, H("#ffec8a"))
	c:hline(0, 12, 96, H("#d89a12"))
	for x = 2, 9, 4 do c:rect(x, 11, 2, 1, INK) end
	round_box(c, 10, 0, 23, 22, INK, 4)
	round_box(c, 11, 1, 21, 20, A.darken(blue, 0.15), 4)
	c:hline(15, 1, 13, A.lighten(blue, 0.5))
	c:vline(11, 5, 12, A.lighten(blue, 0.22))
	c:vline(31, 5, 12, A.darken(blue, 0.4))
	c:hline(15, 20, 13, A.darken(blue, 0.45))
	round_box(c, 12, 2, 19, 18, A.darken(blue, 0.4), 3)
	round_box(c, 13, 3, 17, 16, H("#fff09a"), 2)
	c:hline(15, 3, 13, H("#fffbd8"))
	c:hline(15, 18, 13, H("#e6c85a"))
	for _, t in ipairs({ { 0, -7 }, { 0, 6 }, { -7, 0 }, { 6, 0 } }) do
		c:rect(20 + t[1], 10 + t[2], 2, 2, H("#ff5d73"))
		c:px(20 + t[1], 10 + t[2], H("#ffa8b4"))
	end
	c:rect(32, 6, 2, 3, H("#ff5d73"))
	c:px(32, 6, H("#ffb0bc"))
	c:rect(32, 13, 2, 3, H("#5dffb0"))
	c:px(32, 13, H("#c8ffe4"))
	readout(c, H("#0e2a66"), lunch)
end

function CASES.watch_steel(c, lunch)
	local steel = H("#aab4c4")
	links(c, 0, 96, steel, H("#d3dae6"))
	c:disc(21, 11, 11, INK)
	c:disc(21, 11, 10, A.darken(steel, 0.18))
	c:disc(20, 10, 9, H("#f0f5ff"))
	c:disc(21, 11, 9, steel)
	c:disc(21, 11, 8, H("#ffffff"))
	c:hline(17, 17, 9, H("#e2e8f4"))
	c:hline(19, 18, 5, H("#cdd5e6"))
	for i = 0, 11 do
		local at = i * pi * 2 / 12
		local long = i % 3 == 0
		c:px(21 + round(cos(at) * 6.6), 11 + round(sin(at) * 6.6), long and H("#2a3450") or H("#8a96ac"))
	end
	c:rect(24, 10, 3, 3, H("#20304a"))
	c:px(25, 11, WHITE)
	c:rect(32, 9, 3, 5, INK)
	c:rect(32, 10, 2, 3, H("#d3dae6"))
	c:px(32, 10, WHITE)
	c:px(14, 5, WHITE)
	c:px(15, 4, WHITE)
	readout(c, H("#dfe5ef"), lunch)
end

function CASES.watch_gold(c, lunch)
	local gold = H("#e8b62c")
	links(c, 0, 96, gold, H("#ffd858"))
	round_box(c, 9, 0, 25, 22, INK, 3)
	round_box(c, 10, 1, 23, 20, gold, 3)
	c:hline(13, 1, 17, H("#fff4b8"))
	c:vline(10, 4, 14, H("#ffe27a"))
	c:vline(32, 4, 14, H("#b07e12"))
	c:hline(13, 20, 17, H("#96660a"))
	c:rect(12, 3, 19, 16, H("#8a5e0c"))
	c:hline(12, 18, 19, H("#ffe27a"))
	c:rect(13, 4, 17, 14, H("#fff3d4"))
	c:hline(13, 4, 17, H("#e8d6a8"))
	c:vline(13, 4, 14, H("#f2e2ba"))
	for _, x in ipairs({ 20, 22 }) do c:vline(x, 5, 2, INK) end
	c:vline(21, 15, 2, INK)
	c:hline(14, 11, 2, INK)
	c:hline(27, 11, 2, INK)
	for _, p in ipairs({ { 16, 6 }, { 26, 6 }, { 16, 15 }, { 26, 15 } }) do c:px(p[1], p[2], H("#c8a050")) end
	c:rect(34, 9, 2, 5, INK)
	c:rect(34, 10, 2, 3, H("#e0243c"))
	c:px(34, 10, H("#ff9aa8"))
	c:rect(11, 2, 2, 2, WHITE)
	readout(c, H("#fff0b8"), lunch)
end

function CASES.watch_chrono(c, lunch)
	links(c, 0, 96, H("#cfd6e4"), H("#ffcf45"))
	for _, push in ipairs({ { 29, 2 }, { 29, 17 } }) do
		c:rect(push[1], push[2], 6, 3, INK)
		c:hline(push[1] + 1, push[2] + 1, 4, H("#ffd858"))
		c:px(push[1] + 4, push[2] + 1, H("#fff4b8"))
	end
	c:rect(32, 9, 4, 5, INK)
	c:rect(32, 10, 3, 3, H("#ffd858"))
	c:hline(32, 12, 3, H("#b07e12"))
	c:disc(21, 11, 12, INK)
	for _, row in ipairs({ -11, 11 }) do c:hline(17, 11 + row, 9, INK) end
	c:disc(21, 11, 11, H("#c89224"))
	c:disc(20, 10, 10, H("#fff0a8"))
	c:disc(21, 11, 10, H("#ffcf45"))
	c:disc(21, 11, 9, H("#0f2258"))
	c:hline(15, 4, 3, H("#7fa4ff"))
	c:px(14, 5, H("#5a80e0"))
	for _, counter in ipairs({ { -4, 0 }, { 4, 0 }, { 0, 4 } }) do
		local x, y = 21 + counter[1], 11 + counter[2]
		c:disc(x, y, 2, H("#4660b4"))
		c:disc(x, y, 1, H("#17306e"))
		c:px(x, y - 1, H("#dfe8ff"))
		c:px(x, y, H("#a8b8e0"))
	end
	for i = 0, 11 do
		local at = i * pi * 2 / 12
		c:px(21 + round(cos(at) * 10), 11 + round(sin(at) * 10), H("#3a2606"))
	end
	readout(c, H("#0c1434"), lunch)
end

function CASES.watch_digital(c, lunch)
	local resin = H("#26242e")
	c:rect(0, 5, 96, 13, INK)
	c:rect(0, 6, 96, 11, resin)
	for x = 2, 95, 4 do
		c:vline(x, 6, 11, A.lighten(resin, 0.12))
		c:vline(x + 1, 6, 11, A.darken(resin, 0.25))
	end
	c:hline(0, 6, 96, A.lighten(resin, 0.22))
	for _, x in ipairs({ 9, 83 }) do
		for _, y in ipairs({ 3, 15 }) do
			c:rect(x, y, 4, 4, INK)
			c:rect(x + 1, y + 1, 2, 2, H("#b8bcc8"))
			c:px(x + 1, y + 1, WHITE)
			c:px(x + 2, y + 2, H("#7a7e8e"))
		end
	end
	round_box(c, 13, 0, 70, 22, INK, 4)
	local body = H("#34323e")
	round_box(c, 14, 1, 68, 20, body, 4)
	c:hline(18, 1, 60, A.lighten(body, 0.3))
	c:vline(14, 5, 12, A.lighten(body, 0.15))
	c:vline(81, 5, 12, A.darken(body, 0.3))
	c:hline(18, 20, 60, A.darken(body, 0.35))
	for _, stripe in ipairs({ { 17, "#ff3b48" }, { 18, "#ff9a2c" }, { 19, "#2f8cff" } }) do
		c:vline(stripe[1] - 1, 5, 12, H(stripe[2]))
		c:vline(96 - stripe[1], 5, 12, H(stripe[2]))
		c:px(stripe[1] - 1, 5, A.lighten(H(stripe[2]), 0.45))
		c:px(96 - stripe[1], 5, A.lighten(H(stripe[2]), 0.45))
	end
	local glass = lunch and LUNCH or H("#a8c492")
	c:rect(21, 2, 54, 18, INK)
	c:rect(22, 3, 52, 16, glass)
	c:hline(22, 3, 52, A.lighten(glass, 0.3))
	c:vline(22, 4, 15, A.lighten(glass, 0.12))
	c:hline(23, 18, 51, A.darken(glass, 0.12))
	for i = 0, 3 do c:px(72 - i, 4 + i, A.lighten(glass, 0.4)) end
	if lunch then cup(c, 66, 6, H("#17261a")) end
end

function CASES.watch_calculator(c, lunch)
	local strap = H("#4a4e60")
	c:rect(0, 5, 96, 13, INK)
	c:rect(0, 6, 96, 11, strap)
	for x = 1, 95, 3 do
		c:vline(x, 7, 9, A.darken(strap, 0.3))
		c:vline(x + 1, 7, 9, A.lighten(strap, 0.1))
	end
	c:hline(0, 6, 96, A.lighten(strap, 0.25))
	round_box(c, 4, 0, 88, 22, INK)
	local case = H("#9aa0b2")
	round_box(c, 5, 1, 86, 20, case)
	c:hline(8, 1, 80, H("#e2e6f0"))
	c:vline(5, 3, 16, H("#c8ccda"))
	c:vline(90, 3, 16, H("#6c7288"))
	c:hline(8, 20, 80, H("#5e647a"))
	local glass = lunch and LUNCH or H("#c4d8bc")
	c:rect(7, 2, 49, 18, INK)
	c:rect(8, 3, 47, 16, glass)
	c:hline(8, 3, 47, A.lighten(glass, 0.3))
	c:vline(8, 4, 15, A.lighten(glass, 0.12))
	c:hline(9, 18, 46, A.darken(glass, 0.12))
	for i = 0, 3 do c:px(53 - i, 4 + i, A.lighten(glass, 0.45)) end
	if lunch then cup(c, 48, 6, H("#1c2430")) end
	c:rect(58, 2, 31, 18, H("#23252f"))
	c:hline(58, 19, 31, H("#454858"))
	for row = 0, 2 do
		for column = 0, 4 do
			local key = H("#e6e9f2")
			if column == 4 then key = H(({ "#ff8a2c", "#ff8a2c", "#e2352f" })[row + 1])
			elseif column == 3 then key = H("#6fb4ff") end
			local x, y = 60 + column * 6, 4 + row * 5
			c:rect(x, y, 4, 3, key)
			c:hline(x, y, 3, A.lighten(key, 0.5))
			c:hline(x, y + 2, 4, A.darken(key, 0.35))
		end
	end
end

-- ---------------------------------------------------------------- digits

-- 6x10 figures of the printed readout
local BIG = {
	{ ".####.", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####." },
	{ "..##..", ".###..", "####..", "..##..", "..##..", "..##..", "..##..", "..##..", "..##..", "######" },
	{ ".####.", "##..##", "....##", "....##", "...##.", "..##..", ".##...", "##....", "##....", "######" },
	{ ".####.", "##..##", "....##", "....##", "..###.", "....##", "....##", "....##", "##..##", ".####." },
	{ "...##.", "..###.", ".####.", "##.##.", "##.##.", "######", "...##.", "...##.", "...##.", "...##." },
	{ "######", "##....", "##....", "##....", "#####.", "....##", "....##", "....##", "##..##", ".####." },
	{ ".####.", "##....", "##....", "##....", "#####.", "##..##", "##..##", "##..##", "##..##", ".####." },
	{ "######", "....##", "....##", "...##.", "...##.", "..##..", "..##..", ".##...", ".##...", ".##..." },
	{ ".####.", "##..##", "##..##", "##..##", ".####.", "##..##", "##..##", "##..##", "##..##", ".####." },
	{ ".####.", "##..##", "##..##", "##..##", "##..##", ".#####", "....##", "....##", "....##", ".####." },
	{ "......", "......", "..##..", "..##..", "......", "......", "..##..", "..##..", "......", "......" },
}

local SMALL = { "75557", "26227", "71747", "71717", "55711", "74717", "74757", "71122", "75757", "75717" }
local SEGMENTS = { "abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abcdfg" }
local ORDER = "abcdefg"
-- segments of a 6x11 liquid crystal digit, two pixels thick
local PLACES = {
	a = { 1, 0, 4, 2 }, g = { 1, 5, 4, 1 }, d = { 1, 9, 4, 2 },
	f = { 0, 1, 2, 4 }, b = { 4, 1, 2, 4 }, e = { 0, 6, 2, 4 }, c = { 4, 6, 2, 4 },
}

--- 22 frames: 0-9 and the colon in the usual colour, then the same for the lunch hour.
local function printed_digits(path, usual, lunch)
	A.sprite("watches/" .. path .. "_digits", { w = 8, h = 10, frames = 22 }, function(s)
		for set, color in ipairs({ usual, lunch }) do
			for i = 1, 11 do
				local c = s:canvas((set - 1) * 11 + i)
				for y, row in ipairs(BIG[i]) do
					for x = 1, 6 do
						if row:sub(x, x) == "#" then c:px(x, y - 1, color) end
					end
				end
			end
		end
	end)
end

--- Liquid crystal digits with their unlit segments; looks = { {lit, ghost}, {lit, ghost} }.
local function lcd_digits(path, looks)
	A.sprite("watches/" .. path .. "_digits", { w = 7, h = 11, frames = 22 }, function(s)
		for set, look in ipairs(looks) do
			for i = 1, 11 do
				local c = s:canvas((set - 1) * 11 + i)
				if i == 11 then
					c:rect(2, 2, 2, 2, look[1])
					c:rect(2, 7, 2, 2, look[1])
				else
					local lit = SEGMENTS[i]
					-- unlit first, so that a lit bar is never broken by a ghost
					for pass = 1, 2 do
						for k = 1, 7 do
							local name = ORDER:sub(k, k)
							local on = lit:find(name, 1, true) ~= nil
							if on == (pass == 2) then
								local box = PLACES[name]
								c:rect(box[1], box[2], box[3], box[4], on and look[1] or look[2])
							end
						end
					end
				end
			end
		end
	end)
end

--- The day bar: spent, rest, lunch, lunch over, the cursor.
local function day_bar(path, rest, spent)
	A.sprite("watches/" .. path .. "_bar", { w = 4, h = 4, frames = 5 }, function(s)
		local colors = { spent, rest, LUNCH, A.darken(LUNCH, 0.55), WHITE }
		for frame, color in ipairs(colors) do
			local c = s:canvas(frame)
			c:rect(0, 0, 4, 2, color)
			c:rect(0, 2, 4, 2, A.darken(color, 0.22))
			if frame == 5 then c:rect(0, 0, 4, 4, color) end
		end
	end)
end

-- ---------------------------------------------------------------- hands

--- A crisp line of single pixels from the centre, thick 1 or 2 (as watch_face.gd _hand).
local function hand(c, cx, cy, turn, length, color, thick)
	local angle = turn * pi * 2 - pi / 2
	local wx, wy = cos(angle), sin(angle)
	local steps = floor(length * 2)
	for i = 0, steps do
		local d = length * i / math.max(1, steps)
		local x, y = cx + round(wx * d), cy + round(wy * d)
		c:px(x, y, color)
		if thick > 1 then
			local steep = abs(wy) > abs(wx)
			c:px(x + (steep and 1 or 0), y + (steep and 0 or 1), color)
		end
	end
end

local function hand_sheet(name, size, length, color, thick, pivot)
	A.sprite("watches/" .. name, { w = size, h = size, frames = 60 }, function(s)
		for frame = 1, 60 do
			local c = s:canvas(frame)
			local mid = size // 2
			hand(c, mid, mid, (frame - 1) / 60, length, color, thick)
			if pivot then c:px(mid, mid, pivot) end
		end
	end)
end

--- The lunch hours along the rim of a dial, on top of the case.
local function marks(id, cx, cy, r)
	A.sprite("watches/" .. id .. "_marks", { w = 96, h = 22 }, function(s)
		s:origin(0, 0)
		local c = s:canvas(1)
		local from = (LUNCH_START % 720) / 720
		local to = from + (LUNCH_END - LUNCH_START) / 720
		for i = 0, 24 do
			local angle = (from + (to - from) * i / 24) * pi * 2 - pi / 2
			c:px(cx + round(cos(angle) * (r - 0.3)), cy + round(sin(angle) * (r - 0.3)), LUNCH)
		end
	end)
end

-- ---------------------------------------------------------------- the models

-- id, dial radius, hour and minute colour, pivot, plate text and spent colour of the bar
local ANALOG = {
	{ "watch_plastic_red", 8, "#100b18", "#b72832", "#100b18", "#ffffff", "#a8505a" },
	{ "watch_plastic_blue", 7, "#14336a", "#e0243c", "#100b18", "#fff09a", "#4a6ab0" },
	{ "watch_steel", 8, "#1d3f9a", "#2f66d8", "#100b18", "#182238", "#98a2b8" },
	{ "watch_gold", 7, "#2a1c08", "#6a4608", "#100b18", "#3a2606", "#c8a64a" },
	{ "watch_chrono", 9, "#ffffff", "#ffffff", nil, "#ffd858", "#3a4678" },
}

for _, model in ipairs(ANALOG) do
	local id, r = model[1], model[2]
	local side = r * 2 + 1
	A.sprite("watches/" .. id, { w = 96, h = 22, frames = 2 }, function(s)
		s:origin(0, 0)
		s:slice("dial", 21 - r, 11 - r, side, side)
		s:slice("time", 43, 5, 40, 10)
		s:slice("bar", 45, 16, 44, 2)
		for frame = 1, 2 do CASES[id](s:canvas(frame), frame == 2) end
	end)
	hand_sheet(id .. "_hours", side, r * 0.55, H(model[3]), 2)
	hand_sheet(id .. "_minutes", side, r - 1.5, H(model[4]), 1, model[5] and H(model[5]) or nil)
	marks(id, 21, 11, r)
	printed_digits(id, H(model[6]), INK)
	day_bar(id, H(model[6]), H(model[7]))
end

hand_sheet("watch_chrono_seconds", 19, 8, H("#ff3040"), 1, H("#ffd858"))

A.sprite("watches/watch_digital", { w = 96, h = 22, frames = 2 }, function(s)
	s:origin(0, 0)
	s:slice("time", 25, 4, 35, 11)
	s:slice("seconds", 63, 5, 8, 5)
	s:slice("bar", 24, 16, 48, 2)
	for frame = 1, 2 do CASES.watch_digital(s:canvas(frame), frame == 2) end
end)
local dark, glass = H("#17261a"), H("#a8c492")
lcd_digits("watch_digital", { { dark, A.darken(glass, 0.09) }, { dark, A.darken(LUNCH, 0.09) } })
day_bar("watch_digital", dark, A.rgb(0, 0, 0, 70))

-- the running seconds, small
A.sprite("watches/watch_digital_small", { w = 4, h = 5, frames = 11 }, function(s)
	for i = 1, 10 do
		local c = s:canvas(i)
		for row = 1, 5 do
			local bits = tonumber(SMALL[i]:sub(row, row))
			for column = 0, 2 do
				if bits & (4 >> column) ~= 0 then c:px(column, row - 1, dark) end
			end
		end
	end
	local c = s:canvas(11)
	c:px(1, 1, dark)
	c:px(1, 3, dark)
end)

A.sprite("watches/watch_calculator", { w = 96, h = 22, frames = 2 }, function(s)
	s:origin(0, 0)
	s:slice("time", 11, 4, 35, 11)
	s:slice("bar", 10, 16, 43, 2)
	for frame = 1, 2 do CASES.watch_calculator(s:canvas(frame), frame == 2) end
end)
local dim, pale = H("#1c2430"), H("#c4d8bc")
lcd_digits("watch_calculator", { { dim, A.darken(pale, 0.08) }, { dim, A.darken(LUNCH, 0.08) } })
day_bar("watch_calculator", dim, A.rgb(0, 0, 0, 70))

-- ---------------------------------------------------------------- no watch: the gauge

A.sprite("watches/none", { w = 96, h = 22, frames = 2 }, function(s)
	s:origin(0, 0)
	s:slice("track", 15, 9, 66, 4)
	for frame = 1, 2 do
		local c = s:canvas(frame)
		local sky = H("#2a2840")
		round_box(c, 0, 3, 96, 16, INK)
		round_box(c, 1, 4, 94, 14, sky)
		c:hline(3, 4, 90, A.lighten(sky, 0.18))
		c:hline(3, 17, 90, A.darken(sky, 0.28))
		c:rect(15, 9, 66, 4, H("#14121f"))
		c:hline(15, 13, 66, A.lighten(sky, 0.15))
		for _, star in ipairs({ { 72, 6 }, { 78, 15 }, { 60, 5 }, { 83, 5 } }) do
			c:px(star[1], star[2], H("#8a90c0"))
		end
		-- the moon waits at the end of the day
		c:disc(89, 11, 4, H("#b9c2f0"))
		c:px(90, 14, H("#8c94cc"))
		c:px(92, 12, H("#8c94cc"))
		c:disc(87, 9, 3, sky)
		-- sunrise behind a roof line
		c:disc(8, 11, 3, H("#ffb35c"))
		c:hline(7, 9, 2, H("#ffe0a0"))
		c:rect(3, 13, 11, 4, sky)
		c:hline(3, 12, 11, H("#ff8a4c"))
		c:px(8, 6, H("#ffb35c"))
		c:px(4, 8, H("#ffb35c"))
		c:px(12, 8, H("#ffb35c"))
		c:rect(4, 14, 3, 3, H("#17142a"))
		c:rect(9, 15, 4, 2, H("#17142a"))
	end
end)

A.sprite("watches/none_bar", { w = 4, h = 4, frames = 2 }, function(s)
	local c = s:canvas(1)    -- walked: dim
	c:rect(0, 1, 4, 2, H("#4a4668"))
	c = s:canvas(2)          -- left of the day
	c:hline(0, 1, 4, H("#a8ecff"))
	c:hline(0, 2, 4, H("#59d0ff"))
end)

A.sprite("watches/none_sun", { w = 13, h = 13 }, function(s)
	s:origin(6, 6)
	local c = s:canvas(1)
	local sun = H("#ffb53f")
	c:disc(6, 6, 4, INK)
	c:disc(6, 6, 3, sun)
	c:disc(5, 5, 1, H("#ffe27a"))
	c:hline(5, 4, 2, H("#fff2b8"))
	c:hline(5, 9, 3, H("#ff7a3c"))
	for _, ray in ipairs({ { 0, -6 }, { 0, 6 }, { -6, 0 }, { 6, 0 } }) do c:px(6 + ray[1], 6 + ray[2], sun) end
end)

A.done()
