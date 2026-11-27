-- The interface kit: windows, plates, buttons, markers, bars, key caps, title stripes,
-- chamfered rectangles (nine-patches of assets/sprites/ui, see scripts/ui_theme.gd).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local INK = A.color("ui_outline")
local WHITE = A.color("pure_white")

local function themed(name, w, h, draw)
	A.sprite("ui/" .. name, { w = w, h = h, groups = U.themes }, function(s)
		for _, theme in ipairs(U.themes) do
			draw(s, s:canvas { group = theme }, U.colors(theme))
		end
	end)
end

local function single(name, w, h, draw, frames)
	A.sprite("ui/" .. name, { w = w, h = h, frames = frames }, draw)
end

-- ---------------------------------------------------------------- windows

-- the body: background, a bevel inside the frame and the sparks of the corners
themed("window", 24, 24, function(s, c, p)
	s:patch(7, 7, 7, 7)
	c:rect(3, 3, 18, 18, p.bg)
	c:hline(3, 3, 18, A.lighten(p.bg, 0.14))
	c:vline(3, 4, 16, A.lighten(p.bg, 0.06))
	c:vline(20, 4, 16, A.darken(p.bg, 0.14))
	c:hline(3, 20, 18, A.darken(p.bg, 0.28))
	local spark = p.accent2
	local faint = A.mix(p.bg, spark, 0.45)
	for _, corner in ipairs({ { 4, 4, 1, 1 }, { 19, 4, -1, 1 }, { 4, 19, 1, -1 }, { 19, 19, -1, -1 } }) do
		local x, y, dx, dy = table.unpack(corner)
		c:px(x, y, A.lighten(spark, 0.55))
		c:px(x + dx, y, spark)
		c:px(x, y + dy, spark)
		c:px(x + dx, y + dy, A.darken(spark, 0.2))
		c:px(x + 2 * dx, y, faint)
		c:px(x, y + 2 * dy, faint)
	end
end)

-- the frame, white: the dark edge stays dark under any tint, the two rows make a bevel
single("window_frame", 24, 24, function(s)
	s:patch(7, 7, 7, 7)
	s:tint()
	local c = s:canvas(1)
	U.ring(c, 0, 0, 24, 24, 3, 1, 1, 22, 22, 2, function() return INK end)
	U.ring(c, 1, 1, 22, 22, 2, 3, 3, 18, 18, 0, function(x, y, side)
		local outer = x == 1 or y == 1 or x == 22 or y == 22
		if side == "top" or side == "left" then return U.grey(outer and 1.0 or 0.84) end
		return U.grey(outer and 0.8 or 0.64)
	end)
end)

single("window_shadow", 12, 12, function(s)
	s:patch(4, 4, 4, 4)
	U.chamfer(s:canvas(1), 0, 0, 12, 12, U.black(0.4), 3)
end)

-- ---------------------------------------------------------------- plates

themed("plate", 16, 16, function(s, c, p)
	s:patch(3, 3, 3, 3)
	c:rect(2, 2, 12, 12, p.bg2)
	c:hline(2, 2, 12, A.lighten(p.bg2, 0.09))
	c:hline(2, 13, 12, A.darken(p.bg2, 0.3))
end)

-- a white body, tinted by the fill the game asks for
single("plate_fill", 16, 16, function(s)
	s:patch(3, 3, 3, 3)
	s:tint()
	local c = s:canvas(1)
	c:rect(2, 2, 12, 12, U.grey(1.0))
	c:hline(2, 13, 12, U.grey(0.78))
end)

single("plate_edge", 16, 16, function(s)
	s:patch(3, 3, 3, 3)
	s:tint()
	local c = s:canvas(1)
	U.ring(c, 0, 0, 16, 16, 2, 1, 1, 14, 14, 1, function() return INK end)
	U.ring(c, 1, 1, 14, 14, 1, 2, 2, 12, 12, 0, function(_, _, side)
		return U.grey((side == "top" or side == "left") and 1.0 or 0.8)
	end)
end)

-- ---------------------------------------------------------------- the lit line of a menu

