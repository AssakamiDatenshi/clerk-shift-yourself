extends Control
## One line of key hints: [key cap] what it does, side by side, centred in the width.
## pairs: [[key, text], ...]; a key may hold several caps separated by spaces.

const UITheme := preload("res://scripts/ui_theme.gd")
const GAP := 12.0

var pairs: Array = []
var color := UITheme.DIM


func _draw() -> void:
	var total := 0.0
	for pair in pairs:
		total += _width(pair) + GAP
	var x := floorf((size.x - total + GAP) / 2.0)
	for pair in pairs:
		for key in str(pair[0]).split(" ", false):
			x += UITheme.key_cap(self, Vector2(x, 0), key) + 2.0
		x += 2.0
		draw_string(Art.font(), Vector2(x, 9), str(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, Art.FONT_SIZE, color)
		x += Art.text_width(str(pair[1])) + GAP


func _width(pair: Array) -> float:
	var total := 2.0 + Art.text_width(str(pair[1]))
	for key in str(pair[0]).split(" ", false):
		total += UITheme.key_width(key) + 2.0
	return total
