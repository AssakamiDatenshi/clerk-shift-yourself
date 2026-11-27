-- Office machines, cupboards and the kitchen (art_src/tiles). Parts that office_alive.gd
-- animates (screens, lamps, bottle, glass of the copier) stay at their fixed points.
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash
local B = O.block
local SHADOW = alpha(INK, 0.3)
local WHITE = A.color("pure_white")

local function feet(c, y, color, xs)
	for _, x in ipairs(xs) do
		F(c, x, y, 3, 31 - y, color)
		I(c, x, 31, 3, 1)
		I(c, x - 1, y, 1, 31 - y)
		I(c, x + 3, y, 1, 31 - y)
	end
end

-- ------------------------------------------------------------------ cupboards

O.tile("shelf", { floors = O.ALL, frames = 8, w = 34, h = 51, ox = 1, oy = 19, foot = { 0, 32 } },
	function(c, p, level, look)
		local shelf = p("shelf")
		B(c, 0, -12, 32, 43, shelf)
		L(c, 1, -12, 30, 1, lt(shelf, 0.35))
		for row = 0, 2 do
			local y = -9 + row * 13
			F(c, 2, y, 28, 11, dk(shelf, 0.36))
			F(c, 2, y, 28, 1, dk(shelf, 0.55))
			F(c, 2, y + 1, 28, 1, dk(shelf, 0.46))
			F(c, 2, y + 1, 1, 10, dk(shelf, 0.48))
			if level == 0 and (look + row) % 3 ~= 0 then -- cardboard archive boxes with labels
				local box = p("box")
				for col = 0, 1 do
					local at = 3 + col * 13 + (look + row + col) % 2
					local h = 7 + (look + row * 2 + col) % 3
					if (look * 3 + row + col) % 7 == 0 then -- a loose pile of sheets
						F(c, at, y + 9, 10, 2, p("paper"))
						F(c, at + 1, y + 10, 9, 1, dk(p("paper"), 0.18))
						F(c, at + 2, y + 8, 6, 1, p("paper"))
					else
						local top = y + 11 - h
						F(c, at, top, 11, h, box)
						F(c, at, top, 11, 2, p("box_tape"))
						L(c, at, top, 10, 1, lt(p("box_tape"), 0.35))
						F(c, at, top + 2, 1, h - 2, lt(box, 0.16))
						F(c, at + 10, top + 1, 1, h - 1, dk(box, 0.2))
						F(c, at, y + 10, 11, 1, dk(box, 0.24))
						F(c, at + 3, top + 3, 5, 3, p("paper"))
						F(c, at + 4, top + 4, 3, 1, p("paper_ink"))
						F(c, at + 11, top + 1, 1, h - 1, alpha(INK, 0.45))
					end
				end
			else -- rows of binders
				local x, i = 3, 0
				while x < 27 do
					local w = 3 + (look + row * 2 + i) % 2
					local h = 8 + (look + i * 3 + row) % 3
					if (look + row + i * 5) % 7 ~= 0 then
						local col = p("folder_" .. (1 + (i + row + look) % 4))
						local top = y + 11 - h
						F(c, x, top, w, h, col)
						F(c, x, top, w, 1, lt(col, 0.35))
						F(c, x, top + 1, 1, h - 1, lt(col, 0.18))
						F(c, x + w - 1, top + 1, 1, h - 1, dk(col, 0.22))
						F(c, x + 1, y + 13 - h, w - 2, 2, p("paper"))
						F(c, x + 1, y + 9, w - 2, 1, dk(col, 0.34))
						F(c, x + w, top + 1, 1, h - 1, alpha(INK, 0.5))
					else -- a gap with one folder lying down
						F(c, x, y + 10, w, 1, dk(p("folder_2"), 0.15))
					end
					x = x + w + 1
					i = i + 1
				end
			end
			F(c, 1, y + 11, 30, 1, lt(shelf, 0.28))
			F(c, 1, y + 12, 30, 1, dk(shelf, 0.06))
			F(c, 14 + row * 3, y + 11, 3, 2, p("paper"))
		end
		F(c, 0, -10, 1, 40, lt(shelf, 0.2))
		F(c, 31, -10, 1, 40, dk(shelf, 0.28))
		F(c, 0, 30, 32, 1, dk(shelf, 0.4))
		if level == 0 and look % 4 == 1 then -- something stored on top
			local box = p("box")
			B(c, 8, -18, 14, 5, box)
			F(c, 14, -18, 3, 5, p("box_tape"))
			L(c, 14, -18, 2, 1, lt(p("box_tape"), 0.4))
		end
	end)

