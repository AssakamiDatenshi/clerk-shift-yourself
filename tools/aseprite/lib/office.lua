-- Shared helpers of the office generators (make_office_*.lua): floor tiles, walls, furniture
-- and decor of assets/sprites/tiles. Everything is drawn in cell coordinates: (0,0) is the
-- top-left corner of the 32x32 cell, tall things reach into negative y.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "clerk.lua")

local O = { A = A }
local pc = app.pixelColor
local lt, dk, mix, alpha = A.lighten, A.darken, A.mix, A.alpha
O.lt, O.dk, O.mix, O.alpha = lt, dk, mix, alpha
O.INK = A.color("ink")

O.ALL = "12345"

--- One source file art_src/tiles/<name>.aseprite.
--- o: floors = "123" (layer groups) or nil (one drawing for all floors, colours of o.lv),
--- w, h, ox, oy (the cell inside the frame), frames, tags = { names }, foot = { x, w }.
--- draw(c, p, level, look, tag): level 0..4, look counts from 0, p(key) is a floor colour.
function O.tile(name, o, draw)
	local groups, tags
	if o.floors then
		groups = {}
		for n in o.floors:gmatch("%d") do groups[#groups + 1] = n end
	end
	local frames = o.frames or 1
	if o.tags then
		tags = {}
		for _, t in ipairs(o.tags) do tags[#tags + 1] = { t, frames } end
	end
	local ox, oy = o.ox or 0, o.oy or 0
	A.sprite("tiles/" .. name, { w = o.w or 32, h = o.h or 32, frames = frames, tags = tags,
		groups = groups }, function(s)
		if not o.noorigin then s:origin(ox, oy) else s.ox, s.oy = ox, oy end
		if o.foot then s:foot(o.foot[1], o.foot[2]) end
		for _, group in ipairs(groups or { "" }) do
			local floor = group == "" and (o.lv or 1) or tonumber(group)
			local base = A.floor(floor)
			local cache = {}
			local function p(key)
				local v = cache[key]
				if not v then v = base(key); cache[key] = v end
				return v
			end
			for _, tag in ipairs(o.tags or { false }) do
				for frame = 1, frames do
					local c = s:canvas { group = group ~= "" and group or nil, tag = tag or nil, frame = frame }
					c:shift(ox, oy, function() draw(c, p, floor - 1, frame - 1, tag or nil) end)
					c:on("color")
				end
			end
		end
	end)
end

-- ------------------------------------------------------------------ pixels by layer

-- removes highlights that a darker pixel drawn later has to cover (light lies on top)
local function dim(c, x, y, w, h)
	local img = c.images.light
	if not img then return end
	for py = y + c.oy, y + h - 1 + c.oy do
		for px = x + c.ox, x + w - 1 + c.ox do
			if px >= 0 and py >= 0 and px < c.w and py < c.h then img:drawPixel(px, py, A.clear) end
		end
	end
end

local function on(c, layer, x, y, w, h, color)
	if w <= 0 or h <= 0 or pc.rgbaA(color) == 0 then return end
	x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
	if layer == "outline" or layer == "shade" then dim(c, x, y, w, h) end
	c:on(layer):rect(x, y, w, h, color)
	c:on("color")
end

--- body colour
function O.F(c, x, y, w, h, color) on(c, "color", x, y, w, h, color) end
--- shadow tone over the body
function O.S(c, x, y, w, h, color) on(c, "shade", x, y, w, h, color) end
--- highlight over the body
function O.L(c, x, y, w, h, color) on(c, "light", x, y, w, h, color) end
--- dark contour
function O.I(c, x, y, w, h, color) on(c, "outline", x, y, w, h, color or O.INK) end

local F, S, L, I = O.F, O.S, O.L, O.I

--- An outlined block: ink contour with soft corners, lit top and left, shaded bottom and right.
--- opt: r (corner cut, default 1), flat (no shading), top (rows of light), bottom (rows of
--- shade), ink.
function O.block(c, x, y, w, h, color, opt)
	opt = opt or {}
	local r = opt.r or 1
	local ink = opt.ink or O.INK
	F(c, x, y, w, h, color)
	I(c, x, y - 1, w, 1, ink)
	I(c, x, y + h, w, 1, ink)
	I(c, x - 1, y, 1, h, ink)
	I(c, x + w, y, 1, h, ink)
	if r == 0 then
		for _, q in ipairs({ { x - 1, y - 1 }, { x + w, y - 1 }, { x - 1, y + h }, { x + w, y + h } }) do
			I(c, q[1], q[2], 1, 1, ink)
		end
	elseif w > 2 and h > 2 then
		I(c, x, y, 1, 1, ink)
		I(c, x + w - 1, y, 1, 1, ink)
		I(c, x, y + h - 1, 1, 1, ink)
		I(c, x + w - 1, y + h - 1, 1, 1, ink)
	end
	if opt.flat then return end
	local top = opt.top or (h >= 6 and 2 or 1)
	local bottom = opt.bottom or (h >= 6 and 2 or 1)
	if h > 2 then
		local m = r > 0 and 1 or 0
		L(c, x + m, y, w - 2 * m, 1, lt(color, 0.3))
		if top > 1 then L(c, x, y + 1, w, 1, lt(color, 0.14)) end
		if bottom > 1 then S(c, x, y + h - 2, w, 1, dk(color, 0.14)) end
		S(c, x + m, y + h - 1, w - 2 * m, 1, dk(color, 0.3))
		if w >= 5 and h >= 5 then
			L(c, x, y + 1, 1, h - 3, lt(color, 0.14))
			S(c, x + w - 1, y + 1, 1, h - 2, dk(color, 0.2))
		end
	end
end

--- A recessed panel: dark upper and left edge, light lower edge.
function O.inset(c, x, y, w, h, color)
	F(c, x, y, w, h, color)
	S(c, x, y, w, 1, dk(color, 0.34))
	S(c, x, y + 1, 1, h - 1, dk(color, 0.2))
	L(c, x + 1, y + h - 1, w - 1, 1, lt(color, 0.22))
end

--- A raised panel without a contour.
function O.raised(c, x, y, w, h, color)
	F(c, x, y, w, h, color)
	L(c, x, y, w, 1, lt(color, 0.24))
	L(c, x, y + 1, 1, h - 2, lt(color, 0.12))
	S(c, x, y + h - 1, w, 1, dk(color, 0.28))
	S(c, x + w - 1, y + 1, 1, h - 2, dk(color, 0.18))
end

--- Rows of a filled ellipse: calls fn(x, y, w) for every row.
function O.rows(cx, cy, rx, ry, fn)
	for row = -ry, ry - 1 do
		local t = (row + 0.5) / ry
		local half = math.floor(rx * math.sqrt(math.max(0, 1 - t * t)) + 0.5)
		if half > 0 then fn(cx - half, cy + row, half * 2) end
	end
end

function O.oval(c, cx, cy, rx, ry, color, layer)
	O.rows(cx, cy, rx, ry, function(x, y, w) on(c, layer or "color", x, y, w, 1, color) end)
end

--- An ellipse with a contour, shaded to the lower right and lit to the upper left.
function O.ball(c, cx, cy, rx, ry, color, opt)
	opt = opt or {}
	O.rows(cx, cy, rx + 1, ry + 1, function(x, y, w) I(c, x, y, w, 1, opt.ink) end)
	O.oval(c, cx, cy, rx, ry, color)
	if opt.flat then return end
	O.rows(cx, cy, rx, ry, function(x, y, w)
		for i = x, x + w - 1 do
			local dx, dy = (i + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
			local lit = dx * 0.6 + dy
			if lit > 0.62 then S(c, i, y, 1, 1, dk(color, lit > 0.95 and 0.34 or 0.18))
			elseif lit < -0.72 then L(c, i, y, 1, 1, lt(color, 0.24)) end
		end
	end)
end

--- A deterministic number 0..n-1 out of the arguments.
function O.hash(n, a, b, d)
	local v = (a or 0) * 73856093 ~ (b or 0) * 19349663 ~ (d or 0) * 83492791
	v = (v ~ (v >> 13)) * 1274126177
	v = v ~ (v >> 16)
	return (v & 0x7fffffff) % n
end

--- Single pixels of the list { {x, y}, ... }.
function O.dots(c, layer, color, list)
	for _, q in ipairs(list) do on(c, layer, q[1], q[2], 1, 1, color) end
end

--- A line one pixel thick on a layer.
function O.line(c, layer, x0, y0, x1, y1, color)
	c:on(layer):line(x0, y0, x1, y1, color)
	c:on("color")
end

--- Grain of a wooden surface: short streaks of a darker and a lighter tone.
function O.grain(c, x, y, w, h, color, seed, n)
	for i = 1, n or math.max(1, w * h // 40) do
		local len = 3 + O.hash(6, seed, i, 1)
		local gx = x + O.hash(math.max(1, w - len), seed, i, 2)
		local gy = y + O.hash(h, seed, i, 3)
		S(c, gx, gy, math.min(len, w), 1, dk(color, 0.13))
		if gy + 1 < y + h and i % 2 == 0 then L(c, gx + 1, gy + 1, math.max(1, len - 3), 1, lt(color, 0.09)) end
	end
end

--- A sheet of paper with lines of text.
function O.sheet(c, x, y, w, h, p, lines)
	O.block(c, x, y, w, h, p("paper"), { r = 0, flat = true })
	S(c, x, y + h - 1, w, 1, dk(p("paper"), 0.16))
	S(c, x + w - 1, y, 1, h - 1, dk(p("paper"), 0.1))
	for i = 0, (lines or ((h - 2) // 2)) - 1 do
		local ly = y + 1 + i * 2
		if ly < y + h - 1 then
			local lw = math.max(1, w - 2 - (i * 3) % 3)
			S(c, x + 1, ly, lw, 1, mix(p("paper_ink"), p("paper"), 0.15))
		end
	end
end

--- A mug of width 4: body, handle, coffee inside.
function O.mug(c, x, y, color, steam, shine)
	O.block(c, x, y, 4, 5, color, { r = 1, top = 1, bottom = 1 })
	S(c, x + 1, y, 2, 1, A.hex("#4a2a1e"))
	I(c, x + 5, y + 1, 1, 3)
	F(c, x + 4, y + 1, 1, 1, color)
	F(c, x + 4, y + 3, 1, 1, dk(color, 0.2))
	L(c, x + 1, y + 2, 1, 2, lt(color, 0.35))
	if steam then
		L(c, x + 1, y - 4, 1, 2, shine)
		L(c, x + 2, y - 3, 1, 2, alpha(shine, 0.35))
	end
end

--- Legs of a table: a dark post with a lit left edge.
function O.leg(c, x, y, w, h, color)
	F(c, x, y, w, h, color)
	L(c, x, y, 1, h - 1, lt(color, 0.18))
	S(c, x, y + h - 1, w, 1, dk(color, 0.35))
	I(c, x - 1, y, 1, h)
	I(c, x + w, y, 1, h)
	I(c, x, y + h, w, 1)
end

return O
