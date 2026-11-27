-- Soft furniture and the small standing things of the office (art_src/tiles).
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash
local B = O.block
local SHADOW = alpha(INK, 0.3)
local WHITE = A.color("pure_white")

local function stubs(c, y, xs, color)
	for _, x in ipairs(xs) do
		F(c, x, y, 2, 31 - y, color)
		I(c, x, 31, 2, 1)
		I(c, x - 1, y, 1, 31 - y)
		I(c, x + 2, y, 1, 31 - y)
	end
end

O.tile("sofa", { floors = O.ALL, frames = 2, w = 34, ox = 1, foot = { 0, 32 } }, function(c, p, level, look)
	local sofa, deep, gold = p("sofa"), p("sofa_dark"), p("gold")
	stubs(c, 29, { 2, 28 }, dk(deep, 0.5))
	-- the back
	B(c, 1, 3, 30, 14, deep, { r = 1 })
	F(c, 3, 4, 26, 1, lt(deep, 0.3))
	F(c, 15, 6, 1, 9, dk(deep, 0.22))
	F(c, 16, 6, 1, 9, lt(deep, 0.14))
	if level >= 3 then
		for _, q in ipairs({ { 9, 7 }, { 22, 7 } }) do
			F(c, q[1], q[2], 2, 2, dk(deep, 0.35))
			L(c, q[1], q[2], 1, 1, lt(deep, 0.35))
		end
	end
	-- the seat cushions
	B(c, 4, 15, 24, 11, sofa)
	F(c, 5, 16, 10, 1, lt(sofa, 0.36))
	F(c, 17, 16, 10, 1, lt(sofa, 0.36))
	F(c, 4, 21, 24, 1, dk(sofa, 0.16))
	F(c, 4, 22, 24, 1, lt(sofa, 0.14))
	F(c, 15, 16, 1, 10, dk(sofa, 0.34))
	F(c, 16, 17, 1, 9, lt(sofa, 0.1))
	F(c, 4, 26, 24, 3, deep)
	F(c, 4, 28, 24, 1, dk(deep, 0.3))
	I(c, 6, 29, 20, 1)
	-- the arms
	local arm = lt(sofa, 0.08)
	for _, x in ipairs({ 0, 26 }) do
		B(c, x, 10, 6, 19, arm, { r = 1 })
		F(c, x + 1, 10, 4, 1, lt(arm, 0.34))
		F(c, x, 13, 6, 1, dk(arm, 0.14))
		F(c, x + 1, 15, 1, 11, lt(arm, 0.14))
		F(c, x + 4, 15, 1, 12, dk(arm, 0.14))
		F(c, x, 27, 6, 2, dk(arm, 0.24))
		if level >= 3 then
			F(c, x + 2, 15, 2, 2, gold)
			L(c, x + 2, 15, 1, 1, lt(gold, 0.5))
		end
	end
	-- a cushion somebody left
	local cushion = look == 1 and p("window_warm") or p("note_b")
	S(c, 9, 15, 8, 1, SHADOW)
	B(c, 8, 8, 7, 7, cushion, { r = 1 })
	F(c, 11, 11, 1, 1, dk(cushion, 0.35))
	F(c, 9, 9, 2, 1, lt(cushion, 0.45))
	for _, q in ipairs({ { 8, 8 }, { 14, 8 }, { 8, 14 }, { 14, 14 } }) do F(c, q[1], q[2], 1, 1, dk(cushion, 0.4)) end
end)

