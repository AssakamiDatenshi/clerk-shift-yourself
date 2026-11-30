extends Node2D
## The Shark's badge in the top right corner of the floor (scripts/mask.gd; the top left belongs
## to the reputation that flies up to the star): a shark's head in black shades (ui/shark_badge:
## frame 0 ready, 1 on, 2 starving) with the Shift key to its left while the mask is ready,
## pink with "SHARK" while it is on, grey and crossed out while the hero is too hungry ("Too
## hungry" for a moment after a refused press, never repeated while the key is held), and
## "Shark ready" for a moment after a meal. Words stand to the left of the head.

const Mask := preload("res://scripts/mask.gd")
const Icons := preload("res://scripts/icons.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Layout := preload("res://scripts/layout.gd")
const NEON := Color("ff297a")
const READY := Color("4ff0ff")
const SCALE := 2.0         # the head drawn twice as large: shades and teeth must read
const AT := Vector2(Layout.VIEW.end.x - 20.0 * SCALE - 5.0, Layout.VIEW.position.y + 4)
const GAP := 4.0           # between the words and the head

var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	if Mask.hungry:
		Art.blit(self, "ui/shark_badge", AT, 2, Color.WHITE, Vector2.ZERO, SCALE)
		Icons.draw(self, "cross", AT + Vector2(11, 6), Color(UITheme.BAD, 0.95), 2)
		if Mask.note == "hungry":
			_words(Texts.t("hud.shark_badge_hungry"), UITheme.WARN)
		return
	if Mask.on:
		Art.blit(self, "ui/shark_badge", AT, 1, Color.WHITE, Vector2.ZERO, SCALE)
		_words(Texts.t("hud.shark_badge"), NEON.lightened(0.35))
		return
	# a slow breath, never a flash: the badge glows up a little for the "ready" moment
	var lift := 0.25 + 0.15 * sin(time * 4.0) if Mask.note == "ready" else 0.0
	Art.blit(self, "ui/shark_badge", AT, 0, Color.WHITE.lerp(READY.lightened(0.5), lift), Vector2.ZERO, SCALE)
	if Mask.note == "ready":
		_words(Texts.t("hud.shark_badge_ready"), READY.lightened(0.3))
	else:
		UITheme.key_cap(self, AT + Vector2(-UITheme.key_width("Shift") - GAP, 9), "Shift")


## A line ending just left of the head.
func _words(text: String, color: Color) -> void:
	Art.draw_text(self, AT + Vector2(-Art.text_width(text, 11) - GAP, 20), text, 0, color, 11)
