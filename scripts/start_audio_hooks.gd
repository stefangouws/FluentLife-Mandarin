extends Node
## Clean placeholder Audio Hook Manager for Fluent Life Start Screen & Street Ambience.
## Drop WAV, OGG, or MP3 files into res://assets/audio/ matching any hook name below
## (e.g., res://assets/audio/ambientCafeLoop.ogg, menuHoverTileClick.wav, etc.)
## and they load automatically — with tactile procedural SFX fallbacks until assets are added!

const AUDIO_DIR: String = "res://assets/audio/"

@export var ambientCafeLoop: String = "res://assets/audio/ambientCafeLoop"
@export var menuHoverTileClick: String = "res://assets/audio/menuHoverTileClick"
@export var menuVoiceNewGame: String = "res://assets/audio/menuVoiceNewGame"
@export var menuVoiceLoadGame: String = "res://assets/audio/menuVoiceLoadGame"
@export var menuVoiceSettings: String = "res://assets/audio/menuVoiceSettings"
@export var chatterSnippet01: String = "res://assets/audio/chatterSnippet01"
@export var chatterSnippet02: String = "res://assets/audio/chatterSnippet02"
@export var chatterSnippet03: String = "res://assets/audio/chatterSnippet03"
@export var windGustSfx: String = "res://assets/audio/windGustSfx"

var audio_enabled: bool = true
var voiceover_enabled: bool = true
var master_volume: float = 0.85

var _ambient_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _cached_streams: Dictionary = {}
var _synth_tile_click: AudioStreamWAV
var _synth_wind_gust: AudioStreamWAV
var _synth_chatter_chime: AudioStreamWAV