O.tile("armchair", { floors = O.ALL, h = 33, oy = 1, foot = { 2, 28 } }, function(c, p, level)
	local soft, deep, gold = p("sofa"), p("sofa_dark"), p("gold")
	stubs(c, 29, { 5, 25 }, dk(deep, 0.5))
	B(c, 6, 0, 20, 18, deep, { r = 1 })
	F(c, 8, 1, 16, 1, lt(deep, 0.32))
	F(c, 10, 3, 12, 2, lt(soft, 0.15))
	L(c, 11, 3, 8, 1, lt(soft, 0.35))
	F(c, 9, 6, 1, 9, lt(deep, 0.12))
	F(c, 22, 6, 1, 9, dk(deep, 0.2))
	if level >= 3 then
		for _, x in ipairs({ 11, 16, 21 }) do
			F(c, x - 1, 8, 2, 2, gold)
			L(c, x - 1, 8, 1, 1, lt(gold, 0.55))
			S(c, x - 1, 10, 2, 1, dk(deep, 0.25))
		end
	else
		F(c, 15, 6, 1, 8, dk(deep, 0.2))
		F(c, 16, 6, 1, 8, lt(deep, 0.12))
	end
	B(c, 8, 15, 16, 11, soft)
	F(c, 10, 16, 12, 1, lt(soft, 0.35))
	F(c, 8, 21, 16, 1, dk(soft, 0.2))
	F(c, 8, 22, 16, 1, lt(soft, 0.14))
	F(c, 9, 26, 14, 3, deep)
	F(c, 9, 28, 14, 1, dk(deep, 0.3))
	I(c, 9, 29, 14, 1)
	local arm = lt(soft, 0.1)
	for _, x in ipairs({ 3, 23 }) do
		B(c, x, 10, 6, 19, arm, { r = 1 })
		F(c, x + 1, 10, 4, 1, lt(arm, 0.34))
		F(c, x, 13, 6, 1, dk(arm, 0.14))
		F(c, x + 1, 15, 1, 11, lt(arm, 0.14))
		F(c, x + 4, 15, 1, 12, dk(arm, 0.14))
		F(c, x, 27, 6, 2, dk(arm, 0.24))
	end
end)

local function carton(c, p, x, y, w, h, color, tape_at)
	B(c, x, y, w, h, color)
	F(c, x, y + 3, w, 1, dk(color, 0.18))
	F(c, x, y + 4, w, 1, lt(color, 0.1))
	local tape = p("box_tape")
	F(c, tape_at, y, 3, h, tape)
	L(c, tape_at, y, 1, h - 1, lt(tape, 0.35))
	F(c, tape_at + 2, y + 1, 1, h - 1, dk(tape, 0.14))
	F(c, tape_at, y + h - 1, 3, 1, dk(tape, 0.3))
	F(c, tape_at, y + 3, 3, 1, dk(tape, 0.12))
end

O.tile("boxes", { floors = O.ALL, frames = 4, foot = { 1, 30 } }, function(c, p, level, look)
	local box = p("box")
	carton(c, p, 2, 15, 17, 15, box, 9)
	carton(c, p, 18, 19, 12, 11, dk(box, 0.1), 22)
	I(c, 2, 30, 29, 1)
	S(c, 7 + look % 4, 15, 15, 2, SHADOW)
	carton(c, p, 6 + look % 4, 1, 15, 13, lt(box, 0.08), 12 + look % 4)
	-- labels, arrows and stains
	B(c, 4, 21, 4, 3, p("paper"), { r = 0, flat = true })
	F(c, 5, 22, 2, 1, p("paper_ink"))
	local mark = dk(box, 0.4)
	local x = 7 + look % 4
	F(c, x + 1, 8, 1, 3, mark)
	F(c, x, 9, 3, 1, mark)
	F(c, x, 11, 3, 1, mark)
	for i = 0, 1 do
		F(c, 25 + i * 3, 23, 1, 4, mark)
		F(c, 24 + i * 3, 24, 3, 1, mark)
	end
	F(c, 14, 26 - look % 3, 3, 2, dk(box, 0.1))
end)

