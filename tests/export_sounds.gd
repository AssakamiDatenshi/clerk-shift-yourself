extends Node
## Writes every sound of the game to build/sounds_preview/<name>.wav, so that each can be
## listened to on its own: the code-made placeholders of autoload/sound.gd (a loop twice in a
## row, so that its seam is heard) and the music tracks of assets/audio/music. A file the
## player put into assets/sounds is not exported: it is already there to be heard.
## Prints the peak and the loudness (RMS) of every placeholder, and both with its mix level.
## godot --headless --path . res://tests/export_sounds.tscn --quit-after 20000

const Synth := preload("res://scripts/synth.gd")
const SoundFile := preload("res://scripts/synth_file.gd")
const FOLDER := "res://build/sounds_preview/"


func _ready() -> void:
	Config.path = "user://agent_sounds_settings.json"
	_run.call_deferred()


func _run() -> void:
	var folder := ProjectSettings.globalize_path(FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	var failures := 0
	print("%-12s %6s %6s %8s %8s" % ["sound", "peak", "rms", "mix", "mix rms"])
	for sound in Sound.VOLUME:
		var looped: bool = Sound.LOOPS.has(sound)
		var data: PackedFloat32Array = Synth.new().samples(sound, looped)
		var shown := data
		if looped:
			shown = data.duplicate()
			shown.append_array(data)
		var wav := Synth.to_wav(shown, false)
		if wav.save_to_wav(folder.path_join(sound + ".wav")) != OK or data.is_empty():
			failures += 1
			printerr("cannot export " + sound)
			continue
		var peak := 0.0
		var power := 0.0
		for value in data:
			peak = maxf(peak, absf(value))
			power += value * value
		var rms := sqrt(power / data.size())
		var level: float = Sound.VOLUME[sound]
		print("%-12s %6.2f %6.1f %8.1f %8.1f" % [sound, peak, linear_to_db(rms), level,
			linear_to_db(rms) + level])
	for track in [Sound.MENU_THEME, Sound.WORK_THEME]:
		var found: AudioStream = null
		for extension in Sound.EXTENSIONS:
			var path: String = Sound.MUSIC + track + extension
			if FileAccess.file_exists(path):
				found = SoundFile.read(path)
				if found is AudioStreamWAV:
					found.save_to_wav(folder.path_join(track + ".wav"))
				elif found:
					DirAccess.copy_absolute(ProjectSettings.globalize_path(path),
						folder.path_join(track + extension))
				break
		if found == null:
			failures += 1
			printerr("no music track: " + track)
		else:
			print("%-12s %.1f s, mix %.1f dB" % [track, found.get_length(), float(Sound.MUSIC_DB[track])])
	print("export_sounds: %s -> %s" % ["OK" if failures == 0 else "FAILED", folder])
	Sound.quit_game(0 if failures == 0 else 1)
