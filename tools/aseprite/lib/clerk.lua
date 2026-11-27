-- Drawing library of the art generators of «Клерк» (Aseprite batch mode, Lua API).
-- See docs/ART_PIPELINE.md. A generator starts with
--   local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")
-- and describes every source file with A.sprite(path, options, draw).

local A = {}
local pc = app.pixelColor
local floor, abs, sqrt = math.floor, math.abs, math.sqrt

local here = debug.getinfo(1, "S").source:sub(2)
A.root = app.params.root
if not A.root or A.root == "" then
	-- .../<root>/tools/aseprite/lib/clerk.lua
	A.root = app.fs.filePath(app.fs.filePath(app.fs.filePath(app.fs.filePath(here))))
end
A.force = app.params.force == "1" or app.params.force == "true"
A.only = app.params.only   -- plain substring of the sprite path
A.made, A.kept = 0, 0

local function join(...)
	local out = select(1, ...)
	for i = 2, select("#", ...) do out = app.fs.joinPath(out, (select(i, ...))) end
	return out
end
A.join = join

local function read_json(rel)
	local file = assert(io.open(join(A.root, rel), "rb"), "cannot read " .. rel)
	local text = file:read("a")
	file:close()
	return json.decode(text)
end

-- ------------------------------------------------------------------ colours
-- A colour is a pixel value (app.pixelColor.rgba). nil and A.clear draw nothing.

A.clear = pc.rgba(0, 0, 0, 0)

function A.rgb(r, g, b, a) return pc.rgba(r, g, b, a or 255) end

function A.hex(text)
	local s = text:gsub("#", "")
	local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
	local a = #s >= 8 and tonumber(s:sub(7, 8), 16) or 255
	return pc.rgba(r, g, b, a)
end

local function parts(c) return pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c), pc.rgbaA(c) end
local function round(v) return floor(v + 0.5) end

-- the same formulas as Color.lightened / darkened / lerp of Godot
function A.lighten(c, k)
	local r, g, b, a = parts(c)
	return pc.rgba(round(r + (255 - r) * k), round(g + (255 - g) * k), round(b + (255 - b) * k), a)
end

function A.darken(c, k)
	local r, g, b, a = parts(c)
	return pc.rgba(round(r * (1 - k)), round(g * (1 - k)), round(b * (1 - k)), a)
end

function A.mix(c, d, t)
	local r, g, b, a = parts(c)
	local r2, g2, b2, a2 = parts(d)
	return pc.rgba(round(r + (r2 - r) * t), round(g + (g2 - g) * t), round(b + (b2 - b) * t),
		round(a + (a2 - a) * t))
end

function A.alpha(c, a)
	local r, g, b = parts(c)
	return pc.rgba(r, g, b, round(a * 255))
end

--- A small ramp for cel shading: {dark, shade, base, light, shine}.
function A.ramp(base)
	return { dark = A.darken(base, 0.45), shade = A.darken(base, 0.22), base = base,
		light = A.lighten(base, 0.22), shine = A.lighten(base, 0.45) }
end

local shared = read_json("tools/aseprite/palette.json")
local floors = read_json("data/palettes.json")
local themes = read_json("data/ui_theme.json")

--- A shared colour of tools/aseprite/palette.json.
function A.color(name)
	local value = shared[name]
	assert(value, "no shared colour " .. tostring(name))
	return A.hex(value)
end

--- The colours of a floor (1..5) of data/palettes.json: local c = A.floor(1); c("desk_wood").
function A.floor(level)
	local set = assert(floors[level], "no floor " .. tostring(level)).colors
	return function(key)
		local value = set[key]
		assert(value, "no colour " .. tostring(key) .. " on floor " .. level)
		return A.hex(value)
	end
end

--- Interface colours of data/ui_theme.json; theme is "menu" or a floor 1..5.
function A.ui(theme, key)
	local set = theme == "menu" and themes.menu or themes.floors[tonumber(theme)]
	return A.hex(assert(set[key], "no interface colour " .. tostring(key)))
