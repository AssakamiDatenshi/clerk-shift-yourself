extends "res://scripts/minigame.gd"
## The canteen counter: the window of the work mini-games around the game of catching the
## dishes (scripts/lunch_game.gd). Esc skips it; the lunch is already eaten.

const LunchGame := preload("res://scripts/lunch_game.gd")


## meal: "tea", "cheap" or "good".
func setup_lunch(meal: String) -> void:
	mode = "lunch"
	level = GameState.level()
	task = {"local": true, "lunch": true}  # no assignment stands behind this window
	size = Vector2(480, 360)
	z_index = 40
	var activity := LunchGame.new()
	activity.meal = meal
	game = activity
	title = UI.label(self, "", Vector2(PANEL.position.x, 64), Vector2(PANEL.size.x, 24), 15, UI.ACCENT,
		HORIZONTAL_ALIGNMENT_CENTER)
	note = UI.label(self, "", Vector2(PANEL.position.x + 6, 266), Vector2(PANEL.size.x - 12, 28), 10, UI.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	note.max_lines_visible = 2
	UI.label(self, Texts.t("lunch.game.skip"), Vector2(PANEL.position.x, 297), Vector2(PANEL.size.x, 16), 9, UI.DIM,
		HORIZONTAL_ALIGNMENT_CENTER)
	game.start(self)
	_refresh()
