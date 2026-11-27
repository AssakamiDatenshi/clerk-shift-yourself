-- Things hanging on the walls (art_src/tiles/decor_*): transparent overlays of one cell.
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash
local B = O.block
local WHITE = A.color("pure_white")
local DROP = alpha(INK, 0.28)

local function decor(name, o, draw)
	if o.floors == nil and not o.lv then o.floors = O.ALL end
	O.tile("decor_" .. name, o, draw)
end

-- the shadow a thing throws on the wall
local function drop(c, x, y, w, h)
	S(c, x + 1, y + h + 1, w, 1, DROP)
	S(c, x + w + 1, y + 1, 1, h, DROP)
end

decor("pipe", { lv = 1 }, function(c, p) -- a riser with a red valve
	local metal, dark, red = p("metal"), p("metal_dark"), p("tray_red")
	S(c, 20, 8, 2, 22, DROP)
	F(c, 13, 6, 6, 24, metal)
	F(c, 14, 6, 2, 24, lt(metal, 0.38))
	F(c, 17, 6, 1, 24, dk(metal, 0.18))
	F(c, 18, 6, 1, 24, dk(metal, 0.32))
	I(c, 12, 6, 1, 24)
	I(c, 19, 6, 1, 24)
	for _, y in ipairs({ 8, 25 }) do
		B(c, 12, y, 8, 3, dark)
		L(c, 13, y, 3, 1, lt(metal, 0.45))
		F(c, 14, y + 1, 1, 1, metal)
		F(c, 18, y + 1, 1, 1, metal)
	end
	-- the hand wheel
	O.rows(16, 18, 8, 7, function(x, y, w) I(c, x, y, w, 1) end)
	O.oval(c, 16, 18, 7, 6, red)
	O.oval(c, 16, 18, 4, 3, INK)
	O.oval(c, 16, 18, 3, 2, metal)
	F(c, 15, 13, 2, 11, red)
	F(c, 10, 17, 12, 2, red)
	L(c, 11, 14, 3, 1, lt(red, 0.5))
	L(c, 10, 16, 1, 2, lt(red, 0.4))
	B(c, 15, 17, 3, 3, red, { r = 0, flat = true })
	L(c, 15, 17, 1, 1, lt(red, 0.6))
	F(c, 17, 19, 1, 1, dk(red, 0.3))
end)

decor("fusebox", { lv = 1 }, function(c, p)
	local metal, dark = p("metal"), p("metal_dark")
	for _, x in ipairs({ 10, 21 }) do
		F(c, x, 4, 1, 6, INK)
		L(c, x + 1, 5, 1, 4, alpha(lt(metal, 0.3), 0.6))
	end
	drop(c, 7, 10, 18, 17)
	B(c, 7, 10, 18, 17, metal)
	O.inset(c, 8, 11, 7, 15, lt(metal, 0.05))
	F(c, 15, 11, 1, 15, dark)
	F(c, 16, 11, 1, 15, lt(metal, 0.3))
	B(c, 17, 17, 2, 3, dk(dark, 0.3), { r = 0, flat = true })
	L(c, 17, 17, 1, 1, lt(metal, 0.4))
	local yellow = p("tray_yellow")
	B(c, 9, 13, 5, 5, yellow, { r = 0 })
	I(c, 12, 14, 1, 1)
	I(c, 11, 15, 1, 1)
	I(c, 12, 16, 1, 1)
	for y = 21, 24, 2 do F(c, 19, y, 4, 1, dk(metal, 0.3)) end
	for _, q in ipairs({ { 8, 11 }, { 23, 11 }, { 8, 25 }, { 23, 25 } }) do F(c, q[1], q[2], 1, 1, lt(metal, 0.5)) end
	F(c, 9, 22, 4, 1, dk(metal, 0.2))
	F(c, 21, 13, 1, 1, p("tray_red"))
end)

decor("vent", { lv = 1 }, function(c, p)
	local metal = p("metal")
	drop(c, 6, 13, 20, 12)
	B(c, 6, 13, 20, 12, metal)
	for row = 0, 3 do
		local y = 15 + row * 3
		F(c, 8, y, 16, 1, INK)
		F(c, 8, y + 1, 16, 1, lt(metal, 0.28))
	end
	for _, q in ipairs({ { 7, 14 }, { 24, 14 }, { 7, 23 }, { 24, 23 } }) do F(c, q[1], q[2], 1, 1, dk(metal, 0.45)) end
	S(c, 9, 26, 2, 3, alpha(INK, 0.16))
	S(c, 18, 26, 3, 2, alpha(INK, 0.12))
end)

