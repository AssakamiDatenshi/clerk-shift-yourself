-- Walls of the office and the things set into them (art_src/tiles). wall: tags s0..s5 are the
-- rooms a wall faces; window, door, sign, board and clock are transparent overlays.
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L, I, INK = O.A, O.F, O.S, O.L, O.I, O.INK
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash

-- ------------------------------------------------------------------ the wall itself

local function cap(c, p)
	local top = p("wall_top")
	F(c, 0, 0, 32, 7, top)
	F(c, 0, 0, 32, 1, lt(top, 0.1))
	F(c, 0, 4, 32, 1, dk(top, 0.14))
	F(c, 0, 5, 32, 1, lt(top, 0.2))
	F(c, 0, 6, 32, 1, lt(top, 0.07))
	F(c, 0, 7, 32, 1, INK)
end

local function face(c, wall)
	F(c, 0, 8, 32, 20, wall)
	F(c, 0, 8, 32, 1, dk(wall, 0.14))  -- the shadow of the ledge
	F(c, 0, 9, 32, 1, lt(wall, 0.18))
end

local function skirting(c, p)
	local base = p("wall_base")
	F(c, 0, 27, 32, 1, dk(base, 0.3))
	F(c, 0, 28, 32, 3, base)
	F(c, 0, 28, 32, 1, lt(base, 0.28))
	F(c, 0, 30, 32, 1, dk(base, 0.2))
	F(c, 0, 31, 32, 1, INK)
end