O.tile("cabinet", { floors = O.ALL, frames = 2, h = 39, oy = 7, foot = { 3, 26 } }, function(c, p, level, look)
	local body, deep = p("cabinet"), p("cabinet_dark")
	B(c, 4, -6, 24, 36, body)
	for row = 0, 2 do
		local y = -3 + row * 11
		O.inset(c, 6, y, 20, 9, deep)
		O.raised(c, 7, y + 1, 18, 7, body)
		-- the label holder and the handle
		F(c, 13, y + 2, 6, 3, p("metal_dark"))
		F(c, 14, y + 3, 4, 1, p("paper"))
		F(c, 13, y + 6, 6, 1, level >= 3 and p("gold") or p("metal_dark"))
		L(c, 13, y + 6, 4, 1, lt(level >= 3 and p("gold") or p("metal"), 0.45))
		if row == 0 then F(c, 22, y + 3, 1, 2, p("metal_dark")) end
	end
	F(c, 5, 29, 22, 1, dk(body, 0.35))
	if level == 0 and look % 2 == 0 then -- a drawer that does not close
		S(c, 5, 17, 22, 2, alpha(INK, 0.4))
		F(c, 6, 7, 18, 3, p("paper"))
		F(c, 8, 8, 12, 1, p("paper_ink"))
		I(c, 6, 6, 18, 1)
		F(c, 9, 7, 1, 3, dk(p("paper"), 0.22))
		F(c, 15, 6, 6, 1, p("folder_3"))
		B(c, 3, 10, 26, 6, body)
		F(c, 13, 12, 6, 2, p("metal_dark"))
		L(c, 13, 12, 4, 1, lt(p("metal"), 0.45))
	end
end)

O.tile("stationery", { floors = O.ALL, frames = 8, h = 43, oy = 11, foot = { 1, 30 } }, function(c, p, level, look)
	local frame, paper = p("cabinet_dark"), p("paper")
	B(c, 2, -10, 28, 40, frame)
	L(c, 3, -10, 26, 1, lt(frame, 0.34))
	for row = 0, 2 do
		local y = -8 + row * 13
		F(c, 4, y, 24, 10, lt(INK, 0.08))
		F(c, 4, y, 24, 1, INK)
		F(c, 4, y + 1, 1, 9, dk(frame, 0.5))
		if (row + look) % 2 == 0 then -- reams of paper
			for i = 0, 2 do
				local x, h = 5 + i * 8, 5 + (i + look) % 3
				local top = y + 4 - (i + look) % 3
				B(c, x, top, 6, h + (y + 9 - (top + h - 1)) - 0, paper, { r = 0, flat = true })
				L(c, x, top, 5, 1, WHITE)
				F(c, x + 5, top + 1, 1, y + 9 - top - 1, dk(paper, 0.16))
				F(c, x, y + 7, 6, 1, p("tray_blue"))
				F(c, x, y + 8, 6, 1, dk(paper, 0.14))
				if h >= 6 then F(c, x + 1, top + 2, 3, 1, dk(paper, 0.2)) end
			end
		else -- binders
			for i = 0, 5 do
				local col = p("folder_" .. (1 + (i + row + look) % 4))
				local x, off = 5 + i * 4, (i * look) % 2
				F(c, x, y + 1 + off, 3, 9 - off, col)
				F(c, x, y + 1 + off, 1, 9 - off, lt(col, 0.22))
				F(c, x + 2, y + 2 + off, 1, 8 - off, dk(col, 0.2))
				F(c, x + 1, y + 5, 1, 2, paper)
				F(c, x + 1, y + 8, 1, 1, dk(col, 0.35))
			end
		end
		F(c, 3, y + 10, 26, 1, lt(frame, 0.32))
		F(c, 3, y + 11, 26, 1, frame)
	end
	F(c, 3, 29, 26, 1, dk(frame, 0.35))
end)

O.tile("file_cart", { floors = O.ALL, frames = 4, foot = { 3, 26 } }, function(c, p, level, look)
	local metal, dark = p("metal"), p("metal_dark")
	-- the folders standing in the basket
	B(c, 4, 12, 24, 13, metal)
	for i = 0, 4 do
		local col = p("folder_" .. (1 + (i + look) % 4))
		local x, y = 6 + i * 4, 5 + (i * 3 + look) % 4
		B(c, x, y, 3, 8, col, { r = 0 })
		F(c, x + 1, y + 2, 1, 3, p("paper"))
		F(c, x, y, 2, 1, lt(col, 0.35))
	end
	B(c, 4, 13, 24, 12, metal)
	for x = 8, 24, 4 do
		F(c, x, 19, 1, 5, dk(metal, 0.2))
		F(c, x + 1, 19, 1, 5, lt(metal, 0.12))
	end
	F(c, 4, 15, 24, 1, lt(metal, 0.2))
	F(c, 4, 18, 24, 1, dark)
	F(c, 11, 15, 10, 2, p("paper"))
	F(c, 13, 16, 6, 1, p("paper_ink"))
	-- the handle and the castors
	F(c, 27, 6, 2, 8, dark)
	L(c, 27, 6, 1, 7, lt(metal, 0.2))
	I(c, 29, 6, 1, 8)
	I(c, 27, 5, 2, 1)
	I(c, 26, 6, 1, 6)
	for _, x in ipairs({ 8, 24 }) do
		F(c, x - 1, 25, 2, 2, dark)
		O.oval(c, x, 28, 3, 3, INK, "color")
		F(c, x - 1, 27, 2, 2, metal)
		L(c, x - 1, 27, 1, 1, lt(metal, 0.5))
	end
end)

