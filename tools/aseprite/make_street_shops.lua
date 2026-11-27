-- The places of the evening street: food, bar, watch, cards, pharmacy, atelier, barber,
-- cars. Output: art_src/street/<place>.aseprite, frame 1 open, frame 2 not open yet.
-- The neon sign and its text are drawn by the game over the board at rows -58..-45.
local S = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/street.lua")
local A = S.A
local hex, mix, light, dark = A.hex, A.mix, A.lighten, A.darken
local a = S.a
local INK = S.ink

local white = hex("#f4f0ff")
local shelf_wood = hex("#120a24")

local function shelf(c, x, y, w)
	c:on("color"):hline(x, y, w, hex("#8a6a4a")):hline(x, y + 1, w, shelf_wood)
end

local function bottle(c, x, bottom, h, color)
	local top = bottom - h
	c:on("color"):rect(x, top + 4, 5, h - 4, color)
	c:rect(x + 1, top + 2, 3, 2, color)
	c:rect(x + 1, top, 3, 2, hex("#e8d8a0"))
	c:vline(x + 4, top + 4, h - 4, dark(color, 0.35))
	c:hline(x, bottom - 1, 5, dark(color, 0.4))
	c:rect(x, top + 7, 5, 3, hex("#f6ecd0"))
	c:px(x + 2, top + 8, dark(color, 0.2)):px(x + 3, top + 8, dark(color, 0.2))
	c:on("light"):vline(x + 1, top + 4, 3, S.white(0.55)):px(x + 1, top + 11, S.white(0.35))
	c:on("color")
end

-- what stands in a window: goods[id](c, x, y, w, left) with (x, y) the corner of the glass,
-- 25 rows high, w = 34 or 26
local goods = {}

function goods.food(c, x, y, w, left)
	if left then
		-- a steaming bowl of soup on the counter
		c:on("light")
		for i = 0, 1 do
			local sx = x + 9 + i * 7
			for j = 0, 7 do c:px(sx + ((j + i * 2) % 4 < 2 and 0 or 1), y + 9 - j, S.white(0.75 - j * 0.07)) end
		end
		c:on("color")
		c:hline(x + 5, y + 12, 17, hex("#fff8e8"))
		c:hline(x + 6, y + 13, 15, hex("#e8782f"))
		c:px(x + 9, y + 13, hex("#5ac85a")):px(x + 14, y + 13, hex("#ffd27a")):px(x + 17, y + 13, hex("#c83a28"))
		c:rect(x + 5, y + 14, 17, 2, hex("#e8e0d0"))
		c:hline(x + 5, y + 15, 17, hex("#c0343e"))
		c:rect(x + 7, y + 16, 13, 3, hex("#d8d0c0"))
		c:rect(x + 10, y + 19, 7, 1, hex("#a89c90"))
		c:vline(x + 20, y + 14, 4, hex("#b0a498"))
		c:line(x + 19, y + 11, x + 24, y + 6, hex("#d5dbe6"))
		c:rect(x + 2, y + 20, 23, 2, hex("#c0343e"))
		for i = 0, 10 do c:px(x + 3 + i * 2, y + 20, white) end
		c:rect(x + 2, y + 22, 23, 3, shelf_wood)
	else
		-- a burger, fries and a tall glass of soda
		c:on("color")
		c:hline(x + 5, y + 9, 9, hex("#f0b45a")):hline(x + 3, y + 10, 13, hex("#e8a04a"))
		c:rect(x + 2, y + 11, 15, 3, hex("#d88a36"))
		for _, p in ipairs({ { 6, 10 }, { 10, 9 }, { 12, 11 }, { 5, 12 } }) do c:px(x + p[1], y + p[2], hex("#fff0c0")) end
		c:hline(x + 2, y + 14, 15, hex("#5ac85a")):px(x + 3, y + 15, hex("#3a9a44")):px(x + 15, y + 15, hex("#3a9a44"))
		c:hline(x + 3, y + 15, 13, hex("#ffd23f")):px(x + 6, y + 16, hex("#ffd23f")):px(x + 13, y + 16, hex("#ffd23f"))
		c:rect(x + 3, y + 16, 13, 2, hex("#7a3a22"))
		c:hline(x + 3, y + 18, 13, hex("#d8382f"))
		c:rect(x + 3, y + 19, 13, 2, hex("#e8a04a"))
		c:hline(x + 4, y + 21, 11, hex("#a86426"))
		-- soda
		c:line(x + 22, y + 11, x + 23, y + 5, white)
		c:poly({ x + 18, y + 11, x + 25, y + 11, x + 24, y + 24, x + 19, y + 24 }, hex("#d8382f"))
		c:hline(x + 18, y + 11, 7, white)
		c:rect(x + 19, y + 15, 5, 3, white):px(x + 21, y + 16, hex("#d8382f"))
		c:vline(x + 23, y + 18, 6, hex("#8c1c24"))
		c:on("light"):vline(x + 20, y + 12, 3, S.white(0.5))
		c:on("color"):rect(x + 1, y + 22, 16, 1, hex("#d8d0c0")):rect(x + 1, y + 23, 16, 2, shelf_wood)
		if w > 26 then
			c:rect(x + 27, y + 17, 6, 7, hex("#e63946")):vline(x + 29, y + 17, 7, white)
			for i = 0, 3 do c:vline(x + 27 + i * 2 - (i % 2), y + 12 + (i % 3), 5, hex("#ffd23f")) end
		end
	end
