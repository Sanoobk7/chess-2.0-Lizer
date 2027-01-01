extends Node
## Plays every sound. Autoloaded as "Audio". Music and effects run on separate
## buses so their volumes are independent.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const SFX_NAMES: Array[String] = ["select", "move_1", "move_2", "move_3", "move_knight", "slide", "leap",
	"capture_1", "capture_2", "capture_heavy", "invalid", "check", "checkmate", "draw",
	"turn", "button", "borrow", "ignite", "promote"]
const VOICES := 8
const FADE_SECONDS := 1.2
const SILENT_DB := -60.0

var _sounds: Dictionary[String, AudioStream] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music: AudioStreamPlayer
var _track := ""
var _last_variant: Dictionary[String, int] = {}
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for sound in SFX_NAMES:
		_sounds[sound] = load(SFX_DIR + sound + ".wav")
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		_voices.append(voice)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	Settings.changed.connect(_apply_volumes)
	_apply_volumes()


## Plays an effect with a little pitch drift so repeated moves do not grate.
func play(sound: String, pitch := 1.0, drift := 0.03) -> void:
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = _sounds[sound]
	voice.pitch_scale = pitch * randf_range(1.0 - drift, 1.0 + drift)
	voice.play()


## Plays "<base>_1".."<base>_n", never the same one twice running.
func play_variant(base: String, count: int, pitch := 1.0) -> void:
	var pick := randi_range(1, count)
	if count > 1 and pick == _last_variant.get(base, 0):
		pick = pick % count + 1
	_last_variant[base] = pick
	play("%s_%d" % [base, pick], pitch)


func play_music(track: String) -> void:
	if _track == track:
		return
	_track = track
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, "volume_db", SILENT_DB, FADE_SECONDS * 0.5)
	_fade.tween_callback(_start_track.bind(track))
	_fade.tween_property(_music, "volume_db", 0.0, FADE_SECONDS)


## Lowers the music for a moment so a decisive sound stands alone.
func duck(seconds: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", -18.0, 0.15)
	_fade.tween_interval(seconds)
	_fade.tween_property(_music, "volume_db", 0.0, FADE_SECONDS)


func _start_track(track: String) -> void:
	var stream: AudioStreamOggVorbis = load(MUSIC_DIR + track + ".ogg")
	stream.loop = true
	_music.stream = stream
	_music.volume_db = SILENT_DB
	_music.play()


func _apply_volumes() -> void:
	for entry: Array in [["Music", "music_volume"], ["SFX", "sfx_volume"]]:
		var bus := AudioServer.get_bus_index(entry[0])
		var volume: float = Settings.get_value(entry[1])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
		AudioServer.set_bus_mute(bus, volume <= 0.001)


func _notification(what: int) -> void:
	if _music == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_music.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_music.stream_paused = false