O.tile("safe", { floors = O.ALL, frames = 2, h = 36, oy = 4, foot = { 3, 26 } }, function(c, p, level, look)
	local dark, metal, gold = p("metal_dark"), p("metal"), p("gold")
	local body = dk(dark, 0.15)
	B(c, 4, 3, 24, 27, body)
	F(c, 5, 29, 22, 1, dk(body, 0.4))
	O.inset(c, 6, 5, 20, 22, dk(body, 0.1))
	local door = lt(dark, 0.1)
	O.raised(c, 7, 6, 18, 20, door)
	for _, q in ipairs({ { 8, 7 }, { 23, 7 }, { 8, 24 }, { 23, 24 } }) do F(c, q[1], q[2], 1, 1, lt(door, 0.4)) end
	-- hinges
	for _, y in ipairs({ 9, 20 }) do
		F(c, 6, y, 2, 4, metal)
		L(c, 6, y, 1, 4, lt(metal, 0.4))
		I(c, 8, y, 1, 4, alpha(INK, 0.6))
	end
	-- the dial
	O.ball(c, 15, 15, 4, 4, metal)
	O.oval(c, 15, 15, 2, 2, dk(metal, 0.15))
	I(c, 14, 12, 2, 3)
	for _, q in ipairs({ { 15, 9 }, { 10, 14 }, { 20, 19 }, { 10, 19 } }) do F(c, q[1], q[2], 1, 1, lt(metal, 0.35)) end
	-- the handle
	I(c, 20, 12, 1, 8)
	I(c, 23, 12, 1, 8)
	I(c, 21, 11, 2, 1)
	I(c, 21, 20, 2, 1)
	F(c, 21, 12, 2, 8, gold)
	L(c, 21, 12, 1, 7, lt(gold, 0.55))
	S(c, 22, 19, 1, 1, dk(gold, 0.3))
	if look == 0 then
		S(c, 9, 4, 11, 1, SHADOW)
		O.sheet(c, 8, -3, 11, 5, p, 2)
	end
end)

-- ------------------------------------------------------------------ machines

O.tile("copier", { floors = O.ALL, h = 40, oy = 8, foot = { 0, 32 } }, function(c, p, level)
	local body, deep, paper = p("appliance"), p("appliance_dark"), p("paper")
	feet(c, 30, dk(deep, 0.35), { 4, 25 })
	B(c, 3, 12, 26, 18, body)
	for row = 0, 1 do
		local y = 19 + row * 6
		O.inset(c, 5, y, 18, 4, deep)
		F(c, 11, y + 1, 6, 1, paper)
		F(c, 11, y + 2, 6, 1, dk(deep, 0.3))
	end
	F(c, 5, 15, 12, 1, dk(body, 0.2))
	F(c, 5, 16, 12, 1, lt(body, 0.25))
	F(c, 25, 20, 2, 7, dk(body, 0.12))
	F(c, 25, 20, 1, 7, dk(body, 0.25))
	-- the upper deck with the glass
	B(c, 2, 3, 28, 8, lt(body, 0.08))
	F(c, 2, 9, 28, 1, dk(body, 0.05))
	O.inset(c, 4, 5, 17, 4, p("screen"))
	F(c, 6, 6, 8, 1, alpha(p("screen_text"), 0.9))
	L(c, 17, 6, 3, 1, alpha(WHITE, 0.2))
	-- the open lid
	F(c, 7, 0, 2, 3, deep)
	F(c, 17, 0, 2, 3, deep)
	I(c, 6, 0, 1, 3)
	I(c, 19, 0, 1, 3)
	B(c, 4, -7, 18, 6, deep)
	F(c, 6, -5, 14, 2, p("shine"))
	L(c, 8, -5, 5, 1, alpha(WHITE, 0.5))
	-- the buttons
	B(c, 23, 5, 5, 4, deep)
	F(c, 24, 6, 1, 1, p("tray_red"))
	F(c, 26, 6, 1, 1, p("screen_text"))
	F(c, 24, 8, 3, 1, lt(deep, 0.35))
	-- copies coming out
	F(c, 24, 13, 3, 6, dk(deep, 0.25))
	S(c, 26, 18, 6, 1, SHADOW)
	O.sheet(c, 26, 14, 5, 3, p, 0)
	F(c, 27, 15, 3, 1, p("paper_ink"))
end)