decor("cobweb", { lv = 1 }, function(c, p)
	local web = alpha(p("shine"), 0.7)
	local faint = alpha(p("shine"), 0.4)
	for i = 0, 13 do
		F(c, i, 8 + i, 1, 1, web)
		F(c, i, 8 + (i * i) // 16, 1, 1, web)
		F(c, (i * i) // 16, 8 + i, 1, 1, web)
	end
	for _, ring in ipairs({ 5, 9, 12 }) do
		local col = ring == 12 and faint or web
		for i = 0, ring - 1 do
			local sag = (i > 1 and i < ring - 2) and -1 or 0
			F(c, i + sag, 8 + ring - i + sag, 1, 1, col)
		end
	end
	-- the spider
	F(c, 9, 14, 1, 5, faint)
	F(c, 8, 19, 3, 2, alpha(INK, 0.85))
	for _, q in ipairs({ { 7, 18 }, { 11, 18 }, { 7, 21 }, { 11, 21 } }) do F(c, q[1], q[2], 1, 1, alpha(INK, 0.7)) end
end)

decor("extinguisher", {}, function(c, p)
	local red, paper = p("tray_red"), p("paper")
	drop(c, 13, 14, 7, 14)
	F(c, 11, 17, 2, 2, p("metal_dark"))
	B(c, 13, 15, 7, 13, red, { r = 1 })
	F(c, 14, 16, 2, 10, p("shine"))
	L(c, 14, 17, 1, 7, alpha(WHITE, 0.4))
	F(c, 18, 16, 2, 11, dk(red, 0.2))
	B(c, 15, 12, 3, 2, p("metal_dark"), { r = 0, flat = true })
	I(c, 15, 11, 4, 1)
	I(c, 18, 13, 4, 2)
	F(c, 19, 13, 2, 1, p("metal"))
	for _, q in ipairs({ { 21, 15 }, { 22, 16 }, { 22, 17 }, { 22, 18 }, { 21, 19 } }) do I(c, q[1], q[2], 1, 1) end
	B(c, 14, 20, 5, 3, paper, { r = 0, flat = true })
	F(c, 15, 21, 3, 1, p("paper_ink"))
	F(c, 13, 26, 7, 1, dk(red, 0.35))
end)

decor("poster", { frames = 2 }, function(c, p, level, look)
	local paper, a, b, dark, ink = p("paper"), p("poster_a"), p("poster_b"), p("metal_dark"), p("paper_ink")
	drop(c, 8, 9, 16, 19)
	B(c, 8, 9, 16, 19, paper, { r = 0, flat = true })
	S(c, 8, 27, 16, 1, dk(paper, 0.16))
	if look == 0 then -- a mountain and a sun
		F(c, 10, 11, 12, 11, b)
		F(c, 10, 11, 12, 1, lt(b, 0.2))
		O.oval(c, 19, 14, 2, 2, a)
		F(c, 18, 13, 1, 1, lt(a, 0.4))
		for i = 0, 5 do
			F(c, 15 - i, 16 + i, i * 2 + 1, 1, dark)
			F(c, 15 - i, 16 + i, i + 1, 1, lt(dark, 0.18))
		end
		F(c, 14, 16, 3, 1, paper)
		F(c, 15, 17, 1, 1, paper)
	else -- a rising arrow
		F(c, 10, 11, 12, 11, a)
		F(c, 10, 11, 12, 1, lt(a, 0.2))
		for y = 13, 20, 3 do F(c, 10, y, 12, 1, dk(a, 0.08)) end
		for i = 0, 4 do
			F(c, 11 + i * 2, 19 - i * 2 + i % 2, 3, 2, dark)
		end
		F(c, 17, 11, 5, 2, dark)
		F(c, 20, 11, 2, 5, dark)
		L(c, 17, 11, 4, 1, lt(dark, 0.25))
	end
	F(c, 11, 23, 10, 2, dark)
	F(c, 13, 23, 1, 2, paper)
	F(c, 17, 23, 1, 2, paper)
	F(c, 12, 26, 8, 1, ink)
	for _, x in ipairs({ 9, 22 }) do F(c, x, 10, 1, 1, p("tray_red")) end
end)

decor("chart", { frames = 3 }, function(c, p, level, look) -- a whiteboard with a growth chart
	local paper, ink, metal = p("paper"), p("paper_ink"), p("metal")
	drop(c, 2, 8, 28, 19)
	B(c, 2, 8, 28, 19, metal)
	F(c, 3, 9, 26, 17, paper)
	F(c, 3, 9, 26, 1, dk(paper, 0.14))
	F(c, 5, 11, 1, 13, ink)
	F(c, 5, 23, 22, 1, ink)
	for y = 14, 20, 3 do F(c, 4, y, 1, 1, ink) end
	for i = 0, 3 do
		local h = 3 + i * 2 + (i + look) % 3
		local col = p(i % 2 == 1 and "tray_blue" or "poster_b")
		F(c, 8 + i * 5, 23 - h, 3, h, col)
		F(c, 8 + i * 5, 23 - h, 1, h, lt(col, 0.3))
		F(c, 8 + i * 5, 23 - h, 3, 1, lt(col, 0.35))
	end
	for i = 0, 7 do F(c, 7 + i * 2, 18 - i + i % 3, 2, 1, p("tray_red")) end
	L(c, 22, 10, 4, 1, WHITE)
	B(c, 9, 27, 14, 2, metal, { r = 0, flat = true })
	L(c, 9, 27, 14, 1, lt(metal, 0.35))
	F(c, 11, 26, 3, 1, p("tray_red"))
	F(c, 16, 26, 3, 1, p("tray_blue"))
end)

decor("screen", { lv = 3, frames = 8 }, function(c, p, level, look) -- a wall television
	local item, text = p("boss_item"), p("screen_text")
	drop(c, 2, 8, 28, 18)
	B(c, 2, 8, 28, 18, item, { r = 1 })
	F(c, 3, 8, 26, 1, lt(item, 0.3))
	O.inset(c, 4, 10, 24, 14, p("screen"))
	for y = 13, 21, 4 do F(c, 5, y, 22, 1, alpha(text, 0.14)) end
	for i = 0, 5 do
		local h = 2 + (i * 5 + look) % 8
		F(c, 5 + i * 4, 22 - h, 2, h, text)
		F(c, 5 + i * 4, 22 - h, 2, 1, lt(text, 0.45))
		F(c, 7 + i * 4, 23 - h, 1, h - 1, mix(text, p("screen"), 0.65))
	end
	F(c, 5, 11, 9, 1, p("my_screen_text"))
	F(c, 5, 12, 4, 1, mix(p("my_screen_text"), p("screen"), 0.5))
	for i = 0, 5 do L(c, 21 + i, 16 - i, 1, 1, alpha(WHITE, 0.22)) end
	F(c, 24, 25, 2, 1, p("tray_red"))
	F(c, 12, 26, 8, 1, dk(item, 0.2))
	I(c, 12, 27, 8, 1)
end)

decor("painting", { frames = 2 }, function(c, p, level, look)
	local gold = p("gold")
	drop(c, 4, 8, 24, 18)
	B(c, 4, 8, 24, 18, gold)
	L(c, 5, 8, 22, 1, lt(gold, 0.55))
	O.inset(c, 6, 10, 20, 14, dk(gold, 0.2))
	for _, q in ipairs({ { 4, 8 }, { 26, 8 }, { 4, 24 }, { 26, 24 } }) do
		F(c, q[1], q[2], 2, 2, lt(gold, 0.3))
		F(c, q[1] + 1, q[2] + 1, 1, 1, dk(gold, 0.3))
	end
	for x = 9, 22, 4 do
		F(c, x, 9, 1, 1, dk(gold, 0.25))
		F(c, x, 24, 1, 1, lt(gold, 0.3))
	end
	F(c, 7, 11, 18, 12, p("sky_low"))
	if look == 0 then -- an abstract canvas
		local a, b = p("poster_a"), p("poster_b")
		F(c, 9, 13, 6, 8, a)
		F(c, 9, 13, 6, 1, lt(a, 0.3))
		F(c, 9, 17, 6, 1, dk(a, 0.18))
		F(c, 17, 11, 5, 6, b)
		F(c, 17, 11, 1, 6, lt(b, 0.28))
		O.oval(c, 19, 19, 3, 3, p("note_a"))
		F(c, 18, 21, 2, 1, dk(p("note_a"), 0.2))
		for i = 0, 8 do F(c, 12 + i, 22 - i, 1, 1, INK) end
		F(c, 22, 14, 2, 2, p("boss_item"))
	else -- mountains at dusk
		F(c, 7, 11, 18, 3, dk(p("sky_low"), 0.12))
		local warm = p("window_warm")
		O.oval(c, 20, 15, 2, 2, warm)
		F(c, 19, 14, 1, 1, lt(warm, 0.5))
		local near, far = p("skyline_near"), p("skyline_far")
		for row = 0, 5 do
			F(c, 12 - row, 17 + row, row * 2 + 1, 1, near)
			F(c, 12 - row, 17 + row, row, 1, lt(near, 0.2))
		end
		F(c, 11, 17, 3, 1, p("paper"))
		for row = 0, 3 do F(c, 20 - row, 19 + row, row * 2 + 1, 1, far) end
		F(c, 7, 22, 18, 1, far)
		F(c, 9, 21, 3, 1, mix(far, warm, 0.35))
	end
end)

decor("sconce", {}, function(c, p) -- a wall lamp with a fan of light under it
	local glow, gold, shade = p("lamp_glow"), p("gold"), p("lamp_shade")
	for row = 0, 3 do
		F(c, 12 - row * 2, 19 + row * 3, 8 + row * 4, 3, alpha(glow, 0.34 - row * 0.07))
		F(c, 11 - row * 2, 20 + row * 3, 1, 2, alpha(glow, 0.14 - row * 0.03))
		F(c, 20 + row * 2, 20 + row * 3, 1, 2, alpha(glow, 0.14 - row * 0.03))
	end
	B(c, 14, 8, 4, 2, gold, { r = 0 })
	I(c, 11, 10, 10, 1)
	F(c, 11, 11, 10, 2, shade)
	I(c, 10, 11, 1, 2)
	I(c, 21, 11, 1, 2)
	B(c, 10, 13, 12, 4, shade, { r = 0, flat = true })
	F(c, 11, 11, 3, 5, lt(shade, 0.35))
	for x = 15, 21, 3 do F(c, x, 12, 1, 5, dk(shade, 0.14)) end
	F(c, 10, 16, 12, 1, gold)
	F(c, 10, 17, 12, 1, glow)
	L(c, 13, 17, 6, 1, WHITE)
	B(c, 15, 18, 2, 2, gold, { r = 0, flat = true })
	L(c, 15, 18, 1, 1, lt(gold, 0.55))
end)

decor("calendar", {}, function(c, p)
	local paper, ink, red = p("paper"), p("paper_ink"), p("tray_red")
	drop(c, 9, 10, 14, 16)
	B(c, 9, 10, 14, 16, paper, { r = 0, flat = true })
	F(c, 9, 10, 14, 4, red)
	F(c, 9, 10, 14, 1, lt(red, 0.3))
	F(c, 9, 13, 14, 1, dk(red, 0.2))
	F(c, 13, 11, 6, 1, paper)
	for _, x in ipairs({ 11, 20 }) do
		I(c, x, 8, 1, 3)
		F(c, x, 8, 1, 1, p("metal"))
	end
	for row = 0, 2 do
		for col = 0, 3 do
			F(c, 11 + col * 3, 16 + row * 3, 2, 1, col == 3 and mix(ink, red, 0.5) or ink)
		end
	end
	F(c, 13, 18, 4, 1, red)
	F(c, 13, 21, 4, 1, red)
	F(c, 13, 19, 1, 2, red)
	F(c, 16, 19, 1, 2, red)
	F(c, 19, 25, 3, 1, dk(paper, 0.2))
	F(c, 21, 23, 1, 2, dk(paper, 0.2))
end)

decor("portrait", {}, function(c, p) -- the portrait over the office: the man in black shades
	local gold, red, item, skin = p("gold"), p("chair_dark"), p("boss_item"), p("box_tape")
	drop(c, 6, 5, 20, 22)
	B(c, 6, 5, 20, 22, gold)
	L(c, 7, 5, 18, 1, lt(gold, 0.55))
	for y = 8, 24, 4 do
		F(c, 6, y, 1, 2, dk(gold, 0.2))
		F(c, 25, y, 1, 2, dk(gold, 0.3))
	end
	O.inset(c, 8, 7, 16, 18, red)
	F(c, 9, 8, 14, 16, red)
	F(c, 9, 8, 4, 6, lt(red, 0.12))
	-- the suit, the shirt and the red tie
	F(c, 11, 18, 10, 7, item)
	F(c, 10, 20, 12, 5, item)
	F(c, 14, 18, 4, 3, p("paper"))
	F(c, 15, 18, 2, 7, p("tray_red"))
	F(c, 15, 18, 1, 5, lt(p("tray_red"), 0.25))
	F(c, 13, 19, 1, 4, lt(item, 0.25))
	F(c, 18, 19, 1, 4, lt(item, 0.25))
	-- the head
	F(c, 12, 10, 8, 8, skin)
	F(c, 13, 17, 6, 1, dk(skin, 0.14))
	F(c, 19, 11, 1, 6, dk(skin, 0.18))
	F(c, 11, 8, 10, 3, p("boss_shade"))
	F(c, 12, 8, 6, 1, lt(p("boss_shade"), 0.25))
	F(c, 11, 11, 1, 3, p("boss_shade"))
	F(c, 20, 11, 1, 3, p("boss_shade"))
	F(c, 12, 12, 8, 2, item)
	L(c, 13, 12, 2, 1, p("shine"))
	F(c, 16, 14, 1, 2, dk(skin, 0.14))
	F(c, 14, 16, 4, 1, red)
	F(c, 13, 25, 6, 2, lt(gold, 0.25))
	F(c, 14, 26, 4, 1, dk(gold, 0.4))
end)

decor("exit", { lv = 2 }, function(c, p)
	local leaf, paper = p("leaf"), p("paper")
	F(c, 5, 7, 22, 13, alpha(lt(leaf, 0.4), 0.18))
	B(c, 7, 9, 18, 9, leaf, { r = 1 })
	-- a running man and the arrow to the way out
	F(c, 11, 10, 2, 2, paper)
	F(c, 10, 12, 3, 2, paper)
	F(c, 9, 13, 1, 1, paper)
	F(c, 13, 13, 1, 1, paper)
	F(c, 10, 14, 1, 2, paper)
	F(c, 12, 14, 1, 1, paper)
	F(c, 13, 15, 1, 2, paper)
	F(c, 9, 16, 1, 1, paper)
	F(c, 15, 13, 7, 1, paper)
	F(c, 19, 11, 1, 5, paper)
	F(c, 20, 12, 1, 3, paper)
end)

decor("map", {}, function(c, p)
	local sky, land, red = p("sky"), p("leaf_light"), p("tray_red")
	drop(c, 3, 8, 26, 18)
	B(c, 3, 8, 26, 18, sky, { r = 0, flat = true })
	for y = 12, 22, 5 do S(c, 3, y, 26, 1, alpha(dk(sky, 0.4), 0.25)) end
	for x = 9, 23, 7 do S(c, x, 8, 1, 18, alpha(dk(sky, 0.4), 0.25)) end
	for _, q in ipairs({ { 6, 11, 7, 5 }, { 9, 15, 4, 8 }, { 17, 10, 9, 6 }, { 20, 15, 4, 5 }, { 25, 21, 3, 3 } }) do
		local x, y, w, h = q[1], q[2], q[3], q[4]
		F(c, x, y + 1, w, h - 2, land)
		F(c, x + 1, y, w - 2, h, land)
		F(c, x + 1, y + h - 1, w - 2, 1, dk(land, 0.22))
		F(c, x + 1, y, math.max(1, w - 3), 1, lt(land, 0.22))
	end
	F(c, 15, 12, 2, 1, land)
	for _, q in ipairs({ { 8, 13 }, { 20, 12 }, { 22, 18 } }) do
		F(c, q[1], q[2], 2, 2, red)
		L(c, q[1], q[2], 1, 1, lt(red, 0.55))
		S(c, q[1] + 1, q[2] + 2, 1, 1, DROP)
	end
	for _, q in ipairs({ { 10, 13, 20, 13 }, { 22, 13, 23, 18 } }) do
		for x = q[1], q[3], 2 do F(c, x, q[2] + (x - q[1]) * (q[4] - q[2]) // math.max(1, q[3] - q[1]), 1, 1, dk(red, 0.15)) end
	end
	for _, x in ipairs({ 3, 28 }) do F(c, x, 8, 1, 18, p("desk_shade")) end
end)

decor("notes", { frames = 2 }, function(c, p, level, look)
	local spots = { { 3, 9, "note_a" }, { 13, 11, "note_b" }, { 22, 8, "note_a" }, { 7, 19, "note_b" }, { 18, 20, "paper" } }
	for i, s in ipairs(spots) do
		local x, y, col = s[1] + (look + i - 1) % 2, s[2], p(s[3])
		drop(c, x, y, 7, 7)
		B(c, x, y, 7, 7, col, { r = 0, flat = true })
		F(c, x, y, 7, 1, lt(col, 0.3))
		S(c, x + 5, y + 6, 2, 1, dk(col, 0.25))
		S(c, x + 6, y + 5, 1, 1, dk(col, 0.25))
		F(c, x + 2, y + 3, 4, 1, p("paper_ink"))
		if i % 2 == 1 then F(c, x + 1, y + 5, 3, 1, mix(p("paper_ink"), col, 0.4)) end
		F(c, x + 3, y, 2, 1, p("tray_red"))
		L(c, x + 3, y, 1, 1, lt(p("tray_red"), 0.5))
	end
end)

decor("wall_shelf", { frames = 3 }, function(c, p, level, look)
	local shade = p("desk_shade")
	for _, y in ipairs({ 16, 26 }) do
		S(c, 4, y + 3, 26, 1, DROP)
		B(c, 3, y, 26, 2, shade, { r = 0, top = 1, bottom = 1 })
		for _, x in ipairs({ 5, 25 }) do
			F(c, x, y + 3, 2, 2, dk(shade, 0.35))
			I(c, x, y + 5, 2, 1, alpha(INK, 0.6))
		end
	end
	for i = 0, 4 do
		local col = p("folder_" .. (1 + i % 4))
		local x, y, h = 5 + i * 4, 9 + (i + look) % 3, 6 - (i + look) % 3
		B(c, x, y, 3, h, col, { r = 0, flat = true })
		F(c, x, y, 1, h, lt(col, 0.3))
		F(c, x + 1, y + 1, 1, 2, p("paper"))
	end
	local pot, leaf = p("pot"), p("leaf_light")
	B(c, 6, 22, 5, 3, pot, { r = 0 })
	O.ball(c, 8, 20, 4, 2, leaf)
	F(c, 7, 19, 2, 1, lt(leaf, 0.4))
	F(c, 5, 22, 1, 2, p("leaf"))
	local box = p("box")
	B(c, 17, 20, 9, 5, box, { r = 0 })
	F(c, 20, 20, 3, 5, p("box_tape"))
end)

decor("aircon", {}, function(c, p)
	local body, deep = p("appliance"), p("appliance_dark")
	drop(c, 3, 9, 26, 9)
	B(c, 3, 9, 26, 9, body, { r = 1 })
	F(c, 4, 10, 24, 1, lt(body, 0.35))
	for row = 0, 1 do
		F(c, 6, 13 + row * 2, 20, 1, deep)
		F(c, 6, 14 + row * 2, 20, 1, lt(body, 0.25))
	end
	F(c, 24, 11, 2, 1, p("screen_text"))
	F(c, 6, 11, 5, 1, dk(body, 0.2))
	local air = alpha(p("shine"), 0.5)
	for i = 0, 2 do
		local x, y = 8 + i * 7, 19 + i % 2
		F(c, x, y, 1, 2, air)
		F(c, x + 1, y + 2, 1, 2, air)
		F(c, x, y + 4, 1, 1, alpha(p("shine"), 0.3))
	end
end)

decor("hooks", {}, function(c, p)
	local shade, gold = p("desk_shade"), p("gold")
	drop(c, 3, 11, 26, 3)
	B(c, 3, 11, 26, 3, shade, { r = 0, top = 1, bottom = 1 })
	for i = 0, 4 do
		local x = 6 + i * 5
		F(c, x, 14, 1, 3, INK)
		F(c, x + 1, 16, 1, 1, INK)
		F(c, x, 12, 1, 1, lt(shade, 0.5))
	end
	local coat = dk(p("accent"), 0.3)
	S(c, 11, 18, 1, 10, DROP)
	B(c, 5, 16, 6, 11, coat, { r = 1 })
	F(c, 7, 16, 2, 4, dk(coat, 0.3))
	F(c, 8, 20, 1, 7, dk(coat, 0.25))
	F(c, 6, 18, 1, 8, lt(coat, 0.2))
	for i = 0, 1 do
		local x = 15 + i * 5
		B(c, x, 17, 3, 3, gold, { r = 1 })
		L(c, x, 17, 1, 1, lt(gold, 0.55))
		I(c, x + 1, 18, 1, 1)
		F(c, x + 1, 20, 1, 4, gold)
		F(c, x + 2, 22, 1, 1, dk(gold, 0.2))
		F(c, x + 2, 23, 1, 1, dk(gold, 0.2))
	end
end)

decor("socket", {}, function(c, p)
	local paper = p("paper")
	drop(c, 11, 17, 10, 7)
	B(c, 11, 17, 10, 7, paper)
	for _, x in ipairs({ 13, 17 }) do
		F(c, x - 1, 18, 3, 4, dk(paper, 0.12))
		F(c, x, 19, 1, 2, INK)
	end
	F(c, 15, 22, 2, 1, p("paper_ink"))
	B(c, 16, 19, 3, 3, INK, { r = 1, flat = true })
	for i = 0, 8 do
		I(c, 17 + i, 22 + i * i // 8, 2, 2)
		L(c, 17 + i, 22 + i * i // 8, 1, 1, alpha(WHITE, 0.18))
	end
end)

decor("certificates", {}, function(c, p)
	local gold, paper, ink = p("gold"), p("paper"), p("paper_ink")
	for _, q in ipairs({ { 3, 9, 10, 12 }, { 15, 8, 13, 9 }, { 16, 20, 10, 7 } }) do
		local x, y, w, h = q[1], q[2], q[3], q[4]
		drop(c, x, y, w, h)
		B(c, x, y, w, h, gold, { r = 0 })
		L(c, x, y, w - 1, 1, lt(gold, 0.55))
		O.inset(c, x + 1, y + 1, w - 2, h - 2, paper)
		F(c, x + 2, y + 2, w - 4, h - 4, paper)
		F(c, x + 3, y + 3, w - 6, 1, dk(ink, 0.2))
		F(c, x + 3, y + 5, w - 6, 1, ink)
		if h > 9 then
			F(c, x + 3, y + 7, w - 7, 1, ink)
		end
	end
	local red = p("tray_red")
	F(c, 7, 17, 2, 2, red)
	L(c, 7, 17, 1, 1, lt(red, 0.5))
	F(c, 6, 19, 1, 1, red)
	F(c, 9, 19, 1, 1, red)
	F(c, 23, 14, 2, 2, gold)
end)

decor("whiteboard", { lv = 3, frames = 8 }, function(c, p, level, look)
	local paper, metal, blue, red = p("paper"), p("metal"), p("tray_blue"), p("tray_red")
	drop(c, 1, 8, 30, 19)
	B(c, 1, 8, 30, 19, metal, { r = 0 })
	F(c, 2, 9, 28, 17, paper)
	F(c, 2, 9, 28, 1, dk(paper, 0.14))
	for row = 0, 2 do
		local w = 9 + (row * 5 + look) % 8
		F(c, 4, 11 + row * 4, w, 1, blue)
		F(c, 5 + (look + row * 3) % 5, 11 + row * 4, 1, 1, paper)
		F(c, 4, 12 + row * 4, w // 2, 1, mix(blue, paper, 0.75))
	end
	O.oval(c, 24, 15, 5, 4, red)
	O.oval(c, 24, 15, 4, 3, paper)
	F(c, 22, 14, 1, 1, red)
	F(c, 23, 15, 3, 1, red)
	F(c, 17, 22, 9, 1, p("paper_ink"))
	F(c, 25, 21, 1, 3, p("paper_ink"))
	for i = 0, 2 do
		local col = p(i % 2 == 1 and "tray_yellow" or "tray_red")
		F(c, 5 + i * 6, 23, 4, 3, col)
		F(c, 5 + i * 6, 23, 4, 1, lt(col, 0.4))
		S(c, 6 + i * 6, 26, 4, 1, alpha(INK, 0.2))
	end
	L(c, 26, 10, 3, 1, WHITE)
	F(c, 3, 27, 26, 1, lt(metal, 0.3))
	I(c, 3, 28, 26, 1)
end)

decor("menu", { lv = 2, frames = 3 }, function(c, p, level, look)
	local shade, paper = p("desk_shade"), p("paper")
	drop(c, 5, 7, 22, 21)
	B(c, 5, 7, 22, 21, shade)
	O.inset(c, 7, 9, 18, 17, p("screen"))
	F(c, 11, 11, 10, 2, p("tray_yellow"))
	F(c, 13, 11, 1, 2, p("screen"))
	F(c, 17, 11, 1, 2, p("screen"))
	for row = 0, 3 do
		local y = 15 + row * 3
		F(c, 9, y, 9 + (row + look) % 3, 1, paper)
		F(c, 12 + (row + look) % 3, y, 1, 1, p("screen"))
		F(c, 21, y, 2, 1, row == look and p("tray_yellow") or paper)
	end
	for _, q in ipairs({ { 6, 8 }, { 25, 8 }, { 6, 26 }, { 25, 26 } }) do F(c, q[1], q[2], 1, 1, lt(shade, 0.5)) end
end)

decor("mirror", {}, function(c, p)
	local gold, sky = p("gold"), p("sky")
	drop(c, 8, 7, 16, 21)
	B(c, 8, 7, 16, 21, gold, { r = 1 })
	L(c, 9, 7, 14, 1, lt(gold, 0.6))
	F(c, 13, 5, 6, 2, gold)
	L(c, 14, 5, 3, 1, lt(gold, 0.55))
	I(c, 13, 4, 6, 1)
	O.inset(c, 10, 9, 12, 17, sky)
	F(c, 11, 19, 10, 6, dk(sky, 0.1))
	for i = 0, 5 do F(c, 11 + i, 19 - i, 2, 2, p("shine")) end
	for i = 0, 3 do L(c, 15 + i, 22 - i, 1, 1, alpha(WHITE, 0.55)) end
	L(c, 12, 15, 2, 1, WHITE)
	for y = 10, 24, 4 do
		F(c, 8, y, 1, 1, dk(gold, 0.3))
		F(c, 23, y, 1, 1, dk(gold, 0.35))
	end
end)

decor("neon", { lv = 5 }, function(c, p)
	local neon = p("window_neon")
	F(c, 3, 10, 26, 16, alpha(neon, 0.14))
	F(c, 4, 11, 24, 14, alpha(neon, 0.2))
	for _, q in ipairs({ { 6, 13, 2, 10 }, { 6, 13, 8, 2 }, { 6, 21, 8, 2 }, { 17, 13, 2, 10 }, { 17, 21, 9, 2 } }) do
		F(c, q[1] - 1, q[2] - 1, q[3] + 2, q[4] + 2, alpha(neon, 0.45))
	end
	for _, q in ipairs({ { 6, 13, 2, 10 }, { 6, 13, 8, 2 }, { 6, 21, 8, 2 }, { 17, 13, 2, 10 }, { 17, 21, 9, 2 } }) do
		F(c, q[1], q[2], q[3], q[4], neon)
		if q[3] > q[4] then F(c, q[1] + 1, q[2], q[3] - 2, 1, lt(neon, 0.7))
		else F(c, q[1], q[2] + 1, 1, q[4] - 2, lt(neon, 0.7)) end
	end
	for _, q in ipairs({ { 4, 12 }, { 27, 24 } }) do F(c, q[1], q[2], 1, 1, p("metal")) end
end)

decor("duct", { lv = 1, frames = 8 }, function(c, p, level, look)
	local metal, dark = p("metal"), p("metal_dark")
	for _, y in ipairs({ 11, 20 }) do
		local col = dk(metal, y > 15 and 0.1 or 0)
		I(c, 0, y - 1, 32, 1)
		F(c, 0, y, 32, 4, col)
		F(c, 0, y, 32, 1, lt(metal, 0.35))
		F(c, 0, y + 1, 32, 1, lt(col, 0.12))
		F(c, 0, y + 3, 32, 1, dk(col, 0.25))
		I(c, 0, y + 4, 32, 1)
		S(c, 0, y + 5, 32, 1, DROP)
		local x = (look * 7 + y) % 24 + 2
		B(c, x, y - 1, 3, 6, dark, { r = 0 })
		F(c, x + 1, y + 1, 1, 1, lt(metal, 0.4))
		F(c, (x + 13) % 31, y, 1, 4, dk(col, 0.2))
	end
end)

decor("nameplate", {}, function(c, p) -- the hero's name beside his door
	local gold = p("gold")
	drop(c, 7, 13, 18, 9)
	B(c, 7, 13, 18, 9, gold, { r = 1 })
	L(c, 8, 13, 14, 1, lt(gold, 0.6))
	O.inset(c, 8, 14, 16, 7, dk(gold, 0.06))
	F(c, 10, 16, 12, 1, INK)
	F(c, 13, 16, 1, 1, gold)
	F(c, 18, 16, 1, 1, gold)
	F(c, 12, 19, 8, 1, alpha(INK, 0.85))
	for _, x in ipairs({ 8, 23 }) do F(c, x, 17, 1, 1, lt(gold, 0.45)) end
end)

A.done()
