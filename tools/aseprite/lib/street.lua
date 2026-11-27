-- Shared parts of the street generators (make_street*): walls, windows, doors, awnings,
-- roof gear. Coordinates of a house: x = 0 at its left edge, y = 0 on the ground line and
-- negative upwards, in world pixels (the game shows them at 2x).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "clerk.lua")

local S = { A = A }
local floor = math.floor
local hex = A.hex

S.ink = hex("#120a22")
S.iron = hex("#171026")
S.iron_light = hex("#4a3d6a")
S.cream = hex("#efe8ff")
S.gold = hex("#ffd23f")
S.dark_window = hex("#241c48")
S.closed_wall = hex("#302e44")
S.grey_neon = hex("#6a6684")

--- A repeatable pseudo-random number 0..n-1 of a point.
function S.hash(x, y, n)
	local v = (x * 73856093 ~ y * 19349663) & 0x7fffffff
	v = ((v >> 7) ~ v) * 2654435761 & 0x7fffffff
	return (v >> 5) % (n or 100)
end

local function a(c, alpha) return A.alpha(c, alpha) end
S.a = a
function S.black(alpha) return A.rgb(8, 4, 20, floor(alpha * 255 + 0.5)) end
function S.white(alpha) return A.rgb(255, 255, 255, floor(alpha * 255 + 0.5)) end

--- A filled rectangle on a layer; the canvas goes back to "color".
function S.on(c, layer, x, y, w, h, color)
	c:on(layer):rect(x, y, w, h, color)
	c:on("color")
end

--- A vertical gradient of flat bands with a dithered row between two of them.
function S.bands(c, x, y, w, h, top, bottom, steps)
	steps = steps or 4
	for i = 0, steps - 1 do
		local from = y + floor(i * h / steps)
		local to = y + floor((i + 1) * h / steps)
		local color = A.mix(top, bottom, steps > 1 and i / (steps - 1) or 0)
		c:rect(x, from, w, to - from, color)
		if i > 0 then
			local before = A.mix(top, bottom, (i - 1) / (steps - 1))
			c:dither(x, from, w, 1, before, 0)
		end
	end
end

-- ------------------------------------------------------------------ walls

local function brick(c, x, y, w, h, wall)
	local mortar = A.darken(wall, 0.24)
	c:on("color"):rect(x, y, w, h, mortar)
	local row = 0
	for by = y + h - 5, y - 4, -5 do
		local shift = (row % 2) * 5
		for bx = x - shift, x + w - 1, 11 do
			local luck = S.hash(bx, by, 20)
			local color = wall
			if luck == 0 then color = A.darken(wall, 0.13)
			elseif luck == 1 then color = A.lighten(wall, 0.08)
			elseif luck < 5 then color = A.darken(wall, 0.05) end
			local left, right = math.max(x, bx), math.min(x + w, bx + 10)
			local up = math.max(y, by)
			if right > left and by + 4 > up then
				c:on("color"):rect(left, up, right - left, by + 4 - up, color)
				if by >= y and luck % 3 == 1 then c:hline(left, by, right - left, A.lighten(color, 0.09)) end
				if luck == 7 and right - left > 4 then c:hline(left + 2, up + 2, 3, A.darken(color, 0.16)) end
			end
		end
		row = row + 1
	end
end

local function tiles(c, x, y, w, h, wall)
	c:on("color"):rect(x, y, w, h, wall)
	local joint = A.darken(wall, 0.26)
	for ty = y + h - 11, y - 10, -11 do
		for tx = x, x + w - 1, 12 do
			local luck = S.hash(tx, ty, 12)
			local color = luck == 0 and A.darken(wall, 0.1) or luck == 1 and A.lighten(wall, 0.07) or wall
			for py = math.max(y, ty), math.min(y + h - 1, ty + 9) do
				for px = tx, math.min(x + w - 1, tx + 10) do c:px(px, py, color) end
			end
			-- the glaze catches the light in the upper left corner of every tile
			if ty + 1 >= y then
				c:hline(tx + 1, ty + 1, math.min(4, x + w - tx - 1), A.lighten(color, 0.2))
				c:vline(tx + 1, ty + 2, 3, A.lighten(color, 0.11))
			end
			if ty + 9 >= y then c:hline(math.max(x, tx), ty + 9, math.min(11, x + w - tx), A.darken(color, 0.1)) end
		end
		if ty + 10 >= y then c:hline(x, ty + 10, w, joint) end
	end
	for tx = x + 11, x + w - 1, 12 do c:vline(tx, y, h, joint) end
