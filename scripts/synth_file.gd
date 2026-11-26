extends RefCounted
## Reads the player's own sound files (.wav, .ogg, .mp3) straight from disk, without the
## editor import. The structure is checked first, so a broken file gives null instead of
## engine errors.

const WAV_PCM := 1
const WAV_FLOAT := 3
const WAV_EXTENSIBLE := 0xFFFE
const MP3_FRAMES := 3      # so many frames in a row must be sound
const MP3_RATES := {3: [44100, 48000, 32000], 2: [22050, 24000, 16000], 0: [11025, 12000, 8000]}
const MP3_BITRATES_1 := [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
const MP3_BITRATES_2 := [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]


## null if the file cannot be used.
static func read(path: String) -> AudioStream:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var bytes := file.get_buffer(file.get_length())
	match path.get_extension().to_lower():
		"wav":
			var checked := checked_wav(bytes)
			if not checked.is_empty():
				return AudioStreamWAV.load_from_buffer(checked)
		"ogg":
			if valid_ogg(bytes):
				return AudioStreamOggVorbis.load_from_buffer(bytes)
		"mp3":
			if valid_mp3(bytes):
				return AudioStreamMP3.load_from_buffer(bytes)
	return null


static func _tag(bytes: PackedByteArray, at: int, text: String) -> bool:
	return at + text.length() <= bytes.size() and bytes.slice(at, at + text.length()) == text.to_ascii_buffer()


## PCM or float, mono or stereo, with complete "fmt " and "data" chunks. Returns the bytes
## ready for the engine, or nothing if the file cannot be used.
static func checked_wav(bytes: PackedByteArray) -> PackedByteArray:
	var bad := PackedByteArray()
	if bytes.size() < 44 or not _tag(bytes, 0, "RIFF") or not _tag(bytes, 8, "WAVE"):
		return bad
	var at := 12
	var frame := 0         # bytes of one frame, known after "fmt "
	var has_data := false
	while at + 8 <= bytes.size():
		var size := bytes.decode_u32(at + 4)
		var body := at + 8
		if body + size > bytes.size():
			return bad
		if _tag(bytes, at, "fmt "):
			if size < 16:
				return bad
			var format := bytes.decode_u16(body)
			var channels := bytes.decode_u16(body + 2)
			var rate := bytes.decode_u32(body + 4)
			var bits := bytes.decode_u16(body + 14)
			if format == WAV_EXTENSIBLE:
				if size < 40:
					return bad
				format = bytes.decode_u16(body + 24)
				bytes.encode_u16(body, format)  # the engine knows only the plain codes
			var supported := (format == WAV_PCM and bits in [8, 16, 24, 32]) or (format == WAV_FLOAT and bits == 32)
			if not supported or channels < 1 or channels > 2 or rate < 4000 or rate > 192000:
				return bad
			frame = channels * bits / 8
		elif _tag(bytes, at, "data"):
			if frame == 0 or size < frame * 2 or size % frame != 0:
				return bad
			has_data = true
		at = body + size + (size & 1)
	return bytes if has_data else bad


## Ogg Vorbis: every page complete, the identification header sound.
static func valid_ogg(bytes: PackedByteArray) -> bool:
	var at := 0
	var pages := 0
	var ended := false
	while at < bytes.size():
		if at + 27 > bytes.size() or not _tag(bytes, at, "OggS") or bytes[at + 4] != 0:
			return ended and pages >= 3  # a tag may follow the last page
		var segments := bytes[at + 26]
		var body := at + 27 + segments
		if body > bytes.size():
			return false
		var size := 0
		for i in segments:
			size += bytes[at + 27 + i]
		if body + size > bytes.size():
			return false
		if pages == 0:
			if size < 30 or bytes[body] != 1 or not _tag(bytes, body + 1, "vorbis"):
				return false
			if bytes.decode_u32(body + 7) != 0 or bytes[body + 11] == 0 or bytes.decode_u32(body + 12) == 0:
				return false
		ended = ended or (bytes[at + 5] & 4) != 0
		pages += 1
		at = body + size
	return pages >= 3


## MPEG layer III: after the optional ID3 tag several frames follow one another.
static func valid_mp3(bytes: PackedByteArray) -> bool:
	var at := 0
	if bytes.size() > 10 and _tag(bytes, 0, "ID3"):
		at = 10 + ((bytes[6] & 127) << 21 | (bytes[7] & 127) << 14 | (bytes[8] & 127) << 7 | (bytes[9] & 127))
	var limit := mini(bytes.size() - 4, at + 4096)  # some padding is allowed before the first frame
	while at <= limit:
		var found := 0
		var next := at
		while found < MP3_FRAMES:
			var size := _mp3_frame(bytes, next)
			if size == 0 or next + size > bytes.size():
				break
			found += 1
			next += size
		if found >= MP3_FRAMES:
			return true
		at += 1
	return false


## Length of the frame starting at "at", 0 if there is none.
static func _mp3_frame(bytes: PackedByteArray, at: int) -> int:
	if at + 4 > bytes.size() or bytes[at] != 0xFF or (bytes[at + 1] & 0xE0) != 0xE0:
		return 0
	var version := (bytes[at + 1] >> 3) & 3
	var layer := (bytes[at + 1] >> 1) & 3
	var bitrate := bytes[at + 2] >> 4
	var rate := (bytes[at + 2] >> 2) & 3
	if version == 1 or layer != 1 or bitrate == 0 or bitrate == 15 or rate == 3:
		return 0
	var kilobits: int = MP3_BITRATES_1[bitrate] if version == 3 else MP3_BITRATES_2[bitrate]
	var hertz: int = MP3_RATES[version][rate]
	return (144 if version == 3 else 72) * kilobits * 1000 / hertz + ((bytes[at + 2] >> 1) & 1)
