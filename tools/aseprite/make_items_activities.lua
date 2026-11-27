-- The pictures of the work mini-games (scripts/minigame.gd, scripts/activities/*.gd): the still
-- backgrounds and the pieces the code moves, stretches or counts. Positions in the comments are
-- window coordinates; text is printed by the game.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local I = dofile(here .. "lib/items.lua")(A)
local hex, alpha = A.hex, A.alpha
local ink = I.ink

local PAPER, GREY, DARK, NIGHT = hex("#f4f1e4"), hex("#8d8d99"), hex("#333347"), hex("#0d0814")
local GOLD, GOOD, BAD, WHITE = hex("#ffd14d"), hex("#7dff9a"), hex("#ff4d4d"), hex("#ffffff")
local DEEPGREEN = hex("#2f9e55")
local CASE, CASE_DARK, SLATE = hex("#cfccc0"), hex("#9b988c"), hex("#55524a")

local function piece(name, w, h, o, draw) I.piece("activities/" .. name, w, h, o, draw) end

-- ------------------------------------------------------------------ the window

-- 380x258 at (50, 56): a dark steel casing, a header with the title and a footer with the keys
piece("window", 380, 258, {}, function(c)
	local base = hex("#12121cf5")
	local top, bottom = hex("#191927f5"), hex("#0f0f18f5")
	c:on("color"):rect(0, 0, 380, 258, base)
	c:rect(2, 10, 376, 34, top)                -- header: deadline, title, progress
	c:rect(2, 238, 376, 18, bottom)            -- footer: how to leave
	for y = 12, 34, 4 do                       -- ruled ends of the header
		c:hline(8, y, 22, hex("#262638")):hline(350, y, 22, hex("#262638"))
	end
	c:hline(2, 44, 376, hex("#2c2c42")):hline(2, 45, 376, hex("#08080d"))
	c:hline(2, 236, 376, hex("#08080d")):hline(2, 237, 376, hex("#262638"))
	-- a faint weave on the work surface
	for y = 48, 234, 6 do
		for x = 6 + (y // 6 % 2) * 3, 373, 6 do c:px(x, y, hex("#1b1b2a")) end
	end
	c:on("shade"):hline(2, 2, 376, hex("#07070c")):vline(2, 3, 253, hex("#0a0a11"))
	c:hline(3, 255, 375, hex("#232334")):vline(377, 3, 252, hex("#232334"))
	for _, p in ipairs({ { 5, 11 }, { 373, 11 }, { 5, 249 }, { 373, 249 } }) do
		I.screw(c, p[1], p[2], hex("#707088"))
	end
end)

-- the ring of the window, 2 px round the panel edge; the game tints it (floor accent, green, red)
piece("window_frame", 382, 260, { tint = true, origin = { 1, 1 } }, function(c)
	local mid, light, dim = hex("#e0e0e0"), WHITE, hex("#b0b0b0")
	c:on("color"):frame(0, 0, 382, 260, mid):frame(1, 1, 380, 258, mid)
	c:hline(0, 0, 382, light):vline(0, 0, 260, light)
	c:hline(1, 258, 380, dim):vline(380, 1, 258, dim)
	for _, k in ipairs({ { 0, 0, 1, 1 }, { 381, 0, -1, 1 }, { 0, 259, 1, -1 }, { 381, 259, -1, -1 } }) do
		local x, y, dx, dy = k[1], k[2], k[3], k[4]
		for i = 0, 13 do c:px(x + dx * i, y + dy * 2, dim):px(x + dx * 2, y + dy * i, dim) end
		c:px(x + dx * 3, y + dy * 3, light):px(x + dx * 4, y + dy * 3, light):px(x + dx * 3, y + dy * 4, light)
		c:px(x, y, A.clear)
	end
end)

piece("deadline_back", 372, 4, {}, function(c)
	c:on("color"):rect(0, 0, 372, 4, DARK):hline(0, 0, 372, hex("#20202e")):hline(0, 3, 372, hex("#43435a"))
	for x = 36, 340, 37 do c:vline(x, 1, 2, hex("#4a4a62")) end
end)

local function bar(c, color)
	c:on("color"):rect(0, 0, 8, 8, color)
	c:hline(0, 0, 8, A.lighten(color, 0.45)):hline(0, 7, 8, A.darken(color, 0.3))
end

-- frames: 1 time enough, 2 blinking warning, 3 short
piece("deadline_fill", 8, 4, { frames = 3, patch = 1 }, function(c, frame)
	local color = ({ GOOD, hex("#ffe45c"), BAD })[frame]
	c:on("color"):rect(0, 0, 8, 4, color)
	c:hline(0, 0, 8, A.lighten(color, 0.45)):hline(0, 3, 8, A.darken(color, 0.3))
end)

-- one step of the progress strip: 1 to do, 2 done, 3 the answer just given, 4 lost
piece("step", 8, 5, { frames = 4, patch = { 2, 1, 2, 1 } }, function(c, frame)
	local color = ({ DARK, DEEPGREEN, GOOD, BAD })[frame]
	c:on("color"):rect(0, 0, 8, 5, color)
	c:hline(0, 0, 8, A.lighten(color, frame == 1 and 0.12 or 0.4)):hline(0, 4, 8, A.darken(color, 0.35))
	c:vline(7, 1, 4, A.darken(color, 0.2))
end)

-- the large tick (1) and cross (2)
piece("verdict", 24, 24, { frames = 2, origin = { 1, 1 } }, function(c, frame)
	local color = frame == 1 and GOOD or BAD
	c:on("color")
	if frame == 1 then
		c:poly({ 1, 12, 4, 9, 8, 13, 19, 2, 23, 6, 8, 21 }, color)
	else
		c:poly({ 1, 4, 4, 1, 12, 9, 20, 1, 23, 4, 15, 12, 23, 20, 20, 23, 12, 15, 4, 23, 1, 20, 9, 12 }, color)
	end
	c:shade_side(0, -1, -0.5, 1)
	c:shade_side(0, 1, 0.35, 2)
	c:outline(ink)
end)

-- ------------------------------------------------------------------ shared pieces

-- a sheet of paper of any size, ink around
piece("sheet", 12, 12, { patch = 4 }, function(c)
	c:on("color"):rect(0, 0, 12, 12, NIGHT):rect(1, 1, 10, 10, PAPER)
	c:vline(10, 2, 9, hex("#cfcbba")):hline(2, 10, 9, hex("#cfcbba"))
	c:vline(1, 1, 10, hex("#ffffff"))
	-- the corner that curls
	c:px(10, 10, NIGHT):px(9, 10, hex("#aaa692")):px(10, 9, hex("#aaa692")):px(9, 9, hex("#fffdf2"))
end)

-- its coloured head, tinted by the game
piece("sheet_head", 8, 6, { patch = 2, tint = true }, function(c)
	c:on("color"):rect(0, 0, 8, 6, hex("#e8e8e8"))
	c:hline(0, 0, 8, WHITE):vline(0, 0, 6, WHITE):hline(0, 5, 8, hex("#a8a8a8")):vline(7, 1, 4, hex("#c0c0c0"))
end)

-- a line of writing
piece("sheet_line", 12, 2, { patch = { 3, 0, 3, 0 } }, function(c)
	c:on("color"):rect(0, 0, 12, 2, GREY):px(0, 1, alpha(GREY, 0.45)):px(11, 0, alpha(GREY, 0.45))
	c:px(11, 1, alpha(GREY, 0.25)):hline(1, 1, 10, hex("#a9a9b4"))
end)

-- a key cap, 24 high: 1 resting, 2 lit
piece("key", 24, 24, { frames = 2, patch = 6 }, function(c, frame)
	local base = frame == 2 and GOLD or DARK
	local r = A.ramp(base)
	c:on("color")
	I.chamfer(c, 0, 0, 24, 24, NIGHT, 3)
	I.chamfer(c, 1, 1, 22, 22, r.shade, 2)
	I.chamfer(c, 2, 2, 20, 18, base, 2)
	c:hline(4, 2, 16, r.light):vline(2, 4, 14, r.light)
	c:hline(4, 19, 16, A.mix(base, r.shade, 0.5))
	c:hline(3, 22, 18, r.dark):px(3, 3, r.shine):px(4, 3, r.shine):px(3, 4, r.shine)
end)

-- a ring in any colour: 1 two pixels thick, 2 one pixel
piece("outline", 10, 10, { frames = 2, patch = 3, tint = true }, function(c, frame)
	c:on("color"):frame(0, 0, 10, 10, WHITE)
	if frame == 1 then c:frame(1, 1, 8, 8, hex("#d4d4d4")) end
	c:px(0, 0, A.clear):px(9, 0, A.clear):px(0, 9, A.clear):px(9, 9, A.clear)
end)

-- a dark card with a choice on it
piece("card", 12, 12, { patch = 4 }, function(c)
	I.block(c, 0, 0, 12, 12, DARK, { cut = 2, ink = hex("#100c1a") })
end)

piece("gauge_back", 10, 18, { patch = { 3, 4, 3, 4 } }, function(c)
	I.well(c, 0, 0, 10, 18, DARK, 1)
end)

piece("gauge_zone", 10, 18, { patch = { 3, 4, 3, 4 } }, function(c)
	c:on("color"):rect(0, 0, 10, 18, DEEPGREEN)
	c:hline(0, 0, 10, hex("#8ff0ac")):hline(0, 1, 10, hex("#4cc272")):hline(0, 16, 10, hex("#217a40"))
	c:hline(0, 17, 10, hex("#175c30")):vline(0, 0, 18, hex("#8ff0ac")):vline(9, 0, 18, hex("#175c30"))
end)

-- the running marker of a gauge; origin = (marker x, top of the gauge)
piece("gauge_marker", 6, 32, { origin = { 3, 7 } }, function(c)
	c:on("color"):rect(0, 0, 6, 32, NIGHT):rect(1, 1, 4, 30, WHITE)
	c:vline(4, 2, 29, hex("#b8bcd0")):vline(3, 14, 4, hex("#8a8ea6"))
	c:px(0, 0, A.clear):px(5, 0, A.clear):px(0, 31, A.clear):px(5, 31, A.clear)
end)

piece("bar_back", 8, 8, { patch = 2 }, function(c)
	c:on("color"):rect(0, 0, 8, 8, DARK):hline(0, 0, 8, hex("#1d1d2a")):hline(0, 7, 8, hex("#47475e"))
end)

-- 1 green, 2 red
piece("bar_fill", 8, 8, { frames = 2, patch = 2 }, function(c, frame) bar(c, frame == 1 and GOOD or BAD) end)

-- ------------------------------------------------------------------ sorting

-- 1 red, 2 blue, 3 yellow; origin = top-left of the folder body (80x36), the tab above it
piece("sort_folder", 82, 43, { frames = 3, origin = { 1, 6 } }, function(c, frame)
	local color = hex(({ "#d64045", "#3a78d6", "#e6c229" })[frame])
	local r = A.ramp(color)
	c:on("color"):poly({ 1, 1, 29, 1, 32, 6, 1, 6 }, r.shade)
	c:hline(2, 1, 26, color)
	c:rect(1, 6, 80, 36, color)
	-- papers peeking out
	c:rect(38, 4, 34, 2, PAPER):rect(46, 3, 30, 1, hex("#d8d4c2"))
	c:on("light"):hline(1, 6, 80, r.light):vline(1, 7, 34, r.light):hline(3, 2, 22, r.light)
	c:on("shade"):rect(2, 38, 79, 4, r.shade):vline(80, 7, 31, r.shade):hline(2, 11, 78, A.mix(color, r.shade, 0.6))
	-- the label plate under the arrow
	c:on("color"):rect(28, 17, 26, 18, r.light)
	c:on("shade"):hline(28, 34, 26, r.shade):vline(53, 17, 17, r.shade)
	c:on("light"):px(30, 19, r.shine):px(51, 19, r.shine)
	c:outline(ink)
end)

-- ------------------------------------------------------------------ the archive

-- the open drawer, 360x52 at (60, 214)
piece("file_drawer", 362, 54, { origin = { 1, 1 } }, function(c)
	local wood = hex("#4a3a2c")
	c:on("color"):rect(1, 1, 360, 52, wood)
	c:rect(7, 5, 348, 44, hex("#33261c"))
	c:on("shade"):hline(7, 5, 348, hex("#1f160f")):hline(7, 6, 348, hex("#281d15")):vline(7, 7, 42, hex("#241a12"))
	c:on("light"):hline(1, 1, 360, hex("#8a6c50")):hline(1, 2, 360, hex("#6c543e")):vline(1, 3, 48, hex("#6c543e"))
	c:hline(7, 49, 348, hex("#6c543e"))
	c:on("shade"):hline(2, 51, 359, hex("#2c2018")):hline(1, 52, 360, hex("#241a12")):vline(360, 3, 48, hex("#2c2018"))
	for x = 20, 330, 62 do c:hline(x, 3, 24, hex("#5a4534")):hline(x + 30, 50, 18, hex("#5a4534")) end
	for _, x in ipairs({ 3, 357 }) do I.screw(c, x, 25, hex("#c9a25a")) end
	c:outline(ink)
end)

piece("file_folder", 16, 36, { patch = { 4, 5, 4, 5 } }, function(c)
	local card = hex("#c9a25a")
	c:on("color"):rect(0, 0, 16, 36, ink):rect(1, 0, 14, 35, card)
	c:hline(1, 0, 14, hex("#ecd08c")):vline(1, 1, 33, hex("#ddb870"))
	c:vline(14, 1, 34, hex("#a8813e")):hline(2, 33, 12, hex("#a8813e")):hline(1, 34, 14, hex("#8c6a30"))
	c:hline(2, 3, 12, hex("#d9b66c"))
end)

piece("file_tab", 12, 5, { patch = { 4, 2, 4, 0 } }, function(c)
	c:on("color"):poly({ 0, 0, 10, 0, 12, 3, 12, 5, 0, 5 }, hex("#a88444"))
	c:hline(0, 0, 10, hex("#d0ac66")):vline(0, 1, 4, hex("#bd9852")):px(10, 1, hex("#6e5426")):px(11, 2, hex("#6e5426"))
end)

-- the arrow into the chosen gap, drawn from (x - 8, 191)
piece("file_arrow", 16, 23, {}, function(c)
	c:on("color"):rect(6, 1, 4, 12, GOLD):poly({ 1, 11, 15, 11, 8, 22 }, GOLD)
	c:on("light"):vline(6, 1, 10, hex("#fff0a8")):hline(2, 11, 5, hex("#fff0a8")):px(4, 13, hex("#fff0a8"))
	c:on("shade"):vline(9, 1, 10, hex("#c8901c")):line(13, 12, 8, 19, hex("#c8901c"))
	c:outline(ink)
end)

-- the gap itself, 2x48
piece("file_gap", 2, 48, {}, function(c)
	for y = 0, 47 do c:on("color"):rect(0, y, 2, 1, alpha(y % 6 < 4 and GOLD or hex("#fff0a8"), 0.8)) end
end)

-- ------------------------------------------------------------------ the copier

-- the glass from above with the lid frame, drawn at (162, 122), 156x126
piece("copier_glass", 156, 126, {}, function(c)
	I.block(c, 0, 0, 156, 126, CASE, { cut = 3, hi = 2, lo = 3, ink = SLATE })
	I.well(c, 7, 7, 142, 112, hex("#1d3340"), 1)
	c:on("light")
	for _, s in ipairs({ { 20, 60, 14 }, { 28, 76, 14 }, { 96, 112, 30 } }) do
		for i = 0, s[3] * 2 do
			local x, y = s[1] + i, s[2] - i
			if x < 147 and y > 8 and y < 117 then c:px(x, y, alpha(hex("#9fd8ee"), 0.22)):px(x + 1, y, alpha(hex("#9fd8ee"), 0.22)) end
		end
	end
	-- the ruler along two edges
	for x = 12, 140, 6 do c:vline(x, 3, x % 4 == 0 and 3 or 2, SLATE) end
	for y = 12, 112, 6 do c:hline(3, y, 2, SLATE) end
	for _, p in ipairs({ { 2, 121 }, { 152, 2 }, { 152, 121 } }) do I.screw(c, p[1], p[2], CASE) end
end)

-- the corners the sheet has to meet: frames 1-4 gold (top left, top right, bottom left, bottom
-- right), 5-8 green
piece("copier_mark", 12, 12, { frames = 8 }, function(c, frame)
	local color = frame > 4 and GOOD or GOLD
	local corner = (frame - 1) % 4
	local x = corner % 2 == 1 and 10 or 0
	local y = corner >= 2 and 10 or 0
	c:on("color"):rect(0, y, 12, 2, color):rect(x, 0, 2, 12, color)
	c:on("light"):hline(0, y, 12, A.lighten(color, 0.45))
	c:on("shade"):vline(x + 1, y == 0 and 2 or 0, 10, A.darken(color, 0.25))
end)

-- the machine from the front, 180x104 at (150, 150)
piece("copier_machine", 182, 106, { origin = { 1, 1 } }, function(c)
	c:shift(1, 1, function()
		c:on("color"):rect(0, 0, 180, 104, CASE)
		c:on("light"):hline(0, 14, 180, hex("#eeebe0")):vline(0, 15, 88, hex("#e4e1d6"))
		c:on("shade"):rect(174, 14, 6, 90, hex("#b4b1a4")):rect(0, 98, 180, 6, CASE_DARK)
		c:hline(1, 97, 173, hex("#b4b1a4"))
		-- the lid
		c:on("color"):rect(0, 0, 180, 14, CASE_DARK)
		c:on("light"):hline(0, 0, 180, hex("#c4c1b4")):hline(0, 1, 180, hex("#b0ada0"))
		c:on("shade"):hline(0, 12, 180, SLATE):hline(0, 13, 180, hex("#413f38"))
		c:on("color"):rect(70, 4, 40, 4, SLATE)
		c:on("light"):hline(70, 7, 40, hex("#c4c1b4"))
		-- the screen at (164, 176) 96x34
		I.well(c, 12, 24, 100, 38, hex("#13251c"), 2)
		-- the paper way at (262, 238) 82x8: a slot with a lip
		I.well(c, 110, 87, 66, 10, SLATE, 1)
		c:on("light"):hline(112, 96, 62, hex("#eeebe0"))
		-- vents, cassette and maker's plate
		for x = 14, 50, 6 do c:on("shade"):vline(x, 82, 12, SLATE):on("light"):vline(x + 1, 82, 12, hex("#eeebe0")) end
		c:on("shade"):hline(62, 84, 38, CASE_DARK):hline(62, 93, 38, CASE_DARK)
		c:on("color"):rect(72, 87, 18, 3, SLATE)
		c:on("color"):rect(118, 27, 18, 4, hex("#8c2f3c"))
		c:on("light"):hline(120, 28, 12, hex("#e8a0a8"))
		for i = 0, 2 do I.block(c, 118 + i * 9, 50, 7, 7, hex("#8a8678"), { cut = 1, lo = 1 }) end
		I.screw(c, 4, 18, CASE)
		I.screw(c, 168, 18, CASE)
	end)
	c:on("outline"):frame(0, 0, 182, 106, ink)
end)

-- 1 off, 2 working (gold), 3 ready (green); drawn at (299, 177)
piece("copier_lamp", 16, 16, { frames = 3 }, function(c, frame)
	local color = ({ SLATE, GOLD, GOOD })[frame]
	I.block(c, 0, 0, 16, 16, color, { cut = 4, hi = 2, lo = 3 })
	c:on("light"):rect(4, 4, 3, 2, A.lighten(color, frame == 1 and 0.25 or 0.75)):px(4, 6, A.lighten(color, 0.4))
end)

-- the light of the scanner running along the lid, 8x10
piece("copier_scan", 8, 10, {}, function(c)
	local edge, core = hex("#b2ffcc"), hex("#eafff0")
	c:on("color"):rect(0, 0, 8, 10, alpha(edge, 0.55)):rect(1, 0, 6, 10, alpha(edge, 0.85)):rect(2, 0, 4, 10, edge)
	c:rect(3, 1, 2, 8, core)
end)

-- ------------------------------------------------------------------ the report

-- the monitor, 340x146 at (70, 118)
piece("report_monitor", 340, 146, {}, function(c)
	I.block(c, 0, 0, 340, 146, CASE_DARK, { cut = 4, hi = 2, lo = 3, ink = ink })
	I.well(c, 7, 5, 326, 136, hex("#0d2417"), 3)
	for y = 9, 137, 3 do c:on("shade"):hline(9, y, 322, hex("#0b1f14")) end
	c:on("light"):line(12, 22, 24, 10, alpha(GOOD, 0.22)):line(12, 27, 29, 10, alpha(GOOD, 0.16))
	c:px(329, 137, alpha(GOOD, 0.2))
	I.screw(c, 2, 70, CASE_DARK)
	I.screw(c, 336, 70, CASE_DARK)
	c:on("color"):rect(312, 142, 8, 2, GOOD):rect(298, 142, 8, 2, SLATE)
end)

-- a line of typed text, drawn half transparent
piece("report_line", 12, 3, { patch = { 3, 0, 3, 0 } }, function(c)
	c:on("color"):rect(0, 0, 12, 3, GOOD):px(0, 0, alpha(GOOD, 0.4)):px(11, 2, alpha(GOOD, 0.4))
	c:hline(1, 2, 10, hex("#4fd078"))
end)

-- a digit box 32x38: 1 resting, 2 under the cursor
piece("report_cell", 34, 40, { frames = 2, origin = { 1, 1 } }, function(c, frame)
	local base = hex("#173d28")
	c:on("color"):rect(1, 1, 32, 38, base)
	c:on("shade"):hline(1, 1, 32, hex("#0d2417")):vline(1, 2, 37, hex("#102c1d"))
	c:on("light"):hline(2, 38, 31, hex("#2a6040")):vline(32, 2, 36, hex("#245236"))
	if frame == 2 then
		c:on("color"):frame(0, 0, 34, 40, GOLD):frame(1, 1, 32, 38, GOLD)
		c:on("light"):hline(0, 0, 34, hex("#fff0a8"))
	else
		c:on("outline"):frame(0, 0, 34, 40, hex("#07150d"))
	end
end)

-- the arrows over (1) and under (2) the chosen digit
piece("report_cursor", 14, 8, { frames = 2 }, function(c, frame)
	if frame == 1 then
		c:on("color"):poly({ 7, 0, 14, 7, 0, 7 }, GOLD)
		c:on("light"):line(6, 1, 1, 6, hex("#fff0a8"))
		c:on("shade"):hline(1, 6, 12, hex("#c8901c"))
	else
		c:on("color"):poly({ 0, 1, 14, 1, 7, 8 }, GOLD)
		c:on("light"):hline(1, 1, 12, hex("#fff0a8"))
		c:on("shade"):line(12, 2, 7, 7, hex("#c8901c"))
	end
end)

-- ------------------------------------------------------------------ the telephone

local RED = hex("#b3261e")

-- the apparatus: origin at the middle of its top edge (body 68x30, neck 52x10 above)
piece("phone_base", 70, 40, { origin = { 35, 9 } }, function(c)
	c:shift(35, 9, function()
		local r = A.ramp(RED)
		c:on("color"):poly({ -26, -8, 26, -8, 28, 1, -28, 1 }, r.shade)
		c:poly({ -30, 0, 30, 0, 34, 6, 34, 30, -34, 30, -34, 6 }, RED)
		c:on("light"):hline(-29, 0, 58, r.light):line(-30, 1, -33, 6, r.light):vline(-34, 6, 21, r.light)
		c:hline(-24, -8, 48, RED)
		c:on("shade"):rect(-33, 26, 67, 4, r.shade):poly({ 22, 1, 30, 1, 34, 6, 34, 26, 27, 26 }, r.shade)
		-- the cradle
		c:on("color"):rect(-24, -6, 8, 4, r.dark):rect(16, -6, 8, 4, r.dark)
		-- the key pad
		c:rect(-16, 5, 32, 23, r.dark)
		for row = 0, 1 do
			for column = 0, 2 do
				local x, y = -13 + column * 10, 8 + row * 10
				c:on("color"):rect(x, y, 6, 6, PAPER)
				c:on("shade"):hline(x, y + 5, 6, hex("#b8b4a0")):px(x + 5, y + 4, hex("#b8b4a0"))
				c:px(x + 2 + (row + column) % 2, y + 2, hex("#55524a"))
			end
		end
		c:on("color"):rect(-30, 9, 10, 3, PAPER):px(-28, 10, GREY):px(-26, 10, GREY):px(-24, 10, GREY)
		c:rect(22, 10, 6, 6, GOLD)
	end)
	c:outline(ink)
end)

-- the handset: origin at its middle, 4 below its top (bar 68x10, ears 16x12)
piece("phone_handset", 78, 18, { origin = { 39, 5 } }, function(c)
	c:shift(39, 5, function()
		local red = A.lighten(RED, 0.15)
		local r = A.ramp(red)
		c:on("color"):poly({ -30, -4, 30, -4, 34, 0, 34, 6, -34, 6, -34, 0 }, red)
		c:poly({ -36, 0, -22, 0, -22, 12, -38, 12, -38, 3 }, red)
		c:poly({ 22, 0, 36, 0, 38, 3, 38, 12, 22, 12 }, red)
		c:on("light"):hline(-30, -4, 60, r.shine):hline(-28, -3, 56, r.light):vline(-38, 3, 7, r.light):vline(22, 2, 8, r.light)
		c:on("shade"):hline(-22, 5, 44, r.shade):rect(-38, 9, 16, 3, r.shade):rect(22, 9, 16, 3, r.shade)
		c:vline(-23, 1, 8, r.shade):vline(37, 3, 6, r.shade)
		for _, x in ipairs({ -34, 26 }) do
			c:on("color"):px(x, 5, r.dark):px(x + 3, 5, r.dark):px(x + 6, 5, r.dark)
			c:px(x + 1, 7, r.dark):px(x + 4, 7, r.dark)
		end
	end)
	c:outline(ink)
end)

-- the ringing: 1 the waves on the left, 2 on the right, 24x24
piece("phone_ring", 24, 24, { frames = 2 }, function(c, frame)
	for i = 0, 2 do
		local x = frame == 1 and (19 - i * 9) or (1 + i * 9)
		local y, h = 1 + i * 2, 22 - i * 4
		local bow = frame == 1 and 1 or -1
		c:on("color"):vline(x + 1, y + 2, h - 4, GOLD):vline(x + 1 + bow, y + 3, h - 6, GOLD)
		c:px(x + 1 + bow, y + 1, GOLD):px(x + 1 + bow, y, GOLD):px(x + 1 + bow, y + h - 2, GOLD):px(x + 1 + bow, y + h - 1, GOLD)
		c:on("light"):vline(x + 1, y + 3, 3, hex("#fff0a8"))
	end
	c:outline(alpha(ink, 0.8))
end)

-- what the caller says: bubble 250x62 at (166, 124) with its tail to the left; drawn at (151, 123)
piece("phone_bubble", 266, 64, {}, function(c)
	c:on("color")
	I.chamfer(c, 15, 1, 250, 62, PAPER, 4)
	c:poly({ 16, 19, 1, 27, 16, 35 }, PAPER)
	c:on("shade"):rect(19, 59, 242, 3, hex("#d2cdba")):vline(263, 6, 52, hex("#d2cdba")):line(3, 28, 15, 33, hex("#d2cdba"))
	c:on("light"):hline(19, 2, 242, WHITE):vline(16, 5, 13, WHITE)
	c:outline(ink)
end)

-- ------------------------------------------------------------------ coffee

-- the machine head, the cup 72x96 and its handle; drawn at (178, 120)
piece("coffee_set", 134, 130, {}, function(c)
	c:shift(-178, -120, function()
		-- the machine head and nozzle
		I.block(c, 179, 121, 122, 16, SLATE, { cut = 2, hi = 2, lo = 3 })
		c:on("light"):hline(188, 125, 34, hex("#8a867a"))
		c:on("color"):rect(286, 126, 5, 4, hex("#e63946")):rect(276, 126, 5, 4, GOOD)
		I.block(c, 231, 136, 18, 9, CASE_DARK, { cut = 1, lo = 2 })
		-- the handle
		c:on("color"):rect(279, 169, 16, 10, ink):rect(285, 169, 10, 46, ink):rect(279, 205, 16, 10, ink)
		c:rect(279, 170, 15, 8, PAPER):rect(286, 170, 8, 44, PAPER):rect(279, 206, 15, 8, PAPER)
		c:on("shade"):vline(292, 172, 40, hex("#cbc6b4")):vline(293, 172, 40, hex("#b4ae9a")):hline(280, 213, 13, hex("#b4ae9a"))
		c:hline(280, 177, 6, hex("#cbc6b4"))
		c:on("light"):hline(280, 170, 13, WHITE):vline(286, 178, 28, hex("#fffdf2"))
		-- the cup
		c:on("color"):rect(199, 141, 82, 106, ink)
		c:rect(200, 142, 80, 104, PAPER)
		c:px(200, 245, ink):px(279, 245, ink):px(200, 244, ink):px(279, 244, ink)
		c:on("light"):vline(201, 143, 99, WHITE):hline(201, 142, 78, WHITE)
		c:on("shade"):vline(277, 143, 101, hex("#cbc6b4")):vline(278, 143, 101, hex("#b4ae9a")):hline(202, 244, 76, hex("#b4ae9a"))
		c:on("color"):rect(204, 146, 72, 96, hex("#2a2a34"))
		c:on("shade"):hline(204, 146, 72, hex("#17171f")):vline(204, 147, 95, hex("#1f1f29"))
		c:on("light"):vline(275, 147, 95, hex("#3a3a48"))
	end)
end)

piece("coffee_liquid", 12, 12, { patch = { 4, 1, 4, 1 } }, function(c)
	local brew = hex("#6b3f22")
	c:on("color"):rect(0, 0, 12, 12, brew):vline(0, 0, 12, hex("#4c2a14")):vline(1, 0, 12, hex("#5a331a"))
	c:vline(10, 0, 12, hex("#7c4c2a")):vline(11, 0, 12, hex("#4c2a14"))
end)

piece("coffee_foam", 12, 4, { patch = { 4, 1, 4, 1 } }, function(c)
	c:on("color"):rect(0, 0, 12, 4, hex("#a9713f")):hline(0, 0, 12, hex("#d8aa70")):hline(0, 3, 12, hex("#8a5830"))
	c:px(1, 1, hex("#e8c48c")):px(5, 2, hex("#c48e56")):px(8, 1, hex("#e8c48c")):px(10, 2, hex("#c48e56"))
end)

piece("coffee_pour", 6, 8, { patch = { 0, 1, 0, 1 } }, function(c)
	c:on("color"):rect(0, 0, 6, 8, hex("#6b3f22")):vline(0, 0, 8, hex("#4c2a14")):vline(1, 0, 8, hex("#8a5830"))
	c:vline(2, 0, 8, hex("#a9713f")):vline(5, 0, 8, hex("#4c2a14"))
end)

-- reflections of the glass over the coffee, 72x96
piece("coffee_glass", 72, 96, {}, function(c)
	c:on("light"):rect(5, 5, 3, 70, alpha(WHITE, 0.16)):rect(5, 79, 3, 8, alpha(WHITE, 0.16))
	c:vline(10, 8, 40, alpha(WHITE, 0.1)):vline(66, 12, 76, alpha(WHITE, 0.07))
	for y = 16, 80, 16 do c:hline(60, y, 9, alpha(WHITE, 0.22)) end
end)

piece("coffee_band", 8, 8, { patch = 2 }, function(c)
	c:on("color"):rect(0, 0, 8, 8, hex("#33e66647")):hline(0, 0, 8, hex("#7dff9a8c"))
	c:hline(0, 7, 8, hex("#7dff9a8c"))
end)

piece("coffee_line", 12, 2, { patch = { 3, 0, 3, 0 } }, function(c)
	c:on("color"):rect(0, 0, 12, 2, GOOD):hline(0, 1, 12, hex("#4fd078")):px(0, 0, WHITE)
end)

piece("coffee_cube", 14, 14, { origin = { 1, 1 } }, function(c)
	c:on("color"):rect(1, 1, 12, 12, WHITE):rect(1, 10, 12, 3, hex("#b8bcd0"))
	c:on("shade"):vline(12, 2, 8, hex("#dde0ec")):px(4, 4, hex("#dde0ec")):px(8, 6, hex("#dde0ec")):px(5, 8, hex("#dde0ec"))
	c:px(9, 3, hex("#dde0ec")):px(3, 11, hex("#dde0ec"))
	c:outline(ink)
end)

-- ------------------------------------------------------------------ the jammed printer

-- 180x58 at (150, 124)
piece("jam_printer", 182, 60, { origin = { 1, 1 } }, function(c)
	c:shift(1, 1, function()
		c:on("color"):rect(0, 0, 180, 58, CASE)
		c:on("shade"):rect(174, 12, 6, 46, hex("#b4b1a4")):rect(0, 54, 180, 4, CASE_DARK)
		c:on("light"):hline(0, 12, 180, hex("#eeebe0")):vline(0, 13, 44, hex("#e4e1d6"))
		c:on("color"):rect(0, 0, 180, 12, CASE_DARK)
		c:on("light"):hline(0, 0, 180, hex("#c4c1b4"))
		c:on("shade"):hline(0, 10, 180, SLATE):hline(0, 11, 180, hex("#413f38"))
		c:on("color"):rect(56, 3, 68, 4, SLATE)
		-- control panel left, vents right
		I.well(c, 9, 19, 44, 14, hex("#13251c"), 1)
		c:on("light"):hline(13, 23, 20, BAD):hline(13, 27, 30, hex("#8c2f3c"))
		for i = 0, 2 do I.block(c, 10 + i * 11, 38, 9, 8, i == 0 and hex("#e63946") or hex("#8a8678"), { cut = 1, lo = 2 }) end
		for y = 20, 36, 5 do c:on("shade"):hline(130, y, 36, SLATE):on("light"):hline(130, y + 1, 36, hex("#eeebe0")) end
		-- the way out, at (180, 172) 120x8
		c:on("color"):rect(28, 46, 124, 12, SLATE):rect(30, 48, 120, 8, hex("#2a2a34"))
		c:on("shade"):hline(30, 48, 120, hex("#101018"))
		c:on("light"):hline(28, 57, 124, hex("#eeebe0"))
		I.screw(c, 4, 15, CASE)
		I.screw(c, 170, 15, CASE)
	end)
	c:on("outline"):frame(0, 0, 182, 60, ink)
end)

-- the sheet coming out: 88 wide, any length
piece("jam_page", 88, 12, { patch = { 6, 2, 6, 2 } }, function(c)
	c:on("color"):rect(0, 0, 88, 12, PAPER)
	c:vline(0, 0, 12, hex("#b4ae9a")):vline(1, 0, 12, WHITE):vline(86, 0, 12, hex("#cfcbba")):vline(87, 0, 12, hex("#8e8a78"))
end)

-- its crumpled edge, hanging below
piece("jam_edge", 88, 9, {}, function(c)
	for i = 0, 7 do
		local x, h = i * 11, 3 + (i * 5) % 4
		c:on("color"):rect(x, 0, 6, h, PAPER)
		c:on("shade"):vline(x + 5, 0, h, hex("#cfcbba")):hline(x, h - 1, 6, hex("#b4ae9a"))
	end
end)

-- the tear, stretched from the slot to the end of the page
piece("jam_tear", 76, 40, {}, function(c)
	local points = { { 3, 0 }, { 17, 7 }, { 14, 11 }, { 34, 19 }, { 31, 23 }, { 52, 28 }, { 50, 32 }, { 72, 39 } }
	c:on("color")
	for i = 1, #points - 1 do
		for d = -1, 1 do c:line(points[i][1] + d, points[i][2], points[i + 1][1] + d, points[i + 1][2], BAD) end
	end
	for i = 1, #points - 1 do
		c:on("shade"):line(points[i][1] + 1, points[i][2], points[i + 1][1] + 1, points[i + 1][2], hex("#8c1c20"))
	end
end)

-- the tension tube behind the fill; drawn at (351, 127)
piece("jam_gauge", 28, 120, {}, function(c)
	I.well(c, 4, 0, 20, 120, DARK, 1)
	for y = 13, 108, 12 do c:on("color"):hline(1, y, 3, GREY):hline(24, y, 3, GREY) end
end)

-- the limit at the top of the tube; drawn at (351, 127)
piece("jam_limit", 28, 5, {}, function(c)
	c:on("color"):rect(0, 0, 28, 5, ink):rect(1, 1, 26, 3, BAD)
	c:on("light"):hline(1, 1, 26, hex("#ff9a9a"))
	c:on("shade"):hline(1, 3, 26, hex("#a81c24"))
end)

-- ------------------------------------------------------------------ loading paper

-- the tray: 132x136 at (174, 124), the inside 120x124 at (180, 130)
piece("paper_tray", 132, 136, {}, function(c)
	I.block(c, 0, 0, 132, 136, CASE_DARK, { cut = 3, hi = 2, lo = 3, ink = ink })
	I.well(c, 5, 5, 122, 126, hex("#2a2a34"), 1)
	for y = 18, 118, 12 do c:on("color"):hline(2, y, 2, SLATE):hline(128, y, 2, SLATE) end
	c:on("shade"):vline(20, 8, 120, hex("#22222c")):vline(111, 8, 120, hex("#22222c"))
	for _, p in ipairs({ { 2, 2 }, { 128, 2 }, { 2, 131 }, { 128, 131 } }) do I.screw(c, p[1], p[2], CASE_DARK) end
end)

-- a packet of paper in the tray
piece("paper_packet", 16, 8, { patch = { 6, 2, 6, 1 } }, function(c)
	c:on("color"):rect(0, 0, 16, 8, PAPER):hline(0, 0, 16, GREY):hline(0, 1, 16, WHITE)
	c:hline(0, 7, 16, hex("#c4c0ae"))
	c:vline(0, 1, 7, hex("#c4c0ae")):vline(15, 1, 7, hex("#a8a492"))
	c:rect(3, 1, 2, 7, hex("#3a78d6"))
	c:px(4, 1, hex("#8ab4f0"))
end)

-- the line to fill up to: 1 not yet, 2 right; drawn at (154, mark - 4)
piece("paper_mark", 172, 8, { frames = 2 }, function(c, frame)
	local color = frame == 2 and GOOD or GOLD
	c:on("color"):rect(4, 3, 164, 2, color):poly({ 1, 0, 7, 4, 1, 8 }, color):poly({ 171, 0, 165, 4, 171, 8 }, color)
	c:on("light"):hline(7, 3, 158, A.lighten(color, 0.45))
end)

-- ------------------------------------------------------------------ the meeting

-- 220x14 at (130, 148)
piece("meeting_table", 222, 16, { origin = { 1, 1 } }, function(c)
	local wood = hex("#6b4a2f")
	c:on("color"):rect(1, 1, 220, 14, wood)
	c:on("light"):hline(1, 1, 220, hex("#b08458")):hline(1, 2, 220, hex("#8a6342")):vline(1, 3, 10, hex("#8a6342"))
	c:on("shade"):rect(2, 11, 219, 4, hex("#4a3120")):vline(220, 3, 8, hex("#4a3120")):hline(1, 10, 220, hex("#7a5638"))
	for _, g in ipairs({ { 30, 5, 24 }, { 82, 7, 18 }, { 134, 4, 30 }, { 188, 8, 20 } }) do
		c:on("shade"):hline(g[1], g[2], g[3], hex("#5c3f28"))
	end
	-- papers, a carafe's foot and a pencil
	c:on("color"):rect(20, 4, 12, 4, PAPER):rect(128, 5, 10, 3, PAPER):line(176, 6, 186, 5, GOLD)
	c:outline(ink)
end)

local HEADS = {
	{ hair = "#4a3728", skin = "#e8b894" }, { hair = "#8a8a92", skin = "#e0a87c" },
	{ hair = "#c9772e", skin = "#f0c29a" }, { hair = "#211a1a", skin = "#c98d62" },
}

-- the four heads round the table, 20x18 under 2 px of hair; drawn at (x - 1, 123)
piece("meeting_head", 22, 22, { frames = 4 }, function(c, i)
	local skin, hair = hex(HEADS[i].skin), hex(HEADS[i].hair)
	local s, h = A.ramp(skin), A.ramp(hair)
	c:on("color"):rect(1, 3, 20, 18, skin)
	c:px(1, 20, A.clear):px(20, 20, A.clear)
	c:on("shade"):vline(20, 8, 12, s.shade):vline(19, 17, 3, s.shade):hline(3, 20, 16, s.shade)
	c:on("color"):rect(1, 1, 20, 6, hair)
	c:px(1, 1, A.clear):px(20, 1, A.clear)
	c:on("light"):hline(4, 2, 8, h.light):px(3, 3, h.light)
	-- eyes
	c:on("color"):rect(6, 10, 2, 3, ink):rect(14, 10, 2, 3, ink)
	c:on("light"):px(6, 10, WHITE):px(14, 10, WHITE)
	c:on("shade"):px(11, 13, s.shade):px(11, 14, s.shade):px(10, 15, s.shade)
	c:on("color")
	if i == 1 then        -- side parting and glasses
		c:rect(1, 7, 3, 4, hair):rect(15, 7, 6, 1, hair)
		c:frame(4, 8, 6, 7, ink):frame(12, 8, 6, 7, ink):hline(10, 10, 2, ink)
		c:hline(8, 17, 6, hex("#8a3a3a"))
	elseif i == 2 then    -- the old hand: bald crown, moustache
		c:rect(6, 1, 10, 3, skin):rect(6, 3, 10, 4, skin):rect(1, 7, 2, 6, hair):rect(19, 7, 2, 6, hair)
		c:rect(7, 16, 8, 2, hair):hline(9, 19, 4, hex("#8a3a3a")):hline(5, 8, 4, hair):hline(13, 8, 4, hair)
		c:on("light"):hline(8, 2, 4, s.shine)
	elseif i == 3 then    -- long ginger hair and lips
		c:rect(1, 7, 3, 14, hair):rect(18, 7, 3, 14, hair):rect(4, 7, 5, 2, hair)
		c:rect(9, 17, 4, 2, hex("#b8434f")):px(5, 15, hex("#f08a8a")):px(16, 15, hex("#f08a8a"))
		c:on("shade"):vline(19, 9, 11, h.shade)
	else                  -- cropped black hair, a frown
		c:rect(1, 7, 2, 3, hair):rect(19, 7, 2, 3, hair):hline(5, 8, 4, hair):hline(13, 8, 4, hair)
		c:px(9, 9, hair):px(12, 9, hair):hline(8, 17, 6, ink):px(7, 18, ink):px(14, 18, ink)
	end
	c:outline(ink)
end)

-- their shoulders, 26x8; drawn at (x - 4, 143)
piece("meeting_body", 28, 10, { frames = 4 }, function(c, i)
	local shirt = hex(({ "#3a78d6", "#2f9e55", "#b3261e", "#7a4fa3" })[i])
	local r = A.ramp(shirt)
	c:on("color"):poly({ 4, 1, 24, 1, 27, 5, 27, 9, 1, 9, 1, 5 }, shirt)
	c:on("light"):hline(4, 1, 6, r.light):line(4, 1, 1, 5, r.light)
	c:on("shade"):hline(2, 8, 25, r.shade):vline(26, 5, 3, r.shade):vline(7, 5, 3, r.shade):vline(20, 5, 3, r.shade)
	c:on("color"):poly({ 10, 1, 18, 1, 14, 6 }, PAPER)
	local tie = hex(({ "#b3261e", "#ffd23f", "#17121f", "#33e1ff" })[i])
	c:rect(13, 2, 2, 6, tie)
	c:outline(ink)
end)

-- where the marker was stopped: the zone it had to hit, tinted
piece("meeting_hit", 8, 3, { patch = { 2, 1, 2, 0 }, tint = true }, function(c)
	c:on("color"):rect(0, 0, 8, 3, WHITE):hline(0, 2, 8, hex("#b8b8b8")):vline(7, 1, 2, hex("#b8b8b8"))
end)

-- ------------------------------------------------------------------ stamping

-- the form, 170x136 centred on (240, 192)
piece("stamp_form", 172, 138, { origin = { 1, 1 } }, function(c)
	c:on("color"):rect(1, 1, 170, 136, PAPER)
	c:rect(1, 1, 170, 24, GREY)
	c:on("light"):hline(1, 1, 170, hex("#b4b4c0")):vline(1, 25, 111, WHITE)
	c:on("shade"):hline(1, 24, 170, hex("#6a6a78")):vline(170, 25, 111, hex("#cfcbba")):hline(2, 136, 169, hex("#cfcbba"))
	-- the crest and heading
	c:on("color"):disc(15, 12, 6, PAPER):disc(15, 12, 3, GREY):px(15, 12, PAPER)
	c:rect(28, 8, 76, 3, PAPER):rect(28, 15, 52, 2, hex("#d8d6cc")):rect(130, 9, 30, 8, hex("#a2a2ae"))
	-- the lines of the text, at (166, 144 + i * 10)
	for i = 0, 4 do
		local width = 148 - (i % 2) * 30
		local x, y = 13, 22 + i * 10
		c:on("color"):rect(x, y + 6, width, 2, hex("#c9c6b8"))
		for gap = x + 17 + i * 5, x + width - 8, 29 do c:rect(gap, y + 6, 2, 2, PAPER) end
	end
	c:hline(13, 116, 50, GREY):hline(110, 116, 50, GREY)
	c:on("color"):line(18, 113, 24, 108, hex("#2b3a8a")):line(24, 108, 27, 114, hex("#2b3a8a")):line(27, 114, 44, 110, hex("#2b3a8a"))
	-- the dog ear
	c:poly({ 161, 137, 171, 127, 171, 137 }, hex("#cfcbba"))
	c:px(170, 136, A.clear):px(169, 136, A.clear):px(170, 135, A.clear)
	c:outline(NIGHT)
end)

-- the box the print belongs in, 40x28
piece("stamp_target", 40, 28, {}, function(c)
	local blue = hex("#3a4fd6")
	for x = 0, 39, 8 do c:on("color"):rect(x, 0, 4, 2, blue):rect(x, 26, 4, 2, blue) end
	for y = 0, 27, 8 do c:on("color"):rect(0, y, 2, 4, blue):rect(38, y, 2, 4, blue) end
end)

-- where the stamp hovers, 36x24: 1 on target, 2 off
piece("stamp_over", 36, 24, { frames = 2 }, function(c, frame)
	local ring = frame == 1 and DEEPGREEN or RED
	c:on("color"):rect(0, 0, 36, 24, hex("#b31a2659")):frame(0, 0, 36, 24, ring):frame(1, 1, 34, 22, ring)
	for _, p in ipairs({ { 0, 0 }, { 35, 0 }, { 0, 23 }, { 35, 23 } }) do c:px(p[1], p[2], A.clear) end
end)

-- the stamp in the hand; drawn at (x - 10, y - 33)
piece("stamp_tool", 20, 29, {}, function(c)
	local dark, light = hex("#6b4a2f"), hex("#8a6140")
	c:on("color"):poly({ 4, 1, 16, 1, 19, 3, 19, 7, 16, 9, 4, 9, 1, 7, 1, 3 }, light)
	c:rect(5, 9, 10, 14, dark)
	c:rect(3, 23, 14, 3, hex("#c9a25a")):rect(2, 26, 16, 2, RED)
	c:on("light"):hline(4, 2, 10, hex("#c49668")):vline(2, 3, 4, hex("#c49668")):vline(6, 10, 13, light)
	c:hline(4, 23, 12, hex("#f0d490")):px(3, 3, WHITE)
	c:on("shade"):hline(3, 8, 14, dark):vline(13, 10, 13, hex("#46301e")):hline(3, 25, 14, hex("#8c6a30"))
	c:outline(ink)
end)

-- the print left on the paper, 36x24: 1 in its box, 2 beside it
piece("stamp_print", 36, 24, { frames = 2 }, function(c, frame)
	local color = frame == 1 and DEEPGREEN or RED
	c:on("color"):frame(0, 0, 36, 24, color):frame(1, 1, 34, 22, color):frame(4, 4, 28, 16, color)
	c:rect(7, 7, 22, 2, color):rect(7, 15, 22, 2, color):rect(9, 11, 5, 2, color):rect(16, 11, 11, 2, color)
	for _, p in ipairs({ { 0, 0 }, { 35, 0 }, { 0, 23 }, { 35, 23 }, { 11, 0 }, { 27, 23 }, { 19, 7 }, { 0, 15 } }) do
		c:px(p[1], p[2], A.clear)
	end
end)

-- ------------------------------------------------------------------ the contract

-- 280x132 centred on (240, 188)
piece("contract_sheet", 282, 134, { origin = { 1, 1 } }, function(c)
	local head = hex("#6b4a2f")
	c:on("color"):rect(1, 1, 280, 132, PAPER)
	c:rect(1, 1, 280, 24, head)
	c:on("light"):hline(1, 1, 280, hex("#a87c54")):vline(1, 25, 107, WHITE)
	c:on("shade"):hline(1, 24, 280, hex("#46301e")):vline(280, 25, 107, hex("#cfcbba")):hline(2, 132, 279, hex("#cfcbba"))
	-- the letterhead: a seal and two lines of gilt
	c:on("color"):disc(15, 12, 7, hex("#c9a25a")):disc(15, 12, 4, head):disc(15, 12, 2, hex("#f0d490"))
	c:rect(28, 8, 96, 3, hex("#f0d490")):rect(28, 15, 60, 2, hex("#c9a25a"))
	c:rect(232, 8, 38, 2, hex("#c9a25a")):rect(244, 14, 26, 2, hex("#c9a25a"))
	-- margins
	c:vline(10, 30, 96, hex("#e4b8b0")):vline(271, 30, 96, hex("#e4dfcc"))
	c:poly({ 270, 133, 281, 122, 281, 133 }, hex("#cfcbba"))
	c:px(280, 132, A.clear):px(279, 132, A.clear):px(280, 131, A.clear)
	c:outline(NIGHT)
end)

-- the two answers, 112x20: 1 refuse, 2 accept
piece("contract_card", 112, 20, { frames = 2 }, function(c, frame)
	local edge = frame == 1 and BAD or GOOD
	I.block(c, 0, 0, 112, 20, DARK, { cut = 2, ink = hex("#100c1a") })
	c:on("color"):rect(2, 17, 108, 2, A.darken(edge, 0.25))
	c:on("light"):hline(3, 17, 106, edge)
end)

-- the line to sign on, with the red tab that marks the place
piece("contract_rule", 220, 2, {}, function(c)
	c:on("color"):rect(0, 0, 220, 2, NIGHT)
	c:hline(0, 1, 220, hex("#3a3450"))
end)

-- a blot of ink round the end of the pen
piece("contract_blot", 13, 11, {}, function(c)
	local blue = hex("#1b2a8a")
	c:on("color"):ellipse(6, 5, 5, 4, blue):rect(1, 4, 11, 3, blue):rect(4, 1, 5, 9, blue)
	c:px(0, 2, blue):px(12, 8, blue):px(10, 0, blue):px(2, 10, blue)
	c:on("light"):px(4, 3, hex("#6a80e0")):px(5, 2, hex("#6a80e0"))
end)

A.done()