local function usual(c, p, level, look)
	local wall = p("wall")
	cap(c, p)
	face(c, wall)
	if level == 0 then -- painted bricks of the basement with a heating pipe along them
		for row = 0, 2 do
			local y = 13 + row * 5
			F(c, 0, y, 32, 1, dk(wall, 0.15))
			F(c, 0, y + 1, 32, 1, lt(wall, 0.07))
			for i = 0, 2 do
				local x = (i * 12 + row * 6 + look * 2) % 31
				F(c, x, y - 3, 1, 3, dk(wall, 0.15))
				F(c, x + 1, y - 2, 1, 2, lt(wall, 0.07))
				if (i + row + look) % 4 == 0 then F(c, x + 3, y - 2, 5, 2, dk(wall, 0.05)) end
			end
		end
		F(c, (look * 9 + 4) % 28, 25, 3, 1, lt(wall, 0.14))
		F(c, (look * 13 + 15) % 28, 20, 1, 1, dk(wall, 0.24))
		if look % 5 == 2 then -- a damp patch
			local st = p("stain")
			S(c, 9, 20, 10, 8, st)
			S(c, 8, 22, 12, 5, st)
			S(c, 11, 16, 5, 4, st)
			S(c, 12, 15, 2, 1, st)
			S(c, 13, 24, 5, 3, st)
		end
		local metal = p("metal")
		F(c, 0, 10, 32, 1, INK)
		F(c, 0, 11, 32, 3, metal)
		F(c, 0, 11, 32, 1, lt(metal, 0.4))
		F(c, 0, 13, 32, 1, dk(metal, 0.28))
		F(c, 0, 14, 32, 1, INK)
		F(c, 0, 15, 32, 1, dk(wall, 0.26)) -- its shadow on the bricks
		if look % 3 == 0 then -- a joint of the pipe
			O.block(c, 13, 10, 4, 5, p("metal_dark"), { r = 0 })
			L(c, 14, 11, 1, 1, lt(metal, 0.5))
		elseif look % 3 == 1 then -- a bracket
			I(c, 24, 9, 2, 7)
			L(c, 24, 9, 1, 1, lt(metal, 0.2))
		end
	elseif level == 1 then -- office panels and a chair rail
		F(c, 14, 10, 1, 11, dk(wall, 0.05))
		F(c, 15, 10, 1, 17, dk(wall, 0.15))
		F(c, 16, 10, 1, 17, lt(wall, 0.15))
		local rail = p("partition_trim")
		F(c, 0, 20, 32, 1, lt(rail, 0.22))
		F(c, 0, 21, 32, 1, rail)
		F(c, 0, 22, 32, 1, dk(rail, 0.15))
		F(c, 0, 23, 32, 1, dk(wall, 0.22))
		F(c, 0, 24, 32, 3, dk(wall, 0.06))
		F(c, 15, 24, 1, 3, dk(wall, 0.2))
		F(c, 16, 24, 1, 3, lt(wall, 0.08))
		F(c, (look * 7 + 3) % 12 + 1, 14 + look % 4, 2, 1, dk(wall, 0.06))
		F(c, (look * 5) % 11 + 18, 17 - look % 3, 3, 1, lt(wall, 0.07))
	elseif level == 2 then -- smooth panels with two accent lines
		local line = p("partition_trim")
		F(c, 15, 10, 1, 17, dk(wall, 0.15))
		F(c, 16, 10, 1, 17, lt(wall, 0.15))
		F(c, 0, 12, 32, 1, lt(line, 0.2))
		F(c, 0, 13, 32, 1, dk(line, 0.1))
		F(c, 0, 14, 32, 1, dk(wall, 0.14))
		F(c, 0, 15, 32, 1, line)
		F(c, 0, 16, 32, 1, dk(wall, 0.1))
		F(c, 2, 19, 11, 1, lt(wall, 0.06))
		F(c, 19, 22, 11, 1, lt(wall, 0.06))
		F(c, 3 + look % 6, 24, 2, 1, dk(wall, 0.07))
		F(c, 0, 26, 32, 1, dk(wall, 0.08))
	elseif level == 3 then -- wood panelling under a gold line
		local gold = p("gold")
		for i = 0, 3 do
			local x = i * 8 + 2
			F(c, x, 11, 3, 11, lt(wall, 0.08))
			F(c, x, 11, 1, 11, lt(wall, 0.16))
			F(c, x + 3, 11, 1, 11, dk(wall, 0.14))
			F(c, x + 1, 13 + (look + i * 3) % 6, 1, 3, dk(wall, 0.03))
		end
		F(c, 0, 10, 32, 1, gold)
		for x = 3, 31, 8 do F(c, x, 10, 1, 1, lt(gold, 0.5)) end
		local trim = p("trim")
		F(c, 0, 22, 32, 1, lt(trim, 0.15))
		F(c, 0, 23, 32, 1, dk(wall, 0.3))
		for _, x in ipairs({ 2, 18 }) do
			O.inset(c, x, 23, 12, 4, dk(wall, 0.2))
			F(c, x + 3, 25, 6, 1, dk(wall, 0.1))
		end
	else -- striped wallpaper over a dark dado
		local gold = p("gold")
		for i = 0, 3 do
			local x = i * 8 + 2
			F(c, x, 10, 4, 12, lt(wall, 0.08))
			F(c, x, 10, 1, 12, lt(wall, 0.14))
			F(c, x + 5, 10, 1, 12, mix(gold, wall, 0.55))
			for y = 12, 19, 6 do
				F(c, x + 1, y + i % 2 * 3, 2, 1, mix(gold, wall, 0.62))
				F(c, x + 2, y - 1 + i % 2 * 3, 1, 1, mix(gold, wall, 0.7))
			end
		end
		F(c, 0, 22, 32, 1, lt(gold, 0.28))
		F(c, 0, 23, 32, 1, dk(gold, 0.2))
		local base = p("wall_base")
		F(c, 0, 24, 32, 3, base)
		F(c, 0, 24, 32, 1, dk(base, 0.25))
		F(c, 15, 24, 2, 4, dk(gold, 0.25))
		F(c, 15, 24, 1, 3, dk(gold, 0.05))
		for _, x in ipairs({ 3, 19 }) do F(c, x, 26, 10, 1, lt(base, 0.14)) end
	end
	skirting(c, p)
