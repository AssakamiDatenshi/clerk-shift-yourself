extends Node2D
## Small moving things on the furniture: steam over the coffee, bubbles in the water, blinking
## lamps, a working copier. One node per object, sorted together with it, so that people walk
## in front of it as usual. Pure show, switched by the "office_detail" effect.

const KINDS := ["coffee", "sink", "cooler", "aquarium", "server", "vending", "my_desk", "copier"]

var object := ""
var level := 0
var phase := 0.0       # every piece moves in its own time
var time := 0.0


static func wants(name_of_object: String, at_level: int) -> bool:
	# upstairs the kettle gave way to a tap: nothing steams there
	return KINDS.has(name_of_object) and (name_of_object != "sink" or at_level == 0)


func setup(name_of_object: String, at_level: int, cell: Vector2i) -> void:
	object = name_of_object
	level = at_level
	phase = float((cell.x * 7 + cell.y * 13) % 10)
	# a hair below the piece itself in the sorting order
	position = Vector2(cell.x * 32, (cell.y + 1) * 32 + 0.1)


func update(now: float) -> void:
	time = now + phase
	queue_redraw()


func _dot(x: float, y: float, w: float, h: float, color: Color) -> void:
	# coordinates of the 32x32 cell, as in tile_art.gd
	draw_rect(Rect2(roundf(x), roundf(y) - 32.0, w, h), color)


func _draw() -> void:
	match object:
		"coffee", "sink":
			var x := 15.0 if object == "coffee" else 10.0
			var from := 8.0 if object == "coffee" else -1.0
			for i in 3:
				var rise := fmod(time * 7.0 + i * 5.0, 15.0)
				_dot(x + sin(time * 3.0 + i * 2.0) * 2.0, from - rise, 2, 2, Color(1, 1, 1, 0.6 * (1.0 - rise / 15.0)))
		"cooler":
			var part := fmod(time, 6.0)
			if part < 1.4:  # a big bubble goes up the bottle
				_dot(18.0 - part, 3.0 - part * 8.0, 3, 3, Color(1, 1, 1, 0.75))
		"aquarium":
			for i in 3:
				var rise := fmod(time * 9.0 + i * 6.0, 16.0)
				_dot(8.0 + i * 7.0 + sin(time * 4.0 + i), 12.0 - rise, 1, 1, Color(1, 1, 1, 0.85))
			var swim := pingpong(time * 5.0, 17.0)
			_dot(5.0 + swim, 5, 4, 2, Art.color(level, "food_b"))
		"server":
			for i in 4:
				if sin(time * (5.0 + i * 1.7) + i * 2.0) > 0.4:
					_dot(9.0 + i * 4.0, -6.0 + ((i * 3 + int(time)) % 5) * 7.0, 2, 1, Color(1, 1, 1, 0.9))
		"vending":
			_dot(5.0, -9.0 + fmod(time * 12.0, 26.0), 17, 1, Color(1, 1, 1, 0.25))
		"my_desk":
			if fmod(time, 1.0) < 0.5:  # the cursor on the hero's screen
				_dot(17, 6, 3, 2, Art.color(level, "my_screen_text"))
		"copier":
			var part := fmod(time, 7.0)
			if part < 2.2:  # somebody's job: light runs under the lid
				_dot(4.0 + pingpong(part * 18.0, 16.0), 5, 2, 4, Art.color(level, "screen_text"))
