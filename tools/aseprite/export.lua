-- Exports every art_src/**/*.aseprite to the PNG files of assets/sprites. Run by
-- tools/export_all.ps1. Everything follows from the file itself:
--   art_src/<dir>/<name>.aseprite   -> assets/sprites/<dir>/<name>.png (frames side by side)
--   top-level layer groups "@x"     -> one export per group, <name>_x (other layers are common)
--   animation tags                  -> one strip per tag, <name>[_x]/<tag>.png
--   slices                          -> "origin", "foot", "patch" (with a centre), "tint" and
--                                      any other name go into the sidecar <png>.json
--   layers whose name starts "_"    -> never exported (notes, references)
--   hidden layers                   -> not exported (variant groups are shown one by one)

local root = app.params.root
if not root or root == "" then
	root = app.fs.filePath(app.fs.filePath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2))))
end
local only = app.params.only
if only == "" then only = nil end
local join = app.fs.joinPath
local source_root = join(root, "art_src")
local target_root = join(join(root, "assets"), "sprites")

local function slashes(path) return (path:gsub("\\", "/")) end

local function walk(dir, ext, out)
	local names = app.fs.listFiles(dir)
	table.sort(names)
	for _, name in ipairs(names) do
		local path = join(dir, name)
		if app.fs.isDirectory(path) then
			walk(path, ext, out)
		elseif app.fs.fileExtension(name):lower() == ext then
			out[#out + 1] = path
		end
	end
	return out
end

local function read(path)
	local file = io.open(path, "rb")
	if not file then return nil end
	local text = file:read("a")
	file:close()
	return text
end

local function sidecar(spr, source, frames)
	local fields = {
		string.format('"src":"%s"', source),
		string.format('"w":%d', spr.width), string.format('"h":%d', spr.height),
		string.format('"frames":%d', frames),
	}
	local slices, named = {}, {}
	for _, slice in ipairs(spr.slices) do slices[#slices + 1] = slice end
	table.sort(slices, function(a, b) return a.name < b.name end)
	for _, slice in ipairs(slices) do
		local b, c = slice.bounds, slice.center
		if slice.name == "origin" then
			fields[#fields + 1] = string.format('"origin":[%d,%d]', b.x, b.y)
		elseif slice.name == "tint" then
			fields[#fields + 1] = '"tint":true'
		elseif c and c.width > 0 then
			fields[#fields + 1] = string.format('"patch":[%d,%d,%d,%d]', b.x + c.x, b.y + c.y,
				spr.width - b.x - c.x - c.width, spr.height - b.y - c.y - c.height)
		else
			named[#named + 1] = string.format('"%s":[%d,%d,%d,%d]', slice.name, b.x, b.y, b.width, b.height)
		end
	end
	if #named > 0 then fields[#fields + 1] = '"slices":{' .. table.concat(named, ",") .. "}" end
	return "{" .. table.concat(fields, ",") .. "}\n"
end

local written, count, changed = {}, 0, 0
local failures = {}

local function put(spr, source, target, from, to)
	assert(not written[target], "two sources export " .. target .. ".png")
	written[target] = true
	local frames = to - from + 1
	local strip = Image(spr.width * frames, spr.height, ColorMode.RGB)
	for i = 0, frames - 1 do
		local one = Image(spr.width, spr.height, ColorMode.RGB)
		one:drawSprite(spr, from + i)
		strip:drawImage(one, Point(i * spr.width, 0))
	end
	local png = join(target_root, target .. ".png")
	app.fs.makeAllDirectories(app.fs.filePath(png))
	local before = read(png)
	strip:saveAs(png)
	local after = read(png)
	assert(after, "could not write " .. png)
	if before ~= after then changed = changed + 1 end
	local json_path = join(target_root, target .. ".json")
	local text = sidecar(spr, source, frames)
	if read(json_path) ~= text then
		local file = assert(io.open(json_path, "wb"))
		file:write(text)
		file:close()
	end
	count = count + 1
end

local function export(path)
	local rel = slashes(path):sub(#slashes(source_root) + 2)
	local name = rel:gsub("%.[^%.]+$", "")
	local spr = app.open(path)
	assert(spr, "cannot open " .. rel)
	assert(spr.colorMode == ColorMode.RGB or spr.colorMode == ColorMode.INDEXED
		or spr.colorMode == ColorMode.GRAY, "unknown colour mode in " .. rel)
	if spr.colorMode ~= ColorMode.RGB then app.command.ChangePixelFormat { format = "rgb" } end
	local variants = {}
	for _, layer in ipairs(spr.layers) do
		if layer.name:sub(1, 1) == "_" then layer.isVisible = false end
		if layer.isGroup and layer.name:sub(1, 1) == "@" then variants[#variants + 1] = layer end
	end
	table.sort(variants, function(a, b) return a.name < b.name end)
	local rounds = #variants > 0 and variants or { false }
	for _, variant in ipairs(rounds) do
		for _, other in ipairs(variants) do other.isVisible = other == variant end
		local base = name .. (variant and ("_" .. variant.name:sub(2)) or "")
		if #spr.tags == 0 then
			put(spr, "art_src/" .. rel, base, 1, #spr.frames)
		else
			for _, tag in ipairs(spr.tags) do
				put(spr, "art_src/" .. rel, base .. "/" .. tag.name, tag.fromFrame.frameNumber,
					tag.toFrame.frameNumber)
			end
		end
	end
	spr:close()
end

local sources = walk(source_root, "aseprite", {})
local used = 0
for _, path in ipairs(sources) do
	if not only or slashes(path):find(only, 1, true) then
		local ok, why = pcall(export, path)
		if ok then
			used = used + 1
		else
			failures[#failures + 1] = slashes(path) .. ": " .. tostring(why)
		end
	end
end

-- after a full export: PNG files an earlier export made and no source makes any more
local removed = 0
if not only and #failures == 0 and app.fs.isDirectory(target_root) then
	for _, path in ipairs(walk(target_root, "json", {})) do
		local key = slashes(path):sub(#slashes(target_root) + 2):gsub("%.json$", "")
		if not written[key] and (read(path) or ""):find('"src":"art_src/', 1, true) then
			local stem = path:gsub("%.json$", "")
			os.remove(path)
			os.remove(stem .. ".png")
			os.remove(stem .. ".png.import")
			print("removed assets/sprites/" .. key .. ".png (no source makes it now)")
			removed = removed + 1
		end
	end
end

for _, line in ipairs(failures) do print("EXPORT ERROR " .. line) end
if #failures == 0 then
	print(string.format("EXPORT OK: %d sources, %d PNG files, %d changed, %d removed", used, count, changed, removed))
end
