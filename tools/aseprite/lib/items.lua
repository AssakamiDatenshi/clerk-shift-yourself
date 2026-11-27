-- Shared helpers of the item and effect generators (make_items*, make_fx*).
-- local I = dofile(here .. "lib/items.lua")(A)

return function(A)
	local I = {}

	I.ink = A.color("ink")

	local function cut_at(row, h, cut)
		return math.max(0, cut - math.min(row, h - 1 - row))
	end

	--- A filled rectangle with cut corners.
	function I.chamfer(c, x, y, w, h, color, cut)
		for row = 0, h - 1 do
			local inset = cut_at(row, h, cut or 1)
			c:rect(x + inset, y + row, w - inset * 2, 1, color)
		end
		return c
	end

	--- A block with an ink outline inside its own rectangle, lit from the upper left:
	--- options cut (corner), ink, hi (lit rows on top), lo (shaded rows at the bottom).
	function I.block(c, x, y, w, h, base, o)
		o = o or {}
		local cut, hi, lo = o.cut or 1, o.hi or 1, o.lo or 2
		c:on("color")
		I.chamfer(c, x, y, w, h, o.ink or I.ink, cut)
		I.chamfer(c, x + 1, y + 1, w - 2, h - 2, base, math.max(0, cut - 1))
		local r = A.ramp(base)
		c:on("shade")
		local inset = math.max(0, cut - 1)
		if hi > 0 then c:rect(x + 1 + inset, y + 1, w - 2 - inset * 2, hi, r.light) end
		c:vline(x + 1, y + 1 + hi + inset, h - 2 - hi - inset * 2, r.light)
		if lo > 0 then c:rect(x + 1 + inset, y + h - 1 - lo, w - 2 - inset * 2, lo, r.shade) end
		c:vline(x + w - 2, y + 1 + hi + inset, h - 2 - hi - lo - inset * 2, r.shade)
		c:on("color")
		return c
	end

	--- A sunk field (screen, slot): ink ring, shadow on top, a faint lit lip below.
	function I.well(c, x, y, w, h, base, cut)
		c:on("color")
		I.chamfer(c, x, y, w, h, I.ink, cut or 1)
		I.chamfer(c, x + 1, y + 1, w - 2, h - 2, base, 0)
		c:on("shade")
		c:rect(x + 1, y + 1, w - 2, 1, A.darken(base, 0.35))
		c:vline(x + 1, y + 2, h - 3, A.darken(base, 0.2))
		c:rect(x + 2, y + h - 2, w - 3, 1, A.lighten(base, 0.12))
		c:on("color")
		return c
	end

	--- A small screw head.
	function I.screw(c, x, y, base)
		c:on("light")
		c:px(x, y, A.lighten(base, 0.5)):px(x + 1, y, A.lighten(base, 0.2))
		c:px(x, y + 1, A.darken(base, 0.25)):px(x + 1, y + 1, A.darken(base, 0.5))
		c:on("color")
		return c
	end

	--- A picture of one still piece: size w x h, origin at (ox, oy); draw(c) paints each frame
	--- (draw(c, frame) with options.frames).
	function I.piece(path, w, h, o, draw)
		o = o or {}
		A.sprite(path, { w = w, h = h, frames = o.frames or 1, groups = o.groups }, function(s)
			if o.origin then s:origin(o.origin[1], o.origin[2]) end
			if o.patch then
				local p = o.patch
				if type(p) == "number" then p = { p, p, p, p } end
				s:patch(p[1], p[2], p[3], p[4])
			end
			if o.tint then s:tint() end
			for _, group in ipairs(o.groups or { "" }) do
				for frame = 1, o.frames or 1 do
					draw(s:canvas { group = group ~= "" and group or nil, frame = frame }, frame, group)
				end
			end
		end)
	end

	return I
end
