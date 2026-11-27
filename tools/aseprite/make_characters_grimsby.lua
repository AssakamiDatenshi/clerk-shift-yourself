-- Mrs. Grimsby (floor 1): the finished sample of a character, all 16 animations.
-- Output: art_src/characters/grimsby.aseprite -> assets/sprites/characters/grimsby/<anim>.png
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")

local ink = A.color("ink")
local skin = A.ramp(A.color("skin_4"))
local hair = A.ramp(A.hex("#a9a6b4"))
local coat = A.ramp(A.hex("#74486e"))
local band = A.hex("#4a2c4a")
local blouse = A.ramp(A.hex("#eadfc8"))
local skirt = A.ramp(A.hex("#4a3b46"))
local shoe = A.ramp(A.hex("#3a2630"))
local rims = A.hex("#8a3a2a")
local gold = A.color("gold")
local paper = A.color("paper")
local paper_ink = A.color("paper_ink")

local L = {
	h = hair.base, H = A.shade(hair.shade), l = A.light(hair.light), d = A.shade(hair.dark),
	s = skin.base, S = A.shade(A.darken(skin.base, 0.14)), p = A.shade(A.hex("#eda79c")),
	y = gold, g = rims, e = A.color("eye"), w = A.light(A.color("pure_white")),
	c = coat.base, C = A.shade(coat.shade), q = A.light(coat.light), a = band,
	i = blouse.base, I = A.shade(blouse.shade),
	k = skirt.base, K = A.shade(skirt.shade), j = A.light(skirt.light),
	b = shoe.base, B = A.light(shoe.shine),
	P = paper, n = paper_ink,
}

-- ---------------------------------------------------------------- heads (x 10, y 6)

local HEAD_FRONT = {
	"...hhhhhh...",
	".hhllllhhhh.",
	".hllhhhhhhhH",
	"hhhhsssshhhH",
	"hhssssssssHH",
	"hsssssssssSH",
	"ssssssssssSS",
	"ssssssssssSS",
	".spsssssspS.",
	".ssssssssSS.",
	"..SSSSSSSS..",
}
local HEAD_BACK = {
	"...hhhhhh...",
	".hhllllhhhh.",
	".hllhhhhhhhH",
	"hhlhhhhhhhHH",
	"hlhhhhhhhhHH",
	"hhhhhddhhhHH",
	"shhhddddhhHs",
	"shhhhhhhhHHs",
	".HhhhhhhHHH.",
	"..HHHHHHHH..",
	"...SSSSSS...",
}
local HEAD_SIDE = {          -- facing left
	"...hhhhhh...",
	".hhllllhhhh.",
	".hllhhhhhhhH",
	"sssshhhhhhhH",
	"ssssshhhhhHH",
	"sssssshhhhHH",
	"sssssSshhHHH",
	"ssssssshHHH.",
	".psssssSHH..",
	".sssssssS...",
	"..SSSSSS....",
}
local BUN = { "..hhhh..", ".hlllhH.", ".hlhhhH.", "..HHHH.." }

