extends Node2D
## A node that draws itself with a given function: draw.call(self). Used to split scenery
## into separate canvas items (lights and sorting work per item).

var painter: Callable


static func make(parent: Node, draw_function: Callable) -> Node2D:
	var node: Node2D = load("res://scripts/draw_node.gd").new()
	node.painter = draw_function
	parent.add_child(node)
	return node


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