end

function goods.bar(c, x, y, w, left)
	if left then
		shelf(c, x + 2, y + 11, 30)
		for i = 0, 5 do
			local col = ({ "#4fe0b0", "#ffb454", "#ff6f91", "#8ab4ff", "#ffd23f", "#b56bff" })[i + 1]
			c:on("color"):rect(x + 3 + i * 5, y + 6 + (i % 2), 3, 5 - (i % 2), hex(col))
			c:rect(x + 4 + i * 5, y + 4 + (i % 2), 1, 2, hex(col))
			c:px(x + 3 + i * 5, y + 7 + (i % 2), light(hex(col), 0.5))
		end
		for i = 0, 2 do
			bottle(c, x + 5 + i * 10, y + 24, 12, hex(({ "#38b890", "#e89038", "#d8486e" })[i + 1]))
		end
		c:rect(x + 1, y + 24, 32, 1, shelf_wood)
	else
		-- a cocktail glass in neon and beer mugs
		local pink, cyan = hex("#ff9ad8"), hex("#8ff4ff")
		c:on("light")
		c:line(x + 3, y + 5, x + 9, y + 11, pink):line(x + 15, y + 5, x + 9, y + 11, pink)
		c:hline(x + 3, y + 5, 13, pink)
		c:vline(x + 9, y + 11, 8, pink):hline(x + 5, y + 19, 9, pink)
		c:line(x + 11, y + 7, x + 15, y + 2, cyan)
		c:rect(x + 14, y + 2, 2, 2, hex("#ffe36e"))
		c:hline(x + 6, y + 7, 6, a(cyan, 0.8)):hline(x + 7, y + 8, 4, a(cyan, 0.6))
		for i = 0, 1 do
			local bx = x + 18 + i * 8
			c:on("color"):rect(bx, y + 14 + i * 2, 5, 10 - i * 2, hex("#e89a28"))
			c:rect(bx, y + 12 + i * 2, 5, 3, hex("#fff6e0")):px(bx + 1, y + 11 + i * 2, white):px(bx + 3, y + 11 + i * 2, white)
			c:frame(bx + 5, y + 16 + i * 2, 2, 5 - i, hex("#ffe0a0"))
			c:vline(bx + 4, y + 15 + i * 2, 9 - i * 2, hex("#a8601a"))
			c:on("light"):vline(bx + 1, y + 16 + i * 2, 5 - i, S.white(0.5))
		end
		c:on("color"):rect(x + 1, y + 24, 32, 1, shelf_wood)
	end
end

