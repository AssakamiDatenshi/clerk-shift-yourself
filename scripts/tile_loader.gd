extends RefCounted
## Floor objects from assets/sprites/tiles. Looked up in this order:
##   tiles/<tile>_<floor 1..5>[/<tag>].png, then tiles/<tile>[/<tag>].png
## tag: "m<mask>" of joined neighbours (JOINED tiles: UP 1, DOWN 2, LEFT 4, RIGHT 8) or
## "s<style>" of the room a wall faces (office_view.gd WALL_STYLES). The frames of a PNG are the
## random looks of a piece. The "origin" slice is the top-left corner of the 32x32 cell
## (without it the picture stands on the bottom-left corner); "foot" places the soft shadow.
## ON_WALL tiles have no styles: they are drawn over the wall of the room.

const CELL := 32
# bits of the mask of joined neighbours
const UP := 1
const DOWN := 2
const LEFT := 4
const RIGHT := 8
const JOINED := ["glass", "meeting_table", "boss_desk", "roof_edge"]
## Things set into a wall: their PNG is transparent around them, the wall comes first.
const ON_WALL := ["window", "board", "clock", "door", "sign"]


## Draws a tile from its PNG; a missing one is reported by find() and marked magenta.
static func draw(ci: CanvasItem, tile: String, pos: Vector2, level: int, variant: int) -> void:
	var high := 0 if tile in ON_WALL else variant >> 4
	var found: RefCounted = find(tile, level, high)
	if not found:
		ci.draw_texture(Art.error_texture(), pos + Vector2(12, 12))
		return
	if tile in ON_WALL:
		Art.draw_tile(ci, "wall", pos, level, variant)
	var anchor := Vector2(0, found.size.y - CELL)
	if found.has_slice("foot") and Effects.on("blob_shadows"):
		var foot: Rect2 = found.slice("foot")
		ci.draw_texture_rect(Art.shadow_texture(), Rect2(found.corner(pos, anchor) + foot.position, foot.size), false)
	found.draw(ci, pos, variant & 15, Color.WHITE, anchor)


static func find(tile: String, level: int, high: int) -> RefCounted:
	var tag := ("m%d" if tile in JOINED else "s%d") % high
	var bases := ["tiles/%s_%d" % [tile, level + 1], "tiles/" + tile]
	for base in bases:
		var found: RefCounted = Art.find(base + "/" + tag)
		if found:
			return found
		found = Art.find(base)
		if found:
			if high != 0:  # one picture for all joins or styles: worth knowing about
				Art.missing("%s/%s" % [bases[0], tag])
			return found
	Art.missing(bases[0] + ("/" + tag if high != 0 or tile in JOINED else ""))
	return null