end

local ROOM_KEYS = { "wall_tile", "wall_brick", "wall_wood", "wall_alt", "wall" }

-- the wall of a room with its own look
local function room(c, p, level, look, style)
	local wall = p(ROOM_KEYS[style])
	if style == 5 then wall = lt(wall, 0.18) end
	cap(c, p)
	face(c, wall)
	if style == 1 then -- tiled: kitchens and print rooms
		local grout = dk(wall, 0.2)
		local accent = p("accent")
		for row = 0, 2 do
			local y = 15 + row * 5
			F(c, 0, y, 32, 1, grout)
			for i = 0, 4 do
				local x = i * 7 + (row % 2) * 3
				local h = row == 2 and 3 or 4
				F(c, x, y + 1, 1, h, grout)
				F(c, x + 1, y + 1, 5, 1, lt(wall, 0.16))
				F(c, x + 1, y + 1, 1, h - 1, lt(wall, 0.1))
				if (i + row * 2 + look) % 5 == 0 then F(c, x + 2, y + 2, 4, h - 1, dk(wall, 0.05)) end
				F(c, x + 2, y + 2, 1, 1, lt(wall, 0.38))
			end
		end
		F(c, 0, 12, 32, 1, lt(accent, 0.25))
		F(c, 0, 13, 32, 1, accent)
		F(c, 0, 14, 32, 1, dk(accent, 0.22))
	elseif style == 2 then -- bare bricks: store rooms
		local joint = dk(wall, 0.27)
		for row = 0, 4 do
			local y = 10 + row * 4
			if y < 27 then
				F(c, 0, y, 32, 1, joint)
				local h = math.min(3, 27 - y - 1)
				for i = 0, 3 do
					local at = (i * 9 + row * 5 + look) % 31
					F(c, at, y + 1, 1, h, joint)
					F(c, at + 1, y + 1, 5, 1, lt(wall, 0.13))
					if (i + row + look) % 4 == 0 then
						F(c, at + 1, y + 1, 5, h, lt(wall, 0.1))
						F(c, at + 1, y + 1, 5, 1, lt(wall, 0.2))
					elseif (i + row * 2 + look) % 5 == 0 then
						F(c, at + 1, y + 1, 6, h, dk(wall, 0.09))
					end
					F(c, (at + 3) % 32, y + 2, 1, 1, dk(wall, 0.16))
				end
			end
		end
	elseif style == 3 then -- wooden panels
		for i = 0, 3 do
			local x = i * 8
			F(c, x, 10, 1, 17, dk(wall, 0.34))
			F(c, x + 1, 10, 1, 17, lt(wall, 0.16))
			F(c, x + 7, 10, 1, 17, dk(wall, 0.1))
			local g = 11 + (look + i * 3) % 6
			F(c, x + 4, g, 1, 5, dk(wall, 0.16))
			F(c, x + 5, g + 3, 1, 4, dk(wall, 0.1))
			F(c, x + 3, g + 6, 1, 2, lt(wall, 0.08))
			if (look + i) % 5 == 0 then
				F(c, x + 3, 24, 3, 2, dk(wall, 0.2))
				F(c, x + 4, 24, 1, 1, dk(wall, 0.34))
			end
		end
		local rail = level >= 3 and p("gold") or dk(wall, 0.2)
		F(c, 0, 21, 32, 1, dk(wall, 0.3))
		F(c, 0, 22, 32, 1, lt(rail, 0.3))
		F(c, 0, 23, 32, 1, rail)
		F(c, 0, 24, 32, 1, dk(wall, 0.3))
	elseif style == 4 then -- painted in a strong colour: meeting rooms
		local trim = p("trim")
		for i = 1, 6 do
			F(c, hash(29, look, i, 31), 11 + hash(8, look, i, 32), 2, 1, i % 2 == 0 and lt(wall, 0.05) or dk(wall, 0.05))
		end
		F(c, 0, 20, 32, 1, lt(trim, 0.25))
		F(c, 0, 21, 32, 1, trim)
		F(c, 0, 22, 32, 1, dk(trim, 0.25))
		F(c, 0, 23, 32, 4, dk(wall, 0.22))
		F(c, 0, 23, 32, 1, dk(wall, 0.34))
		for _, x in ipairs({ 3, 19 }) do
			F(c, x, 25, 10, 1, dk(wall, 0.12))
			F(c, x, 26, 10, 1, dk(wall, 0.32))
		end
		if level >= 3 then
			local gold = p("gold")
			for i = 0, 2 do
				local x = 5 + i * 11
				F(c, x, 14, 2, 2, gold)
				F(c, x, 14, 1, 1, lt(gold, 0.5))
				F(c, x + 1, 16, 1, 1, dk(wall, 0.18))
			end
		end
	else -- light panels: entrance halls
		F(c, 2, 11, 28, 15, INK)
		F(c, 3, 12, 26, 13, dk(wall, 0.07))
		F(c, 3, 12, 26, 1, dk(wall, 0.22))
		F(c, 3, 13, 1, 11, dk(wall, 0.15))
		F(c, 3, 24, 26, 1, lt(wall, 0.25))
		O.raised(c, 5, 14, 22, 9, lt(wall, 0.08))
		for i = 0, 5 do F(c, 8 + i, 20 - i, 1, 1, lt(wall, 0.3)) end
		for i = 0, 3 do F(c, 12 + i, 20 - i, 1, 1, lt(wall, 0.2)) end
		for _, q in ipairs({ { 2, 11 }, { 29, 11 }, { 2, 25 }, { 29, 25 } }) do F(c, q[1], q[2], 1, 1, wall) end
		if level >= 3 then
			local gold = p("gold")
			F(c, 0, 10, 32, 1, gold)
			F(c, 5, 10, 3, 1, lt(gold, 0.5))
		end
	end
	skirting(c, p)
