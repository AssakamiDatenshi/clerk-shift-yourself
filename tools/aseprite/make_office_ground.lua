-- Floor coverings, carpet borders and thresholds of the office (art_src/tiles).
-- Every frame is one random look of a 32x32 cell; the patterns run on from cell to cell.
local O = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/office.lua")
local A, F, S, L = O.A, O.F, O.S, O.L
local lt, dk, mix, alpha, hash = O.lt, O.dk, O.mix, O.alpha, O.hash

local function ground(name, o, draw)
	if o.floors == nil then o.floors = O.ALL end
	O.tile(name, o, draw)
end

-- scattered single pixels (and short dashes) inside the cell
local function specks(c, seed, n, color, len, margin)
	margin = margin or 1
	for i = 1, n do
		local x = margin + hash(31 - 2 * margin, seed, i, 11)
		local y = margin + hash(31 - 2 * margin, seed, i, 12)
		F(c, x, y, len and (1 + hash(len, seed, i, 13)) or 1, 1, color)
	end
end

-- ------------------------------------------------------------------ the usual floor

-- basement: worn linoleum squares
local function lino_squares(c, p, look)
	local a, b = p("floor"), p("floor_alt")
	for i = 0, 3 do
		local x, y = (i % 2) * 16, (i // 2) * 16
		local col = (i % 2 + i // 2) % 2 == 0 and a or b
		F(c, x, y, 16, 16, col)
		-- bevel of each square
		F(c, x, y, 15, 1, lt(col, 0.1))
		F(c, x, y + 1, 1, 14, lt(col, 0.05))
		F(c, x + 15, y, 1, 16, dk(col, 0.13))
		F(c, x, y + 15, 15, 1, dk(col, 0.13))
		-- mottling of the old surface
		for k = 1, 3 do
			local mx = x + 2 + hash(10, look, i, k)
			local my = y + 2 + hash(11, look, i, k + 20)
			F(c, mx, my, 2, 1, dk(col, 0.045))
			F(c, mx + 1, my + 1, 2, 1, dk(col, 0.045))
			F(c, x + 2 + hash(12, look, i, k + 40), y + 2 + hash(12, look, i, k + 60), 1, 1, lt(col, 0.09))
		end
	end
	-- scuffs and grit
	for i = 0, 3 do
		local x = 2 + (look * 13 + i * 9) % 26
		local y = 2 + (look * 7 + i * 17) % 27
		F(c, x, y, 1 + i % 3, 1, dk(a, 0.2))
		F(c, x, y + 1, 1 + i % 3, 1, lt(a, 0.06))
	end
	if look == 3 then -- a chipped corner
		F(c, 13, 14, 2, 1, dk(a, 0.3))
		F(c, 14, 13, 1, 1, dk(a, 0.3))
		F(c, 14, 14, 1, 1, dk(a, 0.42))
	elseif look == 6 then -- a long scratch
		for k = 0, 6 do F(c, 19 + k, 24 - k // 2, 1, 1, dk(b, 0.16)) end
	end
end

-- clerks: carpet tiles, the weave turned in every other cell
local function carpet_tiles(c, p, look)
	local base = look % 2 == 0 and p("floor") or p("floor_alt")
	F(c, 0, 0, 32, 32, base)
	for y = 0, 7 do
		for x = 0, 7 do
			local px, py = x * 4, y * 4
			local turned = look % 2 == 0
			if (x + y + look) % 2 == 0 then
				F(c, px + 1, py + 1, turned and 2 or 1, turned and 1 or 2, dk(base, 0.055))
			else
				F(c, px + 2, py + 2, 1, 1, lt(base, 0.06))
			end
			if (x + y + look) % 3 == 0 then F(c, px + 1 + y % 2, py + 3, 1, 1, dk(base, 0.12))
			elseif (x * 3 + y) % 5 == 0 then F(c, px + 3, py + 2, 1, 1, lt(base, 0.15)) end
		end
	end
	F(c, 0, 0, 32, 1, lt(base, 0.08))
	F(c, 0, 0, 1, 32, lt(base, 0.05))
	F(c, 0, 31, 32, 1, dk(base, 0.12))
	F(c, 31, 0, 1, 32, dk(base, 0.12))
end

-- managers: laminate planks
local function planks(c, p, look)
	local a, b = p("floor"), p("floor_alt")
	for row = 0, 3 do
		local col = (row + look) % 3 ~= 0 and a or b
		local y = row * 8
		F(c, 0, y, 32, 8, col)
		F(c, 0, y, 32, 1, lt(col, 0.13))
		F(c, 0, y + 7, 32, 1, dk(col, 0.22))
		-- grain: long soft streaks
		local g = (row * 7 + look * 11) % 22 + 3
		F(c, g, y + 3, 7, 1, dk(col, 0.09))
		F(c, g + 4, y + 4, 5, 1, dk(col, 0.05))
		F(c, (g + 14) % 24 + 2, y + 5, 5, 1, lt(col, 0.07))
		F(c, (g + 9) % 26 + 1, y + 2, 4, 1, lt(col, 0.05))
		-- the end of a plank
		local e = (row * 13 + look * 5) % 28 + 2
		F(c, e, y + 1, 1, 6, dk(col, 0.22))
		F(c, e + 1, y + 1, 1, 6, lt(col, 0.1))
		F(c, e - 2, y + 2, 1, 1, dk(col, 0.28))
		if (row * 3 + look) % 7 == 2 then -- a knot
			local k = (g + 17) % 24 + 3
			F(c, k, y + 3, 3, 2, dk(col, 0.18))
			F(c, k + 1, y + 3, 1, 1, dk(col, 0.3))
		end
	end
end

-- directors and the boss: large polished stones
local function stones(c, p, look, level)
	local base = look % 2 == 0 and p("floor") or p("floor_alt")
	F(c, 0, 0, 32, 32, dk(base, 0.22))
	F(c, 1, 1, 30, 30, base)
	F(c, 1, 1, 29, 1, lt(base, 0.18))
	F(c, 1, 2, 29, 1, lt(base, 0.08))
	F(c, 1, 3, 1, 27, lt(base, 0.14))
	F(c, 2, 3, 1, 26, lt(base, 0.05))
	F(c, 2, 30, 29, 1, dk(base, 0.1))
	F(c, 30, 2, 1, 28, dk(base, 0.07))
	-- flecks of the stone
	for i = 0, 5 do
		local x = (look * 9 + i * 11) % 24 + 4
		local y = (look * 5 + i * 7) % 24 + 4
		F(c, x, y, 2, 1, dk(base, 0.12))
		F(c, x + 1, y + 1, 1, 1, dk(base, 0.07))
		F(c, (x * 3 + 5) % 25 + 3, (y * 5 + 3) % 25 + 3, 1, 1, lt(base, 0.12))
	end
	-- a soft reflection running across
	local at = 8 + (look * 7) % 14
	for k = 0, 6 do
		F(c, at + k, 12 - k, 2, 1, lt(base, 0.07))
	end
	if level == 4 then
		for k = 0, 3 do F(c, at - 4 + k, 24 - k, 1, 1, lt(base, 0.1)) end
		if look % 4 == 1 then F(c, 24, 9, 1, 1, lt(base, 0.35)) end
	end
end

ground("floor", { frames = 8 }, function(c, p, level, look)
	if level == 0 then lino_squares(c, p, look)
	elseif level == 1 then carpet_tiles(c, p, look)
	elseif level == 2 then planks(c, p, look)
	else stones(c, p, look, level) end
end)

-- ------------------------------------------------------------------ other coverings

ground("carpet", { frames = 8 }, function(c, p, level, look)
	local base, spot = p("carpet"), p("carpet_spot")
	F(c, 0, 0, 32, 32, base)
	-- the pile
	for y = 0, 31 do
		for x = (y % 4 < 2) and 0 or 2, 31, 4 do
			if y % 2 == 0 then F(c, x, y, 1, 1, dk(base, 0.05)) end
		end
	end
	if level == 2 then -- a quiet grid for the meeting rooms
		for i = 0, 3 do
			F(c, i * 8 + 3, 0, 1, 32, mix(spot, base, 0.5))
			F(c, 0, i * 8 + 3, 32, 1, mix(spot, base, 0.5))
			F(c, i * 8 + 4, 0, 1, 32, dk(base, 0.07))
			F(c, 0, i * 8 + 4, 32, 1, dk(base, 0.07))
		end
		for i = 0, 3 do
			for j = 0, 3 do
				F(c, i * 8 + 3, j * 8 + 3, 1, 1, lt(spot, (i + j) % 2 == 0 and 0.28 or 0.1))
				if (i + j) % 2 == 1 then F(c, i * 8 + 7, j * 8 + 7, 1, 1, mix(spot, base, 0.35)) end
			end
		end
	else -- a diamond woven into the middle
		for i = 0, 3 do
			for _, q in ipairs({ { 15 - i * 2, 8 + i * 2 }, { 15 + i * 2, 8 + i * 2 },
				{ 15 - i * 2, 22 - i * 2 }, { 15 + i * 2, 22 - i * 2 } }) do
				F(c, q[1], q[2], 2, 2, spot)
				F(c, q[1], q[2], 2, 1, lt(spot, 0.1))
				F(c, q[1], q[2] + 2, 2, 1, dk(base, 0.14))
			end
		end
		F(c, 15, 15, 2, 2, spot)
		for _, q in ipairs({ { 0, 0 }, { 31, 0 }, { 0, 31 }, { 31, 31 } }) do F(c, q[1], q[2], 1, 1, spot) end
		if level >= 3 then -- gold dots in the weave of the executive floors
			local gold = mix(spot, p("gold"), 0.45)
			for _, q in ipairs({ { 0, 0 }, { 16, 16 } }) do
				F(c, q[1], q[2], 2, 2, gold)
				F(c, q[1], q[2], 1, 1, lt(gold, 0.35))
			end
			F(c, 15, 15, 2, 2, gold)
			F(c, 15, 15, 1, 1, lt(gold, 0.35))
		end
	end
	for i = 0, 5 do
		F(c, (look * 7 + i * 11) % 31, (look * 5 + i * 13) % 31, 1, 1, dk(base, 0.18))
		F(c, (look * 3 + i * 17 + 5) % 31, (look * 11 + i * 7 + 9) % 31, 1, 1, lt(base, 0.08))
	end
end)

ground("parquet", { frames = 3 }, function(c, p, level, look)
	local a, b = p("parquet"), p("parquet_alt")
	local joint = dk(b, 0.24)
	for block = 0, 3 do
		local ox, oy = (block % 2) * 16, (block // 2) * 16
		local upright = ((block % 2) ~ (block // 2)) == 1
		for strip = 0, 3 do
			local col = (strip + look + block) % 3 ~= 0 and a or b
			local g = 2 + hash(8, look, block, strip)
			if upright then
				local x = ox + strip * 4
				F(c, x, oy, 3, 16, col)
				F(c, x, oy, 1, 15, lt(col, 0.13))
				F(c, x + 1, oy + g, 1, 5, dk(col, 0.09))
				F(c, x + 2, oy + (g + 7) % 12, 1, 3, dk(col, 0.06))
				F(c, x + 3, oy, 1, 16, joint)
				F(c, x, oy + 15, 3, 1, dk(col, 0.2))
			else
				local y = oy + strip * 4
				F(c, ox, y, 16, 3, col)
				F(c, ox, y, 15, 1, lt(col, 0.13))
				F(c, ox + g, y + 1, 5, 1, dk(col, 0.09))
				F(c, ox + (g + 7) % 12, y + 2, 3, 1, dk(col, 0.06))
				F(c, ox, y + 3, 16, 1, joint)
				F(c, ox + 15, y, 1, 3, dk(col, 0.2))
			end
		end
	end
	if level >= 3 then
		for _, q in ipairs({ { 3, 12 }, { 22, 5 }, { 25, 26 } }) do F(c, q[1] + look, q[2], 2, 1, lt(a, 0.28)) end
	end
end)

ground("marble", { frames = 8 }, function(c, p, level, look)
	local stone, vein = p("marble"), p("marble_vein")
	F(c, 0, 0, 32, 32, stone)
	-- soft clouds in the stone
	for i = 1, 5 do
		local x, y = hash(22, look, i, 1) + 3, hash(24, look, i, 2) + 3
		local w = 4 + hash(5, look, i, 3)
		F(c, x, y, w, 1, mix(stone, vein, 0.22))
		F(c, x + 1, y + 1, w - 1, 1, mix(stone, vein, 0.14))
	end
	-- the main vein with its soft side
	local x = (look * 9) % 20
	for step = 0, 9 do
		local vx = math.floor((x + step * 2 + step % 3) % 30)
		F(c, vx, step * 3 + 1, 2, 1, vein)
		F(c, vx + 1, step * 3 + 2, 2, 1, vein)
		F(c, vx + 2, step * 3 + 3, 1, 1, mix(vein, stone, 0.4))
		F(c, vx - 1, step * 3 + 1, 1, 1, mix(vein, stone, 0.55))
		if step % 4 == 2 then F(c, vx + 3, step * 3 + 2, 3, 1, mix(vein, stone, 0.5)) end
	end
	for step = 0, 3 do
		F(c, (look * 5 + 17 + step) % 29, 20 + step * 2, 2, 1, mix(vein, stone, 0.4))
		F(c, (look * 5 + 18 + step) % 29, 21 + step * 2, 1, 1, mix(vein, stone, 0.6))
	end
	-- polish and joints
	F(c, 0, 0, 31, 1, lt(stone, 0.22))
	F(c, 0, 1, 1, 30, lt(stone, 0.14))
	F(c, 1, 1, 10, 1, lt(stone, 0.35))
	F(c, 1, 2, 4, 1, lt(stone, 0.2))
	F(c, 0, 31, 32, 1, dk(vein, 0.1))
	F(c, 31, 0, 1, 32, dk(vein, 0.1))
	if level >= 3 then -- inlaid diamonds where four slabs meet
		local gold = dk(p("gold"), 0.08)
		F(c, 30, 29, 2, 3, gold)
		F(c, 28, 31, 4, 1, gold)
		F(c, 29, 30, 3, 1, gold)
		F(c, 0, 0, 2, 2, gold)
		F(c, 2, 0, 1, 1, gold)
		F(c, 0, 2, 1, 1, gold)
		F(c, 31, 0, 1, 2, gold)
		F(c, 30, 0, 1, 1, gold)
		F(c, 0, 30, 1, 2, gold)
		F(c, 1, 31, 1, 1, gold)
		F(c, 30, 30, 1, 1, lt(gold, 0.5))
		F(c, 0, 0, 1, 1, lt(gold, 0.5))
	end
end)

ground("kitchen", { frames = 1 }, function(c, p, level)
	for y = 0, 3 do
		for x = 0, 3 do
			local col = p((x + y) % 2 == 0 and "kitchen" or "kitchen_alt")
			local px, py = x * 8, y * 8
			F(c, px, py, 8, 8, col)
			F(c, px, py, 7, 1, lt(col, 0.22))
			F(c, px, py + 1, 1, 6, lt(col, 0.12))
			F(c, px + 7, py, 1, 8, dk(col, 0.12))
			F(c, px, py + 7, 7, 1, dk(col, 0.12))
			F(c, px + 2, py + 2, 2, 1, lt(col, 0.3))
		end
	end
	local base = p("kitchen_alt")
	F(c, 11, 20, 2, 1, dk(base, 0.18))
	F(c, 26, 5, 1, 1, dk(base, 0.18))
end)

ground("concrete", { floors = false, lv = 1, frames = 8 }, function(c, p, level, look)
	local base, line = p("concrete"), p("concrete_line")
	F(c, 0, 0, 32, 32, base)
	-- blotches of the poured slab
	for i = 1, 6 do
		local x, y = 2 + hash(23, look, i, 4), 2 + hash(26, look, i, 5)
		local col = i % 3 == 0 and lt(base, 0.05) or dk(base, 0.045)
		F(c, x + 1, y, 3 + hash(3, look, i, 6), 1, col)
		F(c, x, y + 1, 5 + hash(3, look, i, 7), 2, col)
		F(c, x + 2, y + 3, 3, 1, col)
	end
	for i = 0, 13 do
		F(c, (look * 11 + i * 13) % 31, (look * 7 + i * 19) % 31, 1 + i % 2, 1,
			i % 3 ~= 0 and dk(base, 0.14) or lt(base, 0.14))
	end
	if look % 4 == 0 then
		F(c, 0, 0, 32, 1, line)
		F(c, 0, 1, 32, 1, lt(base, 0.1))
	end
	if look % 3 == 0 then
		F(c, 0, 0, 1, 32, line)
		F(c, 1, 1, 1, 31, lt(base, 0.07))
	end
	if look % 7 == 3 then -- a crack
		for step = 0, 8 do
			local x, y = 6 + step * 2, 9 + step + step % 3
			F(c, x, y, 2, 1, line)
			F(c, x, y + 1, 1, 1, lt(base, 0.14))
		end
		F(c, 12, 15, 1, 3, line)
		F(c, 11, 18, 1, 2, line)
	end
end)

ground("tiles", { frames = 7 }, function(c, p, level, look)
	local tone, grout = p("tiles"), p("tiles_grout")
	F(c, 0, 0, 32, 32, grout)
	for y = 0, 3 do
		for x = 0, 3 do
			local col = (x * 5 + y * 3 + look) % 7 == 0 and dk(tone, 0.06) or tone
			local px, py = x * 8, y * 8
			F(c, px, py, 7, 7, col)
			F(c, px, py, 6, 1, lt(col, 0.13))
			F(c, px, py + 1, 1, 5, lt(col, 0.07))
			F(c, px + 1, py + 1, 2, 1, lt(col, 0.3))
			F(c, px + 1, py + 6, 6, 1, dk(col, 0.09))
			F(c, px + 6, py + 1, 1, 5, dk(col, 0.07))
			if (x * 3 + y * 7 + look * 2) % 17 == 1 then -- a cracked tile
				F(c, px + 4, py + 2, 1, 2, grout)
				F(c, px + 3, py + 4, 1, 2, grout)
			end
		end
	end
end)

ground("meeting_carpet", { frames = 8 }, function(c, p, level, look)
	local base, spot = p("meeting_carpet"), p("meeting_carpet_spot")
	F(c, 0, 0, 32, 32, base)
	for y = 0, 31, 2 do
		for x = (y % 4 == 0) and 1 or 3, 31, 4 do F(c, x, y, 1, 1, dk(base, 0.06)) end
	end
	if level <= 1 then -- woven squares
		for y = 0, 3 do
			for x = 0, 3 do
				local px, py = x * 8, y * 8
				if (x + y) % 2 == 0 then
					F(c, px + 1, py + 3, 6, 2, spot)
					F(c, px + 1, py + 3, 6, 1, lt(spot, 0.1))
					F(c, px + 1, py + 5, 6, 1, dk(base, 0.12))
				else
					F(c, px + 3, py + 1, 2, 6, spot)
					F(c, px + 3, py + 1, 1, 6, lt(spot, 0.1))
					F(c, px + 5, py + 1, 1, 6, dk(base, 0.12))
				end
			end
		end
	elseif level == 2 then -- diagonal stripes
		for i = 0, 31 do
			F(c, i, 31 - i, 1, 1, spot)
			F(c, (i + 1) % 32, 31 - i, 1, 1, dk(base, 0.12))
			F(c, (i + 16) % 32, 31 - i, 2, 1, mix(spot, base, 0.4))
			F(c, (i + 8) % 32, 31 - i, 1, 1, mix(spot, base, 0.7))
			F(c, (i + 24) % 32, 31 - i, 1, 1, mix(spot, base, 0.7))
		end
	else -- diamonds with gold hearts
		for _, q in ipairs({ { 8, 8 }, { 24, 24 } }) do
			for row = -7, 7 do
				local half = 7 - math.abs(row)
				F(c, q[1] - half, q[2] + row, 1, 1, spot)
				F(c, q[1] + half, q[2] + row, 1, 1, spot)
				if half >= 4 then
					F(c, q[1] - half + 3, q[2] + row, 1, 1, mix(spot, base, 0.5))
					F(c, q[1] + half - 3, q[2] + row, 1, 1, mix(spot, base, 0.5))
				end
			end
			F(c, q[1] - 1, q[2] - 1, 2, 2, p("gold"))
			F(c, q[1] - 1, q[2] - 1, 1, 1, lt(p("gold"), 0.4))
		end
		for _, q in ipairs({ { 24, 8 }, { 8, 24 } }) do
			F(c, q[1] - 1, q[2], 3, 1, mix(spot, base, 0.35))
			F(c, q[1], q[2] - 1, 1, 3, mix(spot, base, 0.35))
		end
	end
	for i = 0, 4 do
		F(c, (look * 7 + i * 11) % 31, (look * 5 + i * 13) % 31, 1, 1, dk(base, 0.2))
	end
end)

ground("deck", { floors = false, lv = 5, frames = 8 }, function(c, p, level, look)
	local wood, line = p("deck"), p("deck_line")
	F(c, 0, 0, 32, 32, dk(line, 0.2))
	for row = 0, 4 do
		local col = (row + look) % 3 ~= 0 and wood or dk(wood, 0.08)
		local y = row * 7 - 1
		F(c, 0, y, 32, 6, col)
		F(c, 0, y, 32, 1, lt(col, 0.14))
		F(c, 0, y + 4, 32, 1, dk(col, 0.07))
		F(c, 0, y + 5, 32, 1, dk(col, 0.14))
		local g = (row * 5 + look * 9) % 20 + 4
		F(c, g, y + 2, 7, 1, dk(col, 0.1))
		F(c, (g + 11) % 24 + 2, y + 3, 5, 1, lt(col, 0.07))
		local e = (row * 11 + look * 7) % 27 + 1
		F(c, e, y, 1, 6, line)
		F(c, e + 1, y, 1, 5, lt(col, 0.1))
		F(c, e + 3, y + 2, 1, 1, O.INK)
		F(c, e + 3, y + 3, 1, 1, lt(col, 0.18))
		F(c, (e + 29) % 32, y + 2, 1, 1, dk(col, 0.4))
	end
end)

ground("lino", { frames = 8 }, function(c, p, level, look)
	local a, b = p("lino"), p("lino_alt")
	F(c, 0, 0, 32, 32, a)
	for i = 1, 10 do
		F(c, hash(31, look, i, 8), hash(31, look, i, 9), 2, 1, i % 2 == 0 and lt(a, 0.06) or dk(a, 0.05))
	end
	for _, q in ipairs({ { 8, 8 }, { 24, 8 }, { 8, 24 }, { 24, 24 } }) do
		local size = ((q[1] + q[2]) % 32 == 16) and 7 or 3
		for row = -size, size do
			local half = size - math.abs(row)
			F(c, q[1] - half, q[2] + row, half * 2 + 1, 1, b)
			F(c, q[1] - half, q[2] + row, 1, 1, row < 0 and lt(a, 0.12) or dk(b, 0.12))
			F(c, q[1] + half, q[2] + row, 1, 1, row < 0 and mix(a, b, 0.5) or dk(b, 0.12))
		end
		F(c, q[1], q[2], 1, 1, mix(b, a, 0.5))
		if size == 7 then
			for row = -2, 2 do
				local half = 2 - math.abs(row)
				F(c, q[1] - half, q[2] + row, half * 2 + 1, 1, mix(b, a, 0.45))
			end
			F(c, q[1], q[2], 1, 1, b)
		end
	end
	if look % 5 == 2 then -- a scuff
		F(c, 9, 14, 9, 1, dk(b, 0.2))
		F(c, 12, 15, 5, 1, dk(b, 0.1))
	end
end)

ground("herringbone", { frames = 6 }, function(c, p, level, look)
	local a, b = p("herring"), p("herring_alt")
	F(c, 0, 0, 32, 32, a)
	for column = 0, 3 do
		local rising = column % 2 == 0
		for i = -2, 7 do
			local y = i * 6 + (look % 2) * 3
			local col = (i + column + look) % 3 == 0 and b or a
			for step = 0, 7 do
				local at = y + (rising and (7 - step) or step)
				if at >= 0 and at < 30 then
					local x = column * 8 + step
					F(c, x, at, 1, 3, col)
					F(c, x, at, 1, 1, lt(col, step % 7 == 0 and 0.04 or 0.13))
					if step >= 2 and step <= 5 and (i + column) % 2 == 0 then F(c, x, at + 1, 1, 1, dk(col, 0.08)) end
					F(c, x, at + 2, 1, 1, dk(b, 0.25))
				end
			end
		end
		F(c, column * 8, 0, 1, 32, dk(b, 0.24))
		L(c, column * 8 + 1, 0, 1, 32, alpha(lt(a, 0.5), 0.18))
	end
end)

ground("roof_floor", { floors = false, lv = 5, frames = 8 }, function(c, p, level, look)
	local roof, line = p("roof_floor"), p("roof_line")
	F(c, 0, 0, 32, 32, roof)
	-- tar and gravel
	for i = 1, 26 do
		local x, y = 2 + hash(26, look, i, 21), 3 + hash(25, look, i, 22)
		F(c, x, y, 1, 1, i % 3 == 0 and lt(roof, 0.12) or dk(roof, 0.13))
	end
	for i = 0, 4 do
		local x, y = (look * 11 + i * 7) % 26 + 2, (look * 3 + i * 9) % 25 + 3
		F(c, x, y, 2, 1, dk(roof, 0.17))
		F(c, x, y - 1, 1, 1, lt(roof, 0.12))
	end
	for i = 0, 2 do
		F(c, (look * 5 + i * 13 + 3) % 27 + 2, (look * 13 + i * 5 + 2) % 26 + 2, 1, 1, lt(roof, 0.24))
	end
	-- the seams of the slabs
	F(c, 1, 1, 29, 1, lt(roof, 0.13))
	F(c, 1, 2, 1, 27, lt(roof, 0.07))
	F(c, 0, 30, 32, 2, line)
	F(c, 30, 0, 2, 32, line)
	F(c, 0, 30, 30, 1, dk(line, 0.15))
	F(c, 30, 0, 1, 30, dk(line, 0.15))
end)

-- ------------------------------------------------------------------ borders and thresholds

local function rug(name, draw)
	ground(name, {}, function(c, p)
		local gold = p("gold")
		draw(c, gold, dk(gold, 0.25), dk(gold, 0.48), lt(gold, 0.45))
	end)
end

rug("rug_top", function(c, gold, deep, dark, shine)
	F(c, 0, 0, 32, 2, gold)
	F(c, 0, 2, 32, 1, alpha(dark, 0.55))
	F(c, 0, 3, 32, 1, deep)
	for x = 0, 31, 4 do
		F(c, x, 0, 1, 1, shine)
		F(c, x + 2, 1, 1, 1, deep)
	end
end)
rug("rug_bottom", function(c, gold, deep, dark, shine)
	F(c, 0, 30, 32, 2, gold)
	F(c, 0, 29, 32, 1, alpha(dark, 0.55))
	F(c, 0, 28, 32, 1, deep)
	for x = 0, 31, 4 do
		F(c, x, 30, 1, 1, shine)
		F(c, x + 2, 31, 1, 1, deep)
	end
end)
rug("rug_left", function(c, gold, deep, dark, shine)
	F(c, 0, 0, 2, 32, gold)
	F(c, 2, 0, 1, 32, alpha(dark, 0.55))
	F(c, 3, 0, 1, 32, deep)
	for y = 0, 31, 4 do
		F(c, 0, y, 1, 1, shine)
		F(c, 1, y + 2, 1, 1, deep)
	end
end)
rug("rug_right", function(c, gold, deep, dark, shine)
	F(c, 30, 0, 2, 32, gold)
	F(c, 29, 0, 1, 32, alpha(dark, 0.55))
	F(c, 28, 0, 1, 32, deep)
	for y = 0, 31, 4 do
		F(c, 30, y, 1, 1, shine)
		F(c, 31, y + 2, 1, 1, deep)
	end
end)

-- thresholds: a metal or wooden strip over the seam, with screws
ground("trim_top", { w = 32, h = 33, oy = 1 }, function(c, p)
	local t = p("trim")
	F(c, 0, -1, 32, 1, lt(t, 0.28))
	F(c, 0, 0, 32, 1, t)
	F(c, 0, 1, 32, 1, alpha(O.INK, 0.2))
	for _, x in ipairs({ 5, 26 }) do
		F(c, x, 0, 1, 1, dk(t, 0.35))
		F(c, x + 1, -1, 1, 1, lt(t, 0.55))
	end
	F(c, 15, 0, 2, 1, dk(t, 0.1))
end)
ground("trim_left", { w = 33, h = 32, ox = 1 }, function(c, p)
	local t = p("trim")
	F(c, -1, 0, 1, 32, lt(t, 0.28))
	F(c, 0, 0, 1, 32, t)
	F(c, 1, 0, 1, 32, alpha(O.INK, 0.2))
	for _, y in ipairs({ 5, 26 }) do
		F(c, 0, y, 1, 1, dk(t, 0.35))
		F(c, -1, y + 1, 1, 1, lt(t, 0.55))
	end
	F(c, 0, 15, 1, 2, dk(t, 0.1))
end)

A.done()