O.tile("printer", { floors = O.ALL, h = 38, oy = 6, foot = { 3, 26 } }, function(c, p, level)
	local body, deep, paper = p("printer"), p("printer_dark"), p("paper")
	feet(c, 30, dk(deep, 0.35), { 7, 22 })
	B(c, 5, 14, 22, 16, deep)
	O.inset(c, 7, 24, 18, 4, dk(deep, 0.1))
	F(c, 13, 25, 6, 1, lt(deep, 0.35))
	B(c, 9, -5, 14, 8, paper, { r = 0, flat = true })
	F(c, 11, -3, 9, 1, p("paper_ink"))
	F(c, 11, -1, 7, 1, mix(p("paper_ink"), paper, 0.4))
	F(c, 22, -4, 1, 7, dk(paper, 0.16))
	B(c, 3, 3, 26, 12, body)
	F(c, 3, 5, 26, 1, dk(body, 0.08))
	F(c, 7, 3, 18, 1, dk(body, 0.35))
	O.inset(c, 6, 8, 14, 3, deep)
	F(c, 7, 9, 12, 1, dk(deep, 0.35))
	B(c, 22, 6, 5, 4, dk(body, 0.14), { r = 1, flat = true })
	F(c, 23, 7, 3, 2, p("screen_text"))
	L(c, 23, 7, 1, 1, lt(p("screen_text"), 0.5))
	F(c, 23, 11, 1, 1, p("tray_red"))
	F(c, 25, 11, 1, 1, dk(body, 0.35))
	-- the printed sheet in the slot
	S(c, 10, 22, 14, 1, SHADOW)
	O.sheet(c, 9, 18, 14, 4, p, 0)
	F(c, 11, 19, 9, 1, p("paper_ink"))
	F(c, 11, 20, 5, 1, mix(p("paper_ink"), paper, 0.35))
end)

O.tile("cooler", { floors = O.ALL, h = 45, oy = 13, foot = { 6, 20 } }, function(c, p, level)
	local body, water = p("cooler"), p("water")
	B(c, 9, 8, 14, 22, body)
	F(c, 20, 10, 2, 18, dk(body, 0.08))
	F(c, 10, 26, 12, 1, dk(body, 0.2))
	-- the bottle upside down on top
	B(c, 13, -13, 6, 3, dk(water, 0.2), { r = 1, top = 1, bottom = 1 })
	B(c, 10, -10, 12, 16, water, { r = 1, flat = true })
	F(c, 10, 5, 12, 1, dk(water, 0.3))
	F(c, 20, -8, 2, 13, dk(water, 0.14))
	F(c, 10, -3, 12, 1, dk(water, 0.12))
	F(c, 10, -2, 12, 1, lt(water, 0.2))
	F(c, 10, 2, 12, 1, dk(water, 0.12))
	F(c, 10, -10, 12, 1, lt(water, 0.35))
	F(c, 12, -8, 2, 12, p("shine"))
	L(c, 12, -8, 1, 8, alpha(WHITE, 0.55))
	F(c, 17, -6, 1, 1, lt(water, 0.55))
	F(c, 18, 0, 1, 1, lt(water, 0.45))
	-- the collar, the taps and the drip tray
	F(c, 11, 7, 10, 2, dk(body, 0.22))
	L(c, 11, 8, 10, 1, lt(body, 0.35))
	for _, q in ipairs({ { 11, p("window_neon") }, { 17, p("sky") } }) do
		B(c, q[1], 12, 4, 3, q[2], { r = 0, top = 1, bottom = 1 })
		L(c, q[1], 12, 2, 1, lt(q[2], 0.5))
		F(c, q[1] + 1, 15, 2, 2, dk(q[2], 0.4))
	end
	O.inset(c, 11, 18, 10, 6, p("machine_dark"))
	F(c, 14, 21, 4, 3, p("paper"))
	F(c, 14, 21, 4, 1, WHITE)
	F(c, 17, 22, 1, 2, dk(p("paper"), 0.2))
	F(c, 12, 27, 3, 1, dk(body, 0.35))
end)

O.tile("coffee", { floors = O.ALL, h = 39, oy = 7, foot = { 4, 24 } }, function(c, p, level)
	local machine, deep, shade = p("machine"), p("machine_dark"), p("desk_shade")
	-- the little cupboard under it
	B(c, 4, 17, 24, 13, shade)
	F(c, 4, 17, 24, 1, lt(shade, 0.34))
	for _, x in ipairs({ 6, 17 }) do
		O.inset(c, x, 20, 9, 8, shade)
		O.raised(c, x + 1, 21, 7, 6, lt(shade, 0.04))
	end
	F(c, 13, 23, 1, 2, lt(shade, 0.5))
	F(c, 18, 23, 1, 2, lt(shade, 0.5))
	-- the machine
	B(c, 7, -6, 18, 22, machine, { r = 1 })
	F(c, 8, -6, 16, 1, lt(machine, 0.4))
	O.inset(c, 10, -3, 12, 5, p("screen"))
	F(c, 11, -2, 6, 1, p("screen_text"))
	F(c, 11, 0, 3, 1, mix(p("screen_text"), p("screen"), 0.45))
	L(c, 19, -2, 2, 1, alpha(WHITE, 0.2))
	O.inset(c, 9, 5, 14, 10, deep)
	F(c, 12, 5, 8, 2, lt(deep, 0.2))
	F(c, 15, 7, 2, 2, p("cooler"))
	F(c, 15, 9, 2, 1, A.hex("#4a2a1e"))
	local mug = p("mug")
	B(c, 13, 10, 6, 4, mug, { r = 1, top = 1, bottom = 1 })
	F(c, 14, 10, 4, 1, A.hex("#4a2a1e"))
	L(c, 14, 11, 1, 2, lt(mug, 0.45))
	I(c, 20, 11, 1, 3)
	F(c, 19, 11, 1, 1, mug)
	F(c, 19, 13, 1, 1, mug)
	F(c, 10, 14, 12, 1, lt(deep, 0.35))
	F(c, 21, 3, 2, 2, p("elevator_lamp"))
	L(c, 21, 3, 1, 1, lt(p("elevator_lamp"), 0.55))
	F(c, 9, 3, 1, 1, lt(machine, 0.5))
	F(c, 11, 3, 1, 1, lt(machine, 0.5))
end)