end

O.tile("wall", { floors = O.ALL, frames = 8, tags = { "s0", "s1", "s2", "s3", "s4", "s5" } },
	function(c, p, level, look, tag)
		local style = tonumber(tag:sub(2))
		if style == 0 then usual(c, p, level, look) else room(c, p, level, look, style) end
	end)

O.tile("wall_top", { floors = O.ALL, frames = 8 }, function(c, p, level, look)
	local top = p("wall_top")
	F(c, 0, 0, 32, 32, top)
	F(c, 0, 0, 32, 1, lt(top, 0.16))
	F(c, 0, 1, 32, 1, lt(top, 0.05))
	F(c, 0, 30, 32, 1, dk(top, 0.1))
	F(c, 0, 31, 32, 1, dk(top, 0.25))
	local x, x2 = 6 + look % 3 * 6, 14 - look % 4 * 3
	F(c, x, 8, 6, 1, lt(top, 0.09))
	F(c, x + 1, 9, 5, 1, dk(top, 0.06))
	F(c, x2, 21, 8, 1, dk(top, 0.13))
	F(c, x2 + 1, 22, 6, 1, lt(top, 0.05))
	for i = 1, 5 do
		F(c, hash(30, look, i, 41) + 1, hash(26, look, i, 42) + 3, 1, 1,
			i % 2 == 0 and lt(top, 0.08) or dk(top, 0.1))
	end
end)

-- ------------------------------------------------------------------ windows