local function wristwatch(c, cx, cy, case, strap)
	c:on("color"):rect(cx - 2, cy - 9, 5, 18, strap)
	c:vline(cx + 2, cy - 9, 18, dark(strap, 0.35))
	for _, dy in ipairs({ -8, -6, 6, 8 }) do c:px(cx, cy + dy, light(strap, 0.3)) end
	c:disc(cx, cy, 5, dark(case, 0.35))
	c:disc(cx, cy, 4, case)
	c:disc(cx, cy, 3, hex("#fdfbf0"))
	c:vline(cx, cy - 2, 3, INK):hline(cx, cy, 3, INK)
	c:px(cx, cy - 3, hex("#8a86a0")):px(cx, cy + 3, hex("#8a86a0")):px(cx - 3, cy, hex("#8a86a0"))
	c:px(cx + 5, cy, light(case, 0.3))
	c:on("light"):px(cx - 3, cy - 2, S.white(0.8)):px(cx - 2, cy - 3, S.white(0.8))
	c:on("color")
end

function goods.watch(c, x, y, w, left)
	-- velvet stands with three watches
	c:on("color")
	local velvet = left and hex("#3a1c48") or hex("#1c2c50")
	c:rect(x + 1, y + 20, 32, 5, velvet):hline(x + 1, y + 20, 32, light(velvet, 0.3))
	if left then
		wristwatch(c, x + 7, y + 10, hex("#ffe9a8"), hex("#5a3a22"))
		wristwatch(c, x + 17, y + 14, hex("#d5dbe6"), hex("#22202c"))
		wristwatch(c, x + 27, y + 10, hex("#ffc43f"), hex("#8c1c34"))
	else
		-- a round shop clock over two digital watches
		c:disc(x + 17, y + 9, 8, hex("#d8a830"))
		c:disc(x + 17, y + 9, 6, hex("#fdfbf0"))
		for _, p in ipairs({ { 0, -5 }, { 5, 0 }, { 0, 5 }, { -5, 0 } }) do c:px(x + 17 + p[1], y + 9 + p[2], INK) end
		c:vline(x + 17, y + 5, 5, INK):line(x + 17, y + 9, x + 20, y + 11, hex("#c0343e"))
		for _, wx in ipairs({ 2, 23 }) do
			c:rect(x + wx + 3, y + 12, 4, 12, hex("#22202c"))
			c:rect(x + wx, y + 15, 10, 7, hex("#c8ccda"))
			c:rect(x + wx + 1, y + 16, 8, 5, hex("#2c4a38"))
			c:hline(x + wx + 2, y + 18, 2, hex("#8affb0")):px(x + wx + 5, y + 17, hex("#8affb0"))
			c:px(x + wx + 5, y + 19, hex("#8affb0")):hline(x + wx + 6, y + 18, 2, hex("#8affb0"))
		end
	end
	-- a price tag
	c:rect(x + 11, y + 21, 5, 3, hex("#fdf6d8")):px(x + 12, y + 22, INK):px(x + 14, y + 22, INK)
end

local function card(c, x, y, red, suit)
	c:on("color"):rect(x, y, 15, 9, hex("#fdf8e8"))
	c:on("outline"):frame(x - 1, y - 1, 17, 11, INK)
	c:on("color"):hline(x, y + 8, 15, hex("#c8c0b0")):vline(x + 14, y, 9, hex("#d8d0c0"))
	local ink = red and hex("#d8283c") or hex("#1c1c2c")
	c:px(x + 1, y + 1, ink):px(x + 1, y + 2, ink):px(x + 2, y + 1, ink)
	local cx, cy = x + 8, y + 4
	if suit == "heart" then
		c:px(cx - 2, cy - 2, ink):px(cx - 1, cy - 2, ink):px(cx + 1, cy - 2, ink):px(cx + 2, cy - 2, ink)
		c:hline(cx - 2, cy - 1, 5, ink):hline(cx - 2, cy, 5, ink):hline(cx - 1, cy + 1, 3, ink):px(cx, cy + 2, ink)
	elseif suit == "spade" then
		c:px(cx, cy - 3, ink):hline(cx - 1, cy - 2, 3, ink):hline(cx - 2, cy - 1, 5, ink):hline(cx - 2, cy, 5, ink)
		c:px(cx, cy + 1, ink):hline(cx - 1, cy + 2, 3, ink)
	else
		c:px(cx, cy - 3, ink):hline(cx - 1, cy - 2, 3, ink):hline(cx - 2, cy - 1, 5, ink):hline(cx - 1, cy, 3, ink)
		c:px(cx, cy + 1, ink)
	end
	c:on("color")
