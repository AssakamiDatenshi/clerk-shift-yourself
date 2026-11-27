-- The office screen: top bar, right panel, clipboard of assignments, its card lights,
-- the tags of the effects of the day and the box of a hint (hud.gd, notepad.gd,
-- feedback_hints.gd). All colours follow the floor.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local INK = A.color("ui_outline")
local WHITE = A.color("pure_white")
local PAPER = A.color("ui_paper")
local PEN = A.color("ui_ink")

local function themed(name, w, h, draw)
	A.sprite("ui/" .. name, { w = w, h = h, groups = U.themes }, function(s)
		for _, theme in ipairs(U.themes) do
			draw(s, s:canvas { group = theme }, U.colors(theme))
		end
	end)
end

-- ---------------------------------------------------------------- the top bar, 640x24

themed("hud_top", 640, 24, function(s, c, p)
	c:rect(0, 0, 640, 24, p.bg2)
	c:rect(0, 0, 640, 11, p.bg)
	c:hline(0, 0, 640, A.lighten(p.bg, 0.08))
	-- the two halves of the bar meet in a dither
	c:dither(0, 9, 640, 2, A.mix(p.bg, p.bg2, 0.5), 0)
	c:dither(0, 11, 640, 1, A.mix(p.bg, p.bg2, 0.5), 1)
	-- the edge to the floor: shadow, a glow and the accent line
	c:hline(0, 21, 640, A.mix(p.bg2, p.accent, 0.10))
	c:hline(0, 22, 640, A.mix(p.bg2, p.accent, 0.28))
	c:hline(0, 23, 640, p.accent)
	-- separators with a stud at both ends
	for _, x in ipairs({ 226, 300, 400, 478 }) do
		c:vline(x, 3, 17, A.mix(p.bg2, p.accent, 0.45))
		c:vline(x + 1, 4, 15, A.darken(p.bg2, 0.35))
		for _, y in ipairs({ 2, 19 }) do
			c:rect(x - 1, y, 3, 2, A.mix(p.bg2, p.accent, 0.7))
			c:px(x - 1, y, A.lighten(p.accent, 0.35))
		end
	end
end)

-- ---------------------------------------------------------------- the panel, 160x336

themed("hud_panel", 160, 336, function(s, c, p)
	c:rect(0, 0, 160, 336, p.bg2)
	-- faint scan lines of the eighties
	for y = 3, 335, 4 do c:hline(2, y, 158, A.mix(p.bg2, p.bg, 0.45)) end
	c:vline(0, 0, 336, p.accent)
	c:vline(1, 0, 336, A.mix(p.bg2, p.accent, 0.30))
	c:vline(2, 0, 336, A.darken(p.bg2, 0.3))
	-- a sunset of stripes sinking into the lower part
	local y, gap = 290, 9
	local i = 0
	while y < 334 do
		local tone = A.mix(p.bg2, A.mix(p.accent, p.accent2, math.min(1, i / 5)), 0.10 + i * 0.018)
		c:hline(3, y, 157, tone)
		if i > 2 then c:hline(3, y + 1, 157, tone) end
		y, gap, i = y + gap, math.max(4, gap - 1), i + 1
	end
end)

-- ---------------------------------------------------------------- the clipboard

-- 156x184 from the origin; the clip stands 3 px above, the shadow falls 2,3 beyond
themed("notepad", 158, 190, function(s, c, p)
	s:origin(0, 3)
	c:shift(0, 3, function()
		c:on("shadow")
		U.chamfer(c, 2, 3, 156, 184, U.black(0.4), 3)
		c:on("color")
		U.chamfer(c, 0, 0, 156, 184, INK, 3)
		local board = A.darken(p.accent, 0.55)
		U.chamfer(c, 1, 1, 154, 182, board, 2)
		c:hline(3, 1, 150, A.lighten(board, 0.3))
		c:vline(1, 3, 178, A.lighten(board, 0.18))
		c:vline(154, 3, 178, A.darken(board, 0.25))
		c:hline(3, 182, 150, A.darken(board, 0.35))
		-- the sheet
		c:rect(3, 3, 150, 178, PAPER)
		local head = A.mix(p.accent, WHITE, 0.35)
		c:rect(3, 3, 150, 15, head)
		c:hline(3, 3, 150, A.lighten(head, 0.4))
		c:dither(3, 15, 150, 3, A.darken(head, 0.10), 0)
		c:hline(3, 18, 150, PEN)
		c:hline(3, 19, 150, A.darken(PAPER, 0.14))
		local rule = A.mix(PAPER, A.hex("#4c73b3"), 0.15)
		local y = 32
		while y < 179 do
			c:hline(5, y, 146, rule)
			y = y + 13
		end
		c:vline(6, 21, 157, A.mix(PAPER, A.hex("#d8505a"), 0.28))
		c:vline(3, 20, 161, A.darken(PAPER, 0.07))
		c:vline(152, 20, 161, A.darken(PAPER, 0.09))
		c:hline(3, 180, 150, A.darken(PAPER, 0.12))
		-- a curled corner
		for i = 0, 6 do
			c:hline(152 - i, 174 + i, i + 1, A.darken(board, 0.1))
			c:px(152 - i, 174 + i, A.darken(PAPER, 0.35))
		end
		c:poly({ 146, 174, 153, 174, 146, 181 }, A.darken(PAPER, 0.06))
		c:line(147, 180, 152, 175, A.darken(PAPER, 0.3))
		-- the metal clip with its two rivets
		local cx = 78
		c:rect(cx - 17, -3, 34, 6, INK)
		c:rect(cx - 16, -2, 32, 4, A.hex("#b9bccb"))
		c:hline(cx - 16, -2, 32, A.hex("#eef0fa"))
		c:hline(cx - 16, 1, 32, A.hex("#7d8198"))
		c:rect(cx - 7, -1, 14, 2, A.hex("#9a9eb2"))
		c:hline(cx - 7, -1, 14, A.hex("#d8dbe8"))
		for _, x in ipairs({ cx - 13, cx + 11 }) do
			c:rect(x, -1, 2, 2, A.hex("#5a5e74"))
			c:px(x, -1, A.hex("#f4f6ff"))
		end
		c:hline(cx - 15, 3, 30, A.mix(head, PEN, 0.35))
	end)
end)

