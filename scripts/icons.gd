extends RefCounted
## Small pixel icons of the interface, 9x9. A file assets/sprites/ui/icon_<name>.png
## replaces one (drawn in the same square). Its own colours are kept; a file with the "tint"
## slice takes the colour asked for: frames 0, 1, 2 are white masks of the main, the light and
## the dark part.
## '#' the colour of the icon, '+' lighter, 'o' darker.

const SIZE := 9
const OUTLINE := Color("07040e")
const ART := {
	"star": ["....#....", "...#+#...", "...#+#...", "####+####", ".##++###.", "..#####..", "..##o##..",
		".##...##.", ".#.....#."],
	"coin": ["..#####..", ".#++###o.", "##+#o###o", "#+#ooo##o", "#+##o###o", "#+#ooo##o", "###o#o##o",
		".#####oo.", "..ooooo.."],
	"eye": [".........", "..#####..", ".##+++##.", "##++o++##", "#++ooo++#", "##++o++##", ".##+++##.",
		"..#####..", "........."],
	"lock": ["..#####..", ".##...##.", ".#.....#.", ".#.....#.", "#########", "#+++++++#", "#+++o+++#",
		"#+++o+++#", "#########"],
	"sun": ["....#....", ".#.....#.", "...###...", "..#+++#..", "#.#+++#.#", "..#+++#..", "...###...",
		".#.....#.", "....#...."],
	"sunrise": [".........", "....#....", ".#..#..#.", "..#...#..", "...###...", "..#+++#..", ".#+++++#.",
		"#########", "ooooooooo"],
	"moon": ["...####..", "..##++...", ".##++....", ".#++.....", "##++.....", ".#++.....", ".##++...#",
		"..##++##.", "...####.."],
	"fork": [".#.#.#.##", ".#.#.#.##", ".#.#.#.##", ".#####.##", "...#...##", "...#...##", "...#....#",
		"...#....#", "...#....#"],
	"case": [".........", "...###...", "...#.#...", "#########", "#+++++++#", "#ooo#ooo#", "#+++++++#",
		"#########", "........."],
	"check": [".........", "........#", ".......##", "......##.", "#....##..", "##..##...", ".####....",
		"..##.....", "........."],
	"cross": [".........", ".##...##.", ".###.###.", "..#####..", "...###...", "..#####..", ".###.###.",
		".##...##.", "........."],
	"mail": [".........", "#########", "##+++++##", "#+#+++#+#", "#++#+#++#", "#+++#+++#", "#+++++++#",
		"#########", "........."],
	"warn": ["....#....", "...###...", "...#o#...", "..##o##..", "..##o##..", ".###o###.", ".#######.",
		"####o####", "#########"],
	"clock": ["..#####..", ".#++o++#.", "#+++o+++#", "#+++o+++#", "#+++ooo+#", "#+++++++#", "#+++++++#",
		".#+++++#.", "..#####.."],
	"person": ["...###...", "..#+++#..", "..#+++#..", "...###...", "....#....", "..#####..", ".#######.",
		".#.###.#.", "...#.#..."],
	"suit": ["..##.##..", ".###+###.", "####o####", "####o####", "#.##o##.#", "#.##+##.#", "..#####..",
		"..##.##..", "..##.##.."],
	"trophy": ["#########", "#.#+###.#", "#.#+###.#", ".##+####.", "...###...", "....#....", "....#....",
		"..#####..", ".#######."],
	"arrow": [".........", "....#....", "....##...", "#######..", "########.", "#######..", "....##...",
		"....#....", "........."],
}


static func draw(ci: CanvasItem, icon: String, at: Vector2, color: Color, size: int = 1, shadow: bool = true) -> void:
	at = at.round()
	var custom: RefCounted = Art.sprite("ui/icon_" + icon)
	if custom:
		var area := Rect2(at, Vector2(SIZE, SIZE) * size)
		if not custom.tint:
			custom.draw_area(ci, area, 0, Color(1, 1, 1, color.a))
			return
		var shades := [color, color.lightened(0.55), color.darkened(0.5)]
		if shadow:
			for frame in mini(3, custom.frames):
				custom.draw_area(ci, Rect2(area.position + Vector2(size, size), area.size), frame,
					Color(OUTLINE, 0.75 * color.a))
		for frame in mini(3, custom.frames):
			custom.draw_area(ci, area, frame, shades[frame])
		return
	var rows: Array = ART.get(icon, ART["star"])
	if shadow:
		for y in SIZE:
			for x in SIZE:
				if rows[y][x] != ".":
					ci.draw_rect(Rect2(at + Vector2(x + 1, y + 1) * size, Vector2(size, size)),
						Color(OUTLINE, 0.75 * color.a))
	for y in SIZE:
		for x in SIZE:
			var mark: String = rows[y][x]
			if mark == ".":
				continue
			var shade := color if mark == "#" else color.lightened(0.55) if mark == "+" else color.darkened(0.5)
			ci.draw_rect(Rect2(at + Vector2(x, y) * size, Vector2(size, size)), shade)