local function head(c, way, y, mood, blink, mouth)
	if way == "down" then
		c:map(12, 2 + y, BUN, L)
		c:map(18, 3 + y, { "y.", ".y" }, { y = gold })                 -- the hair pin
		c:map(10, 6 + y, HEAD_FRONT, L)
		-- brows: pinched low towards the nose
		c:map(11, 9 + y, { "d..", ".dd" }, { d = hair.dark })
		c:map(18, 9 + y, { "..d", "dd." }, { d = hair.dark })
		-- round reading glasses
		for _, x in ipairs({ 12, 18 }) do
			c:map(x - 1, 10 + y, { ".gg.", "g..g", "g..g", ".gg." }, L)
			if blink then
				c:hline(x, 12 + y, 2, A.color("eye"))
			else
				c:map(x, 11 + y, { "we", "ee" }, { w = A.color("pure_white"), e = A.color("eye") })
			end
		end
		c:hline(15, 11 + y, 2, rims)
		c:px(10, 11 + y, rims)
		c:px(21, 11 + y, rims)
		c:on("light"):px(14, 10 + y, A.color("pure_white")):on("color")
		-- earrings and mouth
		c:map(10, 14 + y, { "y", "y" }, L)
		c:map(21, 14 + y, { "y", "y" }, L)
		if mouth then
			c:map(15, 14 + y, { "mm", "mm" }, { m = A.hex("#3a1218") })
			c:hline(15, 14 + y, 2, A.hex("#b8434f"))
		elseif mood == "sip" then
			c:hline(15, 15 + y, 2, A.hex("#b8434f"))
		else
			c:hline(15, 15 + y, 2, A.hex("#9a3646"))                    -- pursed, corners down
			c:px(14, 16 + y, A.hex("#9a3646"))
			c:px(17, 16 + y, A.hex("#9a3646"))
		end
	elseif way == "up" then
		c:map(10, 6 + y, HEAD_BACK, L)
		c:map(12, 4 + y, { "..hhhh..", ".hlllhH.", "hlhhhhHH", "hhhddhHH", ".HHHHHH." }, L)
		c:map(13, 5 + y, { "y.....", ".y...y" }, { y = gold })
		c:px(10, 14 + y, gold)
		c:px(21, 14 + y, gold)
	else  -- left
		c:map(18, 4 + y, { ".hhh.", "hllhH", "hlhhH", "hhhHH", ".HHH." }, L)
		c:px(19, 5 + y, gold)
		c:map(10, 6 + y, HEAD_SIDE, L)
		c:px(9, 13 + y, skin.base)                                     -- the nose
		c:map(11, 9 + y, { "d..", ".dd" }, { d = hair.dark })
		c:map(10, 10 + y, { ".gg.", "g..g", "g..g", ".gg." }, L)
		c:hline(14, 11 + y, 3, rims)                                   -- the temple
		if blink then
			c:hline(11, 12 + y, 2, A.color("eye"))
		else
			c:map(11, 11 + y, { "we", "ee" }, { w = A.color("pure_white"), e = A.color("eye") })
		end
		c:map(16, 14 + y, { "y", "y" }, L)
		if mouth then
			c:map(10, 14 + y, { "mm", "mm" }, { m = A.hex("#3a1218") })
		else
			c:hline(10, 15 + y, 3, A.hex("#a83e4c"))
			c:px(13, 16 + y, A.hex("#a83e4c"))
		end
	end
end

-- ---------------------------------------------------------------- body

local function legs_front(c, step)
	local lift = { step == 2 and 2 or 0, step == 0 and 2 or 0 }
	for i, x in ipairs({ 12, 17 }) do
		local up = lift[i]
		c:rect(x, 26, 3, 3 - up, skin.base)
		c:on("shade"):vline(x + 2, 26, 3 - up, A.darken(skin.base, 0.14)):on("color")
		c:map(x == 12 and 11 or 17, 29 - up, { ".bbb", "bbbb" }, L)
		c:on("light"):px(x == 12 and 12 or 18, 29 - up, shoe.shine):on("color")
	end
end

local function legs_side(c, step)
	-- the far leg first; stride on frames 0 and 2
	local front, back, far_up = 14, 15, 0
	if step == 0 then front, back = 11, 18 elseif step == 2 then front, back = 18, 11 end
	if step == 1 then far_up = 1 end
	local function leg(x, up, shade)
		c:rect(x, 26, 3, 3 - up, shade and A.darken(skin.base, 0.18) or skin.base)
		c:rect(x - 2, 29 - up, 5, 2, shade and shoe.shade or shoe.base)
		c:erase(x - 2, 29 - up, 1, 1)
		c:on("light"):px(x - 1, 29 - up, shoe.shine):on("color")
	end
	leg(back, step == 3 and 1 or far_up, true)
	leg(front, 0, false)
end

