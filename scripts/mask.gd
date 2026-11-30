extends RefCounted
## Shift Yourself: while the player holds Shift during a working day the hero is the Shark -
## black shades, slicked hair, a faster walk and more reputation for everything he earns, but
## suspicion creeps up every second he wears the mask. Let go and he is the quiet clerk again.
## The mask lives only inside the office (scripts/office.gd drives it) and is never saved.

const Difficulty := preload("res://scripts/difficulty.gd")
const FADE := 6.0          # how fast the picture follows the mask (share per second)

static var on := false     # the Shark this very frame
static var shown := 0.0    # 0 the clerk .. 1 the Shark, eased, for the colours of the floor
static var _carry := 0.0   # suspicion gathered but not yet a whole point


## Called every frame of a working day; allowed is false while a window stands over the floor.
static func update(delta: float, allowed: bool) -> void:
	var was := on
	on = allowed and Input.is_action_pressed("shift")
	if on and not was:
		Sound.play("shark")
	shown = move_toward(shown, 1.0 if on else 0.0, FADE * delta)
	if on:
		grow(delta)


## Suspicion of the time spent in the mask, in whole points.
static func grow(delta: float) -> void:
	_carry += Balance.SHARK_SUSPICION * Difficulty.value("suspicion") * delta
	var whole := floori(_carry)
	if whole > 0:
		_carry -= whole
		GameState.run["suspicion"] = clampi(int(GameState.run.get("suspicion", 0)) + whole, 0,
			Balance.SUSPICION_MAX)


## The day is over or the office is left: the clerk takes the mask off.
static func reset() -> void:
	on = false
	shown = 0.0
	_carry = 0.0


static func speed_mult() -> float:
	return Balance.SHARK_SPEED if on else 1.0


static func rep_mult() -> float:
	return Balance.SHARK_REP if on else 1.0
