extends Node2D
## The Shark's badge in the top left corner of the floor (scripts/mask.gd): the fin icon with
## the Shift key while the mask is ready, pink with "SHARK" while it is on, grey and crossed out
## while the hero is too hungry ("Too hungry" for a moment after a refused press, never
## repeated while the key is held), and "Shark ready" for a moment after a meal.

const Mask := preload("res://scripts/mask.gd")
const Icons := preload("res://scripts/icons.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Layout := preload("res://scripts/layout.gd")
const NEON := Color("ff297a")
const READY := Color("4ff0ff")
const AT := Vector2(6, Layout.VIEW.position.y + 5)

var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var icon_at := AT
	var text_at := AT + Vector2(23, 13)
	if Mask.hungry:
		Icons.draw(self, "shark", icon_at, Color(UITheme.DIM, 0.8), 2)
		Icons.draw(self, "cross", icon_at + Vector2(4, 4), UITheme.BAD)
		if Mask.note == "hungry":
			Art.draw_text(self, text_at, Texts.t("hud.shark_badge_hungry"), 0, UITheme.WARN, 11)
		return
	if Mask.on:
		Icons.draw(self, "shark", icon_at, NEON, 2)
		Art.draw_text(self, text_at, Texts.t("hud.shark_badge"), 0, NEON.lightened(0.35), 11)
		return
	# a slow breath, never a flash: the badge glows up a little for the "ready" moment
	var lift := 0.25 + 0.15 * sin(time * 4.0) if Mask.note == "ready" else 0.0
	Icons.draw(self, "shark", icon_at, READY.lightened(lift), 2)
	if Mask.note == "ready":
		Art.draw_text(self, text_at, Texts.t("hud.shark_badge_ready"), 0, READY.lightened(0.3), 11)
	else:
		UITheme.key_cap(self, AT + Vector2(23, 3), "Shift")
