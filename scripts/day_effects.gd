extends RefCounted
## What food, medicine and hunger do to one working day. Stub: no effects yet.


## How fast the hero walks, as a share of the usual speed.
static func speed_mult() -> float:
	return 1.0


## How fast the working day and the deadlines run.
static func time_mult() -> float:
	return 1.0


## How long the waiting parts of work take (copier, coffee machine), as a share of the usual.
static func work_mult() -> float:
	return 1.0


## The hero had lunch today.
static func lunch_eaten() -> void:
	pass


## The hero went without lunch today.
static func lunch_missed() -> void:
	pass
