-- The houses between the places: the scenery shops with neon signs, the plain neighbours,
-- the hero's home and the office tower. Output: art_src/street/house_<sign or number>,
-- home (frame 2: not open), office. Neon signs and their text are drawn by the game.
local S = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/street.lua")
local A = S.A
local hex, mix, light, dark = A.hex, A.mix, A.lighten, A.darken
local a = S.a
local INK = S.ink
local white = hex("#f4f0ff")

-- ------------------------------------------------------------------ scenery shop windows

local window_goods = {}

function window_goods.video(c, x, y, w, h)
	-- shelves of cassettes and a screen
	local colors = { "#e63946", "#3a86ff", "#ffd23f", "#2fae74", "#ff7ac8", "#f4f4f8" }
	for row = 0, 1 do
		local by = y + 11 + row * 11
		local tx = x + 2
		local i = row * 3
		while tx + 3 <= x + w - 22 do
			local col = hex(colors[i % #colors + 1])
			local tall = 7 + S.hash(tx, by, 3)
			c:on("color"):rect(tx, by - tall, 3, tall, col):vline(tx + 2, by - tall, tall, dark(col, 0.4))
			c:rect(tx, by - tall + 2, 2, 2, hex("#fdf6e0"))
			tx = tx + (S.hash(tx, row, 6) == 0 and 5 or 4)
			i = i + 1
		end
		c:hline(x + 1, by, w - 22, hex("#8a6a4a")):hline(x + 1, by + 1, w - 22, INK)
	end
	local sx = x + w - 19
	c:rect(sx, y + 6, 17, 13, hex("#2c2838")):frame(sx, y + 6, 17, 13, hex("#6a6480"))
	S.bands(c, sx + 2, y + 8, 13, 9, hex("#6a3ac8"), hex("#ff7a8a"), 3)
	c:disc(sx + 8, y + 12, 2, hex("#ffe36e")):hline(sx + 2, y + 14, 13, hex("#241642"))
	c:poly({ sx + 2, y + 17, sx + 6, y + 14, sx + 9, y + 17 }, hex("#2c1c4c"))
	c:rect(sx + 7, y + 19, 3, 3, hex("#2c2838")):hline(sx + 3, y + 22, 11, hex("#6a6480"))
end

function window_goods.photo(c, x, y, w, h)
	-- framed pictures on a string and a camera on its stand
	c:on("color")
	c:line(x, y + 3, x + w - 1, y + 5, hex("#d8d0c0"))
	for i = 0, 1 do
		local fx = x + 2 + i * 10
		c:rect(fx, y + 5, 7, 9, hex("#fdf8e8"))
		S.bands(c, fx + 1, y + 6, 5, 6, hex(i == 0 and "#7ab8ff" or "#ffb454"), hex(i == 0 and "#5ac85a" or "#c0508a"), 2)
		c:disc(fx + 3, y + 9, 1, hex("#e8c8a8")):px(fx + 3, y + 4, hex("#8a6a4a"))
	end
	local cx = x + w // 2 - 6
	c:rect(cx, y + 17, 12, 7, hex("#2a2634")):hline(cx, y + 17, 12, hex("#9aa0b8"))
	c:rect(cx + 2, y + 15, 4, 2, hex("#2a2634")):rect(cx + 9, y + 15, 2, 2, hex("#e63946"))
	c:disc(cx + 6, y + 20, 3, hex("#9aa0b8")):disc(cx + 6, y + 20, 2, hex("#17223c")):px(cx + 5, y + 19, white)
	c:rect(cx + 4, y + 24, 5, 1, INK):hline(x, y + 25, w, hex("#8a6a4a")):hline(x, y + 26, w, INK)
end

function window_goods.post(c, x, y, w, h)
	-- parcels, a stack of letters and scales
	c:on("color")
	local function parcel(px, py, pw, ph, base)
		c:rect(px, py, pw, ph, base):hline(px, py, pw, light(base, 0.25)):vline(px + pw - 1, py, ph, dark(base, 0.35))
		c:vline(px + pw // 2, py, ph, hex("#e8d8a0")):hline(px, py + ph // 2, pw, hex("#e8d8a0"))
	end
	parcel(x + 2, y + 15, 10, 10, hex("#b0784a"))
	parcel(x + 4, y + 8, 7, 7, hex("#c89858"))
	if w > 18 then
		parcel(x + 13, y + 18, w - 14, 7, hex("#8a5a3a"))
		for i = 0, 2 do
			c:rect(x + 13, y + 15 - i * 3, 7, 2, hex("#fdf8e8")):px(x + 18, y + 15 - i * 3, hex("#e63946"))
		end
	end
	c:hline(x, y + 25, w, hex("#8a6a4a")):hline(x, y + 26, w, INK)
end

function window_goods.cinema(c, x, y, w, h)
	-- two film bills in lit cases and bulbs along the top
	for i = 0, 1 do
		local bx = x + 3 + i * ((w - 22))
		c:on("color"):rect(bx, y + 4, 16, 21, hex("#d8a830")):rect(bx + 1, y + 5, 14, 19, hex("#1c1230"))
		if i == 0 then
			S.bands(c, bx + 2, y + 6, 12, 17, hex("#e8485a"), hex("#4a1c58"), 4)
			c:disc(bx + 8, y + 12, 3, hex("#ffd27a"))
			c:poly({ bx + 2, y + 23, bx + 8, y + 15, bx + 14, y + 23 }, hex("#17122e"))
			c:px(bx + 8, y + 14, INK)
		else
			S.bands(c, bx + 2, y + 6, 12, 17, hex("#1c3a78"), hex("#38b8c8"), 4)
			c:disc(bx + 7, y + 11, 2, hex("#e8c8a8")):rect(bx + 5, y + 13, 6, 8, hex("#22202c"))
			c:line(bx + 11, y + 14, bx + 13, y + 10, hex("#d5dbe6")):hline(bx + 4, y + 10, 7, hex("#22202c"))
		end
		c:hline(bx + 4, y + 21, 8, hex("#fff6d0")):hline(bx + 5, y + 23, 6, hex("#ffd23f"))
		c:on("light"):line(bx + 12, y + 6, bx + 5, y + 20, S.white(0.14))
	end
	if w > 44 then
		local bx = x + 21
		c:on("color")
		-- a reel of film
		c:disc(bx + 6, y + 15, 5, hex("#9aa0b8")):disc(bx + 6, y + 15, 1, INK)
		for _, p in ipairs({ { -3, 0 }, { 3, 0 }, { 0, -3 }, { 0, 3 } }) do c:disc(bx + 6 + p[1], y + 15 + p[2], 1, hex("#32283c")) end
		c:line(bx + 6, y + 20, bx + 12, y + 24, hex("#22202c"))
	end
	c:on("color")
	for i = 0, (w - 2) // 4 do
		c:px(x + 1 + i * 4, y + 1, i % 2 == 0 and hex("#fff6c0") or hex("#ffb454"))
	end
end

-- ------------------------------------------------------------------ ground floors

local function poster(c, x, y, color, tall)
	c:on("color"):rect(x, y, 7, tall, color)
	c:hline(x + 1, y + 2, 5, S.cream):rect(x + 2, y + 4, 3, 3, light(color, 0.35))
	c:hline(x + 1, y + tall - 3, 4, dark(color, 0.45))
	c:px(x, y, dark(color, 0.5)):px(x + 6, y + tall - 1, dark(color, 0.6))
	c:on("shade"):hline(x + 1, y + tall, 7, S.black(0.3))
	c:on("color")
end

local function wall_lamp(c, x, y)
	c:on("color"):rect(x - 2, y, 5, 2, S.iron):rect(x - 1, y + 2, 3, 3, hex("#ffe9b0")):px(x, y + 5, S.iron)
	c:on("light"):px(x - 2, y + 3, a(hex("#ffd98a"), 0.55)):px(x + 2, y + 3, a(hex("#ffd98a"), 0.55))
	c:hline(x - 2, y + 6, 5, a(hex("#ffd98a"), 0.22)):hline(x - 3, y + 7, 7, a(hex("#ffd98a"), 0.12))
	c:on("color")
end

-- a scenery shop: window, shelf of goods, striped awning, door on the right
local function shop_floor(c, w, wall, sign, neon)
	S.fascia(c, 3, w - 6, wall)
	local pw = w - 38
	S.pane(c, 7, -33, pw, 27, wall, neon, true)
	window_goods[sign](c, 7, -33, pw, 27)
	S.glass(c, 7, -33, pw, 27)
	S.awning(c, 5, (w - 34) // 10 * 10, neon)
	S.door(c, w - 16, 20, wall, mix(hex("#2b1b4e"), neon, 0.55))
	c:on("shade"):hline(5, -33, (w - 34) // 10 * 10, S.black(0.22))
	c:on("light"):hline(9, -3, pw - 4, a(neon, 0.28)):hline(12, -2, pw - 10, a(neon, 0.15))
	c:on("color")
end

-- a house where people live: ledge, a window or a garage, the door
local function plain_floor(c, w, wall, variant)
	local ledge = light(wall, 0.3)
	c:on("color"):hline(6, -46, w - 12, ledge):hline(6, -45, w - 12, light(wall, 0.12)):hline(6, -44, w - 12, dark(wall, 0.35))
	if w >= 56 then
		local ww = w - 40
		if variant == 0 then        -- a wide lit window with a blind
			c:on("outline"):frame(6, -32, ww + 4, 22, INK)
			c:on("color"):frame(7, -31, ww + 2, 20, mix(wall, S.cream, 0.4))
			S.bands(c, 8, -30, ww, 18, hex("#d8884a"), hex("#a85a48"), 4)
			for y = -30, -22, 2 do c:hline(8, y, ww, hex("#ffc884")) end
			c:vline(8 + ww // 2 - 1, -30, 18, INK):vline(8 + ww // 2, -30, 18, hex("#5a3a50"))
			c:rect(11, -17, 4, 5, hex("#4a2038")):disc(13, -19, 1, hex("#4a2038"))
			c:hline(6, -10, ww + 4, hex("#a89cc8")):hline(6, -9, ww + 4, dark(wall, 0.3))
		elseif variant == 1 then    -- a barred cellar window and bills
			c:on("outline"):frame(6, -32, ww + 4, 22, INK)
			c:on("color"):rect(7, -31, ww + 2, 20, mix(wall, S.cream, 0.28))
			c:rect(8, -30, ww, 18, hex("#241c48"))
			c:rect(8, -22, ww, 10, hex("#6a4a58")):rect(10, -20, ww - 4, 5, hex("#c8925a"))
			for x = 10, 8 + ww - 2, 4 do c:vline(x, -30, 18, S.iron):vline(x + 1, -30, 18, S.a(S.iron_light, 0.9)) end
			c:hline(8, -25, ww, S.iron):hline(8, -16, ww, S.iron)
		else                        -- a roller door of a workshop
			c:on("outline"):frame(5, -34, ww + 6, 32, INK)
			S.shutter(c, 6, -33, ww + 4, 30)
			c:on("color"):line(10, -20, 16, -25, hex("#ff7ac8")):line(16, -25, 20, -18, hex("#ff7ac8"))
			c:line(13, -15, ww - 2, -17, hex("#33e1ff"))
		end
	else
		poster(c, 5, -30, hex("#c84878"), 13)
	end
	S.door(c, w - 16, 20, wall, mix(hex("#4a2a3c"), hex("#ffd27a"), 0.55), hex("#3a2238"))
	wall_lamp(c, w - 16, -43)
end

local function neighbour(data)
	local w, h = data.w, data.h
	S.house(data.name, w, data.fh, data.gy, 1, function(c)
		local wall = hex(data.wall)
		S.wall(c, w, h, wall, data.style)
		S.cornice(c, w, h, wall, data.cornice)
		S.windows(c, w, h, wall, data.index, true)
		if data.sign then
			shop_floor(c, w, wall, data.sign, hex(data.neon))
		else
			plain_floor(c, w, wall, data.variant)
		end
		if data.extra then data.extra(c, w, h, wall) end
		if data.detail then data.detail(c, w, h, wall) end
		S.plinth(c, w, wall)
		c:on("color"):hline(w - 26, -2, 20, hex("#9a93b4")):hline(w - 26, -1, 20, hex("#5c5678"))
	end)
end

neighbour { name = "house_video", index = 2, w = 90, h = 66, fh = 87, gy = 86, wall = "#6a3f5e", style = "brick",
	cornice = 0, sign = "video", neon = "#33e1ff", extra = function(c, w, h) S.aerial(c, w, h) end }

neighbour { name = "house_photo", index = 4, w = 60, h = 62, fh = 66, gy = 66, wall = "#3f5a62", style = "tile",
	cornice = 2, sign = "photo", neon = "#5dffb0", extra = function(c, w, h) S.units(c, w, h) end }

neighbour { name = "house_6", index = 6, w = 60, h = 72, fh = 78, gy = 76, wall = "#6e5640", style = "brick",
	cornice = 1, variant = 0, extra = function(c, w, h) S.escape(c, w, h) end,
	detail = function(c, w) poster(c, 8, -60, hex("#3a7ac0"), 12) end }

neighbour { name = "house_10", index = 10, w = 60, h = 62, fh = 78, gy = 78, wall = "#3a5a4e", style = "tile",
	cornice = 0, variant = 1, extra = function(c, w, h) S.tank(c, h) end,
	detail = function(c, w, h, wall)
		-- a meter box and its pipes on the free band
		c:on("color"):rect(41, -59, 10, 9, hex("#8d99a8")):hline(41, -59, 10, hex("#c8d0dc")):frame(41, -59, 10, 9, S.iron)
		c:disc(46, -55, 2, hex("#22202c")):px(46, -56, hex("#43ff7a"))
		c:vline(44, -50, 4, S.iron):vline(48, -62, 3, S.iron)
		poster(c, 12, -60, hex("#d8703a"), 12)
	end }

neighbour { name = "house_post", index = 12, w = 60, h = 108, fh = 113, gy = 112, wall = "#5e3448", style = "brick",
	cornice = 1, sign = "post", neon = "#ffd23f", extra = function(c, w, h) S.units(c, w, h) end }

neighbour { name = "house_14", index = 14, w = 90, h = 94, fh = 99, gy = 98, wall = "#463050", style = "brick",
	cornice = 2, variant = 2, extra = function(c, w, h) S.units(c, w, h) end,
	detail = function(c, w) poster(c, 61, -28, hex("#2f9e8a"), 13) end }

neighbour { name = "house_cinema", index = 15, w = 90, h = 74, fh = 90, gy = 90, wall = "#58305a", style = "plain",
	cornice = 1, sign = "cinema", neon = "#ff3ea5", extra = function(c, w, h) S.tank(c, h) end }

neighbour { name = "house_17", index = 17, w = 80, h = 70, fh = 74, gy = 74, wall = "#55485a", style = "plain",
	cornice = 0, variant = 0, extra = function(c, w, h) S.escape(c, w, h) end,
	detail = function(c, w)
		poster(c, 9, -60, hex("#c0343e"), 12)
		poster(c, 18, -59, hex("#d8a830"), 12)
	end }

-- ------------------------------------------------------------------ home

S.house("home", 120, 136, 132, 2, function(c, open)
	local w, h = 120, 112
	local base = hex("#3d4a74")
	local wall = open and base or mix(base, S.closed_wall, 0.7)
	local middle = w // 2
	S.wall(c, w, h, wall, "brick")
	S.cornice(c, w, h, wall, 1)
	S.windows(c, w, h, wall, 16, open)
	S.fascia(c, 4, w - 8, wall)
	local warm = hex("#ffd27a")
	for _, side in ipairs({ -46, 20 }) do
		local x = middle + side
		c:on("outline"):frame(x - 2, -34, 30, 24, INK)
		c:on("color"):frame(x - 1, -33, 28, 22, mix(wall, S.cream, 0.45))
		S.bands(c, x, -32, 26, 20, open and hex("#ffe0a0") or hex("#4a4670"), open and hex("#d89458") or hex("#2c2850"), 4)
		if open then
			if side < 0 then       -- a floor lamp and an armchair
				c:rect(x + 16, -26, 6, 3, hex("#c0503c")):hline(x + 17, -27, 4, hex("#e8785a")):vline(x + 19, -23, 9, hex("#6a3a30"))
				c:rect(x + 8, -18, 7, 6, hex("#6a3a58")):rect(x + 9, -21, 5, 3, hex("#7e486a"))
			else                   -- a kitchen: shelf, pot and a plant
				c:hline(x + 6, -24, 14, hex("#8a5a40"))
				c:rect(x + 8, -28, 4, 4, hex("#3a7ac0")):rect(x + 14, -27, 3, 3, hex("#e63946"))
				c:rect(x + 14, -16, 5, 4, hex("#8a4a30")):disc(x + 16, -19, 2, hex("#3a7a4a"))
			end
		end
		-- curtains tied back
		local cloth = open and hex("#a03a5a") or hex("#4a2c4c")
		for i = 0, 19 do
			local wide = i < 5 and 7 - i // 2 or i < 13 and 3 or 5
			c:hline(x, -32 + i, wide, cloth)
			c:hline(x + 26 - wide, -32 + i, wide, cloth)
			c:px(x + 1, -32 + i, light(cloth, 0.2)):px(x + 24, -32 + i, dark(cloth, 0.25))
		end
		c:hline(x, -32, 26, dark(cloth, 0.1)):hline(x, -19, 3, S.gold):hline(x + 23, -19, 3, S.gold)
		c:vline(x + 12, -32, 20, INK):vline(x + 13, -32, 20, hex("#6a4a60")):hline(x, -25, 26, hex("#5a3a50"))
		c:on("light"):line(x + 8, -31, x + 3, -22, S.white(0.2))
		-- the sill with a flower box
		c:on("color"):hline(x - 2, -10, 30, hex("#a89cc8")):rect(x, -9, 26, 4, hex("#7a4a34"))
		c:hline(x, -9, 26, hex("#a86a48"))
		for i = 0, 7 do
			c:px(x + 2 + i * 3, -11, hex("#3a8a4a")):px(x + 3 + i * 3, -12, i % 2 == 0 and hex("#ff5a7a") or hex("#ffd23f"))
		end
		if open then c:on("light"):hline(x + 2, -3, 22, a(warm, 0.3)) end
		c:on("color")
	end
	-- the porch roof
	c:on("outline"):hline(middle - 21, -45, 42, INK)
	c:on("color"):rect(middle - 20, -44, 40, 3, hex("#34406a")):hline(middle - 20, -44, 40, hex("#8a96c8"))
	c:hline(middle - 22, -41, 44, hex("#222a48"))
	for x = middle - 20, middle + 16, 5 do c:rect(x, -40, 3, 2, hex("#34406a")) end
	S.door(c, middle, 24, wall, open and hex("#ffe0a0") or nil, hex("#4a2430"))
	wall_lamp(c, middle - 17, -33)
	wall_lamp(c, middle + 17, -33)
	-- a door number, a mat and a downpipe
	c:on("color"):rect(middle - 3, -39, 6, 3, hex("#d8a830")):px(middle - 1, -38, INK):px(middle + 1, -38, INK)
	S.pipe(c, 5, h, wall)
	S.aerial(c, w, h)
	S.plinth(c, w, wall)
	-- the stone steps down to the pavement
	c:on("color"):rect(middle - 14, -2, 28, 2, hex("#b4acd0")):hline(middle - 14, -1, 28, hex("#6c6690"))
	c:rect(middle - 16, 0, 32, 2, hex("#8d86a8")):hline(middle - 16, 0, 32, hex("#b0a8cc"))
	c:on("outline"):hline(middle - 16, 2, 32, INK):px(middle - 17, 0, INK):px(middle + 16, 0, INK)
		:px(middle - 17, 1, INK):px(middle + 16, 1, INK)
	c:on("color")
end)

-- ------------------------------------------------------------------ the office

S.house("office", 200, 138, 136, 1, function(c)
	local w, h = 200, 132
	local wall = hex("#46507a")
	local door = 100
	S.wall(c, w, h, wall, "glass")
	S.cornice(c, w, h, wall, 0)
	-- five floors of ribbon windows
	local floors = (84 - 66 - (84 - h)) // 14 + 1
	for row = 0, floors - 1 do
		local y = -76 - row * 14
		for column = 0, 8 do
			local x = 8 + column * 21
			local lit = (row * 5 + column * 3) % 7 < 3
			c:on("outline"):frame(x, y, 17, 10, INK)
			if lit then
				S.bands(c, x + 1, y + 1, 15, 8, hex("#e4f6ff"), hex("#9cc8f0"), 3)
				local what = S.hash(column, row, 5)
				local shadow = hex("#4a5a90")
				if what == 0 then            -- someone still at work
					c:disc(x + 5, y + 4, 1, shadow):rect(x + 3, y + 6, 5, 3, shadow):rect(x + 10, y + 5, 4, 3, shadow)
				elseif what == 1 then        -- blinds
					for sy = y + 2, y + 6, 2 do c:hline(x + 1, sy, 15, hex("#8aaede")) end
				elseif what == 2 then        -- a cabinet and a plant
					c:rect(x + 2, y + 3, 4, 6, shadow):px(x + 3, y + 5, hex("#9cc8f0"))
					c:disc(x + 12, y + 6, 1, hex("#3a7a6a")):px(x + 12, y + 8, shadow)
				else                          -- ceiling lamps
					c:hline(x + 2, y + 2, 4, white):hline(x + 10, y + 2, 4, white)
				end
			else
				S.bands(c, x + 1, y + 1, 15, 8, hex("#17203e"), hex("#26386a"), 3)
				for i = 0, 7 do
					local sx = x + 9 - i
					c:px(sx, y + 1 + i, hex("#35497e")):px(sx + 1, y + 1 + i, hex("#35497e"))
				end
			end
			c:on("color"):vline(x + 8, y + 1, 8, hex("#2c3660"))
			c:hline(x, y + 10, 17, hex("#8d99c4"))
			c:on("light"):px(x + 2, y + 2, S.white(0.4)):px(x + 3, y + 2, S.white(0.2))
			c:on("color")
		end
	end
	-- the stone ledge under the offices and the calm board the sign hangs on
	c:on("color"):hline(0, -63, w, hex("#c0cae8")):rect(0, -62, w, 3, hex("#8d99c4")):hline(0, -59, w, hex("#59648e"))
	c:on("shade"):hline(0, -58, w, S.black(0.3))
	c:on("color")
	-- granite piers of the ground floor
	for _, x in ipairs({ 3, 63, 129, 189 }) do
		c:rect(x, -57, 8, 54, hex("#5a6492")):vline(x, -57, 54, hex("#8d99c4")):vline(x + 7, -57, 54, hex("#303858"))
		c:hline(x, -57, 8, hex("#a8b4e0")):rect(x - 1, -8, 10, 5, hex("#6a74a4")):hline(x - 1, -8, 10, hex("#a8b4e0"))
		for i = 0, 9 do c:px(x + 1 + S.hash(x, i, 6), -54 + S.hash(i, x, 44), hex("#707aaa")) end
	end
	-- the lobby windows
	for _, side in ipairs({ -88, 38 }) do
		local x = door + side
		c:on("outline"):frame(x - 2, -42, 54, 36, INK)
		c:on("color"):frame(x - 1, -41, 52, 34, hex("#a8b4e0"))
		S.bands(c, x, -40, 50, 32, hex("#476a98"), hex("#6ab0c0"), 5)
		c:hline(x + 2, -38, 46, hex("#dff4ff"))
		c:dither(x + 2, -37, 46, 2, hex("#8ac8e0"), 0)
		-- furniture of the lobby behind the glass
		local deep = hex("#27415f")
		if side < 0 then
			c:rect(x + 5, -19, 16, 11, deep):hline(x + 5, -19, 16, hex("#8ac8e0"))
			c:disc(x + 12, -24, 2, deep):rect(x + 10, -22, 5, 3, deep)
			c:rect(x + 38, -17, 6, 9, hex("#4a2c4c")):disc(x + 40, -22, 3, hex("#2f6a54")):px(x + 38, -26, hex("#3f8a6a"))
		else
			c:rect(x + 28, -17, 18, 5, deep):rect(x + 28, -21, 3, 4, deep):rect(x + 43, -21, 3, 4, deep)
			c:hline(x + 29, -12, 16, hex("#182a42"))
			c:rect(x + 6, -16, 6, 8, hex("#4a2c4c")):disc(x + 8, -21, 3, hex("#2f6a54")):px(x + 11, -25, hex("#3f8a6a"))
		end
		c:hline(x, -8, 50, hex("#24344e"))
		for part = 0, 1 do
			c:rect(x + 16 + part * 17, -40, 2, 32, INK):vline(x + 15 + part * 17, -40, 32, hex("#a8b4e0"))
		end
		c:on("light")
		for i = 0, 27 do
			for d = 0, 2 do c:px(x + 12 - i // 3 + d, -38 + i, S.white(0.12)) end
			c:px(x + 44 - i // 3, -38 + i, S.white(0.14))
		end
		c:on("color"):hline(x - 2, -6, 54, hex("#c0cae8")):hline(x - 2, -5, 54, hex("#59648e"))
	end
	-- the double door under its canopy
	for _, cx in ipairs({ door - 10, door + 10 }) do
		S.door(c, cx, 19, wall, hex("#dff4ff"), hex("#2a2c58"))
	end
	c:on("outline"):hline(door - 31, -46, 62, INK):vline(door - 31, -45, 9, INK):vline(door + 30, -45, 9, INK)
	c:on("color"):rect(door - 30, -45, 60, 6, hex("#2b3458")):hline(door - 30, -45, 60, hex("#8d99c4"))
	for x = door - 26, door + 24, 6 do c:vline(x, -43, 4, hex("#1c2240")) end
	c:rect(door - 30, -39, 60, 2, S.gold):hline(door - 30, -39, 60, hex("#fff4b8"))
	c:on("light"):hline(door - 24, -37, 48, a(S.gold, 0.35))
	c:on("color")
	-- brass handles, a brass plate and two planters
	c:vline(door - 3, -18, 8, S.gold):vline(door + 2, -18, 8, S.gold)
	c:rect(door - 29, -27, 6, 7, hex("#d8a830")):hline(door - 29, -27, 6, hex("#fff4b8"))
	c:hline(door - 28, -25, 4, hex("#6a4a18")):hline(door - 28, -23, 4, hex("#6a4a18"))
	for _, x in ipairs({ 69, 123 }) do
		c:rect(x, -9, 8, 7, hex("#8d86a8")):hline(x, -9, 8, hex("#c8c0e0")):vline(x + 7, -9, 7, hex("#5c5678"))
		c:disc(x + 3, -14, 4, hex("#2f6a54")):disc(x + 5, -12, 2, hex("#24503f"))
		c:px(x + 1, -16, hex("#4a9a74")):px(x + 3, -18, hex("#4a9a74")):px(x + 5, -15, hex("#4a9a74"))
	end
	S.plinth(c, w, wall)
	c:on("color"):rect(door - 26, -2, 52, 2, hex("#b4b0cc")):hline(door - 26, -1, 52, hex("#6c6690"))
	c:rect(door - 28, 0, 56, 2, hex("#9a93b4")):hline(door - 28, 0, 56, hex("#bcb6d4"))
	c:on("outline"):hline(door - 28, 2, 56, INK)
	c:on("color")
end)

A.done()