local function torso(c, way, y)
	if way == "down" then
		c:map(11, 17 + y, {
			"ccaiiiiaCC",
			"qcaiiiiaCC",
			"qccaiiaCCC",
			"qcccayCCCC",
			"qcccaaCCCC",
			"qcccayCCCC",
			"aaaaaaaaaa",
		}, L)
		c:map(18, 19 + y, { "yy", ".y" }, { y = gold })                -- a brooch
		c:map(10, 24, { "jkkkkkkkkkKK", "jkkKkkkKkkKK", "jkKkkkkKkkKK" }, L)
	elseif way == "up" then
		c:map(11, 17 + y, {
			"ccccIIccCC",
			"qcccccccCC",
			"qccccCccCC",
			"qccccCccCC",
			"qccccCccCC",
			"qccccCccCC",
			"aaaaaaaaaa",
		}, L)
		c:map(10, 24, { "jkkkkkkkkkKK", "jkkkKkkKkkKK", "jkkkKkkKkkKK" }, L)
	else
		c:map(12, 17 + y, {
			".aiccCCC",
			"aiqccCCC",
			"aqccccCC",
			"aycccCCC",
			"aqccccCC",
			"aycccCCC",
			"aaaaaaaa",
		}, L)
		c:map(11, 24, { "jkkkkkkkKK", "jkKkkKkkKK", "jkKkkKkkKK" }, L)
	end
end

-- a sleeve from the shoulder to a hand, the hand 2x2
local function arm(c, x1, y1, x2, y2, far)
	local cloth = far and coat.dark or coat.shade
	local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
	for i = 0, steps do
		local x = math.floor(x1 + (x2 - x1) * i / steps + 0.5)
		local y = math.floor(y1 + (y2 - y1) * i / steps + 0.5)
		c:rect(x, y, 2, 2, cloth)
		if not far then c:on("light"):px(x, y, coat.base):on("color") end
	end
	c:rect(x2, y2 + 1, 2, 1, A.color("paper"))                       -- the cuff
	c:rect(x2, y2 + 2, 2, 2, far and A.darken(skin.base, 0.18) or skin.base)
end

local function sheet_front(c, x, y, w, h, row)
	c:on("outline"):frame(x - 1, y - 1, w + 2, h + 2, ink):on("color")
	c:rect(x, y, w, h, paper)
	c:on("shade"):vline(x + w - 1, y, h, A.darken(paper, 0.12)):on("color")
	for line = 0, (h - 3) // 2 do
		c:hline(x + 1, y + 1 + line * 2, w - 3 - (line + (row or 0)) % 3, paper_ink)
	end
end

local function mug(c, x, y)
	local red = A.color("red")
	c:on("outline"):frame(x - 1, y - 1, 6, 6, ink):on("color")
	c:rect(x, y, 4, 4, red)
	c:hline(x, y, 4, A.hex("#5a3a2b"))
	c:on("shade"):vline(x + 3, y + 1, 3, A.darken(red, 0.3))
	c:on("light"):px(x + 1, y + 2, A.lighten(red, 0.5)):on("color")
	c:vline(x + 4, y + 1, 2, red)
end

-- ---------------------------------------------------------------- a frame

