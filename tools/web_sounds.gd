extends Node
## Renders every synthesized placeholder of autoload/sound.gd into assets/sounds_web/<name>.wav
## for the browser build, which has no threads to synthesize them at the start. Run again after
## a sound in scripts/synth.gd changes:
##   godot --headless --path . res://tools/web_sounds.tscn

const Synth := preload("res://scripts/synth.gd")


func _ready() -> void:
	var folder := ProjectSettings.globalize_path(Sound.WEB_SOUNDS)
	DirAccess.make_dir_recursive_absolute(folder)
	var made := 0
	for sound: String in Sound.VOLUME:
		var stream: AudioStreamWAV = Synth.new().render(sound, Sound.LOOPS.has(sound))
		if stream.save_to_wav(folder.path_join(sound + ".wav")) == OK:
			made += 1
		else:
			printerr("FAIL: cannot write " + sound)
	print("WEB SOUNDS: %d of %d written to %s" % [made, Sound.VOLUME.size(), folder])
	Sound.quit_game(0 if made == Sound.VOLUME.size() else 1)
