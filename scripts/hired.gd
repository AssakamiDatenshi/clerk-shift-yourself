extends Control
## The start of a new run, between the name and the loading screen: the hero's resume drops
## onto the boss's desk with his name and photo, and a heavy stamp hits it with "HIRED" - a
## thump, a short shake and wet ink. About 2.6 seconds; any key or click skips it.
## Pictures: screens/desk, hired_resume (slices "photo", "name", "stamp"), hired_stamp,
## hired_print (tools/aseprite/make_screens_hired.lua). Sound: "stamp" (scripts/synth.gd).

const UI := preload("res://scripts/ui.gd")
const UITheme := preload("res://scripts/ui_theme.gd")
const NEXT_SCENE := "loading"
const DROP := 0.5           # the sheet falls onto the desk
const RAISE := 0.95         # the stamp is lifted over the sheet
const HIT := 1.3            # the stamp lands
const LIFT := 1.6           # and goes away again
const DURATION := 2.6
const SHEET := Vector2(240, 66)      # top-left of the resume when it lies still
const TILT := -0.05                   # its angle on the desk, radians

var time := 0.0
var done := false
var hit := false
var hero_name := ""
var _hero := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(640, 360)
	hero_name = str(GameState.run.get("name", ""))
	_hero = Art.hero_look()
	UI.label(self, Texts.t("hired.skip"), Vector2(0, 342), Vector2(640, 14), 11, UITheme.DIM,
		HORIZONTAL_ALIGNMENT_CENTER).z_index = 2
	Sound.play("paper")


func _process(delta: float) -> void:
	time += delta
	if not hit and time >= HIT:
		hit = true
		Sound.play("stamp")
		Effects.shake(5.0, 0.3)
	queue_redraw()
	if time >= DURATION:
		_finish()


func _finish() -> void:
	if not done:
		done = true
		GameState.go(NEXT_SCENE)


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed and not event.is_echo() \
			and time > 0.2:
		get_viewport().set_input_as_handled()
		_finish()


## Where a point of the sheet is on the screen, with the sheet's fall and tilt.
func _on_sheet(point: Vector2) -> Vector2:
	var fall := clampf(time / DROP, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - fall, 3.0)
	var lift := (1.0 - ease) * -300.0
	var turn := TILT + (1.0 - ease) * 0.35
	return SHEET + Vector2(0, lift) + point.rotated(turn)


func _draw() -> void:
	Art.blit(self, "screens/desk", Vector2.ZERO)
	var resume: RefCounted = Art.sprite("screens/hired_resume")
	var fall := clampf(time / DROP, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - fall, 3.0)
	var turn := TILT + (1.0 - ease) * 0.35
	var corner := _on_sheet(Vector2.ZERO)
	# the shadow of the sheet, softer and further while it falls
	var away := (1.0 - ease) * 24.0 + 4.0
	draw_set_transform(corner + Vector2(away, away), turn)
	draw_rect(Rect2(Vector2.ZERO, Vector2(160, 208)), Color(0, 0, 0, 0.35 * ease + 0.1))
	draw_set_transform(corner, turn)
	Art.blit(self, "screens/hired_resume", Vector2.ZERO)
	if resume:
		# the photo: the hero from the waist up
		var photo: Rect2 = resume.slice("photo")
		var picture := Art.frames(_hero).get_frame_texture("idle_down", 0)
		draw_texture_rect_region(picture, Rect2(photo.position + Vector2(2, 2), Vector2(40, 50)),
			Rect2(Vector2(6, 1), Vector2(20, 25)))
		var line: Rect2 = resume.slice("name")
		Art.draw_text(self, line.position + Vector2(0, 9), hero_name, line.size.x, UITheme.INK, 11)
		if hit:
			var place: Rect2 = resume.slice("stamp")
			draw_set_transform(corner + place.get_center().rotated(turn), turn - 0.12)
			Art.blit(self, "screens/hired_print", Vector2.ZERO, 0 if time < HIT + 0.5 else 1)
	draw_set_transform(Vector2.ZERO)
	_draw_stamp(corner, turn)


## The stamp: comes down from above, hangs over the sheet, slams, rises out of the picture.
func _draw_stamp(corner: Vector2, turn: float) -> void:
	if time < DROP * 0.6:
		return
	var resume: RefCounted = Art.sprite("screens/hired_resume")
	var middle: Vector2 = resume.slice("stamp").get_center() if resume else Vector2(80, 130)
	var target := corner + middle.rotated(turn)
	var height: float
	if time < RAISE:
		height = lerpf(260.0, 70.0, (time - DROP * 0.6) / (RAISE - DROP * 0.6))
	elif time < HIT:
		var t := (time - RAISE) / (HIT - RAISE)
		height = lerpf(70.0, 0.0, t * t * t)
	elif time < LIFT:
		height = 0.0
	else:
		height = lerpf(0.0, 320.0, pow((time - LIFT) / 0.6, 2.0))
	# its shadow on the paper grows as it comes closer
	var close := clampf(1.0 - height / 160.0, 0.0, 1.0)
	if close > 0.0 and Effects.on("blob_shadows"):
		var width := lerpf(160.0, 112.0, close)
		draw_texture_rect(Art.shadow_texture(), Rect2(target + Vector2(-width / 2.0 + height * 0.2, -14),
			Vector2(width, 28)), false, Color(1, 1, 1, close))
	var squash := 1.0
	if time >= HIT and time < HIT + 0.08:
		squash = 0.9
	draw_set_transform(target - Vector2(0, height), 0.0, Vector2(2.0 / squash * 0.95, 2.0 * squash))
	Art.blit(self, "screens/hired_stamp", Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