-- windows differ in what is seen through them and in how the blinds hang
O.tile("window", { floors = O.ALL, frames = 8 }, function(c, p, level, look)
	local trim = p("trim")
	if level == 0 then -- a basement window high under the ceiling: the pavement and passing feet
		O.block(c, 3, 8, 26, 12, dk(trim, 0.2))
		O.inset(c, 5, 10, 22, 8, p("sky"))
		F(c, 5, 12, 22, 2, mix(p("sky"), p("sky_low"), 0.5))
		F(c, 5, 15, 22, 3, p("concrete_line"))
		F(c, 5, 15, 22, 1, lt(p("concrete_line"), 0.22))
		for i = 0, 3 do F(c, 7 + i * 6 + look % 3, 17, 2, 1, dk(p("concrete_line"), 0.18)) end
		if look % 3 ~= 1 then
			for _, x in ipairs({ 8 + look % 5, 13 + look % 5 }) do
				F(c, x, 11, 2, 4, INK)
				F(c, x - 1, 14, 4, 2, INK)
				F(c, x, 14, 2, 1, lt(INK, 0.22))
			end
		end
		for _, x in ipairs({ 9, 15, 21 }) do -- the bars
			F(c, x, 8, 1, 12, p("metal_dark"))
			L(c, x, 9, 1, 9, alpha(lt(p("metal"), 0.35), 0.75))
		end
		O.block(c, 2, 20, 28, 2, p("wall_top"), { r = 0, flat = true })
		L(c, 2, 20, 28, 1, lt(p("wall_top"), 0.35))
		return
	end
	O.block(c, 3, 9, 26, 17, trim)
	local sky = level < 4 and p("sky") or p("night_sky")
	F(c, 5, 11, 22, 13, sky)
	if level < 4 then
		F(c, 5, 16, 22, 2, mix(sky, p("sky_low"), 0.5))
		F(c, 5, 18, 22, 6, p("sky_low"))
	else
		F(c, 5, 21, 22, 3, mix(sky, p("skyline_far"), 0.45))
	end
	if level == 1 and look % 2 == 0 then -- a tree outside
		local leaf, light = p("leaf"), p("leaf_light")
		O.oval(c, 11, 19, 6, 5, leaf)
		F(c, 5, 19, 2, 5, leaf)
		O.oval(c, 9, 17, 3, 2, light)
		F(c, 12, 20, 2, 1, light)
		F(c, 8, 22, 6, 2, dk(leaf, 0.2))
		F(c, 19, 14, 5, 2, alpha(A.color("pure_white"), 0.7))
		F(c, 21, 13, 2, 1, alpha(A.color("pure_white"), 0.7))
	else -- the city, higher floors see more of it
		if level < 3 then
			L(c, 18 + look % 3, 13, 5, 1, alpha(A.color("pure_white"), 0.55))
			L(c, 20 + look % 3, 12, 2, 1, alpha(A.color("pure_white"), 0.55))
		end
		for i = 0, 3 do
			local h = 3 + (look * 3 + i * 5) % (4 + level)
			local col = i % 2 == 1 and p("skyline_far") or p("skyline_near")
			F(c, 6 + i * 5, 24 - h, 4, h, col)
			F(c, 6 + i * 5, 24 - h, 1, h, lt(col, 0.16))
			F(c, 7 + i * 5, 26 - h, 1, 1, p("window_warm"))
			if h > 5 then F(c, 8 + i * 5, 28 - h, 1, 1, p("window_warm")) end
		end
		if level == 4 then
			F(c, 8 + look % 12, 13, 1, 1, alpha(A.color("pure_white"), 0.9))
			F(c, 20, 12 + look % 3, 1, 1, alpha(A.color("pure_white"), 0.6))
			F(c, 13 + look % 7, 12, 1, 1, alpha(p("window_neon"), 0.8))
		end
	end
	F(c, 15, 11, 2, 13, trim)
	L(c, 15, 11, 1, 13, lt(trim, 0.22))
	S(c, 16, 11, 1, 13, dk(trim, 0.2))
	S(c, 5, 11, 10, 1, alpha(INK, 0.4))
	S(c, 17, 11, 10, 1, alpha(INK, 0.4))
	L(c, 5, 12, 22, 1, alpha(A.color("pure_white"), 0.4))
	for i = 0, 3 do L(c, 7 + i, 21 - i, 1, 1, alpha(A.color("pure_white"), 0.35)) end
	if level <= 2 then -- blinds: raised, half down or tilted
		local kind = look % 3
		if kind == 0 then
			F(c, 5, 11, 22, 1, lt(trim, 0.15))
			F(c, 5, 12, 22, 1, dk(trim, 0.24))
		elseif kind == 1 then
			for row = 0, 3 do
				F(c, 5, 11 + row * 2, 22, 1, lt(trim, 0.08))
				S(c, 5, 12 + row * 2, 22, 1, alpha(INK, 0.28))
			end
			F(c, 5, 18, 22, 1, dk(trim, 0.2))
			I(c, 24, 11, 1, 12)
			F(c, 24, 23, 1, 1, dk(trim, 0.3))
		else
			for row = 0, 5 do
				F(c, 5, 12 + row * 2, 22, 1, alpha(trim, 0.68))
			end
			F(c, 8, 11, 1, 13, alpha(INK, 0.35))
		end
	else -- heavy curtains upstairs
		local sofa, deep, gold = p("sofa"), p("sofa_dark"), p("gold")
		for _, side in ipairs({ 2, 25 }) do
			F(c, side, 9, 5, 18, sofa)
			F(c, side, 10, 1, 17, lt(sofa, 0.18))
			F(c, side + 2, 10, 1, 16, deep)
			F(c, side + 4, 10, 1, 17, dk(sofa, 0.16))
			F(c, side, 19, 5, 2, gold)
			F(c, side, 19, 2, 1, lt(gold, 0.45))
			F(c, side, 20, 5, 1, dk(gold, 0.2))
			I(c, side - 1, 11, 1, 16)
			I(c, side + 5, 11, 1, 16)
			I(c, side, 27, 5, 1)
		end
		F(c, 1, 8, 30, 3, gold)
		L(c, 1, 8, 30, 1, lt(gold, 0.45))
		S(c, 1, 10, 30, 1, dk(gold, 0.3))
		for x = 4, 27, 4 do F(c, x, 9, 1, 1, dk(gold, 0.18)) end
		I(c, 1, 7, 30, 1)
		I(c, 0, 8, 1, 3)
		I(c, 31, 8, 1, 3)
		I(c, 7, 11, 18, 1, alpha(INK, 0.35))
	end
	F(c, 2, 26, 28, 2, trim)
	L(c, 2, 26, 28, 1, lt(trim, 0.35))
	S(c, 2, 27, 28, 1, dk(trim, 0.22))
	I(c, 2, 28, 28, 1, alpha(INK, 0.45))
	if level >= 1 and look % 4 == 3 then -- a flower pot on the sill
		O.block(c, 20, 22, 4, 4, p("pot"), { r = 0, top = 1, bottom = 1 })
		O.ball(c, 22, 20, 3, 2, p("leaf_light"), { ink = alpha(INK, 0.7) })
		F(c, 21, 17, 1, 1, p("leaf_light"))
	end
end)

