extends RefCounted
## Shift Yourself: while the player holds Shift during a working day the hero is the Shark -
## black shades and slicked hair; the world round him slows down (people, thieves, the
## assistant, the clock of the day and every deadline) while he himself is only a little faster;
## he earns more reputation, but suspicion creeps up every second he wears the mask and he gets
## hungry sooner. Let go and he is the quiet clerk again.
## A hungry hero cannot be the Shark: a press is refused, and hunger takes the mask off.
## The mask lives only inside the office (scripts/office.gd drives it and reacts to the
## events update() returns) and is never saved.

const Difficulty := preload("res://scripts/difficulty.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const FADE_IN := 7.0       # how fast the picture follows the mask on (share per second)
const FADE_OUT := 2.6      # and back to the clerk: slower, so that nothing snaps
const DENY_GAP := 0.8      # a refused press says so at most this often, seconds
const KICK_GAP := 0.7      # the big entrance at most this often: fast tapping stays calm
const NOTE_SECONDS := 1.8  # how long "Too hungry" or "Shark ready" stays on the badge
const HUNGRY_STAGE := 1    # from this stage of DayEffects.fatigue() on the mask is refused

static var on := false        # the Shark this very frame
static var shown := 0.0       # 0 the clerk .. 1 the Shark, eased, for every picture and sound
static var held := false      # Shift is down, whatever came of it
static var hungry := false    # too hungry for the mask
static var note := ""         # what the badge says for a moment: "hungry", "ready" or ""
static var note_left := 0.0
static var _carry := 0.0      # suspicion gathered but not yet a whole point
static var _suspended := false   # on, but a window stands over the floor
static var _deny_left := 0.0
static var _kick_left := 0.0


## Called every frame of a working day; allowed is false while a window stands over the floor
## (the mask then waits under it, and comes back silently if Shift is still held).
## Returns what happened: "kick" (on, with the big entrance), "on" (on, quietly), "off",
## "starved" (hunger took it off), "denied" (a press while hungry), "ready" (fed again) or "".
static func update(delta: float, allowed: bool) -> String:
	var event := ""
	var pressed := Input.is_action_pressed("shift")
	var fresh := pressed and not held
	held = pressed
	_deny_left -= delta
	_kick_left -= delta
	note_left -= delta
	var now_hungry := DayEffects.fatigue() >= HUNGRY_STAGE
	if hungry and not now_hungry:
		event = "ready"
		_say("ready")
	hungry = now_hungry
	if not allowed:
		if on:
			on = false
			_suspended = true
	elif on or _suspended:
		if hungry:
			event = "starved"
			_say("hungry")
			_drop()
		elif not held:
			event = "off"
			_drop()
		else:
			on = true
			_suspended = false
	elif held and not hungry and event != "ready":   # fed this very frame: the signal first
		on = true
		event = "kick" if _kick_left <= 0.0 else "on"
		_kick_left = KICK_GAP
	elif held and hungry:
		if fresh and _deny_left <= 0.0:
			event = "denied"
			_deny_left = DENY_GAP
		_say("hungry")   # stays while the key is held, with no new sound
	if note_left <= 0.0:
		note = ""
	var wanted := 1.0 if on else shown if _suspended else 0.0
	shown = move_toward(shown, wanted, (FADE_IN if on else FADE_OUT) * delta)
	if on:
		grow(delta)
	return event


## The day ends with the mask on: it comes off at once (the picture still fades).
## Returns true if there was a mask to take off.
static func stop() -> bool:
	var was := on or _suspended
	_drop()
	return was


## Does the hero wear the shades: on, or waiting under a window.
static func worn() -> bool:
	return on or _suspended


## Suspicion of the time spent in the mask, in whole points.
static func grow(delta: float) -> void:
	_carry += Balance.SHARK_SUSPICION * Difficulty.value("suspicion") * delta
	var whole := floori(_carry)
	if whole > 0:
		_carry -= whole
		GameState.run["suspicion"] = clampi(int(GameState.run.get("suspicion", 0)) + whole, 0,
			Balance.SUSPICION_MAX)


## A new office, the office left, a new run: nothing of the mask is carried over.
static func reset() -> void:
	_drop()
	shown = 0.0
	held = Input.is_action_pressed("shift")   # a key held into the office is not a new press
	hungry = false
	note = ""
	note_left = 0.0
	_carry = 0.0
	_deny_left = 0.0
	_kick_left = 0.0


static func speed_mult() -> float:
	return Balance.SHARK_SPEED if on else 1.0


## How fast everything but the hero goes: eased with the mask, so the world sinks into slow
## motion and comes back out of it smoothly.
static func world_scale() -> float:
	return lerpf(1.0, Balance.SHARK_WORLD, shown)


## How much faster the hero's stomach empties, per real second.
static func hunger_mult() -> float:
	return Balance.SHARK_HUNGER if on else 1.0


static func rep_mult() -> float:
	return Balance.SHARK_REP if on else 1.0


static func _drop() -> void:
	on = false
	_suspended = false


static func _say(what: String) -> void:
	note = what
	note_left = NOTE_SECONDS