O.tile("phone", { floors = O.ALL, h = 34, oy = 2, foot = { 4, 24 } }, function(c, p, level)
	local wood, red, paper = p("desk_wood"), p("tray_red"), p("paper")
	for _, x in ipairs({ 8, 21 }) do O.leg(c, x, 22, 3, 9, lt(INK, 0.2)) end
	B(c, 4, 14, 24, 7, wood)
	O.grain(c, 5, 16, 22, 3, wood, 8, 3)
	F(c, 5, 19, 22, 1, dk(wood, 0.24))
	local dark = dk(red, 0.15)
	-- the body with the dial
	S(c, 8, 15, 16, 1, SHADOW)
	B(c, 7, 5, 15, 9, red)
	F(c, 8, 4, 13, 1, red)
	I(c, 8, 3, 13, 1)
	L(c, 9, 4, 8, 1, lt(red, 0.4))
	L(c, 8, 7, 1, 5, lt(red, 0.28))
	O.oval(c, 14, 10, 5, 4, dk(paper, 0.22))
	O.oval(c, 14, 10, 4, 3, paper)
	I(c, 13, 9, 2, 2)
	for _, q in ipairs({ { 11, 9 }, { 12, 7 }, { 15, 7 }, { 16, 9 }, { 15, 12 }, { 12, 12 } }) do
		F(c, q[1], q[2], 1, 1, p("paper_ink"))
	end
	F(c, 8, 13, 13, 1, dk(red, 0.3))
	-- the handset
	for _, x in ipairs({ 6, 18 }) do B(c, x, -1, 5, 5, dark) end
	B(c, 10, 0, 9, 2, dark, { r = 0, flat = true })
	L(c, 11, 0, 7, 1, lt(dark, 0.4))
	L(c, 7, -1, 2, 1, lt(dark, 0.5))
	L(c, 19, -1, 2, 1, lt(dark, 0.5))
	F(c, 6, 3, 5, 1, dk(dark, 0.3))
	F(c, 18, 3, 5, 1, dk(dark, 0.3))
	for i = 0, 4 do -- the curly cord
		I(c, 23 + i % 2 * 2, 4 + i * 2, 2, 2)
		L(c, 23 + i % 2 * 2, 4 + i * 2, 1, 1, lt(INK, 0.35))
	end
	O.sheet(c, 23, 15, 4, 3, p, 1)
end)

O.tile("fridge", { floors = O.ALL, h = 43, oy = 11, foot = { 4, 24 } }, function(c, p, level)
	local body, deep, paper = p("appliance"), p("appliance_dark"), p("paper")
	B(c, 5, -10, 22, 40, body, { r = 1 })
	F(c, 6, -9, 1, 38, lt(body, 0.35))
	F(c, 24, -8, 2, 36, dk(body, 0.1))
	F(c, 5, 4, 22, 1, dk(body, 0.24))
	I(c, 5, 5, 22, 1)
	F(c, 5, 6, 22, 1, lt(body, 0.3))
	for _, q in ipairs({ { -6, 8 }, { 9, 12 } }) do
		F(c, 22, q[1], 2, q[2], deep)
		L(c, 22, q[1], 1, q[2], lt(deep, 0.35))
		S(c, 24, q[1] + 1, 1, q[2], alpha(INK, 0.28))
	end
	F(c, 5, 27, 22, 1, dk(body, 0.3))
	for x = 8, 22, 2 do F(c, x, 28, 1, 1, dk(deep, 0.35)) end
	local note = p("note_a")
	S(c, 9, 0, 6, 1, SHADOW)
	B(c, 8, -5, 6, 5, note, { r = 0, flat = true })
	F(c, 9, -3, 4, 1, p("paper_ink"))
	F(c, 9, -1, 2, 1, p("paper_ink"))
	S(c, 11, 19, 7, 1, SHADOW)
	O.sheet(c, 10, 11, 7, 8, p, 0)
	F(c, 11, 13, 4, 1, p("paper_ink"))
	F(c, 11, 15, 5, 1, p("paper_ink"))
	F(c, 11, 17, 2, 1, p("tray_red"))
	for _, q in ipairs({ { 16, -2, "tray_red" }, { 12, 9, "tray_blue" } }) do
		F(c, q[1], q[2], 2, 2, p(q[3]))
		L(c, q[1], q[2], 1, 1, lt(p(q[3]), 0.55))
		S(c, q[1] + 1, q[2] + 2, 2, 1, SHADOW)
	end
end)