O.tile("paper_stack", { lv = 1, frames = 8, h = 34, oy = 2, foot = { 3, 26 } }, function(c, p, level, look)
	local paper = p("paper")
	for _, pile in ipairs({ { 4, 6 + look % 3 }, { 17, 3 + (look * 2) % 5 } }) do
		for i = 0, pile[2] - 1 do
			local shift = (i * 3 + look) % 3 - 1
			local col = i % 4 ~= 0 and paper or p("folder_" .. (1 + i % 4))
			local x, y = pile[1] + shift, 27 - i * 4
			B(c, x, y, 10, 3, col, { r = 0, flat = true })
			F(c, x, y, 10, 1, lt(col, 0.4))
			F(c, x, y + 2, 10, 1, dk(col, 0.18))
			F(c, x + 9, y, 1, 3, dk(col, 0.12))
			if i % 4 ~= 0 then
				F(c, x + 1 + (i + look) % 3, y + 1, 4, 1, dk(col, 0.08))
			else
				F(c, x + 6, y + 1, 2, 1, paper)
			end
		end
		local top = 27 - (pile[2] - 1) * 4
		local x = pile[1] + ((pile[2] - 1) * 3 + look) % 3 - 1
		F(c, x + 2, top, 5, 1, p("paper_ink"))
	end
end)

O.tile("lamp", { floors = O.ALL, h = 46, oy = 14, foot = { 9, 14 } }, function(c, p, level)
	local pole, shade, glow = p("lamp_pole"), p("lamp_shade"), p("lamp_glow")
	O.leg(c, 15, -1, 2, 28, pole)
	for _, y in ipairs({ 6, 18 }) do
		F(c, 14, y, 4, 1, lt(pole, 0.25))
		I(c, 13, y, 1, 1)
		I(c, 18, y, 1, 1)
	end
	B(c, 11, 27, 10, 3, pole)
	L(c, 12, 27, 5, 1, lt(pole, 0.4))
	L(c, 11, 0, 10, 2, alpha(glow, 0.2))
	B(c, 12, -13, 8, 4, shade, { r = 1 })
	B(c, 9, -9, 14, 8, shade, { r = 1 })
	for x = 11, 21, 3 do F(c, x, -8, 1, 6, dk(shade, 0.12)) end
	F(c, 10, -8, 1, 5, lt(shade, 0.35))
	F(c, 9, -3, 14, 1, level >= 3 and p("gold") or dk(shade, 0.22))
	F(c, 11, -1, 10, 2, glow)
	L(c, 13, -1, 6, 1, WHITE)
	I(c, 10, -1, 1, 2, alpha(INK, 0.6))
	I(c, 21, -1, 1, 2, alpha(INK, 0.6))
	L(c, 17, 3, 1, 3, alpha(glow, 0.16))
	L(c, 14, 3, 1, 3, alpha(glow, 0.16))
end)

O.tile("bin", { floors = O.ALL, frames = 2, foot = { 8, 16 } }, function(c, p, level, look)
	local metal, dark, paper, ink = p("metal"), p("metal_dark"), p("paper"), p("paper_ink")
	-- crumpled paper sticking out
	O.ball(c, 13, 10, 3, 3, paper)
	O.ball(c, 19, 11, 3, 2, dk(paper, 0.1))
	F(c, 12, 9, 2, 1, ink)
	F(c, 14, 11, 1, 1, ink)
	F(c, 19, 10, 2, 1, dk(paper, 0.3))
	-- the wire basket, narrower at the bottom
	F(c, 9, 14, 14, 15, INK)
	I(c, 8, 14, 1, 11)
	I(c, 23, 14, 1, 11)
	I(c, 10, 29, 12, 1)
	for i = 0, 3 do
		local x = 10 + i * 3
		local col = i % 2 == 0 and metal or dark
		F(c, x, 14, 2, i % 3 == 0 and 14 or 15, col)
		F(c, x, 14, 1, 14, lt(col, 0.22))
		F(c, x, 27, 2, 1, dk(col, 0.3))
	end
	F(c, 9, 20, 14, 1, dk(metal, 0.15))
	F(c, 10, 21, 2, 1, lt(metal, 0.3))
	B(c, 8, 12, 16, 2, metal, { r = 1, top = 1, bottom = 1 })
	L(c, 9, 12, 9, 1, lt(metal, 0.5))
	if look == 0 then -- one throw that missed
		O.ball(c, 26, 28, 2, 2, paper)
		F(c, 25, 28, 2, 1, ink)
	end
end)