-- seen from above: a pane set into the side wall; frame 0 on the left, frame 1 on the right
O.tile("side_window", { floors = O.ALL, frames = 2 }, function(c, p, level, look)
	local top, trim = p("wall_top"), p("trim")
	F(c, 0, 0, 32, 32, top)
	F(c, 0, 0, 32, 1, lt(top, 0.16))
	F(c, 0, 31, 32, 1, dk(top, 0.25))
	local x = look == 1 and 5 or 17
	local sky = level < 4 and p("sky") or p("window_neon")
	O.block(c, x, 2, 10, 28, trim)
	O.inset(c, x + 2, 4, 6, 24, sky)
	L(c, x + 2, 5, 2, 22, alpha(A.color("pure_white"), 0.35))
	for i = 0, 2 do
		L(c, x + 5 - i, 8 + i, 1, 1, alpha(A.color("pure_white"), 0.5))
		L(c, x + 6 - i, 21 + i, 1, 1, alpha(A.color("pure_white"), 0.4))
	end
	F(c, x + 1, 15, 8, 2, trim)
	L(c, x + 1, 15, 8, 1, lt(trim, 0.25))
	S(c, x + 1, 16, 8, 1, dk(trim, 0.2))
	if level == 0 then -- the basement bars
		for _, y in ipairs({ 9, 21 }) do
			F(c, x + 2, y, 6, 1, p("metal_dark"))
			L(c, x + 2, y, 2, 1, lt(p("metal"), 0.25))
		end
	end
end)

