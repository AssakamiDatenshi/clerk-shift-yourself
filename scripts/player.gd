extends RefCounted
## The hero: four-direction movement with simple tile collisions.

const FloorMap := preload("res://scripts/floor_map.gd")
const BOX := Rect2(-9, 0, 18, 12)  # feet, relative to pos

var pos := Vector2.ZERO  # centre of the 32x32 cell the hero stands in
var dir := 0
var anim := 0.0


func frame() -> int:
	return int(anim * 7.0) % 2


func update(delta: float, input: Vector2, map: FloorMap) -> void:
	if input == Vector2.ZERO:
		anim = 0.0
		return
	# four directions only: the stronger axis wins
	if absf(input.x) > absf(input.y):
		input = Vector2(signf(input.x), 0)
	else:
		input = Vector2(0, signf(input.y))
	dir = Art.DIR_LEFT if input.x < 0 else Art.DIR_RIGHT if input.x > 0 \
		else Art.DIR_UP if input.y < 0 else Art.DIR_DOWN
	anim += delta
	var step: Vector2 = input * Balance.PLAYER_SPEED * delta
	if _free(pos + step, map):
		pos += step
		return
	# corner help: slide towards the middle of the tile to fit through doors
	var middle := map.center(map.cell_of(pos))
	var side := Vector2(0, signf(middle.y - pos.y)) if input.x != 0 else Vector2(signf(middle.x - pos.x), 0)
	var ahead := map.cell_of(pos) + Vector2i(input)
	if side != Vector2.ZERO and not map.is_solid(ahead):
		# never past the middle: on a long frame the overshoot could hit the other side
		var nudge: Vector2 = side * minf(Balance.PLAYER_SPEED * delta, absf((middle - pos).dot(side)))
		if _free(pos + nudge, map):
			pos += nudge


func _free(at: Vector2, map: FloorMap) -> bool:
	return map.rect_free(Rect2(at + BOX.position, BOX.size))