O.tile("coat_rack", { floors = O.ALL, h = 48, oy = 16, foot = { 8, 16 } }, function(c, p, level)
	local shade, accent = p("desk_shade"), p("accent")
	local pole = lt(INK, 0.22)
	O.leg(c, 15, -12, 2, 40, mix(shade, INK, 0.5))
	B(c, 9, 28, 14, 2, mix(shade, INK, 0.5), { r = 1, top = 1, bottom = 1 })
	B(c, 9, -10, 14, 2, shade, { r = 0, top = 1, bottom = 1 })
	F(c, 15, -14, 2, 3, shade)
	I(c, 15, -15, 2, 1)
	-- somebody's raincoat
	local coat = dk(accent, 0.35)
	B(c, 5, -7, 10, 22, coat, { r = 1 })
	F(c, 5, 15, 3, 1, coat)
	I(c, 5, 16, 3, 1)
	F(c, 9, -7, 2, 22, dk(accent, 0.55))
	F(c, 8, -7, 1, 7, lt(coat, 0.3))
	F(c, 11, -7, 1, 7, lt(coat, 0.2))
	F(c, 6, -4, 1, 17, lt(coat, 0.14))
	F(c, 13, -2, 1, 16, dk(coat, 0.2))
	for _, y in ipairs({ 2, 6, 10 }) do F(c, 11, y, 1, 1, lt(coat, 0.5)) end
	F(c, 12, 7, 2, 1, dk(coat, 0.35))
	-- a hat
	local hat = dk(shade, 0.35)
	B(c, 17, -15, 9, 5, hat, { r = 1 })
	F(c, 17, -12, 9, 1, dk(accent, 0.2))
	L(c, 19, -15, 4, 1, lt(hat, 0.4))
	I(c, 16, -11, 12, 2)
	F(c, 17, -11, 10, 1, lt(hat, 0.1))
	-- a scarf
	local scarf = p("tray_yellow")
	B(c, 19, -6, 4, 11, scarf, { r = 0 })
	for y = -4, 3, 3 do F(c, 19, y, 4, 1, dk(scarf, 0.25)) end
	F(c, 19, -6, 1, 10, lt(scarf, 0.3))
	F(c, 20, 5, 1, 2, dk(scarf, 0.2))
	F(c, 22, 5, 1, 2, dk(scarf, 0.2))
end)

O.tile("flipchart", { floors = O.ALL, frames = 3, h = 43, oy = 11, foot = { 4, 24 } }, function(c, p, level, look)
	local paper, dark = p("paper"), p("metal_dark")
	local leg = lt(INK, 0.2)
	O.leg(c, 15, 18, 2, 10, leg)
	for _, x in ipairs({ 7, 23 }) do O.leg(c, x, 17, 2, 14, leg) end
	B(c, 4, -10, 24, 27, paper, { r = 0, flat = true })
	F(c, 5, -7, 22, 1, dk(paper, 0.16))
	F(c, 27, -7, 1, 23, dk(paper, 0.12))
	F(c, 4, -10, 24, 3, dark)
	L(c, 4, -10, 24, 1, lt(dark, 0.35))
	for _, x in ipairs({ 8, 22 }) do F(c, x, -9, 2, 1, p("metal")) end
	F(c, 7, -4, 12, 2, p("tray_blue"))
	F(c, 7, -1, 8, 1, mix(p("paper_ink"), paper, 0.35))
	for i = 0, 3 do
		local extra = (look + i) % 3
		local x, y, h = 8 + i * 4, 11 - i * 3 - extra, 3 + i * 3 + extra
		local col = i == 3 and p("tray_red") or dark
		F(c, x, y, 3, h, col)
		F(c, x, y, 1, h, lt(col, 0.28))
		F(c, x, y, 3, 1, lt(col, 0.36))
	end
	F(c, 7, 13, 18, 1, p("paper_ink"))
	F(c, 6, 2, 1, 12, p("paper_ink"))
	B(c, 5, 17, 22, 1, p("metal"), { r = 0, flat = true })
	F(c, 8, 16, 3, 1, p("tray_red"))
	F(c, 12, 16, 3, 1, p("tray_blue"))
end)