end

local function chips(c, x, bottom, color, count)
	for i = 0, count - 1 do
		local y = bottom - 2 - i * 2
		c:on("color"):rect(x, y, 6, 2, color)
		c:px(x + 1, y, white):px(x + 4, y, white):hline(x, y + 1, 6, dark(color, 0.35))
	end
	c:hline(x + 1, bottom - 1 - count * 2, 4, light(color, 0.35))
end

function goods.cards(c, x, y, w, left)
	if left then
		card(c, x + 4, y + 3, false, "spade")
		card(c, x + 10, y + 9, true, "heart")
		card(c, x + 16, y + 15, true, "diamond")
		chips(c, x + 1, y + 25, hex("#e63946"), 4)
		chips(c, x + 8, y + 25, hex("#3a86ff"), 2)
	else
		-- chip stacks, two dice and a card standing up
		chips(c, x + 2, y + 25, hex("#2fae74"), 6)
		chips(c, x + 9, y + 25, hex("#e63946"), 8)
		chips(c, x + 16, y + 25, hex("#22202c"), 4)
		card(c, x + 17, y + 3, false, "spade")
		for i, p in ipairs({ { 23, 17 }, { 26, 11 } }) do
			local dx, dy = x + p[1], y + p[2]
			c:on("color"):rect(dx, dy, 7, 7, white):hline(dx, dy + 6, 7, hex("#b8b0c8")):vline(dx + 6, dy, 7, hex("#c8c0d8"))
			c:on("outline"):frame(dx - 1, dy - 1, 9, 9, INK)
			c:on("color")
			local dots = i == 1 and { { 1, 1 }, { 3, 3 }, { 5, 5 } } or { { 1, 1 }, { 5, 1 }, { 1, 5 }, { 5, 5 } }
			for _, d in ipairs(dots) do c:px(dx + d[1], dy + d[2], hex("#c8283c")) end
		end
		c:rect(x + 23, y + 24, 8, 1, shelf_wood)
	end
end

function goods.pharmacy(c, x, y, w, left)
	for i = 0, 2 do
		local pill = hex(({ "#7ab8ff", "#ff7a5a", "#ffd23f" })[i + 1])
		local bx = x + 3 + i * 8
		c:on("color"):rect(bx, y + 6, 6, 7, pill)
		c:rect(bx + 1, y + 3, 4, 3, white)
		c:hline(bx + 1, y + 5, 4, hex("#a8a4c0"))
		c:rect(bx, y + 8, 6, 3, hex("#fbf8ee")):px(bx + 2, y + 9, hex("#2fae52")):px(bx + 3, y + 9, hex("#2fae52"))
		c:vline(bx + 5, y + 6, 7, dark(pill, 0.3))
		c:on("light"):px(bx + 1, y + 7, S.white(0.6))
	end
	shelf(c, x + 1, y + 13, w - 2)
	c:on("color"):rect(x + 5, y + 17, 15, 8, white)
	c:hline(x + 5, y + 24, 15, hex("#b8b4cc")):vline(x + 19, y + 17, 8, hex("#c8c4dc"))
	c:rect(x + 11, y + 18, 3, 6, hex("#2fae52")):rect(x + 9, y + 20, 7, 2, hex("#2fae52"))
	-- a mortar with its pestle
	c:rect(x + 21, y + 20, 5, 4, hex("#d8c8a8")):hline(x + 20, y + 19, 7, hex("#f0e4c8"))
	c:line(x + 23, y + 18, x + 25, y + 15, hex("#a89878"))
	if w > 26 then bottle(c, x + 28, y + 25, 11, hex("#3a7ac0")) end