end

-- ------------------------------------------------------------------ canvas

-- layers of one drawing, bottom to top
local LAYERS = { "shadow", "color", "shade", "outline", "light" }

local Canvas = {}
Canvas.__index = Canvas

local function new_canvas(w, h)
	return setmetatable({ w = w, h = h, images = {}, current = "color", ox = 0, oy = 0 }, Canvas)
end

function A.canvas(w, h) return new_canvas(w, h) end   -- a scratch canvas to paste from

function Canvas:image(layer)
	local img = self.images[layer]
	if not img then
		img = Image(self.w, self.h, ColorMode.RGB)
		self.images[layer] = img
	end
	return img
end

--- Chooses the layer the following calls draw on: shadow, color, shade, outline or light.
function Canvas:on(layer)
	local known = false
	for _, name in ipairs(LAYERS) do known = known or name == layer end
	assert(known, "unknown layer " .. tostring(layer))
	self.current = layer
	return self
end

--- Moves the origin of the following calls (for reusable parts).
function Canvas:shift(dx, dy, fn)
	local ox, oy = self.ox, self.oy
	self.ox, self.oy = ox + dx, oy + dy
	fn(self)
	self.ox, self.oy = ox, oy
	return self
end

--- Everything drawn inside fn is drawn again mirrored about the vertical line x = axis
--- (axis is a pixel edge: with axis 16 the pixel 15 mirrors to 16).
function Canvas:mirrored(axis, fn)
	local before = self.axis
	self.axis = axis + self.ox
	fn(self)
	self.axis = before
	return self
end

function Canvas:px(x, y, color)
	if color == nil or pc.rgbaA(color) == 0 then return self end
	x, y = floor(x) + self.ox, floor(y) + self.oy
	local img = self:image(self.current)
	if y < 0 or y >= self.h then return self end
	self:put(img, x, y, color)
	if self.axis then self:put(img, 2 * self.axis - 1 - x, y, color) end
	return self
end

function Canvas:put(img, x, y, color)
	if x < 0 or x >= self.w then return end
	img:drawPixel(x, y, color)
	-- an opaque pixel of the color layer covers whatever was shaded or lit there before
	if self.current == "color" and pc.rgbaA(color) == 255 then
		for _, above in ipairs({ "shade", "outline", "light" }) do
			local other = self.images[above]
			if other and pc.rgbaA(other:getPixel(x, y)) > 0 then other:drawPixel(x, y, A.clear) end
		end
	end
end

function Canvas:rect(x, y, w, h, color)
	for py = floor(y), floor(y) + floor(h) - 1 do
		for px = floor(x), floor(x) + floor(w) - 1 do self:px(px, py, color) end
	end
	return self
end

--- A hollow rectangle, one pixel thick.
function Canvas:frame(x, y, w, h, color)
	self:rect(x, y, w, 1, color)
	self:rect(x, y + h - 1, w, 1, color)
	self:rect(x, y + 1, 1, h - 2, color)
	self:rect(x + w - 1, y + 1, 1, h - 2, color)
	return self
end

function Canvas:hline(x, y, w, color) return self:rect(x, y, w, 1, color) end
function Canvas:vline(x, y, h, color) return self:rect(x, y, 1, h, color) end

function Canvas:line(x0, y0, x1, y1, color)
	x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
	local dx, dy = abs(x1 - x0), -abs(y1 - y0)
	local sx, sy = x0 < x1 and 1 or -1, y0 < y1 and 1 or -1
	local err = dx + dy
	while true do
		self:px(x0, y0, color)
		if x0 == x1 and y0 == y1 then break end
		local e2 = 2 * err
		if e2 >= dy then err, x0 = err + dy, x0 + sx end
		if e2 <= dx then err, y0 = err + dx, y0 + sy end
	end
	return self
end

