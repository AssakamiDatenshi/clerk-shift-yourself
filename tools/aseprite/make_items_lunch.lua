-- The canteen: the dishes (32x32, centre of the frame = the point they stand around), the
-- counter of the mini-game (shelves, belt, tray, order cells) and the bar and arrow of the line.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local I = dofile(here .. "lib/items.lua")(A)
local hex = A.hex

local PLATE, PLATE_SHADE, PLATE_DARK = hex("#f4f1e4"), hex("#d2cdbd"), hex("#a8a396")
local RIM = hex("#5a86c8")
local STEAM = hex("#cfd6e6")

local function plate(c)
	c:on("color"):ellipse(16, 20, 14, 5, PLATE)
	c:rect(9, 24, 14, 2, PLATE_DARK)
	c:on("shade"):hline(4, 21, 24, PLATE_SHADE):hline(6, 22, 20, PLATE_SHADE):hline(8, 23, 16, PLATE_SHADE)
	c:hline(7, 20, 18, RIM)
	c:on("light"):hline(8, 15, 10, hex("#ffffff")):hline(4, 18, 3, hex("#ffffff"))
end

local function steam(c, x, y)
	c:on("light")
	for i, step in ipairs({ { 0, 0 }, { 1, -1 }, { 1, -2 }, { 0, -3 }, { 0, -4 } }) do
		c:px(x + step[1], y + step[2], i > 3 and A.alpha(STEAM, 0.55) or STEAM)
	end
	c:on("color")
end

local dishes = {}

function dishes.soup(c)
	local bowl = hex("#5a86c8")
	c:on("color"):poly({ 3, 14, 29, 14, 27, 20, 23, 23, 9, 23, 5, 20 }, bowl)
	c:rect(10, 23, 12, 2, hex("#3f629c"))
	c:on("shade"):poly({ 22, 15, 29, 15, 27, 20, 23, 23, 18, 23, 24, 19 }, hex("#3f629c"))
	c:on("light"):vline(5, 15, 4, hex("#9cc0f0")):px(6, 19, hex("#9cc0f0"))
	c:hline(8, 19, 14, hex("#f4f1e4")):px(10, 20, hex("#f4f1e4")):px(15, 20, hex("#f4f1e4")):px(20, 20, hex("#f4f1e4"))
	c:on("color"):ellipse(16, 14, 13, 3, hex("#f4f1e4"))
	c:ellipse(16, 14, 11, 2, hex("#e8863a"))
	c:on("shade"):hline(8, 12, 15, hex("#b85a24"))
	c:on("light"):rect(10, 13, 4, 2, hex("#f6d35a")):rect(19, 13, 3, 2, hex("#5fae4a")):px(16, 15, hex("#fbeeb4"))
	c:px(7, 14, hex("#ffb264")):px(8, 14, hex("#ffb264")):px(23, 14, hex("#d02838"))
	c:outline(I.ink)
	-- the spoon
	c:on("color"):line(23, 12, 28, 7, hex("#c9d1de")):line(24, 12, 29, 7, hex("#8a92a4"))
	steam(c, 12, 9)
	steam(c, 18, 10)
end

function dishes.cutlet(c)
	plate(c)
	c:on("color"):ellipse(11, 17, 6, 4, hex("#8a4f28"))
	c:on("shade"):hline(6, 18, 10, hex("#5c3018")):hline(7, 19, 8, hex("#5c3018"))
	c:on("light"):hline(8, 14, 5, hex("#b8773f")):px(7, 15, hex("#b8773f")):px(12, 16, hex("#c98a50")):px(9, 17, hex("#5c3018"))
	c:px(14, 15, hex("#b8773f"))
	-- mashed potatoes with a pat of butter
	c:on("color"):poly({ 17, 20, 18, 16, 21, 13, 25, 14, 28, 18, 27, 20 }, hex("#f2dc8a"))
	c:on("shade"):poly({ 23, 20, 26, 17, 28, 18, 27, 20 }, hex("#cfae55"))
	c:on("light"):hline(20, 14, 4, hex("#fbeeb4")):px(19, 16, hex("#fbeeb4")):rect(22, 15, 3, 2, hex("#ffd23f"))
	c:px(16, 21, hex("#3f8a3a")):px(17, 20, hex("#5fae4a")):px(15, 21, hex("#5fae4a"))
	c:outline(I.ink)
