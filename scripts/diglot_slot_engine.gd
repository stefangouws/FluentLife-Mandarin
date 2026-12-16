extends Node
## Diglot Slot Engine + Qwen3-0.6B (`enable_thinking=False`) Strict English-First Runtime
## for Fluent Life (流利生活).
##
## Guarantees:
##   1. English-First Spine: ALL NPCs speak natural, conversational English for everything except
##      the exact words in `ALLOWED_MANDARIN_WORDS` (`FSRSStore.getKnownItems()` + optional active
##      `teaching_word_id`).
##   2. Hard Post-Processor (`sanitize_npc_line`): strips or replaces ANY Hanzi (`[\u4e00-\u9fff]+`)
##      or tone-marked Pinyin token not in `ALLOWED_MANDARIN_WORDS`. When `ALLOWED_MANDARIN_WORDS`
##      is empty, guarantees 100% plain English with zero Chinese characters or Pinyin.
##   3. Strict `/no_think` Qwen3-0.6B system prompt enforcing the exact same whitelist.

signal qwen_line_ready(line_bbcode: String)

const QWEN_ENDPOINT: String = "http://127.0.0.1:11434/api/chat"
const QWEN_MODEL: String = "qwen3:0.6b"
const TONE_MARKS: String = "āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜĀÁǍÀĒÉĚÈĪÍǏÌŌÓǑÒŪÚǓÙǕǗǙǛ"

var _lang_mgr: Node = null
var _http: HTTPRequest = null
var enable_qwen_runtime: bool = false
var last_system_prompt: String = ""


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.name = "QwenDiglotHTTP"
	_http.timeout = 3.5
	add_child(_http)
	_http.request_completed.connect(_on_qwen_response)


func setup(p_lang_mgr: Node) -> void:
	_lang_mgr = p_lang_mgr


## Equivalent of FSRSStore.getKnownItems()
func get_known_items() -> Array[Dictionary]:
	if _lang_mgr == null:
		return []
	if _lang_mgr.has_method("get_known_items"):
		return _lang_mgr.call("get_known_items")
	var out: Array[Dictionary] = []
	var all_items: Dictionary = _lang_mgr.get("items")
	for id: String in all_items.keys():
		if bool(_lang_mgr.call("is_exposed", id)):
			out.append(all_items[id])
	return out