-- a counter that runs on across the cell
local function counter(c, p)
	local top, under = p("counter"), p("counter_shade")
	B(c, 0, 19, 32, 11, under, { r = 0 })
	F(c, 0, 29, 32, 1, dk(under, 0.35))
	B(c, 0, 10, 32, 8, top, { r = 0 })
	F(c, 0, 16, 32, 1, lt(top, 0.2))
end

O.tile("sink", { floors = O.ALL, w = 34, ox = 1, foot = { 0, 32 } }, function(c, p, level)
	local top, under, metal, paper = p("counter"), p("counter_shade"), p("metal"), p("paper")
	counter(c, p)
	for _, x in ipairs({ 2, 17 }) do
		O.inset(c, x, 20, 13, 8, under)
		O.raised(c, x + 1, 21, 11, 6, lt(under, 0.04))
	end
	I(c, 15, 20, 1, 9)
	F(c, 10, 23, 4, 2, paper)
	F(c, 18, 23, 4, 2, paper)
	F(c, 10, 24, 4, 1, dk(paper, 0.25))
	F(c, 18, 24, 4, 1, dk(paper, 0.25))
	for i = 0, 4 do F(c, 2 + i * 7, 13 + (i % 2), 3, 1, dk(top, 0.07)) end
	if level == 0 then -- an old kettle instead of a sink
		S(c, 6, 13, 15, 1, SHADOW)
		B(c, 5, 3, 11, 9, metal, { r = 1 })
		L(c, 6, 5, 1, 5, lt(metal, 0.5))
		F(c, 5, 6, 11, 1, dk(metal, 0.18))
		I(c, 7, 0, 7, 1)
		I(c, 7, 1, 1, 2)
		I(c, 13, 1, 1, 2)
		F(c, 8, 1, 5, 1, p("metal_dark"))
		B(c, 16, 5, 4, 2, dk(metal, 0.2), { r = 0, flat = true })
		L(c, 16, 5, 3, 1, lt(metal, 0.3))
		I(c, 10, 2, 2, 1)
		S(c, 23, 13, 5, 1, SHADOW)
		O.mug(c, 22, 6, p("mug"), false)
		F(c, 6, 13, 9, 1, p("metal_dark"))
	else
		-- the basin and the tap
		B(c, 5, 11, 15, 5, p("metal_dark"))
		F(c, 6, 12, 13, 3, dk(p("metal_dark"), 0.22))
		F(c, 6, 12, 13, 1, dk(p("metal_dark"), 0.4))
		F(c, 7, 14, 6, 1, alpha(p("water"), 0.75))
		F(c, 12, 14, 2, 1, INK)
		F(c, 11, 2, 2, 10, metal)
		L(c, 11, 2, 1, 9, lt(metal, 0.55))
		I(c, 10, 2, 1, 10)
		I(c, 13, 4, 1, 8)
		I(c, 11, 1, 7, 1)
		F(c, 11, 2, 7, 2, metal)
		L(c, 11, 2, 6, 1, lt(metal, 0.6))
		I(c, 18, 2, 1, 4)
		F(c, 16, 4, 2, 2, dk(metal, 0.12))
		I(c, 13, 4, 3, 1)
		F(c, 8, 8, 3, 2, p("tray_red"))
		I(c, 8, 7, 3, 1)
		S(c, 24, 13, 5, 1, SHADOW)
		O.mug(c, 23, 5, p("mug"), false)
		B(c, 28, 8, 3, 4, p("leaf_light"), { r = 0 })
		F(c, 29, 6, 1, 2, p("paper"))
		I(c, 28, 5, 3, 1)
	end
end)

O.tile("cafeteria", { floors = O.ALL, frames = 3, w = 34, h = 34, ox = 1, oy = 2, foot = { 0, 32 } },
	function(c, p, level, look)
		local top, under = p("counter"), p("counter_shade")
		B(c, 0, 17, 32, 13, under, { r = 0 })
		F(c, 0, 20, 32, 1, lt(top, 0.25))
		F(c, 0, 21, 32, 1, top)
		F(c, 0, 22, 32, 1, dk(under, 0.22))
		for x = 10, 31, 11 do
			F(c, x, 23, 1, 6, dk(under, 0.24))
			F(c, x + 1, 23, 1, 6, lt(under, 0.14))
		end
		F(c, 0, 29, 32, 1, dk(under, 0.35))
		B(c, 0, 8, 32, 8, top, { r = 0 })
		F(c, 0, 14, 32, 1, lt(top, 0.2))
		for i = 0, 3 do F(c, 3 + i * 8, 11, 2, 1, dk(top, 0.08)) end
		local fa, fb, paper = p("food_a"), p("food_b"), p("paper")
		if look == 0 then -- a pot of stew and a plate of pastry
			S(c, 6, 10, 11, 1, SHADOW)
			B(c, 5, 3, 10, 6, fa, { r = 1 })
			F(c, 6, 4, 8, 1, lt(fa, 0.35))
			F(c, 8, 3, 2, 1, p("leaf_light"))
			F(c, 11, 4, 2, 1, fb)
			L(c, 6, 6, 1, 2, lt(fa, 0.3))
			S(c, 20, 11, 10, 1, SHADOW)
			B(c, 19, 6, 9, 4, fb, { r = 1 })
			for x = 21, 26, 2 do F(c, x, 7, 1, 1, dk(fb, 0.25)) end
		elseif look == 1 then -- the urn and a cup
			S(c, 7, 12, 9, 1, SHADOW)
			local m = p("machine")
			B(c, 6, -1, 8, 11, m, { r = 1 })
			F(c, 7, 0, 6, 1, lt(m, 0.4))
			L(c, 7, 2, 1, 6, lt(m, 0.35))
			F(c, 8, 3, 4, 3, p("machine_dark"))
			F(c, 9, 7, 2, 2, p("tray_red"))
			I(c, 9, -3, 2, 2)
			S(c, 21, 11, 6, 1, SHADOW)
			O.mug(c, 20, 5, paper, true, p("shine"))
		else -- a tray of glasses
			S(c, 5, 11, 25, 1, SHADOW)
			B(c, 4, 6, 24, 4, paper, { r = 1 })
			F(c, 5, 8, 22, 1, dk(paper, 0.14))
			for i = 0, 3 do
				local col = i % 2 == 1 and fa or fb
				local x = 6 + i * 6
				B(c, x, 2, 4, 5, col, { r = 0 })
				F(c, x, 2, 4, 1, lt(col, 0.55))
				L(c, x + 1, 3, 1, 3, alpha(WHITE, 0.45))
			end
		end
	end)