-- ------------------------------------------------------------------ things on a wall

O.tile("door", { floors = O.ALL }, function(c, p, level)
	local door, deep = p("door"), p("door_dark")
	O.block(c, 6, 4, 20, 28, door, { r = 1 })
	S(c, 7, 6, 1, 26, dk(door, 0.22))   -- the leaf inside its frame
	S(c, 8, 6, 17, 1, dk(door, 0.22))
	L(c, 24, 7, 1, 25, lt(door, 0.18))
	for _, y in ipairs({ 8, 20 }) do
		O.inset(c, 9, y, 14, 9, deep)
		O.raised(c, 11, y + 2, 10, 5, mix(deep, door, 0.3))
	end
	if level >= 3 then
		for _, y in ipairs({ 8, 20 }) do F(c, 12, y + 4, 8, 1, mix(p("gold"), deep, 0.45)) end
	end
	local knob = p("window_warm")
	I(c, 20, 17, 5, 4)
	F(c, 21, 18, 3, 2, knob)
	L(c, 21, 18, 1, 1, lt(knob, 0.6))
	S(c, 23, 19, 1, 1, dk(knob, 0.35))
	F(c, 8, 30, 16, 1, lt(door, 0.1))
end)

O.tile("sign", { floors = O.ALL }, function(c, p, level)
	local sign = p("sign")
	O.block(c, 5, 8, 22, 12, sign)
	F(c, 8, 11, 12, 2, p("door_dark"))
	F(c, 8, 15, 5, 2, p("door_dark"))
	F(c, 14, 15, 3, 2, p("door_dark"))
	local arrow = p("mug")
	for i = 0, 2 do F(c, 21 + i, 12 + i, 1, 6 - i * 2, arrow) end
	L(c, 21, 12, 1, 3, lt(arrow, 0.35))
	for _, q in ipairs({ { 6, 9 }, { 25, 9 }, { 6, 18 }, { 25, 18 } }) do F(c, q[1], q[2], 1, 1, dk(sign, 0.35)) end
	S(c, 6, 21, 22, 1, alpha(INK, 0.22))
end)

O.tile("board", { floors = O.ALL }, function(c, p, level)
	local cork = p("cork")
	O.block(c, 3, 5, 26, 18, dk(cork, 0.28))
	O.inset(c, 4, 6, 24, 16, cork)
	for i = 1, 26 do
		F(c, 5 + hash(22, i, 1, 51), 7 + hash(14, i, 2, 52), 1, 1, i % 2 == 0 and dk(cork, 0.14) or lt(cork, 0.14))
	end
	local function note(x, y, w, h, col, pin)
		S(c, x + 1, y + h, w, 1, alpha(INK, 0.3))
		S(c, x + w, y + 1, 1, h, alpha(INK, 0.3))
		O.block(c, x, y, w, h, col, { r = 0, top = 1, bottom = 1 })
		if pin then
			F(c, pin, y, 2, 2, p("mug"))
			L(c, pin, y, 1, 1, lt(p("mug"), 0.5))
		end
	end
	note(6, 8, 7, 8, p("note_a"), 9)
	F(c, 7, 11, 5, 1, p("paper_ink"))
	F(c, 7, 13, 4, 1, p("paper_ink"))
	note(16, 7, 9, 6, p("note_b"), 20)
	F(c, 17, 10, 6, 1, p("paper_ink"))
	note(17, 16, 6, 5, p("paper"), 20)
	F(c, 18, 19, 4, 1, p("paper_ink"))
	I(c, 5, 23, 24, 1, alpha(INK, 0.3))
end)

