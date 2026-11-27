-- Shared helpers of the interface generators (make_ui*, make_screens*).
-- local U = dofile(here .. "lib/ui.lua")(A)

return function(A)
	local U = {}

	U.themes = { "menu", "1", "2", "3", "4", "5" }

	function U.colors(theme)
		return { bg = A.ui(theme, "bg"), bg2 = A.ui(theme, "bg2"), accent = A.ui(theme, "accent"),
			accent2 = A.ui(theme, "accent2") }
	end

	--- A grey of the tinted pictures: the game multiplies it by the colour it asks for.
	function U.grey(v, a)
		local n = math.floor(v * 255 + 0.5)
		return A.rgb(n, n, n, a and math.floor(a * 255 + 0.5) or 255)
	end

	function U.black(a) return A.rgb(0, 0, 0, math.floor(a * 255 + 0.5)) end

	--- A filled rectangle with cut corners, the shape of UITheme.chamfer.
	function U.chamfer(c, x, y, w, h, color, cut)
		cut = cut or 2
		for row = 0, h - 1 do
			local near = math.min(row, h - 1 - row)
			local inset = math.max(0, cut - near)
			c:rect(x + inset, y + row, w - inset * 2, 1, color)
		end
		return c
	end

	--- Is the pixel (px, py) inside the chamfered rectangle?
	function U.inside(px, py, x, y, w, h, cut)
		if px < x or py < y or px >= x + w or py >= y + h then return false end
		local nx = math.min(px - x, x + w - 1 - px)
		local ny = math.min(py - y, y + h - 1 - py)
		return nx + ny >= cut
	end

	--- A chamfered ring: every pixel of the outer shape that is not in the inner one;
	--- paint(x, y, side) returns its colour, side is "top", "bottom", "left" or "right".
	function U.ring(c, x, y, w, h, cut, ix, iy, iw, ih, icut, paint)
		for py = y, y + h - 1 do
			for px = x, x + w - 1 do
				if U.inside(px, py, x, y, w, h, cut) and not U.inside(px, py, ix, iy, iw, ih, icut) then
					local top, bottom = py - y, y + h - 1 - py
					local left, right = px - x, x + w - 1 - px
					local least = math.min(top, bottom, left, right)
					local side = top == least and "top" or bottom == least and "bottom"
						or left == least and "left" or "right"
					c:px(px, py, paint(px, py, side))
				end
			end
		end
		return c
	end

	--- Distance from a point to the border of a polygon {x1,y1,...} and whether it is inside.
	function U.poly_distance(points, x, y)
		local n = #points // 2
		local best, inside = math.huge, false
		for i = 1, n do
			local j = i % n + 1
			local x1, y1 = points[i * 2 - 1], points[i * 2]
			local x2, y2 = points[j * 2 - 1], points[j * 2]
			local dx, dy = x2 - x1, y2 - y1
			local len = dx * dx + dy * dy
			local t = len > 0 and math.max(0, math.min(1, ((x - x1) * dx + (y - y1) * dy) / len)) or 0
			local ex, ey = x - x1 - dx * t, y - y1 - dy * t
			best = math.min(best, math.sqrt(ex * ex + ey * ey))
			if (y1 <= y and y2 > y) or (y2 <= y and y1 > y) then
				if x < x1 + (y - y1) / dy * dx then inside = not inside end
			end
		end
		return best, inside
	end

	--- A translucent colour laid over what is painted: a drawn pixel would replace it, this
	--- mixes the two. Where nothing is painted the colour stays translucent.
	function U.over(c, x, y, w, h, color)
		local alpha = app.pixelColor.rgbaA(color) / 255
		local solid = A.alpha(color, 1)
		for py = y, y + h - 1 do
			for px = x, x + w - 1 do
				local under = c:get(px, py)
				if under then
					local mixed = A.mix(under, solid, alpha)
					c:px(px, py, A.alpha(mixed, app.pixelColor.rgbaA(under) / 255))
				else
					c:px(px, py, color)
				end
			end
		end
		return c
	end

	--- A vertical gradient with ordered dithering between the listed colours.
	local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
	function U.threshold(x, y) return (BAYER[y % 4 + 1][x % 4 + 1] + 0.5) / 16 end

	function U.gradient(c, x, y, w, h, colors)
		for row = 0, h - 1 do
			local t = h > 1 and row / (h - 1) * (#colors - 1) or 0
			local i = math.min(#colors - 1, math.floor(t) + 1)
			local part = t - (i - 1)
			for col = 0, w - 1 do
				c:px(x + col, y + row, part > U.threshold(x + col, y + row) and colors[i + 1] or colors[i])
			end
		end
		return c
	end

	return U
end
