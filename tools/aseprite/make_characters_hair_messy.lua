-- The hero's hair of somebody who has not seen a barber: hair_<kind>_messy1 (shaggy) and
-- hair_<kind>_messy2 (a mop). Each is a copy of the tidy source art_src/characters/hero/
-- hair_<kind>.aseprite - with the player's own edits - and a layer "tufts" on top: strands
-- that stick up and out, and on the second stage longer ones over the ears and the brow.
-- Existing sources are kept unless -Force; "-Only <text>" picks files, as in the others.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local root = app.params.root or (here .. "../..")
local force = app.params.force == "1"
local only = app.params.only
local pc = app.pixelColor
local INK = pc.rgba(23, 18, 31, 255)
local SIZE = 32

local made, kept = 0, 0

local function is_hair(color)
	return pc.rgbaA(color) == 255 and color ~= INK
end

-- the strands of one frame: a list of { x, y, colour } worked out from the flat tidy picture
local function strands(flat, stage)
	local top, left, right, bottom = {}, {}, {}, {}
	local min_y, max_y, min_x, max_x = SIZE, -1, SIZE, -1
	for y = 0, SIZE - 1 do
		for x = 0, SIZE - 1 do
			if is_hair(flat:getPixel(x, y)) then
				if not top[x] then top[x] = y end
				bottom[x] = y
				if not left[y] then left[y] = x end
				right[y] = x
				min_y, max_y = math.min(min_y, y), math.max(max_y, y)
				min_x, max_x = math.min(min_x, x), math.max(max_x, x)
			end
		end
	end
	local found = {}
	if max_y < 0 then return found end
	local function add(x, y, from_x, from_y)
		if x >= 0 and x < SIZE and y >= 0 and y < SIZE then
			found[#found + 1] = { x, y, flat:getPixel(from_x, from_y) }
		end
	end
	local half = min_y + (max_y - min_y) // 3
	-- on top: single strands, on the second stage twice as many and some two pixels long
	for x = min_x, max_x do
		local y = top[x]
		if y and y <= half + 2 then
			local k = x - min_x
			if (stage == 1 and k % 3 == 1) or (stage == 2 and k % 2 == 0) then
				add(x, y - 1, x, y)
				if stage == 2 and k % 4 == 0 then add(x + (k % 8 == 0 and -1 or 1), y - 2, x, y) end
			end
		end
	end
	-- at the sides, below the crown
	for y = half, max_y do
		local k = y - half
		if left[y] and ((stage == 1 and k % 3 == 1) or (stage == 2 and k % 2 == 0)) then
			add(left[y] - 1, y, left[y], y)
			if stage == 2 then add(left[y] - 2, y + 1, left[y], y) end
		end
		if right[y] and ((stage == 1 and k % 3 == 0) or (stage == 2 and k % 2 == 1)) then
			add(right[y] + 1, y, right[y], y)
			if stage == 2 then add(right[y] + 2, y + 1, right[y], y) end
		end
	end
	-- the ends grow longer: over the ears, and a lock over the brow
	local long = stage == 1 and { min_x + 1, max_x - 1 } or { min_x, min_x + 1, max_x - 1, max_x,
		min_x + (max_x - min_x) // 3 }
	for i, x in ipairs(long) do
		local y = bottom[x]
		if y then
			for d = 1, (stage == 2 and (i <= 4 and 3 or 2) or 1) do add(x, y + d, x, y) end
		end
	end
	return found
end

local function build(source, target, stage)
	local sprite = app.open(source)
	assert(sprite, "cannot open " .. source)
	local flats = {}
	for i = 1, #sprite.frames do
		local flat = Image(SIZE, SIZE, ColorMode.RGB)
		flat:drawSprite(sprite, i)
		flats[i] = flat
	end
	local layer = sprite:newLayer()
	layer.name = "tufts"
	for i = 1, #sprite.frames do
		local image = Image(SIZE, SIZE, ColorMode.RGB)
		local list = strands(flats[i], stage)
		local new = {}
		for _, s in ipairs(list) do
			image:drawPixel(s[1], s[2], s[3])
			new[s[2] * SIZE + s[1]] = true
		end
		-- a dark edge round the new strands where there was nothing before
		for _, s in ipairs(list) do
			for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local x, y = s[1] + d[1], s[2] + d[2]
				if x >= 0 and x < SIZE and y >= 0 and y < SIZE and not new[y * SIZE + x]
						and pc.rgbaA(flats[i]:getPixel(x, y)) < 200 then
					image:drawPixel(x, y, INK)
				end
			end
		end
		sprite:newCel(layer, i, image, Point(0, 0))
	end
	sprite:saveCopyAs(target)
	sprite:close()
end

for _, kind in ipairs({ 0, 1, 2 }) do
	for stage = 1, 2 do
		local name = string.format("characters/hero/hair_%d_messy%d", kind, stage)
		if not only or name:find(only, 1, true) then
			local source = string.format("%s/art_src/characters/hero/hair_%d.aseprite", root, kind)
			local target = string.format("%s/art_src/%s.aseprite", root, name)
			if app.fs.isFile(target) and not force then
				kept = kept + 1
				print("kept art_src/" .. name .. ".aseprite")
			else
				build(source, target, stage)
				made = made + 1
				print("made art_src/" .. name .. ".aseprite")
			end
		end
	end
end
print(string.format("GENERATOR OK: %d made, %d kept", made, kept))
