-- The business cards (models of Balance.CARDS): the blank card of every model as it lies in
-- the shop (cards/<id>, 188x108 with its shadow; the game writes the name and the position on
-- it), a small one for the row of models and the hero's hand (cards/<id>_small, 44x25), and
-- the felt the shown one lies on (shops/showcase_card).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")

local W, H = 188, 108

local function hex(text) return A.hex("#" .. text) end

local ink = A.color("ink")
local gold = hex("c89018")
local gold_light = hex("f8dc70")
local silver = hex("b9c2d6")
local white = A.color("white")

-- a hollow rectangle inset from the edges of a card
local function inset(c, w, h, d, color) c:frame(d, d, w - 2 * d, h - 2 * d, color) end

local function diamond(c, x, y, r, color)
	for row = -r, r do
		local half = r - math.abs(row)
		c:rect(x - half, y + row, half * 2 + 1, 1, color)
	end
end

-- every design draws on a card of w x h; k is 1 for the big card and 0 for the small one
local DESIGNS = {
	card_plain = { stock = "dcdde0", draw = function(c, w, h, k)
		-- cheap office stock: grey specks
		local n = 0
		for i = 1, (k == 1 and 150 or 14) do
			n = (n * 37 + 11 + i * 53) % (w * h)
			c:px(n % w, n // w, hex("c2c3c9"))
		end
	end },
	card_cream = { stock = "f4e6c2", draw = function(c, w, h, k)
		local y = h - (k == 1 and 18 or 6)
		c:rect(k == 1 and 14 or 3, y, w - (k == 1 and 28 or 6), k == 1 and 2 or 1, hex("2f5a9e"))
		if k == 1 then c:rect(14, y + 4, w - 28, 1, hex("2f5a9e")) end
	end },
	card_blue = { stock = "d3e3f4", draw = function(c, w, h, k)
		local wide = k == 1 and 8 or 3
		c:rect(0, 0, wide, h, hex("23407a"))
		c:rect(wide, 0, k == 1 and 2 or 1, h, hex("e8a23a"))
	end },
	card_linen = { stock = "efe8d8", draw = function(c, w, h, k)
		for y = 1, h - 2, 3 do
			for x = (y % 2), w - 1, 2 do c:px(x, y, hex("e2d9c4")) end
		end
		inset(c, w, h, k == 1 and 6 or 2, hex("7a5a3a"))
		if k == 1 then inset(c, w, h, 9, hex("b89a74")) end
	end },
	card_stripe = { stock = "fdfaf4", draw = function(c, w, h, k)
		-- the diagonals of the eighties in the lower right corner
		local colors = { hex("ff3ea5"), hex("ff8a2a"), hex("ffd23f"), hex("2fc4d8") }
		local band = k == 1 and 7 or 2
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local d = (w - 1 - x) + (h - 1 - y)
				local reach = k == 1 and 58 or 17
				if d < reach then
					c:px(x, y, colors[(d // band) % #colors + 1])
				end
			end
		end
		c:rect(0, 0, w, k == 1 and 4 or 1, hex("2a2150"))
	end },
	card_ivory = { stock = "fff6df", draw = function(c, w, h, k)
		inset(c, w, h, k == 1 and 5 or 2, gold)
		if k == 1 then
			inset(c, w, h, 8, gold_light)
			for _, p in ipairs({ { 8, 8 }, { w - 9, 8 }, { 8, h - 9 }, { w - 9, h - 9 } }) do
				diamond(c, p[1], p[2], 4, gold)
				c:px(p[1], p[2] - 1, gold_light)
			end
		end
	end },
	card_navy = { stock = "1d2c5c", draw = function(c, w, h, k)
		inset(c, w, h, k == 1 and 6 or 2, silver)
		local x, y = w - (k == 1 and 24 or 8), k == 1 and 22 or 7
		diamond(c, x, y, k == 1 and 8 or 3, silver)
		diamond(c, x, y, k == 1 and 4 or 1, hex("1d2c5c"))
		c:rect(0, h - (k == 1 and 14 or 4), w, 1, hex("5a72b8"))
	end },
	card_black = { stock = "17141c", draw = function(c, w, h, k)
		inset(c, w, h, k == 1 and 5 or 2, gold)
		if k == 1 then
			inset(c, w, h, 7, hex("6a4a0c"))
			diamond(c, w - 24, 24, 9, gold)
			diamond(c, w - 24, 22, 4, gold_light)
			c:rect(14, h - 18, 60, 1, gold)
		else
			diamond(c, w - 8, 7, 3, gold)
		end
	end },
	card_marble = { stock = "e9ebee", draw = function(c, w, h, k)
		local veins = { { 0.02, 0.20, 0.28, 0.02 }, { 0.10, 1.00, 0.46, 0.76 }, { 0.46, 0.76, 0.62, 0.98 },
			{ 0.58, 0.00, 0.74, 0.20 }, { 0.74, 0.20, 1.00, 0.30 }, { 0.80, 1.00, 0.99, 0.66 },
			{ 0.00, 0.62, 0.12, 0.54 } }
		for i, v in ipairs(veins) do
			local x0, y0 = math.floor(v[1] * (w - 1)), math.floor(v[2] * (h - 1))
			local x1, y1 = math.floor(v[3] * (w - 1)), math.floor(v[4] * (h - 1))
			c:line(x0, y0, x1, y1, hex(i % 2 == 0 and "a9adb8" or "bfc3cc"))
			if k == 1 then c:line(x0 + 1, y0 + 1, x1 + 1, y1 + 1, hex("d3d6dc")) end
		end
		local arm = k == 1 and 16 or 5
		local thick = k == 1 and 3 or 1
		for _, p in ipairs({ { 0, 0, 1, 1 }, { w - 1, 0, -1, 1 }, { 0, h - 1, 1, -1 }, { w - 1, h - 1, -1, -1 } }) do
			for t = 0, thick - 1 do
				for s = 0, arm do
					c:px(p[1] + p[3] * s, p[2] + p[4] * t, gold)
					c:px(p[1] + p[3] * t, p[2] + p[4] * s, gold)
				end
			end
		end
	end },
	card_platinum = { stock = "d3d9e4", draw = function(c, w, h, k)
		-- brushed metal: bands of light across the card
		local bands = { { 0.00, "c3cad8" }, { 0.16, "dfe4ee" }, { 0.30, "f4f6fb" }, { 0.46, "d7dde8" },
			{ 0.68, "c9d0dd" }, { 0.84, "e6eaf3" } }
		for _, b in ipairs(bands) do
			c:rect(0, math.floor(b[1] * h), w, h - math.floor(b[1] * h), hex(b[2]))
		end
		if k == 1 then
			for y = 3, h - 4, 4 do c:rect(2, y, w - 4, 1, A.alpha(white, 70)) end
		end
		inset(c, w, h, k == 1 and 5 or 2, hex("6a7288"))
		inset(c, w, h, k == 1 and 6 or 3, white)
		local x, y = w - (k == 1 and 36 or 12), k == 1 and 14 or 5
		if k == 1 then
			-- a small crown
			c:poly({ x, y + 4, x + 5, y + 10, x + 11, y, x + 17, y + 10, x + 22, y + 4, x + 20, y + 18, x + 2, y + 18 },
				gold)
			c:rect(x + 2, y + 19, 18, 2, hex("8a620c"))
			c:rect(x + 4, y + 12, 3, 3, gold_light)
		else
			c:rect(x + 1, y + 2, 6, 3, gold)
			c:px(x + 1, y + 1, gold); c:px(x + 4, y, gold); c:px(x + 6, y + 1, gold)
		end
	end },
}

local ORDER = { "card_plain", "card_cream", "card_blue", "card_linen", "card_stripe", "card_ivory",
	"card_navy", "card_black", "card_marble", "card_platinum" }

for _, id in ipairs(ORDER) do
	local design = DESIGNS[id]
	A.sprite("cards/" .. id, { w = W + 6, h = H + 7 }, function(s)
		s:origin(0, 0)
		local c = s:canvas(1)
		c:on("shadow"):rect(5, 6, W, H, A.alpha(A.rgb(0, 0, 0), 105))
		local card = A.canvas(W, H)
		card:rect(0, 0, W, H, hex(design.stock))
		design.draw(card, W, H, 1)
		-- the edges of the stock
		card:rect(0, 0, W, 1, A.lighten(hex(design.stock), 0.45))
		card:rect(0, H - 1, W, 1, A.darken(hex(design.stock), 0.28))
		card:rect(W - 1, 1, 1, H - 1, A.darken(hex(design.stock), 0.18))
		c:on("color"):paste(card, 0, 0)
	end)
	A.sprite("cards/" .. id .. "_small", { w = 46, h = 27 }, function(s)
		s:origin(0, 0)
		local c = s:canvas(1)
		c:on("shadow"):rect(2, 2, 44, 25, A.alpha(A.rgb(0, 0, 0), 105))
		local card = A.canvas(44, 25)
		card:rect(0, 0, 44, 25, hex(design.stock))
		design.draw(card, 44, 25, 0)
		-- the lines of text
		local dark = (id == "card_navy" or id == "card_black")
		local letters = dark and (id == "card_black" and gold or silver) or hex("4a4458")
		card:rect(7, 8, 18, 2, letters)
		card:rect(7, 13, 12, 1, A.alpha(letters, 190))
		c:on("color"):paste(card, 0, 0)
	end)
end

A.sprite("shops/showcase_card", { w = 208, h = 168 }, function(s)
	local c = s:canvas(1)
	local felt = hex("1f4a40")
	c:on("color"):rect(0, 0, 208, 168, felt)
	for y = 3, 167, 6 do c:hline(0, y, 208, hex("24544a")) end
	c:on("light")
	for i, rx in ipairs({ 100, 78, 54 }) do
		c:ellipse(104, 88, rx, math.floor(rx * 0.62), A.alpha(hex("fff0c0"), 12 + i * 3))
	end
	-- the brass rail of the tray
	c:on("color"):rect(0, 158, 208, 10, hex("5a3a22"))
	c:rect(0, 158, 208, 2, hex("c89018"))
	c:rect(0, 160, 208, 1, hex("7a5410"))
	-- a pen in the corner
	c:poly({ 12, 150, 15, 147, 58, 132, 60, 137, 18, 153 }, hex("22222c"))
	c:poly({ 58, 132, 68, 130, 60, 137 }, hex("c89018"))
	c:line(18, 149, 54, 136, hex("6a6a80"))
end)

A.done()