end

local function stucco(c, x, y, w, h, wall)
	c:on("color"):rect(x, y, w, h, wall)
	local dark, light = A.darken(wall, 0.1), A.lighten(wall, 0.09)
	for py = y, y + h - 1 do
		for px = x, x + w - 1 do
			local luck = S.hash(px, py, 60)
			if luck == 0 then c:px(px, py, dark) elseif luck == 1 then c:px(px, py, light) end
		end
	end
	-- string courses every storey
	for by = y + 18, y + h - 4, 20 do
		c:hline(x, by, w, A.lighten(wall, 0.2))
		c:hline(x, by + 1, w, A.lighten(wall, 0.07))
		c:hline(x, by + 2, w, A.darken(wall, 0.24))
	end
	-- a few cracks and a patch of fallen plaster
	local cx, cy = x + 5 + S.hash(w, h, math.max(1, w - 14)), y + 8 + S.hash(h, w, math.max(1, h - 30))
	for i = 0, 6 do c:px(cx + floor(i / 2) + (i % 3 == 0 and 1 or 0), cy + i, A.darken(wall, 0.28)) end
end

local function curtain_wall(c, x, y, w, h, wall)
	c:on("color"):rect(x, y, w, h, wall)
	for gx = x + 8, x + w - 4, 21 do
		c:vline(gx + 9, y, h, A.lighten(wall, 0.1))
		c:vline(gx + 18, y, h, A.lighten(wall, 0.24))
		c:vline(gx + 19, y, h, A.lighten(wall, 0.12))
		c:vline(gx + 20, y, h, A.darken(wall, 0.25))
	end
	for by = y + 11, y + h - 2, 14 do c:hline(x, by, w, A.darken(wall, 0.14)) end
end

local STYLES = { brick = brick, tile = tiles, plain = stucco, glass = curtain_wall }

--- The wall of a house w wide and h high with its edges: the seam to the neighbours.
function S.wall(c, w, h, wall, style)
	STYLES[style](c, 0, -h, w, h, wall)
	c:on("shade")
	-- weathering: darker towards the pavement, soot under the roof
	c:dither(0, -9, w, 6, S.black(0.12), 0)
	c:rect(0, -h + 2, w, 2, S.black(0.3))
	c:dither(0, -h + 4, w, 2, S.black(0.2), 1)
	c:rect(w - 3, -h, 1, h, S.black(0.16))
	c:rect(w - 2, -h, 2, h, S.black(0.34))
	c:on("light"):vline(2, -h + 4, h - 7, S.white(0.1))
	c:on("outline"):rect(0, -h, 1, h, S.ink)
	c:on("outline"):rect(1, -h, 1, h, S.a(S.ink, 0.7))
	c:on("color")
end

--- The roof edge: a cornice one pixel wider than the house on both sides, four rows above it.
function S.cornice(c, w, h, wall, variant)
	local top = -h
	c:on("color")
	c:hline(-1, top - 4, w + 2, A.lighten(wall, 0.42))
	c:hline(-1, top - 3, w + 2, A.lighten(wall, 0.24))
	c:hline(-1, top - 2, w + 2, A.lighten(wall, 0.14))
	c:hline(-1, top - 1, w + 2, A.darken(wall, 0.12))
	c:on("outline"):hline(-1, top, w + 2, S.ink)
	c:on("outline"):px(-1, top - 1, S.ink):px(w, top - 1, S.ink)
	c:on("color"):hline(0, top + 1, w, A.darken(wall, 0.5))
	if variant == 1 then         -- dentils
		for x = 3, w - 5, 5 do
			c:rect(x, top + 2, 3, 2, A.lighten(wall, 0.16))
			c:px(x + 2, top + 3, A.darken(wall, 0.2))
			c:hline(x, top + 4, 3, A.darken(wall, 0.42))
		end
	elseif variant == 2 then     -- brackets at wide steps
		for x = 4, w - 8, 18 do
			c:rect(x, top + 2, 3, 3, A.lighten(wall, 0.2))
			c:vline(x + 2, top + 2, 3, A.darken(wall, 0.1))
			c:hline(x + 1, top + 5, 2, A.darken(wall, 0.42))
		end
	else                         -- coping joints
		for x = 7, w - 3, 14 do c:vline(x, top - 3, 3, A.darken(wall, 0.05)) end
	end
	c:on("color")
