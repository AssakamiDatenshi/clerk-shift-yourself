extends Control
## From the office door to the night street, on foot or by car. Stub: goes straight on.


func _ready() -> void:
	await get_tree().create_timer(0.1).timeout
	# a screen opened for a check, beside another one, must not take the game anywhere
	if get_tree().current_scene == self:
		GameState.go("night_street")