O.tile("vending", { floors = O.ALL, frames = 4, h = 45, oy = 13, foot = { 2, 28 } }, function(c, p, level, look)
	local accent, metal, paper = p("accent"), p("metal"), p("paper")
	local body = dk(accent, 0.25)
	B(c, 3, -12, 26, 42, body, { r = 1 })
	F(c, 4, -11, 1, 40, lt(body, 0.28))
	F(c, 23, -10, 1, 38, dk(body, 0.2))
	F(c, 4, 28, 24, 1, dk(body, 0.4))
	O.inset(c, 5, -9, 17, 27, p("screen"))
	local kinds = { p("tray_red"), p("tray_yellow"), p("tray_blue"), paper }
	for row = 0, 2 do
		for col = 0, 3 do
			local can = kinds[1 + (row + col + look) % 4]
			local x, y = 6 + col * 4, -6 + row * 9
			F(c, x, y, 3, 5, can)
			F(c, x, y - 1, 3, 1, lt(metal, 0.3))
			F(c, x, y, 1, 5, lt(can, 0.28))
			F(c, x + 2, y, 1, 5, dk(can, 0.24))
			F(c, x, y + 2, 3, 1, mix(can, paper, 0.55))
		end
		F(c, 5, -1 + row * 9, 17, 1, metal)
		F(c, 5, row * 9, 17, 1, dk(metal, 0.45))
	end
	L(c, 5, -9, 5, 1, p("shine"))
	for i = 0, 5 do L(c, 7 + i, 4 - i, 1, 1, alpha(WHITE, 0.2)) end
	-- the coin panel
	B(c, 24, -6, 3, 6, paper, { r = 0, flat = true })
	F(c, 25, -5, 1, 2, p("paper_ink"))
	F(c, 25, -2, 1, 1, p("tray_red"))
	F(c, 24, 3, 3, 2, p("screen_text"))
	L(c, 24, 3, 1, 1, lt(p("screen_text"), 0.5))
	for y = 8, 14, 2 do
		F(c, 24, y, 1, 1, lt(body, 0.45))
		F(c, 26, y, 1, 1, lt(body, 0.45))
	end
	I(c, 25, 18, 1, 3)
	-- the flap
	B(c, 7, 21, 13, 5, lt(INK, 0.1), { r = 1, flat = true })
	F(c, 8, 22, 11, 1, lt(INK, 0.28))
	F(c, 8, 24, 11, 1, lt(INK, 0.04))
end)

