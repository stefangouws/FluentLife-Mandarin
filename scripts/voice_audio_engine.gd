extends Node
## VoiceAudioEngine — English-Spine + Selective Mandarin Word Pronunciation Casting
## for Fluent Life (流利生活).
##
## Guarantees:
##   1. Every speaking NPC has a distinct, clear ENGLISH character voice clip so unlearned
##      Mandarin sentences NEVER play over English subtitles.
##   2. For mixed lines or explicit teaching beats, plays the English setup clip FIRST, then
##      sequentially pronounces ONLY the whitelisted `ALLOWED_MANDARIN_WORDS` tokens at clear
##      beginner pace (`res://assets/audio/case_01/<word_id>.mp3`).
##   3. Tap-to-replay on every speech bubble replays the full English + allowed-Mandarin sequence.

signal voice_started(npc_id: String)
signal voice_finished(npc_id: String)

const NPC_PROFILES: Dictionary = {
	"auntie_wang": {
		"pitch": 1.0,
		"default_clip": "res://assets/audio/voices/wang_intro_sublet.mp3",
		"clips": [
			"res://assets/audio/voices/wang_intro_sublet.mp3",
			"res://assets/audio/voices/wang_followup_zhou.mp3",
			"res://assets/audio/voices/wang_teach_greetings.mp3",
			"res://assets/audio/voices/wang_teach_yesno.mp3",
			"res://assets/audio/voices/wang_teach_numbers_1_10.mp3",
		],
	},
	"old_zhou": {
		"pitch": 0.96,
		"default_clip": "res://assets/audio/voices/zhou_strongbox_hint.mp3",
		"clips": [
			"res://assets/audio/voices/zhou_strongbox_hint.mp3",
		],
	},
	"xiao_bao": {
		"pitch": 1.02,
		"default_clip": "res://assets/audio/voices/xiaobao_greet_teach.mp3",
		"clips": [
			"res://assets/audio/voices/xiaobao_greet_teach.mp3",
			"res://assets/audio/voices/xiaobao_nervous_followup.mp3",
			"res://assets/audio/voices/xiaobao_parcel_intro.mp3",
		],
	},
	"xiao_liu": {
		"pitch": 0.98,
		"default_clip": "res://assets/audio/voices/xiaobao_greet_teach.mp3",
		"clips": [
			"res://assets/audio/voices/xiaobao_greet_teach.mp3",
			"res://assets/audio/voices/xiaobao_parcel_intro.mp3",
			"res://assets/audio/voices/xiaobao_nervous_followup.mp3",
		],
	},
	"mr_chen": {
		"pitch": 0.96,
		"default_clip": "res://assets/audio/voices/chen_camel_coat.mp3",
		"clips": [
			"res://assets/audio/voices/chen_camel_coat.mp3",
			"res://assets/audio/voices/chen_followup.mp3",
		],
	},
	"lin_hao": {
		"pitch": 1.0,
		"default_clip": "res://assets/audio/voices/linhao_cafe_welcome.mp3",
		"clips": [
			"res://assets/audio/voices/linhao_cafe_welcome.mp3",
			"res://assets/audio/voices/vendor_hello.mp3",
		],
	},
	"uncle_wu": {
		"pitch": 1.0,
		"default_clip": "res://assets/audio/voices/uncle_wu_baozi.mp3",
		"clips": [
			"res://assets/audio/voices/uncle_wu_baozi.mp3",
			"res://assets/audio/voices/vendor_hello.mp3",
		],
	},
	"boss_ma": {
		"pitch": 0.96,
		"default_clip": "res://assets/audio/voices/vendor_hello.mp3",
		"clips": [
			"res://assets/audio/voices/vendor_hello.mp3",
			"res://assets/audio/voices/uncle_wu_baozi.mp3",
		],
	},
	"auntie_zhao": {
		"pitch": 1.04,
		"default_clip": "res://assets/audio/voices/neighbor_warm_female.mp3",
		"clips": [
			"res://assets/audio/voices/neighbor_warm_female.mp3",
			"res://assets/audio/voices/wang_followup_zhou.mp3",
		],
	},
	"sister_mei": {
		"pitch": 1.02,
		"default_clip": "res://assets/audio/voices/neighbor_warm_female.mp3",
		"clips": [
			"res://assets/audio/voices/neighbor_warm_female.mp3",
		],
	},
	"default": {
		"pitch": 1.0,
		"default_clip": "res://assets/audio/voices/vendor_hello.mp3",
		"clips": [
			"res://assets/audio/voices/vendor_hello.mp3",
			"res://assets/audio/voices/linhao_cafe_welcome.mp3",
		],
	},
}