O.tile("aquarium", { floors = O.ALL, h = 37, oy = 5, foot = { 0, 32 } }, function(c, p, level)
	local shade, water, tape = p("desk_shade"), p("water"), p("box_tape")
	B(c, 3, 17, 26, 13, shade)
	for _, x in ipairs({ 5, 18 }) do
		O.inset(c, x, 20, 9, 8, shade)
		O.raised(c, x + 1, 21, 7, 6, lt(shade, 0.05))
	end
	I(c, 15, 19, 2, 9)
	F(c, 13, 23, 1, 2, p("gold"))
	F(c, 18, 23, 1, 2, p("gold"))
	local deep = dk(water, 0.15)
	B(c, 2, -4, 28, 20, deep, { r = 1, flat = true })
	F(c, 2, 4, 28, 12, dk(water, 0.2))
	F(c, 2, 9, 28, 7, dk(water, 0.27))
	F(c, 2, -4, 28, 3, p("shine"))
	L(c, 3, -3, 26, 1, alpha(WHITE, 0.35))
	F(c, 2, -1, 28, 1, lt(deep, 0.3))
	-- gravel and weeds
	F(c, 2, 13, 28, 3, tape)
	for x = 3, 28, 3 do
		F(c, x, 13 + x % 2, 1, 1, dk(tape, 0.25))
		F(c, x + 1, 15 - x % 2, 1, 1, lt(tape, 0.35))
	end
	local weed = p("leaf_light")
	for _, x in ipairs({ 5, 25 }) do
		for i = 0, 4 do
			F(c, x + i % 2, 11 - i * 2, 2, 2, weed)
			F(c, x + i % 2 + 1, 12 - i * 2, 1, 1, p("leaf"))
		end
		F(c, x - 1, 9, 1, 2, p("leaf"))
	end
	-- the fish
	for _, fish in ipairs({ { 7, 2, p("food_a") }, { 18, 7, p("tray_yellow") }, { 11, 9, p("tray_red") } }) do
		local x, y, col = fish[1], fish[2], fish[3]
		F(c, x, y, 5, 3, col)
		F(c, x + 1, y - 1, 2, 1, dk(col, 0.15))
		F(c, x - 2, y, 1, 3, col)
		F(c, x - 1, y + 1, 1, 1, dk(col, 0.2))
		L(c, x + 1, y, 3, 1, lt(col, 0.4))
		S(c, x, y + 2, 5, 1, dk(col, 0.22))
		I(c, x + 3, y + 1, 1, 1)
	end
	F(c, 24, -1, 1, 1, p("paper"))
	F(c, 25, 2, 2, 2, p("shine"))
	L(c, 4, 0, 1, 10, alpha(WHITE, 0.35))
	L(c, 5, 1, 1, 4, alpha(WHITE, 0.2))
end)

