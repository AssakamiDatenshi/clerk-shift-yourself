-- The signs over the office (scripts/markers.gd): the pointer to a task target, the "!" of
-- an assignment and of a thief, bars over people and machines, the corners round the thing
-- the action button would use and the lines of a ringing phone.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local U = dofile(here .. "lib/ui.lua")(A)

local H = A.hex
local INK = H("#0d0814")
local WHITE = A.color("pure_white")
local ARROW, HOT = H("#ffe11f"), H("#ff9a1f")
local THREAT = H("#ff1f2e")
local cos, sin, pi, floor, sqrt = math.cos, math.sin, math.pi, math.floor, math.sqrt

-- ---------------------------------------------------------------- the pointer

-- the arrow lying along +x, tip at the origin (ARROW_SHAPE of markers.gd)
local SHAPE = { 0, 0, -15, -14, -15, -6, -28, -6, -28, 6, -15, 6, -15, 14 }
local DIRECTIONS, LEVELS = 32, 3
local BOX = 76

-- frame = direction * 3 + step of the pulse; direction 0 points right, then clockwise
A.sprite("markers/arrow", { w = BOX, h = BOX, frames = DIRECTIONS * LEVELS }, function(s)
	local mid = BOX // 2
	s:origin(mid, mid)
	for dir = 0, DIRECTIONS - 1 do
		local angle = dir * 2 * pi / DIRECTIONS
		local wx, wy = cos(angle), sin(angle)
		for level = 0, LEVELS - 1 do
			local pulse = level / (LEVELS - 1)
			local size = 0.92 + 0.22 * pulse
			local points = {}
			for i = 1, #SHAPE, 2 do
				local x, y = SHAPE[i], SHAPE[i + 1]
				points[#points + 1] = mid + (wx * x - wy * y) * size
				points[#points + 1] = mid + (wy * x + wx * y) * size
			end
			local fill = A.mix(ARROW, HOT, pulse)
			local light, dim = A.lighten(fill, 0.55), A.darken(fill, 0.18)
			local c = s:canvas(dir * LEVELS + level + 1)
			for py = 0, BOX - 1 do
				for px = 0, BOX - 1 do
					local d, inside = U.poly_distance(points, px + 0.5, py + 0.5)
					if inside and d > 1.7 then
						local color = fill
						-- the side that faces the light is brighter, the other one deeper
						if d < 3.4 then
							local d2, in2 = U.poly_distance(points, px + 0.5 - 2.2, py + 0.5 - 2.2)
							if not in2 or d2 <= 1.7 then
								color = light
							else
								local d3, in3 = U.poly_distance(points, px + 0.5 + 2.2, py + 0.5 + 2.2)
								if not in3 or d3 <= 1.7 then color = dim end
							end
						end
						c:px(px, py, color)
					elseif d <= 1.8 then
						c:px(px, py, WHITE)
					elseif d <= 4.3 and not inside then
						c:px(px, py, INK)
					end
				end
			end
		end
	end
end)

-- ---------------------------------------------------------------- the "!" of an assignment

-- 12x22, origin at the top of the bar (4 px wide) of the mark
A.sprite("markers/offer", { w = 12, h = 22 }, function(s)
	s:origin(4, 2)
	local c = s:canvas(1)
	local orange = H("#ff9f1c")
	U.chamfer(c, 0, 0, 12, 22, INK, 2)
	-- the bar narrows towards its foot
	c:rect(3, 2, 6, 6, orange)
	c:rect(4, 8, 4, 5, orange)
	c:hline(4, 2, 3, H("#fff0a8"))
	c:vline(3, 3, 5, H("#ffd25c"))
	c:vline(4, 8, 4, H("#ffd25c"))
	c:vline(8, 3, 5, H("#d9660c"))
	c:vline(7, 8, 5, H("#d9660c"))
	c:hline(4, 12, 3, H("#d9660c"))
	c:rect(4, 15, 4, 5, orange)
	c:hline(4, 15, 3, H("#fff0a8"))
	c:vline(4, 16, 3, H("#ffd25c"))
	c:hline(5, 19, 3, H("#d9660c"))
	c:vline(7, 16, 3, H("#d9660c"))
end)

-- ---------------------------------------------------------------- the "!!" of a rush assignment

-- 20x22, a doubled "!" in hot pink; origin keeps its middle where the middle of the plain "!" is
A.sprite("markers/rush", { w = 20, h = 22 }, function(s)
	s:origin(8, 2)
	local c = s:canvas(1)
	local pink, light, hi, dark = H("#ff3d8b"), H("#ffd0e4"), H("#ff8cbc"), H("#b8155a")
	U.chamfer(c, 0, 0, 20, 22, INK, 2)
	for _, x in ipairs({ 0, 8 }) do
		c:rect(x + 3, 2, 6, 6, pink)
		c:rect(x + 4, 8, 4, 5, pink)
		c:hline(x + 4, 2, 3, light)
		c:vline(x + 3, 3, 5, hi)
		c:vline(x + 4, 8, 4, hi)
		c:vline(x + 8, 3, 5, dark)
		c:vline(x + 7, 8, 5, dark)
		c:hline(x + 4, 12, 3, dark)
		c:rect(x + 4, 15, 4, 5, pink)
		c:hline(x + 4, 15, 3, light)
		c:vline(x + 4, 16, 3, hi)
		c:hline(x + 5, 19, 3, dark)
		c:vline(x + 7, 16, 3, dark)
	end
end)

-- ---------------------------------------------------------------- the "!" over a thief

-- frame 1 lit, frame 2 dim; origin at the top middle of the bar
A.sprite("markers/thief", { w = 24, h = 42, frames = 2 }, function(s)
	local mx, my = 12, 4
	s:origin(mx, my)
	local body = { mx - 7, my, mx + 7, my, mx + 4, my + 20, mx - 4, my + 20 }
	local dot = { mx - 5, my + 24, mx + 5, my + 24, mx + 5, my + 33, mx - 5, my + 33 }
	for frame = 1, 2 do
		local lit = frame == 1
		local c = s:canvas(frame)
		local fill = lit and THREAT or H("#5c0f18")
		local ring = lit and WHITE or H("#c8a0a8")
		for py = 0, 41 do
			for px = 0, 23 do
				local d1, in1 = U.poly_distance(body, px + 0.5, py + 0.5)
				local d2, in2 = U.poly_distance(dot, px + 0.5, py + 0.5)
				if in1 or in2 then
					local d = in1 and d1 or d2
					local color = fill
					if d < 2 then
						color = (px < mx) and A.lighten(fill, lit and 0.35 or 0.15) or A.darken(fill, 0.25)
					end
					c:px(px, py, color)
				elseif d1 <= 1.6 or d2 <= 1.6 then
					c:px(px, py, ring)
				elseif d1 <= 3.7 or d2 <= 3.7 then
					c:px(px, py, INK)
				end
			end
		end
		if lit then
			c:vline(mx - 4, my + 2, 9, H("#ffb0b8"))
			c:rect(mx - 3, my + 26, 2, 2, H("#ffb0b8"))
		end
	end
end)

-- ---------------------------------------------------------------- bars

-- the socket of a bar over a person or a machine, 34x7 (the bar inside is 32x5)
A.sprite("markers/bar_back", { w = 34, h = 7 }, function(s)
	local c = s:canvas(1)
	U.chamfer(c, 0, 0, 34, 7, INK, 1)
	c:rect(1, 1, 32, 5, H("#241c34"))
	c:hline(1, 1, 32, H("#17111f"))
	for x = 8, 26, 8 do c:vline(x, 3, 3, H("#342a48")) end
end)

-- its filling: frame 1 a theft, frame 2 a machine at work, frame 3 ready
A.sprite("markers/bar_fill", { w = 8, h = 5, frames = 3 }, function(s)
	s:patch(1, 1, 1, 1)
	for frame, hex in ipairs({ "#ff4d5a", "#ffd14d", "#7dff9a" }) do
		local c = s:canvas(frame)
		local color = H(hex)
		c:rect(0, 0, 8, 5, color)
		c:hline(0, 0, 8, A.lighten(color, 0.5))
		c:hline(0, 4, 8, A.darken(color, 0.35))
		c:vline(7, 1, 3, A.lighten(color, 0.3))
	end
end)

-- ---------------------------------------------------------------- corners and the phone

-- frames: top left, top right, bottom left, bottom right; white, tinted by the game
A.sprite("markers/corners", { w = 9, h = 9, frames = 4 }, function(s)
	s:tint()
	for frame = 1, 4 do
		local c = s:canvas(frame)
		c:rect(0, 0, 9, 4, INK)
		c:rect(0, 0, 4, 9, INK)
		c:rect(1, 1, 7, 2, WHITE)
		c:rect(1, 1, 2, 7, WHITE)
		c:hline(2, 2, 6, U.grey(0.8))
		c:vline(2, 3, 5, U.grey(0.8))
		if frame == 2 or frame == 4 then c:flip() end
		if frame >= 3 then
			for _, img in pairs(c.images) do
				local copy = Image(img)
				for y = 0, 8 do
					for x = 0, 8 do img:drawPixel(x, y, copy:getPixel(x, 8 - y)) end
				end
			end
		end
	end
end)

-- frame 1 rings to the left, frame 2 to the right; the middle of the phone is the origin
A.sprite("markers/ring", { w = 15, h = 16, frames = 2 }, function(s)
	local c = s:canvas(2)
	local color = H("#ffd14d")
	for i = 0, 2 do
		local x, y, h = 1 + i * 5, 1 + i * 2, 14 - i * 4
		c:rect(x - 1, y - 1, 5, h + 2, INK)
		c:rect(x, y, 3, h, color)
		c:vline(x, y, h, H("#fff2b0"))
		c:vline(x + 2, y + 1, h - 1, H("#d99a1c"))
	end
	local left = s:canvas(1)
	for i = 0, 2 do
		local x, y, h = 11 - i * 5, 1 + i * 2, 14 - i * 4
		left:rect(x - 1, y - 1, 5, h + 2, INK)
		left:rect(x, y, 3, h, color)
		left:vline(x, y, h, H("#fff2b0"))
		left:vline(x + 2, y + 1, h - 1, H("#d99a1c"))
	end
end)

A.done()
