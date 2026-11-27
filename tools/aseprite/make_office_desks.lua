-- Desks, tables and seats of the office (art_src/tiles).
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash
local B = O.block
local SHADOW = alpha(INK, 0.3)

-- the body of a writing desk: a thick top and a front with a drawer
local function desk_body(c, p, level, top_y, top_h, front_h, seed)
	local wood, shade = p("desk_wood"), p("desk_shade")
	local fy = top_y + top_h + 1
	for _, x in ipairs({ 2, 27 }) do O.leg(c, x, fy + front_h, 3, 31 - fy - front_h, dk(shade, 0.42)) end
	B(c, 1, top_y, 30, top_h, wood)
	O.grain(c, 2, top_y + 2, 28, top_h - 4, wood, seed, 6)
	S(c, 1, top_y + top_h - 3, 30, 1, lt(wood, 0.1))
	B(c, 1, fy, 30, front_h, shade)
	S(c, 1, fy, 30, 1, dk(shade, 0.3))
	return fy
end

-- one small thing on a desk; x is the left edge of its place
local function desk_item(c, p, level, item, x)
	local paper, ink = p("paper"), p("paper_ink")
	local gold = p("gold")
	if item == 0 then -- a sheet in work
		S(c, x + 2, 12, 5, 1, SHADOW)
		O.sheet(c, x + 1, 6, 4, 6, p, 0)
		F(c, x + 2, 8, 2, 1, ink)
		F(c, x + 2, 10, 2, 1, ink)
	elseif item == 1 then -- a pile of folders
		S(c, x, 11, 8, 1, SHADOW)
		for i = 0, 2 do
			local col = p("folder_" .. (1 + i))
			local fx = x + i % 2
			B(c, fx, 9 - i * 3, 6, 2, col, { r = 0, top = 1, bottom = 1 })
			F(c, fx + 4, 9 - i * 3, 1, 2, paper)
		end
	elseif item == 2 then -- a photo of somebody dear
		local frame = level >= 3 and gold or p("desk_shade")
		S(c, x + 1, 11, 7, 1, SHADOW)
		B(c, x, 3, 6, 8, frame)
		F(c, x + 1, 4, 4, 6, p("sky"))
		F(c, x + 2, 5, 2, 2, p("food_b"))
		F(c, x + 2, 5, 2, 1, dk(p("food_b"), 0.35))
		F(c, x + 1, 8, 4, 2, p("mug"))
		F(c, x + 2, 7, 2, 1, p("mug"))
		L(c, x + 4, 4, 1, 2, alpha(A.color("pure_white"), 0.6))
	elseif item == 3 then -- a cactus
		S(c, x + 2, 12, 5, 1, SHADOW)
		B(c, x + 1, 8, 4, 4, p("pot"))
		F(c, x + 1, 9, 4, 1, lt(p("pot"), 0.25))
		B(c, x + 2, 2, 2, 5, p("leaf_light"), { r = 0, flat = true })
		S(c, x + 3, 2, 1, 5, p("leaf"))
		I(c, x - 1, 4, 3, 1)
		F(c, x, 4, 2, 2, p("leaf"))
		L(c, x, 4, 1, 1, p("leaf_light"))
		F(c, x + 2, 1, 2, 1, p("tray_red"))
		L(c, x + 2, 4, 1, 1, lt(p("leaf_light"), 0.45))
	elseif item == 4 then -- a calculator
		S(c, x + 1, 13, 6, 1, SHADOW)
		B(c, x, 6, 6, 7, p("keyboard"))
		F(c, x + 1, 7, 4, 2, p("screen"))
		F(c, x + 3, 7, 2, 1, p("screen_text"))
		for row = 0, 1 do
			for col = 0, 2 do I(c, x + 1 + col * 2, 10 + row * 2, 1, 1, alpha(INK, col == 2 and row == 1 and 1 or 0.75)) end
		end
		F(c, x + 5, 11, 1, 1, p("tray_red"))
	elseif item == 5 then -- a pile of paper that grows
		S(c, x + 1, 11, 7, 1, SHADOW)
		for i = 0, 3 do
			local fx = x + (i * 2) % 3
			B(c, fx, 9 - i * 2, 5, 2, paper, { r = 0, flat = true })
			S(c, fx, 10 - i * 2, 5, 1, dk(paper, 0.14))
		end
		F(c, x + 1, 3, 3, 1, ink)
	elseif item == 6 then -- a mug
		S(c, x + 1, 12, 5, 1, SHADOW)
		O.mug(c, x, 7, p("mug"), true, p("shine"))
	elseif item == 7 then -- a lamp: the green banker's one upstairs
		local post = level >= 3 and gold or p("metal_dark")
		local hood = level >= 3 and p("leaf_light") or p("lamp_shade")
		L(c, x - 1, 7, 6, 3, alpha(p("lamp_glow"), 0.14))
		I(c, x + 1, 4, 1, 8)
		I(c, x + 3, 4, 1, 8)
		F(c, x + 2, 4, 1, 8, post)
		B(c, x, 11, 5, 2, p("metal_dark"), { r = 0 })
		B(c, x - 1, 1, 6, 3, hood)
		L(c, x, 1, 3, 1, lt(hood, 0.45))
		F(c, x, 4, 4, 1, p("lamp_glow"))
	elseif item == 8 then -- a pencil cup
		S(c, x + 2, 12, 5, 1, SHADOW)
		B(c, x + 1, 7, 4, 5, p("tray_blue"))
		L(c, x + 2, 8, 1, 3, lt(p("tray_blue"), 0.35))
		for _, q in ipairs({ { 1, 3, 4, "tray_yellow" }, { 3, 2, 5, "tray_red" } }) do
			I(c, x + q[1] - 1, q[2] + 1, 1, q[3] - 1, alpha(INK, 0.7))
			F(c, x + q[1], q[2], 1, q[3], p(q[4]))
			F(c, x + q[1], q[2], 1, 1, A.hex("#e8c9a0"))
		end
		F(c, x + 4, 4, 1, 3, paper)
	elseif item == 9 then -- lunch brought from home
		S(c, x + 1, 12, 7, 1, SHADOW)
		B(c, x, 8, 6, 4, p("food_b"))
		F(c, x, 9, 6, 1, p("leaf_light"))
		F(c, x + 1, 10, 4, 1, p("food_a"))
		B(c, x + 2, 3, 3, 4, p("water"))
		L(c, x + 2, 4, 1, 2, alpha(A.color("pure_white"), 0.65))
		F(c, x + 2, 3, 3, 1, dk(p("water"), 0.25))
	elseif item == 10 then -- a telephone
		local black = p("boss_item")
		S(c, x + 1, 12, 7, 1, SHADOW)
		B(c, x, 7, 6, 5, black)
		B(c, x - 1, 4, 8, 2, black, { r = 1, top = 1, bottom = 1 })
		L(c, x, 4, 5, 1, lt(black, 0.4))
		F(c, x + 2, 8, 2, 2, paper)
		F(c, x + 2, 9, 1, 1, dk(paper, 0.4))
		L(c, x + 1, 7, 1, 4, lt(black, 0.25))
		F(c, x + 4, 10, 1, 1, p("tray_red"))
	else -- a pot plant, a small cup of gold upstairs
		if level >= 3 then
			S(c, x + 1, 12, 7, 1, SHADOW)
			B(c, x, 10, 6, 2, p("desk_shade"), { r = 0, top = 1, bottom = 1 })
			F(c, x + 2, 7, 2, 3, gold)
			B(c, x + 1, 3, 4, 4, gold)
			I(c, x - 1, 3, 1, 3, alpha(INK, 0.6))
			I(c, x + 6, 3, 1, 3, alpha(INK, 0.6))
			F(c, x, 4, 1, 2, dk(gold, 0.15))
			F(c, x + 5, 4, 1, 2, dk(gold, 0.3))
			L(c, x + 2, 4, 1, 2, lt(gold, 0.65))
		else
			S(c, x + 2, 12, 5, 1, SHADOW)
			B(c, x + 1, 8, 4, 4, p("pot"))
			F(c, x + 1, 9, 4, 1, lt(p("pot"), 0.25))
			local leaf, light = p("leaf"), p("leaf_light")
			B(c, x + 1, 3, 4, 4, light, { r = 1, flat = true })
			F(c, x + 2, 1, 2, 3, leaf)
			I(c, x + 2, 0, 2, 1)
			F(c, x + 3, 4, 2, 2, leaf)
			F(c, x + 1, 6, 4, 1, dk(leaf, 0.15))
			L(c, x + 1, 4, 1, 1, lt(light, 0.45))
		end
	end
