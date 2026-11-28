extends "res://scripts/reprisal.gd"
## The finale: the scene in the alley turned round. The hero walks home the way he once waited
## for others, stops and breathes out, tired; out of the dark comes his assistant. The same
## shots follow - faces, the red axe, the blow with its flash and slow motion - but now the
## hero is the one it falls on. It ends in black almost at once: nothing of what is left is
## shown. No text; one key skips it; "blood" off works as in the other scene.
## Values: data/cutscene.json, "finale" over the common ones.
##
## The names of the base scene stay: "hero" is the one with the axe (here the assistant),
## "victim" the one it is raised at (here the hero).


static func play(parent: Node, after: Callable) -> Control:
	var scene: Control = load("res://scripts/finale_scene.gd").new()
	scene._after = after
	ShopWindow.attach(parent, scene)
	return scene


func _load_settings() -> Dictionary:
	var result: Dictionary = super()
	var own: Dictionary = result["finale"]
	for part: String in own:
		if own[part] is Dictionary:
			(result[part] as Dictionary).merge(own[part], true)
	return result


func _make_looks() -> Dictionary:
	var helper := Art.assistant_look()
	helper["mood"] = "stern"   # nothing of the usual smile
	helper["inner"] = helper.get("inner", helper["shirt"])
	var hero := Art.hero_look()
	hero["posture"] = "tired"
	hero["glasses"] = 0   # he has taken them off: the eyes tell this scene
	return {"hero": helper, "victim": hero}


func _faces_wanted() -> Dictionary:
	return {"hero": ["calm"], "victim": ["calm", "surprise", "fear"]}


## The hero comes along the alley alone, stops and sighs; then somebody steps out of the dark.
func _wide() -> void:
	var own: Dictionary = settings["wide"]
	_street()
	var stop := float(own["stop"])
	_walker("victim", 48.0, float(own["hero_at"]), stop, "right", PINK)
	var stage := _stage
	var tween := stage.create_tween()
	tween.tween_interval(float(own["sigh"]))
	tween.tween_callback(_sigh)
	tween.tween_interval(maxf(0.01, float(own["appear"]) - float(own["sigh"])))
	tween.tween_callback(func():
		_walker("hero", 262.0, float(own["helper_at"]), float(own["helper_walk"]), "left", CYAN)
		Sound.play("steps"))
	_camera(own["zoom"], own["focus"], float(own["seconds"]))
	Sound.play("alley_steps")


## A long breath out: a little cloud before the face.
func _sigh() -> void:
	if shot != "wide":
		return
	var cloud := Sprite2D.new()
	cloud.texture = Art.need("cutscene/puff")
	cloud.position = Vector2(float(settings["wide"]["hero_at"]) + 14.0, FEET - 30.0)
	cloud.scale = Vector2(0.5, 0.5)
	cloud.modulate = Color(0.95, 0.93, 1.0, 0.85)
	_stage.add_child(cloud)
	var tween := cloud.create_tween()
	tween.tween_property(cloud, "position", cloud.position + Vector2(13, -8), 1.4)
	tween.parallel().tween_property(cloud, "scale", Vector2(1.5, 1.5), 1.4)
	tween.parallel().tween_property(cloud, "modulate:a", 0.0, 1.4)
	Sound.play("breath")
