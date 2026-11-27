-- The rig of the characters: one person = a "spec" (colours and habits from the looks of
-- the game plus small individual features) drawn in any of the animations.
--
-- A painter is a table of canvases, one per part. Colleagues use one canvas (and a scratch
-- one for what is in front of the face); the hero gets a canvas per layer, so that the
-- game can put suits, faces, haircuts, glasses, watches and car things together:
--   body, pads, head, hair, glasses, front, watch, key, case, pin
--
-- Frames are 32x32, feet on row 30. Directions: down, left, up ("right" is left mirrored).

local R = {}

function R.init(A)
	local C = {}
	local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
	local HAIR = dofile(here .. "characters_hair.lua")
	C.HAIR = HAIR

	local ink = A.color("ink")
	local eye_dark = A.color("eye")
	local white = A.color("pure_white")
	local paper = A.color("paper")
	local paper_ink = A.color("paper_ink")
	local gold = A.color("gold")
	local gold_light = A.color("gold_light")
	C.ink = ink

	local function hx(text) return A.hex(text) end
	local function luma(c)
		local pc = app.pixelColor
		return pc.rgbaR(c) * 0.3 + pc.rgbaG(c) * 0.55 + pc.rgbaB(c) * 0.15
	end

	-- cloth gets brighter highlights when it is nearly black, so that folds still read
	local function cloth(color)
		local r = A.ramp(color)
		if luma(color) < 60 then
			r.light, r.shine = A.lighten(color, 0.16), A.lighten(color, 0.34)
			r.shade, r.dark = A.darken(color, 0.28), A.darken(color, 0.5)
		end
		return r
	end

	local function seed_of(id)
		local h = 2166136261
		for i = 1, #id do h = ((h ~ id:byte(i)) * 16777619) % 4294967296 end
		return h
	end

	local function is_color(text)
		return type(text) == "string" and text:sub(1, 1) == "#" and not (#text == 9 and text:sub(8, 9) == "00")
	end

	--- look: a table with the fields of a look of scripts/looks.gd (colours as "#rrggbbaa").
	--- extra: individual features that only the art adds (see make_characters_staff.lua).
	function C.spec(id, look, extra)
		local s = {}
		for k, v in pairs(look) do s[k] = v end
		s.id = id
		s.seed = seed_of(id)
		local function pick(n, salt) return (s.seed >> (salt * 3)) % n end
		s.pick = pick
		s.skin = A.ramp(hx(look.skin))
		local hair = hx(look.hair)
		local h = A.ramp(hair)
		h.light = A.lighten(hair, luma(hair) < 55 and 0.24 or 0.30)
		h.shade = A.darken(hair, 0.22)
		h.dark = A.darken(hair, 0.42)
		s.hair = h
		s.shirt = cloth(hx(look.shirt))
		s.pants = cloth(hx(look.pants))
		s.shoes = cloth(hx(look.shoes))
		s.accent = is_color(look.accent) and cloth(hx(look.accent)) or cloth(A.darken(hx(look.shirt), 0.3))
		s.inner = cloth(is_color(look.inner) and hx(look.inner) or A.color("white"))
		s.tie = is_color(look.tie) and cloth(hx(look.tie)) or nil
		s.mug = is_color(look.mug) and cloth(hx(look.mug)) or nil
		s.scarf = is_color(look.scarf) and cloth(hx(look.scarf)) or nil
		s.headband = is_color(look.headband) and cloth(hx(look.headband)) or nil
		s.style = HAIR.NAMES[look.style or 1]
		s.hw = look.hw or 6
		s.x0 = 16 - s.hw
		s.w = s.hw * 2
		s.female = look.female or false
		s.mood = look.mood or "neutral"
		s.posture = look.posture or ""
		s.glasses = look.glasses or 0
		s.beard = look.beard or 0
		s.desk = look.desk or 0
		s.top = look.top or "shirt"
		-- individual features
		s.face_shape = ({ "round", "square", "narrow", "round" })[pick(4, 1) + 1]
		s.eyes = pick(4, 2)
		s.brows = pick(3, 3)
		s.nose = pick(4, 4)
		s.lips = hx(s.female and ({ "#b8434f", "#c4356a", "#a83e4c", "#8e3a62" })[pick(4, 5) + 1] or "#7a3b3b")
		s.mole = pick(7, 6) == 3
		s.blush = s.female and pick(2, 7) == 0
		s.pocket = pick(3, 8)
		s.skirt = pick(3, 9)
		s.heels = s.female and pick(3, 2) == 1
		s.trim = pick(4, 5)
		s.folder = pick(3, 4)
		s.gesture = s.scarf and "gossip" or s.mood == "smile" and "clasp"
			or (s.mood == "stern" or s.mood == "grumpy") and "finger" or "open"
		for k, v in pairs(extra or {}) do s[k] = v end
		return s
	end

	-- ------------------------------------------------------------ small things

	local function framed(c, x, y, w, h, color)
		c:on("outline"):frame(x - 1, y - 1, w + 2, h + 2, ink):on("color")
		c:rect(x, y, w, h, color)
	end

	local function sheet(c, s, x, y, w, h, row)
		if s.folder == 1 then   -- a manila folder with a sheet peeping out
			local manila = A.ramp(hx("#e0b866"))
			c:rect(x + 1, y - 1, w - 3, 1, paper)
			c:rect(x, y, w, h, manila.base)
			c:hline(x, y, w, manila.light)
			c:vline(x + w - 1, y + 1, h - 1, manila.shade)
			if h > 3 then
				c:rect(x + 2, y + 2, w - 5, 2, paper)
				c:hline(x + 3, y + 3, w - 7, paper_ink)
			end
		else
			c:rect(x, y, w, h, paper)
			c:vline(x + w - 1, y, h, A.darken(paper, 0.12))
			for line = 0, (h - 2) // 2 - 1 do
				c:hline(x + 1, y + 1 + line * 2, w - 3 - (line + (row or 0)) % 3, paper_ink)
			end
			if s.folder == 2 and w > 5 then c:rect(x + w - 3, y, 1, 2, hx("#e63946")) end
		end
	end

	local function paper_prop(c, s, x, y, w, h, row)
		c:on("outline"):frame(x - 1, y - 1, w + 2, h + 2, ink):on("color")
		sheet(c, s, x, y, w, h, row)
	end

	local function mug_prop(c, s, x, y, steam)
		local m = s.mug or A.ramp(A.color("red"))
		framed(c, x, y, 4, 4, m.base)
		c:hline(x, y, 4, hx("#5a3a2b"))
		c:vline(x + 3, y + 1, 3, m.shade)
		c:px(x + 1, y + 2, m.shine)
		if s.mug_band then c:hline(x, y + 2, 4, s.mug_band) end
		c:vline(x + 4, y + 1, 2, m.base)
		if steam then c:on("light"):px(x + 1, y - 2 - steam % 2, A.alpha(white, 0.55)):on("color") end
	end

	-- ------------------------------------------------------------ legs

	local function legs_front(c, s, step)
		local lift = { step == 2 and 2 or 0, step == 0 and 2 or 0 }
		for i, x in ipairs({ 12, 17 }) do
			local up = lift[i]
			if s.female then
				local skin = s.skin
				c:rect(x, 25, 3, 4 - up, s.stockings or skin.base)
				c:on("shade"):vline(x + (i == 1 and 2 or 0), 26, 3 - up, s.stockings and A.darken(s.stockings, 0.25) or skin.shade):on("color")
			else
				c:rect(x, 25, 3, 4 - up, s.pants.base)
				c:on("shade"):vline(x + (i == 1 and 2 or 0), 25, 4 - up, s.pants.shade):on("color")
				if s.suit then
					if s.suit == "suit_pinstripe" then
						c:vline(x + 1, 25, 4 - up, A.lighten(s.pants.base, 0.38))
					elseif s.suit == "suit_start" then   -- too short: pale socks
						c:hline(x, 28 - up, 3, hx("#d9d4c0"))
						c:px(x + 1, 26, s.pants.dark)
					else
						c:on("light"):vline(x + 1, 26, 3 - up, s.pants.light):on("color")
					end
				else
					c:on("light"):px(x + (i == 1 and 0 or 2), 27 - up, s.pants.light):on("color")
				end
			end
			local sx = i == 1 and 11 or 17
			if s.female and s.heels then
				c:rect(sx + (i == 1 and 1 or 0), 29 - up, 3, 2, s.shoes.base)
				c:px(sx + (i == 1 and 0 or 3), 30 - up, s.shoes.base)
				c:px(x + 1, 29 - up, s.skin.base)
				c:on("light"):px(x, 29 - up, s.shoes.shine):on("color")
			else
				c:rect(sx, 29 - up, 4, 2, s.shoes.base)
				c:erase(i == 1 and sx or sx + 3, 29 - up, 1, 1)
				c:on("light"):px(x, 29 - up, s.shoes.shine):on("color")
				c:on("shade"):hline(sx + (i == 1 and 2 or 0), 30 - up, 2, s.shoes.shade):on("color")
			end
		end
	end

	local function legs_side(c, s, step)
		local front, back, up = 14, 15, 0
		if step == 0 then front, back = 11, 18 elseif step == 2 then front, back = 18, 11 end
		if step == 1 or step == 3 then up = 1 end
		local base = s.female and (s.stockings or s.skin.base) or s.pants.base
		local function leg(x, lift, far, thigh)
			local color = far and A.darken(base, 0.26) or base
			local shoe = far and s.shoes.shade or s.shoes.base
			-- a slanted leg from the hip (x 14) to the foot
			for row = 25, 28 - lift do
				local at = math.floor(thigh + (x - thigh) * (row - 24) / (4 - lift) + 0.5)
				c:rect(at, row, 3, 1, color)
				if s.suit == "suit_pinstripe" and not far then c:px(at + 1, row, A.lighten(base, 0.38)) end
			end
			if s.suit == "suit_start" then c:rect(x, 28 - lift, 3, 1, hx("#d9d4c0")) end
			c:rect(x - 2, 29 - lift, 5, 2, shoe)
			c:erase(x - 2, 29 - lift, 1, 1)
			if s.female and s.heels then
				c:erase(x, 30 - lift, 2, 1)
			end
			if not far then c:on("light"):px(x - 1, 29 - lift, s.shoes.shine):on("color") end
		end
		if step == 0 or step == 2 then
			leg(back, 0, true, 15)
			leg(front, 0, false, 13)
		else
			leg(back, up, true, 14)
			leg(front, 0, false, 14)
		end
	end

	-- ------------------------------------------------------------ torso, front and back

	local function skirt_front(c, s, y, back)
		local p = s.pants
		c:rect(11, 23 + y, 10, 1, p.shade)
		c:rect(11, 24 + y, 10, 1, p.base)
		c:rect(10, 25 + y, 12, 1, p.base)
		if s.skirt ~= 0 then c:rect(10, 24 + y, 12, 1, p.base) end
		c:on("light"):hline(12, 24 + y, 3, p.light):px(11, 25 + y, p.light):on("color")
		c:on("shade"):vline(20, 24 + y, 2, p.shade):px(21, 25 + y, p.shade)
		if s.skirt == 1 then          -- pleats
			c:vline(13, 24 + y, 2, p.shade):vline(16, 24 + y, 2, p.shade):vline(19, 24 + y, 2, p.shade)
		elseif s.skirt == 2 then      -- a seam and a slit
			c:vline(16, 24 + y, 2, p.shade)
			c:px(back and 15 or 16, 25 + y, p.dark)
		else
			c:vline(18, 24 + y, 2, p.shade)
		end
		c:on("color")
	end

	local function hips_front(c, s, y, back)
		local p = s.pants
		c:rect(11, 24 + y, 10, 1, p.shade)
		c:rect(12, 25 + y, 8, 1, p.base)
		c:rect(15, 25 + y, 2, 1, p.shade)
		if y < 0 then c:rect(12, 24, 3, 1, p.base):rect(17, 24, 3, 1, p.base) end
		if not back then
			c:rect(15, 24 + y, 2, 1, s.buckle or hx("#c9b27a"))
		end
	end

	--- The V of a shirt under a jacket, with an optional tie.
	local function v_neck(c, y, inner, tie, depth)
		depth = depth or 4
		for row = 0, depth - 1 do
			local half = math.max(1, 3 - (row * 3) // depth)
			c:rect(16 - half, y + row, half * 2, 1, inner.base)
		end
		c:px(18, y, inner.shade)
		if tie then
			c:rect(15, y + 1, 2, depth + 1, tie.base)
			c:rect(15, y, 2, 1, tie.shade)                -- the knot
			c:vline(16, y + 2, depth, tie.shade)
			c:px(15, y + 2, tie.light)
		end
	end

	local function lapels(c, y, color, notch)
		for row = 0, 3 do
			local half = math.max(1, 3 - (row * 3) // 4)
			c:px(15 - half, y + row, color)
			c:px(16 + half, y + row, color)
		end
		if notch then
			c:px(11 + 1, y + 1, notch)
			c:px(19, y + 1, notch)
		end
	end

	local function suit_front(c, s, y)
		local k = s.shirt
		local tie, inner = s.tie, s.inner
		local suit = s.suit
		if suit == "suit_start" then      -- baggy, a crooked short tie, a patch pocket and a pen
			c:rect(10, y + 5, 12, 2, k.base)
			c:vline(21, y + 5, 2, k.shade)
			c:rect(13, y, 6, 1, inner.base)
			c:rect(14, y + 1, 4, 2, inner.base)
			c:px(13, y - 1 + 1, inner.shade):px(18, y, inner.shade)
			if tie then
				c:rect(15, y + 1, 2, 2, tie.base):rect(16, y + 3, 2, 2, tie.base)
				c:px(15, y + 1, tie.light):px(17, y + 4, tie.shade):px(16, y + 2, tie.shade)
			end
			c:px(13, y + 1, k.dark):px(18, y + 1, k.dark):px(18, y + 2, k.dark)
			c:hline(12, y + 4, 3, k.dark)
			c:rect(12, y + 5, 3, 1, k.light)
			c:vline(19, y, 2, hx("#3a6ad8"))
			c:px(19, y, hx("#c8d8ff"))
			c:rect(18, y + 4, 2, 2, hx("#7a7040"))       -- the patch
			c:px(18, y + 4, hx("#b8ac70"))
			c:px(16, y + 6, k.dark)
			c:px(11, y + 3, k.shade):px(20, y + 2, k.dark)
		elseif suit == "suit_grey" then
			v_neck(c, y, inner, tie)
			lapels(c, y, k.dark)
			c:px(14, y + 1, k.light)
			c:px(15, y + 6, k.dark):px(15, y + 5, k.light)
			c:hline(12, y + 5, 2, k.dark):hline(18, y + 5, 2, k.dark)
			c:px(18, y + 2, k.dark):px(19, y + 2, k.dark)
		elseif suit == "suit_corduroy" then   -- a beige roll neck and leather buttons
			local leather = hx("#5c3a1e")
			for _, x in ipairs({ 12, 19 }) do c:vline(x, y + 1, 7, k.shade) end
			c:vline(13, y + 5, 2, k.shade)
			v_neck(c, y, inner, nil)
			c:rect(13, y - 1, 6, 2, inner.base)
			c:hline(13, y, 6, inner.shade)
			c:hline(14, y + 1, 4, inner.light)
			lapels(c, y, leather)
			c:px(16, y + 5, hx("#3c2416")):px(16, y + 6, k.shade)
			c:px(15, y + 5, hx("#a06838"))
			c:rect(12, y + 4, 2, 2, leather)
			c:px(12, y + 4, hx("#8a5a30"))
		elseif suit == "suit_navy" then
			v_neck(c, y, inner, tie)
			lapels(c, y, k.light)
			c:hline(18, y + 2, 2, white)
			c:px(19, y + 1, white)
			c:px(15, y + 6, gold):px(15, y + 5, k.dark)
			c:px(14, y + 4, k.dark):hline(12, y + 5, 2, k.dark)
		elseif suit == "suit_pinstripe" then
			local stripe = hx("#b9c4f0")
			for _, x in ipairs({ 12, 14, 17, 19 }) do
				for row = 1, 6 do c:px(x, y + row, row % 3 == 0 and A.darken(stripe, 0.35) or stripe) end
			end
			v_neck(c, y, inner, tie)
			lapels(c, y, k.dark)
			c:px(12, y + 1, k.dark):px(19, y + 1, k.dark)
			c:hline(18, y + 2, 2, gold):px(18, y + 1, gold)
			c:px(15, y + 6, hx("#151722"))
		elseif suit == "suit_charcoal" then    -- double-breasted, two rows of gold buttons
			v_neck(c, y, inner, tie, 3)
			lapels(c, y, k.light)
			c:rect(14, y + 3, 4, 4, k.base)
			c:px(14, y + 3, k.light):px(15, y + 4, k.light)
			c:vline(18, y + 3, 4, k.dark)
			for _, row in ipairs({ 3, 5 }) do
				c:px(13, y + row, hx("#ffd86a")):px(17, y + row, hx("#ffd86a"))
				c:px(13, y + row + 1, k.shade):px(17, y + row + 1, k.shade)
			end
			c:hline(18, y + 2, 2, A.color("neon_cyan"))
		elseif suit == "suit_burgundy" then    -- an open jacket over a golden waistcoat
			local vest = A.ramp(hx("#d6a448"))
			c:rect(13, y + 2, 6, 5, vest.base)
			c:vline(18, y + 2, 5, vest.shade):hline(13, y + 6, 6, vest.shade)
			c:px(14, y + 3, vest.shine):px(14, y + 4, vest.light)
			v_neck(c, y, inner, tie, 3)
			lapels(c, y, k.light)
			c:vline(12, y + 3, 4, k.light):vline(19, y + 3, 4, k.light)
			for _, row in ipairs({ 4, 6 }) do c:px(16, y + row, hx("#5a1626")) end
			c:px(19, y + 2, inner.base):px(18, y + 1, vest.shine)
		elseif suit == "suit_black" then      -- slim: wide white front, thin red tie, satin
			v_neck(c, y, cloth(white), nil, 5)
			c:vline(15, y + 1, 5, s.tie.base):px(16, y, s.tie.base):px(15, y, s.tie.shade)
			c:px(15, y + 2, s.tie.light)
			lapels(c, y, hx("#5b5878"))
			c:px(12, y + 1, hx("#8e8ab4"))
			c:hline(18, y + 2, 2, white):px(19, y + 1, white)
			c:px(14, y + 5, hx("#8e8ab4")):px(15, y + 6, k.shine)
		elseif suit == "suit_white" then      -- resort: open turquoise shirt, a gold chain
			v_neck(c, y, inner, nil, 5)
			c:rect(15, y, 2, 2, s.skin.base)
			c:px(16, y + 1, s.skin.shade)
			c:px(14, y + 1, gold):px(17, y + 1, gold)
			c:hline(15, y + 2, 2, gold):px(16, y + 3, gold_light)
			lapels(c, y, hx("#c4bda6"))
			c:hline(18, y + 3, 2, hx("#ff5d9e")):px(18, y + 2, hx("#ff9ac4"))
			c:px(15, y + 6, hx("#a49c84"))
			c:px(12, y + 5, hx("#c4bda6")):px(13, y + 5, hx("#c4bda6"))
		end
	end

	local function suit_back(c, s, y)
		local k = s.shirt
		if s.suit == "suit_corduroy" then
			for _, x in ipairs({ 12, 14, 17, 19 }) do c:vline(x, y + 1, 7, k.shade) end
		elseif s.suit == "suit_pinstripe" then
			for _, x in ipairs({ 12, 14, 17, 19 }) do c:vline(x, y + 1, 6, hx("#8f9ad0")) end
		end
		c:hline(13, y, 6, k.shade)
		c:vline(16, y + 2, 5, k.dark)
		c:px(15, y + 6, k.dark):px(17, y + 5, k.shade)
		c:on("light"):vline(13, y + 2, 3, k.light):on("color")
		if s.suit == "suit_start" then
			c:rect(12, y + 3, 3, 3, hx("#6f7a44"))
			c:px(12, y + 3, hx("#9aa860")):px(14, y + 5, hx("#4f5830"))
		elseif s.suit == "suit_burgundy" then
			c:hline(13, y + 5, 6, hx("#d6a448"))
			c:px(14, y + 5, hx("#ffe0a0"))
		end
	end

	local function top_front(c, s, y)
		local k, a, inner, tie = s.shirt, s.accent, s.inner, s.tie
		local top = s.top
		local function collar_and_tie()
			c:hline(13, y, 6, inner.base)
			c:hline(14, y + 1, 4, inner.base)
			c:px(18, y, inner.shade):px(17, y + 1, inner.shade)
			if s.bowtie and tie then
				c:rect(13, y, 2, 2, tie.base):rect(17, y, 2, 2, tie.base)
				c:hline(15, y, 2, tie.shade)
				c:px(13, y, tie.light):px(17, y, tie.light)
			elseif tie then
				c:rect(15, y, 2, 6, tie.base)
				c:hline(15, y, 2, tie.shade)
				c:vline(16, y + 1, 5, tie.shade)
				c:px(15, y + 2, tie.light)
				if s.trim == 1 then c:px(15, y + 4, tie.shine) elseif s.trim == 2 then c:hline(15, y + 3, 2, gold) end
				c:px(15, y + 6, tie.shade)
			else
				c:px(16, y + 1, s.skin.shade)
				for row = 3, 5, 2 do c:px(15, y + row, k.dark) end
			end
		end
		local function badge()
			if s.badge then
				c:rect(18, y + 3, 2, 3, white)
				c:hline(18, y + 3, 2, hx("#e63946"))
				c:px(19, y + 5, paper_ink)
			end
		end
		if top == "stripes" then
			for _, x in ipairs({ 12, 14, 17, 19 }) do c:vline(x, y + 1, 6, a.base) end
			collar_and_tie()
			badge()
		elseif top == "check" then
			for _, x in ipairs({ 12, 15, 18 }) do c:vline(x, y, 7, a.base) end
			for _, row in ipairs({ 2, 5 }) do
				c:hline(11, y + row, 10, a.base)
				for _, x in ipairs({ 12, 15, 18 }) do c:px(x, y + row, a.shade) end
			end
			collar_and_tie()
			badge()
		elseif top == "vest" then      -- a sweater vest over a shirt: sleeves and the V are light
			c:rect(11, y, 2, 3, inner.base):rect(19, y, 2, 3, inner.base)
			c:px(20, y + 1, inner.shade):px(20, y + 2, inner.shade)
			c:px(13, y, a.base):px(18, y, a.base):px(12, y + 3, a.base):px(19, y + 3, a.base)
			c:hline(11, y + 6, 10, a.base)
			collar_and_tie()
			c:px(13, y + 2, a.base):px(18, y + 2, a.base)
			if s.trim == 3 then c:hline(12, y + 4, 2, a.light):hline(18, y + 4, 2, a.light) end
			badge()
		elseif top == "cardigan" then
			c:rect(14, y, 4, 7, inner.base)
			c:vline(17, y + 1, 6, inner.shade)
			c:vline(13, y, 7, a.base):vline(18, y, 7, a.base)
			for row = 2, 6, 2 do c:px(13, y + row, hx("#f2d9a0")) end
			if tie then
				c:rect(15, y, 2, 6, tie.base)
				c:vline(16, y + 1, 5, tie.shade)
				if s.bowtie then c:rect(15, y + 2, 2, 4, inner.base):hline(14, y, 4, tie.base):px(14, y + 1, tie.shade):px(17, y + 1, tie.shade) end
			elseif s.female then
				c:hline(15, y, 2, s.skin.base)
				if s.trim % 2 == 0 then c:px(14, y + 1, gold):px(17, y + 1, gold):hline(15, y + 2, 2, gold) end
			end
			c:hline(11, y + 5, 2, a.shade):hline(19, y + 5, 2, a.shade)
			c:hline(11, y + 4, 2, k.light)
			c:on("light"):px(12, y + 1, k.light):on("color")
		elseif top == "jacket" then
			v_neck(c, y, inner, tie)
			lapels(c, y, a.base)
			c:px(13, y, a.light)
			c:px(15, y + 6, a.light)
			c:hline(11, y + 4, 3, k.shade)
			c:px(11, y + 4, k.light)
			if s.female and not tie then
				c:hline(15, y, 2, s.skin.base)
				if s.necklace then
					c:px(14, y + 1, s.necklace):px(17, y + 1, s.necklace):hline(15, y + 2, 2, s.necklace)
				end
			end
			if s.trim == 0 or s.pocket_square then
				c:hline(18, y + 3, 2, s.pocket_square or paper)
			end
			badge()
		elseif top == "suspenders" then
			collar_and_tie()
			c:rect(12, y, 2, 7, a.base):rect(18, y, 2, 7, a.base)
			c:vline(13, y + 1, 6, a.shade):vline(19, y + 1, 6, a.shade)
			c:hline(12, y + 5, 2, gold):hline(18, y + 5, 2, gold)
			c:px(12, y, a.light):px(18, y, a.light)
		elseif top == "sweater" then      -- a high neck and a pattern band
			c:rect(13, y - 1, 6, 2, k.shade)
			c:hline(14, y - 1, 4, k.light)
			if s.pattern == 1 then
				for x = 11, 20 do c:px(x, y + 3 + (x % 4 < 2 and 0 or 1), a.base) end
				c:hline(11, y + 2, 10, k.light)
			elseif s.pattern == 2 then
				c:hline(11, y + 2, 10, a.base):hline(11, y + 4, 10, a.base)
				for x = 12, 20, 3 do c:px(x, y + 3, inner.base) end
			elseif s.pattern == 3 then      -- a worn, plain jumper with a darn
				c:rect(17, y + 3, 2, 2, a.light)
				c:px(18, y + 4, a.dark):px(13, y + 5, k.dark)
			else
				for x = 11, 19, 2 do c:px(x, y + 3, a.base):px(x + 1, y + 4, a.base) end
			end
			if s.bowtie and tie then
				c:rect(13, y, 2, 2, tie.base):rect(17, y, 2, 2, tie.base):hline(15, y, 2, tie.shade)
			end
			c:hline(11, y + 6, 10, k.shade)
			for x = 12, 19, 2 do c:px(x, y + 6, k.dark) end
			badge()
		elseif top == "blouse" then
			c:hline(14, y, 4, s.skin.base)
			c:hline(15, y + 1, 2, s.skin.base)
			c:vline(13, y, 2, inner.base):vline(18, y, 2, inner.base)
			c:px(14, y + 1, inner.base):px(17, y + 1, inner.base)
			for row = 3, 5, 2 do c:px(15, y + row, a.base) end
			c:hline(11, y + 6, 10, a.base)
			if s.trim == 1 then c:rect(18, y + 2, 2, 2, gold):px(19, y + 3, hx("#b8801a"))
			elseif s.trim == 2 then c:px(14, y + 2, white):px(17, y + 2, white):px(15, y + 3, white)
			elseif s.trim == 3 then c:vline(12, y + 2, 4, a.light):vline(19, y + 2, 4, a.light) end
		else -- shirt
			collar_and_tie()
			c:px(13, y + 1, k.shade):px(18, y + 1, k.shade)
			if s.pocket ~= 0 then
				c:hline(18, y + 2, 2, k.shade)
				if s.pocket == 2 then c:vline(19, y + 1, 2, hx("#3a6ad8")) end
			end
			badge()
		end
	end

	local function torso_front(c, s, y, back)
		local k = s.shirt
		if s.female then skirt_front(c, s, y - 17, back) else hips_front(c, s, y - 17, back) end
		c:rect(11, y, 10, 7, k.base)
		if not s.female then c:rect(11, y + 7, 10, 1, s.pants.shade) end
		if s.female and s.top ~= "blouse" then c:rect(11, y + 6, 10, 1, k.shade) end
		if s.female then      -- a narrower waist
			c:rect(11, y + 6, 10, 1, s.top == "blouse" and s.accent.base or k.shade)
		end
		if s.belly then
			c:rect(10, y + 3, 12, 4, k.base)
			c:rect(11, y + 7, 10, 1, k.shade)
		end
		if s.wide then c:rect(10, y, 12, 2, k.base) end
		c:vline(11, y, 6, k.light)
		c:vline(20, y, 7, k.shade)
		c:vline(19, y + 4, 3, k.shade)
		if s.suit then
			if back then suit_back(c, s, y) else suit_front(c, s, y) end
		elseif back then
			if s.top == "stripes" or s.top == "check" then
				for _, x in ipairs({ 12, 15, 18 }) do c:vline(x, y + 1, 6, s.accent.base) end
				if s.top == "check" then c:hline(11, y + 2, 10, s.accent.base):hline(11, y + 5, 10, s.accent.base) end
			elseif s.top == "suspenders" then
				for i = 0, 5 do c:px(13 + i, y + i, s.accent.base):px(18 - i, y + i, s.accent.base) end
			elseif s.top == "vest" then
				c:rect(11, y, 2, 3, s.inner.base):rect(19, y, 2, 3, s.inner.base)
				c:hline(11, y + 6, 10, s.accent.base)
			elseif s.top == "sweater" then
				c:hline(13, y, 6, k.shade)
				for x = 11, 19, 2 do c:px(x, y + 3, s.accent.base):px(x + 1, y + 4, s.accent.base) end
			else
				c:hline(13, y, 6, s.top == "jacket" and s.accent.base or s.inner.base)
				c:vline(16, y + 2, 4, k.shade)
				c:vline(13, y + 2, 2, k.light)
				if s.top == "jacket" then c:hline(14, y + 6, 4, k.dark) end
			end
		else
			top_front(c, s, y)
		end
	end

	local function scarf_front(c, s, y, back)
		local f = s.scarf
		if not f then return end
		c:rect(11, y - 1, 10, 2, f.base)
		c:hline(12, y - 1, 5, f.light)
		c:hline(11, y, 10, f.shade)
		if not back then
			c:rect(18, y + 1, 2, 4, f.base)
			c:vline(19, y + 1, 4, f.shade)
			c:px(18, y + 5, f.base)
			if s.trim % 2 == 0 then c:px(18, y + 2, f.shine):px(19, y + 4, f.shine) end
		end
	end

	-- ------------------------------------------------------------ arms

	--- A sleeve through the points {x1,y1,x2,y2,...} (2x2 steps) with a hand under its end.
	--- o.far darker, o.no_hand, o.hand = {x, y, w, h} instead of the standard hand.
	local function arm(c, s, points, o)
		o = o or {}
		local k = (s.top == "vest" and not s.suit) and s.inner or s.shirt
		local sleeve = o.far and k.dark or k.shade
		local rolled = s.rolled or s.suit == "suit_white"
		local total = 0
		for i = 1, #points - 3, 2 do
			total = total + math.max(math.abs(points[i + 2] - points[i]), math.abs(points[i + 3] - points[i + 1]), 1)
		end
		local done = 0
		local ex, ey = points[1], points[2]
		for i = 1, #points - 3, 2 do
			local x1, y1, x2, y2 = points[i], points[i + 1], points[i + 2], points[i + 3]
			local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
			for n = 0, steps do
				local x = math.floor(x1 + (x2 - x1) * n / steps + 0.5)
				local y = math.floor(y1 + (y2 - y1) * n / steps + 0.5)
				local bare = rolled and (done + n) > total / 2
				c:rect(x, y, 2, 2, bare and (o.far and s.skin.shade or s.skin.base) or sleeve)
				if not o.far and not bare then c:px(o.right and x + 1 or x, y, o.right and k.dark or k.base) end
				if rolled and not bare and (done + n) + 1 > total / 2 then c:hline(x, y + 1, 2, k.light) end
				ex, ey = x, y
			end
			done = done + steps
		end
		if not rolled and not o.no_cuff then
			local cuff = s.suit and (s.suit == "suit_corduroy" and hx("#5c3a1e") or s.inner.base)
				or s.top == "jacket" and s.inner.base or s.top == "sweater" and k.dark or k.light
			c:rect(ex, ey + 1, 2, 1, cuff)
		end
		if not o.no_hand then
			local skin = o.far and s.skin.shade or s.skin.base
			if o.hand then
				c:rect(o.hand[1], o.hand[2], o.hand[3], o.hand[4], skin)
				c:hline(o.hand[1], o.hand[2] + o.hand[4] - 1, o.hand[3], s.skin.shade)
			else
				c:rect(ex, ey + 2, 2, 2, skin)
				c:px(ex + (o.right and 0 or 1), ey + 3, s.skin.shade)
			end
		end
		return ex, ey
	end

	local function hand(c, s, x, y, w, h)
		c:rect(x, y, w, h, s.skin.base)
		c:hline(x, y + h - 1, w, s.skin.shade)
		c:px(x, y, s.skin.light)
	end

	-- ------------------------------------------------------------ the hero's extras

	local WATCHES = {
		watch_plastic_red = { strap = "#ff3b48", face = "#ffffff", mark = "#17121f", round = true },
		watch_plastic_blue = { strap = "#2f8cff", face = "#ffe45c", mark = "#17121f" },
		watch_digital = { strap = "#2a2a3c", face = "#7dff9a", mark = "#106030", flat = true },
		watch_calculator = { strap = "#8a8ea2", face = "#c8e6c0", mark = "#e2352f", wide = true },
		watch_steel = { strap = "#c3ccd9", face = "#ffffff", mark = "#3a4a6a", round = true, metal = true },
		watch_gold = { strap = "#ffc928", face = "#fff6c8", mark = "#8a5a00", metal = true },
		watch_chrono = { strap = "#ffd86a", face = "#1d3f8f", mark = "#ffffff", wide = true, metal = true },
	}
	C.WATCHES = WATCHES

	--- A band that stands out of the arm with its face in the middle; x, y: the wrist.
	local function watch_at(c, id, x, y)
		local w = WATCHES[id]
		local strap = A.ramp(hx(w.strap))
		local face = hx(w.face)
		local wide = w.wide and 4 or 3
		c:rect(x, y - 1, wide, 3, strap.base)
		c:hline(x, y + 1, wide, strap.shade)
		if w.metal then c:px(x, y - 1, strap.shine) end
		if w.flat then
			c:rect(x, y, 3, 1, face)
			c:px(x + 1, y, hx(w.mark))
			c:px(x + 2, y - 1, hx("#e63946"))
		else
			c:rect(x + 1, y - 1, 2, 2, face)
			if id == "watch_calculator" then
				c:px(x + 2, y, hx(w.mark)):px(x + 3, y + 1, hx("#2a2a3c")):px(x + 1, y + 1, hx("#2a2a3c"))
				c:px(x + 3, y - 1, hx("#dfe4f0"))
			elseif id == "watch_chrono" then
				c:px(x + 2, y - 1, white):px(x + 1, y, hx("#4a7ae0"))
				c:px(x + 3, y - 1, hx("#e63946")):px(x + 3, y + 1, strap.shine)
			else
				c:px(x + 2, y, hx(w.mark))
				if w.round then c:px(x + 1, y - 1, white) end
				if id == "watch_gold" then c:on("light"):px(x, y - 1, white):on("color") end
			end
		end
	end

	local function briefcase(c, x, y, wide, small)
		local leather = A.ramp(hx("#7a4a2c"))
		if not small then
			c:hline(x + 1, y - 2, wide - 2, leather.dark)
			c:px(x + 1, y - 1, leather.dark):px(x + wide - 2, y - 1, leather.dark)
		end
		c:rect(x, y, wide, 4, leather.base)
		c:hline(x, y, wide, leather.light)
		c:hline(x, y + 3, wide, leather.shade)
		c:hline(x, y + 1, wide, leather.shade)
		c:px(x + wide // 2, y + 1, gold):px(x + wide // 2, y + 2, gold_light)
		c:px(x, y + 3, gold):px(x + wide - 1, y + 3, gold)
	end

	-- ------------------------------------------------------------ the face

	local INSETS = {
		round = { 2, 1, 0, 0, 0, 0, 0, 0, 1, 1, 2 },
		square = { 2, 1, 0, 0, 0, 0, 0, 0, 0, 1, 1 },
		narrow = { 2, 1, 0, 0, 0, 0, 0, 1, 1, 2, 3 },
	}

	local function head_skin(c, s, x0, y, w)
		local skin = s.skin
		local insets = INSETS[s.face_shape] or INSETS.round
		for row, inset in ipairs(insets) do
			c:rect(x0 + inset, y + row - 1, w - inset * 2, 1, row == 11 and skin.shade or skin.base)
		end
		for row = 4, 9 do
			c:px(x0 + w - 1 - insets[row + 1], y + row, skin.shade)
		end
		c:on("shade"):px(x0 + w - 2 - insets[9], y + 8, skin.shade):px(x0 + w - 2 - insets[10], y + 9, skin.shade)
		c:on("color")
		c:on("light"):px(x0 + 2, y + 3, skin.light):px(x0 + 2, y + 8, skin.light):on("color")
	end

	local function ears_front(c, s, x0, y, w)
		local st = s.style
		if st == "neat" or st == "crew" or st == "bald" or st == "slick" or st == "parted" or s.suit then
			c:vline(x0 - 1, y + 5, 2, s.skin.base)
			c:vline(x0 + w, y + 5, 2, s.skin.shade)
		end
	end

	--- one eye, x and y: top-left of its 2x2 cell
	local function eye(c, s, x, y, closed, outer)
		if closed then
			if s.mood == "smile" then
				c:px(x, y + 1, eye_dark):px(x + 1, y + 1, eye_dark)
				c:px(outer < 0 and x - 1 or x + 2, y, eye_dark)
			else
				c:hline(x, y + 1, 2, eye_dark)
			end
			return
		end
		c:rect(x, y, 2, 2, eye_dark)
		if s.eyes == 0 then c:px(x, y, white)
		elseif s.eyes == 1 then c:px(outer < 0 and x + 1 or x, y, white)
		elseif s.eyes == 2 then c:px(x, y, white):px(x + 1, y + 1, hx("#4a3450"))
		else c:px(x, y, white):px(outer < 0 and x or x + 1, y + 1, A.mix(white, s.skin.base, 0.35)) end
		if s.female then
			c:px(outer < 0 and x - 1 or x + 2, y, hx("#241520"))
			if s.eyes % 2 == 0 then c:px(outer < 0 and x - 1 or x + 2, y - 1, A.mix(hx("#241520"), s.skin.base, 0.45)) end
		end
	end

	local function brows(c, s, l, r, y, raised)
		local brow = s.brow or A.darken(s.hair.base, luma(s.hair.base) > 120 and 0.38 or 0.2)
		local up = raised and -1 or 0
		local mood = s.mood
		local thick = s.brows == 1
		local function pair(lx, ly, rx, ry, wl)
			c:hline(lx, ly + up, wl, brow):hline(rx, ry + up, wl, brow)
		end
		if mood == "stern" then
			c:px(l, y + 3 + up, brow):hline(l + 1, y + 4 + up, 2, brow)
			c:px(r + 1, y + 3 + up, brow):hline(r - 1, y + 4 + up, 2, brow)
		elseif mood == "tired" then
			c:px(l, y + 3 + up, brow):px(r + 1, y + 3 + up, brow)
			if thick then c:px(l + 1, y + 3 + up, brow):px(r, y + 3 + up, brow) end
		elseif mood == "chatty" then
			c:hline(l, y + 3 + up, 2, brow):hline(r, y + 2 + up, 2, brow)
		elseif mood == "smug" then
			c:hline(l, y + 4 + up, 2, brow):hline(r, y + 3 + up, 2, brow)
			c:px(r + 2, y + 2 + up, brow)
		elseif mood == "grumpy" then
			pair(l, y + 4, r, y + 4, 2)
			c:px(l - 1, y + 3 + up, brow):px(r + 2, y + 3 + up, brow)
		else
			if s.brows == 2 then   -- arched
				c:px(l, y + 3 + up, brow):px(l + 1, y + 2 + up, brow)
				c:px(r + 1, y + 3 + up, brow):px(r, y + 2 + up, brow)
			else
				pair(l, y + 3, r, y + 3, 2)
				if thick then c:px(l - 1, y + 3 + up, brow):px(r + 2, y + 3 + up, brow) end
			end
		end
	end

	local function mouth_front(c, s, y, open, sip)
		local mood = s.mood
		local lips = s.lips
		local dark = A.darken(lips, 0.35)
		if open == 2 then       -- a wide open mouth
			c:rect(14, y + 8, 4, 2, hx("#3a1218"))
			c:hline(15, y + 8, 2, white)
			c:hline(15, y + 9, 2, hx("#b8434f"))
			return
		elseif open == 1 then
			c:rect(15, y + 8, 2, 2, hx("#3a1218"))
			c:hline(15, y + 9, 2, hx("#b8434f"))
			return
		end
		if sip then c:hline(15, y + 9, 2, lips) return end
		if mood == "smile" then
			c:hline(14, y + 9, 4, dark)
			c:px(13, y + 8, dark):px(18, y + 8, dark)
			c:hline(14, y + 8, 4, white)
			c:px(14, y + 8, s.female and lips or dark):px(17, y + 8, s.female and lips or dark)
			c:px(s.x0 + 1, y + 7, A.mix(A.color("blush"), s.skin.base, 0.25))
			c:px(s.x0 + s.w - 2, y + 7, A.mix(A.color("blush"), s.skin.base, 0.25))
		elseif mood == "stern" then
			c:hline(14, y + 9, 4, dark)
			if s.female then c:hline(15, y + 8, 2, lips) end
		elseif mood == "tired" then
			c:hline(15, y + 9, 2, dark)
			c:px(14, y + 9, A.mix(dark, s.skin.base, 0.5))
		elseif mood == "chatty" then
			c:rect(15, y + 8, 2, 2, hx("#6b2330"))
			c:px(15, y + 8, white)
			c:px(14, y + 8, lips):px(17, y + 8, lips)
		elseif mood == "smug" then
			c:hline(14, y + 9, 3, dark)
			c:px(17, y + 8, dark):px(18, y + 7, A.mix(dark, s.skin.base, 0.5))
		elseif mood == "grumpy" then
			c:hline(14, y + 9, 4, lips)
			c:px(13, y + 10, lips):px(18, y + 10, lips)
		else
			c:hline(15, y + 8, 2, lips)
			if s.female then c:hline(15, y + 9, 2, A.lighten(lips, 0.2)) end
		end
	end

	local function beard_front(c, s, x0, y, w)
		local h = s.hair
		local color = s.beard_color or h.base
		if s.beard == 1 then
			c:hline(13, y + 8, 6, color)
			c:px(13, y + 9, color):px(18, y + 9, color)
			c:hline(14, y + 7, 2, color):hline(16, y + 7, 2, color)
			if s.moustache == "walrus" then
				c:hline(12, y + 8, 8, color):px(12, y + 9, color):px(19, y + 9, color):px(12, y + 10, color):px(19, y + 10, color)
				c:hline(13, y + 9, 2, color):hline(17, y + 9, 2, color)
				c:px(14, y + 7, A.lighten(color, 0.25)):px(17, y + 8, A.darken(color, 0.3))
			end
		elseif s.beard == 2 then
			local light = A.lighten(color, 0.25)
			local shade = A.darken(color, 0.2)
			c:rect(x0 + 1, y + 8, w - 2, 3, color)
			c:rect(x0 + 2, y + 11, w - 4, 1, color)
			c:hline(x0 + 2, y + 7, 3, color):hline(x0 + w - 5, y + 7, 3, color)
			c:px(x0, y + 6, color):px(x0 + w - 1, y + 6, shade):px(x0, y + 7, color):px(x0 + w - 1, y + 7, shade)
			c:hline(14, y + 9, 4, hx("#8c3f45"))
			c:hline(13, y + 8, 6, light)
			c:px(x0 + 3, y + 10, light):px(x0 + w - 4, y + 10, shade):hline(x0 + 4, y + 11, w - 8, shade)
			c:vline(x0 + w - 2, y + 8, 3, shade)
		elseif s.beard == 3 then
			local stubble = A.mix(s.skin.shade, h.dark, 0.35)
			if s.suit then stubble = s.skin.shade end
			for x = x0 + 1, x0 + w - 2 do
				c:px(x, y + 8 + (x % 2) * 2, stubble)
				if x % 2 == 0 and (x < 14 or x > 17) then c:px(x, y + 9, stubble) end
			end
		end
	end

	--- glasses: 1 thick, 2 thin, 3 black shades, 4 round, 5 designer (gold, tinted)
	local GLASS = { [1] = "#4a2c4e", [2] = "#8d93a8", [3] = "#07060c", [4] = "#8a3a2a", [5] = "#d6a42c" }

	local function lens(c, kind, x, y, closed)
		local rim = kind > 0 and hx(GLASS[kind])
		if kind == 3 then
			c:rect(x - 1, y - 1, 4, 3, rim)
			c:px(x - 1, y + 1, hx("#26243a")):px(x, y - 1, hx("#8fa4e0")):px(x + 1, y, hx("#3a3e66"))
			c:px(x, y + 2, rim):px(x + 1, y + 2, rim)
			return
		elseif kind == 5 then
			c:rect(x - 1, y, 4, 2, hx("#7a3f6a"))
			c:hline(x - 1, y - 1, 4, hx("#ffd23f"))
			c:hline(x, y + 2, 2, rim)
			c:px(x, y, hx("#ffd7ef")):px(x + 1, y + 1, hx("#2a0f24")):px(x + 1, y, hx("#2a0f24"))
			c:px(x + 2, y + 1, hx("#a85a90"))
			return
		end
		if kind == 1 then       -- pale lenses, so that the eyes stay readable behind thick frames
			c:rect(x, y, 2, 2, hx("#dff4ff"))
			if closed then c:hline(x, y + 1, 2, eye_dark)
			else c:px(x + (x < 15 and 1 or 0), y + 1, eye_dark) end
		end
		if kind == 4 then
			c:hline(x, y - 1, 2, rim):hline(x, y + 2, 2, rim)
		else
			c:hline(x - 1, y - 1, 4, rim):hline(x - 1, y + 2, 4, rim)
		end
		c:vline(x - 1, y, 2, rim):vline(x + 2, y, 2, rim)
		if kind == 1 then
			c:hline(x, y - 2, 2, rim)
			c:px(x - 1, y - 1, A.lighten(rim, 0.3))
		elseif kind == 2 then
			c:on("light"):px(x, y - 1, hx("#e8f4ff")):on("color")
		else
			c:on("light"):px(x - 1, y, hx("#e0a090")):on("color")
		end
	end

	local function glasses_front(c, s, l, r, y, closed, kind)
		kind = kind or s.glasses
		if kind == 0 then return end
		lens(c, kind, l, y + 5, closed)
		lens(c, kind, r, y + 5, closed)
		c:hline(l + 3, y + (kind == 5 and 4 or 5), r - l - 4, hx(GLASS[kind]))
		c:px(l - 2, y + 5, hx(GLASS[kind])):px(r + 3, y + 5, hx(GLASS[kind]))
	end

	local function hair_map(c, s, view, y)
		local set = s.hero_style and HAIR.hero[s.hero_style] or HAIR.staff[s.style]
		local entry = set[view]
		local h = s.hair
		c:map(s.x0 + entry[1], y + entry[2], entry[3],
			{ h = h.base, l = h.light, H = h.shade, d = h.dark, s = s.skin.base,
				r = s.hair_tie or hx("#ff5d73") })
	end
	C.hair_map = hair_map

	-- ------------------------------------------------------------ hats of the passers-by

	local function hat_draw(c, s, way, y)
		local hat = s.hat
		if not hat then return end
		local k = cloth(s.hat_color)
		local x0 = s.x0
		if hat == "cap" then
			c:rect(x0 + 1, y - 3, 10, 2, k.base):rect(x0, y - 1, 12, 3, k.base)
			c:hline(x0 + 2, y - 3, 5, k.light):hline(x0, y + 1, 12, k.shade)
			if way == "down" then c:rect(x0 + 1, y + 2, 10, 1, k.dark):px(x0 + 5, y - 1, white):px(x0 + 6, y - 1, white)
			elseif way == "left" then c:rect(x0 - 3, y + 1, 5, 2, k.shade)
			else c:hline(x0 + 4, y + 1, 4, s.hair.base) end
		elseif hat == "beanie" then
			c:rect(x0 + 3, y - 4, 6, 1, k.base):rect(x0 + 1, y - 3, 10, 2, k.base):rect(x0, y - 1, 12, 2, k.base)
			c:hline(x0, y + 1, 12, k.shade)
			for x = x0 + 1, x0 + 11, 2 do c:px(x, y + 1, k.dark) end
			c:rect(x0 + 5, y - 5, 2, 1, k.shine)
			c:hline(x0 + 3, y - 3, 3, k.light)
		elseif hat == "beret" then
			local lean = way == "left" and 2 or -1
			c:rect(x0 + lean, y - 2, 12, 3, k.base):rect(x0 + 2 + lean, y - 3, 8, 1, k.base)
			c:hline(x0 + 2 + lean, y - 2, 5, k.light):hline(x0 + 1, y + 1, 10, k.dark)
			c:px(x0 + 6 + lean, y - 4, k.dark)
		elseif hat == "flatcap" then
			c:rect(x0, y - 2, 12, 3, k.base):rect(x0 + 2, y - 3, 8, 1, k.base)
			c:hline(x0 + 1, y - 2, 6, k.light):hline(x0, y, 12, k.shade)
			for x = x0 + 2, x0 + 10, 3 do c:px(x, y - 1, k.dark) end
			if way == "down" then c:hline(x0 + 1, y + 1, 10, k.dark)
			elseif way == "left" then c:rect(x0 - 2, y, 4, 2, k.shade) end
		elseif hat == "phones" then      -- a pocket cassette player
			if way == "left" then
				c:vline(x0 + 6, y - 3, 8, k.base):hline(x0 + 4, y - 3, 3, k.base)
				c:rect(x0 + 4, y + 5, 4, 4, k.base):rect(x0 + 5, y + 6, 2, 2, hx("#2a2a36"))
				c:px(x0 + 4, y + 5, k.shine)
			else
				c:hline(x0 + 1, y - 3, 10, k.base):px(x0, y - 2, k.base):px(x0 + 11, y - 2, k.base)
				c:vline(x0 - 1, y - 1, 6, k.base):vline(x0 + 12, y - 1, 6, k.base)
				c:rect(x0 - 2, y + 4, 3, 4, k.base):rect(x0 + 11, y + 4, 3, 4, k.shade)
				c:px(x0 - 2, y + 4, k.shine):px(x0 + 11, y + 4, k.light)
			end
		elseif hat == "fedora" then
			c:rect(x0 + 2, y - 4, 8, 4, k.base):rect(x0 - 2, y, 16, 1, k.base):hline(x0 + 2, y - 1, 8, s.hat_band)
			c:hline(x0 + 3, y - 4, 3, k.light):hline(x0 - 2, y + 1, 16, k.dark)
		end
	end

	-- ------------------------------------------------------------ the head, three views

	local function head_front(P, s, y, o)
		local c = P.head
		local x0, w = s.x0, s.w
		local l, r = x0 + 2, x0 + w - 4
		local tired = s.posture == "tired"
		head_skin(c, s, x0, y, w)
		ears_front(c, s, x0, y, w)
		local look_down = o.look_down and 1 or 0
		local closed = o.blink
		eye(c, s, l, y + 5 + look_down, closed, -1)
		eye(c, s, r, y + 5 + look_down, closed, 1)
		if o.glance then       -- the eyes slide to one side
			c:px(l + 1, y + 5, white):px(r + 1, y + 5, white)
			c:px(l, y + 5, eye_dark):px(r, y + 5, eye_dark)
		end
		if tired or s.mood == "tired" then
			if s.glasses == 0 and not closed then
				c:hline(l, y + 5, 2, s.skin.shade):hline(r, y + 5, 2, s.skin.shade)
			end
			-- the hero stays on the five skin colours the game can swap
			local bag = s.suit and s.skin.shade or A.mix(s.skin.shade, hx("#7a5a8a"), 0.35)
			c:hline(l, y + 7, 2, bag):hline(r, y + 7, 2, bag)
		end
		if s.wrinkles then
			c:px(l - 1, y + 7, s.skin.shade):px(r + 2, y + 7, s.skin.shade)
			c:hline(14, y + 3, 4, s.skin.shade)
		end
		if s.glasses ~= 1 and s.glasses ~= 3 then brows(c, s, l, r, y, o.raised) end
		-- the nose
		if s.nose == 1 then c:px(16, y + 7, s.skin.shade)
		elseif s.nose == 2 then c:hline(15, y + 7, 2, s.skin.shade)
		elseif s.nose == 3 then c:px(16, y + 6, s.skin.shade):hline(15, y + 7, 2, s.skin.shade)
		elseif s.nose == "red" then
			c:hline(15, y + 6, 2, hx("#e07058")):hline(15, y + 7, 2, hx("#c85848")):px(15, y + 6, hx("#f0a090"))
		else c:px(15, y + 7, s.skin.light):px(16, y + 7, s.skin.shade) end
		if s.freckles then
			local dot = A.mix(s.skin.shade, hx("#9a4a20"), 0.35)
			for _, x in ipairs({ x0 + 2, x0 + 3, x0 + w - 4, x0 + w - 3 }) do c:px(x, y + 7 + x % 2, dot) end
		end
		if s.blush then
			c:px(x0 + 1, y + 7, A.mix(A.color("blush"), s.skin.base, 0.4))
			c:px(x0 + w - 2, y + 7, A.mix(A.color("blush"), s.skin.base, 0.4))
		end
		if s.mole then c:px(x0 + w - 4, y + 9, A.darken(s.skin.base, 0.5)) end
		mouth_front(c, s, y, o.mouth, o.sip)
		beard_front(c, s, x0, y, w)
		if o.mouth and (s.beard == 1 or s.beard == 2) then c:rect(15, y + 9, 2, 1, hx("#3a1218")) end
		if s.tooth_gold and s.mood == "smug" then c:px(16, y + 9, gold_light) end
		if P.hero then
			hair_map(P.hair, s, "front", y)
			glasses_front(P.glasses, s, l, r, y, closed)
			return
		end
		hair_map(P.hair, s, "front", y)
		c = P.hair
		glasses_front(c, s, l, r, y, closed)
		if s.glasses == 1 or s.glasses == 3 then
			if s.mood == "stern" or s.mood == "smug" or o.raised then
				local brow = A.darken(s.hair.base, 0.35)
				c:hline(l, y + (o.raised and 2 or 3), 2, brow):hline(r, y + (s.mood == "smug" and 2 or 3), 2, brow)
			end
		end
		if s.earrings then
			local metal = s.earring_color or gold
			if s.trim == 0 then      -- hoops
				for _, x in ipairs({ x0, x0 + w - 1 }) do
					c:px(x, y + 8, metal):px(x, y + 10, metal):px(x == x0 and x - 1 or x + 1, y + 9, metal)
				end
			elseif s.trim == 1 then  -- studs
				c:px(x0, y + 8, metal):px(x0 + w - 1, y + 8, metal)
			else
				c:vline(x0, y + 8, 2, metal):vline(x0 + w - 1, y + 8, 2, metal)
				c:on("light"):px(x0, y + 8, gold_light):on("color")
			end
		end
		if s.headband then
			c:rect(x0, y + 1, w, 2, s.headband.base)
			c:hline(x0 + 1, y + 1, 5, s.headband.light)
			c:hline(x0, y + 2, w, s.headband.shade)
		end
		if s.pencil then
			c:vline(x0 + w, y + 2, 5, hx("#ffcf33"))
			c:px(x0 + w, y + 1, hx("#e86a8a")):px(x0 + w, y + 7, hx("#5a3a2b"))
		end
		if s.hairpin then c:px(x0 + 2, y, s.hairpin):px(x0 + 3, y - 1, s.hairpin) end
		hat_draw(c, s, "down", y)
	end

	local function head_back(P, s, y, o)
		local x0, w = s.x0, s.w
		if s.face_always then   -- looking back over the shoulder, so that the face still reads
			local c = P.head
			head_skin(c, s, x0, y, w)
			local r = x0 + w - 4
			eye(c, s, r, y + 5, o.blink, 1)
			c:hline(17, y + 8, 2, A.hex("#7a3b3b"))
			c:px(r, y + 3, A.darken(s.hair.base, 0.2)):px(r + 1, y + 3, A.darken(s.hair.base, 0.2))
			c:on("shade"):vline(15, y + 5, 5, s.skin.shade):on("color")
			c = P.hair
			if P.hero then
				hair_map(c, s, "turn", y)
			else
				c:rect(x0, y + 1, w // 2 - 1, 9, s.hair.base)
				c:rect(x0 + 1, y + 10, 3, 1, s.hair.shade)
				hair_map(c, s, "front", y)
				c:on("light"):vline(x0 + 2, y + 4, 3, s.hair.light):on("color")
				c:vline(x0 + w // 2 - 1, y + 5, 4, s.hair.shade)
			end
			if s.glasses > 0 then lens(P.hero and P.glasses or c, s.glasses, r, y + 5, o.blink) end
			return
		end
		local c = P.head
		local skin = s.skin
		head_skin(c, s, x0, y, w)
		c:vline(x0 - 1, y + 5, 3, skin.base):vline(x0 + w, y + 5, 3, skin.shade)
		c:rect(14, y + 9, 4, 2, skin.shade)
		c = P.hair
		hair_map(c, s, "back", y)
		if s.style == "bald" then c:on("light"):hline(x0 + 3, y + 1, 3, skin.light):px(x0 + 3, y + 2, skin.light):on("color") end
		if s.earrings then c:px(x0, y + 8, s.earring_color or gold):px(x0 + w - 1, y + 8, s.earring_color or gold) end
		if s.headband then
			c:rect(x0, y + 1, w, 2, s.headband.base):hline(x0, y + 2, w, s.headband.shade)
		end
		if s.pencil then c:vline(x0 - 1, y + 2, 4, hx("#ffcf33")):px(x0 - 1, y + 1, hx("#e86a8a")) end
		if s.hairpin then c:px(x0 + 3, y + 1, s.hairpin):px(x0 + 4, y + 2, s.hairpin) end
		hat_draw(c, s, "up", y)
	end

	local function head_side(P, s, y, o)
		local c = P.head
		local x0, w = s.x0, s.w
		local skin = s.skin
		local insets = { 2, 1, 0, 0, 0, 0, 0, 0, 0, 1, 2 }
		if s.face_shape == "narrow" then insets = { 2, 1, 0, 0, 0, 0, 0, 0, 1, 2, 3 } end
		for row, inset in ipairs(insets) do
			c:rect(x0 + inset, y + row - 1, w - 1 - inset - (row > 8 and row - 8 or 0), 1,
				row == 11 and skin.shade or skin.base)
		end
		local long_nose = ((s.nose == 3 and not s.female) or s.nose == "red") and 1 or 0
		c:rect(x0 - 1, y + 6, 1, 2, s.nose == "red" and hx("#e07058") or skin.base)
		if long_nose == 1 then c:px(x0 - 2, y + 7, s.nose == "red" and hx("#c85848") or skin.base) end
		local ex = x0 + (s.suit and 6 or 5)
		c:rect(ex, y + 5, 2, 3, skin.shade)                      -- the ear
		c:px(ex, y + 6, skin.light)
		local eyex = x0 + 1
		if o.blink then c:hline(eyex, y + 6, 2, eye_dark)
		else
			c:rect(eyex, y + 5 + (o.look_down and 1 or 0), 2, 2, eye_dark)
			c:px(eyex, y + 5 + (o.look_down and 1 or 0), white)
		end
		if s.female then c:px(eyex + 2, y + 5, hx("#241520")) end
		if s.posture == "tired" or s.mood == "tired" then
			c:hline(eyex, y + 7, 2, A.mix(skin.shade, hx("#7a5a8a"), 0.35))
		end
		local brow = s.brow or A.darken(s.hair.base, luma(s.hair.base) > 120 and 0.38 or 0.2)
		local by = (s.mood == "stern" or s.mood == "grumpy") and 4 or 3
		if o.raised then by = by - 1 end
		c:hline(eyex, y + by, 2, brow)
		if by == 4 then c:px(eyex + 2, y + 3, brow) end
		c:on("light"):px(x0 + 2, y + 8, skin.light):on("color")
		if s.freckles then c:px(x0 + 2, y + 7, skin.shade):px(x0 + 4, y + 8, skin.shade) end
		if s.blush or s.mood == "smile" then c:px(x0 + 3, y + 7, A.mix(A.color("blush"), skin.base, 0.4)) end
		local lips = s.lips
		if o.mouth then
			c:rect(x0, y + 8, 2, 2, hx("#3a1218")):px(x0 + 1, y + 9, hx("#b8434f"))
		else
			c:hline(x0, y + 9, (s.mood == "smile" or s.mood == "smug") and 3 or 2, lips)
			if s.mood == "smile" or s.mood == "smug" then c:px(x0 + 3, y + 8, lips) end
			if s.mood == "grumpy" then c:px(x0 + 2, y + 10, lips) end
		end
		local color = s.beard_color or s.hair.base
		if s.beard == 1 then
			c:hline(x0 - 1, y + 8, 4, color):px(x0 + 2, y + 9, color)
			if s.moustache == "walrus" then c:hline(x0 - 1, y + 9, 3, color):px(x0 + 3, y + 8, color):px(x0 - 1, y + 10, color) end
		elseif s.beard == 2 then
			c:rect(x0, y + 8, ex - x0 + 1, 3, color):rect(x0 + 1, y + 11, ex - x0 - 2, 1, color)
			c:vline(ex, y + 6, 3, color)
			c:hline(x0 - 1, y + 8, 3, A.lighten(color, 0.25)):hline(x0, y + 9, 2, hx("#8c3f45"))
			c:hline(x0 + 2, y + 10, 3, A.darken(color, 0.2))
		elseif s.beard == 3 then
			local stubble = s.suit and skin.shade or A.mix(skin.shade, s.hair.dark, 0.35)
			for x = x0, ex - 1, 2 do c:px(x, y + 10, stubble):px(x + 1, y + 8, stubble) end
		end
		c = P.hair
		hair_map(c, s, "side", y)
		if s.glasses > 0 then
			local g = P.hero and P.glasses or c
			lens(g, s.glasses, eyex, y + 5, o.blink)
			g:hline(eyex + 3, y + 5, ex - eyex - 2, hx(s.glasses == 3 and "#07060c" or "#2a2a36"))
		end
		if P.hero then return end
		if s.earrings then
			c:vline(ex + 1, y + 8, 2, s.earring_color or gold)
		end
		if s.headband then
			c:hline(x0, y + 1, 12, s.headband.base):hline(x0 + 1, y + 2, 10, s.headband.shade)
		end
		if s.pencil then
			c:hline(ex - 1, y + 4, 5, hx("#ffcf33")):px(ex + 4, y + 4, hx("#e86a8a")):px(ex - 2, y + 4, hx("#5a3a2b"))
		end
		if s.hairpin then c:px(x0 + 6, y, s.hairpin) end
		hat_draw(c, s, "left", y)
	end
	C.glasses_front, C.lens = glasses_front, lens

	-- ------------------------------------------------------------ poses

	local function pose_of(s, action, index)
		local o = { action = action, index = index, bob = 0, step = -1, blink = false, mouth = nil, desk = -1 }
		if action == "idle" then
			o.bob = index >= 2 and 1 or 0
			o.blink = index == 3
			o.glance = index == 2 and s.gesture == "gossip"
		elseif action == "walk" or action == "carry" then
			o.step = index
			o.bob = index % 2 == 1 and -1 or 0
		elseif action == "pickup" then
			o.bob = ({ 0, 2, 3, 1 })[index + 1]
			o.look_down = index == 1 or index == 2
		elseif action == "desk" then
			o.desk = s.desk
			o.bob = index == 2 and 1 or 0
			if o.desk == 3 and index % 2 == 1 then o.mouth = 1 end
			o.blink = o.desk == 6 or (o.desk == 1 and index >= 2) or (o.desk == 0 and index == 3)
				or (o.desk == 5 and index == 2) or (o.desk == 4 and index == 3)
			o.sip = o.desk == 5 and index >= 2
			o.look_down = (o.desk == 4 or o.desk == 0) and index < 2
		elseif action == "drink" then
			o.blink = index == 2
			o.sip = index == 2
			o.raised = index == 3
		elseif action == "talk" then
			if index % 2 == 1 then o.mouth = (index == 3 and s.gesture ~= "finger") and 2 or 1 end
			o.raised = index == 1
		elseif action == "raise" then
			o.raised = index == 2
		end
		return o
	end

	-- what the hands do at a desk (front view), drawn before the face
	local function desk_arms(P, s, o, y)
		local c = P.front
		local i = o.index
		local left = i == 0 and -1 or 0
		local right = i == 2 and -1 or 0
		local pose = o.desk
		if pose == 1 then      -- the chin rests on one hand, the other taps
			arm(c, s, { 9, y, 9, y + 2 }, { no_hand = true })
			hand(c, s, 11, y + 3 + left, 3, 2)
			arm(c, s, { 21, y, 21, y + 2, 19, y }, { right = true, no_hand = true, no_cuff = true })
			hand(c, s, 18, y - 3, 3, 3)
		elseif pose == 2 then  -- a report held up, the eyes just over it
			local up = i >= 2 and 1 or 0
			arm(c, s, { 9, y, 9, y + 2 }, { no_hand = true })
			arm(c, s, { 21, y, 21, y + 2 }, { right = true, no_hand = true })
			paper_prop(c, s, 11, 16 + up, 10, 7, i)
			hand(c, s, 9, 19 + up, 3, 2)
			hand(c, s, 20, 19 + up, 3, 2)
		elseif pose == 3 then  -- the receiver at the ear
			local set = A.ramp(s.phone_color or hx("#2c2838"))
			arm(c, s, { 9, y, 9, y + 2 }, { no_hand = true })
			hand(c, s, 11, y + 3 + left, 3, 2)
			local px = s.x0 + s.w - 1
			arm(c, s, { 21, y + 1, 22, y - 1, 22, y - 3 }, { right = true, no_hand = true, no_cuff = true })
			framed(c, px, y - 6, 2, 6, set.base)
			c:px(px - 1, y - 6, set.base):px(px - 1, y - 1, set.base)
			c:px(px, y - 5, set.shine):vline(px + 1, y - 4, 4, set.shade)
			hand(c, s, px, y - 3, 3, 2)
			c:px(px + 1, y + 2, set.base):px(px + 2, y + 3, set.base):px(px + 1, y + 4 + i % 2, set.base)
		elseif pose == 4 then  -- writing
			local slide = ({ 0, 1, 2, 1 })[i + 1]
			arm(c, s, { 9, y, 9, y + 2 }, { no_hand = true })
			arm(c, s, { 21, y, 21, y + 2 }, { right = true, no_hand = true })
			paper_prop(c, s, 12, 21, 8, 3, 0)
			c:rect(13, 22, 3 + slide, 1, paper_ink)
			hand(c, s, 10, 21, 3, 2)
			c:vline(19 + slide, 17, 3, hx("#2f6fd8")):px(19 + slide, 17, hx("#9ac4ff"))
			hand(c, s, 17 + slide, 20, 3, 2)
		elseif pose == 5 then  -- types, then takes a sip
			arm(c, s, { 9, y, 9, y + 2 }, { no_hand = true })
			hand(c, s, 11, y + 3 + left, 3, 2)
			if i >= 2 then
				arm(c, s, { 21, y, 21, y + 1, 20, y - 1 }, { right = true, no_hand = true, no_cuff = true })
				mug_prop(c, s, 14, y - 2)
				hand(c, s, 19, y - 1, 2, 3)
			else
				arm(c, s, { 21, y, 21, y + 2 }, { right = true, no_hand = true })
				hand(c, s, 18, y + 3 + right, 3, 2)
				mug_prop(c, s, 23, 19, i)
			end
		elseif pose == 6 then  -- hands behind the head, elbows out
			arm(c, s, { 10, y + 1, 7, y - 2, 6, y - 5, 8, y - 7 }, { no_hand = true, no_cuff = true })
			arm(c, s, { 20, y + 1, 23, y - 2, 24, y - 5, 22, y - 7 }, { right = true, no_hand = true, no_cuff = true })
			hand(c, s, 7, y - 7, 3, 2)
			hand(c, s, 22, y - 7, 3, 2)
		else                   -- typing
			arm(c, s, { 9, y, 9, y + 2, 10, y + 3 }, { no_hand = true, no_cuff = true })
			arm(c, s, { 21, y, 21, y + 2, 20, y + 3 }, { right = true, no_hand = true, no_cuff = true })
			hand(c, s, 11, y + 3 + left, 3, 2)
			hand(c, s, 18, y + 3 + right, 3, 2)
			if P.watch and s.watch then watch_at(P.watch, s.watch, 21, y + 3) end
		end
	end

	local function frame_front(P, s, o, back)
		local c = P.body
		local action, index, bob = o.action, o.index, o.bob
		local y = 17 + bob
		local step = o.step
		local head_y = 6 + bob
		if not P.hero and s.posture == "tired"
			and (action == "idle" or action == "walk" or action == "carry" or action == "desk" or action == "drink") then
			head_y = head_y + 1
		end
		legs_front(c, s, step)
		torso_front(c, s, y, back)
		scarf_front(c, s, y, back)
		local car = s.car or 0
		if P.hero then
			if (s.suit == "suit_charcoal" or s.suit == "suit_black") then
				c:rect(10, y, 12, 2, s.shirt.base)
				c:hline(10, y, 3, s.shirt.light):hline(19, y, 3, s.shirt.shade)
			end
			-- the pads of a confident posture
			if s.suit ~= "suit_charcoal" and s.suit ~= "suit_black" then
				local p = P.pads
				p:rect(10, y, 2, 2, s.shirt.base):rect(20, y, 2, 2, s.shirt.base)
				p:hline(10, y, 3, s.shirt.light):hline(19, y, 3, s.shirt.shade)
				p:px(21, y + 1, s.shirt.shade)
			end
			-- the car keys on the belt and the lapel pin, while nothing is held in front
			if not back and (action == "idle" or action == "walk" or action == "talk") then
				P.key:px(18, 24 + bob, gold):px(19, 24 + bob, gold_light):px(19, 25 + bob, hx("#b8801a"))
				P.key:px(19, 26 + bob, gold):px(20, 26 + bob, gold_light)
				P.pin:px(18, y + 3, gold_light):px(19, y + 3, gold):px(18, y + 4, gold):px(19, y + 4, hx("#b8801a"))
			end
		elseif s.confident_pads then
			c:rect(10, y, 12, 2, s.shirt.base)
			c:hline(10, y, 3, s.shirt.light):hline(19, y, 3, s.shirt.shade)
		end

		local wide = s.belly and 1 or 0
		local xl, xr = 9 - wide, 21 + wide
		local front_arms = P.front
		local mug_hand = s.mug and (action == "idle" or action == "walk" or action == "talk") and not back
		local function watch(x, yy) if P.watch and s.watch then watch_at(P.watch, s.watch, x, yy) end end
		local function wrist_back(ex, ey) watch(ex - 1, ey + 1) end

		if action == "desk" then
			-- hands come in front of the face
		elseif action == "carry" then
			if back then
				arm(c, s, { xl, y, xl, y + 2 })
				arm(c, s, { xr, y, xr, y + 2 }, { right = true })
				for _, x in ipairs({ 7, 23 }) do
					c:rect(x, 19 + bob, 2, 4, s.folder == 1 and hx("#e0b866") or paper)
					c:vline(x == 7 and 7 or 24, 19 + bob, 4, s.folder == 1 and hx("#b08c48") or A.darken(paper, 0.15))
				end
				wrist_back(xl, y + 2)
			else
				arm(c, s, { xl, y, xl, y + 2 }, { no_hand = true })
				arm(c, s, { xr, y, xr, y + 2 }, { right = true, no_hand = true })
				paper_prop(c, s, 12, 19 + bob, 8, 5, index)
				hand(c, s, 10, 22 + bob, 3, 2)
				hand(c, s, 19, 22 + bob, 3, 2)
				watch(xr, y + 3)
			end
		elseif action == "pickup" then
			local reach = ({ 0, 2, 3, 1 })[index + 1]
			if index > 0 then
				local py = ({ 0, 25, 25, 20 })[index + 1]
				local la, ra = arm, arm
				la(c, s, { xl, y, xl + 1, y + 2 + reach }, { no_hand = true })
				ra(c, s, { xr, y, xr - 1, y + 2 + reach }, { right = true, no_hand = true })
				paper_prop(c, s, 12, py + (index == 3 and 0 or 1), 8, 4, 0)
				hand(c, s, 10, py + 2, 2, 2)
				hand(c, s, 20, py + 2, 2, 2)
			else
				arm(c, s, { xl, y, xl, y + 3 })
				arm(c, s, { xr, y, xr, y + 3 }, { right = true })
			end
			watch(xr - (index > 0 and 1 or 0), math.min(24, y + 3 + reach))
		elseif action == "drink" then
			local at = ({ { 22, 20 }, { 19, 18 }, { 14, 15 }, { 19, 18 } })[index + 1]
			arm(c, s, { xl, y, xl, y + 4 })
			local f = front_arms
			local hy = at[2] + 1
			arm(f, s, { xr, 17, math.min(at[1] + 3, 22), math.max(hy - 1, 17) }, { right = true, no_hand = true, no_cuff = index == 2 })
			mug_prop(f, s, at[1], at[2], index == 0 and 1 or nil)
			hand(f, s, math.min(at[1] + 3, 22), at[2] + 1, 2, 3)
			watch(math.min(at[1] + 3, 21), at[2] + 4)
		elseif action == "raise" then
			arm(c, s, { 9, 17, 9, 21 })
			local to = ({ { 25, 20 }, { 25, 14 }, { 25, 8 } })[index + 1]
			arm(c, s, { 21, 17, to[1] - 1, to[2] + (index == 0 and -1 or 2) }, { right = true, no_hand = true, no_cuff = true })
			hand(c, s, to[1], to[2], 3, 3)
		else
			local swing_l, swing_r = 0, 0
			if step == 0 then swing_l, swing_r = -1, 1 elseif step == 2 then swing_l, swing_r = 1, -1 end
			-- the arm on the left of the picture
			local talking = action == "talk" and index >= 1
			local clasp = talking and s.gesture == "clasp"
			if clasp then
				-- both arms are drawn together below
			elseif mug_hand then
				arm(c, s, { xl, y, xl - 1, y + 2 }, { no_hand = true })
				mug_prop(c, s, 5, 20 + bob, index % 4 < 2 and index or nil)
				hand(c, s, 8 - wide, y + 4, 2, 2)
			else
				local ex, ey = arm(c, s, { xl, y + swing_l, xl, y + 4 + swing_l })
				if back then wrist_back(ex, ey) end
			end
			-- the other one
			if talking then
				local g = s.gesture
				if g == "gossip" then          -- a hand beside the mouth: a secret
					local f = front_arms
					local near = index == 2 and 0 or 1
					arm(f, s, { xr, y, 22, y - 1, 21, y - 2 }, { right = true, no_hand = true, no_cuff = true })
					hand(f, s, s.x0 + s.w - 2 + near, head_y + 7, 2, 4)
				elseif g == "clasp" then       -- both hands together, eager to please
					local up = index == 2 and 0 or 1
					arm(c, s, { xl, y, xl, y + 2, 12, y + 3 - up }, { no_hand = true, no_cuff = true })
					arm(c, s, { xr, y, xr, y + 2, 18, y + 3 - up }, { right = true, no_hand = true, no_cuff = true })
					hand(c, s, 14, y + 2 - up, 4, 3)
					c:vline(16, y + 2 - up, 2, s.skin.shade)
				elseif g == "finger" then      -- a raised finger
					if index == 3 then
						arm(c, s, { xr, y, xr + 1, y + 3 }, { right = true })
					else
						arm(c, s, { xr, y, 23, y + 1, 23, y - (index == 1 and 1 or 0) }, { right = true, no_hand = true })
						local top = y - 3 - (index == 1 and 1 or 0)
						hand(c, s, 23, top + 1, 2, 2)
						c:vline(23, top - 1, 2, s.skin.base)
					end
				else
					if index == 3 then
						arm(c, s, { xr, y, xr + 1, y + 3 }, { right = true })
						watch(xr + 1, y + 4)
					else
						arm(c, s, { xr, y, 23 + wide, y + 1 }, { right = true, no_hand = true })
						hand(c, s, 23 + wide, y - 1 + (index == 2 and 1 or 0), 3, 2)
						c:px(25 + wide, y - 2 + (index == 2 and 1 or 0), s.skin.base)
						watch(22 + wide, y + 2)
					end
				end
				if s.watch and g ~= "open" then watch(xr, y + 2) end
			else
				local ex, ey = arm(c, s, { xr, y + swing_r, xr, y + 4 + swing_r }, { right = true })
				if not back then watch(ex, ey + 1) end
			end
		end

		if car >= 2 and (action == "idle" or action == "walk") and not mug_hand then
			local x = back and 23 or 5
			briefcase(P.case, x, 25 + bob, 6 - (back and 1 or 0))
		elseif car >= 2 and (action == "idle" or action == "walk") then
			briefcase(P.case, back and 23 or 22, 25 + bob, 5)
		end

		if back then head_back(P, s, head_y, o) else head_front(P, s, head_y, o) end
		if action == "desk" then desk_arms(P, s, o, y) end
	end

	local function frame_side(P, s, o)
		local c = P.body
		local action, index, bob = o.action, o.index, o.bob
		local y = 17 + bob
		local step = o.step
		local head_y = 6 + bob
		if not P.hero and s.posture == "tired" then head_y = head_y + 1 end
		local k = s.shirt
		legs_side(c, s, step)
		local function watch(x, yy) if P.watch and s.watch then watch_at(P.watch, s.watch, x, yy) end end
		local carry = action == "carry"
		local swing = step == 0 and 3 or step == 2 and -3 or 0
		-- the far arm shows when it swings out
		if carry then
			arm(c, s, { 13, y + 1, 10, y + 2 }, { far = true, no_hand = true })
		elseif step == 0 or step == 2 then
			arm(c, s, { 15, y + 1, 15 - swing, y + 4 }, { far = true })
		end
		-- torso
		if s.female then
			local p = s.pants
			c:rect(12, y + 6, 8, 2, p.base):rect(11, y + 8, 10, 1, p.base)
			c:vline(19, y + 6, 2, p.shade):px(20, y + 8, p.shade)
			c:px(13, y + 7, p.light):px(12, y + 8, p.light)
			if s.skirt == 1 then c:vline(14, y + 7, 2, p.shade):vline(17, y + 7, 2, p.shade) end
		else
			c:rect(12, y + 7, 8, 1, s.pants.shade):rect(13, y + 8, 6, 1, s.pants.base)
			c:px(12, y + 7, s.buckle or hx("#c9b27a"))
		end
		c:rect(12, y, 8, 7, k.base)
		if s.belly then c:rect(10, y + 3, 3, 4, k.base):px(10, y + 3, k.light) end
		c:vline(12, y, 6, k.light):vline(19, y, 7, k.shade):vline(18, y + 3, 4, k.shade)
		local a = s.accent
		if s.suit then
			if s.suit == "suit_corduroy" or s.suit == "suit_pinstripe" then
				local line = s.suit == "suit_pinstripe" and hx("#b9c4f0") or k.shade
				c:vline(14, y + 1, 6, line):vline(18, y + 1, 6, line)
			end
			if s.suit == "suit_burgundy" then c:rect(12, y + 3, 2, 4, hx("#d6a448")):px(12, y + 4, hx("#ffe0a0")) end
			if s.suit == "suit_charcoal" then c:px(13, y + 3, hx("#ffd86a")):px(13, y + 5, hx("#ffd86a")) end
			if s.suit == "suit_start" then c:rect(16, y + 4, 2, 2, hx("#7a7040")) end
			c:rect(12, y, 2, 3, s.inner.base)
			c:px(14, y, k.light):px(14, y + 1, k.light):px(14, y + 2, k.light):px(13, y + 3, k.dark)
			if s.tie then c:vline(12, y + 1, s.suit == "suit_start" and 3 or 5, s.tie.base) end
			if s.suit == "suit_corduroy" then c:rect(12, y - 1, 3, 2, s.inner.base) end
			if s.suit == "suit_white" then c:px(12, y + 2, gold):px(13, y + 1, gold) end
		else
			if s.top == "stripes" or s.top == "check" then
				c:vline(14, y + 1, 6, a.base):vline(18, y + 1, 6, a.base)
				if s.top == "check" then c:hline(12, y + 2, 8, a.base):hline(12, y + 5, 8, a.base) end
			elseif s.top == "vest" then
				c:rect(15, y, 3, 2, s.inner.base):hline(12, y + 6, 8, a.base)
			elseif s.top == "suspenders" then
				c:vline(14, y, 7, a.base):px(14, y + 5, gold)
			elseif s.top == "jacket" or s.top == "cardigan" then
				c:rect(12, y, 1, s.top == "cardigan" and 7 or 3, s.inner.base)
				c:vline(13, y, 4, a.base)
				c:px(12, y + 5, s.top == "cardigan" and hx("#f2d9a0") or a.light)
			elseif s.top == "sweater" then
				c:rect(12, y - 1, 4, 1, k.shade)
				for x = 13, 19, 2 do c:px(x, y + 3, a.base):px(x - 1, y + 4, a.base) end
				c:hline(12, y + 6, 8, k.shade)
			elseif s.top == "blouse" then
				c:px(12, y, s.inner.base):px(13, y, s.inner.base):hline(12, y + 6, 8, a.base)
			else
				c:px(12, y, s.inner.base):px(13, y, s.inner.base)
			end
			if s.tie then c:vline(12, y + 1, 5, s.tie.base) end
			if s.bowtie and s.tie then c:rect(11, y, 2, 2, s.tie.base) end
		end
		if s.scarf then
			c:rect(11, y - 1, 9, 2, s.scarf.base):hline(11, y, 9, s.scarf.shade):rect(18, y + 1, 2, 3, s.scarf.shade)
		end
		if P.hero and s.suit ~= "suit_charcoal" and s.suit ~= "suit_black" then
			P.pads:rect(13, y - 0, 8, 1, s.shirt.light):px(20, y + 1, s.shirt.shade)
		end

		local car = s.car or 0
		if carry then
			paper_prop(c, s, 7, 18 + bob, 5, 6, index)
			arm(c, s, { 15, y + 1, 12, y + 3 }, { no_hand = true })
			hand(c, s, 10, 21 + bob, 3, 2)
			watch(13, 21 + bob)
		elseif action == "pickup" then
			local reach = ({ 0, 3, 5, 2 })[index + 1]
			local ex, ey = arm(c, s, { 15, y, 15 - reach, y + 4 + (reach > 3 and 1 or 0) })
			if index >= 2 then paper_prop(c, s, 14 - reach - 4, 25 - (index == 3 and 4 or 0), 5, 4, 0) end
			watch(ex, ey + 1)
		elseif action == "drink" then
			local at = ({ { 8, 20 }, { 7, 17 }, { 6, 14 }, { 7, 17 } })[index + 1]
			arm(P.front, s, { 15, y + 1, at[1] + 4, at[2] }, { no_hand = true, no_cuff = true })
			mug_prop(P.front, s, at[1], at[2])
			hand(P.front, s, at[1] + 3, at[2] + 1, 2, 2)
		else
			local ex, ey = arm(c, s, { 15, y, 15 + swing // 2, y + 2, 15 + swing, y + 4 })
			watch(ex, ey + 1)
			if car >= 2 then briefcase(P.case, 13 + swing, 25 + bob, 6, true) end
			if s.mug and (action == "idle" or action == "walk") then
				mug_prop(c, s, 9, 20 + bob)
				arm(c, s, { 15, y, 13, y + 3 }, { no_hand = true })
				hand(c, s, 12, y + 4, 2, 2)
			end
		end
		head_side(P, s, head_y, o)
	end

	--- Draws one frame. P: the canvases of the painter; way: "down", "left" or "up".
	function C.frame(P, s, action, way, index)
		local o = pose_of(s, action, index)
		if way == "left" then frame_side(P, s, o) else frame_front(P, s, o, way == "up") end
		return o
	end

	-- ------------------------------------------------------------ animations

	local TAGS = {}
	for _, action in ipairs({ "idle", "walk", "carry" }) do
		for _, way in ipairs({ "down", "left", "right", "up" }) do
			TAGS[#TAGS + 1] = { action .. "_" .. way, 4, action == "idle" and 2.5 or 8 }
		end
	end
	for _, item in ipairs({ { "pickup", 9 }, { "desk", 6 }, { "drink", 3 }, { "talk", 5 } }) do
		TAGS[#TAGS + 1] = { item[1], 4, item[2] }
	end
	C.TAGS = TAGS

	function C.split(tag)
		local action, way = tag:match("^(%a+)_?(%a*)$")
		if way == "" then way = "down" end
		return action, way
	end

	--- A whole colleague or passer-by on one canvas.
	function C.draw_person(final, s, action, way, index)
		local front = A.canvas(32, 32)
		local body = A.canvas(32, 32)
		local P = { body = body, head = body, hair = body, front = front, case = body }
		C.frame(P, s, action, way == "right" and "left" or way, index)
		final:paste(body, 0, 0)
		front:outline(ink)
		final:paste(front, 0, 0)
		final:outline(ink, { rim = A.color("rim") })
		if way == "right" then final:flip() end
	end

	return C
end

return R
