extends Node
## DialogueManager — Strict English-First Multi-Turn Spoken Conversation State Machine
## for Fluent Life (流利生活).
##
## Guarantees:
##   1. English-First Spine: With 0 known words, 100% of NPC openers, choices, speaker tags,
##      and spoken audio are strictly plain English (zero unlearned Hanzi, zero unlearned Pinyin,
##      zero unlearned Mandarin audio).
##   2. Teach-First Rule: New Mandarin words are ONLY introduced when the NPC explicitly teaches
##      a single `teaching_word_id`, pronouncing it at 0.85x after the English setup and adding it
##      to FSRSStore so subsequent turns weave ONLY known words into English sentences.
##   3. True Multi-Turn Loop: `conversation_state` stays open across unlimited turns until the
##      player selects a natural closing beat or enters a mini-game.

signal conversation_started(state: Dictionary)
signal conversation_turn_completed(state: Dictionary, turn_result: Dictionary)
signal conversation_closed(npc_id: String, turns_completed: int)

var _lang_mgr: Node = null
var _diglot: Node = null
var _voice_engine: Node = null

var conversation_state: Dictionary = {
	"active": false,
	"npc_id": "",
	"speaker_tag": "",
	"turn_index": 0,
	"history": [],
	"active_goal": "",
	"is_npc_speaking": false,
	"topic": "opener",
	"asked_topics": [],
}


func setup(p_lang_mgr: Node, p_diglot: Node, p_voice_engine: Node) -> void:
	_lang_mgr = p_lang_mgr
	_diglot = p_diglot
	_voice_engine = p_voice_engine


func is_active() -> bool:
	return bool(conversation_state.get("active", false))


func set_npc_speaking(speaking: bool) -> void:
	conversation_state["is_npc_speaking"] = speaking


func _is_word_known(word_id: String) -> bool:
	return _lang_mgr != null and bool(_lang_mgr.call("is_exposed", word_id))


## Formats a player choice token cleanly: plain English if unlearned, spaced Pinyin / Hanzi if learned!
func _fmt_choice_word(word_id: String, fallback_en: String) -> String:
	if not _is_word_known(word_id) or _lang_mgr == null:
		return fallback_en
	var it: Dictionary = _lang_mgr.call("get_item", word_id)
	var st: int = int(_lang_mgr.call("get_stage", word_id))
	var en: String = str(it.get("english", fallback_en))
	var py: String = str(it.get("pinyin", ""))
	var zh: String = str(it.get("hanzi", ""))
	var syls: Array = it.get("syllables", [])
	var spaced: String = " · ".join(syls) if not syls.is_empty() else py
	if st >= 3:
		return zh
	elif st == 2:
		return "%s (%s)" % [zh, py]
	return "%s · %s" % [en, spaced]


func _fmt_bye_label() -> String:
	if _is_word_known("w_baibai"):
		return "%s (Leave)" % _fmt_choice_word("w_baibai", "Bye-bye")
	return "See you later (Leave)"


func _fmt_bye_say() -> String:
	if _is_word_known("w_baibai"):
		return "%s!" % _fmt_choice_word("w_baibai", "Bye-bye")
	return "See you later!"


func _fmt_hi_label() -> String:
	if _is_word_known("w_hai"):
		return "%s!" % _fmt_choice_word("w_hai", "Hi")
	return "Hi!"


func _fmt_yes_label() -> String:
	if _is_word_known("w_shi"):
		return "%s (nod)" % _fmt_choice_word("w_shi", "Yes")
	return "Yes (nod)"


func _fmt_no_label() -> String:
	if _is_word_known("w_bushi"):
		return "%s (shake head)" % _fmt_choice_word("w_bushi", "No")
	return "No (shake head)"


func _make_turn_payload(
	speaker_tag: String,
	template_en: String,
	voice_clip: String,
	choices: Array[Dictionary],
	npc_name: String,
	player_say: String = "",
	teaching_word_id: String = "",
	show_planning_btn: bool = false
) -> Dictionary:
	var rendered: String = template_en
	var spoken_mandarin: Array[String] = []
	if _diglot != null:
		if not player_say.is_empty():
			rendered = str(_diglot.call("generate_contextual_reply", npc_name, player_say, conversation_state["history"], template_en, teaching_word_id))
		else:
			_diglot.call("build_english_first_system_prompt", npc_name, teaching_word_id)
			rendered = str(_diglot.call("render_line", template_en, teaching_word_id))
		spoken_mandarin = _diglot.call("extract_spoken_mandarin_ids", template_en, teaching_word_id)
	return {
		"speaker_tag": speaker_tag,
		"npc_text": rendered,
		"voice_clip": voice_clip,
		"teaching_word_id": teaching_word_id,
		"spoken_mandarin_ids": spoken_mandarin,
		"show_planning_btn": show_planning_btn,
		"choices": choices,
	}


func start_conversation(entry: Dictionary, case_flags: Dictionary) -> Dictionary:
	var npc_id: String = str(entry.get("id", ""))
	var name_en: String = str(entry.get("name_en", npc_id))
	# Strictly English speaker tag so zero unlearned Hanzi leak at 0 known words!
	var speaker_tag: String = name_en

	conversation_state = {
		"active": true,
		"npc_id": npc_id,
		"speaker_tag": speaker_tag,
		"turn_index": 0,
		"history": [],
		"active_goal": _resolve_goal(npc_id, case_flags),
		"is_npc_speaking": true,
		"topic": "opener",
		"asked_topics": [],
	}

	var opener: Dictionary = _build_opener(npc_id, speaker_tag, case_flags)
	conversation_state["history"].append({
		"role": "npc",
		"text": str(opener.get("npc_text", "")),
		"turn": 0,
	})
	conversation_started.emit(conversation_state.duplicate(true))
	return opener