end

O.tile("desk", { floors = O.ALL, frames = 16, w = 38, h = 42, ox = 3, oy = 10, foot = { 2, 28 } },
	function(c, p, level, look)
		local wood, shade, case = p("desk_wood"), p("desk_shade"), p("monitor")
		if level == 1 then -- cubicle panels of the open space
			local panel, trim = p("partition"), p("partition_trim")
			for _, x in ipairs({ -2, 31 }) do
				B(c, x, -8, 3, 33, panel)
				F(c, x, -8, 3, 3, trim)
				L(c, x, -8, 2, 1, lt(trim, 0.35))
				for y = -3, 21, 4 do F(c, x + 1, y, 1, 1, dk(panel, 0.14)) end
			end
		end
		desk_body(c, p, level, 3, 13, 11, look)
		-- the drawer and its handle
		O.inset(c, 3, 19, 26, 7, dk(shade, 0.1))
		O.raised(c, 4, 20, 24, 5, shade)
		local handle = level >= 3 and p("gold") or lt(shade, 0.28)
		F(c, 13, 22, 6, 2, handle)
		L(c, 13, 22, 5, 1, lt(handle, 0.45))
		I(c, 13, 24, 6, 1, alpha(INK, 0.6))
		if level == 2 then -- a glass top
			F(c, 1, 14, 30, 2, p("glass_edge"))
			L(c, 3, 14, 7, 1, A.color("pure_white"))
			L(c, 3, 5, 5, 1, p("shine"))
			L(c, 4, 6, 2, 1, p("shine"))
		elseif level >= 3 then -- gilded corners
			local gold = p("gold")
			for _, x in ipairs({ 1, 29 }) do
				F(c, x + 1, 18, 1, 9, gold)
				L(c, x + 1, 18, 1, 5, lt(gold, 0.45))
				F(c, x, 18, 1, 2, gold)
				F(c, x + 1, 26, 1, 1, dk(gold, 0.3))
				F(c, x, 4, 2, 1, gold)
				F(c, x, 4, 1, 3, gold)
			end
		elseif level == 0 then -- a scratched old top
			S(c, 4 + look % 5, 13, 8, 1, dk(wood, 0.2))
			S(c, 6 + look % 5, 12, 3, 1, dk(wood, 0.1))
			F(c, 22 - look % 4, 25, 3, 1, dk(shade, 0.25))
		end
		-- the monitor stands between the employee (above) and the camera: we see its back
		local back = dk(case, 0.12)
		S(c, 9, 12, 14, 2, SHADOW)
		B(c, 14, 7, 4, 4, dk(case, 0.4), { r = 0, top = 1, bottom = 1 })
		B(c, 11, 11, 10, 2, dk(case, 0.3), { r = 1, top = 1, bottom = 1 })
		B(c, 9, -9, 14, 15, back)
		O.raised(c, 11, -7, 10, 11, lt(back, 0.04))
		for row = 0, 2 do
			F(c, 12, -4 + row * 3, 8, 1, dk(case, 0.45))
			L(c, 12, -3 + row * 3, 8, 1, lt(back, 0.16))
		end
		F(c, 20, 3, 1, 1, p("screen_text"))
		F(c, 15, 6, 2, 2, dk(case, 0.5))
		-- personal things on both corners: no two desks of a floor carry the same pair
		desk_item(c, p, level, look % 6, 2)
		desk_item(c, p, level, 6 + (look + look // 6) % 6, 25)
		if look % 3 == 1 then -- a cable hanging down the front
			for i = 0, 9 do I(c, 22 + (i // 3) % 2, 18 + i, 1, 1) end
			F(c, 22, 17, 2, 1, dk(shade, 0.5))
		end
		if look % 4 == 2 then -- a sticky note on the monitor
			local note = p(look % 8 == 2 and "note_a" or "note_b")
			B(c, 19, -9, 4, 4, note, { r = 0, flat = true })
			F(c, 20, -8, 2, 1, p("paper_ink"))
			S(c, 22, -6, 1, 1, dk(note, 0.3))
		end
	end)

O.tile("my_desk", { floors = O.ALL, h = 39, oy = 7, foot = { 2, 28 } }, function(c, p, level)
	local wood, shade, case = p("desk_wood"), p("desk_shade"), p("monitor")
	desk_body(c, p, level, 11, 11, 6, 91)
	O.inset(c, 4, 24, 24, 4, shade)
	local handle = level >= 3 and p("gold") or lt(shade, 0.28)
	F(c, 13, 25, 6, 1, lt(handle, 0.3))
	F(c, 13, 26, 6, 1, dk(handle, 0.2))
	-- the monitor with the hero's work
	S(c, 8, 14, 17, 2, SHADOW)
	B(c, 14, 11, 4, 3, dk(case, 0.3), { r = 0, top = 1, bottom = 1 })
	B(c, 6, -6, 20, 17, case)
	O.inset(c, 8, -4, 16, 12, p("screen"))
	local text = p("my_screen_text")
	for row = 0, 3 do
		F(c, 9, -3 + row * 3, 13 - (row * 5) % 7, 1, text)
		F(c, 9 + (row * 3) % 5 + 2, -3 + row * 3, 1, 1, p("screen"))
	end
	L(c, 19, -3, 4, 1, alpha(A.color("pure_white"), 0.18))
	L(c, 21, -2, 2, 1, alpha(A.color("pure_white"), 0.12))
	F(c, 22, 9, 2, 1, p("screen_text"))
	F(c, 9, 9, 5, 1, dk(case, 0.25))
	-- keyboard, mug and papers
	local keys = p("keyboard")
	S(c, 9, 20, 15, 1, SHADOW)
	B(c, 8, 16, 15, 4, keys)
	for k = 0, 5 do
		F(c, 10 + k * 2, 17, 1, 1, dk(keys, 0.36))
		if k < 5 then F(c, 11 + k * 2, 18, 1, 1, dk(keys, 0.3)) end
	end
	F(c, 12, 19, 6, 1, dk(keys, 0.22))
	S(c, 27, 20, 5, 1, SHADOW)
	O.mug(c, 26, 15, p("mug"), false)
	S(c, 3, 20, 5, 1, SHADOW)
	O.sheet(c, 2, 13, 4, 7, p, 3)
	-- the hero's sticky note
	local note = p("note_a")
	B(c, 22, -6, 4, 4, note, { r = 0, flat = true })
	F(c, 23, -5, 2, 1, p("paper_ink"))
	F(c, 23, -3, 1, 1, p("paper_ink"))
	S(c, 25, -3, 1, 1, dk(note, 0.3))
end)

-- the chair behind a seated colleague
O.tile("office_chair", { floors = O.ALL, frames = 15 }, function(c, p, level, look)
	local seat = p("office_chair")
	-- the post and the wheels
	F(c, 15, 26, 2, 4, dk(seat, 0.45))
	I(c, 14, 27, 1, 3)
	I(c, 17, 27, 1, 3)
	F(c, 11, 29, 10, 1, dk(seat, 0.38))
	I(c, 11, 30, 10, 1)
	for _, x in ipairs({ 9, 21 }) do I(c, x, 29, 2, 3) end
	if level >= 3 then -- high leather backs with brass studs
		B(c, 6, 7, 20, 20, seat, { r = 1 })
		-- a rounded headrest above the shoulders of the back
		B(c, 9, 5, 14, 2, seat, { r = 1, flat = true })
		F(c, 9, 7, 14, 1, seat)
		F(c, 8, 6, 1, 1, seat)
		F(c, 23, 6, 1, 1, seat)
		I(c, 7, 6, 1, 1)
		I(c, 24, 6, 1, 1)
		L(c, 10, 5, 10, 1, lt(seat, 0.4))
		O.inset(c, 9, 9, 14, 14, seat)
		F(c, 10, 10, 12, 1, lt(seat, 0.3))
		F(c, 15, 10, 1, 12, dk(seat, 0.2))
		F(c, 16, 10, 1, 12, lt(seat, 0.12))
		local gold = p("gold")
		for _, q in ipairs({ { 8, 8 }, { 22, 8 }, { 8, 15 }, { 22, 15 } }) do
			F(c, q[1], q[2], 2, 2, gold)
			L(c, q[1], q[2], 1, 1, lt(gold, 0.55))
			S(c, q[1] + 1, q[2] + 1, 1, 1, dk(gold, 0.3))
		end
		F(c, 7, 23, 18, 1, dk(seat, 0.25))
	else
		B(c, 7, 9, 18, 17, seat)
		F(c, 10, 12, 12, 1, lt(seat, 0.35))
		F(c, 10, 13, 12, 1, dk(seat, 0.12))
		F(c, 8, 22, 16, 1, dk(seat, 0.2))
		F(c, 8, 23, 16, 1, lt(seat, 0.1))
		if look % 3 == 1 then -- a slatted back
			for _, x in ipairs({ 11, 15, 19 }) do
				O.inset(c, x, 14, 2, 8, dk(seat, 0.3))
			end
		end
		if look % 5 == 3 then -- a jacket hung over it
			local coat = dk(p("accent"), 0.4)
			B(c, 5, 11, 8, 13, coat)
			F(c, 8, 11, 2, 4, dk(coat, 0.3))
			F(c, 9, 15, 1, 8, dk(coat, 0.3))
			F(c, 6, 13, 1, 8, lt(coat, 0.18))
			F(c, 11, 18, 1, 1, lt(coat, 0.35))
		end
	end
end)

O.tile("sort_table", { floors = O.ALL, w = 34, ox = 1, foot = { 2, 28 } }, function(c, p, level)
	local wood = p("sort_table")
	for _, x in ipairs({ 2, 27 }) do O.leg(c, x, 26, 3, 5, dk(wood, 0.5)) end
	B(c, 0, 8, 32, 17, wood)
	O.grain(c, 1, 19, 30, 4, wood, 4, 5)
	F(c, 0, 21, 32, 1, lt(wood, 0.15))
	F(c, 0, 22, 32, 1, dk(wood, 0.25))
	for i, key in ipairs({ "tray_red", "tray_blue", "tray_yellow" }) do
		local x = 3 + (i - 1) * 10
		local col = p(key)
		S(c, x + 1, 20, 7, 1, SHADOW)
		B(c, x, 10, 6, 10, col)
		F(c, x + 1, 11, 4, 3, dk(col, 0.35))
		F(c, x, 16, 6, 1, lt(col, 0.3))
		F(c, x + 2, 17, 2, 1, p("paper"))
		-- the sheets standing out of the tray
		B(c, x + 1, 8, 4, 4, p("paper"), { r = 0, flat = true })
		F(c, x + 2, 10, 2, 1, p("paper_ink"))
		F(c, x + 1, 12, 4, 1, dk(p("paper"), 0.18))
		if i == 2 then F(c, x + 2, 9, 2, 1, p("paper_ink")) end
	end
end)

O.tile("stamp_desk", { floors = O.ALL, h = 37, oy = 5, foot = { 2, 28 } }, function(c, p, level)
	local wood, shade, gold = p("desk_wood"), p("desk_shade"), p("gold")
	desk_body(c, p, level, 8, 12, 8, 17)
	O.inset(c, 4, 22, 24, 5, shade)
	F(c, 13, 24, 6, 2, gold)
	L(c, 13, 24, 5, 1, lt(gold, 0.5))
	-- a contract with a red seal
	S(c, 5, 18, 12, 1, SHADOW)
	O.sheet(c, 4, 9, 11, 9, p, 0)
	for row = 0, 2 do F(c, 6, 11 + row * 2, 7 - row, 1, p("paper_ink")) end
	local red = p("tray_red")
	O.oval(c, 12, 15, 2, 2, red)
	F(c, 11, 14, 1, 1, lt(red, 0.4))
	F(c, 12, 17, 1, 1, dk(red, 0.25))
	-- the ink pad
	S(c, 19, 18, 11, 1, SHADOW)
	B(c, 18, 13, 11, 5, lt(INK, 0.15))
	F(c, 20, 14, 7, 2, red)
	F(c, 20, 15, 7, 1, dk(red, 0.2))
	L(c, 21, 14, 3, 1, lt(red, 0.35))
	-- two stamps
	for _, q in ipairs({ { 19, p("tray_red") }, { 25, p("tray_blue") } }) do
		local x, col = q[1], q[2]
		B(c, x - 1, 4, 5, 3, dk(shade, 0.2))
		B(c, x, -1, 3, 5, col, { r = 0 })
		B(c, x - 1, -4, 5, 3, col)
		L(c, x, -4, 2, 1, lt(col, 0.5))
	end
end)

O.tile("reception", { floors = O.ALL, w = 34, h = 34, ox = 1, oy = 2, foot = { 0, 32 } }, function(c, p, level)
	local wood, shade = p("desk_wood"), p("desk_shade")
	local trim = level >= 3 and p("gold") or p("accent")
	B(c, 0, 11, 32, 19, shade)
	O.inset(c, 2, 16, 28, 11, dk(shade, 0.05))
	O.raised(c, 3, 17, 26, 9, dk(wood, 0.08))
	for _, x in ipairs({ 11, 20 }) do
		F(c, x, 17, 1, 9, dk(wood, 0.28))
		F(c, x + 1, 18, 1, 7, lt(wood, 0.06))
	end
	F(c, 3, 20, 26, 2, trim)
	L(c, 3, 20, 26, 1, lt(trim, 0.4))
	S(c, 3, 22, 26, 1, dk(wood, 0.3))
	F(c, 1, 28, 30, 1, dk(shade, 0.4))
	B(c, 0, 5, 32, 6, lt(wood, 0.12))
	O.grain(c, 1, 6, 30, 3, lt(wood, 0.12), 23, 4)
	-- the visitors' book
	S(c, 5, 7, 12, 1, SHADOW)
	B(c, 4, 0, 11, 6, p("paper"), { r = 0, flat = true })
	S(c, 4, 5, 11, 1, dk(p("paper"), 0.2))
	F(c, 9, 0, 1, 6, p("paper_ink"))
	F(c, 10, 0, 1, 6, dk(p("paper"), 0.1))
	F(c, 6, 2, 2, 1, p("paper_ink"))
	F(c, 5, 4, 3, 1, mix(p("paper_ink"), p("paper"), 0.4))
	F(c, 11, 3, 2, 1, p("paper_ink"))
	-- the bell
	local gold = p("gold")
	S(c, 20, 6, 9, 1, SHADOW)
	O.ball(c, 23, 3, 4, 3, gold)
	F(c, 19, 5, 9, 1, dk(gold, 0.3))
	I(c, 19, 6, 9, 1)
	I(c, 22, -2, 2, 3)
	F(c, 22, -3, 2, 1, gold)
	L(c, 21, 1, 2, 1, lt(gold, 0.7))
end)

O.tile("round_table", { floors = O.ALL, frames = 3, foot = { 2, 28 } }, function(c, p, level, look)
	local paper, wood = p("paper"), p("desk_wood")
	O.leg(c, 14, 20, 4, 9, lt(INK, 0.2))
	B(c, 10, 28, 12, 2, lt(INK, 0.24), { r = 1, top = 1, bottom = 1 })
	local cloth = level >= 3 and paper or (level == 0 and p("accent") or lt(wood, 0.1))
	O.oval(c, 16, 14, 16, 10, INK)
	O.oval(c, 16, 13, 15, 9, dk(cloth, 0.28))
	O.oval(c, 16, 12, 15, 8, dk(cloth, 0.1))
	O.oval(c, 16, 12, 14, 7, cloth)
	O.rows(16, 11, 12, 6, function(x, y, w)
		if y < 8 then L(c, x, y, w, 1, alpha(lt(cloth, 0.35), 0.75)) end
	end)
	if level == 0 then -- checked oilcloth
		for i = 0, 3 do
			local x = 6 + i * 6
			F(c, x, 7, 2, 11, mix(cloth, paper, 0.5))
		end
		for _, y in ipairs({ 9, 15 }) do S(c, 4, y, 24, 1, alpha(lt(paper, 0.2), 0.3)) end
	elseif level >= 3 then
		O.oval(c, 16, 12, 7, 4, dk(p("gold"), 0.15))
		O.oval(c, 16, 12, 6, 3, p("gold"))
		F(c, 13, 10, 4, 1, lt(p("gold"), 0.45))
		for _, x in ipairs({ 5, 10, 21, 26 }) do F(c, x, 19, 1, 1, dk(paper, 0.3)) end
	else
		O.grain(c, 6, 8, 20, 8, cloth, 12, 5)
	end
	if look == 0 then
		S(c, 8, 13, 5, 1, SHADOW)
		O.mug(c, 6, 8, p("mug"), false)
		S(c, 21, 13, 5, 1, SHADOW)
		B(c, 20, 10, 5, 3, p("food_b"))
		F(c, 21, 11, 3, 1, p("food_a"))
	elseif look == 1 then
		S(c, 13, 14, 7, 1, SHADOW)
		local leaf = p("leaf_light")
		B(c, 13, 3, 5, 8, leaf)
		F(c, 15, 4, 1, 6, p("leaf"))
		F(c, 16, 5, 2, 1, p("leaf"))
		F(c, 13, 7, 2, 1, p("leaf"))
		L(c, 14, 4, 1, 2, lt(leaf, 0.45))
		B(c, 14, 10, 4, 3, p("pot"))
	else
		S(c, 9, 15, 9, 1, SHADOW)
		O.sheet(c, 8, 9, 9, 6, p, 0)
		F(c, 10, 11, 5, 1, p("paper_ink"))
		F(c, 10, 13, 3, 1, p("paper_ink"))
		S(c, 22, 12, 5, 1, SHADOW)
		O.mug(c, 21, 7, p("mug"), false)
	end
end)

O.tile("side_table", { floors = O.ALL, frames = 2, h = 35, oy = 3, foot = { 5, 22 } }, function(c, p, level, look)
	local wood, gold = p("desk_wood"), p("gold")
	for _, x in ipairs({ 8, 22 }) do O.leg(c, x, 23, 2, 7, dk(p("desk_shade"), 0.45)) end
	B(c, 5, 15, 22, 7, wood)
	O.grain(c, 6, 17, 20, 3, wood, 5 + look, 3)
	F(c, 7, 20, 18, 1, dk(wood, 0.25))
	if look == 0 then -- a lamp and magazines
		L(c, 7, 9, 10, 5, alpha(p("lamp_glow"), 0.14))
		I(c, 10, 5, 1, 10)
		I(c, 13, 5, 1, 10)
		F(c, 11, 5, 2, 10, gold)
		L(c, 11, 5, 1, 9, lt(gold, 0.5))
		B(c, 9, 14, 6, 2, gold, { r = 1, top = 1, bottom = 1 })
		local shade = p("lamp_shade")
		B(c, 6, -2, 12, 7, shade)
		for x = 8, 16, 3 do F(c, x, -1, 1, 5, dk(shade, 0.1)) end
		F(c, 6, 3, 12, 1, dk(shade, 0.2))
		F(c, 7, 5, 10, 1, p("lamp_glow"))
		S(c, 19, 16, 8, 1, SHADOW)
		B(c, 18, 13, 8, 3, p("tray_blue"), { r = 0 })
		F(c, 18, 14, 8, 1, p("paper"))
	else -- a tea tray
		local metal = p("metal")
		B(c, 8, 12, 16, 3, metal)
		L(c, 9, 12, 8, 1, lt(metal, 0.55))
		B(c, 10, 5, 7, 7, p("paper"))
		F(c, 11, 4, 5, 1, dk(p("paper"), 0.1))
		I(c, 11, 3, 5, 1)
		F(c, 13, 3, 1, 1, p("paper"))
		F(c, 10, 8, 7, 1, p("accent"))
		I(c, 18, 6, 2, 5)
		F(c, 17, 7, 3, 1, p("paper"))
		F(c, 17, 8, 2, 1, dk(p("paper"), 0.2))
		O.mug(c, 20, 7, p("mug"), true, p("shine"))
	end
end)

O.tile("bench", { floors = O.ALL, w = 34, ox = 1, foot = { 0, 32 } }, function(c, p, level)
	local wood, shade, accent = p("desk_wood"), p("desk_shade"), p("accent")
	for _, x in ipairs({ 3, 26 }) do
		O.leg(c, x, 22, 3, 9, lt(INK, 0.22))
		O.leg(c, x, 11, 3, 5, lt(INK, 0.18))
	end
	B(c, 1, 5, 30, 7, shade)
	F(c, 2, 8, 28, 1, dk(shade, 0.3))
	F(c, 2, 9, 28, 1, lt(shade, 0.16))
	O.grain(c, 2, 5, 28, 3, shade, 2, 4)
	B(c, 0, 15, 32, 7, wood)
	F(c, 1, 18, 30, 1, dk(wood, 0.28))
	F(c, 1, 19, 30, 1, lt(wood, 0.16))
	O.grain(c, 1, 16, 30, 2, wood, 3, 4)
	for _, x in ipairs({ 4, 27 }) do
		F(c, x, 7, 1, 1, lt(shade, 0.45))
		F(c, x, 17, 1, 1, lt(wood, 0.45))
	end
	S(c, 18, 16, 10, 1, SHADOW)
	B(c, 17, 12, 10, 4, accent)
	F(c, 19, 12, 1, 4, lt(accent, 0.25))
	F(c, 23, 11, 3, 1, dk(accent, 0.3))
	S(c, 6, 16, 8, 1, SHADOW)
	O.sheet(c, 5, 13, 8, 3, p, 0)
	F(c, 7, 14, 4, 1, p("paper_ink"))
end)

-- the big red leather chair: tufted back, brass studs, rolled arms
O.tile("red_chair", { lv = 5, w = 38, h = 55, ox = 3, oy = 23, foot = { 0, 32 } }, function(c, p)
	local chair, light, dark = p("chair"), p("chair_light"), p("chair_dark")
	local gold, seat = p("gold"), p("chair_seat")
	B(c, 8, -22, 16, 6, chair, { r = 1 })
	B(c, 3, -17, 26, 36, chair, { r = 1 })
	F(c, 4, -18, 24, 2, chair)
	L(c, 5, -18, 6, 1, light)
	-- the padded middle
	F(c, 6, -14, 20, 28, light)
	F(c, 6, -14, 20, 1, lt(light, 0.22))
	F(c, 6, -13, 1, 27, lt(light, 0.12))
	F(c, 25, -13, 1, 27, chair)
	F(c, 5, -14, 1, 28, dk(chair, 0.18))
	F(c, 26, -14, 1, 28, dk(chair, 0.24))
	F(c, 9, -20, 14, 3, light)
	L(c, 10, -20, 9, 1, lt(light, 0.2))
	L(c, 11, -19, 5, 1, lt(light, 0.42))
	F(c, 9, -16, 14, 1, dk(chair, 0.2))
	-- buttons and the folds between them
	for row = 0, 3 do
		for col = 0, 3 - row % 2 do
			local x, y = 8 + col * 5 + (row % 2) * 3, -11 + row * 6
			if row < 3 then
				for k = 1, 2 do
					if x + 1 + k < 25 then F(c, x + 1 + k, y + 1 + k, 1, 1, chair) end
					if x - k > 6 then F(c, x - k, y + 1 + k, 1, 1, chair) end
				end
			end
			F(c, x, y, 2, 2, dark)
			F(c, x, y - 1, 1, 1, lt(light, 0.4))
			F(c, x, y + 2, 2, 1, chair)
		end
	end
	for k = 0, 7 do
		for _, x in ipairs({ 4, 27 }) do
			F(c, x, -13 + k * 4, 1, 1, gold)
			L(c, x, -13 + k * 4, 1, 1, lt(gold, 0.35))
		end
	end
	-- the seat
	B(c, 7, 15, 18, 11, seat)
	F(c, 8, 19, 16, 1, lt(seat, 0.2))
	F(c, 8, 23, 16, 1, dk(seat, 0.22))
	for x = 9, 23, 3 do F(c, x, 24, 1, 1, gold) end
	-- the rolled arms and the feet
	for _, x in ipairs({ -2, 25 }) do
		I(c, x + 2, 28, 4, 4)
		F(c, x + 3, 29, 2, 2, dk(gold, 0.4))
		B(c, x, 8, 9, 20, dark)
		F(c, x + 1, 13, 1, 13, lt(dark, 0.18))
		F(c, x + 7, 13, 1, 13, dk(dark, 0.25))
		B(c, x, 7, 9, 5, light)
		L(c, x + 1, 7, 6, 1, lt(light, 0.35))
		F(c, x + 1, 10, 7, 1, chair)
		for _, y in ipairs({ 15, 21 }) do
			F(c, x + 3, y, 2, 2, gold)
			L(c, x + 3, y, 1, 1, lt(gold, 0.6))
			S(c, x + 4, y + 1, 1, 1, dk(gold, 0.35))
		end
	end
end)

A.done()
