extends RefCounted
## Cars: PNG files of assets/sprites/street (car_<tier or model>.png, traffic_<name>.png;
## facing right, wheels on the bottom row). The game reaches this through autoload/art.gd.

## The other cars of the evening traffic: street/traffic_<name>.png.
const TRAFFIC := ["taxi", "red", "van", "green", "white", "black", "blue", "orange"]


## pos is the bottom-left corner of a car (96x48), facing right. size shrinks it (the dealer's
## window). Files: street/car_1.png (Lada), car_2.png (German), car_ferrari.png, car_lambo.png.
static func draw_car(ci: CanvasItem, pos: Vector2, tier: int, model: String, size: float = 1.0) -> void:
	pos = pos.round()
	if Effects.on("blob_shadows"):
		ci.draw_texture_rect(Art.shadow_texture(), Rect2(pos + Vector2(-6, -7) * size, Vector2(108, 12) * size), false)
	var picture := hero_car(tier, model)
	var area := (picture.get_size() * size).round()
	ci.draw_texture_rect(picture, Rect2(pos - Vector2(0, area.y), area), false)


## The hero's current car as a texture facing right.
static func hero_car(tier: int, model: String) -> Texture2D:
	# an expensive car without a model named is the first of them
	var id := model if model != "" else "ferrari" if tier >= 3 else str(maxi(1, tier))
	return _picture("street/car_" + id)


## An ordinary car of the traffic, facing right.
static func traffic_car(id: String) -> Texture2D:
	return _picture("street/traffic_" + id)


static func _picture(sprite_name: String) -> Texture2D:
	var sprite: RefCounted = Art.sprite(sprite_name)
	return sprite.frame_texture() if sprite else Art.error_texture()
