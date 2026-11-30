extends Node2D
## The Shark's badge in the top left corner of the floor (scripts/mask.gd): a shark's head in
## black shades (ui/shark_badge: frame 0 ready, 1 on, 2 hungry) with
## the Shift key while the mask is ready, pink with "SHARK" while it is on, grey and crossed out
## while the hero is too hungry ("Too hungry" for a moment after a refused press, never
## repeated while the key is held), and "Shark ready" for a moment after a meal.

const Mask := preload("res://scripts/mask.gd")
const Icons := preload("res://scripts/icons.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const Layout := preload("res://scripts/layout.gd")
const NEON := Color("ff297a")
const READY := Color("4ff0ff")
const AT := Vector2(5, Layout.VIEW.position.y + 4)
const SCALE := 2.0         # the head drawn twice as large: shades and teeth must read

var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var icon_at := AT
	var text_at := AT + Vector2(44, 20)
	if Mask.hungry:
		Art.blit(self, "ui/shark_badge", icon_at, 2, Color.WHITE, Vector2.ZERO, SCALE)
		Icons.draw(self, "cross", icon_at + Vector2(11, 6), Color(UITheme.BAD, 0.95), 2)
		if Mask.note == "hungry":
			Art.draw_text(self, text_at, Texts.t("hud.shark_badge_hungry"), 0, UITheme.WARN, 11)
		return
	if Mask.on:
		Art.blit(self, "ui/shark_badge", icon_at, 1, Color.WHITE, Vector2.ZERO, SCALE)
		Art.draw_text(self, text_at, Texts.t("hud.shark_badge"), 0, NEON.lightened(0.35), 11)
		return
	# a slow breath, never a flash: the badge glows up a little for the "ready" moment
	var lift := 0.25 + 0.15 * sin(time * 4.0) if Mask.note == "ready" else 0.0
	Art.blit(self, "ui/shark_badge", icon_at, 0, Color.WHITE.lerp(READY.lightened(0.5), lift), Vector2.ZERO, SCALE)
	if Mask.note == "ready":
		Art.draw_text(self, text_at, Texts.t("hud.shark_badge_ready"), 0, READY.lightened(0.3), 11)
	else:
		UITheme.key_cap(self, AT + Vector2(44, 9), "Shift")