func submit_choice(choice: Dictionary, case_flags: Dictionary) -> Dictionary:
	if not is_active():
		return {"close": true}

	var npc_id: String = str(conversation_state["npc_id"])
	var speaker_tag: String = str(conversation_state["speaker_tag"])
	var kind: String = str(choice.get("kind", "turn"))
	var choice_id: String = str(choice.get("id", kind))
	var player_say: String = str(choice.get("player_say", choice.get("label", "")))

	conversation_state["history"].append({
		"role": "player",
		"text": player_say,
		"choice_id": choice_id,
		"turn": int(conversation_state["turn_index"]),
	})
	conversation_state["turn_index"] = int(conversation_state["turn_index"]) + 1
	var asked: Array = conversation_state.get("asked_topics", [])
	if not asked.has(choice_id):
		asked.append(choice_id)
	conversation_state["asked_topics"] = asked

	if kind == "close":
		var turns_done: int = int(conversation_state["turn_index"])
		end_conversation()
		return {
			"close": true,
			"player_say": player_say,
			"word_audio": "w_baibai" if _is_word_known("w_baibai") else "",
			"turns_completed": turns_done,
		}

	var turn_res: Dictionary = _build_followup(npc_id, speaker_tag, choice, case_flags)
	turn_res["player_say"] = player_say
	turn_res["turn_index"] = int(conversation_state["turn_index"])
	turn_res["close"] = bool(turn_res.get("close", false))

	conversation_state["history"].append({
		"role": "npc",
		"text": str(turn_res.get("npc_text", "")),
		"turn": int(conversation_state["turn_index"]),
	})
	conversation_state["is_npc_speaking"] = true
	conversation_turn_completed.emit(conversation_state.duplicate(true), turn_res)
	return turn_res


func end_conversation() -> void:
	var nid: String = str(conversation_state.get("npc_id", ""))
	var turns: int = int(conversation_state.get("turn_index", 0))
	conversation_state["active"] = false
	conversation_state["is_npc_speaking"] = false
	if not nid.is_empty():
		conversation_closed.emit(nid, turns)


func _resolve_goal(npc_id: String, cflags: Dictionary) -> String:
	match npc_id:
		"auntie_wang":
			if not bool(cflags.get("beat2_greeting_done", false)):
				return "teach_greetings"
			if not bool(cflags.get("beat3_yesno_done", false)):
				return "teach_yesno"
			if not bool(cflags.get("beat4_mahjong_done", false)):
				return "teach_mahjong_1_5"
			if not bool(cflags.get("case_01_solved", false)):
				return "guide_cainiao_parcel"
			return "case_02_hook"
		"xiao_bao", "xiao_liu":
			if not bool(cflags.get("case_01_solved", false)):
				return "cainiao_parcel_52143"
			return "neighborhood_gossip"
		"uncle_wu":
			return "baozi_and_402_clue"
		"lin_hao":
			return "cafe_order_and_old_zhou"
		"mr_chen":
			return "probe_camel_coat"
		_:
			return "neighborhood_chat"


