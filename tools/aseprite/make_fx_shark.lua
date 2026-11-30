-- The Shark (Shift): a fin that cuts through the floor in the hero's wake. Motion, bobbing and
-- fading are done by the game (scripts/shark_trail.gd).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local I = dofile(here .. "lib/items.lua")(A)
local hex = A.hex

-- 11x9, its foot (the waterline) at the bottom middle; frame 1 swims right, frame 2 left
I.piece("fx/shark_fin", 11, 9, { frames = 2, origin = { 5, 8 } }, function(c, frame)
	local ink, body, shade = hex("#140f22"), hex("#3a3460"), hex("#262046")
	local neon, light = hex("#ff297a"), hex("#ffc4dc")
	c:on("color"):poly({ 0, 8, 6, 1, 8, 0, 8, 4, 10, 8 }, ink)
	c:poly({ 2, 7, 6, 2, 7, 1, 7, 5, 8, 7 }, body)
	c:on("shade"):poly({ 6, 4, 7, 2, 7, 6, 8, 7, 5, 7 }, shade)
	c:on("light"):line(2, 7, 6, 2, neon):px(7, 1, light)
	c:on("color"):hline(0, 8, 11, A.alpha(neon, 0.6))
	if frame == 2 then c:flip() end
end)

A.done()
