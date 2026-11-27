extends RefCounted
## One exported picture of assets/sprites: the PNG (frames side by side) and the facts of its
## sidecar <name>.json written by tools/export_all.ps1 (see docs/ART_PIPELINE.md). A PNG
## without a sidecar is a single picture. Get one from Art.sprite() or Art.find().

var name := ""                # path under assets/sprites, without ".png"
var texture: Texture2D
var size := Vector2.ZERO      # one frame
var frames := 1
var origin: Variant = null    # Vector2, the "origin" slice; null if the file has none
var patch: Array = []         # nine-patch borders: left, top, right, bottom
var tint := false             # painted white, multiplied by the colour the game asks for
var slices: Dictionary = {}   # name -> Rect2 inside a frame
var _cut: Dictionary = {}     # frame -> AtlasTexture


func setup(sprite_name: String, picture: Texture2D, meta: Dictionary) -> void:
	name = sprite_name
	texture = picture
	frames = maxi(1, int(meta.get("frames", 1)))
	size = Vector2(floorf(picture.get_width() / float(frames)), picture.get_height())
	if meta.has("origin"):
		origin = Vector2(meta["origin"][0], meta["origin"][1])
	patch = (meta.get("patch", []) as Array).map(func(value): return int(value))
	tint = bool(meta.get("tint", false))
	for key in meta.get("slices", {}):
		var box: Array = meta["slices"][key]
		slices[key] = Rect2(box[0], box[1], box[2], box[3])


## The part of the PNG a frame takes; frame numbers wrap around.
func region(frame: int = 0) -> Rect2:
	return Rect2(Vector2(posmod(frame, frames) * size.x, 0), size)


func frame_texture(frame: int = 0) -> Texture2D:
	if frames == 1:
		return texture
	var key := posmod(frame, frames)
	if not _cut.has(key):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = region(key)
		_cut[key] = atlas
	return _cut[key]


func has_slice(slice_name: String) -> bool:
	return slices.has(slice_name)


func slice(slice_name: String) -> Rect2:
	return slices.get(slice_name, Rect2())


## The top-left corner of the picture when its origin goes to "at". anchor is the point used
## when the file has no origin slice of its own.
func corner(at: Vector2, anchor: Vector2 = Vector2.ZERO, scale: float = 1.0) -> Vector2:
	var point: Vector2 = anchor if origin == null else origin
	return at - point * scale


func draw(ci: CanvasItem, at: Vector2, frame: int = 0, color: Color = Color.WHITE, anchor: Vector2 = Vector2.ZERO,
		scale: float = 1.0) -> void:
	ci.draw_texture_rect_region(texture, Rect2(corner(at, anchor, scale), size * scale), region(frame), color)


## The frame stretched over an area.
func draw_area(ci: CanvasItem, area: Rect2, frame: int = 0, color: Color = Color.WHITE) -> void:
	ci.draw_texture_rect_region(texture, area, region(frame), color)


## Nine-patch: the corners keep their size, the edges and the middle are stretched.
func draw_patch(ci: CanvasItem, area: Rect2, frame: int = 0, color: Color = Color.WHITE) -> void:
	if patch.size() != 4:
		draw_area(ci, area, frame, color)
		return
	var from := region(frame)
	var left := minf(patch[0], area.size.x)
	var top := minf(patch[1], area.size.y)
	var right := minf(patch[2], area.size.x - left)
	var bottom := minf(patch[3], area.size.y - top)
	var across := [[0.0, left, 0.0, left],
		[left, area.size.x - left - right, patch[0], size.x - patch[0] - patch[2]],
		[area.size.x - right, right, size.x - right, right]]
	var down := [[0.0, top, 0.0, top],
		[top, area.size.y - top - bottom, patch[1], size.y - patch[1] - patch[3]],
		[area.size.y - bottom, bottom, size.y - bottom, bottom]]
	for row in down:
		for column in across:
			if column[1] <= 0.0 or row[1] <= 0.0 or column[3] <= 0.0 or row[3] <= 0.0:
				continue
			ci.draw_texture_rect_region(texture,
				Rect2(area.position + Vector2(column[0], row[0]), Vector2(column[1], row[1])),
				Rect2(from.position + Vector2(column[2], row[2]), Vector2(column[3], row[3])), color)