func _build_opener(npc_id: String, speaker_tag: String, cflags: Dictionary) -> Dictionary:
	match npc_id:
		"auntie_wang":
			return _auntie_wang_opener(cflags)
		"xiao_bao":
			return _xiao_bao_opener(cflags)
		"xiao_liu":
			return _xiao_liu_opener(cflags)
		"uncle_wu":
			return _make_turn_payload(
				"Uncle Wu · Baozi Cart",
				"{w_hai}! Fresh steamed pork buns right out of the bamboo steamer! Hey new neighbor from 402—smell that ginger and scallion?",
				"res://assets/audio/voices/uncle_wu_baozi.mp3",
				[
					{"id": "wu_greet", "label": "%s Those buns smell amazing!" % _fmt_hi_label(), "player_say": "%s Those buns smell amazing!" % _fmt_hi_label(), "kind": "turn", "word_audio": "w_hai" if _is_word_known("w_hai") else ""},
					{"id": "wu_402", "label": "Did you see anyone near Apt 402?", "player_say": "Uncle Wu, did you see anyone outside Apartment 402?", "kind": "turn"},
					{"id": "wu_zhou", "label": "Did Old Zhou stop by before leaving?", "player_say": "Did Old Zhou come by your cart before he left?", "kind": "turn"},
					{"id": "wu_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Uncle Wu"
			)
		"lin_hao":
			return _make_turn_payload(
				"Lin Hao · Fluent Life Cafe",
				"{w_hai}! Welcome to Fluent Life Cafe! I'm Lin Hao—pull up a stool. Want a warm drink, or are you curious about our regulars?",
				"res://assets/audio/voices/linhao_cafe_welcome.mp3",
				[
					{"id": "lin_coffee", "label": "Hot Americano please (¥28)", "player_say": "I'd love a hot Americano, please!", "kind": "buy_coffee"},
					{"id": "lin_boba", "label": "Boba Milk Tea please (¥22)", "player_say": "One brown-sugar boba milk tea, please!", "kind": "buy_milk_tea"},
					{"id": "lin_zhou", "label": "Did Old Zhou leave anything here?", "player_say": "Boss Lin, did Old Zhou leave anything at the cafe?", "kind": "turn"},
					{"id": "lin_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Lin Hao"
			)
		"mr_chen":
			return _make_turn_payload(
				"Mr. Chen · Camel Coat",
				"Excuse me—I'm between calls. You're the new tenant in 402? Keep your head down; we'll discuss the building lease another day.",
				"res://assets/audio/voices/chen_camel_coat.mp3",
				[
					{"id": "chen_photos", "label": "Why were you photographing Mahjong Park?", "player_say": "Mr. Chen, why were you taking photos of Mahjong Park?", "kind": "turn"},
					{"id": "chen_zhou", "label": "What happened to Old Zhou?", "player_say": "What really happened to Old Zhou in 402?", "kind": "turn"},
					{"id": "chen_parcel", "label": "Were you looking for a parcel?", "player_say": "Were you asking about a parcel at Cainiao Station?", "kind": "turn"},
					{"id": "chen_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Mr. Chen"
			)
		"old_zhou":
			return _make_turn_payload(
				"Old Zhou · Watchmaker",
				"Shh... the clocks on Ginkgo Lane tick slowly, yet they never miss the hour. Still listening to my tape?",
				"res://assets/audio/voices/zhou_strongbox_hint.mp3",
				[
					{"id": "zhou_tape", "label": "What's on the rest of your tape?", "player_say": "Master Zhou, what else is hidden on your recording?", "kind": "turn"},
					{"id": "zhou_watch", "label": "Your pocket watch is incredible!", "player_say": "Your pocket watch is incredible!", "kind": "turn"},
					{"id": "zhou_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Old Zhou"
			)
		"boss_ma":
			return _make_turn_payload(
				"Boss Ma · Skewer Stand",
				"{w_hai}! Come on in! Once the red lanterns glow, Chengdu skewers hit the spot! Mild spicy or extra spicy tonight?",
				"res://assets/audio/voices/vendor_hello.mp3",
				[
					{"id": "ma_mild", "label": "Mild spicy sounds great!", "player_say": "Mild spicy sounds great, Boss Ma!", "kind": "turn"},
					{"id": "ma_street", "label": "Anyone suspicious walk by tonight?", "player_say": "Have you noticed anyone suspicious on Ginkgo Lane?", "kind": "turn"},
					{"id": "ma_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Boss Ma"
			)
		"sister_mei":
			return _make_turn_payload(
				"Sister Mei · Bakery",
				"{w_hai}! Egg tarts and pineapple buns just came out of the oven! By the way—have you spotted Mantou the orange cat?",
				"res://assets/audio/voices/neighbor_warm_female.mp3",
				[
					{"id": "mei_cat", "label": "Mantou is lounging near your shop!", "player_say": "Mantou is right beside the bakery waiting for crumbs!", "kind": "turn"},
					{"id": "mei_402", "label": "Did Old Zhou buy bread here?", "player_say": "Did Old Zhou from 402 visit your bakery?", "kind": "turn"},
					{"id": "mei_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Sister Mei"
			)
		"auntie_zhao":
			return _make_turn_payload(
				"Auntie Zhao · Mahjong Regular",
				"{w_hai}! Oh Uncle Sun, you discarded that tile again! Come watch Auntie win a big hand, new neighbor!",
				"res://assets/audio/voices/neighbor_warm_female.mp3",
				[
					{"id": "zhao_luck", "label": "Your luck is on fire tonight!", "player_say": "Auntie Zhao, your Mahjong luck is unstoppable!", "kind": "turn"},
					{"id": "zhao_tile", "label": "Did a jade tile go missing?", "player_say": "Wait—are you missing a jade tile from this set?", "kind": "turn"},
					{"id": "zhao_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
				],
				"Auntie Zhao"
			)
		_:
			return _generic_neighbor_opener(npc_id, speaker_tag)


func _auntie_wang_opener(cflags: Dictionary) -> Dictionary:
	if not bool(cflags.get("beat2_greeting_done", false)):
		# STRICT ENGLISH-FIRST OPENER: zero unlearned Mandarin until Auntie Wang explicitly teaches a word!
		var known_hai: bool = _is_word_known("w_hai")
		var choices: Array[Dictionary] = []
		if not known_hai:
			choices = [
				{"id": "wang_teach_hi", "label": "Yes! Teach me how locals say hi", "player_say": "Yes! Please teach me how locals say hello!", "kind": "turn"},
				{"id": "wang_why_zhou", "label": "Wait—why did Old Zhou leave 402?", "player_say": "Wait—why did Old Zhou leave Apartment 402?", "kind": "turn"},
				{"id": "wang_chen_spy", "label": "Who is Mr. Chen?", "player_say": "Who is Mr. Chen and what does he want?", "kind": "turn"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			]
		else:
			choices = [
				{"id": "wang_hi", "label": _fmt_hi_label(), "player_say": "%s, Auntie Wang!" % _fmt_hi_label(), "kind": "case01_greet", "choice_tag": "hai", "word_audio": "w_hai"},
				{"id": "wang_nihao", "label": "Hello (formal textbook greeting)", "player_say": "Hello, Auntie Wang (formal).", "kind": "case01_greet", "choice_tag": "nihao"},
				{"id": "wang_why_zhou", "label": "Wait—why did Old Zhou leave 402?", "player_say": "Wait—why did Old Zhou leave Apartment 402?", "kind": "turn"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			]
		return _make_turn_payload(
			"Auntie Wang · Mahjong Park",
			"{w_hai}! Welcome to Ginkgo Lane! I posted that sublet ad for Apartment 402 because I needed a sharp new neighbor Old Zhou didn't know—someone who could help outsmart Mr. Chen. Ready to learn your very first local greeting?",
			"res://assets/audio/voices/wang_intro_sublet.mp3",
			choices,
			"Auntie Wang",
			"",
			"",
			true
		)
	elif not bool(cflags.get("beat3_yesno_done", false)):
		var known_yn: bool = _is_word_known("w_shi") and _is_word_known("w_bushi")
		var choices: Array[Dictionary] = []
		if not known_yn:
			choices = [
				{"id": "wang_teach_yn", "label": "Teach me Yes and No first!", "player_say": "Sure! Teach me how to say Yes and No!", "kind": "turn"},
				{"id": "wang_why_zhou", "label": "Tell me more about Old Zhou", "player_say": "What else can you tell me about Old Zhou?", "kind": "turn"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			]
			return _make_turn_payload(
				"Auntie Wang · Mahjong Park",
				"{w_hai}! Sit and sip some tea with me! Before we play Mahjong, want me to teach you how we say {w_shi} and {w_bushi} here?",
				"res://assets/audio/voices/wang_tea_q1.mp3",
				choices,
				"Auntie Wang",
				"",
				"",
				true
			)
		return _make_turn_payload(
			"Auntie Wang · Tea Warm-Up (1/3)",
			"{w_hai}! Sit and sip some tea! Quick check while we warm up: [b]You moved into Apartment 402, right?[/b]",
			"res://assets/audio/voices/wang_tea_q1.mp3",
			[
				{"id": "yn_shi", "label": _fmt_yes_label(), "player_say": "%s!" % _fmt_choice_word("w_shi", "Yes"), "kind": "case01_yesno", "ans": "shi", "word_audio": "w_shi"},
				{"id": "yn_bushi", "label": _fmt_no_label(), "player_say": "%s!" % _fmt_choice_word("w_bushi", "No"), "kind": "case01_yesno", "ans": "bushi", "word_audio": "w_bushi"},
				{"id": "wang_why_zhou", "label": "Tell me more about Old Zhou first", "player_say": "Before tea—what can you tell me about Old Zhou?", "kind": "turn"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			],
			"Auntie Wang",
			"",
			"",
			true
		)
	elif not bool(cflags.get("beat4_mahjong_done", false)):
		return _make_turn_payload(
			"Auntie Wang · Mahjong Park",
			"{w_hai}! Ready for the emerald tiles? Let's count {w_yi} to {w_wu} together—or ask me anything about Ginkgo Lane first!",
			"res://assets/audio/voices/wang_teach_numbers_1_10.mp3",
			[
				{"id": "wang_mj", "label": "Open Mahjong Table (Tiles 1–5)", "player_say": "Let's play! Open the Mahjong table!", "kind": "case01_start_mahjong"},
				{"id": "wang_chen_spy", "label": "Who is that man in the camel coat?", "player_say": "Who's that man in the camel coat watching the park?", "kind": "turn"},
				{"id": "wang_why_zhou", "label": "What did Old Zhou leave behind?", "player_say": "What did Old Zhou leave behind in 402?", "kind": "turn"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			],
			"Auntie Wang"
		)
	elif not bool(cflags.get("case_01_solved", false)):
		return _make_turn_payload(
			"Auntie Wang · Mahjong Park",
			"{w_hai}! Head west to [b]Cainiao Parcel Station[/b] and chat with Xiao Bao or Clerk Xiao Liu—the locker code is five numbers, and your Handheld Dictaphone [R] can replay it anytime!",
			"res://assets/audio/voices/wang_followup_zhou.mp3",
			[
				{"id": "wang_practice", "label": "Practice counting 1–5 again", "player_say": "Can we run through 1 to 5 on the tiles again?", "kind": "case01_start_mahjong"},
				{"id": "wang_chen_spy", "label": "Why is Mr. Chen following me?", "player_say": "Why does Mr. Chen care about Apartment 402?", "kind": "turn"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			],
			"Auntie Wang"
		)
	else:
		return _make_turn_payload(
			"Auntie Wang · Case #01 Solved",
			"{w_hai}! You cracked #52143 and found Old Zhou's brass {w_yaoshi}! Replay your Dictaphone [R], then head to [b]Fluent Life Cafe[/b]—Boss Lin knows what comes next!",
			"res://assets/audio/voices/wang_followup_zhou.mp3",
			[
				{"id": "wang_chen_spy", "label": "Do you think Mr. Chen knows we opened it?", "player_say": "Do you think Mr. Chen saw us at Cainiao Station?", "kind": "turn"},
				{"id": "wang_practice", "label": "Play another quick Mahjong round", "player_say": "Let's play another hand of Mahjong!", "kind": "case01_start_mahjong"},
				{"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
			],
			"Auntie Wang"
		)


func _xiao_bao_opener(_cflags: Dictionary) -> Dictionary:
	# Strictly English when 0 words known; ONLY weaves words already in FSRSStore (e.g. w_hai, w_shi, w_yi)!
	return _make_turn_payload(
		"Courier Xiao Bao",
		"{w_hai}! Whoa—watch the handlebars! Wait... {w_shi}, you're the new tenant in Apartment 402? Keep your voice down—I dropped off {w_yi} locked {w_baoguo} for Old Zhou right before he vanished!",
		"res://assets/audio/voices/xiaobao_greet_teach.mp3",
		[
			{"id": "xb_teach_parcel", "label": "Teach me the local word for parcel!", "player_say": "Teach me the word you use for parcel!", "kind": "turn"},
			{"id": "xb_code", "label": "Do you know Old Zhou's 5-digit code?", "player_say": "Do you remember the 5-digit code for locker #52143?", "kind": "turn"},
			{"id": "xb_chen", "label": "Who was watching Cainiao Station?", "player_say": "Why are you so nervous—was someone watching you?", "kind": "turn"},
			{"id": "xb_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
		],
		"Xiao Bao"
	)


func _xiao_liu_opener(cflags: Dictionary) -> Dictionary:
	var ready_for_code: bool = bool(cflags.get("beat4_mahjong_done", false)) and not bool(cflags.get("case_01_solved", false))
	var choices: Array[Dictionary] = []
	if ready_for_code:
		choices.append({"id": "xl_hear", "label": "Say %s & Hear Locker Code" % _fmt_hi_label(), "player_say": "%s Xiao Liu! Can you read Old Zhou's 5-digit code?" % _fmt_hi_label(), "kind": "case01_cainiao_hear", "word_audio": "w_hai" if _is_word_known("w_hai") else ""})
		choices.append({"id": "xl_open", "label": "Open Parcel Keypad Locker (#52143)", "player_say": "Let me try entering the code on the locker keypad!", "kind": "case01_cainiao_open"})
	else:
		choices.append({"id": "xl_greet", "label": "%s Busy day at Cainiao Station?" % _fmt_hi_label(), "player_say": "%s Lots of parcels stacked up today?" % _fmt_hi_label(), "kind": "turn", "word_audio": "w_hai" if _is_word_known("w_hai") else ""})
		choices.append({"id": "xl_zhou", "label": "Did Old Zhou from 402 leave a box?", "player_say": "Did Old Zhou from Apartment 402 leave a locked box here?", "kind": "turn"})
		choices.append({"id": "xl_open", "label": "Inspect Locker Keypad", "player_say": "Can I take a look at the smart parcel locker?", "kind": "case01_cainiao_open"})
	choices.append({"id": "xl_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Clerk Xiao Liu · Cainiao Station",
		"{w_hai}! Welcome to [b]Cainiao Parcel Station[/b]! Tuesday's shelves are packed—wait, are you picking up a {w_baoguo} for Apartment 402?",
		"res://assets/audio/voices/xiaobao_greet_teach.mp3",
		choices,
		"Clerk Xiao Liu"
	)


func _generic_neighbor_opener(npc_id: String, speaker_tag: String) -> Dictionary:
	var openers: Dictionary = {
		"doctor_fang": "{w_hai}! Autumn winds are picking up on Ginkgo Lane—stay warm! Here for herbal tea, or asking about Old Zhou's usual blend?",
		"master_li": "{w_hai}! Need a trim? From my barber chair I see every single soul who walks down Ginkgo Lane—including last night's visitors!",
		"old_zhang": "{w_hai}! Bike tires patched, jackets mended! Speak quick, neighbor—my workbench is piled high today.",
		"ah_ming": "{w_hai}! *Yawn*... welcome to the 24-hour convenience store. Pulling a late night, or looking for someone who passed by after eleven?",
		"su_qing": "{w_hai}! Sigh, finals are brutal and my parcel code got smudged... hey, did you just move into 402?",
		"ah_jie": "{w_hai}! Good evening. The canal water under the stone bridge makes the best rhythm for acoustic folk.",
		"uncle_sun": "{w_hai}! Sip some Sichuan green tea and stay sharp—nothing on Ginkgo Lane gets past this Mahjong table.",
		"mantou": "Meow~! (Mantou rubs against your ankle, flicks his orange tail, and glances meaningfully down Ginkgo Lane.)",
	}
	var tpl: String = str(openers.get(npc_id, "{w_hai}! Welcome to Ginkgo Lane—what's on your mind?"))
	return _make_turn_payload(
		speaker_tag,
		tpl,
		"",
		[
			{"id": "%s_greet" % npc_id, "label": "%s Nice to meet you!" % _fmt_hi_label(), "player_say": "%s I just moved into Apartment 402!" % _fmt_hi_label(), "kind": "turn", "word_audio": "w_hai" if _is_word_known("w_hai") else ""},
			{"id": "%s_clue" % npc_id, "label": "Have you noticed anything odd near 402?", "player_say": "Have you seen anything unusual around Apartment 402 lately?", "kind": "turn"},
			{"id": "%s_close" % npc_id, "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"},
		],
		speaker_tag
	)


func _build_followup(npc_id: String, speaker_tag: String, choice: Dictionary, cflags: Dictionary) -> Dictionary:
	var cid: String = str(choice.get("id", ""))
	var player_say: String = str(choice.get("player_say", choice.get("label", "")))
	var asked: Array = conversation_state.get("asked_topics", [])

	match npc_id:
		"auntie_wang":
			return _auntie_wang_followup(cid, player_say, cflags, asked)
		"xiao_bao":
			return _xiao_bao_followup(cid, player_say, cflags, asked)
		"xiao_liu":
			return _xiao_liu_followup(cid, player_say, cflags, asked)
		"uncle_wu":
			return _uncle_wu_followup(cid, player_say, asked)
		"lin_hao":
			return _lin_hao_followup(cid, player_say, asked)
		"mr_chen":
			return _mr_chen_followup(cid, player_say, asked)
		_:
			return _generic_followup(npc_id, speaker_tag, cid, player_say, asked)


func _auntie_wang_followup(cid: String, player_say: String, cflags: Dictionary, asked: Array) -> Dictionary:
	var tpl: String = ""
	var clip: String = "res://assets/audio/voices/wang_followup_zhou.mp3"
	var teach_id: String = ""

	if cid == "wang_teach_hi":
		# Explicitly teach ONE target word (w_hai) and immediately register it in FSRSStore!
		teach_id = "w_hai"
		if _lang_mgr != null:
			_lang_mgr.call("expose_item", "w_hai", "listening")
		tpl = "Here is how we actually say hello on Ginkgo Lane. Skip the stiff textbook greeting—just smile and say {w_hai}! Go ahead, try saying it back to me!"
		clip = "res://assets/audio/voices/wang_teach_greetings.mp3"
	elif cid == "wang_teach_yn":
		teach_id = "w_shi"
		if _lang_mgr != null:
			_lang_mgr.call("expose_item", "w_shi", "listening")
			_lang_mgr.call("expose_item", "w_bushi", "listening")
		tpl = "Two words you will use every day: nod and say {w_shi} for Yes, or shake your head and say {w_bushi} for No! Ready for a quick warm-up?"
		clip = "res://assets/audio/voices/wang_teach_yesno.mp3"
	elif cid == "wang_why_zhou":
		tpl = "{w_shi}—Old Zhou packed in a rush right after Mr. Chen started asking about 402. He left {w_yi} locked {w_baoguo} at Cainiao Station—learn a few words with me and we'll crack it!"
	elif cid == "wang_chen_spy":
		tpl = "That camel-coat developer wants to buy out our whole courtyard! Don't trust him—just keep things friendly with the neighbors and keep your eyes peeled."
	else:
		tpl = "You're catching on fast! Warm ears first, then each word sticks naturally. What do you want to try next?"
		clip = "res://assets/audio/voices/wang_followup_zhou.mp3"

	var next_choices: Array[Dictionary] = []
	if not bool(cflags.get("beat2_greeting_done", false)):
		if _is_word_known("w_hai"):
			next_choices.append({"id": "wang_hi", "label": _fmt_hi_label(), "player_say": "%s, Auntie Wang!" % _fmt_hi_label(), "kind": "case01_greet", "choice_tag": "hai", "word_audio": "w_hai"})
			next_choices.append({"id": "wang_nihao", "label": "Hello (formal textbook greeting)", "player_say": "Hello, Auntie Wang (formal).", "kind": "case01_greet", "choice_tag": "nihao"})
		else:
			next_choices.append({"id": "wang_teach_hi", "label": "Teach me how locals say hi!", "player_say": "Teach me how locals say hello!", "kind": "turn"})
	elif not bool(cflags.get("beat3_yesno_done", false)):
		if _is_word_known("w_shi"):
			next_choices.append({"id": "yn_start", "label": "Start Tea Warm-Up (Yes / No)", "player_say": "I'm ready for the Yes / No warm-up!", "kind": "case01_yesno", "ans": "start"})
		else:
			next_choices.append({"id": "wang_teach_yn", "label": "Teach me Yes and No!", "player_say": "Teach me how to say Yes and No!", "kind": "turn"})
	elif not bool(cflags.get("beat4_mahjong_done", false)):
		next_choices.append({"id": "wang_mj", "label": "Open Mahjong Table (Tiles 1–5)", "player_say": "Let's count on the Mahjong table!", "kind": "case01_start_mahjong"})
	if not asked.has("wang_chen_spy"):
		next_choices.append({"id": "wang_chen_spy", "label": "Who is that man in the camel coat?", "player_say": "Who is that man in the camel coat?", "kind": "turn"})
	if not asked.has("wang_why_zhou"):
		next_choices.append({"id": "wang_why_zhou", "label": "Why did Old Zhou leave?", "player_say": "Why did Old Zhou leave in a hurry?", "kind": "turn"})
	next_choices.append({"id": "wang_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Auntie Wang · Mahjong Park",
		tpl,
		clip,
		next_choices,
		"Auntie Wang",
		player_say,
		teach_id,
		false
	)


func _xiao_bao_followup(cid: String, player_say: String, _cflags: Dictionary, asked: Array) -> Dictionary:
	var tpl: String = ""
	var clip: String = "res://assets/audio/voices/xiaobao_nervous_followup.mp3"
	var teach_id: String = ""

	if cid == "xb_teach_parcel":
		# Explicitly teach ONE target word (w_baoguo) and add to FSRSStore!
		teach_id = "w_baoguo"
		if _lang_mgr != null:
			_lang_mgr.call("expose_item", "w_baoguo", "listening")
		tpl = "Listen quick! On my delivery route, the word for parcel is {w_baoguo}! Old Zhou locked {w_yi} {w_baoguo} inside Cainiao locker #52143!"
		clip = "res://assets/audio/voices/xiaobao_parcel_intro.mp3"
	elif cid == "xb_code":
		if _lang_mgr != null:
			_lang_mgr.call("set_flag", "cainiao_code_heard", true)
			_lang_mgr.call("set_active_tape_id", "clerk_code_52143")
		tpl = "{w_shi}! Here is the code Old Zhou whispered to me for his {w_baoguo}: [color=#F6CE62][b]Five — Two — One — Four — Three[/b][/color]! Replay it on your Dictaphone [R] anytime!"
		clip = "res://assets/audio/voices/xiaobao_parcel_intro.mp3"
	elif cid == "xb_chen":
		tpl = "That smooth guy in the camel coat! He stopped my e-bike outside 402 asking about Old Zhou's {w_baoguo}. {w_shi}, I pretended I didn't hear him and zoomed off!"
		clip = "res://assets/audio/voices/xiaobao_nervous_followup.mp3"
	else:
		tpl = "My next delivery is almost late, but check the smart locker right beside Cainiao Station—don't let Mr. Chen beat you to it!"

	var next_choices: Array[Dictionary] = []
	if not asked.has("xb_teach_parcel"):
		next_choices.append({"id": "xb_teach_parcel", "label": "Teach me the local word for parcel!", "player_say": "Teach me the word you use for parcel!", "kind": "turn"})
	if not asked.has("xb_code"):
		next_choices.append({"id": "xb_code", "label": "Read me the 5-digit locker code!", "player_say": "Can you read Old Zhou's 5-digit code?", "kind": "turn"})
	if not asked.has("xb_chen"):
		next_choices.append({"id": "xb_chen", "label": "Who was watching Cainiao Station?", "player_say": "Who was watching Cainiao Station this morning?", "kind": "turn"})
	next_choices.append({"id": "xb_locker", "label": "Open Cainiao Locker Keypad", "player_say": "I'll head straight to the locker keypad!", "kind": "case01_cainiao_open"})
	next_choices.append({"id": "xb_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Courier Xiao Bao",
		tpl,
		clip,
		next_choices,
		"Xiao Bao",
		player_say,
		teach_id,
		false
	)


func _xiao_liu_followup(cid: String, player_say: String, _cflags: Dictionary, asked: Array) -> Dictionary:
	var tpl: String = ""
	var clip: String = "res://assets/audio/voices/xiaobao_nervous_followup.mp3"
	if cid == "xl_greet":
		tpl = "{w_hai}! Nonstop deliveries since dawn! By the way, Old Zhou left {w_yi} locked {w_baoguo} in the smart locker—have you talked to Auntie Wang yet?"
	elif cid == "xl_zhou":
		tpl = "{w_shi}! He tapped in a five-number code on locker #52143 and told me only the new tenant in 402 should open it."
		clip = "res://assets/audio/voices/xiaobao_parcel_intro.mp3"
	else:
		tpl = "Just step up to the smart locker keypad whenever you're ready—and replay your Dictaphone [R] if you want to hear the five numbers again!"

	var next_choices: Array[Dictionary] = []
	if not asked.has("xl_zhou"):
		next_choices.append({"id": "xl_zhou", "label": "Tell me about Old Zhou's parcel", "player_say": "What did Old Zhou leave in the locker?", "kind": "turn"})
	next_choices.append({"id": "xl_hear", "label": "Read the 5-digit code again", "player_say": "Could you read the 5-digit code aloud?", "kind": "case01_cainiao_hear"})
	next_choices.append({"id": "xl_open", "label": "Open Parcel Keypad Locker", "player_say": "Let's open the locker keypad!", "kind": "case01_cainiao_open"})
	next_choices.append({"id": "xl_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Clerk Xiao Liu · Cainiao Station",
		tpl,
		clip,
		next_choices,
		"Clerk Xiao Liu",
		player_say
	)


func _uncle_wu_followup(cid: String, player_say: String, asked: Array) -> Dictionary:
	var tpl: String = ""
	var clip: String = "res://assets/audio/voices/vendor_hello.mp3"
	if cid == "wu_greet":
		tpl = "{w_hai}! Fresh pork and cabbage buns every hour—on Ginkgo Lane a warm bun solves half your problems!"
		clip = "res://assets/audio/voices/uncle_wu_baozi.mp3"
	elif cid == "wu_402":
		tpl = "{w_shi}—a tall fellow in a camel coat stood outside your building for twenty minutes yesterday, checking his watch!"
	elif cid == "wu_zhou":
		tpl = "Old Zhou bought two buns Tuesday morning, smiled, and said he was leaving {w_yi} {w_baoguo} safe at Cainiao Station before heading out."
	else:
		tpl = "Stop by anytime you're hungry, neighbor!"

	var next_choices: Array[Dictionary] = []
	if not asked.has("wu_402"):
		next_choices.append({"id": "wu_402", "label": "Did you see anyone near Apt 402?", "player_say": "Did you see anyone watching Apartment 402?", "kind": "turn"})
	if not asked.has("wu_zhou"):
		next_choices.append({"id": "wu_zhou", "label": "Did Old Zhou stop by before leaving?", "player_say": "Did Old Zhou visit your cart before leaving?", "kind": "turn"})
	if not asked.has("wu_greet"):
		next_choices.append({"id": "wu_greet", "label": "%s What's in the steamer?" % _fmt_hi_label(), "player_say": "%s What kind of buns are steaming?" % _fmt_hi_label(), "kind": "turn"})
	next_choices.append({"id": "wu_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Uncle Wu · Baozi Cart",
		tpl,
		clip,
		next_choices,
		"Uncle Wu",
		player_say
	)


func _lin_hao_followup(cid: String, player_say: String, asked: Array) -> Dictionary:
	var tpl: String = ""
	if cid == "lin_zhou":
		tpl = "{w_shi}, Old Zhou sat in the corner booth every dusk with a black coffee, sketching gears on our napkins. If you find one of our receipts, bring it right back to me!"
	elif cid == "lin_corner":
		tpl = "English Corner is every evening! Half the neighborhood practices phrases here over coffee and boba—you're always welcome."
	else:
		tpl = "Anything else I can brew or tell you about the lane?"

	var next_choices: Array[Dictionary] = [
		{"id": "lin_coffee", "label": "Hot Americano (¥28)", "player_say": "Make me a hot Americano!", "kind": "buy_coffee"},
		{"id": "lin_boba", "label": "Boba Milk Tea (¥22)", "player_say": "I'll take a boba milk tea!", "kind": "buy_milk_tea"},
	]
	if not asked.has("lin_corner"):
		next_choices.append({"id": "lin_corner", "label": "Tell me about English Corner!", "player_say": "When does weekend English Corner meet?", "kind": "turn"})
	if not asked.has("lin_zhou"):
		next_choices.append({"id": "lin_zhou", "label": "Did Old Zhou leave anything here?", "player_say": "Did Old Zhou leave anything at the cafe?", "kind": "turn"})
	next_choices.append({"id": "lin_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Lin Hao · Fluent Life Cafe",
		tpl,
		"res://assets/audio/voices/linhao_cafe_welcome.mp3",
		next_choices,
		"Lin Hao",
		player_say
	)


func _mr_chen_followup(cid: String, player_say: String, asked: Array) -> Dictionary:
	var tpl: String = ""
	if cid == "chen_photos":
		tpl = "Routine site assessment for our redevelopment group. Nothing for a short-term subletter to worry about."
	elif cid == "chen_zhou":
		tpl = "The watchmaker? He missed two lease notices and left town. If you find any property of his in 402, hand it to me."
	elif cid == "chen_parcel":
		tpl = "...Who told you I visited Cainiao Station? That courier talks far too much."
	else:
		tpl = "Enjoy your stay in 402 while the courtyard is still standing."

	var next_choices: Array[Dictionary] = []
	if not asked.has("chen_photos"):
		next_choices.append({"id": "chen_photos", "label": "Why photograph Mahjong Park?", "player_say": "Why were you photographing Mahjong Park?", "kind": "turn"})
	if not asked.has("chen_zhou"):
		next_choices.append({"id": "chen_zhou", "label": "What happened to Old Zhou?", "player_say": "What happened to Old Zhou?", "kind": "turn"})
	if not asked.has("chen_parcel"):
		next_choices.append({"id": "chen_parcel", "label": "Were you asking about a parcel?", "player_say": "Were you asking about a parcel at Cainiao?", "kind": "turn"})
	next_choices.append({"id": "chen_close", "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		"Mr. Chen · Camel Coat",
		tpl,
		"res://assets/audio/voices/chen_followup.mp3",
		next_choices,
		"Mr. Chen",
		player_say
	)


func _generic_followup(npc_id: String, speaker_tag: String, cid: String, player_say: String, asked: Array) -> Dictionary:
	var tpl: String = ""
	if cid.ends_with("_greet") or cid.ends_with("_luck") or cid.ends_with("_mild") or cid.ends_with("_cat") or cid.ends_with("_watch"):
		tpl = "{w_hai}! You're settling into Ginkgo Lane already! Auntie Wang mentioned you moved into 402—everyone here looks out for each other."
	else:
		var clues: Dictionary = {
			"old_zhou": "Listen carefully to the pauses on the tape—every knock counts, and the answer waits at the bridge.",
			"boss_ma": "Last night around eight, a nervous guy in a camel coat hurried past my lanterns toward the Canal Bridge!",
			"sister_mei": "Old Zhou used to grab a pineapple bun every morning—then suddenly stopped on Tuesday!",
			"auntie_zhao": "My jade East Wind tile vanished the same evening Old Zhou left! Auntie Wang thinks it's no coincidence.",
			"doctor_fang": "Old Zhou always picked up chrysanthemum and goji tea for his eyes—oddly, someone else refilled it for him last week.",
			"master_li": "At 8:05 PM last night, a lean tall man hurried straight toward the Stone Canal Bridge!",
			"old_zhang": "I stitched a sturdy leather elbow patch on Old Zhou's overcoat right before he left town.",
			"ah_ming": "Around eleven last night, someone carrying a guitar case walked toward the Stone Canal Bridge.",
			"su_qing": "My parcel code got smudged at Cainiao Station—Clerk Xiao Liu knows every locker in the lane!",
			"ah_jie": "I'm writing a folk song about ginkgo leaves, old teahouses, and the 11 PM breeze on this bridge.",
			"uncle_sun": "Keep an eye on who stops by Fluent Life Cafe after dusk—the whole street's stories cross there.",
			"mantou": "Purr purr~ meow! (Mantou stretches happily and trots a few steps toward the bakery awning!)",
		}
		tpl = str(clues.get(npc_id, "Keep exploring Ginkgo Lane—every neighbor remembers a piece of Old Zhou's story!"))

	var next_choices: Array[Dictionary] = []
	var g_id: String = "%s_greet" % npc_id
	var c_id: String = "%s_clue" % npc_id
	if not asked.has(g_id):
		next_choices.append({"id": g_id, "label": "%s Nice to meet you!" % _fmt_hi_label(), "player_say": "%s Great to meet you!" % _fmt_hi_label(), "kind": "turn"})
	if not asked.has(c_id):
		next_choices.append({"id": c_id, "label": "Tell me more about Ginkgo Lane", "player_say": "Have you noticed anything unusual around here?", "kind": "turn"})
	next_choices.append({"id": "%s_more" % npc_id, "label": "Any advice for a newcomer?", "player_say": "Any tips for a newcomer living in 402?", "kind": "turn"})
	next_choices.append({"id": "%s_close" % npc_id, "label": _fmt_bye_label(), "player_say": _fmt_bye_say(), "kind": "close"})

	return _make_turn_payload(
		speaker_tag,
		tpl,
		"",
		next_choices,
		speaker_tag,
		player_say
	)