end

local function mannequin(c, x, y, cloth, tie, hat)
	local skin = hex("#e8c8a8")
	c:on("color")
	if hat then
		c:hline(x + 11, y + 2, 12, dark(cloth, 0.4)):rect(x + 14, y, 6, 2, dark(cloth, 0.2))
	end
	c:disc(x + 17, y + 5, 3, skin)
	c:vline(x + 19, y + 3, 5, dark(skin, 0.18))
	c:rect(x + 16, y + 8, 3, 2, dark(skin, 0.22))
	-- shoulders, jacket and arms
	c:poly({ x + 13, y + 9, x + 22, y + 9, x + 26, y + 12, x + 27, y + 21, x + 24, y + 21, x + 23, y + 15,
		x + 23, y + 23, x + 12, y + 23, x + 12, y + 15, x + 11, y + 21, x + 8, y + 21, x + 9, y + 12 }, cloth)
	c:vline(x + 23, y + 13, 10, dark(cloth, 0.3)):vline(x + 26, y + 13, 8, dark(cloth, 0.3))
	c:vline(x + 12, y + 15, 8, light(cloth, 0.2)):line(x + 10, y + 12, x + 13, y + 9, light(cloth, 0.3))
	c:poly({ x + 14, y + 9, x + 21, y + 9, x + 17.5, y + 18 }, white)
	c:vline(x + 17, y + 10, 8, tie):vline(x + 18, y + 10, 7, dark(tie, 0.2))
	c:line(x + 14, y + 10, x + 16, y + 16, light(cloth, 0.25)):line(x + 20, y + 10, x + 19, y + 16, dark(cloth, 0.3))
	c:px(x + 17, y + 20, S.gold):px(x + 21, y + 13, white)
	c:px(x + 9, y + 21, skin):px(x + 25, y + 21, skin)
	-- the stand
	c:rect(x + 17, y + 23, 2, 2, shelf_wood):hline(x + 13, y + 24, 10, shelf_wood)
end

function goods.atelier(c, x, y, w, left)
	if left then
		mannequin(c, x - 1, y, hex("#2a2c4c"), hex("#e01e37"), false)
		-- a roll of cloth
		c:on("color"):rect(x + 28, y + 8, 4, 17, hex("#3a8a7a")):vline(x + 31, y + 8, 17, hex("#24584e"))
		c:hline(x + 28, y + 8, 4, hex("#8ad0c0")):vline(x + 29, y + 10, 15, hex("#52a896"))
	else
		mannequin(c, x - 1, y, hex("#7a2f3a"), hex("#ffd23f"), true)
		c:on("color")
		-- shears hanging on the wall
		c:line(x + 28, y + 6, x + 31, y + 13, hex("#d5dbe6")):line(x + 31, y + 6, x + 28, y + 13, hex("#d5dbe6"))
		c:frame(x + 26, y + 13, 3, 3, hex("#d5dbe6")):frame(x + 30, y + 13, 3, 3, hex("#d5dbe6"))
		c:rect(x + 27, y + 21, 5, 4, hex("#b56bff")):hline(x + 27, y + 22, 5, white)
	end
end

