extends Node
## Global 3-Stage Diglot Weave Display Engine + FSRS Stability Scheduler
## for Fluent Life (流利生活) — Case #01 ("The Five-Tile Clue" / 五张麻将牌).
##
## 3-Stage Diglot Weave Progression (per vocabulary item & world sign):
##   Stage 1 (Audio + English): Default on start / first exposure (S < 3.0 days or < 2 separate-day recalls).
##   Stage 2 (Audio + Tone-Colored Pinyin): Unlocks at S >= 3.0 days & >= 2 separate-day recalls
##           (or when Case #01 completes for the foundation vocabulary).
##   Stage 3 (Audio + Simplified Hanzi): High stability (S >= 14.0 days & >= 4 separate-day recalls).
##
## Tone Palette:
##   Tone 1: #FF6B6B (Coral)    | Tone 2: #F59E0B (Gold)
##   Tone 3: #10B981 (Emerald)  | Tone 4: #3B82F6 (Cobalt)
##   Neutral: #94A3B8 (Slate)

signal item_stage_changed(item_id: String, new_stage: int)
signal case_state_changed(beat_id: String)
signal clue_unlocked(clue_id: String)
signal clue_connected(from_id: String, to_id: String)
signal sms_received(sms_data: Dictionary)
signal app_unlocked(app_id: String)
signal tape_word_discovered(item_id: String)

const CASE_01_PATH: String = "res://src/data/cases/case_01.json"

const TONE_HEX: Dictionary = {
	1: "#FF6B6B", # Tone 1 — Coral
	2: "#F59E0B", # Tone 2 — Gold
	3: "#10B981", # Tone 3 — Emerald
	4: "#3B82F6", # Tone 4 — Cobalt
	0: "#94A3B8", # Neutral — Slate
}

const FOUNDATION_IDS: Array[String] = [
	"w_hai", "w_baibai", "w_shi", "w_bushi",
	"w_yi", "w_er", "w_san", "w_si", "w_wu",
]

var case_data: Dictionary = {}
var items: Dictionary = {}          # item_id -> full item dict
var sign_catalog: Dictionary = {}   # sign_item_id -> {hanzi, pinyin, syllables, tones, english}
var fsrs_state: Dictionary = {}     # item_id -> {stage, stability, difficulty, reps, lapses, recall_days, separate_day_recalls, exposed, last_review, skills}
var review_log: Array[Dictionary] = []

# Demo preview override: -1 = Auto FSRS (default), 1..3 = force Stage 1 / 2 / 3
var preview_stage_override: int = -1

# Case #01 ("The Five-Tile Clue") 5-Beat Story State
var unlocked_apps: Dictionary = {
	"messages": false,
	"casebook": false,
	"dictaphone": true,
	"wordbook": true,
}
var case_flags: Dictionary = {
	"dictaphone_first_listen_done": false,
	"dictaphone_beat1_solved": false,
	"sms_auntie_sent": false,
	"beat2_greeting_done": false,
	"beat3_yesno_done": false,
	"beat4_mahjong_done": false,
	"cainiao_code_heard": false,
	"cainiao_keypad_cracked": false,
	"case_01_solved": false,
}
var unlocked_clues: Dictionary = {}    # clue_id -> true
var connected_clues: Array[Array] = [] # [[from_id, to_id], ...]
var sms_messages: Array[Dictionary] = []
var npc_goodwill: Dictionary = {
	"auntie_wang": 30,
	"xiao_liu": 25,
	"lin_hao": 30,
}

const TAPE_CASE01_WORDS: Array[String] = ["w_hai", "w_yi", "w_er", "w_san", "w_bushi", "w_ba"]
var tape_new_word_badge: bool = false
var _active_tape_id: String = "tape_402_master"
var _voice_player: AudioStreamPlayer = null
var _current_game_day: int = 1


func _ready() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VocabAudioPlayer"
	add_child(_voice_player)
	_load_case_01()
	_build_world_sign_catalog()