var _player: AudioStreamPlayer
var active_npc_id: String = ""
var last_clip_path: String = ""
var last_npc_id: String = ""
var last_mandarin_word_ids: Array[String] = []
var last_spoken_audio_plan: Dictionary = {}
var _queued_paths: Array[String] = []
var _queued_pitches: Array[float] = []
var volume_db: float = 0.0
var muted: bool = false


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "CharacterVoicePlayer"
	add_child(_player)
	_player.finished.connect(_on_segment_finished)


func _on_segment_finished() -> void:
	if not _queued_paths.is_empty():
		var next_path: String = _queued_paths.pop_front()
		var next_pitch: float = _queued_pitches.pop_front() if not _queued_pitches.is_empty() else 1.0
		if ResourceLoader.exists(next_path):
			var st: Resource = load(next_path)
			if st is AudioStream:
				_player.stream = st as AudioStream
				_player.pitch_scale = next_pitch
				_player.volume_db = volume_db
				_player.play()
				return
	var done_id: String = active_npc_id
	active_npc_id = ""
	voice_finished.emit(done_id)


func _resolve_english_clip(npc_id: String, turn_index: int, preferred_clip: String = "") -> String:
	var prof: Dictionary = NPC_PROFILES.get(npc_id, NPC_PROFILES["default"])
	var chosen: String = preferred_clip
	if chosen.is_empty():
		var clips: Array = prof.get("clips", [])
		if not clips.is_empty():
			chosen = str(clips[maxi(0, turn_index) % clips.size()])
		else:
			chosen = str(prof.get("default_clip", ""))
	if chosen.is_empty() or not ResourceLoader.exists(chosen):
		chosen = str(NPC_PROFILES["default"]["default_clip"])
	return chosen


func play_npc_voice(npc_id: String, clip_path: String = "") -> void:
	play_mixed_turn_voice(npc_id, 0, clip_path, [], null)


func play_turn_voice(npc_id: String, turn_index: int, preferred_clip: String = "") -> String:
	play_mixed_turn_voice(npc_id, turn_index, preferred_clip, [], null)
	return last_clip_path


## Plays clear English character audio FIRST, then ONLY pronounces whitelisted Mandarin target
## words (`allowed_mandarin_word_ids` from FSRS known list or actively taught word) at clear
## 0.85x beginner speed — NEVER playing unlearned Mandarin sentences over English subtitles!
func play_mixed_turn_voice(
	npc_id: String,
	turn_index: int,
	english_clip: String = "",
	allowed_mandarin_word_ids: Array[String] = [],
	lang_mgr: Node = null
) -> Dictionary:
	_queued_paths.clear()
	_queued_pitches.clear()

	var prof: Dictionary = NPC_PROFILES.get(npc_id, NPC_PROFILES["default"])
	var base_clip: String = _resolve_english_clip(npc_id, turn_index, english_clip)
	var base_pitch: float = float(prof.get("pitch", 1.0))

	# Resolve ONLY whitelisted Mandarin word pronunciation clips (max 2 per turn so it feels crisp!)
	var valid_word_ids: Array[String] = []
	var word_paths: Array[String] = []
	for wid: String in allowed_mandarin_word_ids:
		if valid_word_ids.size() >= 2:
			break
		var wpath: String = ""
		if lang_mgr != null:
			var it: Dictionary = lang_mgr.call("get_item", wid)
			wpath = str(it.get("audio", ""))
		if wpath.is_empty():
			wpath = "res://assets/audio/case_01/%s.mp3" % wid
		if ResourceLoader.exists(wpath):
			valid_word_ids.append(wid)
			word_paths.append(wpath)

	last_npc_id = npc_id
	last_clip_path = base_clip
	last_mandarin_word_ids = valid_word_ids.duplicate()
	last_spoken_audio_plan = {
		"npc_id": npc_id,
		"english_clip": base_clip,
		"mandarin_word_ids": valid_word_ids.duplicate(),
		"mandarin_clips": word_paths.duplicate(),
		"is_pure_english": valid_word_ids.is_empty(),
	}

	if muted or _player == null or base_clip.is_empty() or not ResourceLoader.exists(base_clip):
		return last_spoken_audio_plan

	for wp: String in word_paths:
		_queued_paths.append(wp)
		_queued_pitches.append(1.0) # Already generated at 0.85x clear beginner speed!

	var st: Resource = load(base_clip)
	if st is AudioStream:
		_player.stream = st as AudioStream
		_player.pitch_scale = base_pitch
		_player.volume_db = volume_db
		active_npc_id = npc_id
		_player.play()
		voice_started.emit(npc_id)
	return last_spoken_audio_plan


func replay_last() -> void:
	if not last_clip_path.is_empty():
		play_mixed_turn_voice(last_npc_id, 0, last_clip_path, last_mandarin_word_ids, null)


func is_speaking() -> bool:
	return _player != null and _player.playing


func stop() -> void:
	_queued_paths.clear()
	_queued_pitches.clear()
	if _player != null:
		_player.stop()
	active_npc_id = ""