function goods.barber(c, x, y, w, left)
	if left then
		-- the striped pole
		c:on("color")
		c:rect(x + 13, y + 3, 8, 18, white)
		for py = y + 3, y + 20 do
			for px = x + 13, x + 20 do
				local k = ((py - y) + (px - x)) % 12
				if k < 4 then c:px(px, py, hex("#e83450")) elseif k >= 6 and k < 10 then c:px(px, py, hex("#3a76e8")) end
			end
		end
		c:on("shade"):vline(x + 19, y + 3, 18, S.black(0.2)):vline(x + 20, y + 3, 18, S.black(0.38))
		c:on("light"):vline(x + 15, y + 3, 18, S.white(0.45))
		c:on("color")
		for _, cap in ipairs({ y + 1, y + 21 }) do
			c:rect(x + 12, cap, 10, 2, hex("#d5dbe6")):hline(x + 12, cap + 1, 10, hex("#8a8ea8"))
		end
		c:rect(x + 15, y, 4, 1, hex("#d5dbe6")):rect(x + 13, y + 23, 8, 2, shelf_wood)
		for _, bx in ipairs({ 2, 25 }) do
			bottle(c, x + bx, y + 25, 11, hex(bx == 2 and "#48c8a8" or "#e87898"))
		end
	else
		-- scissors, a comb and a jar
		local steel, shine = hex("#d5dbe6"), hex("#ffffff")
		c:on("color")
		c:line(x + 11, y + 15, x + 25, y + 3, steel):line(x + 12, y + 16, x + 26, y + 4, hex("#9aa0b8"))
		c:line(x + 22, y + 15, x + 8, y + 3, steel):line(x + 21, y + 16, x + 7, y + 4, hex("#9aa0b8"))
		for _, cx in ipairs({ 9, 24 }) do
			c:disc(x + cx, y + 18, 4, steel)
			c:disc(x + cx, y + 18, 2, mix(hex("#241642"), hex("#5dffb0"), 0.4))
			c:px(x + cx - 3, y + 16, shine)
		end
		c:px(x + 16, y + 10, INK):px(x + 17, y + 10, S.gold)
		c:rect(x + 2, y + 22, 22, 2, hex("#e8782f"))
		for i = 0, 10 do c:px(x + 3 + i * 2, y + 24, hex("#e8782f")) end
		c:rect(x + 27, y + 15, 5, 10, hex("#7ab8ff")):hline(x + 27, y + 15, 5, white)
		for i = 0, 2 do c:line(x + 28 + i * 2 - (i % 2), y + 15, x + 27 + i * 3, y + 9, hex("#22202c")) end
	end
end

function goods.cars(c, x, y, w, left)
	c:on("color")
	-- the showroom floor and a spotlight
	c:rect(x, y + 21, 34, 4, hex("#5a3a4a")):hline(x, y + 21, 34, hex("#a86a5a"))
	c:on("light"):poly({ x + 14, y, x + 20, y, x + 31, y + 20, x + 3, y + 20 }, S.white(0.07))
	c:on("color")
	local glass = hex("#8fd8ee")
	if left then          -- a red wedge
		local body = hex("#e0182c")
		c:poly({ x + 1, y + 15, x + 3, y + 13, x + 11, y + 13, x + 15, y + 10, x + 21, y + 10, x + 26, y + 14,
			x + 32, y + 16, x + 33, y + 18, x + 33, y + 20, x + 1, y + 20 }, body)
		c:poly({ x + 15, y + 11, x + 21, y + 11, x + 24, y + 14, x + 12, y + 14 }, glass)
		c:vline(x + 18, y + 11, 3, dark(body, 0.2))
		c:hline(x + 2, y + 14, 9, light(body, 0.5)):hline(x + 25, y + 15, 7, light(body, 0.4))
		c:hline(x + 12, y + 16, 8, dark(body, 0.5)):hline(x + 13, y + 18, 8, dark(body, 0.5))
		c:hline(x + 1, y + 20, 33, hex("#2a1620"))
		c:px(x + 31, y + 18, hex("#fff4c8")):px(x + 32, y + 18, hex("#fff4c8"))
	else                  -- a blue saloon
		local body = hex("#33508e")
		c:poly({ x + 1, y + 14, x + 8, y + 13, x + 12, y + 8, x + 22, y + 8, x + 27, y + 13, x + 32, y + 14,
			x + 33, y + 16, x + 33, y + 20, x + 1, y + 20 }, body)
		c:poly({ x + 13, y + 9, x + 17, y + 9, x + 17, y + 13, x + 10, y + 13 }, glass)
		c:poly({ x + 18, y + 9, x + 21, y + 9, x + 25, y + 13, x + 18, y + 13 }, glass)
		c:hline(x + 2, y + 15, 31, light(body, 0.4)):hline(x + 1, y + 19, 33, hex("#1a2440"))
		c:hline(x + 3, y + 18, 29, hex("#d5dbe6"))
		c:px(x + 32, y + 16, hex("#fff4c8")):px(x + 1, y + 15, hex("#ff5a3c"))
	end
	for _, wx in ipairs({ 8, 26 }) do
		c:disc(x + wx, y + 20, 3, INK)
		c:disc(x + wx, y + 20, 1, hex("#d5dbe6"))
	end
	-- a price card on the windscreen
	c:rect(x + 3, y + 3, 9, 5, hex("#ffe45c")):hline(x + 4, y + 5, 7, hex("#8c1c24")):hline(x + 5, y + 6, 4, INK)
