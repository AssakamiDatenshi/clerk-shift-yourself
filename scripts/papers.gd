extends Node2D
## Sheets of paper that take off from desks and sail across the room ("particles" effect).

const GRAVITY := 70.0

var level := 0            # floor, for the colours of the paper
var sources: Array = []   # points they take off from
var items: Array = []
var timer := 1.5


func update(delta: float) -> void:
	if not Effects.on("particles"):
		if not items.is_empty():
			items.clear()
			queue_redraw()
		return
	timer -= delta
	if timer <= 0.0 and not sources.is_empty():
		timer = randf_range(1.2, 3.5)
		burst(sources.pick_random(), randi_range(1, 3))
	for item in items:
		item["age"] += delta
		if item["position"].y < item["floor"] or item["velocity"].y < 0.0:
			item["velocity"].y += GRAVITY * delta
			item["velocity"].y = minf(item["velocity"].y, 40.0)  # paper floats
			var sway := sin(item["age"] * 5.0 + item["phase"]) * 30.0
			item["position"] += (item["velocity"] + Vector2(sway, 0)) * delta
			item["angle"] += item["spin"] * delta
			item["flip"] += delta * 7.0
	items = items.filter(func(item): return item["age"] < item["life"])
	queue_redraw()


func burst(from: Vector2, count: int) -> void:
	for _i in count:
		items.append({"position": from, "velocity": Vector2(randf_range(-70, 70), randf_range(-110, -50)),
			"angle": randf() * TAU, "spin": randf_range(-4, 4), "flip": randf() * TAU, "phase": randf() * TAU,
			"age": 0.0, "life": randf_range(2.2, 3.6), "floor": from.y + randf_range(12, 60)})


func _draw() -> void:
	var white := Art.color(level, "paper")
	var ink := Art.color(level, "paper_ink")
	for item in items:
		var alpha := clampf((item["life"] - item["age"]) * 2.0, 0.0, 1.0)
		draw_set_transform(item["position"].round(), item["angle"], Vector2(maxf(0.2, absf(cos(item["flip"]))), 1))
		if Art.blit(self, "fx/paper_fly_%d" % (level + 1), Vector2.ZERO, 0, Color(1, 1, 1, alpha)):
			continue
		draw_rect(Rect2(-5, -6, 10, 12), Color(0.1, 0.08, 0.14, alpha))
		draw_rect(Rect2(-4, -5, 8, 10), Color(white, alpha))
		for row in 3:
			draw_rect(Rect2(-3, -3 + row * 3, 6 - row, 1), Color(ink, alpha))
	draw_set_transform(Vector2.ZERO)