--- A filled ellipse of whole rows around the pixel corner (cx, cy): it spans cx-rx .. cx+rx.
function Canvas:ellipse(cx, cy, rx, ry, color)
	for row = -ry, ry - 1 do
		local t = (row + 0.5) / ry
		local half = round(rx * sqrt(math.max(0, 1 - t * t)))
		if half > 0 then self:rect(cx - half, cy + row, half * 2, 1, color) end
	end
	return self
end

--- A disc around the middle of the pixel (cx, cy): it is 2r+1 pixels wide.
function Canvas:disc(cx, cy, r, color)
	for row = -r, r do
		local half = floor(sqrt(r * r - row * row) + 0.45)
		self:rect(cx - half, cy + row, half * 2 + 1, 1, color)
	end
	return self
end

--- A filled polygon; points = {x1, y1, x2, y2, ...} on pixel edges.
function Canvas:poly(points, color)
	local n = #points // 2
	local miny, maxy = math.huge, -math.huge
	for i = 1, n do
		miny = math.min(miny, points[i * 2])
		maxy = math.max(maxy, points[i * 2])
	end
	for y = floor(miny), math.ceil(maxy) - 1 do
		local scan, hits = y + 0.5, {}
		for i = 1, n do
			local j = i % n + 1
			local x1, y1 = points[i * 2 - 1], points[i * 2]
			local x2, y2 = points[j * 2 - 1], points[j * 2]
			if (y1 <= scan and y2 > scan) or (y2 <= scan and y1 > scan) then
				hits[#hits + 1] = x1 + (scan - y1) / (y2 - y1) * (x2 - x1)
			end
		end
		table.sort(hits)
		for i = 1, #hits - 1, 2 do
			for x = math.ceil(hits[i] - 0.5), math.ceil(hits[i + 1] - 0.5) - 1 do self:px(x, y, color) end
		end
	end
	return self
end

--- A legend entry of a pixel map that goes to the shade or to the light layer.
function A.shade(color) return { layer = "shade", color = color } end
function A.light(color) return { layer = "light", color = color } end

--- A pixel map: rows of text, legend maps a character to a colour (or A.shade(colour),
--- A.light(colour)); "." and " " stay empty. options.mirror = true draws the rows and their
--- mirror image to the right of them.
function Canvas:map(x, y, rows, legend, options)
	for j, row in ipairs(rows) do
		local full = row
		if options and options.mirror then full = row .. row:reverse() end
		for i = 1, #full do
			local mark = full:sub(i, i)
			if mark ~= "." and mark ~= " " then
				local color = legend[mark]
				assert(color, "no colour for '" .. mark .. "' in a pixel map")
				if type(color) == "table" then
					local layer = self.current
					self.current = color.layer
					self:px(x + i - 1, y + j - 1, color.color)
					self.current = layer
				else
					self:px(x + i - 1, y + j - 1, color)
				end
			end
		end
	end
	return self
end

--- A block with a dark outline, a lit top and a shaded bottom, the way furniture is built.
function Canvas:box(x, y, w, h, color, ink)
	local layer = self.current
	self:on("outline"):frame(x - 1, y - 1, w + 2, h + 2, ink or A.color("ink"))
	self:on("color"):rect(x, y, w, h, color)
	self:on("shade"):rect(x, y, w, math.min(2, h), A.lighten(color, 0.22))
	if h > 3 then self:rect(x, y + h - 2, w, 2, A.darken(color, 0.22)) end
	self.current = layer
	return self
end

--- Dithering: every other pixel of the rectangle (phase 0 or 1). only = true keeps to the
--- pixels the color layer already covers.
function Canvas:dither(x, y, w, h, color, phase, only)
	for py = y, y + h - 1 do
		for px = x, x + w - 1 do
			if (px + py) % 2 == (phase or 0) and (not only or self:covered(px, py, "color")) then
				self:px(px, py, color)
			end
		end
	end
	return self
end

local function alpha_at(img, x, y)
	if not img or x < 0 or y < 0 or x >= img.width or y >= img.height then return 0 end
	return pc.rgbaA(img:getPixel(x, y))
end

--- The colour of a pixel on a layer (nil if empty). Without a layer: the topmost of
--- color and shade.
function Canvas:get(x, y, layer)
	x, y = x + self.ox, y + self.oy
	local names = layer and { layer } or { "shade", "color" }
	for _, name in ipairs(names) do
		if alpha_at(self.images[name], x, y) > 0 then return self.images[name]:getPixel(x, y) end
	end
	return nil
end

function Canvas:covered(x, y, layer) return self:get(x, y, layer) ~= nil end

--- Removes pixels from every layer.
function Canvas:erase(x, y, w, h)
	for _, img in pairs(self.images) do
		for py = y + self.oy, y + h - 1 + self.oy do
			for px = x + self.ox, x + w - 1 + self.ox do
				if px >= 0 and py >= 0 and px < self.w and py < self.h then img:drawPixel(px, py, A.clear) end
			end
		end
	end
	return self
end

--- Darkens (amount < 0 lightens) the painted pixels of a rectangle, on the shade layer.
function Canvas:shade_rect(x, y, w, h, amount)
	local layer = self.current
	self.current = "shade"
	for py = y, y + h - 1 do
		for px = x, x + w - 1 do
			local under = self:get(px, py)
			if under then
				self:px(px, py, amount >= 0 and A.darken(under, amount) or A.lighten(under, -amount))
			end
		end
	end
	self.current = layer
	return self
end

--- Shades the rim of the painted shape that faces (dx, dy): shade_side(1, 0, 0.25) darkens the
--- right edge, shade_side(0, -1, -0.2) lights the top edge. depth = how many pixels.
function Canvas:shade_side(dx, dy, amount, depth)
	local color = self.images.color
	if not color then return self end
	local found = {}
	for y = 0, self.h - 1 do
		for x = 0, self.w - 1 do
			if alpha_at(color, x, y) > 0 then
				for step = 1, depth or 1 do
					if alpha_at(color, x + dx * step, y + dy * step) == 0 then
						local under = alpha_at(self.images.shade, x, y) > 0 and self.images.shade:getPixel(x, y)
							or color:getPixel(x, y)
						found[#found + 1] = { x, y, under }
						break
					end
				end
			end
		end
	end
	local img = self:image("shade")
	for _, p in ipairs(found) do
		img:drawPixel(p[1], p[2], amount >= 0 and A.darken(p[3], amount) or A.lighten(p[3], -amount))
	end
	return self
end

local function ring_around(self, opaque, diagonal)
	local steps = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	if diagonal then
		for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do steps[#steps + 1] = s end
	end
	local found = {}
	for y = 0, self.h - 1 do
		for x = 0, self.w - 1 do
			if not opaque(x, y) then
				for _, s in ipairs(steps) do
					if opaque(x + s[1], y + s[2]) then
						found[#found + 1] = { x, y }
						break
					end
				end
			end
		end
	end
	return found
end

--- The outline pass: one pixel of "ink" round everything on color and shade, on the outline
--- layer. options.diagonal also fills corners; options.rim adds a second faint ring (on the
--- shadow layer) that keeps figures apart from dark floors.
function Canvas:outline(ink, options)
	options = options or {}
	local function body(x, y)
		return alpha_at(self.images.color, x, y) > 0 or alpha_at(self.images.shade, x, y) > 0
	end
	local found = ring_around(self, body, options.diagonal)
	local img = self:image("outline")
	for _, p in ipairs(found) do
		if alpha_at(img, p[1], p[2]) == 0 then img:drawPixel(p[1], p[2], ink or A.color("ink")) end
	end
	if options.rim then
		local function inked(x, y) return body(x, y) or alpha_at(img, x, y) > 0 end
		local back = self:image("shadow")
		for _, p in ipairs(ring_around(self, inked, false)) do back:drawPixel(p[1], p[2], options.rim) end
	end
	return self
end

--- Mirrors the whole drawing (a "right" frame from a "left" one).
function Canvas:flip()
	for name, img in pairs(self.images) do
		local out = Image(self.w, self.h, ColorMode.RGB)
		for y = 0, self.h - 1 do
			for x = 0, self.w - 1 do out:drawPixel(self.w - 1 - x, y, img:getPixel(x, y)) end
		end
		self.images[name] = out
	end
	return self
end

--- Copies another canvas onto this one, layer by layer, at (dx, dy).
function Canvas:paste(other, dx, dy)
	local layer = self.current
	for _, name in ipairs(LAYERS) do
		local img = other.images[name]
		if img then
			self.current = name
			for y = 0, other.h - 1 do
				for x = 0, other.w - 1 do
					local c = img:getPixel(x, y)
					if pc.rgbaA(c) > 0 then self:px(x + (dx or 0), y + (dy or 0), c) end
				end
			end
		end
	end
	self.current = layer
	return self
end

-- ------------------------------------------------------------------ source files

local Sheet = {}
Sheet.__index = Sheet

--- options: w, h (frame size, default 32), frames (number of frames, default 1) or
--- tags = { { "idle_down", 4, fps }, ... }, groups = { "1", "2" } (variant groups "@1", "@2":
--- each is exported to its own PNG, <name>_1.png ...).
local function new_sheet(path, options)
	local s = setmetatable({ path = path, w = options.w or 32, h = options.h or 32, tags = {},
		groups = options.groups or { "" }, slices = {}, canvases = {}, fps = {} }, Sheet)
	if options.tags then
		local from = 1
		for _, tag in ipairs(options.tags) do
			s.tags[#s.tags + 1] = { name = tag[1], from = from, count = tag[2], fps = tag[3] }
			from = from + tag[2]
		end
		s.frames = from - 1
	else
		s.frames = options.frames or 1
	end
	return s
end

--- The canvas to draw a frame on. at = { frame = 1, tag = "walk_down", group = "1" }, or a
--- frame number. frame counts from 1 (inside the tag if one is given).
function Sheet:canvas(at)
	if type(at) ~= "table" then at = { frame = at or 1 } end
	local frame = at.frame or 1
	if at.tag then
		local found
		for _, tag in ipairs(self.tags) do
			if tag.name == at.tag then found = tag end
		end
		assert(found, "no tag " .. at.tag .. " in " .. self.path)
		assert(frame >= 1 and frame <= found.count, "frame outside the tag " .. at.tag)
		frame = found.from + frame - 1
	end
	assert(frame >= 1 and frame <= self.frames, "no frame " .. frame .. " in " .. self.path)
	local group = tostring(at.group or self.groups[1])
	local key = group .. "/" .. frame
	if not self.canvases[key] then
		self.canvases[key] = new_canvas(self.w, self.h)
		self.canvases[key].frame_number, self.canvases[key].group = frame, group
	end
	return self.canvases[key]
end

--- A named rectangle of the file. The export writes it into the sidecar of the PNG.
function Sheet:slice(name, x, y, w, h, center)
	self.slices[#self.slices + 1] = { name = name, bounds = Rectangle(x, y, w, h), center = center }
	return self
end

--- The point of the picture the game draws it at (tiles: top-left corner of the 32x32 cell).
function Sheet:origin(x, y)
	self.ox, self.oy = x, y
	return self:slice("origin", x, y, 1, 1)
end

--- The soft contact shadow of a piece of furniture, drawn by the game under the PNG
--- (effect "blob_shadows"). x and w in cell pixels, as _foot() of tile_art.gd takes them;
--- call after origin(). Do not paint this shadow into the picture.
function Sheet:foot(x, w)
	x, w = x or 2, w or 28
	return self:slice("foot", (self.ox or 0) + x - 2, (self.oy or 0) + 25, w + 4, 11)
end

--- Borders of a nine-patch: the middle is stretched, the borders keep their size.
function Sheet:patch(left, top, right, bottom)
	return self:slice("patch", 0, 0, self.w, self.h,
		Rectangle(left, top, self.w - left - right, self.h - top - bottom))
end

--- The picture is white or grey and is multiplied by the colour the game asks for.
function Sheet:tint() return self:slice("tint", 0, 0, 1, 1) end

local function palette_of(images)
	local seen, list = {}, {}
	for _, img in ipairs(images) do
		for y = 0, img.height - 1 do
			for x = 0, img.width - 1 do
				local c = img:getPixel(x, y)
				if pc.rgbaA(c) > 0 and not seen[c] and #list < 255 then
					seen[c] = true
					list[#list + 1] = c
				end
			end
		end
	end
	table.sort(list)
	local palette = Palette(#list + 1)
	palette:setColor(0, Color { r = 0, g = 0, b = 0, a = 0 })
	for i, c in ipairs(list) do
		palette:setColor(i, Color { r = pc.rgbaR(c), g = pc.rgbaG(c), b = pc.rgbaB(c), a = pc.rgbaA(c) })
	end
	return palette
end

function Sheet:save(file)
	local spr = Sprite(self.w, self.h, ColorMode.RGB)
	while #spr.frames < self.frames do spr:newEmptyFrame(#spr.frames + 1) end
	local first = spr.layers[1]
	local used = {}
	for index, group in ipairs(self.groups) do
		local parent
		if group ~= "" then
			parent = spr:newGroup()
			parent.name = "@" .. group
		end
		for _, name in ipairs(LAYERS) do
			local cels = {}
			for frame = 1, self.frames do
				local canvas = self.canvases[group .. "/" .. frame]
				if canvas and canvas.images[name] and not canvas.images[name]:isEmpty() then
					cels[frame] = canvas.images[name]
				end
			end
			if next(cels) then
				local layer = spr:newLayer()
				layer.name = name
				if parent then layer.parent = parent end
				for frame = 1, self.frames do
					if cels[frame] then
						spr:newCel(layer, frame, cels[frame], Point(0, 0))
						used[#used + 1] = cels[frame]
					end
				end
			end
		end
		if parent and index > 1 then parent.isVisible = false end  -- one variant at a time in the editor
	end
	spr:deleteLayer(first)
	for _, tag in ipairs(self.tags) do
		local made = spr:newTag(tag.from, tag.from + tag.count - 1)
		made.name = tag.name
		if tag.fps then
			for frame = tag.from, tag.from + tag.count - 1 do spr.frames[frame].duration = 1 / tag.fps end
		end
	end
	for _, item in ipairs(self.slices) do
		local slice = spr:newSlice(item.bounds)
		slice.name = item.name
		if item.center then slice.center = item.center end
	end
	spr:setPalette(palette_of(used))
	app.fs.makeAllDirectories(app.fs.filePath(file))
	spr:saveAs(file)
	spr:close()
end

--- Describes the source art_src/<path>.aseprite; path is also where the PNG goes under
--- assets/sprites. draw(sheet) runs only if the file does not exist yet (or with -Force):
--- sources edited by hand are never overwritten.
function A.sprite(path, options, draw)
	if A.only and not path:find(A.only, 1, true) then return end
	local file = join(A.root, "art_src", path .. ".aseprite")
	if app.fs.isFile(file) and not A.force then
		A.kept = A.kept + 1
		return
	end
	local sheet = new_sheet(path, options)
	draw(sheet)
	sheet:save(file)
	A.made = A.made + 1
	print("made art_src/" .. path .. ".aseprite")
end

--- Call at the end of a generator.
function A.done()
	print(string.format("GENERATOR OK: %d made, %d kept", A.made, A.kept))
end

return A
