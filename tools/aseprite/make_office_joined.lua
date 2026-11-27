-- Pieces that join into bigger ones (art_src/tiles): glass partitions, long meeting tables,
-- the boss's desk and the edge of the roof. Tags m<mask>: UP 1, DOWN 2, LEFT 4, RIGHT 8.
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash

local TAGS = {}
for mask = 0, 15 do TAGS[#TAGS + 1] = "m" .. mask end

local function bits(tag)
	local mask = tonumber(tag:sub(2))
	return mask & 1 ~= 0, mask & 2 ~= 0, mask & 4 ~= 0, mask & 8 ~= 0
end

-- ------------------------------------------------------------------ glass partitions

O.tile("glass", { floors = O.ALL, tags = TAGS, h = 40, oy = 8 }, function(c, p, level, look, tag)
	local up, down, left, right = bits(tag)
	local glass, frame, edge, shine = p("glass"), p("glass_frame"), p("glass_edge"), p("glass_shine")
	local ga = app.pixelColor.rgbaA(glass) / 255
	local across = left or right or not (up or down)
	local post_light, post_dark = lt(frame, 0.22), dk(frame, 0.3)
	if up or down then -- the part that runs away from the camera
		local top = -8
		local bottom = down and 32 or 28
		if across and not down then bottom = -2 end
		if bottom > top then
			local from = up and 0 or top -- the pane above already fills the overlap
			F(c, 12, from, 8, bottom - from, alpha(glass, math.min(1, ga * 1.5)))
			F(c, 12, top, 1, bottom - top, frame)
			F(c, 13, top, 1, bottom - top, alpha(post_light, 0.85))
			F(c, 19, top, 1, bottom - top, post_dark)
			F(c, 18, top, 1, bottom - top, alpha(frame, 0.55))
			F(c, 15, from, 1, bottom - from, shine)
			if down then
				F(c, 14, 14, 4, 1, alpha(edge, 0.55))
				F(c, 14, 15, 4, 1, alpha(post_dark, 0.45))
			else
				F(c, 12, bottom - 2, 8, 1, frame)
				F(c, 12, bottom - 1, 8, 1, post_dark)
				if not across then F(c, 12, bottom, 8, 1, alpha(INK, 0.55)) end
			end
			if not up then
				F(c, 12, top, 8, 1, lt(edge, 0.4))
				F(c, 12, top + 1, 8, 1, edge)
				F(c, 13, top + 2, 6, 1, alpha(post_dark, 0.6))
			end
		end
	end
	if not across then return end
	local from = left and 0 or 12
	local to = right and 32 or 20
	if not left and not right then from, to = 0, 32 end
	local w = to - from
	F(c, from, -8, w, 38, glass)
	-- the pane gets denser towards the floor
	F(c, from, 19, w, 9, alpha(glass, math.min(1, ga * 1.2)))
	-- the top rail
	F(c, from, -8, w, 1, lt(edge, 0.4))
	F(c, from, -7, w, 1, edge)
	F(c, from, -6, w, 1, alpha(frame, 0.75))
	F(c, from, -5, w, 1, alpha(frame, 0.25))
	-- the frosted band with its dotted rows
	F(c, from, 12, w, 5, alpha(edge, 0.24))
	F(c, from, 12, w, 1, alpha(edge, 0.45))
	F(c, from, 16, w, 1, alpha(frame, 0.35))
	for x = from + 1, to - 1 do
		if x % 2 == 0 then F(c, x, 14, 1, 1, alpha(edge, 0.55)) end
	end
	F(c, from, 18, w, 1, alpha(edge, 0.3))
	-- reflections
	if w >= 30 then
		for i = 0, 6 do
			F(c, 5 + i, 8 - i * 2, 1, 2, shine)
			F(c, 6 + i, 7 - i * 2, 1, 1, alpha(shine, 0.3))
			F(c, 18 + i, 27 - i, 1, 1, alpha(shine, 0.4))
		end
		for i = 0, 3 do F(c, 10 + i, 9 - i * 2, 1, 2, alpha(shine, 0.3)) end
	elseif w >= 20 then
		local x = left and 4 or 21
		for i = 0, 4 do F(c, x + i, 7 - i * 2, 1, 2, alpha(shine, 0.4)) end
	end
	-- the bottom rail
	F(c, from, 27, w, 1, alpha(INK, 0.25))
	F(c, from, 28, w, 1, lt(edge, 0.2))
	F(c, from, 29, w, 1, frame)
	F(c, from, 30, w, 1, dk(frame, 0.15))
	F(c, from, 31, w, 1, post_dark)
	for x = from + 6, to - 4, 20 do F(c, x, 30, 1, 1, lt(frame, 0.35)) end
	-- the posts at the free ends
	if not left then
		F(c, from, -8, 1, 40, post_dark)
		F(c, from + 1, -7, 1, 38, post_light)
		F(c, from, -8, 2, 1, lt(edge, 0.4))
	end
	if not right then
		F(c, to - 2, -7, 1, 38, frame)
		F(c, to - 1, -8, 1, 40, post_dark)
		F(c, to - 2, -8, 2, 1, edge)
	end
end)

-- ------------------------------------------------------------------ meeting tables

O.tile("meeting_table", { floors = O.ALL, tags = TAGS, frames = 3, h = 38, oy = 6, foot = { 0, 32 } },
	function(c, p, level, look, tag)
		local _, _, left, right = bits(tag)
		local top, side = p("meeting_top"), p("meeting_edge")
		if level == 2 then -- a pale glass top on steel
			top, side = dk(p("glass_edge"), 0.14), p("metal_dark")
		elseif level >= 4 then -- black stone in a golden rim
			top, side = lt(p("boss_item"), 0.12), dk(p("gold"), 0.2)
		end
		local from = left and 0 or 2
		local to = right and 32 or 30
		local w = to - from
		if not left then O.leg(c, from + 3, 26, 3, 5, dk(side, 0.35)) end
		if not right then O.leg(c, to - 6, 26, 3, 5, dk(side, 0.45)) end
		-- the body: the edge band, then the top
		F(c, from, -5, w, 32, side)
		F(c, from, -4, w, 24, top)
		F(c, from, -4, w, 1, lt(top, 0.3))
		F(c, from, -3, w, 1, lt(top, 0.14))
		F(c, from, 19, w, 1, dk(top, 0.16))
		F(c, from, 20, w, 1, lt(side, 0.34))
		F(c, from, 21, w, 1, lt(side, 0.16))
		F(c, from, 24, w, 1, dk(side, 0.14))
		F(c, from, 25, w, 2, dk(side, 0.3))
		if level >= 4 then
			-- gold rim round the stone and its veins
			F(c, from, -4, w, 1, p("gold"))
			F(c, from, 19, w, 1, p("gold"))
			F(c, from, -3, w, 1, dk(top, 0.4))
			for i = 0, 3 do
				F(c, 3 + (look * 7 + i * 9) % 24, 2 + (look * 3 + i * 5) % 14, 3, 1, alpha(lt(top, 0.5), 0.35))
			end
		elseif level == 2 then
			for i = 0, 2 do L(c, 4 + look * 3 + i, 12 - i * 3, 1, 3, alpha(A.color("pure_white"), 0.3)) end
		elseif level < 2 then
			O.grain(c, from, -1, w, 18, top, look + 40, 7)
		end
		if level >= 2 then -- a polished reflection
			F(c, 4 + look % 3 * 5, 0, 7, 1, lt(top, 0.16))
			F(c, 5 + look % 3 * 5, 1, 4, 1, lt(top, 0.08))
			F(c, 8 + look % 3 * 5, 15, 9, 1, lt(top, 0.12))
		end
		if level == 3 then -- a green leather inlay
			local x0 = left and from or from + 4
			local x1 = right and to or to - 4
			local leather = dk(p("leaf"), 0.3)
			F(c, x0, 2, x1 - x0, 15, leather)
			F(c, x0, 2, x1 - x0, 1, dk(leather, 0.35))
			F(c, x0, 16, x1 - x0, 1, lt(leather, 0.22))
			local stitch = mix(p("gold"), leather, 0.35)
			for x = x0 + 1, x1 - 2, 3 do
				F(c, x, 3, 1, 1, stitch)
				F(c, x, 15, 1, 1, stitch)
			end
			if not left then F(c, x0, 2, 1, 15, dk(leather, 0.25)) end
			if not right then F(c, x1 - 1, 2, 1, 15, lt(leather, 0.15)) end
		end
		I(c, from, -6, w, 1)
		I(c, from, 27, w, 1)
		if not left then
			I(c, from - 1, -5, 1, 32)
			F(c, from, -4, 1, 23, lt(top, 0.2))
		end
		if not right then
			I(c, to, -5, 1, 32)
			F(c, to - 1, -4, 1, 30, dk(side, 0.2))
		end
		-- what lies on it
		if look == 0 then
			I(c, 8, 16, 14, 1, alpha(INK, 0.3))
			O.sheet(c, 8, 7, 12, 9, function(k) return p(k == "paper" and "meeting_paper" or k) end, 0)
			F(c, 10, 9, 7, 1, p("paper_ink"))
			F(c, 10, 12, 6, 1, p("paper_ink"))
			F(c, 10, 14, 3, 1, p("paper_ink"))
			O.block(c, 22, 9, 1, 7, p("mug"), { r = 0, flat = true })
			F(c, 22, 9, 1, 2, lt(p("mug"), 0.4))
			F(c, 22, 15, 1, 1, INK)
		elseif look == 1 then
			S(c, 13, 14, 7, 2, alpha(INK, 0.28))
			local mug = p("mug")
			O.block(c, 12, 8, 6, 6, mug)
			F(c, 13, 8, 4, 2, p("machine_dark"))
			L(c, 13, 8, 2, 1, lt(p("machine_dark"), 0.3))
			L(c, 13, 11, 1, 2, lt(mug, 0.4))
			I(c, 19, 9, 2, 5)
			F(c, 19, 10, 1, 3, mug)
			L(c, 14, 3, 1, 2, alpha(p("shine"), 0.8))
			L(c, 15, 2, 1, 2, alpha(p("shine"), 0.4))
			F(c, 22, 14, 4, 1, p("meeting_paper"))
		else
			S(c, 10, 15, 14, 1, alpha(INK, 0.3))
			O.block(c, 9, 8, 14, 7, p("monitor"))
			O.inset(c, 11, 9, 10, 4, p("screen"))
			F(c, 12, 10, 6, 1, p("screen_text"))
			F(c, 12, 12, 3, 1, mix(p("screen_text"), p("screen"), 0.4))
			F(c, 13, 14, 6, 1, dk(p("monitor"), 0.28))
		end
	end)

-- ------------------------------------------------------------------ the boss's desk

O.tile("boss_desk", { lv = 5, tags = TAGS, frames = 6, w = 42, h = 43, ox = 5, oy = 11, foot = { -2, 36 } },
	function(c, p, level, look, tag)
		local _, _, left, right = bits(tag)
		local wood, light, shade, gold = p("boss_wood"), p("boss_light"), p("boss_shade"), p("gold")
		local from = left and 0 or -5
		local to = right and 32 or 37
		local w = to - from
		-- the front panels
		local fx = from + (left and 0 or 2)
		local fw = w - (left and 0 or 2) - (right and 0 or 2)
		F(c, fx, 15, fw, 16, shade)
		F(c, fx, 17, fw, 1, dk(shade, 0.35))
		F(c, fx, 30, fw, 1, dk(shade, 0.4))
		F(c, 3, 19, 26, 11, dk(wood, 0.1))
		F(c, 3, 19, 26, 1, light)
		F(c, 3, 20, 1, 10, mix(light, wood, 0.5))
		F(c, 28, 20, 1, 10, dk(shade, 0.2))
		F(c, 3, 29, 26, 1, dk(shade, 0.2))
		F(c, 6, 21, 20, 1, dk(shade, 0.25))
		F(c, 6, 22, 20, 5, lt(shade, 0.08))
		F(c, 6, 26, 20, 1, dk(light, 0.15))
		O.grain(c, 7, 22, 18, 4, lt(shade, 0.08), look + 7, 3)
		O.block(c, 13, 23, 6, 2, gold, { r = 0, flat = true })
		L(c, 13, 23, 4, 1, lt(gold, 0.55))
		S(c, 13, 24, 6, 1, dk(gold, 0.25))
		-- the thick top over them
		F(c, from, -3, w, 18, wood)
		F(c, from, -3, w, 1, lt(light, 0.2))
		F(c, from, -2, w, 1, light)
		F(c, from, -1, w, 1, mix(light, wood, 0.6))
		F(c, from, 11, w, 1, dk(wood, 0.18))
		F(c, from, 12, w, 1, dk(gold, 0.15))
		F(c, from, 13, w, 1, lt(light, 0.12))
		F(c, from, 14, w, 1, dk(light, 0.12))
		F(c, from, 15, w, 1, dk(light, 0.35))
		for x = from + 3, to - 3, 6 do F(c, x, 12, 1, 1, lt(gold, 0.35)) end
		for i = 0, 2 do -- grain of the wood
			local y = 2 + (i * 3 + look) % 6
			F(c, 2 + i * 11, y, 7, 1, mix(light, wood, 0.5))
			F(c, 4 + i * 11, y + 1, 4, 1, dk(wood, 0.14))
		end
		I(c, from, -4, w, 1)
		I(c, from, 16, w, 1)
		I(c, fx, 31, fw, 1)
		if not left then
			I(c, from - 1, -3, 1, 19)
			I(c, from + 1, 16, 1, 15)
			F(c, from, -2, 1, 13, light)
		end
		if not right then
			I(c, to, -3, 1, 19)
			I(c, to - 2, 16, 1, 15)
			F(c, to - 1, -2, 1, 17, dk(wood, 0.25))
		end
		if not left then -- the lamp and a pile of papers
			S(c, -1, 7, 13, 1, alpha(INK, 0.3))
			F(c, 3, -4, 2, 9, gold)
			L(c, 3, -4, 1, 8, lt(gold, 0.5))
			I(c, 2, -4, 1, 8)
			I(c, 5, -4, 1, 8)
			O.block(c, -2, -10, 12, 5, p("leaf"), { r = 1 })
			L(c, 0, -9, 4, 1, lt(p("leaf_light"), 0.4))
			F(c, 0, -5, 8, 1, p("lamp_glow"))
			L(c, 1, -3, 1, 1, alpha(p("lamp_glow"), 0.45))
			L(c, 6, -2, 1, 1, alpha(p("lamp_glow"), 0.35))
			O.block(c, 0, 4, 8, 3, gold, { r = 1, top = 1, bottom = 1 })
			S(c, 17, 8, 11, 1, alpha(INK, 0.3))
			O.sheet(c, 17, 2, 10, 7, p, 0)
			O.sheet(c, 16, 0, 10, 7, p, 0)
			F(c, 18, 2, 6, 1, p("paper_ink"))
			F(c, 18, 4, 4, 1, p("paper_ink"))
			F(c, 22, 5, 2, 1, p("tray_red"))
		elseif not right then -- the black telephone and a glass
			local item = p("boss_item")
			S(c, 11, 9, 17, 1, alpha(INK, 0.35))
			O.block(c, 12, 1, 14, 7, item)
			O.block(c, 11, -3, 16, 3, item)
			L(c, 12, -3, 13, 1, lt(item, 0.35))
			F(c, 11, -1, 4, 1, lt(item, 0.14))
			O.oval(c, 19, 5, 3, 2, p("paper"))
			F(c, 18, 4, 2, 2, dk(item, 0.1))
			F(c, 14, 3, 1, 1, gold)
			F(c, 24, 3, 1, 1, gold)
			for i = 0, 2 do I(c, 27 + i % 2, 0 + i * 2, 1, 2) end
			local water = p("water")
			S(c, 3, 9, 6, 1, alpha(INK, 0.3))
			O.block(c, 3, 2, 4, 6, alpha(water, 0.8), { flat = true })
			F(c, 3, 5, 4, 3, p("food_b"))
			F(c, 3, 7, 4, 1, dk(p("food_b"), 0.25))
			L(c, 4, 2, 1, 5, alpha(A.color("pure_white"), 0.65))
		else -- black shades and the name plate
			local item = p("boss_item")
			S(c, 8, 5, 18, 1, alpha(INK, 0.3))
			I(c, 6, 0, 20, 1, item)
			F(c, 8, 0, 7, 4, item)
			F(c, 17, 0, 7, 4, item)
			F(c, 9, 4, 5, 1, alpha(item, 0.8))
			F(c, 18, 4, 5, 1, alpha(item, 0.8))
			L(c, 9, 1, 2, 1, p("shine"))
			L(c, 11, 2, 1, 1, p("shine"))
			L(c, 18, 1, 2, 1, p("shine"))
			L(c, 20, 2, 1, 1, p("shine"))
			S(c, 10, 12, 15, 1, alpha(INK, 0.35))
			O.block(c, 9, 7, 14, 4, gold, { r = 0 })
			L(c, 10, 7, 6, 1, lt(gold, 0.65))
			F(c, 11, 9, 4, 1, shade)
			F(c, 16, 9, 5, 1, shade)
		end
	end)

-- ------------------------------------------------------------------ the edge of the roof

local function parapet(c, p, up, down, left, right)
	local stone, rail = p("metal_dark"), p("gold")
	if down then
		I(c, 0, 24, 32, 1)
		F(c, 0, 25, 32, 6, stone)
		F(c, 0, 25, 32, 1, lt(stone, 0.42))
		F(c, 0, 26, 32, 1, lt(stone, 0.2))
		F(c, 0, 29, 32, 1, dk(stone, 0.18))
		F(c, 0, 30, 32, 1, dk(stone, 0.34))
		I(c, 0, 31, 32, 1)
		for x = 7, 31, 16 do
			F(c, x, 26, 1, 5, dk(stone, 0.3))
			F(c, x + 1, 27, 1, 3, lt(stone, 0.16))
		end
		F(c, 0, 17, 32, 1, lt(rail, 0.3))
		F(c, 0, 18, 32, 1, dk(rail, 0.2))
		I(c, 0, 16, 32, 1)
		I(c, 0, 19, 32, 1, alpha(INK, 0.6))
		for _, x in ipairs({ 3, 19 }) do
			F(c, x, 17, 1, 8, rail)
			F(c, x + 1, 19, 1, 6, dk(rail, 0.4))
			F(c, x - 1, 24, 4, 1, dk(rail, 0.3))
			F(c, x, 16, 2, 1, lt(rail, 0.45))
		end
	end
	if up then
		I(c, 0, 0, 32, 1)
		F(c, 0, 1, 32, 5, stone)
		F(c, 0, 1, 32, 1, lt(stone, 0.42))
		F(c, 0, 2, 32, 1, lt(stone, 0.2))
		F(c, 0, 5, 32, 1, dk(stone, 0.3))
		I(c, 0, 6, 32, 1)
		for x = 15, 31, 16 do F(c, x, 2, 1, 4, dk(stone, 0.3)) end
	end
	for _, side in ipairs({ { left, 0, 9, 1 }, { right, 24, 21, -1 } }) do
		if side[1] then
			local x, rx = side[2], side[3]
			I(c, x, 0, 1, 32)
			F(c, x + 1, 0, 6, 32, stone)
			F(c, x + 1, 0, 1, 32, lt(stone, 0.4))
			F(c, x + 2, 0, 1, 32, lt(stone, 0.18))
			F(c, x + 6, 0, 1, 32, dk(stone, 0.28))
			I(c, x + 7, 0, 1, 32)
			for y = 10, 31, 16 do F(c, x + 2, y, 5, 1, dk(stone, 0.3)) end
			for _, y in ipairs({ 4, 20 }) do
				local bx = math.min(rx, x + 1)
				F(c, bx, y, 9, 1, rail)
				F(c, bx, y + 1, 9, 1, dk(rail, 0.38))
			end
			F(c, rx, 0, 1, 32, lt(rail, 0.3))
			F(c, rx + 1, 0, 1, 32, dk(rail, 0.2))
			F(c, rx, 4, 2, 2, lt(rail, 0.45))
			F(c, rx, 20, 2, 2, lt(rail, 0.45))
		end
	end
	-- the corners of the ledge
	for _, q in ipairs({ { down and left, 1, 25 }, { down and right, 25, 25 }, { up and left, 1, 1 },
		{ up and right, 25, 1 } }) do
		if q[1] then O.raised(c, q[2], q[3], 6, 5, lt(stone, 0.12)) end
	end
end

O.tile("roof_edge", { lv = 5, tags = TAGS, frames = 8, h = 37 }, function(c, p, level, look, tag)
	local up, down, left, right = bits(tag)
	local sky = p("night_sky")
	local far, near = p("skyline_far"), p("skyline_near")
	F(c, 0, 0, 32, 32, sky)
	F(c, 0, 22, 32, 10, mix(sky, far, 0.35))
	F(c, 0, 27, 32, 5, mix(sky, far, 0.6))
	local h = 10 + look * 5 % 17
	local h2 = (34 - h) // 2 + 6
	local function tower(x, y, col)
		F(c, x, y, 12, 32 - y, col)
		F(c, x, y, 12, 1, lt(col, 0.28))
		F(c, x, y + 1, 1, 31 - y, lt(col, 0.1))
		F(c, x + 11, y + 1, 1, 31 - y, dk(col, 0.22))
	end
	tower(3, 32 - h, far)
	tower(17, 32 - h2, near)
	if look % 3 == 0 then F(c, 8, 32 - h - 3, 1, 3, far); F(c, 8, 32 - h - 4, 1, 1, p("tray_red")) end
	if look % 4 == 1 then F(c, 20, 32 - h2 - 2, 6, 2, near) end
	for i = 0, 5 do
		local x, y
		if (look + i) % 3 ~= 0 then
			x, y = 5 + (i % 2) * 5, 34 - h + (i // 2) * 5
			if y < 30 and y >= 32 - h + 1 then
				F(c, x, y, 2, 3, p("window_warm"))
				F(c, x, y + 2, 2, 1, dk(p("window_warm"), 0.3))
			end
		else
			x, y = 19 + (i % 2) * 5, 24 + (i // 2) * 3
			if y >= 32 - h2 + 1 and y < 31 then F(c, x, y, 2, 2, p("window_neon")) end
		end
	end
	-- dim windows
	for wy = 32 - h + 2, 29, 4 do
		for wx = 5, 12, 3 do
			if hash(5, look, wx, wy) == 0 then F(c, wx, wy, 1, 1, mix(far, p("window_warm"), 0.4)) end
		end
	end
	local white = A.color("pure_white")
	F(c, (look * 13) % 30, 3 + look % 5, 1, 1, mix(sky, white, 0.85))
	F(c, (look * 7 + 11) % 30, (look * 11) % 14, 1, 1, mix(sky, white, 0.5))
	F(c, (look * 19 + 5) % 30, (look * 5 + 3) % 10, 1, 1, mix(sky, white, 0.28))
	parapet(c, p, up, down, left, right)
end)

A.done()
