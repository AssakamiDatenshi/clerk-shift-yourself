-- Flat things on the floor and on the roof, the big inlays and the lamps under the ceiling
-- (art_src/tiles/decor_*).
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash
local B = O.block
local WHITE = A.color("pure_white")
local DROP = alpha(INK, 0.24)

local function decor(name, o, draw)
	if o.floors == nil and not o.lv then o.floors = O.ALL end
	O.tile("decor_" .. name, o, draw)
end

-- ------------------------------------------------------------------ dirt and litter

-- a blot made of rows; drawn on one layer so the alpha stays even
local function blot(c, rows, color)
	for _, r in ipairs(rows) do F(c, r[1], r[2], r[3], r[4] or 1, color) end
end

decor("stain", { frames = 8, w = 34 }, function(c, p, level, look) -- an irregular damp blotch
	local stain = p("stain")
	local a = app.pixelColor.rgbaA(stain) / 255
	for row = 0, 10 do
		local m = math.min(row, 10 - row)
		local left = 7 + (row * 5 + look * 3) % 7 - m
		local width = 8 + m * 3 + (row * 3 + look) % 5
		F(c, left, 10 + row, width, 1, stain)
		F(c, left, 10 + row, 1, 1, alpha(stain, math.min(1, a * 1.6)))
		F(c, left + width - 1, 10 + row, 1, 1, alpha(stain, math.min(1, a * 1.5)))
		if row > 2 and row < 8 then
			F(c, left + 5, 10 + row, math.max(1, width - 11), 1, alpha(stain, a * 0.75))
		end
	end
	for _, q in ipairs({ { 3, 8 }, { 26, 23 }, { 23, 6 } }) do
		F(c, q[1] + look % 3, q[2], 2, 2, stain)
		F(c, q[1] + look % 3 + 3, q[2] + 1, 1, 1, alpha(stain, a * 0.7))
	end
end)