end

-- ------------------------------------------------------------------ houses

local function cross(c, cx, cy, open)
	local green = open and hex("#4dff7a") or hex("#56706a")
	c:on("outline"):rect(cx - 9, cy - 9, 18, 18, INK)
	c:on("color"):rect(cx - 8, cy - 8, 16, 16, hex("#10241c"))
	c:rect(cx - 3, cy - 7, 6, 14, green):rect(cx - 7, cy - 3, 14, 6, green)
	c:rect(cx - 1, cy - 5, 2, 10, light(green, 0.55)):rect(cx - 5, cy - 1, 10, 2, light(green, 0.55))
	c:hline(cx - 3, cy + 6, 6, dark(green, 0.3)):hline(cx - 7, cy + 2, 4, dark(green, 0.3)):hline(cx + 3, cy + 2, 4, dark(green, 0.3))
	c:px(cx - 8, cy - 8, hex("#8d86a8")):px(cx + 7, cy - 8, hex("#8d86a8")):px(cx - 8, cy + 7, hex("#8d86a8")):px(cx + 7, cy + 7, hex("#8d86a8"))
	if open then c:on("light"):frame(cx - 10, cy - 10, 20, 20, a(green, 0.25)) end
	c:on("color")
end

-- light of an open place spilling out of the windows
local function spill(c, x, w, color)
	c:on("light")
	c:hline(x + 2, -3, w - 4, a(color, 0.28))
	c:hline(x + 5, -2, w - 10, a(color, 0.16))
	c:on("color")
end

-- an old bill on a pier between windows and doors, rows -29..-14
local function poster(c, x, color)
	c:on("color"):rect(x, -29, 7, 11, color)
	c:hline(x + 1, -27, 5, S.cream):hline(x + 1, -23, 4, dark(color, 0.45)):hline(x + 1, -21, 5, dark(color, 0.45))
	c:px(x + 6, -19, dark(color, 0.5)):px(x + 5, -19, dark(color, 0.3))
	c:on("shade"):hline(x + 1, -18, 7, S.black(0.3))
	c:on("color")
end