## Dynamically builds ALLOWED_MANDARIN_WORDS = FSRSStore.getKnownItems() + active teaching_word_id.
func get_allowed_mandarin_words(teaching_word_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for it: Dictionary in get_known_items():
		var iid: String = str(it.get("id", ""))
		if not iid.is_empty() and not seen.has(iid):
			seen[iid] = true
			out.append(it)
	if not teaching_word_id.is_empty() and not seen.has(teaching_word_id) and _lang_mgr != null:
		var t_it: Dictionary = _lang_mgr.call("get_item", teaching_word_id)
		if not t_it.is_empty():
			out.append(t_it)
	return out


func get_allowed_id_set(teaching_word_id: String = "") -> Dictionary:
	var s: Dictionary = {}
	for it: Dictionary in get_allowed_mandarin_words(teaching_word_id):
		s[str(it.get("id", ""))] = true
	return s


func get_allowed_hanzi_set(teaching_word_id: String = "") -> Dictionary:
	var allowed: Dictionary = {}
	for it: Dictionary in get_allowed_mandarin_words(teaching_word_id):
		var iid: String = str(it.get("id", ""))
		var stage: int = int(_lang_mgr.call("get_stage", iid)) if _lang_mgr != null else 0
		# Allow Hanzi codepoints if the word is Stage >= 2 (Familiar/Mastered) or actively being taught.
		if stage >= 2 or iid == teaching_word_id:
			var zh: String = str(it.get("hanzi", ""))
			for i: int in range(zh.length()):
				allowed[zh.unicode_at(i)] = true
	return allowed


func _get_allowed_pinyin_tokens(teaching_word_id: String = "") -> Dictionary:
	var allowed: Dictionary = {}
	for it: Dictionary in get_allowed_mandarin_words(teaching_word_id):
		var py: String = str(it.get("pinyin", "")).to_lower().strip_edges()
		if not py.is_empty():
			allowed[py] = true
			allowed[py.replace(" ", "")] = true
		for tok: String in py.split(" ", false):
			allowed[tok.strip_edges()] = true
		var syls: Array = it.get("syllables", [])
		for s: Variant in syls:
			allowed[str(s).to_lower().strip_edges()] = true
	return allowed


## Strict English-First System Prompt for Qwen3-0.6B (`enable_thinking=False`).
func build_english_first_system_prompt(npc_name: String, teaching_word_id: String = "") -> String:
	var allowed_entries: Array[String] = []
	for it: Dictionary in get_allowed_mandarin_words(teaching_word_id):
		var iid: String = str(it.get("id", ""))
		var en: String = str(it.get("english", iid))
		var py: String = str(it.get("pinyin", ""))
		var zh: String = str(it.get("hanzi", ""))
		var st: int = int(_lang_mgr.call("get_stage", iid)) if _lang_mgr != null else 0
		if st >= 2:
			allowed_entries.append("%s (%s / %s)" % [en, py, zh])
		else:
			allowed_entries.append("%s (%s)" % [en, py])
	var allowed_str: String = ", ".join(allowed_entries) if not allowed_entries.is_empty() else "NONE (0 words — respond 100% in plain English)"
	var prompt: String = (
		"/no_think\n"
		+ "You are %s in Chengdu speaking natural, conversational English to an English-speaking newcomer.\n" % npc_name
		+ "STRICT LANGUAGE RULE:\n"
		+ "- Write your entire reply in English.\n"
		+ "- ONLY use Mandarin (Hanzi/Pinyin) for the exact words listed in ALLOWED_MANDARIN_WORDS below (words the player already knows or the single word you are actively teaching right now).\n"
		+ "- NEVER output any other Chinese characters, Pinyin, or Mandarin phrases. Every other word in your sentence MUST be plain English.\n\n"
		+ "ALLOWED_MANDARIN_WORDS: [%s]" % allowed_str
	)
	last_system_prompt = prompt
	return prompt


## Extracts which allowed Mandarin word IDs actually appear in a `{word_id}` template
## (so VoiceAudioEngine ONLY pronounces allowed / actively taught words!).
func extract_spoken_mandarin_ids(template_en: String, teaching_word_id: String = "") -> Array[String]:
	var out: Array[String] = []
	var allowed_ids: Dictionary = get_allowed_id_set(teaching_word_id)
	var rx: RegEx = RegEx.new()
	rx.compile("\\{([a-z0-9_]+)\\}")
	for m: RegExMatch in rx.search_all(template_en):
		var iid: String = m.get_string(1)
		if allowed_ids.has(iid) and not out.has(iid):
			out.append(iid)
	if not teaching_word_id.is_empty() and not out.has(teaching_word_id):
		out.append(teaching_word_id)
	return out


## Deterministic Offline Diglot Slot Engine:
## Replaces `{item_id}` placeholders in English-spine templates strictly according to
## `ALLOWED_MANDARIN_WORDS`:
##   - NOT in ALLOWED_MANDARIN_WORDS -> Plain English ONLY (zero Hanzi, zero Pinyin!)
##   - Actively teaching (`teaching_word_id`) -> English · spaced tone-colored Pinyin
##   - Stage 1 (Newly Taught)        -> English · spaced tone-colored Pinyin (`No · bú · shì`)
##   - Stage 2 (Familiar)            -> Hanzi + Standard Pinyin (`不是 (bú shì)`)
##   - Stage 3 (Mastered)            -> Simplified Hanzi Only (`不是`)
func render_line(template_en: String, force_or_teaching: Variant = "") -> String:
	if _lang_mgr == null:
		return template_en
	var teaching_id: String = ""
	var force_ids: Array[String] = []
	if force_or_teaching is String:
		teaching_id = str(force_or_teaching)
	elif force_or_teaching is Array:
		for x: Variant in force_or_teaching:
			force_ids.append(str(x))
		if force_ids.size() == 1:
			teaching_id = force_ids[0]

	var allowed_ids: Dictionary = get_allowed_id_set(teaching_id)
	var rx: RegEx = RegEx.new()
	rx.compile("\\{([a-z0-9_]+)\\}")
	var out: String = template_en
	var matches: Array[RegExMatch] = rx.search_all(template_en)
	for i: int in range(matches.size() - 1, -1, -1):
		var m: RegExMatch = matches[i]
		var iid: String = m.get_string(1)
		var it: Dictionary = _lang_mgr.call("get_item", iid)
		var rep: String = ""
		if it.is_empty():
			rep = iid
		elif not allowed_ids.has(iid) and not force_ids.has(iid):
			# Unlearned item: strictly plain English!
			rep = str(it.get("english", iid))
		elif iid == teaching_id or force_ids.has(iid):
			rep = "[b]%s[/b] · %s" % [str(it.get("english", iid)), str(_lang_mgr.call("format_spaced_pinyin_bbcode", iid))]
		else:
			rep = str(_lang_mgr.call("format_item_bbcode", iid, true, false))
		out = out.substr(0, m.get_start()) + rep + out.substr(m.get_end())
	return sanitize_npc_line(out, teaching_id)


func _has_tone_mark(s: String) -> bool:
	for i: int in range(s.length()):
		if TONE_MARKS.contains(s[i]):
			return true
	return false


func has_any_cjk(text: String) -> bool:
	for i: int in range(text.length()):
		var cp: int = text.unicode_at(i)
		if cp >= 0x4E00 and cp <= 0x9FFF:
			return true
	return false


func has_any_mandarin_pinyin(text: String) -> bool:
	return _has_tone_mark(text)


## Hard Post-Processor Sanitizer (`sanitizeNpcLine`):
## Strips or replaces ANY Hanzi (`[\u4e00-\u9fff]+`) or tone-marked Pinyin token not present in
## `ALLOWED_MANDARIN_WORDS` (`FSRSStore.getKnownItems()` + optional `teaching_word_id`).
## When `ALLOWED_MANDARIN_WORDS` is empty, guarantees 100% plain English with ZERO CJK or Pinyin!
func sanitize_npc_line(text: String, teaching_word_id: String = "", fallback_en: String = "") -> String:
	var allowed_ids: Dictionary = get_allowed_id_set(teaching_word_id)
	var allowed_hanzi: Dictionary = get_allowed_hanzi_set(teaching_word_id)
	var allowed_py: Dictionary = _get_allowed_pinyin_tokens(teaching_word_id)
	var cleaned: String = text

	# Build whole-word unallowed Pinyin -> English lookup + replace unallowed Hanzi phrases (longest first)
	var unallowed_py_to_en: Dictionary = {}
	if _lang_mgr != null:
		var all_items: Dictionary = _lang_mgr.get("items")
		var zh_pairs: Array[Dictionary] = []
		for iid: String in all_items.keys():
			if allowed_ids.has(iid):
				continue
			var it: Dictionary = all_items[iid]
			var en: String = str(it.get("english", ""))
			var zh: String = str(it.get("hanzi", ""))
			var py: String = str(it.get("pinyin", "")).to_lower().strip_edges()
			if not zh.is_empty():
				zh_pairs.append({"zh": zh, "en": en})
			if not py.is_empty():
				unallowed_py_to_en[py] = en
				unallowed_py_to_en[py.replace(" ", "")] = en
		zh_pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["zh"]).length() > str(b["zh"]).length())
		for zp: Dictionary in zh_pairs:
			var zh_str: String = str(zp["zh"])
			var overlaps_allowed: bool = false
			for ci: int in range(zh_str.length()):
				if allowed_hanzi.has(zh_str.unicode_at(ci)):
					overlaps_allowed = true
					break
			if not overlaps_allowed and cleaned.contains(zh_str):
				cleaned = cleaned.replace(zh_str, str(zp["en"]))

	# Pass 2: Strip any remaining unwhitelisted CJK codepoints (U+4E00..U+9FFF)
	var buf: PackedStringArray = PackedStringArray()
	for i: int in range(cleaned.length()):
		var cp: int = cleaned.unicode_at(i)
		var is_cjk: bool = (cp >= 0x4E00 and cp <= 0x9FFF)
		if is_cjk and not allowed_hanzi.has(cp):
			continue
		buf.append(cleaned[i])
	cleaned = "".join(buf)

	# Pass 3: Whole-word token check on tone-marked Pinyin (never corrupts allowed syllables like bāo!)
	if _has_tone_mark(cleaned):
		var rx_tok: RegEx = RegEx.new()
		rx_tok.compile("[A-Za-zāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜĀÁǍÀĒÉĚÈĪÍǏÌŌÓǑÒŪÚǓÙǕǗǙǛ]+")
		var ms: Array[RegExMatch] = rx_tok.search_all(cleaned)
		for i: int in range(ms.size() - 1, -1, -1):
			var m: RegExMatch = ms[i]
			var w: String = m.get_string(0)
			var wl: String = w.to_lower()
			if _has_tone_mark(w) and not allowed_py.has(wl):
				var rep_en: String = str(unallowed_py_to_en.get(wl, ""))
				cleaned = cleaned.substr(0, m.get_start()) + rep_en + cleaned.substr(m.get_end())

	# Clean up leftover empty parentheses/dots if any unallowed token was stripped
	cleaned = cleaned.replace("()", "").replace("( )", "").replace("  ", " ").strip_edges()
	if cleaned.is_empty() and not fallback_en.is_empty():
		return fallback_en
	return cleaned


