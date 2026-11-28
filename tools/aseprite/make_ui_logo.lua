-- The title lettering of both languages (scripts/logo.gd): chrome letters of the eighties,
-- a sunset cut by slits in their lower half, a deep shadow and a lean. 356x94.
-- logo_<language>_glint is the white mask of the faces for the running glint, and
-- logo_<language>_glow the neon halo behind the letters, added to the picture and flickering.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local H = A.hex
local WHITE = A.color("pure_white")
local SIZE = 1.4                          -- the glyphs below are drawn this much larger
local W, HIGH = 356, 94
local LETTER, STEP, TALL = 56, 67, 79
local EDGE, DEPTH, LEAN = 3, 8, 0.22
local HALO = 9                            -- how far the glow reaches

-- the letters in a box of 40x56: an outline and, for some, a hole
local GLYPHS = {
	K = { { 0,0, 11,0, 11,21, 26,0, 40,0, 21,27, 40,56, 27,56, 11,34, 11,56, 0,56 } },
	["Л"] = { { 9,0, 40,0, 40,56, 29,56, 29,11, 20,11, 19,32, 17,45, 13,53, 6,56, 0,56, 0,45, 5,44, 8,37, 9,26 } },
	E = { { 0,0, 40,0, 40,11, 11,11, 11,22, 33,22, 33,33, 11,33, 11,45, 40,45, 40,56, 0,56 } },
	P = { { 0,0, 31,0, 37,3, 40,9, 40,26, 37,32, 31,35, 11,35, 11,56, 0,56 },
		{ 11,11, 27,11, 29,13, 29,22, 27,24, 11,24 } },
	C = { { 10,0, 31,0, 40,9, 40,18, 29,18, 29,14, 26,11, 14,11, 11,14, 11,42, 14,45, 26,45, 29,42, 29,38,
		40,38, 40,47, 31,56, 10,56, 0,46, 0,10 } },
	L = { { 0,0, 11,0, 11,45, 40,45, 40,56, 0,56 } },
	R = { { 0,0, 31,0, 37,3, 40,9, 40,24, 36,30, 31,33, 40,56, 28,56, 20,35, 11,35, 11,56, 0,56 },
		{ 11,11, 27,11, 29,13, 29,22, 27,24, 11,24 } },
}

local WORDS = { ru = { "K", "Л", "E", "P", "K" }, en = { "C", "L", "E", "R", "K" } }

local CHROME = { H("#eafcff"), H("#bdf2ff"), H("#7fdcff"), H("#3aa8f0"), H("#24408f"), H("#ffe3f1"),
	H("#ffb4d8"), H("#ff8fc2"), H("#ff3e9a"), H("#b3157e") }
-- where each colour of the chrome starts, from the top of a letter
local STARTS = { 0, 10, 18, 27, 34, 41, 46, 52, 62, 72 }
local MIDDLE = 41                         -- the bright horizon across the chrome

local function face_of(word)
	local face = {}
	for index, name in ipairs(word) do
		local glyph = GLYPHS[name]
		local x0 = EDGE + (index - 1) * STEP
		for y = 0, TALL - 1 do
			local shift = math.floor((TALL - y) * LEAN)
			for x = 0, LETTER - 1 do
				local gx, gy = (x + 0.5) / SIZE, (y + 0.5) / SIZE
				local _, inside = U.poly_distance(glyph[1], gx, gy)
				if inside and glyph[2] then
					local _, hole = U.poly_distance(glyph[2], gx, gy)
					inside = not hole
				end
				if inside then face[(EDGE + y) * W + x0 + x + shift] = true end
			end
		end
	end
	return face
end

local function has(face, x, y) return x >= 0 and x < W and y >= 0 and y < HIGH and face[y * W + x] == true end

local function stamp(c, face, dx, dy, grow, color)
	for y = 0, HIGH - 1 do
		for x = 0, W - 1 do
			if has(face, x, y) then c:rect(x + dx - grow, y + dy - grow, grow * 2 + 1, grow * 2 + 1, color) end
		end
	end
end