O.tile("clock", { floors = O.ALL }, function(c, p, level)
	local rim = level >= 3 and p("gold") or p("metal")
	O.oval(c, 17, 16, 10, 10, alpha(INK, 0.22), "shadow")
	O.ball(c, 16, 14, 9, 9, rim)
	O.oval(c, 16, 14, 7, 7, dk(rim, 0.35))
	O.oval(c, 16, 15, 6, 6, p("clock_face"))
	O.oval(c, 16, 14, 6, 6, p("clock_face"))
	S(c, 12, 9, 8, 1, alpha(INK, 0.16))
	for _, t in ipairs({ { 15, 8, 2, 1 }, { 15, 19, 2, 1 }, { 10, 13, 1, 2 }, { 21, 13, 1, 2 } }) do
		I(c, t[1], t[2], t[3], t[4])
	end
	for _, q in ipairs({ { 12, 10 }, { 19, 10 }, { 12, 17 }, { 19, 17 } }) do F(c, q[1], q[2], 1, 1, p("paper_ink")) end
	I(c, 15, 9, 2, 6)
	I(c, 16, 13, 5, 2)
	F(c, 15, 13, 2, 2, p("tray_red"))
	L(c, 11, 7, 3, 1, alpha(A.color("pure_white"), 0.7))
	L(c, 9, 9, 1, 3, alpha(A.color("pure_white"), 0.5))
end)

-- the shut door of an unpaid office; the node stands on the bottom-left corner of the cell
O.tile("cabinet_door", { noorigin = true }, function(c)
	local wood = A.hex("#7a4a2c")
	O.block(c, 1, 1, 30, 30, A.hex("#4a2a1e"), { r = 1 })
	F(c, 3, 3, 26, 28, wood)
	L(c, 3, 3, 26, 1, lt(wood, 0.28))
	S(c, 3, 4, 1, 27, dk(wood, 0.3))
	S(c, 28, 4, 1, 27, dk(wood, 0.18))
	for _, panel in ipairs({ { 5, 5, 22, 9 }, { 5, 19, 22, 10 } }) do
		local x, y, w, h = panel[1], panel[2], panel[3], panel[4]
		O.inset(c, x, y, w, h, A.hex("#5c351f"))
		O.raised(c, x + 2, y + 2, w - 4, h - 4, A.hex("#6a3e25"))
		O.grain(c, x + 3, y + 3, w - 6, h - 6, A.hex("#6a3e25"), y, 3)
	end
	-- the padlock on its hasp
	local steel, brass = A.hex("#d8d8e0"), A.hex("#ffc93c")
	F(c, 3, 15, 26, 2, A.hex("#4c4c5c"))
	L(c, 3, 15, 26, 1, A.hex("#8b8b9c"))
	I(c, 3, 17, 26, 1)
	I(c, 11, 10, 10, 1)
	I(c, 11, 11, 1, 6)
	I(c, 20, 11, 1, 6)
	F(c, 12, 11, 8, 2, steel)
	F(c, 12, 13, 2, 3, steel)
	F(c, 18, 13, 2, 3, dk(steel, 0.25))
	L(c, 13, 11, 4, 1, A.color("pure_white"))
	I(c, 14, 13, 4, 2)
	O.block(c, 11, 16, 10, 7, brass, { r = 1 })
	I(c, 15, 18, 2, 3)
	F(c, 12, 17, 2, 1, lt(brass, 0.55))
	for _, q in ipairs({ { 5, 16 }, { 26, 16 } }) do F(c, q[1], q[2], 1, 1, steel) end
end)

A.done()
