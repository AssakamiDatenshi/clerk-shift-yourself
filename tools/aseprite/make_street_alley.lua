-- The dark passage between two houses: a back wall far away, side walls running to it, one
-- weak lamp over a back door, pipes, a ladder, washing, a dumpster, boxes, a puddle and the
-- grating the steam comes from. Output: art_src/street/alley.aseprite, 60x114, the bottom
-- on the ground line. The hero steps in as far as 20 rows above the ground.
local S = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/street.lua")
local A = S.A
local hex, mix, light, dark = A.hex, A.mix, A.lighten, A.darken
local a = S.a
local floor = math.floor

local W, H = 60, 114
local TOP = -30                -- first row, counted from the roof line of the street plan

A.sprite("street/alley", { w = W, h = H }, function(s)
	s:origin(30, H)
	local canvas = s:canvas(1)
	-- world coordinates of the street: x 0..59, y from -30 to 83 (the ground line is 84)
	canvas:shift(0, -TOP, function(c)
		local night = hex("#06040c")
		c:on("color"):rect(0, TOP, W, H, night)
		-- a strip of sky between the roofs, with two stars and a far lit window
		S.bands(c, 14, TOP, 32, 34, hex("#0a0620"), hex("#1c0e34"), 4)
		c:px(22, -22, hex("#b8b0e0")):px(37, -14, hex("#7a70a8")):px(31, -4, hex("#585088"))
		c:rect(36, 2, 10, 14, hex("#0c0816")):rect(39, 6, 3, 4, hex("#8a6a38")):vline(40, 6, 4, hex("#3c2c20"))

		-- the back wall, bricks small with distance
		local wall = hex("#241630")
		c:rect(14, 16, 32, 41, dark(wall, 0.35))
		local row = 0
		for y = 16, 54, 4 do
			for x = 14 - (row % 2) * 4, 45, 8 do
				local luck = S.hash(x, y, 9)
				local col = luck == 0 and light(wall, 0.08) or luck < 3 and dark(wall, 0.16) or wall
				local l, r = math.max(14, x), math.min(46, x + 7)
				if r > l then c:rect(l, y, r - l, 3, col) end
			end
			row = row + 1
		end
		c:hline(14, 15, 32, hex("#392446")):hline(14, 16, 32, hex("#110a1a"))

		-- the side walls running away: courses of brick converge on the back wall
		for side = 0, 1 do
			local near = side == 0 and 0 or 59
			local far = side == 0 and 13 or 46
			local base = side == 0 and hex("#170e22") or hex("#110a1a")
			for i = 0, 13 do
				local x = near + (side == 0 and i or -i)
				local t = (i + 0.5) / 14
				local y0 = floor(TOP + (16 - TOP) * t)
				local y1 = floor(84 + (56 - 84) * t + 0.5)
				c:vline(x, y0, y1 - y0, dark(base, t * 0.25))
				for k = 1, 11 do
					local y = floor(y0 + (y1 - y0) * k / 12)
					c:px(x, y, dark(base, 0.45))
					if (i + k * 3) % 5 == 0 then c:vline(x, y + 1, floor((y1 - y0) / 12), dark(base, 0.4)) end
					if (i * 7 + k * 5) % 23 == 0 then c:px(x, y + 2, light(base, 0.12)) end
				end
			end
		end
		-- two blind windows on the side walls
		c:poly({ 2, 4, 9, 10, 9, 24, 2, 20 }, hex("#05030a"))
		c:line(2, 4, 8, 9, hex("#342444")):line(2, 20, 8, 23, hex("#40304e")):line(5, 7, 5, 21, hex("#231733"))
		c:poly({ 58, 30, 50, 33, 50, 46, 58, 46 }, hex("#05030a"))
		c:line(50, 46, 58, 46, hex("#382848")):line(54, 32, 54, 45, hex("#1d1229"))

		-- the ground running towards the back wall
		c:poly({ 14, 56, 46, 56, 60, 84, 0, 84 }, hex("#181224"))
		c:poly({ 17, 56, 43, 56, 50, 70, 10, 70 }, hex("#1c1428"))
		for _, y in ipairs({ 59, 63, 69, 77 }) do
			local half = 16 + (y - 56) // 2
			for x = 30 - half, 29 + half do
				if (x + y * 3) % 11 ~= 0 then c:px(x, y, hex("#0f0a19")) end
			end
		end
		c:line(22, 57, 14, 83, hex("#0f0a19")):line(38, 57, 46, 83, hex("#0f0a19"))
		for i = 0, 45 do
			local y = 57 + S.hash(i, 3, 27)
			c:px(4 + S.hash(i, 9, 52), y, S.hash(i, 1, 3) == 0 and hex("#33263e") or hex("#0b0713"))
		end
		c:hline(14, 56, 32, hex("#080510"))

		-- the lamp over the back door and its weak cone
		c:on("outline"):rect(23, 32, 14, 25, hex("#08050e"))
		c:on("color"):rect(24, 33, 12, 24, hex("#1a1020")):rect(25, 35, 10, 22, hex("#241628"))
		c:frame(26, 37, 8, 7, hex("#150c18")):frame(26, 46, 8, 9, hex("#150c18"))
		c:px(33, 45, hex("#a8924a")):px(33, 46, hex("#6a5830"))
		c:hline(24, 56, 12, hex("#4a3850")):hline(22, 57, 16, hex("#2a1e34"))
		c:rect(26, 23, 8, 3, hex("#332c3c")):hline(27, 22, 6, hex("#564c64")):vline(30, 19, 3, hex("#332c3c"))
		c:rect(28, 26, 4, 2, hex("#ffe6a4")):hline(29, 28, 2, hex("#c89a50"))
		c:on("light")
		for y = 28, 63 do
			local half = 2 + (y - 28) * 14 // 36
			local al = 0.16 - (y - 28) * 0.0034
			c:hline(30 - half, y, half * 2, a(hex("#ffc878"), al))
			if y % 2 == 0 then c:hline(30 - half // 2, y, half // 2 * 2, a(hex("#ffd890"), al * 0.45)) end
		end
		c:hline(24, 24, 12, a(hex("#ffd890"), 0.18)):hline(25, 26, 3, a(hex("#ffe6a4"), 0.6)):hline(32, 26, 3, a(hex("#ffe6a4"), 0.6))
		c:on("color")

		-- washing on a wire
		c:line(2, 4, 24, 9, hex("#32283c")):line(24, 9, 57, 12, hex("#32283c"))
		c:poly({ 19, 9, 26, 10, 26, 18, 24, 16, 22, 18, 19, 17 }, hex("#40344e"))
		c:hline(20, 9, 5, hex("#6a5878")):vline(23, 11, 5, hex("#2c2238"))
		c:rect(29, 10, 5, 7, hex("#48283c")):vline(31, 13, 4, hex("#180c18")):hline(29, 10, 5, hex("#744058"))
		c:rect(37, 11, 3, 4, hex("#2c4048")):px(39, 15, hex("#2c4048"))

		-- pipes on the left wall
		for _, x in ipairs({ 4, 8 }) do
			c:vline(x, TOP, 106 - x, hex("#40364a")):vline(x + 1, TOP, 106 - x, hex("#221a2c"))
			c:rect(x - 1, 30 + x, 4, 2, hex("#5c5068")):hline(x - 1, 32 + x, 4, hex("#0e0814"))
			c:rect(x - 1, -8 + x, 4, 1, hex("#5c5068"))
			c:on("light"):vline(x, -14, 20, S.white(0.08)):on("color")
		end
		c:px(5, 74, hex("#2a4a50")):px(5, 76, hex("#2a4a50")):px(9, 71, hex("#2a4a50"))

		-- the fire ladder on the right wall
		c:rect(47, 24, 11, 2, hex("#362c44")):hline(47, 23, 11, hex("#52465f"))
		c:vline(49, TOP + 4, 50, hex("#2e243a")):vline(56, TOP + 4, 50, hex("#241c30"))
		for y = -24, 22, 6 do c:hline(50, y, 6, hex("#40344e")) end
		c:line(47, 26, 52, 31, hex("#241c30"))

		-- scrawls of paint on the back wall
		c:on("shade")
		c:line(16, 44, 18, 40, a(hex("#c84890"), 0.55)):line(18, 40, 20, 45, a(hex("#c84890"), 0.55))
		c:line(20, 45, 22, 41, a(hex("#c84890"), 0.55))
		c:line(39, 38, 44, 37, a(hex("#38a8c0"), 0.5)):line(38, 41, 42, 41, a(hex("#38a8c0"), 0.4))
		c:on("color")
		-- a torn bill
		c:rect(39, 45, 5, 7, hex("#524458")):px(43, 45, wall):px(39, 51, wall):hline(40, 47, 3, hex("#2a1e32"))

		-- the dumpster at the left, its lid half open
		c:on("outline"):rect(9, 51, 18, 15, hex("#06030a"))
		c:on("color"):rect(10, 55, 16, 9, hex("#1f3a34"))
		c:poly({ 9, 53, 26, 51, 26, 54, 9, 55 }, hex("#2c4a44"))
		c:line(10, 52, 25, 51, hex("#4a7268")):hline(10, 55, 16, hex("#0c1a18"))
		for x = 13, 23, 5 do c:vline(x, 57, 6, hex("#142824")):vline(x + 1, 57, 6, hex("#2c5048")) end
		c:hline(10, 63, 16, hex("#0e1e1c")):rect(11, 64, 3, 2, hex("#0a070e")):rect(22, 64, 3, 2, hex("#0a070e"))
		c:px(15, 50, hex("#6a5a48")):hline(17, 49, 3, hex("#4a4258")):px(21, 50, hex("#7a6a58"))
		c:on("light"):hline(18, 55, 7, a(hex("#ffd890"), 0.14)):vline(25, 56, 7, a(hex("#ffd890"), 0.12)):on("color")

		-- a bin at the right
		c:on("outline"):rect(40, 54, 11, 14, hex("#06030a"))
		c:on("color"):rect(42, 57, 7, 10, hex("#3a3846"))
		c:rect(41, 55, 9, 2, hex("#565262")):hline(42, 55, 6, hex("#767088")):px(45, 54, hex("#767088"))
		for x = 43, 47, 2 do c:vline(x, 58, 8, hex("#272533")) end
		c:vline(42, 57, 10, hex("#5e5a70"))
		-- bin bags beside it
		c:disc(52, 65, 3, hex("#14101e")):disc(55, 69, 3, hex("#1a1526")):px(51, 63, hex("#342c46"))
		c:px(54, 67, hex("#342c46")):px(52, 61, hex("#14101e"))

		-- cardboard boxes in the corner
		local card = hex("#3a281c")
		c:on("outline"):rect(2, 69, 12, 10, hex("#06030a"))
		c:on("color"):rect(3, 70, 10, 8, card):hline(3, 70, 10, hex("#5a4230")):vline(12, 70, 8, dark(card, 0.35))
		c:vline(7, 70, 8, hex("#6a5438")):hline(4, 74, 2, hex("#1c120c"))
		c:on("outline"):rect(4, 63, 8, 6, hex("#06030a"))
		c:on("color"):rect(5, 64, 6, 5, hex("#2e2016")):hline(5, 64, 6, hex("#4a3626")):px(8, 66, hex("#6a5438"))

		-- a puddle with the lamp in it
		c:on("color"):hline(21, 73, 15, hex("#2c2438")):hline(19, 74, 19, hex("#241e34")):hline(23, 75, 16, hex("#2c2438"))
		c:hline(26, 76, 10, hex("#221c30"))
		c:on("light"):hline(27, 73, 6, a(hex("#ffd890"), 0.35)):hline(29, 74, 3, a(hex("#fff0c0"), 0.5))
		c:hline(26, 75, 7, a(hex("#ffc878"), 0.25)):hline(28, 76, 4, a(hex("#ffd890"), 0.2)):px(22, 74, a(hex("#8a70c8"), 0.5))
		c:on("color")
		-- the grating of the steam
		c:rect(39, 76, 12, 5, hex("#0a0610")):frame(39, 76, 12, 5, hex("#3c3248"))
		for x = 41, 48, 2 do c:vline(x, 77, 3, hex("#4c4258")) end
		-- litter and a pair of eyes under the dumpster
		c:px(15, 79, hex("#8a8498")):hline(32, 80, 3, hex("#5a5468")):px(48, 72, hex("#7a6a50")):px(18, 61, hex("#05030a"))
		c:px(28, 64, hex("#33263e"))
		c:on("light"):px(14, 65, hex("#7aff9a")):px(16, 65, hex("#7aff9a")):on("color")

		-- shadow falling from the edges
		c:on("shade")
		for i = 0, 3 do
			local al = 0.36 - i * 0.09
			c:rect(i * 3, TOP, 3, H, S.black(al))
			c:rect(W - 3 - i * 3, TOP, 3, H, S.black(al))
		end
		c:on("color")
	end)
end)

A.done()