-- the light behind a task: white, the game gives it colour and strength
A.sprite("ui/card", { w = 8, h = 8 }, function(s)
	s:patch(3, 3, 3, 3)
	s:tint()
	local c = s:canvas(1)
	U.chamfer(c, 0, 0, 8, 8, U.grey(1.0), 2)
	c:hline(2, 7, 4, U.grey(0.84))
	c:px(1, 6, U.grey(0.84))
	c:px(6, 6, U.grey(0.84))
end)

-- the red tab of an urgent task
A.sprite("ui/card_urgent", { w = 3, h = 6 }, function(s)
	s:patch(0, 2, 0, 2)
	local c = s:canvas(1)
	local red = A.hex("#c8102e")
	c:rect(0, 0, 3, 6, red)
	c:vline(0, 0, 6, A.lighten(red, 0.3))
	c:vline(2, 0, 6, A.darken(red, 0.25))
	c:hline(0, 0, 3, A.lighten(red, 0.4))
	c:hline(0, 5, 3, A.darken(red, 0.4))
end)

-- the green badge of a quota that is met
A.sprite("ui/quota_met", { w = 10, h = 13 }, function(s)
	s:patch(3, 4, 3, 4)
	local c = s:canvas(1)
	local green = A.hex("#1f6b45")
	U.chamfer(c, 0, 0, 10, 13, A.darken(green, 0.5), 2)
	U.chamfer(c, 1, 1, 8, 11, green, 1)
	c:hline(2, 1, 6, A.lighten(green, 0.28))
	c:hline(2, 11, 6, A.darken(green, 0.2))
end)

-- the tag of an effect of the day: a bright edge round a dark field, one tint
A.sprite("ui/effect_tag", { w = 8, h = 11 }, function(s)
	s:patch(3, 4, 3, 4)
	s:tint()
	local c = s:canvas(1)
	U.chamfer(c, 0, 0, 8, 11, U.grey(1.0), 1)
	c:rect(1, 1, 6, 9, U.grey(0.22))
	c:hline(1, 1, 6, U.grey(0.31))
	c:hline(1, 9, 6, U.grey(0.15))
	c:hline(1, 10, 6, U.grey(0.75))
end)

-- the box of a hint: the field, and the tinted ring that blinks when the line is new
A.sprite("ui/hint", { w = 12, h = 12 }, function(s)
	s:patch(4, 4, 4, 4)
	local c = s:canvas(1)
	c:frame(0, 0, 12, 12, INK)
	local field = A.hex("#291f45")
	c:rect(2, 2, 8, 8, field)
	c:hline(2, 2, 8, A.lighten(field, 0.1))
	c:hline(2, 9, 8, A.darken(field, 0.25))
end)

A.sprite("ui/hint_frame", { w = 12, h = 12 }, function(s)
	s:patch(4, 4, 4, 4)
	s:tint()
	local c = s:canvas(1)
	U.ring(c, 1, 1, 10, 10, 0, 2, 2, 8, 8, 0, function(_, _, side)
		return U.grey((side == "top" or side == "left") and 1.0 or 0.78)
	end)
	for _, p in ipairs({ { 2, 2 }, { 9, 2 }, { 2, 9 }, { 9, 9 } }) do c:px(p[1], p[2], U.grey(0.7)) end
end)

A.done()
