extends Node2D
## A character on screen: AnimatedSprite2D over a round shadow. The node position is the feet.

const SIZE := Vector2(32, 32)
const FEET := Vector2(16, 30)  # where the feet are inside a frame

var sprite := AnimatedSprite2D.new()
var shadow := Sprite2D.new()
var _look := ""


func _init() -> void:
	shadow.position = Vector2(0, -1)
	add_child(shadow)
	sprite.centered = false
	sprite.offset = -FEET
	add_child(sprite)


func _ready() -> void:
	shadow.texture = Art.shadow_texture()
	Effects.changed.connect(_apply)
	_apply()


func _apply() -> void:
	shadow.self_modulate.a = 1.0 if Effects.on("blob_shadows") else 0.0


## Shows an animation of a look at a feet position. A still pose stays on its first frame.
func pose(look: Dictionary, anim: String, feet: Vector2, moving: bool = true) -> void:
	var signature := str(look)
	if signature != _look:
		_look = signature
		sprite.sprite_frames = Art.frames(look)
		sprite.animation = anim
		sprite.frame = randi() % sprite.sprite_frames.get_frame_count(anim)  # people do not breathe in step
	if sprite.animation != anim:
		sprite.animation = anim
		sprite.frame = 0
	if not moving:
		sprite.stop()
		sprite.frame = 0
	elif not sprite.is_playing() and anim != "pickup":
		sprite.play()
	elif anim == "pickup" and sprite.frame == 0 and not sprite.is_playing():
		sprite.play()
	position = feet.round()