local function frame(c, action, way, index)
	local bob, step, blink, mouth = 0, -1, false, false
	if action == "idle" then
		bob = index >= 2 and 1 or 0
		blink = index == 3
	elseif action == "walk" or action == "carry" then
		step = index
		bob = index % 2 == 1 and -1 or 0
	elseif action == "pickup" then
		bob = ({ 0, 2, 3, 1 })[index + 1]
	elseif action == "desk" then
		bob = index == 2 and 1 or 0
		blink = index == 1
	elseif action == "drink" then
		blink = index == 2
	elseif action == "talk" then
		mouth = index % 2 == 1
	end
	local side = way == "left"

	if side then legs_side(c, step) else legs_front(c, step) end
	if side then
		local swing = step == 0 and 3 or step == 2 and -3 or 0
		if action == "carry" then
			arm(c, 15, 18 + bob, 11, 19 + bob, true)
		elseif action ~= "desk" then
			arm(c, 16, 18 + bob, 16 - swing, 20 + bob, true)
		end
		torso(c, way, bob)
		head(c, way, bob, "grumpy", blink, mouth)
		if action == "carry" then
			sheet_front(c, 7, 18 + bob, 5, 6, index)
			arm(c, 15, 18 + bob, 10, 20 + bob)
		elseif action == "pickup" then
			local reach = ({ 0, 3, 5, 2 })[index + 1]
			arm(c, 15, 18 + bob, 14 - reach, 20 + bob + (reach > 3 and 2 or 0))
			if index >= 2 then sheet_front(c, 14 - reach - 4, 24 - (index == 3 and 4 or 0), 5, 4, 0) end
		elseif action == "drink" then
			local at = ({ { 8, 20 }, { 7, 17 }, { 6, 14 }, { 7, 17 } })[index + 1]
			arm(c, 15, 18 + bob, at[1] + 4, at[2] + 1)
			mug(c, at[1], at[2])
		elseif action == "talk" then
			local up = index % 2 == 1 and 4 or index == 2 and 2 or 0
			arm(c, 15, 18 + bob, 14 - up, 20 - up // 2 + bob)
		else
			arm(c, 15, 18 + bob, 15 + swing, 20 + bob)
		end
		return
	end

	torso(c, way, bob)
	local swing_l = step == 0 and 1 or step == 2 and -1 or 0
	local back = way == "up"
	if action == "carry" then
		if back then
			arm(c, 9, 17 + bob, 9, 19 + bob)
			arm(c, 21, 17 + bob, 21, 19 + bob)
			c:rect(7, 19 + bob, 2, 4, paper)
			c:rect(23, 19 + bob, 2, 4, paper)
			head(c, way, bob, "grumpy", blink, mouth)
		else
			head(c, way, bob, "grumpy", blink, mouth)
			sheet_front(c, 11, 19 + bob, 10, 5, index)
			arm(c, 9, 17 + bob, 10, 20 + bob)
			arm(c, 21, 17 + bob, 20, 20 + bob)
		end
	elseif action == "desk" then
		local up = index >= 2 and 1 or 0
		head(c, way, bob, "grumpy", blink, mouth)
		sheet_front(c, 11, 16 + up, 10, 7, index)
		arm(c, 9, 17 + bob, 9, 18 + up)
		arm(c, 21, 17 + bob, 21, 18 + up)
	elseif action == "pickup" then
		local low = ({ 0, 2, 3, 1 })[index + 1]
		head(c, way, bob, "grumpy", blink, mouth)
		if index >= 2 then sheet_front(c, 11, index == 2 and 26 or 21, 10, 4, 0) end
		arm(c, 9, 17 + bob, 10, 19 + bob + low)
		arm(c, 21, 17 + bob, 20, 19 + bob + low)
	elseif action == "drink" then
		local at = ({ { 22, 20 }, { 19, 18 }, { 14, 15 }, { 19, 18 } })[index + 1]
		head(c, way, bob, index == 2 and "sip" or "grumpy", blink, false)
		arm(c, 9, 17, 9, 20)
		arm(c, 21, 17, math.min(at[1] + 3, 21), at[2])
		mug(c, at[1], at[2])
		c:rect(at[1] + 3, at[2] + 2, 2, 2, skin.base)
	elseif action == "talk" then
		head(c, way, bob, "grumpy", blink, mouth)
		arm(c, 9, 17, 9, 20)
		if index % 2 == 1 then
			arm(c, 21, 18, 23, index == 1 and 16 or 17)                -- a raised finger
			c:px(24, index == 1 and 17 or 18, skin.base)
		else
			arm(c, 21, 17, 21, 20)
		end
	else
		arm(c, 9, 17 + bob, 9, 20 + bob + swing_l)
		arm(c, 21, 17 + bob, 21, 20 + bob - swing_l)
		head(c, way, bob, "grumpy", blink, mouth)
	end
end

local TAGS = {}
for _, action in ipairs({ "idle", "walk", "carry" }) do
	for _, way in ipairs({ "down", "left", "right", "up" }) do
		TAGS[#TAGS + 1] = { action .. "_" .. way, 4, action == "idle" and 2.5 or 8 }
	end
end
for _, item in ipairs({ { "pickup", 9 }, { "desk", 6 }, { "drink", 3 }, { "talk", 5 } }) do
	TAGS[#TAGS + 1] = { item[1], 4, item[2] }
end

A.sprite("characters/grimsby", { w = 32, h = 32, tags = TAGS }, function(s)
	for _, tag in ipairs(TAGS) do
		local action, way = tag[1]:match("^(%a+)_?(%a*)$")
		if way == "" then way = "down" end
		for index = 0, 3 do
			local c = s:canvas { tag = tag[1], frame = index + 1 }
			frame(c, action, way == "right" and "left" or way, index)
			c:outline(ink, { rim = A.color("rim") })
			if way == "right" then c:flip() end
		end
	end
end)

A.done()
