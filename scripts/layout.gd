extends RefCounted
## Where the office screen puts things. The floor is drawn ZOOM times larger than its pixels,
## so the characters are big and every pixel stays square.

const ZOOM := 2
const TOP := 24                 # height of the top bar
const PANEL := 160              # width of the panel on the right
const VIEW := Rect2(0, TOP, 640 - PANEL, 360 - TOP)   # the part of the window that shows the floor
