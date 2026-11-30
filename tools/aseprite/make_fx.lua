-- Small effects: things in the hero's hands, speech bubbles, flying papers, the little moving
-- parts on the furniture, sparks, smoke and confetti. Motion and fading are done by the game.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local I = dofile(here .. "lib/items.lua")(A)
local hex = A.hex
local WHITE = hex("#ffffff")
local FLOORS = { "1", "2", "3", "4", "5" }

-- the cup in the hero's hand: 6x7 body at the origin; frame 1 handle right, frame 2 left
I.piece("fx/cup", 14, 9, { frames = 2, origin = { 4, 1 }, groups = FLOORS }, function(c, frame, group)
	local f = A.floor(tonumber(group))
	local paper, mug = f("paper"), f("mug")
	local hx = frame == 1 and 7 or -3   -- left edge of the handle, relative to the body
	c:shift(4, 1, function()
		c:on("color"):rect(-1, -1, 8, 9, I.ink):rect(hx - 1, 1, 4, 5, I.ink)
		c:rect(hx, 2, 2, 3, paper):rect(0, 0, 6, 7, paper)
		c:px(frame == 1 and 7 or -2, 3, I.ink)
		c:rect(0, 2, 6, 2, mug)
		c:on("shade"):vline(5, 0, 7, A.darken(paper, 0.22)):hline(0, 6, 6, A.darken(paper, 0.22))
		c:vline(5, 2, 2, A.darken(mug, 0.3))
		c:on("light"):vline(0, 4, 2, WHITE):px(0, 2, A.lighten(mug, 0.35))
		c:on("color"):rect(1, 0, 4, 1, hex("#5a3418"))
		c:on("light"):px(2, 0, hex("#8a5a30"))
	end)
end)

-- a puff of steam over the cup (1x2) and over the coffee machine (2x2)
I.piece("fx/steam_cup", 1, 2, {}, function(c)
	c:on("color"):px(0, 0, A.alpha(WHITE, 0.75)):px(0, 1, WHITE)
end)
I.piece("fx/steam", 2, 2, {}, function(c)
	c:on("color"):rect(0, 0, 2, 2, WHITE):px(1, 0, A.alpha(WHITE, 0.55)):px(0, 1, A.alpha(hex("#dce4f4"), 0.85))
end)

-- the sheets that fly into the hands: 10x12 at the origin, ink around
I.piece("fx/grab_sheet", 12, 14, { origin = { 1, 1 }, groups = FLOORS }, function(c, _, group)
	local f = A.floor(tonumber(group))
	local paper, ink = f("paper"), f("paper_ink")
	c:on("color"):rect(0, 0, 12, 14, I.ink):rect(1, 1, 10, 12, paper)
	c:on("shade"):vline(10, 4, 9, A.darken(paper, 0.18)):hline(2, 12, 9, A.darken(paper, 0.18))
	for row = 0, 2 do c:hline(3, 3 + row * 3, 6 - row, ink) end
	c:on("color"):poly({ 8, 1, 11, 4, 8, 4 }, A.darken(paper, 0.25))
	c:on("outline"):px(9, 1, I.ink):px(10, 1, I.ink):px(10, 2, I.ink)
end)

-- a sheet sailing across the office: 10x12, turned and squashed by the game
I.piece("fx/paper_fly", 10, 12, { origin = { 5, 6 }, groups = FLOORS }, function(c, _, group)
	local f = A.floor(tonumber(group))
	local paper, ink = f("paper"), f("paper_ink")
	c:on("color"):rect(0, 0, 10, 12, hex("#1a1424")):rect(1, 1, 8, 10, paper)
	c:on("shade"):vline(8, 2, 9, A.darken(paper, 0.18)):hline(2, 10, 7, A.darken(paper, 0.18))
	c:on("light"):hline(1, 1, 7, A.lighten(paper, 0.6))
	for row = 0, 2 do c:on("shade"):hline(2, 3 + row * 3, 6 - row, ink) end
end)

-- the "taken" sign: a 7x7 plate with a plus
I.piece("fx/plus", 7, 7, { groups = FLOORS }, function(c, _, group)
	local warm = A.floor(tonumber(group))("window_warm")
	c:on("color"):rect(0, 0, 7, 7, I.ink)
	c:rect(1, 3, 5, 1, warm):rect(3, 1, 1, 5, warm)
	c:on("light"):px(3, 1, A.lighten(warm, 0.5)):px(1, 3, A.lighten(warm, 0.5)):px(3, 3, WHITE)
end)

-- the speech bubble of chatting colleagues: 16x9 at the origin, one of three dots hops
I.piece("fx/bubble", 18, 14, { frames = 3, origin = { 1, 1 } }, function(c, frame)
	local fill, dot = hex("#fdfbf2"), hex("#4a3a66")
	c:shift(1, 1, function()
		c:on("color")
		I.chamfer(c, -1, -1, 18, 11, hex("#17121f"), 2)
		I.chamfer(c, 0, 0, 16, 9, fill, 1)
		c:rect(2, 9, 3, 3, hex("#17121f")):rect(3, 9, 1, 2, fill):px(2, 9, fill):px(4, 9, hex("#17121f"))
		c:on("shade"):hline(5, 8, 10, hex("#d8d2e4")):vline(15, 2, 6, hex("#d8d2e4"))
		c:on("light"):hline(1, 0, 8, WHITE)
		for i = 0, 2 do
			local up = (frame - 1 == i) and 1 or 0
			c:on("color"):rect(3 + i * 4, 4 - up, 2, 2, dot)
			c:on("light"):px(3 + i * 4, 4 - up, hex("#7a66a8"))
		end
	end)
end)

