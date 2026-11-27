-- The scenery of the evening street apart from the houses: sky, stars, two planes of the
-- far city, ground (pavements and road), lane dash, zebra, neon reflection, sign boards,
-- steam, the arrow over the hero, head and tail lights, the horn and the things passers-by
-- wear. Output: art_src/street/*.aseprite. All text on signs is printed by the game.
local S = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/street.lua")
local A = S.A
local hex, mix, light, dark = A.hex, A.mix, A.lighten, A.darken
local a, white, black = S.a, S.white, S.black
local INK = hex("#17121f")
local floor = math.floor

-- ------------------------------------------------------------------ sky

A.sprite("street/sky", { w = 320, h = 84 }, function(s)
	s:origin(0, 0)
	local c = s:canvas(1)
	local top, bottom = hex("#0a0422"), hex("#8a2470")
	for i = 0, 11 do
		local col = mix(top, bottom, i / 11)
		c:on("color"):rect(0, i * 7, 320, 7, col)
		if i > 0 then
			local before = mix(top, bottom, (i - 1) / 11)
			c:dither(0, i * 7, 320, 1, before, 0)
			for x = (i % 2) * 2 + 1, 319, 4 do c:px(x, i * 7 + 1, before) end
		end
	end
	-- long thin clouds lit from below by the city
	local function cloud(x, y, w, col)
		c:on("shade")
		c:hline(x + w // 5, y - 1, w // 2, a(col, 0.35))
		c:hline(x, y, w, a(col, 0.45))
		c:hline(x + w // 8, y + 1, w * 5 // 8, a(light(col, 0.18), 0.4))
		c:hline(x + w // 3, y + 2, w // 4, a(light(col, 0.3), 0.3))
		c:on("color")
	end
	cloud(8, 31, 64, hex("#5a2a78"))
	cloud(96, 19, 40, hex("#42206a"))
	cloud(150, 44, 84, hex("#8a3a80"))
	cloud(228, 30, 74, hex("#6a2c7a"))
	cloud(290, 50, 38, hex("#a04480"))
	cloud(36, 57, 56, hex("#a8487e"))
	-- the moon with its halo
	c:on("shade")
	c:disc(262, 22, 17, a(hex("#ffb4e0"), 0.07))
	c:disc(262, 22, 14, a(hex("#ffb4e6"), 0.17))
	c:disc(262, 22, 12, a(hex("#ffc8ec"), 0.3))
	c:disc(262, 22, 10, hex("#ffe6f4"))
	c:on("light")
	c:disc(260, 20, 6, a(hex("#fff6fc"), 0.65))
	c:disc(258, 19, 2, hex("#f0c8e4")):px(257, 18, hex("#d8a8d0")):px(258, 18, hex("#d8a8d0")):px(259, 21, hex("#fff6fc"))
	c:disc(266, 25, 2, hex("#f4cfe8")):px(265, 24, hex("#dcb0d4")):px(266, 24, hex("#dcb0d4"))
	c:disc(263, 16, 1, hex("#f2cce6")):px(267, 19, hex("#f0c8e4")):px(260, 28, hex("#f0c8e4")):px(261, 28, hex("#f0c8e4"))
	for _, p in ipairs({ { 270, 21 }, { 271, 23 }, { 269, 27 }, { 267, 29 }, { 264, 31 }, { 271, 19 }, { 268, 28 } }) do
		c:px(p[1], p[2], hex("#ecc2e2"))
	end
	-- a thin cloud crosses the moon
	c:on("light"):hline(244, 27, 30, a(hex("#6a2c7a"), 0.55)):hline(250, 28, 36, a(hex("#8a3a8a"), 0.4))
	c:on("color")
end)

-- three groups of stars: the game blinks each frame on its own
A.sprite("street/stars", { w = 320, h = 84, frames = 3 }, function(s)
	s:origin(0, 0)
	for frame = 1, 3 do
		local c = s:canvas(frame)
		c:on("light")
		for i = frame - 1, 44, 3 do
			local x, y = (i * 83) % 320, (i * 37) % 50
			if (x - 262) ^ 2 + (y - 22) ^ 2 > 330 then
				local tint = ({ "#ffffff", "#cfd8ff", "#ffe4f4" })[i % 3 + 1]
				c:px(x, y, hex(tint))
				if i % 11 == frame - 1 then
					for _, p in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
						c:px(x + p[1], y + p[2], a(hex(tint), 0.35))
					end
				end
			end
		end
		c:on("color")
	end
end)

-- ------------------------------------------------------------------ the far city

local STRIP = 432

local function skyline(name, layer, body, edge, lit, lit_alpha)
	A.sprite("street/" .. name, { w = STRIP, h = 84 }, function(s)
		s:origin(0, 0)
		local c = s:canvas(1)
		-- draws wrapping round the ends of the strip
		local function box(x, y, w, h, col)
			for dx = 0, w - 1 do
				local px = (x + dx) % STRIP
				c:on("color"):rect(px, y, 1, h, col)
			end
		end
		local function dot(x, y, col) c:px(x % STRIP, y, col) end
		for i = 0, 15 do
			local x = i * 27 + layer * 11
			local height = 22 + layer * 8 + ((i * (29 + layer * 11)) % 44)
			local w = ({ 22, 19, 24, 21, 23 })[(i + layer * 2) % 5 + 1]
			local top = 84 - height
			local kind = (i * 3 + layer) % 6
			box(x, top, w, height, body)
			box(x, top, 1, height, edge)
			box(x, top, w, 1, edge)
			if kind == 0 then            -- setbacks and a spire
				box(x + 4, top - 4, w - 8, 4, body)
				box(x + 4, top - 4, w - 8, 1, edge)
				box(x + w // 2, top - 12, 1, 8, body)
				dot(x + w // 2, top - 13, a(hex("#ff5a7a"), 0.9))
			elseif kind == 1 then        -- a water tank
				box(x + 5, top - 7, 9, 5, body)
				box(x + 7, top - 8, 5, 1, edge)
				box(x + 6, top - 2, 1, 2, body)
				box(x + 12, top - 2, 1, 2, body)
			elseif kind == 2 then        -- a slanted roof
				for k = 0, 4 do box(x + k * 2, top - k - 1, w - k * 4, 1, body) end
				box(x + w // 2, top - 8, 1, 3, edge)
			elseif kind == 3 then        -- aerials
				box(x + 10, top - 5, 1, 5, body)
				box(x + 8, top - 4, 5, 1, body)
				box(x + w - 5, top - 3, 1, 3, body)
			elseif kind == 4 then        -- a stepped crown
				box(x + 2, top - 2, w - 4, 2, body)
				box(x + 6, top - 5, w - 12, 3, body)
				box(x + 6, top - 5, w - 12, 1, edge)
				box(x + w // 2 - 1, top - 6, 2, 1, edge)
			else                          -- a plain block with a hut on the roof
				box(x + w - 10, top - 3, 7, 3, body)
				box(x + w - 10, top - 3, 7, 1, edge)
			end
			-- windows: columns of small panes, a few of them lit
			local style = (i + layer) % 3
			local cool = (i * 5 + layer) % 7 == 0
			for row = 0, (height - 8) // 6 do
				for col = 0, 2 do
					local wx, wy = x + 4 + col * 6, top + 4 + row * 6
					local luck = S.hash(i * 7 + col, row * 3 + layer * 31, 12)
					local on = luck < 3
					local shine = cool and hex("#8ad8ff") or lit
					if wy < 81 then
						if style == 2 then
							if on then dot(wx, wy, a(shine, lit_alpha)) dot(wx + 1, wy, a(shine, lit_alpha)) dot(wx + 2, wy, a(shine, lit_alpha * 0.7)) end
						else
							local color = on and a(shine, lit_alpha) or (luck < 7 and a(edge, 0.55) or nil)
							if color then
								for yy = 0, 2 do dot(wx, wy + yy, color) dot(wx + 1, wy + yy, color) end
								if on then dot(wx + 1, wy + 2, a(shine, lit_alpha * 0.6)) end
							end
						end
					end
				end
			end
		end
	end)
end

skyline("skyline_far", 0, hex("#3a1660"), hex("#4e2278"), hex("#ffb454"), 0.45)
skyline("skyline_near", 1, hex("#1e0c40"), hex("#331858"), hex("#ffb454"), 0.7)

-- ------------------------------------------------------------------ ground

-- 320x100, from the line of the facades down: far pavement (rows 0..27), road (28..71),
-- near pavement (72..99). The two frames alternate along the street.
A.sprite("street/ground", { w = 320, h = 100, frames = 2 }, function(s)
	s:origin(0, 0)
	for frame = 1, 2 do
		local c = s:canvas(frame)
		local pave, seam = hex("#57477a"), hex("#3f335c")
		local shine = hex("#71609a")
		local function speckle(y0, y1, base, count, seed)
			for i = 0, count - 1 do
				local x, y = S.hash(i, seed, 320), y0 + S.hash(seed, i, y1 - y0)
				c:px(x, y, i % 3 == 0 and light(base, 0.09) or dark(base, 0.12))
			end
		end
		-- the far pavement: three courses of slabs
		c:on("color"):rect(0, 0, 320, 28, pave)
		for course = 0, 2 do
			local y0 = ({ 0, 9, 19 })[course + 1]
			local y1 = ({ 8, 18, 26 })[course + 1]
			local shift = course == 1 and 10 or 0
			for x = shift - 20, 319, 20 do
				local luck = S.hash(x + frame * 7, course, 10)
				local tone = luck == 0 and light(pave, 0.05) or luck == 1 and dark(pave, 0.07)
					or luck == 2 and mix(pave, hex("#6a3a70"), 0.18) or pave
				for py = y0, y1 - 1 do
					for px = math.max(0, x + 1), math.min(319, x + 19) do c:px(px, py, tone) end
				end
				for px = math.max(0, x + 1), math.min(319, x + 19) do c:px(px, y0, light(tone, 0.1)) end
				if x >= 0 then
					c:vline(x, y0, y1 - y0, seam)
					if x + 1 < 320 then c:vline(x + 1, y0 + 1, y1 - y0 - 1, light(tone, 0.07)) end
				end
			end
		end
		for _, row in ipairs({ 8, 18 }) do c:hline(0, row, 320, seam) end
		speckle(2, 26, pave, 260, 11 * frame)
		for i = 0, 15 do
			if (i * 7 + (frame - 1) * 3) % 5 == 0 then c:hline(i * 20 + 4, 22, 9, shine):hline(i * 20 + 7, 23, 4, light(pave, 0.12)) end
		end
		local function crack(x, y, n)
			for i = 0, n do c:px(x + i, y + (S.hash(x, i, 3) - 1) + i // 3, dark(pave, 0.32)) end
		end
		crack(46 + frame * 31, 11, 8)
		crack(214 - frame * 23, 20, 5)
		-- gum, a leaflet, a bottle cap
		for _, p in ipairs({ { 71, 15 }, { 190, 7 }, { 258, 24 }, { 133, 22 } }) do
			c:px((p[1] + frame * 53) % 318, p[2], hex("#2c2244")):px((p[1] + frame * 53) % 318 + 1, p[2], hex("#3a2e56"))
		end
		local lx = frame == 1 and 156 or 92
		c:poly({ lx, 13, lx + 5, 12, lx + 6, 15, lx + 1, 16 }, hex("#b8accc")):line(lx + 1, 14, lx + 4, 13, hex("#6a5a86"))
		if frame == 2 then       -- an iron grate by the wall
			c:rect(236, 3, 12, 4, hex("#1c142e")):hline(236, 2, 12, shine)
			for x = 238, 246, 2 do c:vline(x, 3, 4, hex("#4a3c66")) end
		end
		-- the shadow of the facades
		c:rect(0, 0, 320, 2, hex("#2c2046"))
		c:on("shade"):hline(0, 2, 320, black(0.24)):dither(0, 3, 320, 2, black(0.14), 0):on("color")
		-- the far kerb
		c:hline(0, 25, 320, light(pave, 0.12)):hline(0, 26, 320, hex("#a08cc8")):hline(0, 27, 320, hex("#8270a8"))
		for x = 13, 319, 24 do c:vline(x, 25, 3, hex("#4c3e6c")):px(x + 1, 26, hex("#c0b0e0")) end

		-- the roadway
		local road = hex("#1d1832")
		c:rect(0, 28, 320, 44, road)
		for _, y in ipairs({ 43, 62 }) do
			c:rect(0, y, 320, 4, hex("#1a152e"))
			c:dither(0, y - 1, 320, 1, hex("#1a152e"), 0)
			c:dither(0, y + 4, 320, 1, hex("#1a152e"), 1)
		end
		for i = 0, 700 do
			local x, y = S.hash(i, 5 * frame, 320), 31 + S.hash(3 * frame, i, 40)
			c:px(x, y, i % 4 == 0 and hex("#2a2444") or i % 4 == 1 and hex("#252040") or hex("#161127"))
		end
		c:rect(0, 28, 320, 2, hex("#0e0b1c"))
		c:hline(0, 30, 320, hex("#151027"))
		-- wet patches that mirror the neon
		local function wet(x, y, w, col)
			c:on("shade")
			c:hline(x + 3, y - 1, w - 8, a(col, 0.1))
			c:hline(x, y, w, a(col, 0.17))
			c:hline(x + 5, y + 1, w - 7, a(col, 0.12))
			c:on("light"):hline(x + w // 3, y, w // 5, a(light(col, 0.4), 0.22)):on("color")
		end
		wet(frame == 1 and 22 or 148, 39, 34, hex("#ff3ea5"))
		wet(frame == 1 and 190 or 44, 59, 42, hex("#33e1ff"))
		wet(frame == 1 and 108 or 262, 68, 26, hex("#b56bff"))
		-- a manhole, a patch of newer asphalt, a gutter drain
		local mx = frame == 1 and 140 or 232
		c:ellipse(mx, 42, 9, 3, hex("#0e0a1c")):ellipse(mx, 42, 7, 2, hex("#2c2546"))
		c:hline(mx - 5, 41, 11, hex("#423a62")):hline(mx - 4, 43, 9, hex("#181328"))
		for x = mx - 4, mx + 4, 3 do c:px(x, 42, hex("#181328")) end
		if frame == 2 then
			c:poly({ 66, 54, 104, 54, 108, 63, 62, 63 }, hex("#171229")):hline(66, 54, 38, hex("#2a2444"))
		end
		local gx = frame == 1 and 262 or 60
		c:rect(gx, 28, 14, 3, hex("#07050f"))
		for x = gx + 1, gx + 12, 3 do c:vline(x, 28, 3, hex("#38305a")) end

		-- the near pavement and its neon-lit kerb
		local near = hex("#493c68")
		c:rect(0, 72, 320, 28, near)
		for i = 0, 15 do
			local x = i * 20 + 5
			local luck = S.hash(i, frame * 13, 8)
			if luck < 2 then
				c:rect(x + 1, 75, 19, 11, luck == 0 and light(near, 0.05) or dark(near, 0.06))
			elseif luck == 2 then
				c:rect(x + 1, 87, 19, 13, dark(near, 0.07))
			end
		end
		speckle(75, 100, near, 240, 29 * frame)
		c:hline(0, 86, 320, seam):hline(0, 87, 320, light(near, 0.08))
		for i = 0, 15 do
			c:vline(i * 20 + 5, 74, 26, seam)
			c:vline(i * 20 + 6, 75, 11, light(near, 0.07))
		end
		c:hline(0, 72, 320, hex("#ff3ea5")):hline(0, 73, 320, hex("#c83488"))
		for x = 9, 319, 26 do c:px(x, 72, hex("#ffb0dc")):px(x + 1, 72, hex("#ffb0dc")):vline(x + 12, 72, 2, hex("#8a2468")) end
		c:on("light"):hline(0, 74, 320, a(hex("#ff3ea5"), 0.28)):on("color")
		c:dither(0, 71, 320, 1, hex("#3a1c40"), 0, true)
		crack(118 + frame * 47, 90, 6)
	end
end)

A.sprite("street/lane_dash", { w = 16, h = 1 }, function(s)
	s:origin(0, 0)
	local c = s:canvas(1)
	c:on("color"):hline(0, 0, 16, a(hex("#e8d060"), 0.8))
	c:px(0, 0, a(hex("#e8d060"), 0.45)):px(15, 0, a(hex("#e8d060"), 0.45))
	c:px(5, 0, a(hex("#c8ac48"), 0.65)):px(11, 0, a(hex("#fff0a0"), 0.85))
end)

-- a zebra with its two stop lines; the origin is the middle of its far kerb
A.sprite("street/crosswalk", { w = 48, h = 44 }, function(s)
	s:origin(24, 0)
	local c = s:canvas(1)
	local paint = hex("#d8d4ee")
	for k = 0, 6 do
		local y = 3 + k * 6
		c:on("color"):rect(7, y, 34, 3, a(paint, 0.85))
		c:hline(7, y, 34, a(light(paint, 0.35), 0.9))
		c:hline(7, y + 2, 34, a(dark(paint, 0.16), 0.82))
		-- worn by the wheels
		for i = 0, 11 do
			c:px(8 + S.hash(k, i, 32), y + S.hash(i, k, 3), a(dark(paint, 0.32), 0.7))
		end
		c:px(7, y, a(paint, 0.35)):px(40, y + 2, a(paint, 0.35))
	end
	for _, line in ipairs({ { 45, 2 }, { 1, 24 } }) do
		c:rect(line[1], line[2], 2, 19, a(paint, 0.7))
		c:vline(line[1], line[2], 19, a(light(paint, 0.3), 0.75))
		for i = 0, 4 do c:px(line[1] + i % 2, line[2] + 2 + S.hash(line[1], i, 15), a(dark(paint, 0.35), 0.6)) end
	end
end)

-- white, tinted with the neon of the place; the origin is the middle of the top row
A.sprite("street/reflection", { w = 56, h = 28 }, function(s)
	s:origin(28, 0)
	s:tint()
	local c = s:canvas(1)
	c:on("color")
	for i = 0, 6 do
		local w = 52 - i * 5 + (i % 3) * 6
		local al = 0.32 - i * 0.035
		local x, y = 28 - w // 2, i * 4
		c:hline(x + 2, y, w - 4, white(al))
		c:hline(x, y, 2, white(al * 0.45)):hline(x + w - 2, y, 2, white(al * 0.45))
		-- breaks in the water and a fainter echo below
		local gap = x + 6 + (i * 17) % (w - 14)
		c:hline(gap, y, 3, white(al * 0.25))
		c:hline(x + w // 4 + i, y + 1, w // 3, white(al * 0.35))
		c:hline(28 - 4 + i % 3, y, 8, white(math.min(1, al * 1.35)))
	end
end)

-- ------------------------------------------------------------------ sign boards

-- white tube and dark glass, tinted with the colour of the neon
A.sprite("street/neon_box", { w = 16, h = 14 }, function(s)
	s:tint()
	s:patch(5, 5, 5, 5)
	local c = s:canvas(1)
	local back = A.rgb(14, 10, 30, 235)
	c:on("color"):rect(0, 0, 16, 14, back)
	c:hline(2, 0, 12, white(1)):hline(2, 13, 12, white(1))
	c:vline(0, 2, 10, white(1)):vline(15, 2, 10, white(1))
	c:px(1, 1, white(1)):px(14, 1, white(1)):px(1, 12, white(1)):px(14, 12, white(1))
	c:px(0, 0, A.clear)
	for _, p in ipairs({ { 0, 0 }, { 15, 0 }, { 0, 13 }, { 15, 13 } }) do c:image("color"):drawPixel(p[1], p[2], A.clear) end
	-- the glow inside the tube
	c:on("light")
	c:hline(2, 1, 12, white(0.26)):hline(2, 12, 12, white(0.26))
	c:vline(1, 2, 10, white(0.26)):vline(14, 2, 10, white(0.26))
	c:hline(3, 2, 10, white(0.09)):hline(3, 11, 10, white(0.09))
	c:vline(2, 3, 8, white(0.09)):vline(13, 3, 8, white(0.09))
	-- the clamps that hold the tube
	c:px(3, 3, white(0.45)):px(12, 3, white(0.45)):px(3, 10, white(0.45)):px(12, 10, white(0.45))
end)

-- frame 1: the plate of a note on a door; frame 2: the old enamel plate of the alley
A.sprite("street/sign_plate", { w = 16, h = 13, frames = 2 }, function(s)
	s:patch(4, 3, 4, 3)
	local note = s:canvas(1)
	note:on("color"):rect(0, 0, 16, 13, A.rgb(10, 7, 22, 230))
	note:hline(1, 0, 14, A.rgb(120, 108, 168, 235)):hline(1, 12, 14, A.rgb(58, 48, 92, 235))
	note:vline(0, 1, 11, A.rgb(92, 82, 134, 235)):vline(15, 1, 11, A.rgb(74, 64, 112, 235))
	note:px(2, 2, A.rgb(200, 190, 240, 235)):px(13, 2, A.rgb(200, 190, 240, 235))
	for _, p in ipairs({ { 0, 0 }, { 15, 0 }, { 0, 12 }, { 15, 12 } }) do note:image("color"):drawPixel(p[1], p[2], A.clear) end
	local old = s:canvas(2)
	old:on("color"):rect(0, 0, 16, 13, A.rgb(28, 16, 24, 232))
	old:hline(0, 0, 16, A.rgb(96, 68, 62, 235)):hline(0, 12, 16, A.rgb(52, 34, 38, 235))
	old:vline(0, 1, 11, A.rgb(78, 54, 54, 235)):vline(15, 1, 11, A.rgb(62, 42, 44, 235))
	old:px(2, 2, hex("#a88a6a")):px(13, 2, hex("#a88a6a")):px(2, 10, hex("#6a4a3a")):px(13, 10, hex("#6a4a3a"))
	-- rust in the corners
	for _, p in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 3, 1 }, { 15, 12 }, { 14, 12 }, { 15, 11 }, { 12, 11 }, { 14, 1 } }) do
		old:px(p[1], p[2], hex("#8a4a28"))
	end
end)

-- ------------------------------------------------------------------ small pieces

-- five puffs, from the smallest at the grating to the widest and thinnest
A.sprite("street/steam", { w = 16, h = 16, frames = 5 }, function(s)
	s:origin(8, 8)
	local blobs = {
		{ { 0, 0, 2 } },
		{ { -1, 0, 2 }, { 2, -1, 2 } },
		{ { -2, 1, 3 }, { 2, -1, 3 } },
		{ { -2, 1, 3 }, { 2, -2, 3 }, { 1, 2, 3 } },
		{ { -3, 0, 4 }, { 3, -2, 3 }, { 1, 3, 3 } },
	}
	for frame = 1, 5 do
		local c = s:canvas(frame)
		local body = A.rgb(191, 184, 217, 36)
		c:on("color")
		for _, b in ipairs(blobs[frame]) do c:disc(8 + b[1], 8 + b[2], b[3], body) end
		c:on("light")
		for _, b in ipairs(blobs[frame]) do
			c:disc(8 + b[1] - 1, 8 + b[2] - 1, math.max(1, b[3] - 2), A.rgb(235, 230, 255, 18))
		end
		c:on("color")
	end
end)

A.sprite("street/hero_marker", { w = 10, h = 6 }, function(s)
	s:origin(5, 4)
	local c = s:canvas(1)
	c:on("color"):map(0, 0, {
		"oooooooooo",
		"o++++++++o",
		".o######o.",
		"..o####o..",
		"...o##o...",
		"....oo....",
	}, { o = INK, ["#"] = hex("#ffd23f"), ["+"] = hex("#fff4b0") })
	c:on("shade"):px(7, 2, hex("#d89a20")):px(6, 3, hex("#d89a20")):px(5, 4, hex("#d89a20")):on("color")
end)

-- a soft wedge of light to the right, in steps of brightness with dithered borders
local function cone(name, width, height, r, g, b)
	A.sprite("street/" .. name, { w = width, h = height }, function(s)
		s:origin(0, height // 2)
		local c = s:canvas(1)
		c:on("light")
		for x = 0, width - 1 do
			local far = x / width
			local spread = 2 + (height / 2 - 2) * far
			for y = 0, height - 1 do
				local off = math.abs(y + 0.5 - height / 2 - far * 3) / spread
				if off < 1 then
					local al = 0.55 * (1 - far) * (1 - off * off)
					local steps = al / 0.55 * 6
					local level = floor(steps + (((x + y) % 2 == 0) and 0.75 or 0.25))
					if level > 0 then c:px(x, y, A.rgb(r, g, b, floor(math.min(6, level) / 6 * 140 + 0.5))) end
				end
			end
		end
	end)
end

cone("headlight", 52, 22, 255, 237, 166)
cone("taillight", 12, 10, 255, 38, 26)

-- the sound of a horn on both sides of its word: frame 1 left of it, frame 2 right
A.sprite("street/horn", { w = 12, h = 12, frames = 2 }, function(s)
	s:origin(6, 6)
	local rows = {
		"............",
		"..##........",
		"...##.......",
		"....##......",
		"............",
		".#####......",
		".#####......",
		"............",
		"....##......",
		"...##.......",
		"..##........",
		"............",
	}
	for frame = 1, 2 do
		local c = s:canvas(frame)
		local legend = { ["#"] = hex("#ffe36e") }
		local drawn = {}
		for i, row in ipairs(rows) do drawn[i] = frame == 1 and row or row:reverse() end
		c:on("color"):map(0, 0, drawn, legend)
		c:outline(hex("#0d0814"))
	end
end)

-- what passers-by wear: 16x10, placed by the game on the head, the hand or the back
local function extra(name, rows, legend)
	A.sprite("street/extra_" .. name, { w = 16, h = 10 }, function(s)
		local c = s:canvas(1)
		legend.o = INK
		c:on("color"):map(0, 0, rows, legend)
	end)
end

extra("hat", {
	"................",
	"....oooooooo....",
	"....o+####=o....",
	"....o+###==o....",
	"....oyyyyyyo....",
	".oooo######oooo.",
	".o++++######==o.",
	".oooooooooooooo.",
	"................",
	"................",
}, { ["#"] = hex("#6a5040"), ["+"] = hex("#94745a"), ["="] = hex("#483428"), y = hex("#e0b040") })

extra("cap", {
	"................",
	"................",
	"................",
	".....oooooo.....",
	"...oo++w###oo...",
	"...o++###===o...",
	"ooooooooo===o...",
	"o----=ooooooo...",
	"................",
	"................",
}, { ["#"] = hex("#e8455a"), ["+"] = hex("#ff7a8a"), ["="] = hex("#b02c40"), ["-"] = hex("#a82a3c"), w = hex("#fff0d0") })

extra("bag", {
	"......oooo......",
	".....o....o.....",
	"....oooooooo....",
	"....o++####o....",
	"....o+####=o....",
	"....o#pppp#o....",
	"....o#qqqq=o....",
	"....o####==o....",
	"....o###===o....",
	"....oooooooo....",
}, { ["#"] = hex("#e8d8b0"), ["+"] = hex("#fff4d4"), ["="] = hex("#b8a47c"), p = hex("#e0407a"), q = hex("#a82c5a") })

extra("backpack", {
	".....ooooo......",
	"....o+++##o.....",
	"....o+###=o.....",
	"....o####=o.....",
	"....oyoooyo.....",
	"....o-----o.....",
	"....o#+++=o.....",
	"....o#+##=o.....",
	"....o==##=o.....",
	"....ooooooo.....",
}, { ["#"] = hex("#2f9e8a"), ["+"] = hex("#52c4ac"), ["="] = hex("#1f7266"), ["-"] = hex("#17504a"), y = hex("#ffd23f") })

A.done()