func _ready() -> void:
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientCafeLoopPlayer"
	add_child(_ambient_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "MenuSfxPlayer"
	add_child(_sfx_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoiceoverPlayer"
	add_child(_voice_player)

	_synth_tile_click = _build_mahjong_tile_click_wav()
	_synth_wind_gust = _build_wind_gust_wav()
	_synth_chatter_chime = _build_soft_chatter_wav()
	_apply_volumes()


func apply_settings(p_audio: bool, p_voice: bool, p_vol: float) -> void:
	audio_enabled = p_audio
	voiceover_enabled = p_voice
	master_volume = clampf(p_vol, 0.0, 1.0)
	_apply_volumes()
	if not audio_enabled:
		_ambient_player.stop()
	elif _ambient_player.stream != null and not _ambient_player.playing:
		_ambient_player.play()


func start_ambient_cafe_loop() -> void:
	if not audio_enabled:
		return
	var st: AudioStream = _resolve_stream(ambientCafeLoop)
	if st != null:
		_ambient_player.stream = st
		_ambient_player.play()


func play_menu_hover_tile_click() -> void:
	if not audio_enabled:
		return
	var st: AudioStream = _resolve_stream(menuHoverTileClick)
	_sfx_player.stream = st if st != null else _synth_tile_click
	_sfx_player.pitch_scale = randf_range(0.96, 1.05)
	_sfx_player.play()


func play_menu_voice(hook_name: String) -> void:
	if not audio_enabled or not voiceover_enabled:
		return
	var base: String = ""
	match hook_name:
		"menuVoiceNewGame": base = menuVoiceNewGame
		"menuVoiceLoadGame": base = menuVoiceLoadGame
		"menuVoiceSettings": base = menuVoiceSettings
		_: return
	var st: AudioStream = _resolve_stream(base)
	if st != null:
		_voice_player.stream = st
		_voice_player.pitch_scale = 1.0
		_voice_player.play()


func play_chatter_snippet(index: int) -> void:
	if not audio_enabled or not voiceover_enabled:
		return
	var bases: Array[String] = [chatterSnippet01, chatterSnippet02, chatterSnippet03]
	var base: String = bases[clampi(index, 0, bases.size() - 1)]
	var st: AudioStream = _resolve_stream(base)
	_voice_player.stream = st if st != null else _synth_chatter_chime
	_voice_player.pitch_scale = randf_range(0.94, 1.08)
	_voice_player.play()


func play_wind_gust() -> void:
	if not audio_enabled:
		return
	var st: AudioStream = _resolve_stream(windGustSfx)
	_sfx_player.stream = st if st != null else _synth_wind_gust
	_sfx_player.pitch_scale = randf_range(0.92, 1.06)
	_sfx_player.play()


func set_intro_ducking(duck: bool) -> void:
	if _ambient_player == null:
		return
	if duck:
		_ambient_player.stop()
	elif audio_enabled and _ambient_player.stream != null and not _ambient_player.playing:
		_ambient_player.play()


func play_pocket_recorder_clue() -> void:
	if not audio_enabled:
		return
	var click_on: AudioStream = _resolve_stream("res://assets/audio/intro/recorderClickOn.wav")
	var whisper: AudioStream = _resolve_stream("res://assets/audio/intro/muffledVoiceClip.mp3")
	var click_off: AudioStream = _resolve_stream("res://assets/audio/intro/recorderClickOff.wav")
	if click_on != null:
		_sfx_player.stream = click_on
		_sfx_player.pitch_scale = 1.0
		_sfx_player.play()
	if whisper != null and voiceover_enabled:
		var tw: Tween = create_tween()
		tw.tween_interval(0.32)
		tw.tween_callback(func() -> void:
			_voice_player.stream = whisper
			_voice_player.pitch_scale = 1.0
			_voice_player.play()
		)
		if click_off != null:
			tw.tween_interval(whisper.get_length() + 0.15)
			tw.tween_callback(func() -> void:
				_sfx_player.stream = click_off
				_sfx_player.pitch_scale = 1.0
				_sfx_player.play()
			)


func _apply_volumes() -> void:
	var db: float = linear_to_db(maxf(0.001, master_volume)) if audio_enabled else -80.0
	if _ambient_player != null:
		_ambient_player.volume_db = db - 6.0
	if _sfx_player != null:
		_sfx_player.volume_db = db - 4.0
	if _voice_player != null:
		_voice_player.volume_db = db - 2.0


func _resolve_stream(base_path: String) -> AudioStream:
	if _cached_streams.has(base_path):
		return _cached_streams[base_path]
	for ext: String in ["", ".ogg", ".wav", ".mp3"]:
		var full: String = base_path + ext
		if ResourceLoader.exists(full):
			var res: Resource = load(full)
			if res is AudioStream:
				_cached_streams[base_path] = res
				return res
	_cached_streams[base_path] = null
	return null


func _build_mahjong_tile_click_wav() -> AudioStreamWAV:
	# Crisp 48ms resonant wooden/ivory mahjong tile click
	var rate: int = 22050
	var samples: int = int(rate * 0.048)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var t: float = float(i) / float(rate)
		var env: float = exp(-t * 95.0)
		var sig: float = (sin(TAU * 1180.0 * t) * 0.55 + sin(TAU * 2650.0 * t) * 0.30 + sin(TAU * 480.0 * t) * 0.15) * env * 0.35
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_wind_gust_wav() -> AudioStreamWAV:
	# Soft 0.75s filtered autumn breeze swell
	var rate: int = 16000
	var samples: int = int(rate * 0.75)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var lp: float = 0.0
	for i: int in range(samples):
		var p: float = float(i) / float(samples)
		var env: float = sin(PI * p) * sin(PI * p)
		var n: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.055)
		var s16: int = clampi(int(lp * env * 0.22 * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_soft_chatter_wav() -> AudioStreamWAV:
	# Gentle warm double-note murmur chime for overheard Mandarin snippet hover
	var rate: int = 22050
	var samples: int = int(rate * 0.16)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var t: float = float(i) / float(rate)
		var freq: float = 523.25 if t < 0.075 else 659.25
		var lt: float = t if t < 0.075 else (t - 0.075)
		var env: float = exp(-lt * 26.0)
		var sig: float = sin(TAU * freq * t) * env * 0.18
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
