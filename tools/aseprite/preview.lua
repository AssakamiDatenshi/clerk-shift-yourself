-- A contact sheet to look at pictures: every PNG under "dir" (or the one file), one per row,
-- enlarged on a two-tone background.
--   Aseprite -b --script-param dir=assets/sprites/tiles --script-param out=C:/tmp/sheet.png
--     [--script-param scale=6] [--script-param only=desk] --script tools/aseprite/preview.lua
local dir, out = app.params.dir, app.params.out
assert(dir and out, "give --script-param dir=... and out=...")
local scale = tonumber(app.params.scale) or 6
local only = app.params.only
local pc = app.pixelColor

local files = {}
local function walk(path)
	if app.fs.isFile(path) then
		if path:lower():match("%.png$") and (not only or path:gsub("\\", "/"):find(only, 1, true)) then
			files[#files + 1] = path
		end
		return
	end
	local names = app.fs.listFiles(path)
	table.sort(names)
	for _, name in ipairs(names) do walk(app.fs.joinPath(path, name)) end
end
walk(dir)

local images, width, height = {}, 1, 0
for _, path in ipairs(files) do
	local image = Image { fromFile = path }
	images[#images + 1] = image
	width = math.max(width, image.width)
	height = height + image.height + 2
	print(#images .. ": " .. path:gsub("\\", "/") .. " " .. image.width .. "x" .. image.height)
end
assert(#images > 0, "no PNG under " .. dir)

local sheet = Image(width + 2, height, ColorMode.RGB)
for y = 0, sheet.height - 1 do
	for x = 0, sheet.width - 1 do
		local dark = ((x // 8) + (y // 8)) % 2 == 0
		sheet:drawPixel(x, y, dark and pc.rgba(86, 92, 104) or pc.rgba(112, 118, 130))
	end
end
local y = 1
for _, image in ipairs(images) do
	sheet:drawImage(image, Point(1, y))
	y = y + image.height + 2
end
sheet:resize(sheet.width * scale, sheet.height * scale)
sheet:saveAs(out)
print("PREVIEW OK " .. out)
