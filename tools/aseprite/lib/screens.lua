-- Shared helpers of the screen and shop generators (make_screens*, make_shops*).
-- local S = dofile(here .. "lib/screens.lua")(A)

return function(A)
	local U = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "ui.lua")(A)
	local S = { U = U }
	local H, floor, sqrt = A.hex, math.floor, math.sqrt
	local INK = A.color("ink")
	S.ink = INK

	function S.hash(x, y) return ((x * 73856093) ~ (y * 19349663)) % 997 end

	--- Colour with an alpha 0..1 from "rrggbb".
	function S.a(hex, alpha) return A.alpha(H(hex), alpha) end

	--- An outlined object: fn draws on a scratch canvas of w x h (with a 1 px border round it
	--- for the outline), which is then pasted so that its (0, 0) lands at (x, y).
	function S.obj(c, x, y, w, h, fn, ink)
		local o = A.canvas(w + 2, h + 2)
		o:shift(1, 1, fn)
		o:outline(ink or INK)
		c:paste(o, x - 1, y - 1)
		c:on("color")
	end

	--- A translucent colour over what is painted, on the current layer.
	function S.over(c, x, y, w, h, color) U.over(c, x, y, w, h, color) end

	--- Translucent polygon laid on the light layer.
	function S.beam(c, points, color)
		local layer = c.current
		c:on("light"):poly(points, color)
		c.current = layer
	end

	--- A soft round glow on the light layer: rings of rising strength.
	function S.glow(c, cx, cy, rx, ry, hex, strength, steps)
		local layer = c.current
		c:on("light")
		steps = steps or 4
		for py = cy - ry, cy + ry - 1 do
			for px = cx - rx, cx + rx - 1 do
				local d = sqrt(((px + 0.5 - cx) / rx) ^ 2 + ((py + 0.5 - cy) / ry) ^ 2)
				if d < 1 then
					local level = floor((1 - d) * steps + U.threshold(px, py))
					if level > 0 then
						local there = c:get(px, py, "light")
						if not there then c:px(px, py, S.a(hex, strength * level / steps)) end
					end
				end
			end
		end
		c.current = layer
	end

	--- Sparse darker and lighter pixels over a flat area (grain).
	function S.grain(c, x, y, w, h, base, amount, share)
		for py = y, y + h - 1 do
			for px = x, x + w - 1 do
				local v = S.hash(px, py)
				if v < (share or 25) then c:px(px, py, A.darken(base, amount or 0.08))
				elseif v > 997 - (share or 25) then c:px(px, py, A.lighten(base, amount or 0.08)) end
			end
		end
	end

	--- A wooden surface: boards of the given height with seams, highlights and knots.
	function S.wood(c, x, y, w, h, base, board)
		board = board or 12
		c:rect(x, y, w, h, base)
		local row = 0
		for top = y, y + h - 1, board do
			local tall = math.min(board, y + h - top)
			local tone = row % 2 == 0 and base or A.darken(base, 0.07)
			c:rect(x, top, w, tall, tone)
			c:hline(x, top, w, A.darken(base, 0.4))
			if tall > 2 then c:hline(x, top + 1, w, A.lighten(tone, 0.1)) end
			for i = 0, w // 9 do
				local gx = x + (S.hash(i, row + 3) * 7 + i * 9) % w
				local gy = top + 3 + S.hash(row, i) % math.max(1, tall - 4)
				local len = 4 + S.hash(i * 3, row) % 14
				if gy < top + tall then
					c:hline(gx, gy, math.min(len, x + w - gx), i % 3 == 0 and A.lighten(tone, 0.12) or A.darken(tone, 0.14))
				end
			end
			for i = 0, w // 90 do
				local sx = x + (S.hash(row + 9, i) + i * 90) % w
				c:vline(sx, top + 1, tall - 1, A.darken(base, 0.35))
			end
			row = row + 1
		end
	end

	--- A brick wall: bricks bw x bh with mortar, alternating shades.
	function S.bricks(c, x, y, w, h, mortar, tones, bw, bh)
		c:rect(x, y, w, h, mortar)
		for row = 0, (h - 1) // bh do
			local shift = (row % 2) * (bw // 2)
			for i = -1, w // bw + 1 do
				local bx = x + i * bw - shift
				local from, to = math.max(x, bx + 1), math.min(x + w, bx + bw)
				local top = y + row * bh
				local tall = math.min(bh - 1, y + h - top)
				if to > from and tall > 0 then
					local tone = tones[S.hash(i + 11, row + 5) % #tones + 1]
					c:rect(from, top, to - from, tall, tone)
					c:hline(from, top, to - from, A.lighten(tone, 0.1))
					if tall > 2 then c:hline(from, top + tall - 1, to - from, A.darken(tone, 0.2)) end
					if S.hash(i, row) % 7 == 0 and to - from > 6 then
						c:rect(from + 3, top + 2, 3, 2, A.darken(tone, 0.14))
					end
				end
			end
		end
	end

	--- A tower of a distant city with lit windows.
	function S.tower(c, x, base_y, w, h, body, rim, lit, seed, win_w, win_h, step_x, step_y)
		c:rect(x, base_y - h, w, h, body)
		c:hline(x, base_y - h, w, rim)
		c:vline(x, base_y - h + 1, h - 1, A.mix(body, rim, 0.5))
		for row = 0, (h - step_y) // step_y do
			for col = 0, (w - 4) // step_x - 1 do
				local wx, wy = x + 4 + col * step_x, base_y - h + 6 + row * step_y
				if wy + win_h < base_y then
					if (seed * 3 + row * 5 + col * 7) % 6 == 0 then
						c:rect(wx, wy, win_w, win_h, lit)
						c:hline(wx, wy, win_w, A.lighten(lit, 0.35))
					else
						c:rect(wx, wy, win_w, win_h, A.darken(body, 0.18))
					end
				end
			end
		end
	end

	return S
end
