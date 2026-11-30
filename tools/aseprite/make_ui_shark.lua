-- The Shark's badge (scripts/shark_badge.gd): a shark's head in black shades with a toothy
-- grin, 20x15. Frame 1 ready (steel blue), 2 on (hot pink), 3 too hungry (grey; the game
-- crosses it out). '.' is clear; the colours of each letter are below.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local hex = A.hex

local ROWS = {
	"........kk..........",
	".......kbk..........",
	"......kbbk..........",
	".....kbhbk..........",
	"....kbhbbbkkkkkk....",
	"..kkbhhhhhhhhhbbkk..",
	".kbbbbbbbbbbbbbbbbk.",
	"kbbbbbbbbkkkkkkkbbbk",
	"kdbdbdbbbksggsssbbbk",
	"kddbdbdbbkssssskbbbk",
	".kddbbbbbbkkkkkbbbbk",
	".kddlllllkwkwkwkwkwk",
	"..kdlllllkmmmmmmmmk.",
	"...kkllllkwkwkwkwk..",
	".....kkkkkkkkkkkk...",
}
local FRAMES = {
	{ b = "#4a74c0", h = "#7aa4ec", d = "#2c4c88", l = "#dcefff", m = "#6a1238" },
	{ b = "#e0307a", h = "#ff7ab0", d = "#8a1a4c", l = "#ffd6e8", m = "#3a0820" },
	{ b = "#7c7a92", h = "#9a98ae", d = "#56546c", l = "#bab8ca", m = "#3a3446" },
}
local COMMON = { k = "#140f22", s = "#0d0b14", g = "#ffffff", w = "#ffffff" }

A.sprite("ui/shark_badge", { w = 20, h = 15, frames = 3 }, function(s)
	for frame, colours in ipairs(FRAMES) do
		local c = s:canvas(frame)
		c:on("color")
		for y, row in ipairs(ROWS) do
			assert(#row == 20, "row " .. y)
			for x = 1, 20 do
				local mark = row:sub(x, x)
				if mark ~= "." then
					c:px(x - 1, y - 1, hex(COMMON[mark] or colours[mark]))
				end
			end
		end
	end
end)

A.done()