end

function dishes.steak(c)
	plate(c)
	c:on("color"):poly({ 6, 17, 8, 13, 13, 11, 21, 11, 25, 14, 25, 18, 21, 20, 9, 20 }, hex("#8a3226"))
	c:on("shade"):poly({ 6, 17, 10, 19, 21, 19, 25, 16, 25, 18, 21, 20, 9, 20 }, hex("#5a1c14"))
	c:on("light"):hline(10, 12, 9, hex("#b8584a")):px(9, 13, hex("#b8584a"))
	for i = 0, 2 do c:on("shade"):line(10 + i * 5, 13, 13 + i * 5, 18, hex("#3c140f")) end
	c:on("light"):rect(22, 14, 2, 3, hex("#f0e6d8")):px(23, 17, hex("#c9bba8"))
	-- a sprig of dill and a slice of tomato
	c:on("color"):disc(6, 20, 2, hex("#e0443a"))
	c:on("light"):px(5, 19, hex("#ff8a70")):px(6, 20, hex("#fbeeb4"))
	c:px(24, 20, hex("#5fae4a")):px(25, 19, hex("#86cc5a")):px(26, 20, hex("#3f8a3a")):px(26, 18, hex("#5fae4a"))
	c:outline(I.ink)
end

function dishes.salad(c)
	local bowl = hex("#f4f1e4")
	c:on("color"):disc(9, 14, 4, hex("#5fae4a")):disc(15, 11, 5, hex("#86cc5a")):disc(22, 13, 5, hex("#3f8a3a"))
	c:disc(19, 15, 3, hex("#5fae4a"))
	c:on("light"):px(13, 8, hex("#c4ee8a")):px(14, 7, hex("#c4ee8a")):px(15, 8, hex("#c4ee8a")):px(7, 12, hex("#a0e070"))
	c:px(23, 10, hex("#6cc05a")):px(10, 13, hex("#a0e070"))
	c:on("color"):disc(13, 14, 2, hex("#e0443a")):disc(21, 14, 1, hex("#e0443a")):rect(16, 14, 3, 2, hex("#f6e27a"))
	c:on("light"):px(12, 13, hex("#ff9a80")):px(21, 13, hex("#ff9a80"))
	c:on("color"):poly({ 3, 16, 29, 16, 27, 21, 22, 25, 10, 25, 5, 21 }, bowl)
	c:on("shade"):poly({ 23, 17, 29, 17, 27, 21, 22, 25, 18, 25, 25, 20 }, PLATE_DARK)
	c:hline(10, 24, 12, PLATE_SHADE)
	c:hline(6, 19, 20, hex("#2fae74"))
	c:on("light"):hline(4, 16, 18, hex("#ffffff")):px(5, 18, hex("#ffffff"))
	c:outline(I.ink)
end

function dishes.cake(c)
	c:on("color"):ellipse(16, 24, 14, 3, PLATE)
	c:on("shade"):hline(5, 25, 22, PLATE_DARK)
	-- a slice: sponge, jam, cream
	c:on("color"):rect(6, 14, 20, 10, hex("#e8a0b4"))
	c:rect(6, 17, 20, 2, hex("#f6d08a")):rect(6, 19, 20, 1, hex("#8a1c34")):rect(6, 22, 20, 2, hex("#c8802c"))
	c:on("shade"):rect(21, 14, 5, 3, hex("#c47a92")):rect(21, 17, 5, 2, hex("#cfa866")):rect(21, 20, 5, 2, hex("#c47a92"))
	c:on("color"):poly({ 6, 14, 10, 10, 26, 10, 26, 14 }, hex("#fbe4ec"))
	c:on("shade"):hline(7, 13, 19, hex("#f0c4d4"))
	c:px(8, 15, hex("#fbe4ec")):px(13, 14, hex("#fbe4ec")):px(13, 15, hex("#fbe4ec")):px(19, 14, hex("#fbe4ec"))
	c:on("light"):hline(11, 10, 12, hex("#ffffff"))
	c:on("color"):disc(16, 8, 3, hex("#d02838"))
	c:on("shade"):px(18, 9, hex("#80101c")):px(17, 10, hex("#80101c")):px(18, 8, hex("#80101c"))
	c:on("light"):px(15, 6, hex("#ff9a9a")):px(14, 7, hex("#ff9a9a"))
	c:on("color"):line(17, 4, 19, 3, hex("#5fae4a")):px(17, 5, hex("#3f8a3a"))
	c:outline(I.ink)
