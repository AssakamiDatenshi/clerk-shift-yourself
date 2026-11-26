extends RefCounted
## Work thieves among the staff. Stub: nobody steals yet.

var office: Node


func setup(owner_office: Node) -> void:
	office = owner_office


## Called while the working day runs.
func update(_delta: float) -> void:
	pass


## Is this employee moved by the thief logic instead of by the usual office routine?
func controls(_employee: RefCounted) -> bool:
	return false


## What the action button would do near a thief: {"kind": "thief", "person", "label", "score"}
## or empty. The lower score wins (office.nearest()).
func nearest(_at: Vector2) -> Dictionary:
	return {}


func stop(_target: Dictionary) -> void:
	pass


## Thefts in progress, drawn above the thief: {"pos" in floor pixels, "progress" 0..1}.
func alerts() -> Array:
	return []
