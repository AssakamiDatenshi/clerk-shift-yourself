-- The start of a new run (scripts/hired.gd): the hero's resume drops onto the boss's desk and a
-- big rubber stamp hits it with "HIRED". The name and the photo of the hero are put onto the
-- sheet by the game (slices "photo", "name", "stamp" of the resume).
-- Output: art_src/screens/hired_resume, hired_stamp, hired_print.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")

local H = A.hex
local INK = H("120c1a")
local PAPER = H("efe8cf")
local floor = math.floor

local function hash(x, y) return ((x * 73856093) ~ (y * 19349663)) % 997 end

-- 5x7 capitals, one string per row
local LETTERS = {
	H = { "#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
	I = { "#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####" },
	R = { "####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#" },
	E = { "#####", "#....", "#....", "####.", "#....", "#....", "#####" },
	D = { "####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####." },
	S = { ".####", "#....", "#....", ".###.", "....#", "....#", "####." },
	U = { "#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###." },
	M = { "#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#" },
}

--- A word in the capitals above, each pixel "by" wide; returns its width.
local function word(c, text, x, y, by, color, gap)
	for i = 1, #text do
		local rows = LETTERS[text:sub(i, i)]
		for row = 1, 7 do
			for col = 1, 5 do
				if rows[row]:sub(col, col) == "#" then c:rect(x + (col - 1) * by, y + (row - 1) * by, by, by, color) end
			end
		end
		x = x + 5 * by + gap
	end
	return x
end

-- ------------------------------------------------------------------ the resume

A.sprite("screens/hired_resume", { w = 160, h = 208 }, function(s)
	local c = s:canvas(1)
	c:on("color"):rect(0, 0, 160, 208, PAPER)
	for y = 0, 207 do   -- the grain of the paper
		for x = 0, 159 do
			local v = hash(x, y)
			if v < 16 then c:px(x, y, A.darken(PAPER, 0.05)) elseif v > 989 then c:px(x, y, A.lighten(PAPER, 0.3)) end
		end
	end
	-- the letterhead with its word
	local head = H("2b3a6a")
	c:rect(0, 0, 160, 22, head):hline(0, 22, 160, H("1a2448"))
	word(c, "RESUME", 10, 5, 2, H("f4f0e0"), 3)
	c:rect(112, 8, 38, 2, H("8fa4d8")):rect(122, 13, 28, 2, H("6a80b8"))
	-- the photo frame (the game puts the hero into slice "photo")
	c:rect(9, 30, 46, 54, H("b8b2a0")):rect(10, 31, 44, 52, H("bcd8e8"))
	c:rect(10, 70, 44, 13, H("a6c4d6"))
	-- the name line (slice "name") and three lines of details
	c:hline(62, 44, 88, H("8a8270"))
	for i, w in ipairs({ 70, 58, 76 }) do
		c:rect(62, 52 + i * 8, 20, 2, H("6a6458")):rect(86, 52 + i * 8, w - 24, 2, H("b8b0a0"))
	end
	-- two sections of experience, written small
	for _, top in ipairs({ 94, 136 }) do
		c:rect(10, top, 46, 3, head)
		for i = 0, 3 do
			local w = 120 - (hash(i, top) % 40)
			c:rect(10, top + 9 + i * 7, w, 2, H("b8b0a0"))
		end
	end
	-- the line to sign on
	c:hline(92, 192, 56, H("6a6458"))
	c:line(96, 189, 104, 186, H("2b3a8a")):line(104, 186, 110, 190, H("2b3a8a")):line(110, 190, 120, 185, H("2b3a8a"))
	-- edges: lit top, darker lower right, a dog-eared corner
	c:on("light"):hline(0, 23, 160, H("fffaf0")):vline(0, 23, 185, H("fffaf0"))
	c:on("shade"):vline(159, 0, 208, A.darken(PAPER, 0.18)):hline(0, 207, 160, A.darken(PAPER, 0.2))
	c:on("color"):poly({ 146, 207, 159, 194, 159, 207 }, A.darken(PAPER, 0.16))
	c:line(146, 207, 159, 194, A.darken(PAPER, 0.3))
	c:erase(159, 207, 1, 1):erase(158, 207, 1, 1):erase(159, 206, 1, 1)
	-- a paper clip over the photo
	local clip = H("8d86ab")
	c:on("light"):frame(14, 24, 7, 18, clip):vline(17, 27, 13, clip):px(14, 41, PAPER)
	s:slice("photo", 10, 31, 44, 52)
	s:slice("name", 62, 33, 88, 10)
	s:slice("stamp", 34, 112, 92, 40)
end)

-- ------------------------------------------------------------------ the stamp

-- A heavy office stamp seen from the side: a round wooden knob, the neck, the block and the red
-- rubber; origin is the middle of the rubber.
A.sprite("screens/hired_stamp", { w = 60, h = 80 }, function(s)
	s:origin(30, 79)
	local c = s:canvas(1)
	local wood, dark, light = H("8a5a34"), H("5c3a20"), H("c08850")
	c:on("color"):ellipse(30, 12, 13, 11, wood)
	c:rect(23, 20, 14, 20, wood)
	c:poly({ 6, 40, 54, 40, 56, 66, 4, 66 }, wood)
	c:rect(4, 66, 52, 6, H("2c2834")):rect(3, 72, 54, 7, H("c8102e"))
	-- shading: light from the upper left, the right side in shadow
	c:on("shade"):ellipse(35, 15, 7, 7, dark):rect(31, 20, 6, 20, dark):poly({ 38, 40, 54, 40, 56, 66, 40, 66 }, dark)
	c:hline(4, 71, 52, H("16121e")):hline(3, 78, 54, H("8a0a1e"))
	c:on("light"):ellipse(25, 8, 4, 3, light):vline(24, 21, 18, light):line(7, 42, 6, 64, light)
	c:hline(8, 41, 28, light):hline(4, 72, 50, H("ff5a6a")):px(26, 6, H("ffe0b0"))
	-- the brass ring between neck and block
	c:on("color"):rect(20, 36, 20, 4, H("c9a25a")):hline(20, 36, 20, H("f0d490")):hline(20, 39, 20, H("8c6a30"))
	-- the grain of the wood
	for i = 0, 5 do c:on("shade"):line(10 + i * 6, 45, 12 + i * 6, 63, A.alpha(dark, 0.55)) end
	c:outline(INK)
end)

-- ------------------------------------------------------------------ the print

-- "HIRED" in red ink with a double frame; frame 1 the wet print, frame 2 when it has soaked in.
A.sprite("screens/hired_print", { w = 128, h = 48, frames = 2 }, function(s)
	s:origin(64, 24)
	for frame = 1, 2 do
		local c = s:canvas(frame)
		local ink = frame == 1 and H("e0143a") or H("b80f2e")
		c:on("color")
		c:frame(2, 2, 124, 44, ink):frame(3, 3, 122, 42, ink):frame(4, 4, 120, 40, ink)
		c:frame(8, 8, 112, 32, ink)
		word(c, "HIRED", 17, 14, 3, ink, 5)
		-- the rubber does not take the ink evenly: gaps, more of them at the edges
		for y = 0, 47 do
			for x = 0, 127 do
				local edge = math.min(x, 127 - x, y, 47 - y)
				local v = hash(x + 7, y * 3 + 1)
				if c:get(x, y, "color") and (v < 70 or edge < 5 and v < 190) then c:erase(x, y, 1, 1) end
			end
		end
		-- splashes round it
		for i = 0, 13 do
			local x, y = hash(i, 3) % 128, hash(5, i) % 48
			if math.min(x, 127 - x, y, 47 - y) < 3 then c:px(x, y, ink) end
		end
		if frame == 1 then   -- the shine of wet ink
			for i = 0, 22 do
				local x, y = 17 + hash(i, 11) % 92, 14 + hash(13, i) % 20
				if c:get(x, y, "color") then c:on("light"):px(x, y, H("ff7a8c")):on("color") end
			end
		end
	end
end)

A.done()