end

function dishes.compote(c)
	local glass = hex("#bcd8e8")
	c:on("color"):poly({ 8, 6, 24, 6, 22, 26, 10, 26 }, glass)
	c:poly({ 9, 11, 23, 11, 21, 25, 11, 25 }, hex("#c43a5a"))
	c:on("shade"):poly({ 19, 11, 23, 11, 21, 25, 18, 25 }, hex("#8a1c34"))
	c:hline(9, 11, 14, hex("#e88aa0")):hline(11, 24, 10, hex("#8a1c34"))
	c:on("color"):disc(13, 19, 2, hex("#8a1c34")):disc(18, 22, 2, hex("#f0a040")):disc(17, 15, 1, hex("#f0c050"))
	c:on("light"):px(12, 18, hex("#d8607a")):px(17, 21, hex("#ffd080"))
	c:hline(9, 7, 14, hex("#eef8ff")):vline(10, 8, 14, hex("#f4b0c0")):vline(10, 8, 3, hex("#ffffff"))
	c:hline(8, 6, 16, hex("#ffffff"))
	c:on("color"):line(19, 10, 24, 2, hex("#ffd23f")):line(20, 10, 25, 2, hex("#c89018"))
	c:outline(I.ink)
end

function dishes.tea(c)
	local cup = hex("#e8ecf4")
	c:on("color"):ellipse(15, 25, 13, 3, PLATE)
	c:on("shade"):hline(5, 26, 20, PLATE_DARK)
	-- handle
	c:on("color"):rect(23, 15, 5, 2, cup):rect(26, 16, 2, 6, cup):rect(22, 20, 5, 2, cup)
	c:on("shade"):vline(27, 17, 4, hex("#aab2c4"))
	c:on("color"):poly({ 7, 13, 23, 13, 22, 22, 19, 24, 11, 24, 8, 22 }, cup)
	c:on("shade"):poly({ 18, 14, 23, 14, 22, 22, 19, 24, 16, 24, 20, 21 }, hex("#aab2c4"))
	c:hline(8, 18, 15, RIM):hline(8, 19, 15, hex("#3f629c"))
	c:on("light"):vline(8, 14, 7, hex("#ffffff"))
	c:on("color"):ellipse(15, 13, 8, 2, cup):ellipse(15, 13, 6, 1, hex("#a8602c"))
	c:on("light"):hline(11, 12, 5, hex("#d89050"))
	-- the label of the tea bag
	c:on("color"):line(10, 13, 7, 17, hex("#f4f1e4")):rect(4, 17, 3, 4, hex("#ffd23f"))
	c:outline(I.ink)
	steam(c, 12, 9)
	steam(c, 17, 8)
end

function dishes.bun(c)
	plate(c)
	local crust = hex("#c8802c")
	c:on("color"):poly({ 5, 21, 5, 17, 8, 13, 12, 11, 20, 11, 24, 13, 27, 17, 27, 21, 23, 23, 9, 23 }, crust)
	c:on("shade"):poly({ 5, 20, 27, 20, 27, 21, 23, 23, 9, 23, 5, 21 }, hex("#8a5420"))
	c:poly({ 22, 14, 27, 17, 27, 20, 21, 20 }, hex("#a4661f"))
	c:on("light"):hline(11, 12, 9, hex("#f0b458")):hline(9, 13, 6, hex("#f0b458")):px(8, 15, hex("#f0b458"))
	c:px(12, 13, hex("#ffd890")):px(13, 12, hex("#ffd890"))
	-- the cut crust and sugar
	for i, spot in ipairs({ { 10, 15 }, { 15, 14 }, { 20, 16 }, { 13, 17 }, { 18, 18 } }) do
		c:on("light"):px(spot[1], spot[2], hex("#fbeeb4")):px(spot[1] + 1, spot[2], i % 2 == 0 and hex("#fbeeb4") or hex("#ffd890"))
	end
	c:on("shade"):line(9, 19, 12, 17, hex("#8a5420")):line(23, 19, 21, 17, hex("#8a5420"))
	c:outline(I.ink)
end

for name, draw in pairs(dishes) do
	I.piece("lunch/dish_" .. name, 32, 32, {}, function(c) draw(c) end)
end