## Backwards-compatible alias for existing callers/tests.
func sanitize_against_known(text: String) -> String:
	var allowed: Dictionary = get_allowed_hanzi_set("")
	var buf: PackedStringArray = PackedStringArray()
	for i: int in range(text.length()):
		var cp: int = text.unicode_at(i)
		var is_cjk: bool = (cp >= 0x4E00 and cp <= 0x9FFF)
		if is_cjk and not allowed.has(cp):
			continue
		buf.append(text[i])
	return "".join(buf)


## Context-aware multi-turn reply generator: passes player's chosen line, conversation history,
## and `ALLOWED_MANDARIN_WORDS` (`getKnownItems()` + `teaching_word_id`) into Qwen3-0.6B
## (`enable_thinking=False`) with the strict English-first system prompt, while immediately
## returning the sanitized offline DiglotSlotEngine line.
func generate_contextual_reply(
	npc_name: String,
	player_choice_text: String,
	history: Array,
	fallback_template: String,
	teaching_word_id: String = ""
) -> String:
	# Always build & record the strict English-first system prompt so runtime & diagnostics stay in sync
	var sys_prompt: String = build_english_first_system_prompt(npc_name, teaching_word_id)
	var offline_line: String = render_line(fallback_template, teaching_word_id)
	if not enable_qwen_runtime or _http == null or _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return offline_line
	var recent_turns: Array[String] = []
	var start_idx: int = maxi(0, history.size() - 4)
	for i: int in range(start_idx, history.size()):
		var h: Dictionary = history[i]
		recent_turns.append("%s: %s" % [str(h.get("role", "player")), str(h.get("text", ""))])
	var goal_ctx: String = "Player just said: \"%s\". Recent exchange: %s" % [player_choice_text, " | ".join(recent_turns)]
	return request_qwen_line(npc_name, goal_ctx, fallback_template, teaching_word_id, sys_prompt)


## Optional Local Qwen3-0.6B (`enable_thinking=False`) live code-switch request.
func request_qwen_line(
	npc_name: String,
	scene_goal: String,
	fallback_template: String,
	teaching_word_id: String = "",
	precomputed_prompt: String = ""
) -> String:
	var sys_prompt: String = precomputed_prompt if not precomputed_prompt.is_empty() else build_english_first_system_prompt(npc_name, teaching_word_id)
	var offline_line: String = render_line(fallback_template, teaching_word_id)
	if not enable_qwen_runtime or _http == null or _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return offline_line

	var payload: Dictionary = {
		"model": QWEN_MODEL,
		"stream": false,
		"options": {"temperature": 0.35},
		"chat_template_kwargs": {"enable_thinking": false},
		"messages": [
			{"role": "system", "content": sys_prompt},
			{"role": "user", "content": scene_goal},
		],
	}
	var err: Error = _http.request(QWEN_ENDPOINT, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		return offline_line
	return offline_line


func _on_qwen_response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary:
		var msg: Dictionary = parsed.get("message", {})
		var content: String = str(msg.get("content", "")).strip_edges()
		if not content.is_empty():
			qwen_line_ready.emit(sanitize_npc_line(content))
