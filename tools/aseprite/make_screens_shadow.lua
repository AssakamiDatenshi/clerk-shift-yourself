-- The soft round shadow under people, cars and street things (Art.shadow_texture()):
-- darkest under the feet, fading out at the edge.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")

A.sprite("fx/shadow", { w = 22, h = 8 }, function(s)
	local c = s:canvas(1)
	c:on("shadow")
	for y = 0, 7 do
		for x = 0, 21 do
			local d = math.sqrt(((x - 10.5) / 11) ^ 2 + ((y - 3.5) / 4) ^ 2)
			if d < 1 then c:px(x, y, A.rgb(8, 3, 20, d < 0.55 and 117 or d < 0.78 and 82 or 41)) end
		end
	end
end)

A.done()
