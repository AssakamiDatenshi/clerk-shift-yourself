-- Things on the pavement: the street lamp, the traffic light in its three states, bin,
-- hydrant, mail box, telephone booth, newspaper box. The origin is the point the thing
-- stands on; the soft shadow round its foot is part of the picture.
-- Output: art_src/street/lamp, traffic_light_0..2, bin, hydrant, mailbox, booth, newsbox.
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")
local hex, mix, light, dark = A.hex, A.mix, A.lighten, A.darken
local a = A.alpha
local floor = math.floor

local INK = hex("#120c1a")
local function white(al) return A.rgb(255, 255, 255, floor(al * 255 + 0.5)) end
local function black(al) return A.rgb(8, 4, 20, floor(al * 255 + 0.5)) end

--- A prop w x h whose standing point is (w/2, ground); draw(c) works with (0,0) there.
--- radius: half the width of the soft shadow, 0 for none.
local function prop(name, w, h, ground, radius, draw)
	A.sprite("street/" .. name, { w = w, h = h }, function(s)
		s:origin(w // 2, ground)
		local c = s:canvas(1)
		c:shift(w // 2, ground, function()
			if radius > 0 then
				c:on("shadow")
				c:hline(-radius, -1, radius * 2, black(0.2))
				c:hline(-radius - 1, 0, radius * 2 + 2, black(0.3))
				c:hline(-radius + 1, 1, radius * 2 - 2, black(0.22))
				c:hline(-radius + 3, 2, radius * 2 - 6, black(0.1))
				c:on("color")
			end
			draw(c)
		end)
	end)
end

-- the lamp: a fluted iron post with a lantern at rows -57..-49
prop("lamp", 18, 60, 57, 7, function(c)
	local iron, lit = hex("#2a1e46"), hex("#5a4a86")
	c:on("color"):rect(-1, -49, 3, 46, iron):vline(0, -49, 46, lit):vline(1, -49, 46, dark(iron, 0.4))
	-- collars and the base
	for _, y in ipairs({ -40, -14 }) do c:hline(-2, y, 5, iron):hline(-2, y - 1, 3, lit) end
	c:rect(-2, -9, 5, 5, iron):vline(-1, -9, 5, lit)
	c:rect(-3, -4, 7, 4, iron):hline(-3, -4, 6, lit):hline(-3, -1, 7, dark(iron, 0.45))
	c:px(0, -7, hex("#8a78b8"))
	c:outline(INK)
	-- the lantern: a hood, glass and the bulb
	c:on("color"):rect(-5, -56, 11, 3, iron):hline(-5, -56, 11, lit):rect(-2, -57, 5, 1, iron)
	c:hline(-6, -53, 13, hex("#1c1232"))
	c:rect(-4, -52, 9, 3, hex("#fff0c0")):hline(-2, -52, 5, hex("#fffbe8")):hline(-4, -50, 9, hex("#ffd27a"))
	c:vline(-4, -52, 3, hex("#e8b45a")):vline(4, -52, 3, hex("#d89a48"))
	c:hline(-2, -49, 5, iron)
	c:on("outline"):hline(-2, -58, 5, INK):hline(-6, -57, 4, INK):hline(3, -57, 4, INK):vline(-7, -56, 4, INK):vline(7, -56, 4, INK)
		:vline(-6, -52, 3, a(INK, 0.5)):vline(6, -52, 3, a(INK, 0.5)):hline(-5, -49, 3, INK):hline(3, -49, 3, INK)
	c:on("light"):hline(-4, -48, 9, a(hex("#ffd98a"), 0.3)):hline(-2, -47, 5, a(hex("#ffd98a"), 0.16))
		:vline(-5, -52, 3, a(hex("#ffe9b0"), 0.55)):vline(5, -52, 3, a(hex("#ffe9b0"), 0.55))
	c:on("color")
end)

-- the traffic light: frame of the game 0 green, 1 yellow, 2 red
for state = 0, 2 do
	prop("traffic_light_" .. state, 8, 39, 39, 0, function(c)
		local iron = hex("#241a3c")
		c:on("color"):rect(-1, -21, 2, 21, iron):vline(-1, -21, 21, hex("#4a3c70"))
		c:hline(-2, -2, 4, iron):hline(-3, -1, 6, dark(iron, 0.3)):hline(-2, -21, 4, hex("#4a3c70"))
		c:rect(-4, -39, 8, 18, INK):rect(-3, -38, 6, 16, hex("#2c2440"))
		c:vline(-3, -38, 16, hex("#4a3e64")):hline(-3, -38, 6, hex("#5a4c78"))
		local colors = { hex("#ff3b3b"), hex("#ffd23f"), hex("#43ff7a") }
		for i = 1, 3 do
			local y = -37 + (i - 1) * 5
			local on = (i == 1 and state == 2) or (i == 2 and state == 1) or (i == 3 and state == 0)
			local col = on and colors[i] or mix(hex("#140e20"), colors[i], 0.22)
			c:on("color"):rect(-2, y, 4, 4, col)
			-- rounded lenses under little hoods
			for _, p in ipairs({ { -2, y }, { 1, y }, { -2, y + 3 }, { 1, y + 3 } }) do
				c:px(p[1], p[2], mix(col, INK, 0.55))
			end
			if on then
				c:px(-1, y + 1, light(col, 0.7)):px(0, y + 1, light(col, 0.35))
				c:on("light"):vline(-3, y + 1, 2, a(col, 0.55)):vline(2, y + 1, 2, a(col, 0.55))
			else
				c:px(-1, y + 1, light(col, 0.12))
			end
			c:on("color")
		end
	end)
end

prop("bin", 20, 19, 16, 8, function(c)
	local steel = hex("#4a6a5e")
	c:on("color"):poly({ -5, -13, 6, -13, 5, -1, -4, -1 }, steel)
	for x = -3, 3, 3 do c:vline(x, -11, 9, dark(steel, 0.4)):vline(x + 1, -11, 9, light(steel, 0.18)) end
	c:vline(-5, -12, 6, light(steel, 0.3)):vline(5, -12, 8, dark(steel, 0.3))
	c:hline(-4, -2, 9, dark(steel, 0.45)):hline(-5, -12, 11, dark(steel, 0.25))
	-- a dented lid with its handle and rubbish under it
	c:rect(-7, -15, 14, 2, light(steel, 0.12)):hline(-5, -16, 10, light(steel, 0.32)):hline(-7, -14, 14, dark(steel, 0.2))
	c:hline(-2, -16, 4, light(steel, 0.5)):px(3, -13, hex("#f4f0e0")):px(4, -13, hex("#d8d0b8")):px(4, -12, hex("#b8a888"))
	c:outline(INK)
end)

prop("hydrant", 20, 15, 12, 6, function(c)
	local red = hex("#d8382f")
	c:on("color"):rect(-3, -9, 6, 8, red):rect(-2, -11, 4, 2, red):px(-1, -12, light(red, 0.3)):px(0, -12, red)
	c:vline(-3, -9, 8, light(red, 0.14)):vline(-2, -10, 8, hex("#ff8a70")):vline(1, -10, 9, dark(red, 0.2)):vline(2, -9, 8, dark(red, 0.35))
	c:rect(-5, -7, 2, 3, red):px(-5, -7, hex("#ff8a70")):rect(3, -7, 2, 3, dark(red, 0.25))
	c:px(-4, -6, hex("#d5dbe6")):px(3, -6, hex("#8a8ea8"))
	c:hline(-3, -9, 6, dark(red, 0.4)):rect(-4, -2, 8, 2, dark(red, 0.2)):hline(-4, -2, 6, red)
	c:disc(0, -6, 1, hex("#e8b040")):px(0, -6, hex("#8a5a18"))
	c:outline(INK)
end)

prop("mailbox", 20, 22, 19, 8, function(c)
	local blue = hex("#2f58c0")
	c:on("color"):rect(-6, -16, 12, 13, blue):hline(-5, -18, 10, light(blue, 0.3)):hline(-6, -17, 12, light(blue, 0.18))
	c:vline(-6, -16, 13, light(blue, 0.16)):vline(4, -16, 13, dark(blue, 0.2)):vline(5, -16, 13, dark(blue, 0.35))
	c:hline(-6, -4, 12, dark(blue, 0.45))
	-- the flap, an envelope badge and rivets
	c:rect(-4, -15, 8, 3, dark(blue, 0.2)):hline(-4, -14, 8, INK):hline(-4, -15, 8, light(blue, 0.35))
	c:rect(-3, -10, 7, 5, hex("#f4f0e0")):line(-3, -10, 0, -8, hex("#8a8ea8")):line(3, -10, 0, -8, hex("#8a8ea8"))
	c:hline(-3, -6, 7, hex("#c8c0a8")):px(0, -8, hex("#d8382f"))
	c:px(-5, -16, hex("#a8c0ff")):px(4, -5, hex("#a8c0ff")):px(-5, -5, hex("#a8c0ff"))
	for _, x in ipairs({ -5, 3 }) do c:rect(x, -3, 2, 3, hex("#1c2c64")):px(x, -3, blue) end
	c:outline(INK)
end)

prop("booth", 20, 43, 40, 9, function(c)
	local red = hex("#d8382f")
	c:on("color"):rect(-9, -39, 18, 39, red)
	c:vline(-9, -39, 39, light(red, 0.25)):vline(8, -39, 39, dark(red, 0.4))
	-- the roof with a lit panel and the sign of a receiver
	c:hline(-8, -39, 16, light(red, 0.45)):rect(-8, -37, 16, 3, hex("#fff0c8")):hline(-8, -34, 16, dark(red, 0.35))
	c:hline(-4, -36, 8, hex("#22202c")):px(-4, -35, hex("#22202c")):px(-3, -35, hex("#22202c")):px(2, -35, hex("#22202c")):px(3, -35, hex("#22202c"))
	-- glass panes
	local glass = hex("#3f6c80")
	c:rect(-7, -32, 14, 28, glass)
	for y = -32, -27 do c:hline(-7, y, 14, hex("#5a92a4")) end
	for y = -11, -5 do c:hline(-7, y, 14, hex("#2c4c60")) end
	-- the telephone with its handset and cord inside
	c:rect(1, -25, 5, 9, hex("#22202c")):hline(2, -23, 3, hex("#9aa0b8")):px(2, -21, hex("#d5dbe6")):px(4, -21, hex("#d5dbe6"))
	c:px(2, -19, hex("#d5dbe6")):px(4, -19, hex("#d5dbe6")):vline(0, -24, 6, hex("#17121f")):line(0, -18, 3, -14, hex("#17121f"))
	c:hline(1, -15, 5, hex("#8a7a58"))
	-- the glazing bars and the door handle
	c:vline(-2, -32, 28, red):vline(-1, -32, 28, dark(red, 0.25))
	for _, y in ipairs({ -23, -13 }) do c:hline(-7, y, 5, red):px(7, y, red) end
	c:hline(-7, -4, 14, red):rect(-8, -3, 16, 3, dark(red, 0.2)):hline(-8, -3, 16, light(red, 0.12))
	c:vline(-3, -19, 4, hex("#ffd23f"))
	c:on("light")
	for i = 0, 16 do c:px(-3 - i // 3, -31 + i, white(0.22)) c:px(-4 - i // 3, -31 + i, white(0.12)) end
	c:hline(-7, -33, 14, a(hex("#fff0c8"), 0.3)):on("color")
	c:outline(INK)
	c:on("outline"):frame(-8, -33, 16, 30, a(INK, 0.75)):on("color")
end)

prop("newsbox", 20, 19, 16, 8, function(c)
	local ochre = hex("#e0a030")
	c:on("color"):rect(-5, -15, 10, 12, ochre):hline(-5, -15, 10, light(ochre, 0.4)):vline(-5, -15, 12, light(ochre, 0.2))
	c:vline(4, -15, 12, dark(ochre, 0.3)):hline(-5, -4, 10, dark(ochre, 0.4))
	-- the window with a front page
	c:rect(-4, -13, 8, 6, hex("#f4f0e0")):hline(-3, -12, 6, INK):hline(-3, -10, 3, hex("#8a8494")):hline(-3, -9, 3, hex("#8a8494"))
	c:rect(1, -10, 2, 2, hex("#4a6a8a")):hline(-4, -8, 8, hex("#c8c0b0"))
	c:hline(-2, -6, 4, dark(ochre, 0.45)):px(3, -6, hex("#d5dbe6"))
	c:vline(-4, -3, 3, hex("#5a4020")):vline(3, -3, 3, hex("#5a4020"))
	c:on("light"):line(1, -13, -2, -9, white(0.45)):on("color")
	c:outline(INK)
end)

A.done()
