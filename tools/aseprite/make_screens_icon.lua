-- The game icon: the nerd hero in a neon frame. clerk.aseprite (32x32) gives the sizes 32,
-- 64, 128 and 256, clerk_small.aseprite (16x16) the sizes 16 and 48 (tools/aseprite/export.lua).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or ""
local A = dofile(here .. "lib/clerk.lua")
local S = dofile(here .. "lib/screens.lua")(A)

local H = A.hex
local U = S.U

A.sprite("icon/clerk", { w = 32, h = 32 }, function(s)
	local c = s:canvas(1)
	local ink = H("0c0714")
	-- the neon frame and the night with the sunset stripes of the eighties
	U.chamfer(c, 0, 0, 32, 32, ink, 4)
	U.chamfer(c, 1, 1, 30, 30, H("ff3ea5"), 3)
	c:hline(4, 1, 24, H("ff9ad0")); c:vline(1, 4, 24, H("ff74bc")); c:hline(4, 30, 24, H("b0246e")); c:vline(30, 4, 24, H("c82c80"))
	U.chamfer(c, 3, 3, 26, 26, ink, 2)
	U.gradient(c, 4, 4, 24, 24, { H("140e2a"), H("1a1530"), H("3a1c50"), H("6a2862") })
	for _, y in ipairs({ 20, 23, 26 }) do c:hline(4, y, 24, H("a03c6c")) end
	for _, p in ipairs({ { 6, 6 }, { 25, 7 }, { 5, 13 }, { 26, 15 } }) do c:px(p[1], p[2], H("fff4c0")) end
	-- shoulders: the cheap jacket, shirt and the red tie
	c:poly({ 5, 29, 6, 25, 10, 22, 22, 22, 26, 25, 27, 29 }, ink)
	c:poly({ 6, 29, 7, 26, 11, 23, 21, 23, 25, 26, 26, 29 }, H("9a8a5e"))
	c:line(7, 26, 11, 23, H("c4b482")); c:vline(9, 27, 2, H("6c603e")); c:vline(22, 27, 2, H("6c603e"))
	c:poly({ 12, 22, 20, 22, 16, 29 }, H("f4f1e4")); c:line(12, 23, 15, 28, H("6c603e")); c:line(19, 23, 16, 28, H("6c603e"))
	c:rect(15, 23, 2, 2, H("ff4a5c")); c:rect(15, 25, 2, 4, H("e01e37")); c:vline(16, 25, 4, H("a00c24"))
	-- ears and face
	c:rect(6, 15, 3, 5, ink); c:rect(23, 15, 3, 5, ink); c:rect(7, 16, 2, 3, H("f0c29a")); c:rect(23, 16, 2, 3, H("e0a87c"))
	U.chamfer(c, 8, 9, 16, 15, ink, 3)
	U.chamfer(c, 9, 10, 14, 13, H("f0c29a"), 3)
	c:vline(22, 13, 7, H("e0a87c")); c:hline(12, 22, 8, H("e0a87c"))
	c:rect(10, 19, 2, 1, H("f08a8a")); c:rect(20, 19, 2, 1, H("f08a8a"))
	-- the bowl haircut, down to the glasses at the temples
	U.chamfer(c, 5, 4, 22, 11, ink, 4)
	c:rect(5, 13, 5, 5, ink); c:rect(22, 13, 5, 5, ink)
	U.chamfer(c, 6, 5, 20, 9, H("6b4423"), 3)
	c:rect(6, 12, 3, 5, H("6b4423")); c:rect(23, 12, 3, 5, H("5a381c"))
	c:vline(6, 10, 6, H("8a5a2e")); c:vline(25, 9, 8, H("4a2c16"))
	c:hline(10, 6, 9, H("a0703c")); c:hline(8, 7, 6, H("a0703c")); c:hline(12, 5, 7, H("8a5a2e")); c:hline(8, 9, 3, H("8a5a2e"))
	c:hline(9, 13, 14, H("4a2c16")); c:hline(9, 14, 14, ink)
	for _, x in ipairs({ 11, 15, 19 }) do c:px(x, 13, H("2c180c")); c:px(x, 12, H("4a2c16")) end
	-- thick glasses
	for _, x in ipairs({ 8, 17 }) do
		c:rect(x, 15, 7, 5, ink); c:rect(x + 1, 16, 5, 3, H("e8f8ff"))
		c:hline(x + 1, 18, 5, H("b4d8f0")); c:px(x + 1, 16, H("ffffff"))
		c:rect(x + 3, 16, 2, 2, H("283c5a")); c:px(x + 3, 16, H("5a8ac0"))
	end
	c:hline(15, 16, 2, ink)
	-- a small smile
	c:hline(14, 21, 4, H("7a3b3b")); c:px(18, 20, H("7a3b3b"))
end)

A.sprite("icon/clerk_small", { w = 16, h = 16 }, function(s)
	local c = s:canvas(1)
	c:map(0, 0, {
		".BBBBBBBBBBBBBB.",
		"BNNNNNNNNNNNNNNB",
		"BNNNHhhhHHHHNNNB",
		"BNNHhHHHHHHHHNNB",
		"BNHHHHHHHHHHHHNB",
		"BNHHsHsSsSHsHHNB",
		"BNHGGGGSSGGGGHNB",
		"BNSGWEGGGGEWGSNB",
		"BPSGGGGSSGGGGSPB",
		"BPPSSSSSSSSSSPPB",
		"BPPSSSMMMMSSSPPB",
		"BQQQSSSSSSssQQQB",
		"BQQJJCCTTCCJJQQB",
		"BRJJJJCTTCJJjjRB",
		"BJJJJJJttJJJJjjB",
		".BBBBBBBBBBBBBB.",
	}, { B = H("ff3ea5"), N = H("1a1530"), P = H("3a1c50"), Q = H("6a2862"), R = H("a03c6c"),
		H = H("6b4423"), h = H("a0703c"), S = H("f0c29a"), s = H("e0a87c"), G = H("0c0714"), W = H("e8f8ff"),
		E = H("283c5a"), M = H("7a3b3b"), J = H("9a8a5e"), j = H("6c603e"), C = H("f4f1e4"), T = H("e01e37"),
		t = H("a00c24") })
end)

A.done()