-- bubbles of water: the big one of the cooler, the small ones of the aquarium
I.piece("fx/water_bubble", 3, 3, {}, function(c)
	c:on("color"):px(1, 0, A.alpha(WHITE, 0.8)):px(0, 1, A.alpha(WHITE, 0.8)):px(2, 1, A.alpha(hex("#bfe4ff"), 0.8))
	c:px(1, 2, A.alpha(hex("#bfe4ff"), 0.8)):px(1, 1, A.alpha(hex("#dff2ff"), 0.45)):px(0, 0, WHITE)
end)
I.piece("fx/water_dot", 1, 1, {}, function(c) c:on("color"):px(0, 0, A.alpha(WHITE, 0.9)) end)

-- the fish of the aquarium, 4x2; frame 1 swims right, frame 2 left
I.piece("fx/fish", 4, 2, { frames = 2, groups = FLOORS }, function(c, frame, group)
	local body = A.floor(tonumber(group))("food_b")
	c:on("color"):px(0, 0, A.darken(body, 0.25)):px(0, 1, A.darken(body, 0.25)):rect(1, 0, 3, 2, body)
	c:px(1, 1, A.clear)
	c:rect(1, 1, 3, 1, A.darken(body, 0.15))
	c:on("light"):px(2, 0, A.lighten(body, 0.4)):px(3, 0, hex("#17121f"))
	if frame == 2 then c:flip() end
end)

-- lamps of the server, the light of the vending machine, the cursor, the copier's lamp
I.piece("fx/server_lamp", 2, 1, {}, function(c)
	c:on("color"):px(0, 0, WHITE):px(1, 0, A.alpha(hex("#b8ffd8"), 0.85))
end)
I.piece("fx/vending_scan", 17, 1, {}, function(c)
	for x = 0, 16 do
		local edge = math.min(x, 16 - x)
		c:on("color"):px(x, 0, A.alpha(WHITE, edge < 3 and 0.1 + edge * 0.06 or 0.28))
	end
end)
I.piece("fx/cursor", 3, 2, { groups = FLOORS }, function(c, _, group)
	local color = A.floor(tonumber(group))("my_screen_text")
	c:on("color"):rect(0, 0, 3, 2, color)
	c:on("light"):hline(0, 0, 3, A.lighten(color, 0.35))
end)
I.piece("fx/copier_light", 2, 4, { groups = FLOORS }, function(c, _, group)
	local color = A.floor(tonumber(group))("screen_text")
	c:on("color"):rect(0, 0, 2, 4, color)
	c:on("light"):vline(0, 1, 2, A.lighten(color, 0.55)):px(1, 1, A.lighten(color, 0.3))
end)

-- sparks and scraps, painted white and tinted by the game: frame 1 a 3x3 piece, 2 a 4x2 one
I.piece("fx/spark", 4, 3, { frames = 2, tint = true }, function(c, frame)
	local grey, dim = hex("#d8d8d8"), hex("#b4b4b4")
	if frame == 1 then
		c:on("color"):rect(0, 0, 3, 3, grey)
		c:rect(0, 0, 2, 1, WHITE):px(0, 1, WHITE):px(1, 1, WHITE):px(2, 2, dim)
	else
		c:on("color"):rect(0, 0, 4, 2, grey)
		c:rect(0, 0, 3, 1, WHITE):px(3, 1, dim):px(2, 1, dim)
	end
end)

-- smoke of the worn first car: frame n is a puff 3+n pixels wide (4..14), the game fades it
I.piece("fx/smoke", 14, 14, { frames = 11, origin = { 0, 0 } }, function(c, frame)
	local size = frame + 3
	local grey = hex("#b3b3bf")
	c:on("color")
	I.chamfer(c, 0, 0, size, size, grey, math.max(1, size // 4))
	c:on("shade"):rect(size // 3, size - 1 - size // 5, size - size // 3 - 1, 1 + size // 8, hex("#8e8e9e"))
	c:on("light"):rect(1 + size // 6, 1 + size // 8, 1 + size // 4, 1 + size // 7, hex("#dcdce6"))
end)

-- confetti of the promotion, white and tinted: six turns of a 6x7 paper, widest first
I.piece("fx/confetti", 6, 7, { frames = 6, tint = true }, function(c, frame)
	local w = 7 - frame
	c:on("color"):rect(0, 0, w, 7, hex("#e4e4e4"))
	c:vline(0, 0, 7, WHITE):hline(0, 0, w, WHITE)
	if w > 1 then c:hline(0, 6, w, hex("#bcbcbc")):vline(w - 1, 1, 6, hex("#c8c8c8")) end
	if w > 3 then c:line(1, 4, w - 2, 2, WHITE) end
end)

A.done()