func reset_state() -> void:
	fsrs_state.clear()
	review_log.clear()
	preview_stage_override = -1
	unlocked_apps = {"messages": false, "casebook": false, "dictaphone": true, "wordbook": true}
	case_flags = {
		"dictaphone_first_listen_done": false,
		"dictaphone_beat1_solved": false,
		"sms_auntie_sent": false,
		"beat2_greeting_done": false,
		"beat3_yesno_done": false,
		"beat4_mahjong_done": false,
		"cainiao_code_heard": false,
		"cainiao_keypad_cracked": false,
		"case_01_solved": false,
	}
	unlocked_clues.clear()
	connected_clues.clear()
	sms_messages.clear()
	npc_goodwill = {"auntie_wang": 30, "xiao_liu": 25, "lin_hao": 30}
	_active_tape_id = "tape_402_knock"
	for id: String in items.keys():
		_ensure_fsrs_entry(id)
		item_stage_changed.emit(id, get_stage(id))
	case_state_changed.emit("reset")


func _load_case_01() -> void:
	if not FileAccess.file_exists(CASE_01_PATH):
		push_warning("LanguageDisplayManager: Missing " + CASE_01_PATH)
		return
	var f: FileAccess = FileAccess.open(CASE_01_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	case_data = parsed
	for raw: Variant in case_data.get("vocabularyItems", []):
		if raw is Dictionary:
			var id: String = str(raw.get("id", ""))
			if not id.is_empty():
				items[id] = raw
				_ensure_fsrs_entry(id)


func _build_world_sign_catalog() -> void:
	# Every dynamic shop & street sign starts in Stage 1 (100% English!) immediately after IntroSequence.
	var catalog: Array[Dictionary] = [
		{"id": "sign_canal", "hanzi": "社区广场\n石拱桥", "pinyin": "Shèqū Guǎngchǎng", "syllables": ["Shè", "qū", "Guǎng", "chǎng"], "tones": [4, 1, 3, 3], "english": "Canal Bridge\nPlaza"},
		{"id": "sign_bike_tailor", "hanzi": "修车 · 裁缝铺", "pinyin": "Xiūchē · Cáifengpù", "syllables": ["Xiū", "chē", "Cái", "feng", "pù"], "tones": [1, 1, 2, 0, 4], "english": "Bike Repair & Tailor"},
		{"id": "sign_bakery", "hanzi": "面包房", "pinyin": "Miànbāofáng", "syllables": ["Miàn", "bāo", "fáng"], "tones": [4, 1, 2], "english": "Bakery"},
		{"id": "sign_pharmacy", "hanzi": "大药房", "pinyin": "Dà Yàofáng", "syllables": ["Dà", "Yào", "fáng"], "tones": [4, 4, 2], "english": "Pharmacy"},
		{"id": "sign_barber", "hanzi": "理发店", "pinyin": "Lǐfàdiàn", "syllables": ["Lǐ", "fà", "diàn"], "tones": [3, 4, 4], "english": "Barber Shop"},
		{"id": "sign_conv", "hanzi": "便利店", "pinyin": "Biànlìdiàn", "syllables": ["Biàn", "lì", "diàn"], "tones": [4, 4, 4], "english": "24h Store"},
		{"id": "sign_cainiao", "hanzi": "菜鸟驿站", "pinyin": "Càiniǎo Yìzhàn", "syllables": ["Cài", "niǎo", "Yì", "zhàn"], "tones": [4, 3, 4, 4], "english": "Cainiao Parcel Station"},
		{"id": "sign_apt_gate", "hanzi": "单元门", "pinyin": "Dānyuánmén", "syllables": ["Dān", "yuán", "mén"], "tones": [1, 2, 2], "english": "Apt. Entrance"},
		{"id": "sign_teahouse", "hanzi": "茶社", "pinyin": "Cháshè", "syllables": ["Chá", "shè"], "tones": [2, 4], "english": "Tea House"},
		{"id": "sign_cafe", "hanzi": "流利生活咖啡馆", "pinyin": "Liúlì Shēnghuó", "syllables": ["Liú", "lì", "Shēng", "huó"], "tones": [2, 4, 1, 2], "english": "FLUENT LIFE\nCAFE"},
		{"id": "sign_english_corner", "hanzi": "英语角", "pinyin": "Yīngyǔjiǎo", "syllables": ["Yīng", "yǔ", "jiǎo"], "tones": [1, 3, 3], "english": "ENGLISH\nCORNER"},
		{"id": "sign_boba", "hanzi": "珍珠奶茶", "pinyin": "Zhēnzhū Nǎichá", "syllables": ["Zhēn", "zhū", "Nǎi", "chá"], "tones": [1, 1, 3, 2], "english": "Bubble Tea"},
		{"id": "sign_lemon_tea", "hanzi": "柠檬茶", "pinyin": "Níngméngchá", "syllables": ["Níng", "méng", "chá"], "tones": [2, 2, 2], "english": "Lemon Tea"},
		{"id": "sign_grocery", "hanzi": "社鲜超市", "pinyin": "Shèxiān Chāoshì", "syllables": ["Shè", "xiān", "Chāo", "shì"], "tones": [4, 1, 1, 4], "english": "Neighborhood Grocery"},
		{"id": "sign_skewers", "hanzi": "串串香", "pinyin": "Chuànchuànxiāng", "syllables": ["Chuàn", "chuàn", "xiāng"], "tones": [4, 4, 1], "english": "Sichuan Skewers"},
		{"id": "sign_baozi", "hanzi": "包子铺", "pinyin": "Bāozipù", "syllables": ["Bāo", "zi", "pù"], "tones": [1, 0, 4], "english": "Steamed Buns"},
		{"id": "sign_baozi_menu", "hanzi": "鲜肉包", "pinyin": "Xiānròubāo", "syllables": ["Xiān", "ròu", "bāo"], "tones": [1, 4, 1], "english": "Pork & Veg"},
		{"id": "sign_metro", "hanzi": "成都地铁", "pinyin": "Chéngdū Dìtiě", "syllables": ["Chéng", "dū", "Dì", "tiě"], "tones": [2, 1, 4, 3], "english": "Chengdu\nMetro"},
		{"id": "sign_metro_exit", "hanzi": "出入口", "pinyin": "Chūrùkǒu", "syllables": ["Chū", "rù", "kǒu"], "tones": [1, 4, 3], "english": "ENTRANCE"},
		{"id": "sign_bikes", "hanzi": "共享单车", "pinyin": "Gòngxiǎng Dānchē", "syllables": ["Gòng", "xiǎng", "Dān", "chē"], "tones": [4, 3, 1, 1], "english": "Shared Bikes"},
		{"id": "sign_park", "hanzi": "麻将公园", "pinyin": "Májiàng Gōngyuán", "syllables": ["Má", "jiàng", "Gōng", "yuán"], "tones": [2, 4, 1, 2], "english": "Mahjong Park"},
		{"id": "sign_cafe_special", "hanzi": "今日特调\n盖碗茶 · 美式\n英语角", "pinyin": "Jīnrì Tètiáo", "syllables": ["Jīn", "rì", "Tè", "tiáo"], "tones": [1, 4, 4, 2], "english": "TODAY'S SPECIAL\nGaiwan Tea\nESPRESSO\nEnglish Corner"},
		{"id": "sign_cafe_menu", "hanzi": "流利生活\n美式 ¥28\n奶茶 ¥22", "pinyin": "Yǐnpǐndān", "syllables": ["Yǐn", "pǐn", "dān"], "tones": [3, 3, 1], "english": "Fluent Life\nCoffee ¥28\nMilk Tea ¥22"},
		{"id": "sign_book_nook", "hanzi": "图书借阅角", "pinyin": "Jièyuèjiǎo", "syllables": ["Jiè", "yuè", "jiǎo"], "tones": [4, 4, 3], "english": "BOOK EXCHANGE"},
		{"id": "sign_order", "hanzi": "点单处", "pinyin": "Diǎndān", "syllables": ["Diǎn", "dān"], "tones": [3, 1], "english": "ORDER"},
		{"id": "sign_metro_platform", "hanzi": "← 站台 | 出口 A, B →", "pinyin": "Zhàntái · Chūkǒu", "syllables": ["Zhàn", "tái", "Chū", "kǒu"], "tones": [4, 2, 1, 3], "english": "← Platform | Exit A, B →"},
		{"id": "sign_metro_exit_b", "hanzi": "出口 B", "pinyin": "Chūkǒu B", "syllables": ["Chū", "kǒu"], "tones": [1, 3], "english": "Exit B"},
		{"id": "sign_metro_elevator", "hanzi": "无障碍电梯", "pinyin": "Diàntī", "syllables": ["Diàn", "tī"], "tones": [4, 1], "english": "Elevator"},
		# Contextual Case #01 world ties so completed Stage 2 promotion updates relevant street context!
		{"id": "sign_mj_table", "hanzi": "一 二 三 四 五", "pinyin": "yī èr sān sì wǔ", "syllables": ["yī", "èr", "sān", "sì", "wǔ"], "tones": [1, 4, 1, 4, 3], "english": "Mahjong Table (1–5)"},
	]
	for entry: Dictionary in catalog:
		var sid: String = str(entry["id"])
		sign_catalog[sid] = entry
		if not items.has(sid):
			items[sid] = entry
		_ensure_fsrs_entry(sid)


func _ensure_fsrs_entry(item_id: String) -> void:
	if fsrs_state.has(item_id):
		return
	fsrs_state[item_id] = {
		"stage": 0, # 0 = Unlearned (plain English), 1 = Newly Taught (English · spaced Pinyin), 2 = Familiar (Hanzi + Pinyin), 3 = Mastered (Hanzi only)
		"stability": 0.4,
		"difficulty": 5.0,
		"reps": 0,
		"lapses": 0,
		"recall_days": [],
		"separate_day_recalls": 0,
		"exposed": false,
		"last_review": 0.0,
		"skills": {
			"listening": {"stability": 0.4, "difficulty": 5.0, "due": 0.0, "reps": 0},
			"recognition": {"stability": 0.4, "difficulty": 5.0, "due": 0.0, "reps": 0},
			"building": {"stability": 0.4, "difficulty": 5.0, "due": 0.0, "reps": 0},
		},
	}


func get_item(item_id: String) -> Dictionary:
	return items.get(item_id, sign_catalog.get(item_id, {}))


func set_current_game_day(day_idx: int) -> void:
	_current_game_day = maxi(1, day_idx)


func _compute_stage_from_state(st: Dictionary) -> int:
	var s_days: float = float(st.get("stability", 0.4))
	var sep_days: int = int(st.get("separate_day_recalls", 0))
	if s_days >= 14.0 and sep_days >= 4:
		return 3
	if s_days >= 3.0 and sep_days >= 2:
		return 2
	if bool(st.get("exposed", false)):
		return 1
	return 0


## Returns current 4-Stage Spaced-Syllable Orthography stage:
##   0 = Unlearned (plain English) | 1 = Newly Taught (English · syl · syl)
##   2 = Familiar (Hanzi (Pinyin)) | 3 = Mastered (Hanzi only)
func get_stage(item_id: String) -> int:
	if preview_stage_override >= 0:
		return clampi(preview_stage_override, 0, 3)
	_ensure_fsrs_entry(item_id)
	return int(fsrs_state[item_id].get("stage", 0))


func set_preview_stage_override(stage: int) -> void:
	if stage < 0:
		preview_stage_override = -1
	else:
		preview_stage_override = clampi(stage, 0, 3)
	for id: String in items.keys():
		item_stage_changed.emit(id, get_stage(id))


## Explicitly teach / expose a word (Stage 0 -> Stage 1: English + Spaced Tone-Colored Pinyin).
func expose_item(item_id: String, skill: String = "recognition") -> void:
	_ensure_fsrs_entry(item_id)
	var st: Dictionary = fsrs_state[item_id]
	var was_exposed: bool = bool(st.get("exposed", false))
	st["exposed"] = true
	st["stage"] = maxi(int(st.get("stage", 0)), 1)
	var sk: Dictionary = st["skills"].get(skill, st["skills"]["recognition"])
	if not was_exposed:
		sk["stability"] = maxf(0.8, float(sk.get("stability", 0.4)))
		sk["reps"] = maxi(1, int(sk.get("reps", 0)))
		var now_s: float = Time.get_unix_time_from_system()
		st["last_review"] = now_s
		sk["due"] = now_s + 180.0
		if TAPE_CASE01_WORDS.has(item_id):
			tape_new_word_badge = true
			tape_word_discovered.emit(item_id)
		item_stage_changed.emit(item_id, get_stage(item_id))


## Lightweight FSRS Review Update — Automatically graded (ZERO self-grade buttons).
## Updates item stability (S in days) + separate-day recall count and evaluates 3-Stage thresholds.
func record_review(item_id: String, skill: String, correct: bool, response_sec: float = 2.5, hints_used: int = 0, review_type: String = "world", sim_day_override: int = -1) -> String:
	_ensure_fsrs_entry(item_id)
	var st: Dictionary = fsrs_state[item_id]
	st["exposed"] = true
	var sk_key: String = skill if st["skills"].has(skill) else "recognition"
	var sk: Dictionary = st["skills"][sk_key]

	var rating: int = 3
	var rating_label: String = "good"
	if not correct:
		rating = 1
		rating_label = "forgot"
	elif hints_used > 0 or response_sec > 7.5:
		rating = 2
		rating_label = "hard"
	elif response_sec <= 3.2 and hints_used == 0:
		rating = 4
		rating_label = "easy"

	var prev_stab: float = float(st.get("stability", 0.4))
	var prev_diff: float = float(st.get("difficulty", 5.0))
	var prev_stage: int = int(st.get("stage", 1))

	var new_diff: float = clampf(prev_diff - 0.65 * float(rating - 3), 1.5, 9.5)
	var new_stab: float = prev_stab
	if rating == 1:
		st["lapses"] = int(st.get("lapses", 0)) + 1
		new_stab = maxf(0.35, prev_stab * 0.45)
	else:
		var mult: float = 1.45 if rating == 2 else (2.25 if rating == 3 else 3.10)
		new_stab = maxf(1.0, (1.2 if prev_stab < 0.8 else prev_stab * mult) * (1.25 - new_diff * 0.04))
		st["reps"] = int(st.get("reps", 0)) + 1
		sk["reps"] = int(sk.get("reps", 0)) + 1
		var day_token: int = sim_day_override if sim_day_override >= 1 else _current_game_day
		var rdays: Array = st.get("recall_days", [])
		if not rdays.has(day_token):
			rdays.append(day_token)
			st["recall_days"] = rdays
			st["separate_day_recalls"] = rdays.size()

	var now_s: float = Time.get_unix_time_from_system()
	st["stability"] = new_stab
	st["difficulty"] = new_diff
	st["last_review"] = now_s
	sk["stability"] = new_stab
	sk["difficulty"] = new_diff
	sk["due"] = now_s + (60.0 if rating == 1 else new_stab * 240.0)
	st["stage"] = maxi(prev_stage, _compute_stage_from_state(st))

	review_log.append({
		"timestamp": now_s,
		"item": item_id,
		"skill": sk_key,
		"result": rating_label,
		"time_sec": response_sec,
		"hints": hints_used,
		"review_type": review_type,
		"stability_days": new_stab,
	})

	if int(st["stage"]) != prev_stage:
		item_stage_changed.emit(item_id, get_stage(item_id))
	return rating_label


## Graduate Case #01 foundation words + Case #01 neighborhood signs cleanly into Stage 2 (Tone-Colored Pinyin)
## once Case #01 ("The Five-Tile Clue") is solved!
func get_known_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw: Variant in case_data.get("vocabularyItems", []):
		if raw is Dictionary:
			var iid: String = str(raw.get("id", ""))
			if is_exposed(iid):
				out.append(raw)
	return out


func get_words_for_day(day_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw: Variant in case_data.get("vocabularyItems", []):
		if raw is Dictionary and int(raw.get("day", 1)) == day_num:
			out.append(raw)
	return out


func get_cluster_items(cluster_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw: Variant in case_data.get("vocabularyItems", []):
		if raw is Dictionary and str(raw.get("cluster", "")) == cluster_id:
			out.append(raw)
	return out


func expose_cluster(cluster_id: String, skill: String = "listening") -> Array[String]:
	var ids: Array[String] = []
	for it: Dictionary in get_cluster_items(cluster_id):
		var iid: String = str(it.get("id", ""))
		expose_item(iid, skill)
		ids.append(iid)
	return ids


func promote_case01_to_stage2() -> void:
	var to_promote: Array[String] = []
	for raw: Variant in case_data.get("vocabularyItems", []):
		if raw is Dictionary:
			var iid: String = str(raw.get("id", ""))
			if is_exposed(iid) or FOUNDATION_IDS.has(iid):
				to_promote.append(iid)
	to_promote.append_array(["sign_apt_gate", "sign_park", "sign_mj_table", "sign_cainiao"])
	var now_s: float = Time.get_unix_time_from_system()
	for iid: String in to_promote:
		_ensure_fsrs_entry(iid)
		var st: Dictionary = fsrs_state[iid]
		st["exposed"] = true
		st["stability"] = maxf(3.2, float(st.get("stability", 0.4)))
		st["separate_day_recalls"] = maxi(2, int(st.get("separate_day_recalls", 0)))
		st["recall_days"] = [1, 2]
		st["reps"] = maxi(2, int(st.get("reps", 0)))
		st["last_review"] = now_s
		var prev_stage: int = int(st.get("stage", 1))
		st["stage"] = maxi(prev_stage, _compute_stage_from_state(st))
		item_stage_changed.emit(iid, get_stage(iid))


func is_item_weak_or_due(item_id: String) -> bool:
	_ensure_fsrs_entry(item_id)
	var st: Dictionary = fsrs_state[item_id]
	if int(st.get("stage", 1)) <= 1:
		return true
	var now_s: float = Time.get_unix_time_from_system()
	for sk_name: String in ["listening", "recognition", "building"]:
		var due_t: float = float(st["skills"][sk_name].get("due", 0.0))
		if due_t > 0.0 and now_s >= due_t:
			return true
	return false


func get_due_leads(max_count: int = 5) -> Array[String]:
	var out: Array[String] = []
	for raw: Variant in case_data.get("vocabularyItems", []):
		if raw is Dictionary:
			var id: String = str(raw["id"])
			_ensure_fsrs_entry(id)
			var st: Dictionary = fsrs_state[id]
			if bool(st.get("exposed", false)) and int(st.get("stage", 1)) < 3:
				out.append(id)
				if out.size() >= max_count:
					break
	return out


# ==============================================================================
# 3-STAGE DIGLOT WEAVE RENDERING HELPERS
# ==============================================================================
func format_tone_pinyin_bbcode(item_id: String) -> String:
	var it: Dictionary = get_item(item_id)
	if it.is_empty():
		return ""
	var syls: Array = it.get("syllables", [])
	var tones: Array = it.get("tones", [])
	if syls.is_empty():
		var t0: int = int(tones[0]) if tones.size() > 0 else 0
		return "[color=%s]%s[/color]" % [str(TONE_HEX.get(t0, "#94A3B8")), str(it.get("pinyin", ""))]
	var parts: Array[String] = []
	for i: int in range(syls.size()):
		var tone: int = int(tones[i]) if i < tones.size() else 0
		var hex: String = str(TONE_HEX.get(tone, "#94A3B8"))
		parts.append("[color=%s]%s[/color]" % [hex, str(syls[i])])
	return " ".join(parts)


func format_spaced_pinyin_bbcode(item_id: String) -> String:
	var it: Dictionary = get_item(item_id)
	if it.is_empty():
		return ""
	var syls: Array = it.get("syllables", [])
	var tones: Array = it.get("tones", [])
	if syls.is_empty():
		var t0: int = int(tones[0]) if tones.size() > 0 else 0
		return "[color=%s]%s[/color]" % [str(TONE_HEX.get(t0, "#94A3B8")), str(it.get("pinyin", ""))]
	var parts: Array[String] = []
	for i: int in range(syls.size()):
		var tone: int = int(tones[i]) if i < tones.size() else 0
		var hex: String = str(TONE_HEX.get(tone, "#94A3B8"))
		parts.append("[color=%s]%s[/color]" % [hex, str(syls[i])])
	return " · ".join(parts)


## Backwards-compatible accessor returning 0..3.
func get_strength(item_id: String) -> int:
	return get_stage(item_id)


func is_exposed(item_id: String) -> bool:
	_ensure_fsrs_entry(item_id)
	return bool(fsrs_state[item_id].get("exposed", false))


## Formats an item strictly according to our 4-Stage Spaced-Syllable Orthography:
##   Stage 0: Plain English ("No")
##   Stage 1: English + Spaced Tone-Colored Pinyin ("No · bú · shì")
##   Stage 2: Hanzi + Standard Pinyin ("不是 (bú shì)")
##   Stage 3: Simplified Hanzi only ("不是")
func format_item_bbcode(item_id: String, compact_inline: bool = false, _show_hover_en: bool = false, force_stage: int = -1) -> String:
	var it: Dictionary = get_item(item_id)
	if it.is_empty():
		return item_id
	var stage: int = force_stage if force_stage >= 0 else get_stage(item_id)
	var en: String = str(it.get("english", ""))
	var zh: String = str(it.get("hanzi", ""))
	var py_std: String = str(it.get("pinyin", ""))
	var py_spaced: String = format_spaced_pinyin_bbcode(item_id)
	var sep: String = " · " if compact_inline else "\n"

	match stage:
		0:
			return en
		1:
			return "%s%s%s" % [en, sep, py_spaced]
		2:
			return "%s (%s)" % [zh, py_std]
		_:
			return zh


func format_sign_bbcode(sign_id: String) -> String:
	var it: Dictionary = get_item(sign_id)
	if it.is_empty():
		return ""
	var stage: int = get_stage(sign_id)
	var en: String = str(it.get("english", ""))
	var zh: String = str(it.get("hanzi", ""))
	var py_std: String = str(it.get("pinyin", ""))
	match stage:
		0:
			return "[center]%s[/center]" % en
		1:
			return "[center]%s\n%s[/center]" % [en.replace("\n", " "), format_spaced_pinyin_bbcode(sign_id)]
		2:
			return "[center]%s (%s)[/center]" % [zh.replace("\n", " "), py_std]
		_:
			return "[center]%s[/center]" % zh


func play_item_audio(item_id: String, volume_db: float = 0.0) -> void:
	var it: Dictionary = get_item(item_id)
	var path: String = str(it.get("audio", ""))
	if not path.is_empty():
		play_audio_path(path, volume_db)


func play_audio_path(path: String, volume_db: float = 0.0) -> void:
	if _voice_player == null or path.is_empty():
		return
	if ResourceLoader.exists(path):
		var st: Resource = load(path)
		if st is AudioStream:
			_voice_player.stream = st
			_voice_player.volume_db = volume_db
			_voice_player.play()


func set_active_tape_id(tape_id: String) -> void:
	_active_tape_id = tape_id


func get_tape_decode_percent() -> int:
	var known: int = 0
	for iid: String in TAPE_CASE01_WORDS:
		if is_exposed(iid):
			known += 1
	var pct: int = int(roundf(float(known) / float(TAPE_CASE01_WORDS.size()) * 30.0))
	if bool(case_flags.get("case_02_bakery_words", false)):
		pct = maxi(pct, 65)
	if bool(case_flags.get("case_03_bridge_words", false)):
		pct = 100
	return pct


func get_tape_master_transcript_bbcode() -> String:
	var seg_hai: String = format_item_bbcode("w_hai", true) if is_exposed("w_hai") else "[color=#64748B][ ??? ][/color]"
	var seg_123: String = "%s · %s · %s" % [
		format_item_bbcode("w_yi", true) if is_exposed("w_yi") else "[color=#64748B][?][/color]",
		format_item_bbcode("w_er", true) if is_exposed("w_er") else "[color=#64748B][?][/color]",
		format_item_bbcode("w_san", true) if is_exposed("w_san") else "[color=#64748B][?][/color]",
	]
	var seg_not: String = format_item_bbcode("w_bushi", true) if is_exposed("w_bushi") else "[color=#64748B][ ??? ][/color]"
	var seg_8: String = format_item_bbcode("w_ba", true) if is_exposed("w_ba") else "[color=#64748B][?][/color]"
	var seg_c2: String = "[color=#F6CE62]across from the bakery (面包房对面)[/color]" if bool(case_flags.get("case_02_bakery_words", false)) else "[color=#64748B][ ??? · Case #02 ][/color]"
	var seg_c3: String = "[color=#86EFAC]grab the red box... meet at the bridge (拿红色的盒子……在桥见)[/color]" if bool(case_flags.get("case_03_bridge_words", false)) else "[color=#64748B][ ??? · Case #03 ][/color]"
	return "\"%s, listen... %s... %s Old Chen's people... %s... at %s o'clock %s!\"" % [seg_hai, seg_123, seg_not, seg_c2, seg_8, seg_c3]


func clear_tape_badge() -> void:
	tape_new_word_badge = false


func get_active_tape_id() -> String:
	return _active_tape_id


func get_tape_clip(tape_id: String = "") -> Dictionary:
	var target: String = tape_id if not tape_id.is_empty() else _active_tape_id
	for c: Variant in case_data.get("dictaphoneClips", []):
		if c is Dictionary and str(c.get("id", "")) == target:
			return c
	var clips: Array = case_data.get("dictaphoneClips", [])
	return clips[0] if clips.size() > 0 else {}


# ==============================================================================
# CASE #01 ("THE FIVE-TILE CLUE") STORY STATE
# ==============================================================================
func unlock_app(app_id: String) -> void:
	if not unlocked_apps.get(app_id, false):
		unlocked_apps[app_id] = true
		app_unlocked.emit(app_id)


func set_flag(flag_name: String, val: bool = true) -> void:
	if case_flags.get(flag_name, false) != val:
		case_flags[flag_name] = val
		case_state_changed.emit(flag_name)


func unlock_clue(clue_id: String) -> void:
	if not unlocked_clues.get(clue_id, false):
		unlocked_clues[clue_id] = true
		clue_unlocked.emit(clue_id)


func connect_clues(from_id: String, to_id: String) -> bool:
	for pair: Array in connected_clues:
		if (pair[0] == from_id and pair[1] == to_id) or (pair[0] == to_id and pair[1] == from_id):
			return false
	connected_clues.append([from_id, to_id])
	clue_connected.emit(from_id, to_id)
	return true


func is_clue_pair_connected(a: String, b: String) -> bool:
	for pair: Array in connected_clues:
		if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
			return true
	return false


func push_sms(sender_en: String, sender_zh: String, body_en: String, item_ids: Array, sms_id: String = "") -> void:
	for existing: Dictionary in sms_messages:
		if not sms_id.is_empty() and str(existing.get("id", "")) == sms_id:
			return
	var msg: Dictionary = {
		"id": sms_id,
		"sender_en": sender_en,
		"sender_zh": sender_zh,
		"body_en": body_en,
		"item_ids": item_ids,
		"logged": false,
	}
	sms_messages.append(msg)
	unlock_app("messages")
	sms_received.emit(msg)


func adjust_goodwill(npc_id: String, delta_val: int) -> int:
	var cur: int = int(npc_goodwill.get(npc_id, 25))
	var nxt: int = clampi(cur + delta_val, 0, 100)
	npc_goodwill[npc_id] = nxt
	return nxt


func get_current_case_objective_text() -> String:
	if not case_flags.get("dictaphone_beat1_solved", false):
		return "Beat 1: Open your Handheld Dictaphone [R] & listen to Old Zhou's 1-2-3 tape"
	if not case_flags.get("beat2_greeting_done", false):
		return "Beat 2: Step out of Apt 402 [E] & greet Auntie Wang at Mahjong Park [E]"
	if not case_flags.get("beat3_yesno_done", false):
		return "Beat 3: Talk to Auntie Wang over tea — answer with Yes / No [E]"
	if not case_flags.get("beat4_mahjong_done", false):
		return "Beat 4: Inspect the glowing Mahjong Table (1–5 tiles) with Auntie Wang [E]"
	if not case_flags.get("case_01_solved", false):
		return "Beat 5: Crack the 5-digit parcel code at Cainiao Parcel Station (west) [E]"
	return "Case #01 Solved! Foundation words promoted to Stage 2 (Tone-Colored Pinyin)"


# ==============================================================================
# SERIALIZATION (user://fluent_life_save.json)
# ==============================================================================
func export_save_state() -> Dictionary:
	return {
		"fsrs_state": fsrs_state.duplicate(true),
		"unlocked_apps": unlocked_apps.duplicate(true),
		"case_flags": case_flags.duplicate(true),
		"unlocked_clues": unlocked_clues.duplicate(true),
		"connected_clues": connected_clues.duplicate(true),
		"sms_messages": sms_messages.duplicate(true),
		"npc_goodwill": npc_goodwill.duplicate(true),
		"active_tape_id": _active_tape_id,
		"preview_stage_override": preview_stage_override,
	}


func import_save_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	if data.has("fsrs_state") and data["fsrs_state"] is Dictionary:
		for k: String in data["fsrs_state"].keys():
			fsrs_state[k] = data["fsrs_state"][k]
	if data.has("unlocked_apps") and data["unlocked_apps"] is Dictionary:
		for k: String in data["unlocked_apps"].keys():
			unlocked_apps[k] = bool(data["unlocked_apps"][k])
	if data.has("case_flags") and data["case_flags"] is Dictionary:
		for k: String in data["case_flags"].keys():
			case_flags[k] = bool(data["case_flags"][k])
	if data.has("unlocked_clues") and data["unlocked_clues"] is Dictionary:
		unlocked_clues = data["unlocked_clues"].duplicate(true)
	if data.has("connected_clues") and data["connected_clues"] is Array:
		connected_clues.clear()
		for p: Variant in data["connected_clues"]:
			if p is Array and p.size() == 2:
				connected_clues.append([str(p[0]), str(p[1])])
	if data.has("sms_messages") and data["sms_messages"] is Array:
		sms_messages.clear()
		for m: Variant in data["sms_messages"]:
			if m is Dictionary:
				sms_messages.append(m)
	if data.has("npc_goodwill") and data["npc_goodwill"] is Dictionary:
		for k: String in data["npc_goodwill"].keys():
			npc_goodwill[k] = int(data["npc_goodwill"][k])
	if data.has("active_tape_id"):
		_active_tape_id = str(data["active_tape_id"])
	if data.has("preview_stage_override"):
		preview_stage_override = int(data["preview_stage_override"])
	for id: String in items.keys():
		item_stage_changed.emit(id, get_stage(id))