O.tile("server", { floors = O.ALL, frames = 3, h = 45, oy = 13, foot = { 3, 26 } }, function(c, p, level, look)
	local dark = p("metal_dark")
	B(c, 4, -12, 24, 42, dark, { r = 1 })
	F(c, 5, -11, 1, 40, lt(dark, 0.3))
	F(c, 26, -10, 1, 38, dk(dark, 0.24))
	for x = 8, 22, 3 do F(c, x, -11, 2, 1, dk(dark, 0.35)) end
	local lamps = { p("screen_text"), p("tray_yellow"), p("tray_red") }
	for row = 0, 4 do
		local y = -8 + row * 7
		F(c, 7, y, 18, 5, INK)
		F(c, 7, y + 5, 18, 1, lt(dark, 0.28))
		F(c, 8, y + 4, 16, 1, lt(INK, 0.14))
		for lamp = 0, 3 do
			local lit = lamps[1 + (row * lamp + look) % 3]
			F(c, 9 + lamp * 4, y + 2, 2, 1, lit)
			L(c, 9 + lamp * 4, y + 1, 2, 1, alpha(lit, 0.25))
		end
		F(c, 8, y + 1, 1, 3, lt(dark, 0.1))
		F(c, 23, y + 1, 1, 3, lt(dark, 0.1))
	end
	F(c, 5, 28, 22, 1, dk(dark, 0.4))
	for i = 0, 5 do -- the cable running off
		I(c, 25 + i, 22 + i * i // 4, 2, 2)
		L(c, 25 + i, 22 + i * i // 4, 1, 1, lt(dark, 0.15))
	end
end)

O.tile("boiler", { lv = 1, h = 46, oy = 14, foot = { 3, 26 } }, function(c, p)
	local metal, dark, paper = p("metal"), p("metal_dark"), p("paper")
	for _, q in ipairs({ { 8, 0.2 }, { 20, 0.3 } }) do
		local x, col = q[1], dk(metal, q[2])
		F(c, x, -14, 4, 12, col)
		F(c, x + 1, -14, 1, 12, lt(col, 0.35))
		F(c, x + 3, -14, 1, 12, dk(col, 0.28))
		I(c, x - 1, -14, 1, 10)
		I(c, x + 4, -14, 1, 10)
		B(c, x - 1, -9, 6, 2, dark, { r = 0, top = 1, bottom = 1 })
	end
	local body = dk(p("cooler"), 0.2)
	B(c, 5, -4, 22, 33, body, { r = 1 })
	F(c, 6, -3, 1, 31, lt(body, 0.18))
	F(c, 22, -3, 4, 31, dk(body, 0.14))
	F(c, 25, -3, 2, 31, dk(body, 0.26))
	F(c, 8, -2, 3, 28, p("shine"))
	L(c, 9, -2, 1, 20, alpha(WHITE, 0.4))
	for _, y in ipairs({ 0, 22 }) do
		F(c, 5, y, 22, 2, dark)
		L(c, 5, y, 20, 1, lt(dark, 0.4))
		for x = 7, 25, 6 do F(c, x, y + 1, 1, 1, lt(metal, 0.3)) end
	end
	O.ball(c, 17, 9, 5, 5, paper)
	for _, q in ipairs({ { 14, 8 }, { 15, 6 }, { 19, 6 }, { 20, 8 } }) do F(c, q[1], q[2], 1, 1, p("paper_ink")) end
	F(c, 17, 6, 1, 4, p("tray_red"))
	I(c, 16, 10, 2, 1)
	B(c, 12, 17, 10, 3, p("tray_red"), { r = 1 })
	F(c, 14, 18, 6, 1, paper)
	-- a drip and a tap
	F(c, 13, 25, 4, 2, dark)
	F(c, 14, 27, 1, 2, lt(metal, 0.3))
	S(c, 6, 28, 20, 1, dk(body, 0.35))
end)

O.tile("elevator", { floors = O.ALL, h = 45, oy = 13 }, function(c, p, level)
	local frame, door, alt, gold = p("elevator_frame"), p("elevator_door"), p("elevator_door_alt"), p("gold")
	B(c, 1, -12, 30, 43, frame, { r = 1 })
	F(c, 2, -11, 28, 1, lt(frame, 0.22))
	O.inset(c, 3, -5, 26, 35, dk(frame, 0.3))
	for _, q in ipairs({ { 4, door }, { 17, alt } }) do
		local x, col = q[1], q[2]
		F(c, x, -4, 11, 34, col)
		F(c, x, -4, 11, 1, dk(col, 0.3))
		F(c, x, -3, 11, 1, dk(col, 0.14))
		F(c, x, -2, 1, 32, lt(col, 0.22))
		F(c, x + 10, -2, 1, 32, dk(col, 0.18))
		F(c, x + 5, -2, 1, 30, lt(col, 0.07))
		F(c, x + 7, -2, 1, 30, dk(col, 0.06))
		F(c, x, 28, 11, 2, dk(col, 0.2))
		F(c, x, 28, 11, 1, lt(col, 0.18))
	end
	F(c, 5, -3, 2, 31, lt(door, 0.35))
	L(c, 5, -1, 1, 18, alpha(WHITE, 0.35))
	I(c, 15, -4, 2, 34)
	F(c, 3, 30, 26, 1, lt(p("metal"), 0.25))
	-- the floor indicator
	I(c, 11, -10, 10, 4)
	F(c, 13, -9, 2, 2, p("elevator_lamp"))
	F(c, 17, -9, 2, 2, p("screen_text"))
	L(c, 13, -9, 1, 1, lt(p("elevator_lamp"), 0.55))
	L(c, 17, -9, 1, 1, lt(p("screen_text"), 0.55))
	-- the call button
	if level >= 3 then -- brass doors surround
		F(c, 2, -5, 28, 1, gold)
		F(c, 2, -5, 1, 35, gold)
		F(c, 29, -5, 1, 35, gold)
		L(c, 2, -5, 12, 1, lt(gold, 0.5))
		L(c, 2, -4, 1, 14, lt(gold, 0.4))
		S(c, 29, 8, 1, 22, dk(gold, 0.28))
		for _, x in ipairs({ 6, 24 }) do F(c, x, -9, 2, 2, gold) end
	else
		for _, x in ipairs({ 5, 26 }) do F(c, x, -9, 1, 2, dk(frame, 0.35)) end
	end
end)

A.done()