local function slit(inside) -- the slits of a setting sun
	return inside > TALL * 0.62 and (inside % 6) < 1 + math.floor((inside - TALL * 0.62) / 11)
end

for language, word in pairs(WORDS) do
	local face = face_of(word)

	A.sprite("ui/logo_" .. language, { w = W, h = HIGH }, function(s)
		local c = s:canvas(1)
		c:on("shadow")
		for step = DEPTH, 1, -1 do
			local color = step == DEPTH and H("#14041f") or step > 3 and H("#4a0f57") or H("#6d1878")
			stamp(c, face, step, step, EDGE, color)
		end
		c:on("outline")
		stamp(c, face, 0, 0, EDGE, H("#12031f"))
		c:on("color")
		for y = 0, HIGH - 1 do
			local inside = y - EDGE
			for x = 0, W - 1 do
				if has(face, x, y) then
					local band = 1
					for i = 1, #STARTS do
						if inside >= STARTS[i] then band = i end
					end
					local color = CHROME[band]
					-- two dithered rows soften each step, except across the horizon
					local next_band = band + 1
					if next_band <= #CHROME and next_band ~= 6 and STARTS[next_band] - inside <= 3
						and U.threshold(x, y) < (STARTS[next_band] - inside == 1 and 0.55 or 0.25) then
						color = CHROME[next_band]
					end
					if slit(inside) then
						color = H("#3a0a4a")
					else
						-- the bevel: lit from the upper left
						if not has(face, x, y - 1) then color = WHITE
						elseif not has(face, x - 1, y) then color = A.lighten(color, 0.5)
						elseif not has(face, x, y + 1) then color = A.darken(color, 0.35)
						elseif not has(face, x + 1, y) then color = A.darken(color, 0.28)
						elseif not has(face, x - 1, y - 1) then color = A.lighten(color, 0.3)
						elseif not has(face, x - 2, y) then color = A.lighten(color, 0.18)
						end
					end
					c:px(x, y, color)
				end
			end
		end
		-- a bright horizon across the middle of the chrome and a few stars
		for x = 0, W - 1 do
			if has(face, x, EDGE + MIDDLE) and has(face, x - 1, EDGE + MIDDLE) and has(face, x + 1, EDGE + MIDDLE) then
				c:px(x, EDGE + MIDDLE, H("#fff6fb"))
			end
		end
		c:on("light")
		for _, star in ipairs({ { 21, 4, 4 }, { 213, 6, 3 }, { 342, 4, 4 }, { 140, 34, 3 } }) do
			local x, y, r = table.unpack(star)
			for i = 1, r do
				local fade = A.rgb(255, 255, 255, math.floor(255 * (1 - (i - 1) / r)))
				for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
					c:px(x + d[1] * i, y + d[2] * i, fade)
				end
			end
			c:px(x, y, WHITE)
		end
	end)

	A.sprite("ui/logo_" .. language .. "_glow", { w = W + HALO * 2, h = HIGH + HALO * 2 }, function(s)
		s:origin(HALO, HALO)
		local c = s:canvas(1)
		-- the distance of every pixel to the letters, ring by ring
		for y = 0, HIGH + HALO * 2 - 1 do
			for x = 0, W + HALO * 2 - 1 do
				local near = HALO + 1
				for dy = -HALO, HALO do
					for dx = -HALO, HALO do
						local d = math.sqrt(dx * dx + dy * dy)
						if d < near and has(face, x - HALO + dx, y - HALO + dy) then near = d end
					end
				end
				if near <= HALO then
					local level = math.floor((1 - near / (HALO + 1)) * 5 + U.threshold(x, y) * 0.8)
					if level > 0 then c:px(x, y, A.alpha(H("#ff3ea5"), math.min(200, level * 34))) end
				end
			end
		end
	end)

	A.sprite("ui/logo_" .. language .. "_glint", { w = W, h = HIGH }, function(s)
		local c = s:canvas(1)
		for y = 0, HIGH - 1 do
			for x = 0, W - 1 do
				if has(face, x, y) and not slit(y - EDGE) then c:px(x, y, WHITE) end
			end
		end
	end)
end

A.done()