decor("crack", { lv = 1, frames = 3 }, function(c, p, level, look)
	local crack, light = p("metal_dark"), alpha(WHITE, 0.22)
	for step = 0, 11 do
		local x, y = 3 + step * 2, 9 + step + (step // 3 + look) % 3
		F(c, x, y, 2, 1, step % 5 == 4 and alpha(crack, 0.7) or crack)
		F(c, x, y + 1, 2, 1, light)
	end
	for step = 0, 4 do
		F(c, 13 - step, 17 + step * 2, 1, 2, step > 3 and alpha(crack, 0.6) or crack)
		F(c, 14 - step, 18 + step * 2, 1, 1, light)
	end
	F(c, 19 + look, 14, 1, 2, alpha(crack, 0.75))
	F(c, 20 + look, 12, 1, 2, alpha(crack, 0.55))
	F(c, 9, 21, 2, 1, alpha(crack, 0.55))
end)

decor("drain", { lv = 1 }, function(c, p)
	local metal, dark = p("metal"), p("metal_dark")
	O.oval(c, 16, 17, 11, 8, alpha(INK, 0.18))
	O.oval(c, 16, 16, 10, 8, INK)
	O.oval(c, 16, 16, 9, 7, dark)
	O.oval(c, 16, 16, 7, 5, metal)
	F(c, 11, 11, 8, 1, lt(dark, 0.35))
	for i = 0, 3 do
		local x = 11 + i * 3
		local h = (i == 0 or i == 3) and 5 or 7
		F(c, x, 16 - h // 2, 1, h, INK)
		F(c, x + 1, 16 - h // 2, 1, h, lt(metal, 0.28))
	end
	F(c, 12, 20, 9, 1, dk(metal, 0.25))
	for _, q in ipairs({ { 8, 16 }, { 23, 16 }, { 16, 10 }, { 16, 21 } }) do F(c, q[1], q[2], 1, 1, lt(metal, 0.4)) end
end)

decor("papers", { frames = 8 }, function(c, p, level, look) -- sheets that nobody picked up
	local paper, ink = p("paper"), p("paper_ink")
	for i, spot in ipairs({ { 3, 6 }, { 18, 3 }, { 10, 19 } }) do
		local x = spot[1] + (look * (i + 2)) % 5
		local y = spot[2] + (look + (i - 1) * 5) % 6
		local skew = (look + i) % 3 - 1
		for row = 0, 6 do
			local off = skew * (row // 3)
			S(c, x + off + 1, y + row + 1, 8, 1, alpha(INK, 0.18))
		end
		for row = 0, 6 do
			local off = skew * (row // 3)
			F(c, x + off, y + row, 8, 1, row == 0 and lt(paper, 0.5) or paper)
			F(c, x + off + 7, y + row, 1, 1, dk(paper, 0.14))
		end
		F(c, x + 1, y + 2, 5, 1, ink)
		F(c, x + skew + 1, y + 4, 4, 1, ink)
		F(c, x + skew * 2 + 6, y + 6, 2, 1, dk(paper, 0.2))
		if (i + look) % 4 == 0 then F(c, x + 5, y + 1, 2, 1, p("tray_red")) end
	end
end)

decor("stripe", { lv = 1, frames = 8 }, function(c, p, level, look) -- a painted line that nobody follows
	local mark = p("mark")
	for i = 0, 3 do
		F(c, i * 8, 13, 5, 3, mark)
		F(c, i * 8, 13, 5, 1, alpha(lt(mark, 0.35), 0.85))
		F(c, i * 8 + (look + i) % 4, 15, 1, 1, alpha(mark, 0.35))
		F(c, i * 8 + (look * 2 + i) % 4, 14, 1, 1, alpha(mark, 0.5))
	end
	F(c, (look * 5) % 24, 14, 3, 2, p("stain"))
end)

decor("puddle", { lv = 1 }, function(c, p)
	local water, shine = p("puddle"), p("shine")
	local a = app.pixelColor.rgbaA(water) / 255
	local mask = {}
	local function add(x, y, w)
		for i = x, x + w - 1 do mask[y * 64 + i] = true end
	end
	O.rows(15, 18, 12, 6, add)
	O.rows(22, 14, 6, 3, add)
	for y = 6, 28 do
		for x = 0, 31 do
			if mask[y * 64 + x] then
				local edge = not (mask[(y - 1) * 64 + x] and mask[(y + 1) * 64 + x] and mask[y * 64 + x - 1]
					and mask[y * 64 + x + 1])
				F(c, x, y, 1, 1, alpha(water, math.min(1, edge and a * 1.35 or a)))
			end
		end
	end
	F(c, 8, 16, 8, 1, shine)
	F(c, 10, 17, 3, 1, alpha(shine, 0.3))
	F(c, 21, 13, 4, 1, alpha(shine, 0.4))
	F(c, 17, 20, 5, 1, alpha(WHITE, 0.18))
	F(c, 28, 21, 2, 1, water)
	F(c, 4, 12, 2, 1, water)
end)

decor("mat", {}, function(c, p)
	local dark, field, spot = p("metal_dark"), p("carpet"), p("carpet_spot")
	F(c, 4, 25, 27, 1, DROP)
	F(c, 29, 9, 2, 16, DROP)
	B(c, 3, 7, 26, 18, dark, { r = 1 })
	O.inset(c, 5, 9, 22, 14, field)
	for i = 0, 4 do
		local x = 7 + i * 4
		F(c, x, 11, 2, 10, spot)
		F(c, x, 11, 1, 10, lt(spot, 0.16))
		F(c, x + 2, 12, 1, 9, dk(field, 0.16))
	end
	for x = 5, 26, 3 do
		F(c, x, 7, 1, 1, lt(dark, 0.4))
		F(c, x, 24, 1, 1, lt(dark, 0.18))
	end
end)

decor("cables", { frames = 8 }, function(c, p, level, look)
	local cable, dark = p("boss_item"), p("metal_dark")
	for x = 0, 31 do
		local y = 18 + math.floor(math.sin(x * 0.2 + look) * 3 + 0.5)
		local z = 22 + math.floor(math.sin(x * 0.17 + look + 2) * 2 + 0.5)
		F(c, x, y, 1, 1, alpha(lt(cable, 0.25), 0.8))
		F(c, x, y + 1, 1, 1, alpha(cable, 0.8))
		F(c, x, y + 2, 1, 1, alpha(INK, 0.16))
		F(c, x, z, 1, 1, alpha(dark, 0.8))
	end
	local x = (look * 5) % 22 + 4
	local y = 18 + math.floor(math.sin(x * 0.2 + look) * 3 + 0.5)
	B(c, x, y, 3, 2, p("appliance_dark"), { r = 0, flat = true })
	F(c, x, y, 3, 1, lt(p("appliance_dark"), 0.35))
end)

decor("spill", { lv = 1 }, function(c, p)
	local coffee = A.hex("#59331480")
	local mug = p("mug")
	blot(c, { { 11, 14, 7 }, { 9, 15, 11 }, { 8, 16, 13 }, { 7, 17, 14 }, { 7, 18, 15 }, { 8, 19, 13 },
		{ 9, 20, 11 }, { 12, 21, 6 }, { 22, 20, 2 }, { 21, 21, 4 }, { 22, 22, 2 }, { 5, 21, 2 }, { 18, 12, 2 } },
		coffee)
	F(c, 10, 16, 4, 1, alpha(lt(coffee, 0.6), 0.5))
	-- the cup that did it
	S(c, 20, 14, 7, 1, DROP)
	B(c, 19, 9, 6, 4, mug, { r = 1 })
	F(c, 19, 10, 1, 2, A.hex("#4a2a1e"))
	L(c, 21, 9, 3, 1, lt(mug, 0.5))
	I(c, 21, 7, 3, 1)
	F(c, 21, 8, 1, 1, mug)
	F(c, 23, 8, 1, 1, mug)
	F(c, 17, 12, 2, 1, coffee)
end)

decor("litter", { frames = 8 }, function(c, p, level, look)
	local paper, ink = p("paper"), p("paper_ink")
	for i, ball in ipairs({ { 7, 12 }, { 21, 21 }, { 18, 7 } }) do
		local x, y = ball[1] + look % 4, ball[2] + (look * 3) % 5
		O.oval(c, x + 1, y + 2, 3, 2, alpha(INK, 0.2))
		O.oval(c, x, y, 3, 3, paper)
		F(c, x - 2, y + 1, 4, 1, dk(paper, 0.18))
		F(c, x + 1, y - 1, 1, 2, dk(paper, 0.14))
		F(c, x - 1, y, 2, 1, ink)
		F(c, x - 1, y - 2, 2, 1, lt(paper, 0.6))
		F(c, x + 2, y + 2, 1, 1, dk(paper, 0.3))
	end
	F(c, (look * 11) % 24 + 3, (look * 7) % 20 + 6, 3, 1, alpha(paper, 0.8))
end)

decor("powerstrip", { frames = 8 }, function(c, p, level, look)
	local body, deep = p("appliance"), p("appliance_dark")
	local cord = alpha(INK, 0.82)
	for x = 0, 31 do
		local y = 14 + math.floor(math.sin(x * 0.25 + look) * 4 + 0.5)
		F(c, x, y, 1, 1, cord)
		F(c, x, y + 1, 1, 1, alpha(INK, 0.16))
	end
	for i = 0, 11 do F(c, 20 + i // 3, 14 + i, 1, 1, cord) end
	S(c, 7, 25, 18, 1, DROP)
	B(c, 6, 19, 17, 5, body, { r = 1 })
	for i = 0, 3 do
		F(c, 8 + i * 4, 20, 2, 3, deep)
		F(c, 8 + i * 4, 21, 2, 1, INK)
	end
	F(c, 21, 20, 1, 1, p("tray_red"))
	L(c, 21, 20, 1, 1, lt(p("tray_red"), 0.4))
end)

decor("runner", {}, function(c, p) -- a long carpet strip along a corridor
	local red, gold, spot = p("meeting_carpet"), p("gold"), p("meeting_carpet_spot")
	F(c, 0, 3, 32, 26, dk(red, 0.25))
	F(c, 0, 2, 32, 1, alpha(INK, 0.16))
	F(c, 0, 29, 32, 1, alpha(INK, 0.26))
	F(c, 0, 5, 32, 22, red)
	F(c, 0, 3, 32, 1, dk(red, 0.1))
	for x = 1, 30, 3 do
		F(c, x, 3, 1, 2, dk(red, 0.42))
		F(c, x, 27, 1, 2, dk(red, 0.42))
	end
	for _, y in ipairs({ 7, 24 }) do
		F(c, 0, y, 32, 1, gold)
		F(c, 0, y + 1, 32, 1, dk(red, 0.2))
		for x = 3, 30, 4 do F(c, x, y, 1, 1, lt(gold, 0.45)) end
	end
	for _, x in ipairs({ 7, 23 }) do
		F(c, x, 13, 2, 6, spot)
		F(c, x - 1, 14, 4, 4, spot)
		F(c, x - 2, 15, 6, 2, spot)
		F(c, x, 15, 2, 2, mix(spot, gold, 0.55))
		F(c, x, 13, 1, 1, lt(spot, 0.2))
	end
	for i = 0, 7 do
		F(c, (i * 13 + 3) % 31, 10 + (i * 7) % 13, 1, 1, dk(red, 0.14))
	end
end)

decor("arrow", { lv = 1 }, function(c, p)
	local tape = alpha(p("tray_yellow"), 0.85)
	local edge = alpha(dk(p("tray_yellow"), 0.3), 0.9)
	F(c, 4, 14, 18, 4, tape)
	F(c, 4, 17, 18, 1, edge)
	for i = 0, 5 do
		F(c, 22 + i, 10 + i, 1, 12 - i * 2, tape)
		F(c, 22 + i, 21 - i, 1, 1, edge)
	end
	F(c, 8, 15, 3, 1, alpha(dk(p("tray_yellow"), 0.15), 0.85))
	F(c, 5, 14, 5, 1, alpha(lt(p("tray_yellow"), 0.35), 0.9))
end)

decor("grate", { lv = 1 }, function(c, p)
	local metal, dark = p("metal"), p("metal_dark")
	B(c, 6, 8, 20, 16, dark, { r = 1 })
	L(c, 7, 8, 18, 1, lt(metal, 0.3))
	for i = 0, 4 do
		local x = 8 + i * 4
		F(c, x, 10, 2, 12, INK)
		F(c, x + 2, 10, 1, 12, lt(dark, 0.28))
	end
	F(c, 7, 16, 18, 1, dk(dark, 0.1))
	for _, q in ipairs({ { 7, 9 }, { 24, 9 }, { 7, 22 }, { 24, 22 } }) do F(c, q[1], q[2], 1, 1, lt(metal, 0.45)) end
end)

decor("station_mark", { lv = 1 }, function(c, p) -- a free place for a work station: taped corners
	local yellow = p("tray_yellow")
	local tape, edge = alpha(yellow, 0.62), alpha(lt(yellow, 0.35), 0.62)
	for _, q in ipairs({ { 4, 8 }, { 22, 8 }, { 4, 26 }, { 22, 26 } }) do
		F(c, q[1], q[2], 6, 2, tape)
		F(c, q[1], q[2], 6, 1, edge)
		local x = q[1] < 16 and q[1] or q[1] + 4
		F(c, x, q[2] > 16 and q[2] - 4 or q[2] + 2, 2, 4, tape)
	end
	F(c, 13, 16, 6, 2, tape)
	F(c, 15, 14, 2, 2, tape)
	F(c, 15, 18, 2, 2, tape)
	F(c, 13, 16, 6, 1, edge)
end)

-- ------------------------------------------------------------------ the roof

decor("hatch", { lv = 5 }, function(c, p)
	local dark, metal, yellow = p("metal_dark"), p("metal"), p("tray_yellow")
	S(c, 6, 28, 24, 1, DROP)
	B(c, 4, 6, 24, 20, dark, { r = 1 })
	F(c, 5, 6, 22, 1, lt(dark, 0.4))
	O.inset(c, 7, 9, 18, 14, dk(metal, 0.25))
	for i = 0, 2 do
		local y = 11 + i * 4
		F(c, 8, y, 16, 1, INK)
		F(c, 8, y + 1, 16, 1, lt(metal, 0.1))
	end
	for _, q in ipairs({ { 5, 7 }, { 25, 7 }, { 5, 23 }, { 25, 23 } }) do
		F(c, q[1], q[2], 2, 2, yellow)
		L(c, q[1], q[2], 1, 1, lt(yellow, 0.5))
	end
	B(c, 13, 23, 6, 1, metal, { r = 0, flat = true })
	L(c, 13, 23, 4, 1, lt(metal, 0.45))
end)

decor("antenna", { lv = 5, h = 51, oy = 19 }, function(c, p)
	local dark, metal, red = p("metal_dark"), p("metal"), p("tray_red")
	S(c, 9, 26, 16, 2, DROP)
	for i = 0, 6 do
		F(c, 12 - i, 20 + i, 1, 1, dark)
		F(c, 17 + i, 20 + i, 1, 1, dark)
	end
	F(c, 5, 27, 3, 1, metal)
	F(c, 22, 27, 3, 1, metal)
	F(c, 14, -14, 2, 40, dark)
	F(c, 14, -14, 1, 40, lt(dark, 0.35))
	I(c, 13, -13, 1, 39, alpha(INK, 0.7))
	I(c, 16, -13, 1, 39, alpha(INK, 0.7))
	for i = 0, 3 do
		local x, y, w = 8 + i, -8 + i * 7, 14 - i * 2
		F(c, x, y, w, 1, metal)
		L(c, x, y, w // 2, 1, lt(metal, 0.4))
		F(c, x, y - 1, 1, 3, metal)
		F(c, x + w - 1, y - 1, 1, 3, dk(metal, 0.2))
		I(c, x, y + 2, w, 1, alpha(INK, 0.35))
	end
	F(c, 11, -19, 8, 8, alpha(red, 0.18))
	F(c, 12, -18, 6, 6, alpha(red, 0.25))
	B(c, 13, -17, 4, 4, red, { r = 1, flat = true })
	L(c, 14, -17, 1, 2, lt(red, 0.6))
end)

decor("tower", { lv = 5, h = 41, oy = 9 }, function(c, p) -- a water tank on the next roof
	local wood, dark = p("box"), p("metal_dark")
	for _, x in ipairs({ 6, 15, 24 }) do
		F(c, x, 16, 2, 10, INK)
		L(c, x, 17, 1, 8, lt(dark, 0.15))
	end
	for i = 0, 8 do
		I(c, 8 + i, 17 + i, 1, 1)
		I(c, 23 - i, 17 + i, 1, 1)
	end
	local body = dk(wood, 0.25)
	B(c, 4, -2, 24, 18, body, { r = 1 })
	F(c, 5, -1, 4, 16, lt(body, 0.16))
	F(c, 22, -1, 4, 16, dk(body, 0.18))
	F(c, 26, -1, 2, 16, dk(body, 0.3))
	for i = 0, 4 do
		local x = 7 + i * 5
		F(c, x, -1, 1, 16, dk(body, 0.5))
		F(c, x + 1, -1, 1, 16, lt(body, 0.12))
	end
	for _, y in ipairs({ 3, 12 }) do
		F(c, 4, y, 24, 2, dark)
		L(c, 4, y, 18, 1, lt(dark, 0.35))
	end
	for i = 0, 5 do
		F(c, 4 + i * 2, -4 - i, 24 - i * 4, 1, dark)
		L(c, 4 + i * 2, -4 - i, math.max(1, (24 - i * 4) // 2), 1, lt(dark, 0.25))
		I(c, 3 + i * 2, -4 - i, 1, 1)
		I(c, 28 - i * 2, -4 - i, 1, 1)
	end
	F(c, 15, -10, 2, 1, p("gold"))
	I(c, 14, -10, 1, 1)
	I(c, 17, -10, 1, 1)
end)

-- ------------------------------------------------------------------ big inlays

decor("skylight", { lv = 5, w = 63 }, function(c, p) -- light from the office below
	local dark, warm = p("metal_dark"), p("window_warm")
	B(c, 2, 5, 59, 22, dark, { r = 1 })
	F(c, 3, 5, 57, 1, lt(dark, 0.4))
	F(c, 4, 7, 55, 18, dk(warm, 0.15))
	F(c, 6, 9, 52, 14, warm)
	F(c, 6, 9, 52, 3, lt(warm, 0.25))
	F(c, 6, 20, 52, 3, dk(warm, 0.08))
	-- shapes of the office far below
	for i = 0, 5 do
		F(c, 8 + i * 9, 18 + i % 2, 4, 2, alpha(dk(warm, 0.35), 1))
		F(c, 9 + i * 9, 17 + i % 2, 2, 1, dk(warm, 0.3))
	end
	for i = 0, 3 do
		local x = 17 + i * 13
		if x < 58 then
			F(c, x, 7, 2, 18, dark)
			L(c, x, 7, 1, 18, lt(dark, 0.28))
		end
	end
	F(c, 4, 15, 55, 2, dark)
	L(c, 4, 15, 55, 1, lt(dark, 0.28))
	for i = 0, 5 do
		L(c, 8 + i, 13 - i, 2, 1, alpha(WHITE, 0.55))
		L(c, 36 + i, 14 - i, 1, 1, alpha(WHITE, 0.35))
	end
	for x = 5, 58, 13 do
		F(c, x, 6, 1, 1, p("metal"))
		F(c, x, 25, 1, 1, p("metal"))
	end
end)

-- an ellipse ring, one pixel row at a time
local function ring(c, cx, cy, rx, ry, thick, color)
	for row = -ry, ry - 1 do
		local t = (row + 0.5) / ry
		local half = math.floor(rx * math.sqrt(math.max(0, 1 - t * t)) + 0.5)
		local u = (row + 0.5) / math.max(1, ry - thick)
		local hole = math.abs(u) < 1 and math.floor((rx - thick * 1.5) * math.sqrt(math.max(0, 1 - u * u)) + 0.5) or 0
		if half > hole then
			if hole <= 0 then
				F(c, cx - half, cy + row, half * 2, 1, color)
			else
				F(c, cx - half, cy + row, half - hole, 1, color)
				F(c, cx + hole, cy + row, half - hole, 1, color)
			end
		end
	end
end

decor("helipad", { lv = 5, w = 126, h = 78, ox = 31, oy = 23 }, function(c, p) -- centred between two cells
	local mark, neon, dark = p("mark"), p("window_neon"), p("metal_dark")
	O.oval(c, 32, 16, 62, 38, alpha(dark, 0.5))
	ring(c, 32, 16, 62, 38, 3, mark)
	ring(c, 32, 16, 62, 38, 1, alpha(lt(mark, 0.35), 0.9))
	ring(c, 32, 16, 57, 34, 1, alpha(INK, 0.28))
	ring(c, 32, 16, 50, 30, 2, alpha(neon, 0.8))
	ring(c, 32, 16, 47, 28, 1, alpha(neon, 0.25))
	F(c, 14, 0, 7, 32, mark)
	F(c, 43, 0, 7, 32, mark)
	F(c, 21, 13, 22, 6, mark)
	for _, q in ipairs({ { 14, 0, 7 }, { 43, 0, 7 }, { 21, 13, 22 } }) do F(c, q[1], q[2], q[3], 1, lt(mark, 0.35)) end
	for _, x in ipairs({ 20, 49 }) do F(c, x, 1, 1, 31, alpha(dk(mark, 0.3), 0.85)) end
	F(c, 14, 31, 7, 1, alpha(dk(mark, 0.3), 0.85))
	F(c, 43, 31, 7, 1, alpha(dk(mark, 0.3), 0.85))
	-- worn paint
	for i = 1, 30 do
		local x = (i % 3 == 0 and 43 or (i % 3 == 1 and 14 or 22)) + hash(i % 3 == 2 and 20 or 6, i, 1, 3)
		local y = i % 3 == 2 and 13 + hash(6, i, 2, 4) or hash(31, i, 2, 5)
		F(c, x, y, 1, 1, alpha(dk(mark, 0.22), 0.9))
	end
	-- landing lights
	for _, q in ipairs({ { -30, 15 }, { 92, 15 }, { 31, -22 }, { 31, 52 } }) do
		local x, y, warm = q[1], q[2], p("window_warm")
		F(c, x - 1, y - 1, 4, 4, INK)
		F(c, x, y, 2, 2, warm)
		L(c, x, y, 1, 1, WHITE)
		F(c, x - 1, y - 2, 4, 1, alpha(warm, 0.3))
		F(c, x - 1, y + 3, 4, 1, alpha(warm, 0.3))
	end
end)

decor("logo", { w = 80, h = 60, ox = 8 }, function(c, p) -- the company mark inlaid in the floor
	local mark, dark = p("mark"), p("metal_dark")
	O.oval(c, 32, 32, 40, 28, alpha(dark, 0.55))
	ring(c, 32, 32, 40, 28, 3, mark)
	ring(c, 32, 32, 40, 28, 1, alpha(lt(mark, 0.4), 0.9))
	ring(c, 32, 32, 36, 25, 1, alpha(mark, 0.45))
	for step = 0, 2 do -- three rising bars of a tower: the way up
		local x, h = 17 + step * 11, 12 + step * 8
		F(c, x, 46 - h, 8, h, mark)
		F(c, x, 46 - h, 8, 1, lt(mark, 0.45))
		F(c, x, 47 - h, 1, h - 1, lt(mark, 0.22))
		F(c, x + 7, 47 - h, 1, h - 1, dk(mark, 0.22))
		F(c, x + 3, 49 - h, 2, h - 6, dark)
		F(c, x + 5, 49 - h, 1, h - 6, lt(mark, 0.3))
	end
	F(c, 14, 47, 36, 2, mark)
	F(c, 14, 47, 36, 1, lt(mark, 0.35))
	F(c, 14, 49, 36, 1, alpha(INK, 0.3))
end)

decor("rug", { lv = 5, w = 188, h = 105, ox = 78, oy = 36 }, function(c, p) -- a grand rug under the desk
	local field, gold, item = p("chair_dark"), p("gold"), p("boss_item")
	F(c, -78, -36, 188, 104, item)
	F(c, -76, -34, 184, 100, gold)
	F(c, -76, -34, 184, 1, lt(gold, 0.4))
	F(c, -76, 65, 184, 1, dk(gold, 0.35))
	F(c, -72, -30, 176, 92, field)
	F(c, -72, -30, 176, 1, dk(field, 0.35))
	F(c, -66, -24, 164, 80, dk(gold, 0.2))
	F(c, -64, -22, 160, 76, dk(field, 0.18))
	F(c, -64, -22, 160, 1, dk(field, 0.4))
	-- the weave
	for y = -20, 51, 4 do
		for x = -62 + (y % 8 == 0 and 0 or 4), 92, 8 do
			F(c, x, y, 2, 1, dk(field, 0.06))
			F(c, x + 1, y + 1, 1, 1, dk(field, 0.3))
		end
	end
	-- the inner line and the corner flourishes
	F(c, -58, -16, 148, 1, mix(gold, field, 0.45))
	F(c, -58, 47, 148, 1, mix(gold, field, 0.45))
	F(c, -58, -16, 1, 64, mix(gold, field, 0.45))
	F(c, 89, -16, 1, 64, mix(gold, field, 0.45))
	for _, q in ipairs({ { -50, -8 }, { 82, -8 }, { -50, 40 }, { 82, 40 } }) do
		for row = -6, 6 do
			local half = 6 - math.abs(row)
			F(c, q[1] - half, q[2] + row, half * 2 + 1, 1, dk(gold, 0.2))
		end
		for row = -3, 3 do
			local half = 3 - math.abs(row)
			F(c, q[1] - half, q[2] + row, half * 2 + 1, 1, field)
		end
		F(c, q[1], q[2], 1, 1, lt(gold, 0.35))
	end
	-- the medallion
	ring(c, 16, 16, 52, 30, 3, dk(gold, 0.2))
	ring(c, 16, 16, 52, 30, 1, gold)
	ring(c, 16, 16, 44, 25, 1, mix(gold, field, 0.4))
	O.oval(c, 16, 16, 28, 16, field)
	ring(c, 16, 16, 28, 16, 1, mix(gold, field, 0.3))
	for _, q in ipairs({ { -20, 16 }, { 52, 16 }, { 16, -5 }, { 16, 37 } }) do
		F(c, q[1] - 2, q[2] - 1, 5, 3, gold)
		F(c, q[1] - 1, q[2] - 2, 3, 5, gold)
		F(c, q[1], q[2], 1, 1, field)
	end
	for i = 0, 14 do
		local x = -70 + i * 12
		for _, y in ipairs({ -28, 57 }) do
			F(c, x, y, 3, 3, gold)
			F(c, x, y, 2, 1, lt(gold, 0.45))
			F(c, x + 2, y + 2, 1, 1, dk(gold, 0.3))
			F(c, x + 6, y + 1, 3, 1, mix(gold, field, 0.5))
		end
	end
	for i = 0, 7 do
		for _, x in ipairs({ -70, 100 }) do
			F(c, x, -16 + i * 9, 3, 3, gold)
			F(c, x, -16 + i * 9, 2, 1, lt(gold, 0.45))
		end
	end
	for i = 0, 15 do -- fringe
		local tape = p("box_tape")
		F(c, -76 + i * 12, 66, 2, 3, tape)
		F(c, -75 + i * 12, 67, 1, 2, dk(tape, 0.25))
	end
end)

local function hero_carpet(c, p, level, grand)
	local w, h = grand and 76 or 46, grand and 46 or 26
	local x, y = 16 - w // 2, 16 - h // 2
	local field = p("sofa_dark")
	local trim = (grand and level >= 2) and p("gold") or p("box_tape")
	F(c, x, y + 1, w, h - 2, INK)
	F(c, x + 1, y, w - 2, h, INK)
	F(c, x + 1, y + 1, w - 2, h - 2, trim)
	F(c, x + 1, y + 1, w - 2, 1, lt(trim, 0.35))
	F(c, x + 1, y + h - 2, w - 2, 1, dk(trim, 0.28))
	F(c, x + 3, y + 3, w - 6, h - 6, field)
	F(c, x + 3, y + 3, w - 6, 1, dk(field, 0.3))
	for i = x + 5, x + w - 6, 3 do
		F(c, i, y + 5, 1, 1, mix(field, trim, 0.45))
		F(c, i, y + h - 6, 1, 1, mix(field, trim, 0.45))
	end
	local inner = lt(field, 0.12)
	F(c, x + 7, y + 7, w - 14, h - 14, inner)
	F(c, x + 7, y + 7, w - 14, 1, lt(inner, 0.14))
	F(c, x + 7, y + h - 8, w - 14, 1, dk(inner, 0.2))
	local rx, ry = w // 6, h // 6
	O.oval(c, 16, 16, rx, ry, dk(trim, 0.15))
	O.oval(c, 16, 16, rx - 2, math.max(1, ry - 1), trim)
	O.oval(c, 16, 16, rx - 4, math.max(1, ry - 2), field)
	F(c, 15, 15, 2, 2, trim)
	if grand then
		for _, q in ipairs({ { x + 12, y + 12 }, { x + w - 13, y + 12 }, { x + 12, y + h - 13 },
			{ x + w - 13, y + h - 13 } }) do
			F(c, q[1] - 1, q[2], 3, 1, trim)
			F(c, q[1], q[2] - 1, 1, 3, trim)
		end
	end
	for i = 0, h // 6 - 1 do -- fringe
		for _, side in ipairs({ x - 3, x + w }) do
			F(c, side, y + 2 + i * 6, 3, 1, lt(trim, 0.2))
			F(c, side, y + 3 + i * 6, 3, 1, dk(trim, 0.15))
		end
	end
end

decor("hero_mat", { w = 52, ox = 10 }, function(c, p, level) hero_carpet(c, p, level, false) end)
decor("hero_rug", { w = 82, h = 46, ox = 25, oy = 7 }, function(c, p, level) hero_carpet(c, p, level, true) end)

-- ------------------------------------------------------------------ under the ceiling

local function halo(c, cx, cy, rx, ry, color, a)
	O.oval(c, cx, cy, rx, ry, alpha(color, a))
	O.oval(c, cx, cy, math.max(1, rx - 4), math.max(1, ry - 2), alpha(color, a * 1.6))
end

decor("pendant", { h = 76, oy = 44 }, function(c, p)
	local glow, accent = p("lamp_glow"), p("accent")
	halo(c, 16, -11, 14, 5, glow, 0.11)
	I(c, 15, -44, 1, 22)
	L(c, 15, -40, 1, 14, alpha(WHITE, 0.14))
	B(c, 14, -24, 3, 2, p("metal_dark"), { r = 0, flat = true })
	for row = 0, 4 do
		local x, w = 11 - row * 2, 10 + row * 4
		local col = dk(accent, row * 0.05)
		F(c, x, -22 + row, w, 1, col)
		F(c, x + 2, -22 + row, 2, 1, lt(col, 0.32))
		F(c, x + w - 4, -22 + row, 4, 1, dk(col, 0.22))
		I(c, x - 1, -22 + row, 1, 1)
		I(c, x + w, -22 + row, 1, 1)
	end
	I(c, 11, -23, 10, 1)
	I(c, 3, -17, 26, 1)
	F(c, 4, -18, 24, 1, lt(accent, 0.2))
	F(c, 8, -16, 16, 2, glow)
	F(c, 11, -16, 10, 1, WHITE)
	I(c, 8, -14, 16, 1, alpha(glow, 0.45))
end)

decor("tube", { h = 74, oy = 42 }, function(c, p)
	local metal, glow = p("metal"), p("light_ceiling")
	halo(c, 16, -13, 15, 4, glow, 0.09)
	for _, x in ipairs({ 6, 25 }) do
		I(c, x, -42, 1, 20, alpha(INK, 0.7))
		for y = -40, -26, 3 do L(c, x, y, 1, 1, alpha(WHITE, 0.2)) end
	end
	B(c, 1, -23, 30, 4, metal, { r = 1 })
	L(c, 2, -23, 20, 1, lt(metal, 0.45))
	for x = 8, 22, 7 do F(c, x, -21, 3, 1, dk(metal, 0.3)) end
	F(c, 3, -18, 26, 2, alpha(glow, 0.95))
	F(c, 6, -18, 20, 1, WHITE)
	I(c, 2, -18, 1, 2)
	I(c, 29, -18, 1, 2)
	I(c, 3, -16, 26, 1, alpha(glow, 0.4))
end)

decor("chandelier", { w = 38, h = 80, ox = 3, oy = 48 }, function(c, p)
	local gold, glow, paper = p("gold"), p("lamp_glow"), p("paper")
	F(c, 15, -48, 2, 20, dk(gold, 0.25))
	for y = -47, -30, 3 do
		F(c, 15, y, 1, 2, gold)
		F(c, 16, y + 2, 1, 1, dk(gold, 0.45))
	end
	for _, x in ipairs({ 0, 8, 22, 30 }) do O.oval(c, x + 1, -31, 4, 3, alpha(glow, 0.2)) end
	-- the arms
	for x = 0, 31 do
		local sag = (x < 8 or x > 23) and 0 or 1
		F(c, x, -22 + sag, 1, 1, lt(gold, 0.25))
		F(c, x, -21 + sag, 1, 1, dk(gold, 0.2))
		I(c, x, -20 + sag, 1, 1, alpha(INK, 0.55))
	end
	O.ball(c, 16, -24, 6, 3, gold)
	L(c, 12, -25, 4, 1, lt(gold, 0.65))
	for _, x in ipairs({ 0, 8, 22, 30 }) do
		F(c, x - 1, -23, 4, 1, gold)
		F(c, x, -29, 2, 6, paper)
		F(c, x + 1, -29, 1, 6, dk(paper, 0.2))
		I(c, x - 1, -29, 1, 6, alpha(INK, 0.65))
		I(c, x + 2, -29, 1, 6, alpha(INK, 0.65))
		F(c, x, -32, 2, 3, glow)
		F(c, x, -31, 1, 2, WHITE)
		F(c, x, -33, 1, 1, alpha(p("window_warm"), 0.9))
	end
	for i = 0, 4 do -- the crystals
		local x, y = 5 + i * 5, -19 + i % 2 * 2
		F(c, x, y - 1, 1, 1, dk(gold, 0.1))
		F(c, x, y, 2, 3, p("shine"))
		L(c, x, y, 1, 2, alpha(WHITE, 0.85))
		F(c, x, y + 3, 1, 1, alpha(p("shine"), 0.4))
	end
	F(c, 15, -19, 2, 3, gold)
	F(c, 15, -16, 2, 2, p("shine"))
end)

decor("fan", { lv = 1, w = 46, h = 72, ox = 7, oy = 40, frames = 2 }, function(c, p, level, turn)
	local metal, wood, glow = p("metal"), p("desk_wood"), p("lamp_glow")
	F(c, 15, -40, 2, 14, INK)
	L(c, 15, -38, 1, 11, alpha(WHITE, 0.16))
	for _, q in ipairs({ { -6 + turn * 4, -27 }, { 20 - turn * 4, -25 } }) do
		B(c, q[1], q[2], 18, 3, wood, { r = 1 })
		O.grain(c, q[1] + 1, q[2], 16, 3, wood, 6, 3)
	end
	O.ball(c, 16, -24, 5, 4, metal)
	L(c, 13, -27, 4, 1, lt(metal, 0.5))
	B(c, 14, -21, 4, 2, glow, { r = 1, flat = true })
	F(c, 15, -21, 2, 1, WHITE)
end)

decor("garland", { lv = 1, h = 58, oy = 26, frames = 3 }, function(c, p, level, look)
	local function sag(x) return math.floor(math.sin(x / 32 * math.pi) * 6 + 0.5) end
	for x = 0, 31 do
		I(c, x, -26 + sag(x), 1, 1)
	end
	for i = 0, 3 do
		local x = 3 + i * 8
		local bulb = ({ p("window_warm"), p("window_neon"), p("water") })[1 + (i + look) % 3]
		local y = -25 + sag(x)
		O.oval(c, x + 1, y + 2, 4, 4, alpha(bulb, 0.2))
		F(c, x, y, 3, 1, p("metal_dark"))
		B(c, x, y + 1, 3, 3, bulb, { r = 1, flat = true })
		L(c, x, y + 1, 1, 2, lt(bulb, 0.6))
	end
end)

A.done()
