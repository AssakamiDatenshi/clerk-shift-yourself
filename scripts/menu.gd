extends Control

func _ready() -> void:
	var label := Label.new()
	label.text = "Клерк"
	add_child(label)