-- a shelf of the counter, 356x36 at (62, y-20): frame 1 idle, frame 2 the shelf with the tray
I.piece("lunch/shelf", 356, 36, { frames = 2 }, function(c, frame)
	local wall = frame == 2 and hex("#1f1a2e") or hex("#171424")
	c:on("color"):rect(0, 0, 356, 36, wall)
	-- tiled splashback
	c:on("shade")
	local line = A.lighten(wall, 0.07)
	for y = 6, 22, 8 do c:hline(0, y, 356, line) end
	for x = 0, 355, 16 do
		for y = 0, 29 do
			local row = (y + 2) // 8
			c:px((x + (row % 2) * 8) % 356, y, line)
		end
	end
	c:hline(0, 0, 356, A.darken(wall, 0.45)):hline(0, 1, 356, A.darken(wall, 0.2))
	-- the steel rail the dishes stand on
	c:on("color"):rect(0, 30, 356, 6, hex("#7c8494"))
	c:on("light"):hline(0, 30, 356, hex("#e6ecf5")):hline(0, 31, 356, hex("#c9d1de"))
	c:on("shade"):hline(0, 29, 356, A.darken(wall, 0.4))
	c:hline(0, 35, 356, hex("#3a4050")):hline(0, 34, 356, hex("#5a6272"))
	if frame == 2 then c:on("light"):hline(0, 28, 356, hex("#4a3a66")) end
	for _, x in ipairs({ 2, 352 }) do I.screw(c, x, 32, hex("#9aa4b8")) end
end)

-- a groove of the running belt (2x3)
I.piece("lunch/belt", 2, 3, {}, function(c)
	c:on("color"):rect(0, 0, 2, 3, hex("#4a5060"))
	c:on("light"):vline(0, 0, 3, hex("#353a48"))
end)

-- the tray: 38x5 with a frame of ink, origin = the left end of its top on the counter
I.piece("lunch/tray", 40, 7, { origin = { 20, 1 } }, function(c)
	I.block(c, 0, 0, 40, 7, hex("#a85a32"), { cut = 2, lo = 2 })
	c:on("light"):hline(3, 1, 34, hex("#e0915c")):hline(6, 3, 8, hex("#c87848")):hline(22, 3, 11, hex("#c87848"))
	c:px(2, 3, hex("#3c1c10")):px(3, 3, hex("#3c1c10")):px(36, 3, hex("#3c1c10")):px(37, 3, hex("#3c1c10"))
end)

-- a cell of the order along the top: frame 1 waiting, 2 on the tray
I.piece("lunch/order_cell", 24, 22, { frames = 2, patch = 4 }, function(c, frame)
	local base = frame == 2 and hex("#1d4a2e") or hex("#333347")
	I.block(c, 0, 0, 24, 22, base, { cut = 2, ink = frame == 2 and hex("#7dff9a") or hex("#100c1a") })
	c:on("light"):px(2, 2, A.lighten(base, 0.4)):px(21, 19, A.darken(base, 0.4))
end)

-- the line at the counter: the bar over the colleague being served and the arrow by the hero
I.piece("lunch/queue_bar", 26, 6, { origin = { 13, 3 } }, function(c)
	c:on("color"):rect(0, 0, 26, 6, hex("#0d0814"))
	c:rect(1, 1, 24, 4, hex("#333347"))
	c:on("shade"):hline(1, 1, 24, hex("#23232f"))
end)

I.piece("lunch/queue_fill", 8, 4, { patch = 1 }, function(c)
	c:on("color"):rect(0, 0, 8, 4, hex("#ffd04d"))
	c:on("light"):hline(0, 0, 8, hex("#fff0a8"))
	c:on("shade"):hline(0, 3, 8, hex("#c8901c"))
end)

-- the arrow beside the hero, tip at the origin
I.piece("lunch/queue_arrow", 16, 20, { origin = { 13, 10 } }, function(c)
	c:on("color"):poly({ 3, 3, 13, 10, 3, 17 }, hex("#ffd04d"))
	c:on("shade"):poly({ 3, 12, 11, 11, 3, 17 }, hex("#c8901c"))
	c:on("light"):vline(3, 4, 6, hex("#fff0a8")):line(4, 4, 8, 7, hex("#fff0a8"))
	c:outline(I.ink, { diagonal = true })
	c:outline(I.ink)
end)

A.done()