end

--- The stone base of a house.
function S.plinth(c, w, wall)
	c:on("color")
	c:hline(0, -3, w, A.darken(wall, 0.2))
	c:rect(0, -2, w, 2, A.darken(wall, 0.45))
	for x = 6, w - 2, 13 do c:vline(x, -2, 2, A.darken(wall, 0.62)) end
	c:on("outline"):hline(0, -1, w, S.a(S.ink, 0.55))
	c:on("color")
end

-- ------------------------------------------------------------------ upper windows

local LIT = { hex("#ffd27a"), hex("#ffb45e"), hex("#9fe8ff"), hex("#ffe9b0") }
local CURTAINS = { hex("#b0405c"), hex("#7a4ab0"), hex("#2f7a80"), hex("#c8743a") }

local function lit_glass(c, x, y, color, luck, variant)
	local low = A.mix(color, hex("#8a3a30"), 0.35)
	c:on("color"):rect(x, y, 14, 13, color)
	c:rect(x, y, 14, 2, A.mix(color, low, 0.55))
	c:rect(x, y + 10, 14, 3, A.mix(color, low, 0.4))
	c:dither(x, y + 9, 14, 1, A.mix(color, low, 0.4), 0)
	local shadow = hex("#3a1c3c")
	if luck == 1 then            -- somebody behind the glass
		c:disc(x + 3, y + 6, 1, shadow)
		c:rect(x + 2, y + 8, 4, 5, shadow)
		c:px(x + 1, y + 10, shadow)
		c:rect(x + 1, y + 11, 6, 2, shadow)
	elseif luck == 2 then        -- blinds
		for slat = 0, 3 do
			c:hline(x, y + 1 + slat * 3, 14, A.mix(color, shadow, 0.5))
			c:hline(x, y + 2 + slat * 3, 14, A.lighten(color, 0.2))
		end
		c:vline(x + 11, y, 11, A.darken(color, 0.35))
	elseif variant == 0 then     -- curtains drawn to the sides
		local cloth = CURTAINS[(x // 7) % #CURTAINS + 1]
		for i = 0, 12 do
			local wide = i < 3 and 4 or i < 8 and 3 or i < 10 and 2 or 3
			c:hline(x, y + i, wide, cloth)
			c:hline(x + 14 - wide, y + i, wide, cloth)
			c:px(x + 1, y + i, A.lighten(cloth, 0.2))
			c:px(x + 13, y + i, A.darken(cloth, 0.3))
		end
		c:hline(x, y, 14, A.darken(cloth, 0.15))
	elseif variant == 1 then     -- a lamp with a shade
		c:vline(x + 10, y + 7, 6, shadow)
		c:rect(x + 8, y + 4, 5, 3, hex("#c0503c"))
		c:hline(x + 9, y + 3, 3, hex("#e8785a"))
		c:hline(x + 8, y + 7, 5, hex("#fff6d0"))
	elseif variant == 2 then     -- a plant on the sill and a picture
		c:frame(x + 2, y + 3, 4, 4, A.darken(color, 0.4))
		c:rect(x + 9, y + 10, 3, 3, hex("#8a4a30"))
		local leaf = hex("#2f5a3a")
		c:px(x + 10, y + 6, leaf):hline(x + 9, y + 7, 3, leaf):hline(x + 8, y + 8, 2, leaf)
		c:hline(x + 11, y + 8, 2, leaf):hline(x + 9, y + 9, 3, leaf)
	else                         -- a roller blind half down
		c:rect(x, y, 14, 4, A.mix(color, hex("#a05a40"), 0.5))
		c:hline(x, y + 4, 14, A.darken(color, 0.3))
		c:px(x + 7, y + 5, A.darken(color, 0.45))
		c:rect(x + 2, y + 9, 4, 4, A.darken(color, 0.25))
	end
end

local function dark_glass(c, x, y, luck, variant, closed)
	local base = closed and hex("#1e1a38") or S.dark_window
	c:on("color"):rect(x, y, 14, 13, base)
	c:rect(x, y, 14, 3, A.darken(base, 0.25))
	local sheen = A.lighten(base, closed and 0.1 or 0.18)
	for i = 0, 12 do
		local sx = 11 - i
		for d = 0, 2 do
			if sx + d >= 0 and sx + d < 14 then c:px(x + sx + d, y + i, sheen) end
		end
		if sx + 5 >= 0 and sx + 5 < 14 then c:px(x + sx + 5, y + i, sheen) end
	end
	if variant == 1 then         -- a curtain left half open
		local cloth = A.lighten(base, closed and 0.06 or 0.13)
		for i = 0, 12 do c:hline(x, y + i, i < 4 and 5 or i < 9 and 3 or 4, cloth) end
		c:vline(x + 1, y, 13, A.darken(cloth, 0.2))
	elseif luck == 2 or variant == 2 then
		for slat = 0, 3 do c:hline(x, y + 2 + slat * 3, 14, A.darken(base, 0.3)) end
	end
end

--- One window of an upper storey; its glass is 14x13 with the top-left corner at (x, y).
--- luck, shade: numbers that pick what is behind it; alive: lights may be on.
function S.window(c, x, y, wall, luck, shade, alive)
	local lit = alive and luck < 4
	local variant = S.hash(x * 3, y, 4)
	c:on("outline"):frame(x - 1, y - 1, 16, 15, S.ink)
	if lit then
		lit_glass(c, x, y, LIT[shade % #LIT + 1], luck, variant)
	else
		dark_glass(c, x, y, luck, variant, not alive)
	end
	-- the wooden cross of the window
	local frame = lit and hex("#4a2a3c") or hex("#171130")
	c:on("color"):vline(x + 6, y, 13, frame)
	c:vline(x + 7, y, 13, A.lighten(frame, 0.18))
	c:hline(x, y + 4, 14, frame)
	if not lit then c:on("light"):px(x + 1, y + 1, S.white(0.28)):px(x + 2, y + 1, S.white(0.18)) end
	c:on("shade"):hline(x, y, 14, S.black(0.22))
	-- lintel above, sill below
	c:on("color"):hline(x - 1, y - 3, 16, A.lighten(wall, 0.26))
	c:hline(x - 1, y - 2, 16, A.darken(wall, 0.2))
	c:rect(x + 5, y - 3, 4, 2, A.lighten(wall, 0.36))
	c:hline(x - 1, y + 14, 16, hex("#a89cc8"))
	c:hline(x - 1, y + 15, 16, A.mix(wall, hex("#8478a8"), 0.5))
	c:on("shade"):hline(x, y + 16, 14, S.black(0.3))
	if lit then
		c:on("light"):hline(x, y + 14, 14, S.a(LIT[shade % #LIT + 1], 0.45))
	end
	c:on("color")
end

--- The rows of upper windows, in the places the plan of the street gives them.
function S.windows(c, w, h, wall, index, alive)
	local bottom = -62
	local top = -h
	local columns = math.max(1, (w - 10) // 24)
	local space = (w - columns * 14) / (columns + 1)
	local rows = (bottom - top - 2) // 20
	for row = 0, rows - 1 do
		local y = bottom - 17 - row * 20
		for column = 0, columns - 1 do
			local x = floor(space + column * (14 + space) + 0.5)
			local luck = (index * 7 + row * 5 + column * 3) % 9
			S.window(c, x, y, wall, luck, index + row + column, alive)
		end
	end
end

-- ------------------------------------------------------------------ ground floor

--- The board a neon sign hangs on (the sign itself covers rows -58..-45).
function S.fascia(c, x, w, wall)
	local board = A.darken(wall, 0.34)
	c:on("color"):rect(x, -61, w, 16, board)
	c:hline(x, -62, w, A.lighten(wall, 0.22))
	c:hline(x, -61, w, A.darken(wall, 0.55))
	c:hline(x, -45, w, A.lighten(wall, 0.12))
	c:vline(x, -61, 16, A.darken(wall, 0.55))
	c:vline(x + w - 1, -61, 16, A.lighten(wall, 0.1))
	c:hline(x + 2, -59, w - 4, A.darken(board, 0.16))
	for bx = x + 3, x + w - 4, w - 7 do
		for _, by in ipairs({ -58, -49 }) do
			c:px(bx, by, A.lighten(wall, 0.35)):px(bx + 1, by + 1, A.darken(board, 0.4))
		end
	end
end

--- An awning of striped cloth with a scalloped edge, rows -43..-34.
function S.awning(c, left, width, color)
	c:on("color")
	for stripe = 0, width // 10 - 1 do
		local x = left + stripe * 10
		local cloth = stripe % 2 == 0 and color or S.cream
		c:rect(x, -43, 10, 6, A.darken(cloth, 0.1))
		c:hline(x, -42, 10, A.lighten(cloth, 0.12))
		c:hline(x, -38, 10, A.darken(cloth, 0.24))
		c:vline(x + 9, -42, 5, A.darken(cloth, 0.22))
		c:hline(x + 1, -37, 8, A.darken(cloth, 0.1))
		c:hline(x + 1, -36, 8, A.darken(cloth, 0.28))
		c:hline(x + 3, -35, 4, A.darken(cloth, 0.28))
		c:on("outline")
		c:px(x, -37, S.ink):px(x + 9, -37, S.ink):hline(x + 1, -35, 2, S.ink):hline(x + 7, -35, 2, S.ink)
		c:hline(x + 3, -34, 4, S.ink)
		c:on("color")
	end
	local span = width // 10 * 10
	c:hline(left, -43, span, A.lighten(color, 0.4))
	c:on("outline"):hline(left, -44, span, S.ink)
	c:vline(left - 1, -43, 7, S.ink):vline(left + span, -43, 7, S.ink)
	c:on("color")
end

--- The frame and the lit inside of a shop window. glow: the colour of the light.
function S.pane(c, x, y, w, h, wall, glow, open)
	c:on("outline"):frame(x - 2, y - 2, w + 4, h + 4, S.ink)
	local metal = open and A.mix(wall, hex("#b8aad8"), 0.45) or hex("#4a4666")
	c:on("color"):frame(x - 1, y - 1, w + 2, h + 2, metal)
	c:hline(x - 1, y - 1, w + 2, A.darken(metal, 0.3))
	c:hline(x - 1, y + h, w + 2, A.lighten(metal, 0.3))
	if open then
		local back = A.mix(hex("#241642"), glow, 0.44)
		S.bands(c, x, y, w, h - 4, A.darken(back, 0.22), A.lighten(back, 0.1), 4)
		c:rect(x, y + h - 4, w, 4, A.darken(back, 0.34))
		c:hline(x, y + h - 4, w, A.lighten(back, 0.26))
		-- a lamp strip under the top of the window
		c:hline(x + 2, y, w - 4, A.lighten(glow, 0.5))
		c:dither(x + 2, y + 1, w - 4, 1, A.lighten(glow, 0.25), 0)
	else
		c:rect(x, y, w, h, hex("#181430"))
	end
end

--- Reflections on the glass; call after the goods.
function S.glass(c, x, y, w, h)
	c:on("light")
	for i = 0, h - 5 do
		local sx = 6 - i // 2
		for d = 0, 1 do
			if sx + d >= 0 and sx + d < w then c:px(x + sx + d, y + i + 1, S.white(0.17)) end
		end
		if sx + 4 >= 0 and sx + 4 < w then c:px(x + sx + 4, y + i + 1, S.white(0.1)) end
	end
	c:vline(x, y + 1, h - 2, S.white(0.12))
	c:on("shade"):vline(x + w - 1, y, h, S.black(0.2))
	c:on("color")
end

--- A roller shutter over a window.
function S.shutter(c, x, y, w, h)
	local steel = hex("#56526e")
	c:on("color"):rect(x, y, w, h, steel)
	for sy = y, y + h - 1, 3 do
		c:hline(x, sy, w, A.lighten(steel, 0.2))
		if sy + 2 < y + h then c:hline(x, sy + 2, w, A.darken(steel, 0.36)) end
	end
	c:rect(x, y, w, 3, A.darken(steel, 0.18))
	c:hline(x, y, w, A.lighten(steel, 0.3))
	c:hline(x, y + h - 2, w, A.lighten(steel, 0.12))
	c:hline(x, y + h - 1, w, A.darken(steel, 0.5))
	local mid = x + w // 2
	c:rect(mid - 2, y + h - 5, 4, 3, hex("#b89a4a"))
	c:frame(mid - 1, y + h - 7, 2, 2, hex("#8a86a0"))
	c:px(mid - 1, y + h - 4, S.ink)
	c:on("shade"):rect(x, y + 3, 2, h - 3, S.black(0.2)):rect(x + w - 2, y + 3, 2, h - 3, S.black(0.2))
	-- rust and an old poster torn off
	for i = 0, 6 do c:px(x + 4 + S.hash(x, i, math.max(1, w - 8)), y + 6 + S.hash(i, x, h - 10), S.a(hex("#7a4a30"), 0.8)) end
	c:on("color")
end

--- A street door in its stone frame, rows -37..0, "width" wide around the pixel edge cx.
--- glass: colour of the light behind it, or nil for a dark door.
function S.door(c, cx, width, wall, glass, wood)
	local left = cx - width // 2
	wood = wood or hex("#2b1b4e")
	c:on("outline"):rect(left - 2, -38, width + 4, 38, S.ink)
	c:on("color"):rect(left - 1, -37, width + 2, 37, A.mix(wall, hex("#a89cc8"), 0.4))
	c:hline(left - 1, -37, width + 2, A.mix(wall, S.cream, 0.55))
	c:rect(left, -35, width, 35, wood)
	c:vline(left, -35, 35, A.lighten(wood, 0.2))
	c:vline(left + width - 1, -35, 35, A.darken(wood, 0.35))
	-- the glass
	local gx, gw = left + 3, width - 6
	c:frame(gx - 1, -33, gw + 2, 20, A.darken(wood, 0.45))
	if glass then
		S.bands(c, gx, -32, gw, 18, A.lighten(glass, 0.1), A.darken(glass, 0.35), 3)
		c:on("light")
		for i = 0, 10 do c:px(gx + gw - 3 - i // 2, -31 + i, S.white(0.3)) end
		c:px(gx + 1, -31, S.white(0.45)):px(gx + 2, -31, S.white(0.3))
	else
		c:rect(gx, -32, gw, 18, hex("#17122e"))
		c:on("light")
		for i = 0, 10 do c:px(gx + gw - 3 - i // 2, -31 + i, S.white(0.1)) end
	end
	c:on("color"):hline(gx, -23, gw, A.darken(wood, 0.3))
	-- lower panel and handle
	c:frame(left + 3, -11, width - 6, 8, A.lighten(wood, 0.16))
	c:hline(left + 3, -4, width - 6, A.darken(wood, 0.35))
	c:rect(left + width - 6, -12, 3, 2, S.gold)
	c:px(left + width - 4, -11, A.darken(S.gold, 0.4))
	c:hline(left, -1, width, hex("#8d86a8"))
	c:hline(left - 1, -36, width + 2, A.darken(wall, 0.35))
	c:on("color")
end

-- ------------------------------------------------------------------ on walls and roofs

--- A fire escape down the right side: landings every 20 rows from -66 upwards.
function S.escape(c, w, h)
	local top = -h
	local left = w - 30
	local y = -66
	local iron, light = S.iron, S.iron_light
	local flights = {}
	while y > top + 4 do
		flights[#flights + 1] = y
		y = y - 20
	end
	for i, fy in ipairs(flights) do
		-- the shadow the iron casts on the wall
		c:on("shade"):rect(left + 2, fy + 2, 25, 2, S.black(0.28))
		c:on("color")
		for k = 0, 15 do                       -- the flight of stairs below the landing
			local sx, sy = left + 3 + k, fy + 2 + k
			c:rect(sx, sy, 2, 1, iron)
			if k % 3 == 1 then c:hline(sx - 1, sy, 5, iron):px(sx - 1, sy - 1, light) end
		end
		c:rect(left, fy, 26, 2, iron)
		c:hline(left, fy, 26, light)
		c:hline(left, fy - 8, 26, iron)
		c:px(left, fy - 9, light):px(left + 25, fy - 9, light)
		for bar = 0, 5 do c:vline(left + bar * 5, fy - 8, 8, iron) end
		c:hline(left + 1, fy - 5, 24, S.a(iron, 0.9))
		if i == 1 then                         -- the drop ladder, drawn up
			c:vline(left + 21, fy + 2, 11, iron):vline(left + 25, fy + 2, 11, iron)
			for r = fy + 4, fy + 11, 3 do c:hline(left + 22, r, 3, light) end
		end
	end
	c:on("color")
end

--- A wooden water tank on steel legs on the roof, left side.
function S.tank(c, h)
	local top = -h
	local wood = hex("#7a5a48")
	c:on("color")
	for _, x in ipairs({ 9, 17, 25 }) do c:rect(x, top - 7, 2, 3, S.iron) end
	c:line(10, top - 5, 17, top - 7, S.iron)
	c:line(18, top - 7, 25, top - 5, S.iron)
	c:rect(8, top - 8, 21, 2, S.iron)
	c:hline(8, top - 8, 21, S.iron_light)
	c:rect(10, top - 14, 17, 6, wood)
	for x = 11, 25, 3 do c:vline(x, top - 14, 6, A.darken(wood, 0.28)) end
	c:vline(10, top - 14, 6, A.lighten(wood, 0.25)):vline(12, top - 14, 6, A.lighten(wood, 0.15))
	c:vline(25, top - 14, 6, A.darken(wood, 0.45)):vline(26, top - 14, 6, A.darken(wood, 0.45))
	c:hline(10, top - 12, 17, S.iron)
	c:hline(10, top - 9, 17, S.iron)
	local roof = hex("#8a7a98")
	c:hline(10, top - 15, 17, roof)
	c:hline(14, top - 16, 9, A.lighten(roof, 0.25))
	c:hline(20, top - 15, 7, A.darken(roof, 0.25))
	c:on("outline")
	c:vline(9, top - 14, 6, S.ink):vline(27, top - 14, 6, S.ink):px(9, top - 15, S.ink):px(27, top - 15, S.ink)
	c:hline(10, top - 16, 4, S.a(S.ink, 0.9)):hline(23, top - 16, 4, S.a(S.ink, 0.9))
	c:on("color")
end

--- A television aerial with its red lamp, right side of the roof.
function S.aerial(c, w, h)
	local top = -h
	local x = w - 18
	c:on("color"):vline(x, top - 18, 14, S.iron)
	c:vline(x + 1, top - 10, 6, S.iron_light)
	for i = 0, 2 do
		local y = top - 17 + i * 4
		c:hline(x - 6 + i, y, 13 - i * 2, S.iron)
		c:px(x - 6 + i, y - 1, S.iron):px(x + 6 - i, y - 1, S.iron)
	end
	c:line(x, top - 8, x - 6, top - 5, S.a(S.iron, 0.8))
	c:line(x, top - 8, x + 6, top - 5, S.a(S.iron, 0.8))
	c:rect(x, top - 20, 1, 2, hex("#ff4060"))
	c:on("light"):px(x - 1, top - 20, S.a(hex("#ff4060"), 0.5)):px(x + 1, top - 20, S.a(hex("#ff4060"), 0.5))
	c:on("color")
end

--- An air conditioner on the wall, 14x10 from (x, y).
function S.unit(c, x, y)
	local steel = hex("#aeb4c8")
	c:on("shade"):rect(x + 2, y + 10, 12, 2, S.black(0.3))
	c:dither(x + 4, y + 12, 3, 5, S.black(0.25), 0)
	c:on("outline"):frame(x - 1, y - 1, 14, 11, S.iron)
	c:on("color"):rect(x, y, 12, 9, steel)
	c:hline(x, y, 12, A.lighten(steel, 0.4))
	c:vline(x + 11, y, 9, A.darken(steel, 0.3))
	c:hline(x, y + 8, 12, A.darken(steel, 0.35))
	c:rect(x + 1, y + 2, 7, 5, hex("#5a5f76"))
	for sy = y + 3, y + 6, 2 do c:hline(x + 1, sy, 7, hex("#32364c")) end
	c:px(x + 9, y + 3, hex("#43ff7a")):px(x + 9, y + 5, hex("#5a5f76"))
	c:on("color")
end

--- Two air conditioners the way the street plan puts them.
function S.units(c, w, h)
	for i = 0, 1 do
		local x, y = 4 + i * (w - 20), -64 - i * 18
		if y - 8 >= -h then S.unit(c, x, y) end
	end
end

--- A drain pipe down the wall.
function S.pipe(c, x, h, wall)
	c:on("color"):vline(x, -h + 2, h - 4, A.darken(wall, 0.55))
	c:vline(x + 1, -h + 2, h - 4, A.darken(wall, 0.35))
	for y = -h + 8, -10, 17 do c:hline(x - 1, y, 4, A.darken(wall, 0.65)):hline(x - 1, y - 1, 4, A.lighten(wall, 0.1)) end
	c:hline(x, -3, 5, A.darken(wall, 0.55))
	c:on("color")
end

--- A house file of the street: draw(c, open) once per frame (frame 2: not open yet).
function S.house(name, w, frame_h, ground, frames, draw)
	A.sprite("street/" .. name, { w = w + 2, h = frame_h, frames = frames }, function(s)
		s:origin((w + 2) // 2, ground)
		for frame = 1, frames do
			local c = s:canvas(frame)
			c:shift(1, ground, function() draw(c, frame == 1) end)
		end
	end)
end

return S