local function place(data)
	local id, w, h = data.id, data.w, data.h
	S.house(id, w, data.fh, data.gy, 2, function(c, open)
		local base = hex(data.wall)
		local wall = open and base or mix(base, S.closed_wall, 0.7)
		local neon = hex(data.neon)
		local glow_neon = open and neon or S.grey_neon
		S.wall(c, w, h, wall, data.style)
		S.cornice(c, w, h, wall, data.cornice)
		S.windows(c, w, h, wall, data.index, open)
		S.fascia(c, 4, w - 8, wall)
		if id == "pharmacy" then cross(c, w // 2, -73, open) end
		local middle = w // 2
		if w < 100 then
			local stripes = (w - 8) // 10 * 10
			S.awning(c, middle - stripes // 2, stripes, glow_neon)
			local panes, door = { 7 }, w - 16
			if w >= 80 then panes, door = { 7, w - 33 }, middle end
			for i, px in ipairs(panes) do
				S.pane(c, px, -31, 26, 25, wall, neon, open)
				if open then
					goods[id](c, px, -31, 26, i == 1)
					S.glass(c, px, -31, 26, 25)
					spill(c, px, 26, neon)
				else
					S.shutter(c, px, -31, 26, 25)
				end
			end
			S.door(c, door, 18, wall, open and mix(hex("#2b1b4e"), neon, 0.62) or nil)
		else
			S.awning(c, middle - 50, 100, glow_neon)
			for _, side in ipairs({ -52, 18 }) do
				local px = middle + side
				S.pane(c, px, -31, 34, 25, wall, neon, open)
				if open then
					goods[id](c, px, -31, 34, side < 0)
					S.glass(c, px, -31, 34, 25)
					spill(c, px, 34, neon)
				else
					S.shutter(c, px, -31, 34, 25)
				end
			end
			S.door(c, middle, 24, wall, open and mix(hex("#2b1b4e"), neon, 0.62) or nil)
			if data.posters then
				poster(c, 1, hex(data.posters[1]))
				poster(c, w - 7, hex(data.posters[2]))
			end
		end
		-- the shadow of the awning on the wall
		c:on("shade"):hline(4, -33, w - 8, S.black(0.2))
		c:on("color")
		if data.extra then data.extra(c, w, h, wall) end
		S.plinth(c, w, wall)
		-- the door step cuts the plinth
		local door = (w < 80) and w - 16 or middle
		local half = (w < 100) and 10 or 13
		c:on("color"):hline(door - half, -2, half * 2, hex("#9a93b4")):hline(door - half, -1, half * 2, hex("#5c5678"))
	end)
end

place { id = "food", index = 1, w = 90, h = 98, fh = 102, gy = 102, wall = "#7a4a3a", style = "plain",
	neon = "#ff9f45", cornice = 1, extra = function(c, w, h) S.escape(c, w, h) end }

place { id = "bar", index = 3, w = 120, h = 78, fh = 85, gy = 82, wall = "#5a2f63", style = "brick",
	neon = "#ff3ea5", cornice = 2, posters = { "#33a8c8", "#d8703a" } }

place { id = "watch", index = 5, w = 120, h = 104, fh = 120, gy = 120, wall = "#2f4a6e", style = "tile",
	neon = "#33e1ff", cornice = 1, posters = { "#c84878", "#d8a830" }, extra = function(c, w, h) S.tank(c, h) end }

place { id = "cards", index = 7, w = 120, h = 68, fh = 72, gy = 72, wall = "#62583a", style = "plain",
	neon = "#ffd23f", cornice = 0, posters = { "#c0343e", "#3a7ac0" }, extra = function(c, w, h) S.units(c, w, h) end }

place { id = "pharmacy", index = 8, w = 60, h = 96, fh = 116, gy = 116, wall = "#47406e", style = "plain",
	neon = "#4dff7a", cornice = 1, extra = function(c, w, h) S.aerial(c, w, h) end }

place { id = "atelier", index = 9, w = 120, h = 88, fh = 92, gy = 92, wall = "#4a3470", style = "brick",
	neon = "#b56bff", cornice = 2, posters = { "#2f9e8a", "#c84878" }, extra = function(c, w, h) S.escape(c, w, h) end }

place { id = "barber", index = 11, w = 120, h = 76, fh = 96, gy = 96, wall = "#2f5e58", style = "tile",
	neon = "#5dffb0", cornice = 0, posters = { "#e07a2c", "#7a5ab0" }, extra = function(c, w, h) S.aerial(c, w, h) end }

place { id = "cars", index = 13, w = 120, h = 64, fh = 68, gy = 68, wall = "#353a52", style = "glass",
	neon = "#ff7a2f", cornice = 2, posters = { "#e0182c", "#ffc60a" },
	extra = function(c, w, h, wall)
		-- flags of a dealer along the roof edge
		local colors = { "#ff5a3c", "#ffd23f", "#33a8e8" }
		c:on("outline"):hline(2, -h + 1, w - 4, a(INK, 0.8))
		for i = 0, (w - 12) // 7 do
			local x = 4 + i * 7
			local col = hex(colors[i % 3 + 1])
			c:on("color"):hline(x, -h + 2, 5, col):hline(x + 1, -h + 3, 3, col):px(x + 2, -h + 4, dark(col, 0.2))
		end
	end }

A.done()