themed("button", 16, 15, function(s, c, p)
	s:patch(3, 4, 3, 4)
	local inside = A.darken(p.accent, 0.68)
	U.chamfer(c, 0, 0, 16, 15, p.accent, 2)
	c:hline(2, 0, 12, A.lighten(p.accent, 0.35))
	c:hline(2, 14, 12, A.darken(p.accent, 0.3))
	c:px(15, 12, A.darken(p.accent, 0.3))
	c:px(14, 13, A.darken(p.accent, 0.3))
	U.chamfer(c, 1, 1, 14, 13, inside, 1)
	c:hline(2, 1, 12, A.mix(inside, WHITE, 0.16))
	c:hline(1, 2, 14, A.mix(inside, WHITE, 0.07))
	c:hline(1, 12, 14, A.darken(inside, 0.14))
	c:hline(2, 13, 12, A.darken(inside, 0.28))
end)

-- the triangle beside it: frame 1 points right, frame 2 left
A.sprite("ui/marker", { w = 4, h = 7, frames = 2, groups = U.themes }, function(s)
	for _, theme in ipairs(U.themes) do
		local a = A.ui(theme, "accent")
		for frame = 1, 2 do
			local c = s:canvas { group = theme, frame = frame }
			for i = 0, 3 do
				local x = frame == 1 and i or 3 - i
				for y = i, 6 - i do
					local color = a
					if y == i then color = A.lighten(a, 0.5)
					elseif y == 6 - i then color = A.darken(a, 0.28) end
					c:px(x, y, color)
				end
			end
		end
	end
end)

-- ---------------------------------------------------------------- bars

-- the socket, one pixel round the bar
single("bar_back", 8, 8, function(s)
	s:patch(1, 2, 1, 1)
	local c = s:canvas(1)
	c:rect(0, 0, 8, 8, INK)
	c:rect(1, 1, 6, 6, A.hex("#2a2740"))
	c:hline(1, 1, 6, A.hex("#1c1a2d"))
end)

single("bar_fill", 4, 4, function(s)
	s:patch(1, 1, 1, 1)
	s:tint()
	s:canvas(1):rect(0, 0, 4, 4, WHITE)
end)

-- the light on the liquid: laid over bar_fill without a tint
single("bar_shine", 4, 4, function(s)
	s:patch(0, 1, 0, 1)
	local c = s:canvas(1)
	c:hline(0, 0, 4, A.rgb(255, 255, 255, 128))
	c:hline(0, 3, 4, U.black(0.35))
end)

-- ---------------------------------------------------------------- a key of the keyboard

single("key_cap", 13, 13, function(s)
	s:patch(4, 4, 4, 4)
	local c = s:canvas(1)
	U.chamfer(c, 0, 0, 13, 13, INK, 1)
	c:rect(1, 1, 11, 11, A.hex("#d9d4ea"))
	c:hline(1, 1, 11, A.hex("#f6f3ff"))
	c:vline(1, 2, 8, A.hex("#eae6f8"))
	c:vline(11, 2, 8, A.hex("#bcb5d6"))
	c:hline(1, 10, 11, A.hex("#8d86ab"))
	c:hline(1, 11, 11, A.hex("#726a92"))
end)

-- ---------------------------------------------------------------- the stripes of a title

themed("stripes", 16, 10, function(s, c, p)
	s:patch(8, 0, 1, 0)
	local shades = { p.accent, A.mix(p.accent, p.accent2, 0.5), p.accent2 }
	for i = 0, 2 do
		local color = shades[i + 1]
		local x, y = i * 3, i * 4
		c:hline(x + 1, y, 16 - x - 1, A.lighten(color, 0.18))
		c:hline(x, y + 1, 16 - x, A.darken(color, 0.12))
	end
end)

-- the strip behind the title of a dialog, with the rule under it
themed("title_bar", 8, 18, function(s, c, p)
	s:patch(2, 2, 2, 2)
	c:rect(0, 0, 8, 17, p.bg2)
	c:hline(0, 0, 8, A.lighten(p.bg2, 0.07))
	c:hline(0, 16, 8, A.mix(p.bg2, p.accent, 0.3))
	c:hline(0, 17, 8, p.accent)
end)

-- ---------------------------------------------------------------- chamfered rectangles

for cut = 1, 10 do
	local size = cut * 2 + 2
	single("chamfer_" .. cut, size, size, function(s)
		s:patch(cut, cut, cut, cut)
		s:tint()
		U.chamfer(s:canvas(1), 0, 0, size, size, WHITE, cut)
	end)
end

A.done()