O.tile("globe", { floors = O.ALL, h = 37, oy = 5, foot = { 6, 20 } }, function(c, p, level)
	local gold, shade, water = p("gold"), p("desk_shade"), p("water")
	local land = p("leaf_light")
	O.leg(c, 15, 18, 2, 10, dk(gold, 0.12))
	B(c, 9, 28, 14, 2, shade, { r = 1, top = 1, bottom = 1 })
	O.ball(c, 16, 7, 11, 11, water)
	local function patch(x, y, w, h)
		F(c, x, y + 1, w, h - 2, land)
		F(c, x + 1, y, w - 2, h, land)
		S(c, x + 1, y + h - 1, w - 2, 1, dk(land, 0.25))
		L(c, x + 1, y, math.max(1, w - 3), 1, lt(land, 0.25))
	end
	patch(9, 0, 7, 5)
	patch(13, 5, 5, 6)
	patch(19, 9, 6, 5)
	patch(20, -1, 4, 4)
	F(c, 7, 11, 2, 2, land)
	F(c, 16, 14, 2, 1, land)
	-- the brass ring
	F(c, 4, 6, 24, 1, gold)
	L(c, 5, 6, 10, 1, lt(gold, 0.55))
	F(c, 4, 7, 24, 1, alpha(dk(gold, 0.35), 0.8))
	I(c, 3, 6, 1, 1)
	I(c, 28, 6, 1, 1)
	F(c, 15, -5, 2, 1, gold)
	L(c, 10, -1, 3, 1, p("shine"))
	L(c, 8, 1, 1, 3, p("shine"))
	F(c, 15, 18, 2, 1, lt(gold, 0.4))
end)

-- a leaf cluster of the ficus
local function cluster(c, p, cx, cy, rx, ry)
	local leaf, light = p("leaf"), p("leaf_light")
	local deep = dk(leaf, 0.24)
	O.oval(c, cx, cy, rx, ry, dk(leaf, 0.6))
	O.oval(c, cx, cy, rx - 1, ry - 1, leaf)
	-- single leaves: lit ones above, shaded ones below
	for _, q in ipairs({ { -5, -3 }, { -1, -4 }, { -4, 0 }, { 2, -2 } }) do
		if math.abs(q[1]) < rx - 1 and math.abs(q[2]) < ry - 1 then
			F(c, cx + q[1], cy + q[2], 3, 1, light)
			F(c, cx + q[1] + 1, cy + q[2] + 1, 3, 1, light)
			F(c, cx + q[1] + 2, cy + q[2] + 2, 2, 1, deep)
		end
	end
	for _, q in ipairs({ { 2, 1 }, { -2, 2 }, { 4, -1 } }) do
		if q[1] < rx - 2 and q[2] < ry - 1 then
			F(c, cx + q[1], cy + q[2], 3, 1, deep)
			F(c, cx + q[1] - 1, cy + q[2] + 1, 3, 1, deep)
		end
	end
	if rx > 6 then F(c, cx + 1, cy + 1, 3, 2, light); F(c, cx + 2, cy + 3, 2, 1, deep) end
end

O.tile("ficus", { floors = O.ALL, h = 48, oy = 16, foot = { 5, 22 } }, function(c, p, level)
	local pot, gold, shade = p("pot"), p("gold"), p("desk_shade")
	local trunk = dk(shade, 0.3)
	F(c, 15, 6, 2, 14, trunk)
	F(c, 15, 6, 1, 14, lt(trunk, 0.25))
	I(c, 14, 8, 1, 11)
	I(c, 17, 8, 1, 11)
	F(c, 13, 11, 2, 1, trunk)
	F(c, 17, 13, 3, 1, trunk)
	B(c, 9, 21, 14, 9, pot)
	F(c, 18, 22, 4, 7, dk(pot, 0.16))
	F(c, 11, 23, 1, 4, lt(pot, 0.35))
	F(c, 10, 29, 12, 1, dk(pot, 0.35))
	local rim = level >= 3 and gold or lt(pot, 0.2)
	B(c, 8, 19, 16, 3, rim, { r = 1 })
	L(c, 9, 19, 8, 1, lt(rim, 0.45))
	F(c, 10, 18, 12, 1, A.hex("#4a2e22"))
	cluster(c, p, 12, 11, 6, 4)
	cluster(c, p, 22, 12, 5, 4)
	cluster(c, p, 16, 5, 11, 7)
	cluster(c, p, 9, -1, 8, 6)
	cluster(c, p, 23, 0, 8, 6)
	cluster(c, p, 16, -9, 9, 7)
end)

A.done()
