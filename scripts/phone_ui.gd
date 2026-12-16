extends PanelContainer
## Unified Chengdu Detective Smartphone & Casebook ([Tab]) for Fluent Life (流利生活).
## Progressive "One New System Per Beat" Tabs:
##   1. Messages: Auntie Wang's SMS invite (online rental ad reveal + tap-to-log leads) & callback SMS
##   2. Case Board: Visual corkboard with faded/smudged weak cards, Guided vs Picked-Up stamps, & red-string clue linking
##   3. Today's Leads: Short research-backed SRS queue (Identify the Evidence + Decode the Recording, auto FSRS grading)
##   4. Wordbook & Dictaphone: FSRS Stage 0-3 badges, signature chunks, tap-to-play audio, Dictaphone replay, & Demo Stage Preview

signal drink_ordered(hanzi: String, pinyin: String, en_name: String)
signal phone_closed
signal dictaphone_open_requested
signal sms_leads_logged
signal callback_sms_answered

const GOLD: Color = Color("#F6CE62")
const CREAM: Color = Color("#FBF4DF")
const DARK_BG: Color = Color("#131823")
const CARD_BG: Color = Color("#1C2333")

var _lang_mgr: Node = null
var _active_tab: String = "messages"

var _tab_buttons: Dictionary = {}
var _views: Dictionary = {}

# Messages view
var _msg_list: VBoxContainer
# Case Board view
var _board_canvas: _CaseBoardCanvas
var _board_progress_lbl: Label
var _board_status_lbl: Label
var _board_feedback_msg: String = ""
var _board_feedback_col: Color = GOLD
var _board_payoff_bar: PanelContainer
var _selected_clue_id: String = ""
var _board_sfx: AudioStreamPlayer
var _pin_click_wav: AudioStreamWAV
var _snap_chime_wav: AudioStreamWAV
var _mismatch_wav: AudioStreamWAV
# Today's Leads SRS view
var _leads_status_lbl: Label
var _leads_prompt_rtl: RichTextLabel
var _leads_opt_box: VBoxContainer
var _leads_feedback_lbl: Label
var _leads_queue: Array[String] = []
var _leads_cur_item: String = ""
var _leads_cur_mode: String = "evidence" # "evidence" | "recording"
var _leads_start_t: float = 0.0
var _leads_hints: int = 0
# Wordbook view
var _word_list: VBoxContainer
var _stage_preview_btn: Button
var _word_day_filter: int = 0 # 0 = All 54, 1..4 = specific Day


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -450.0
	offset_top = -305.0
	offset_right = 450.0
	offset_bottom = 305.0

	_board_sfx = AudioStreamPlayer.new()
	add_child(_board_sfx)
	_pin_click_wav = _build_board_wav(680.0, 1120.0, 0.055, 0.35)
	_snap_chime_wav = _build_board_wav(523.25, 783.99, 0.24, 0.42)
	_mismatch_wav = _build_board_wav(190.0, 145.0, 0.14, 0.32)

	var bezel: StyleBoxFlat = StyleBoxFlat.new()
	bezel.bg_color = Color("#161B26")
	bezel.set_corner_radius_all(26)
	bezel.set_border_width_all(3)
	bezel.border_color = Color("#3D475C")
	bezel.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	bezel.shadow_size = 20
	bezel.content_margin_left = 14
	bezel.content_margin_right = 14
	bezel.content_margin_top = 12
	bezel.content_margin_bottom = 12
	add_theme_stylebox_override("panel", bezel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	add_child(root_vb)

	# Phone Status Bar
	var top_hb: HBoxContainer = HBoxContainer.new()
	root_vb.add_child(top_hb)

	var carrier: Label = Label.new()
	carrier.text = "📱 Chengdu 5G  ·  Fluent Life Casebook"
	carrier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carrier.add_theme_font_size_override("font_size", 13)
	carrier.add_theme_color_override("font_color", GOLD)
	top_hb.add_child(carrier)

	var dict_btn: Button = _make_btn("🎙 Open Dictaphone", Color("#2B354B"), CREAM)
	dict_btn.pressed.connect(func() -> void:
		phone_closed.emit()
		dictaphone_open_requested.emit()
	)
	top_hb.add_child(dict_btn)

	var close_btn: Button = _make_btn("✕", Color("#4A252A"), Color("#FCA5A5"))
	close_btn.pressed.connect(func() -> void: phone_closed.emit())
	top_hb.add_child(close_btn)

	# Progressive App Tabs
	var tab_hb: HBoxContainer = HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_hb)

	for spec: Array in [
		["messages", "💬 Messages"],
		["board", "📌 Case Board"],
		["leads", "🔍 Today's Leads"],
		["wordbook", "📖 Wordbook"],
	]:
		var tid: String = str(spec[0])
		var b: Button = _make_btn(str(spec[1]), CARD_BG, CREAM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: open_tab(tid))
		tab_hb.add_child(b)
		_tab_buttons[tid] = b

	# Tab Content Host
	var host: Control = Control.new()
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(host)

	_build_messages_view(host)
	_build_board_view(host)
	_build_leads_view(host)
	_build_wordbook_view(host)

	open_tab("messages")
	visible = false


func set_language_manager(mgr: Node) -> void:
	_lang_mgr = mgr
	if _lang_mgr != null:
		if not _lang_mgr.item_stage_changed.is_connected(_on_lang_changed):
			_lang_mgr.item_stage_changed.connect(_on_lang_changed)
		if not _lang_mgr.app_unlocked.is_connected(_on_app_unlocked):
			_lang_mgr.app_unlocked.connect(_on_app_unlocked)
		if not _lang_mgr.sms_received.is_connected(_on_sms_received):
			_lang_mgr.sms_received.connect(_on_sms_received)
		if not _lang_mgr.clue_unlocked.is_connected(_on_clue_updated):
			_lang_mgr.clue_unlocked.connect(_on_clue_updated)
		if not _lang_mgr.clue_connected.is_connected(_on_clue_pair_updated):
			_lang_mgr.clue_connected.connect(_on_clue_pair_updated)
	refresh_all()


func unlock_word(_item_id: String, _hanzi: String, _pinyin: String, _en_name: String) -> void:
	refresh_all()


func open_tab(tab_id: String) -> void:
	_active_tab = tab_id
	if tab_id == "board":
		_selected_clue_id = ""
		_board_feedback_msg = ""
	for k: String in _views.keys():
		_views[k].visible = (k == tab_id)
	for k: String in _tab_buttons.keys():
		var b: Button = _tab_buttons[k]
		var st: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
		st.bg_color = Color("#2563EB") if (k == tab_id) else CARD_BG
		st.border_color = GOLD if (k == tab_id) else Color(1, 1, 1, 0.14)
		b.add_theme_stylebox_override("normal", st)
	refresh_all()


func refresh_all() -> void:
	if _lang_mgr == null:
		return
	var apps: Dictionary = _lang_mgr.get("unlocked_apps")
	var msg_open: bool = bool(apps.get("messages", false))
	var cb_open: bool = bool(apps.get("casebook", false))
	_tab_buttons["messages"].disabled = not msg_open
	_tab_buttons["messages"].text = "💬 Messages" if msg_open else "🔒 Messages"
	_tab_buttons["board"].disabled = not cb_open
	_tab_buttons["board"].text = "📌 Case Board" if cb_open else "🔒 Case Board"
	_tab_buttons["leads"].disabled = not cb_open
	_tab_buttons["leads"].text = "🔍 Today's Leads" if cb_open else "🔒 Leads"
	_tab_buttons["wordbook"].disabled = false
	_tab_buttons["wordbook"].text = "📖 Wordbook"

	_rebuild_messages()
	_rebuild_board()
	_rebuild_wordbook()
	if _active_tab == "leads" and _leads_cur_item.is_empty():
		_load_next_lead()


func _on_lang_changed(_id: String, _st: int) -> void:
	refresh_all()


func _on_app_unlocked(_app_id: String) -> void:
	refresh_all()


func _on_sms_received(_msg: Dictionary) -> void:
	refresh_all()


func _on_clue_updated(_cid: String) -> void:
	refresh_all()


func _on_clue_pair_updated(_a: String, _b: String) -> void:
	refresh_all()


# ==============================================================================
# TAB 1: MESSAGES (Auntie Wang's Rental Ad Invite & Callback SMS)
# ==============================================================================
func _build_messages_view(parent: Control) -> void:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(sc)
	_views["messages"] = sc

	_msg_list = VBoxContainer.new()
	_msg_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_list.add_theme_constant_override("separation", 10)
	sc.add_child(_msg_list)


func _rebuild_messages() -> void:
	for ch: Node in _msg_list.get_children():
		ch.queue_free()
	var msgs: Array = _lang_mgr.get("sms_messages")
	if msgs.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "No messages yet. Listen to Old Zhou's Dictaphone in Apartment 402 first!"
		empty_l.add_theme_color_override("font_color", Color("#94A3B8"))
		_msg_list.add_child(empty_l)
		return

	var flags: Dictionary = _lang_mgr.get("case_flags")
	for m: Dictionary in msgs:
		var card: PanelContainer = PanelContainer.new()
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = CARD_BG
		st.set_corner_radius_all(12)
		st.set_border_width_all(1)
		st.border_color = Color(GOLD, 0.35)
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.content_margin_top = 10
		st.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", st)
		_msg_list.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var hdr: Label = Label.new()
		hdr.text = "From: %s" % str(m.get("sender_en", "Unknown Number"))
		hdr.add_theme_font_size_override("font_size", 12)
		hdr.add_theme_color_override("font_color", GOLD)
		vb.add_child(hdr)

		var body: RichTextLabel = RichTextLabel.new()
		body.bbcode_enabled = true
		body.fit_content = true
		body.scroll_active = false
		body.add_theme_font_size_override("normal_font_size", 14)
		body.add_theme_color_override("default_color", CREAM)
		body.text = str(m.get("body_en", ""))
		vb.add_child(body)

		var sid: String = str(m.get("id", ""))
		if sid == "sms_auntie_park":
			var ok: Label = Label.new()
			ok.text = "▸ Objective: Walk outside Apartment 402 [E] & head west to Mahjong Park!"
			ok.add_theme_font_size_override("font_size", 12)
			ok.add_theme_color_override("font_color", Color("#86EFAC"))
			vb.add_child(ok)
		elif sid == "sms_case02_seed":
			var ok2: Label = Label.new()
			ok2.text = "★ Case #01: Solved — Watch Key + Cafe Receipt point to Fluent Life Cafe!"
			ok2.add_theme_font_size_override("font_size", 12)
			ok2.add_theme_color_override("font_color", GOLD)
			vb.add_child(ok2)


# ==============================================================================
# TAB 2: CASE BOARD (Tactile Corkboard + Foreground Catenary Red Strings + Drag/Click Linking)
# ==============================================================================
func _build_board_view(parent: Control) -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 8)
	parent.add_child(vb)
	_views["board"] = vb

	# Top Case Header + Live Coaching Status
	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 12)
	vb.add_child(hdr_hb)

	var prog_pill: PanelContainer = PanelContainer.new()
	var pst: StyleBoxFlat = StyleBoxFlat.new()
	pst.bg_color = Color("#241B15")
	pst.set_corner_radius_all(8)
	pst.set_border_width_all(1)
	pst.border_color = Color(GOLD, 0.45)
	pst.content_margin_left = 10
	pst.content_margin_right = 10
	pst.content_margin_top = 4
	pst.content_margin_bottom = 4
	prog_pill.add_theme_stylebox_override("panel", pst)
	hdr_hb.add_child(prog_pill)

	_board_progress_lbl = Label.new()
	_board_progress_lbl.text = "CASE #01 · LINKS: 0 / 2"
	_board_progress_lbl.add_theme_font_size_override("font_size", 11)
	_board_progress_lbl.add_theme_color_override("font_color", GOLD)
	prog_pill.add_child(_board_progress_lbl)

	_board_status_lbl = Label.new()
	_board_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_board_status_lbl.text = "Click or drag a red string between two related clue cards to prove the connection!"
	_board_status_lbl.add_theme_font_size_override("font_size", 12)
	_board_status_lbl.add_theme_color_override("font_color", CREAM)
	hdr_hb.add_child(_board_status_lbl)

	_board_canvas = _CaseBoardCanvas.new()
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_canvas.clue_selected.connect(_on_board_clue_selected)
	_board_canvas.clue_pair_attempted.connect(_on_board_pair_attempted)
	_board_canvas.selection_cancelled.connect(_on_board_selection_cancelled)
	_board_canvas.clue_audio_requested.connect(_on_board_clue_audio)
	vb.add_child(_board_canvas)

	# Deduction Breakthrough Payoff Bar (appears once both red strings are connected!)
	_board_payoff_bar = PanelContainer.new()
	_board_payoff_bar.visible = false
	var pay_st: StyleBoxFlat = StyleBoxFlat.new()
	pay_st.bg_color = Color("#1F2A1E")
	pay_st.set_corner_radius_all(10)
	pay_st.set_border_width_all(2)
	pay_st.border_color = GOLD
	pay_st.content_margin_left = 14
	pay_st.content_margin_right = 14
	pay_st.content_margin_top = 8
	pay_st.content_margin_bottom = 8
	_board_payoff_bar.add_theme_stylebox_override("panel", pay_st)
	vb.add_child(_board_payoff_bar)

	var pay_hb: HBoxContainer = HBoxContainer.new()
	pay_hb.add_theme_constant_override("separation", 12)
	_board_payoff_bar.add_child(pay_hb)

	var pay_lbl: Label = Label.new()
	pay_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pay_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pay_lbl.text = "★ CASE #01: SOLVED! Old Zhou's Brass Watch Key + Fluent Life Cafe Receipt logged — Case #02 awaits at the Cafe!"
	pay_lbl.add_theme_font_size_override("font_size", 12)
	pay_lbl.add_theme_color_override("font_color", Color("#DCFCE7"))
	pay_hb.add_child(pay_lbl)

	var replay_cta: Button = _make_btn("📖 Review Foundation Words", Color("#B8453E"), Color("#FFFBEB"))
	var cta_st: StyleBoxFlat = replay_cta.get_theme_stylebox("normal").duplicate()
	cta_st.border_color = GOLD
	cta_st.set_border_width_all(2)
	replay_cta.add_theme_stylebox_override("normal", cta_st)
	replay_cta.pressed.connect(func() -> void: open_tab("wordbook"))
	pay_hb.add_child(replay_cta)


func _get_clue_label(clue_id: String) -> String:
	if _lang_mgr == null:
		return clue_id
	var clues: Array = _lang_mgr.get("case_data").get("boardClues", [])
	for c: Dictionary in clues:
		if str(c.get("id", "")) == clue_id:
			return str(c.get("label", clue_id))
	return clue_id


func _get_clue_item(clue_id: String) -> String:
	if _lang_mgr == null:
		return ""
	var clues: Array = _lang_mgr.get("case_data").get("boardClues", [])
	for c: Dictionary in clues:
		if str(c.get("id", "")) == clue_id:
			return str(c.get("linkedItem", ""))
	return ""


func _rebuild_board() -> void:
	if _board_canvas == null or _lang_mgr == null:
		return
	var clues: Array = _lang_mgr.get("case_data").get("boardClues", [])
	var flags: Dictionary = _lang_mgr.get("case_flags")
	var unlocked: Dictionary = _lang_mgr.get("unlocked_clues")
	var solved: bool = bool(flags.get("case_01_solved", false))

	if _board_progress_lbl != null:
		_board_progress_lbl.text = "★ CASE #01: SOLVED (五张麻将牌)" if solved else "CASE #01 · CLUES: %d / 4" % mini(4, unlocked.size())
		_board_progress_lbl.add_theme_color_override("font_color", Color("#86EFAC") if solved else GOLD)

	if _board_payoff_bar != null:
		_board_payoff_bar.visible = solved

	_board_canvas.refresh_board(_lang_mgr, clues, _selected_clue_id)

	if not _board_feedback_msg.is_empty():
		_board_status_lbl.text = _board_feedback_msg
		_board_status_lbl.add_theme_color_override("font_color", _board_feedback_col)
	elif solved:
		_board_status_lbl.text = "★ Case #01: Solved! All 9 foundation words promoted to Stage 2 (Tone-Colored Pinyin) across the world."
		_board_status_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	elif not _selected_clue_id.is_empty():
		_board_status_lbl.text = "String pinned to \"%s\" — click or drop onto another clue card! (Right-click to cancel)" % _get_clue_label(_selected_clue_id)
		_board_status_lbl.add_theme_color_override("font_color", GOLD)
	else:
		_board_status_lbl.text = "Collect all 4 Five-Tile Clue cards & tie red evidence strings across your corkboard!"
		_board_status_lbl.add_theme_color_override("font_color", CREAM)


func _on_board_clue_audio(clue_id: String) -> void:
	if _lang_mgr == null:
		return
	var iid: String = _get_clue_item(clue_id)
	if not iid.is_empty():
		_lang_mgr.call("play_item_audio", iid)


func _on_board_clue_selected(clue_id: String) -> void:
	_board_feedback_msg = ""
	if _selected_clue_id == clue_id:
		_selected_clue_id = ""
	else:
		_selected_clue_id = clue_id
		_play_board_sfx(_pin_click_wav)
	_rebuild_board()


func _on_board_selection_cancelled() -> void:
	if not _selected_clue_id.is_empty() or not _board_feedback_msg.is_empty():
		_selected_clue_id = ""
		_board_feedback_msg = ""
		_rebuild_board()


func _on_board_pair_attempted(from_id: String, to_id: String) -> void:
	if _lang_mgr == null or from_id.is_empty() or to_id.is_empty() or from_id == to_id:
		return
	if bool(_lang_mgr.call("is_clue_pair_connected", from_id, to_id)):
		_selected_clue_id = ""
		_board_feedback_msg = "Those two clues are already tied together!"
		_board_feedback_col = GOLD
		_rebuild_board()
		return
	_lang_mgr.call("connect_clues", from_id, to_id)
	_play_board_sfx(_snap_chime_wav)
	var i_to: String = _get_clue_item(to_id)
	if not i_to.is_empty():
		_lang_mgr.call("play_item_audio", i_to)
	_selected_clue_id = ""
	_board_feedback_msg = "✓ Tied \"%s\" ↔ \"%s\" on your corkboard!" % [_get_clue_label(from_id), _get_clue_label(to_id)]
	_board_feedback_col = Color("#86EFAC")
	_rebuild_board()
	_board_canvas.pulse_card(from_id)
	_board_canvas.pulse_card(to_id)


func _on_board_clue_clicked(clue_id: String) -> void:
	# Backwards-compatible helper used by automated tests or direct click dispatch
	if _selected_clue_id.is_empty():
		_on_board_clue_selected(clue_id)
	elif _selected_clue_id == clue_id:
		_on_board_selection_cancelled()
	else:
		_on_board_pair_attempted(_selected_clue_id, clue_id)


func _play_board_sfx(wav: AudioStreamWAV) -> void:
	if _board_sfx != null and wav != null:
		_board_sfx.stream = wav
		_board_sfx.play()


func _build_board_wav(f_start: float, f_end: float, dur: float, amp: float) -> AudioStreamWAV:
	var rate: int = 22050
	var samples: int = maxi(64, int(rate * dur))
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var phase: float = 0.0
	for i: int in range(samples):
		var u: float = float(i) / float(samples)
		var f: float = lerpf(f_start, f_end, u)
		phase += TAU * f / float(rate)
		var env: float = minf(1.0, u * 18.0) * exp(-u * 4.5)
		var sig: float = (sin(phase) * 0.72 + sin(phase * 2.0) * 0.28) * env * amp
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# ==============================================================================
# TAB 3: TODAY'S LEADS (Lightweight FSRS Mini-Reviews — Zero Self-Grade Buttons!)
# Costumes: Identify the Evidence + Decode the Recording
# ==============================================================================
func _build_leads_view(parent: Control) -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 12)
	parent.add_child(vb)
	_views["leads"] = vb

	_leads_status_lbl = Label.new()
	_leads_status_lbl.add_theme_font_size_override("font_size", 13)
	_leads_status_lbl.add_theme_color_override("font_color", GOLD)
	vb.add_child(_leads_status_lbl)

	var card: PanelContainer = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = CARD_BG
	st.set_corner_radius_all(14)
	st.set_border_width_all(1)
	st.border_color = Color(GOLD, 0.35)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", st)
	vb.add_child(card)

	var cvb: VBoxContainer = VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 10)
	card.add_child(cvb)

	_leads_prompt_rtl = RichTextLabel.new()
	_leads_prompt_rtl.bbcode_enabled = true
	_leads_prompt_rtl.fit_content = true
	_leads_prompt_rtl.scroll_active = false
	_leads_prompt_rtl.add_theme_font_size_override("normal_font_size", 15)
	_leads_prompt_rtl.add_theme_color_override("default_color", CREAM)
	cvb.add_child(_leads_prompt_rtl)

	var replay_hb: HBoxContainer = HBoxContainer.new()
	replay_hb.add_theme_constant_override("separation", 10)
	cvb.add_child(replay_hb)
	var btn_hear: Button = _make_btn("🔊 Replay Evidence Audio", Color("#2563EB"), Color.WHITE)
	btn_hear.pressed.connect(func() -> void:
		if not _leads_cur_item.is_empty():
			_leads_hints += 1
			_lang_mgr.call("play_item_audio", _leads_cur_item)
	)
	replay_hb.add_child(btn_hear)

	_leads_opt_box = VBoxContainer.new()
	_leads_opt_box.add_theme_constant_override("separation", 8)
	cvb.add_child(_leads_opt_box)

	_leads_feedback_lbl = Label.new()
	_leads_feedback_lbl.add_theme_font_size_override("font_size", 12)
	_leads_feedback_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	vb.add_child(_leads_feedback_lbl)


func _load_next_lead() -> void:
	if _lang_mgr == null:
		return
	for ch: Node in _leads_opt_box.get_children():
		ch.queue_free()
	_leads_queue = _lang_mgr.call("get_due_leads", 5)
	if _leads_queue.is_empty():
		_leads_cur_item = ""
		_leads_status_lbl.text = "✓ All Current Leads Clear! Explore Ginkgo Lane to pick up new leads."
		_leads_prompt_rtl.text = "No open leads in your queue right now. Every word you uncover in the neighborhood enters your FSRS schedule automatically."
		return

	_leads_cur_item = _leads_queue[0]
	_leads_cur_mode = "recording" if (randi() % 2 == 0) else "evidence"
	_leads_start_t = Time.get_unix_time_from_system()
	_leads_hints = 0

	var it: Dictionary = _lang_mgr.call("get_item", _leads_cur_item)
	var ctx: String = str(it.get("contextEn", "Met on Ginkgo Lane."))
	_leads_status_lbl.text = "Open Leads: %d  ·  Est. ~2 min  ·  Automatic FSRS Recall (No self-grading!)" % _leads_queue.size()
	if _leads_cur_mode == "recording":
		_leads_prompt_rtl.text = "[color=#F6CE62]🎙 DECODE THE RECORDING[/color]\nListen to the clip from Ginkgo Lane and identify the word:\n[color=#94A3B8]Context: %s[/color]" % ctx
	else:
		_leads_prompt_rtl.text = "[color=#F6CE62]🔎 IDENTIFY THE EVIDENCE[/color]\nMatch the spoken word for: [b]%s[/b]\n[color=#94A3B8]Context: %s[/color]" % [str(it.get("english", "")), ctx]
	_lang_mgr.call("play_item_audio", _leads_cur_item)

	# Build 3 options (answer never revealed before committing!)
	var pool: Array[String] = [_leads_cur_item]
	var all_v: Array = _lang_mgr.get("case_data").get("vocabularyItems", [])
	for v: Dictionary in all_v:
		var vid: String = str(v["id"])
		if vid != _leads_cur_item and pool.size() < 3:
			pool.append(vid)
	pool.shuffle()

	for opt_id: String in pool:
		var oit: Dictionary = _lang_mgr.call("get_item", opt_id)
		var lbl_txt: String = "%s  (%s)" % [str(oit.get("hanzi", "")), str(oit.get("pinyin", ""))] if _leads_cur_mode == "evidence" else str(oit.get("english", ""))
		var b: Button = _make_btn(lbl_txt, Color("#243047"), CREAM)
		var picked: String = opt_id
		b.pressed.connect(func() -> void: _on_lead_answer(picked))
		_leads_opt_box.add_child(b)


func _on_lead_answer(picked_id: String) -> void:
	var elapsed: float = maxf(0.4, Time.get_unix_time_from_system() - _leads_start_t)
	var skill: String = "listening" if _leads_cur_mode == "recording" else "recognition"
	var ok: bool = (picked_id == _leads_cur_item)
	var grade: String = str(_lang_mgr.call("record_review", _leads_cur_item, skill, ok, elapsed, _leads_hints, _leads_cur_mode))
	if ok:
		var new_st: int = int(_lang_mgr.call("get_strength", _leads_cur_item))
		_leads_feedback_lbl.text = "✓ Evidence confirmed! Auto-graded [%s] -> Now Stage %d" % [grade.to_upper(), new_st]
		_leads_cur_item = ""
		_load_next_lead()
	else:
		_leads_hints += 1
		_leads_feedback_lbl.text = "Not quite — listen closely and try another card (no penalty, no dead end!)"
		_lang_mgr.call("play_item_audio", _leads_cur_item)


# ==============================================================================
# TAB 4: WORDBOOK (Stage 0-3 Badges, Guided vs Picked-Up Stamps, Demo Stage Toggle)
# ==============================================================================
func _build_wordbook_view(parent: Control) -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 8)
	parent.add_child(vb)
	_views["wordbook"] = vb

	# Day 1-4 Curriculum Filter Row (54 words across 4 days!)
	var day_hb: HBoxContainer = HBoxContainer.new()
	day_hb.add_theme_constant_override("separation", 6)
	vb.add_child(day_hb)
	for spec: Array in [[0, "All (54)"], [1, "Day 1 (14)"], [2, "Day 2 (14)"], [3, "Day 3 (13)"], [4, "Day 4 (13)"]]:
		var d_btn: Button = _make_btn(str(spec[1]), Color("#243047"), CREAM)
		var dv: int = int(spec[0])
		d_btn.pressed.connect(func() -> void:
			_word_day_filter = dv
			_rebuild_wordbook()
		)
		day_hb.add_child(d_btn)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)

	_word_list = VBoxContainer.new()
	_word_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_word_list.add_theme_constant_override("separation", 6)
	sc.add_child(_word_list)

	# Optional Demo Preview Toggle for live Stage 0 / 1 / 2 / 3 inspection!
	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 8)
	vb.add_child(foot_hb)

	var flbl: Label = Label.new()
	flbl.text = "Display Stage Preview:"
	flbl.add_theme_font_size_override("font_size", 11)
	flbl.add_theme_color_override("font_color", Color("#94A3B8"))
	foot_hb.add_child(flbl)

	_stage_preview_btn = _make_btn("Mode: Auto FSRS", Color("#243047"), GOLD)
	_stage_preview_btn.pressed.connect(_cycle_stage_preview)
	foot_hb.add_child(_stage_preview_btn)


func _cycle_stage_preview() -> void:
	if _lang_mgr == null:
		return
	var cur: int = int(_lang_mgr.get("preview_stage_override"))
	var nxt: int = 1 if cur < 1 else (-1 if cur >= 3 else cur + 1)
	_lang_mgr.call("set_preview_stage_override", nxt)
	var names: Dictionary = {
		-1: "Mode: Auto FSRS",
		1: "Preview: Stage 1 (English Only)",
		2: "Preview: Stage 2 (Tone Pinyin)",
		3: "Preview: Stage 3 (Simplified Hanzi)",
	}
	_stage_preview_btn.text = str(names.get(nxt, "Mode: Auto FSRS"))


func _rebuild_wordbook() -> void:
	if _word_list == null or _lang_mgr == null:
		return
	for ch: Node in _word_list.get_children():
		ch.queue_free()
	var all_v: Array = _lang_mgr.get("case_data").get("vocabularyItems", [])
	for v: Dictionary in all_v:
		var day_num: int = int(v.get("day", 1))
		if _word_day_filter > 0 and day_num != _word_day_filter:
			continue
		var id: String = str(v["id"])
		var stage: int = int(_lang_mgr.call("get_stage", id))
		var exposed: bool = bool(_lang_mgr.call("is_exposed", id))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_word_list.add_child(row)

		var rtl: RichTextLabel = RichTextLabel.new()
		rtl.bbcode_enabled = true
		rtl.fit_content = true
		rtl.scroll_active = false
		rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtl.add_theme_font_size_override("normal_font_size", 12)
		var fmt: String = str(_lang_mgr.call("format_item_bbcode", id, true, true))
		var badge: String = ("S%d" % stage) if exposed else "Day %d" % day_num
		var col_b: String = "#86EFAC" if exposed else "#64748B"
		rtl.text = "[color=%s][%s · D%d][/color]  %s  [color=#94A3B8](%s)[/color]" % [col_b, badge, day_num, fmt, str(v.get("clusterTitle", ""))]
		row.add_child(rtl)

		var play_b: Button = _make_btn("🔊", Color("#2563EB"), Color.WHITE)
		var wid: String = id
		play_b.pressed.connect(func() -> void: _lang_mgr.call("play_item_audio", wid))
		row.add_child(play_b)


func _make_btn(txt: String, bg: Color, fg: Color) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", fg)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(8)
	st.set_border_width_all(1)
	st.border_color = Color(1, 1, 1, 0.14)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", st)
	var hs: StyleBoxFlat = st.duplicate()
	hs.bg_color = bg.lightened(0.14)
	hs.border_color = GOLD
	b.add_theme_stylebox_override("hover", hs)
	b.add_theme_stylebox_override("pressed", hs)
	return b


# ==============================================================================
# VISUAL CORKBOARD CANVAS (Penpot Corkboard + Polaroid Evidence Cards + Foreground Catenary Strings!)
# ==============================================================================
class _CaseBoardCanvas extends Control:
	signal clue_selected(clue_id: String)
	signal clue_pair_attempted(from_id: String, to_id: String)
	signal selection_cancelled
	signal clue_audio_requested(clue_id: String)

	var _lang_mgr: Node = null
	var _clues: Array = []
	var _selected_id: String = ""
	var _drag_from_id: String = ""
	var _hover_id: String = ""
	var _mouse_pos: Vector2 = Vector2.ZERO
	var _card_rects: Dictionary = {}   # clue_id -> Rect2
	var _pin_points: Dictionary = {}   # clue_id -> Vector2 (pushpin anchor)
	var _card_nodes: Dictionary = {}   # clue_id -> PanelContainer
	var _clue_meta: Dictionary = {}    # clue_id -> Dictionary

	var _cork_bg: TextureRect
	var _cards_root: Control
	var _string_overlay: _CaseBoardStringOverlay

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(_on_resized)

		_cork_bg = TextureRect.new()
		_cork_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cork_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_cork_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists("res://assets/case_01/caseboard_cork_bg.svg"):
			_cork_bg.texture = load("res://assets/case_01/caseboard_cork_bg.svg")
		add_child(_cork_bg)

		_cards_root = Control.new()
		_cards_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cards_root.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(_cards_root)

		_string_overlay = _CaseBoardStringOverlay.new()
		_string_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_string_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_string_overlay.z_index = 20
		_string_overlay.owner_board = self
		add_child(_string_overlay)

	func _on_resized() -> void:
		if _lang_mgr != null and not _clues.is_empty():
			refresh_board(_lang_mgr, _clues, _selected_id)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_mouse_pos = get_local_mouse_position()
			_hover_id = _hit_test_card(_mouse_pos)
			if _string_overlay != null:
				_string_overlay.queue_redraw()
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			_mouse_pos = get_local_mouse_position()
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				_drag_from_id = ""
				selection_cancelled.emit()
				accept_event()
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				var hit: String = _hit_test_card(_mouse_pos)
				if mb.pressed:
					if hit.is_empty():
						_drag_from_id = ""
						selection_cancelled.emit()
					else:
						if not _selected_id.is_empty() and _selected_id != hit:
							var src: String = _selected_id
							_drag_from_id = ""
							clue_pair_attempted.emit(src, hit)
						else:
							_drag_from_id = hit
							if _selected_id != hit:
								clue_selected.emit(hit)
					accept_event()
				else:
					# Mouse release: if dragged onto another card, tie the string!
					if not _drag_from_id.is_empty():
						var src_drag: String = _drag_from_id
						_drag_from_id = ""
						if not hit.is_empty() and hit != src_drag:
							clue_pair_attempted.emit(src_drag, hit)
						if _string_overlay != null:
							_string_overlay.queue_redraw()
						accept_event()

	func _hit_test_card(pt: Vector2) -> String:
		var unlocked: Dictionary = _lang_mgr.get("unlocked_clues") if _lang_mgr != null else {}
		for cid: String in _card_rects.keys():
			if not bool(unlocked.get(cid, false)):
				continue
			var r: Rect2 = _card_rects[cid]
			if r.has_point(pt):
				return cid
		return ""

	func _is_clue_linked(cid: String) -> bool:
		if _lang_mgr == null:
			return false
		var links: Array = _lang_mgr.get("connected_clues")
		for pair: Array in links:
			if str(pair[0]) == cid or str(pair[1]) == cid:
				return true
		return false

	func refresh_board(p_lang: Node, p_clues: Array, p_sel: String) -> void:
		_lang_mgr = p_lang
		_clues = p_clues
		_selected_id = p_sel
		if _cards_root == null:
			return
		for ch: Node in _cards_root.get_children():
			ch.queue_free()
		_card_rects.clear()
		_pin_points.clear()
		_card_nodes.clear()
		_clue_meta.clear()

		var cw: float = size.x if size.x > 300.0 else 860.0
		var ch_h: float = size.y if size.y > 220.0 else 396.0
		var card_w: float = clampf(cw * 0.40, 290.0, 348.0)
		var card_h: float = clampf(ch_h * 0.38, 128.0, 150.0)

		var unlocked: Dictionary = _lang_mgr.get("unlocked_clues")
		var tilt_idx: int = 0
		for c: Dictionary in _clues:
			var cid: String = str(c.get("id", ""))
			_clue_meta[cid] = c
			var pos_a: Array = c.get("pos", [0.25, 0.28])
			var nx: float = float(pos_a[0])
			var ny: float = float(pos_a[1])
			# Support either normalized 0..1 coordinates or legacy pixel coordinates
			var cx: float = nx * cw if nx <= 1.0 else nx
			var cy: float = ny * ch_h if ny <= 1.0 else ny
			var x0: float = clampf(cx - card_w * 0.5, 22.0, maxf(22.0, cw - card_w - 22.0))
			var y0: float = clampf(cy - card_h * 0.5, 22.0, maxf(22.0, ch_h - card_h - 22.0))
			var rect: Rect2 = Rect2(x0, y0, card_w, card_h)
			_card_rects[cid] = rect
			_pin_points[cid] = Vector2(x0 + card_w * 0.5, y0 + 10.0)
			tilt_idx += 1

			if not bool(unlocked.get(cid, false)):
				_add_locked_slot(rect)
				continue

			var linked_item: String = str(c.get("linkedItem", ""))
			var weak: bool = bool(_lang_mgr.call("is_item_weak_or_due", linked_item))
			var st_lvl: int = int(_lang_mgr.call("get_stage", linked_item))
			var is_linked: bool = _is_clue_linked(cid)
			var is_sel: bool = (cid == _selected_id)

			var card: PanelContainer = PanelContainer.new()
			card.position = rect.position
			card.size = rect.size
			card.pivot_offset = rect.size * 0.5
			card.mouse_filter = Control.MOUSE_FILTER_PASS
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

			var st: StyleBoxFlat = StyleBoxFlat.new()
			st.bg_color = Color("#DDD1BC") if weak else Color("#FAF1DC")
			st.set_corner_radius_all(8)
			st.set_border_width_all(3 if is_sel else (2 if is_linked else 1))
			if is_sel:
				st.border_color = Color("#F59E0B")
			elif is_linked:
				st.border_color = Color("#16A34A")
			else:
				st.border_color = Color("#7A6248")
			st.shadow_color = Color(0.06, 0.03, 0.01, 0.45)
			st.shadow_size = 8
			st.shadow_offset = Vector2(2, 4)
			st.content_margin_left = 10
			st.content_margin_right = 10
			st.content_margin_top = 18
			st.content_margin_bottom = 8
			card.add_theme_stylebox_override("panel", st)
			card.modulate.a = 0.88 if weak else 1.0

			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(hb)

			# Polaroid Penpot Evidence Thumbnail
			var thumb_path: String = str(c.get("thumb", ""))
			if not thumb_path.is_empty() and ResourceLoader.exists(thumb_path):
				var photo_frame: PanelContainer = PanelContainer.new()
				photo_frame.custom_minimum_size = Vector2(102.0, 78.0)
				photo_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				photo_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var pf_st: StyleBoxFlat = StyleBoxFlat.new()
				pf_st.bg_color = Color("#FFFDF8")
				pf_st.set_corner_radius_all(4)
				pf_st.set_border_width_all(1)
				pf_st.border_color = Color("#CBBBA3")
				pf_st.content_margin_left = 3
				pf_st.content_margin_right = 3
				pf_st.content_margin_top = 3
				pf_st.content_margin_bottom = 6
				photo_frame.add_theme_stylebox_override("panel", pf_st)
				hb.add_child(photo_frame)

				var tex_r: TextureRect = TextureRect.new()
				tex_r.texture = load(thumb_path)
				tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
				photo_frame.add_child(tex_r)

			# Text Evidence Content
			var tvb: VBoxContainer = VBoxContainer.new()
			tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tvb.add_theme_constant_override("separation", 3)
			tvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(tvb)

			var title_hb: HBoxContainer = HBoxContainer.new()
			title_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			tvb.add_child(title_hb)

			var title_lbl: Label = Label.new()
			title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title_lbl.text = str(c.get("label", cid))
			title_lbl.clip_text = true
			title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title_lbl.add_theme_font_size_override("font_size", 12)
			title_lbl.add_theme_color_override("font_color", Color("#1F1711"))
			title_hb.add_child(title_lbl)

			var aud_btn: Button = Button.new()
			aud_btn.text = "🔊"
			aud_btn.custom_minimum_size = Vector2(26.0, 22.0)
			aud_btn.focus_mode = Control.FOCUS_NONE
			aud_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			aud_btn.add_theme_font_size_override("font_size", 11)
			var ab_st: StyleBoxFlat = StyleBoxFlat.new()
			ab_st.bg_color = Color("#2C3B56")
			ab_st.set_corner_radius_all(5)
			aud_btn.add_theme_stylebox_override("normal", ab_st)
			var ab_hs: StyleBoxFlat = ab_st.duplicate()
			ab_hs.bg_color = Color("#3B82F6")
			aud_btn.add_theme_stylebox_override("hover", ab_hs)
			var cap_cid: String = cid
			aud_btn.pressed.connect(func() -> void: clue_audio_requested.emit(cap_cid))
			title_hb.add_child(aud_btn)

			var body_rtl: RichTextLabel = RichTextLabel.new()
			body_rtl.bbcode_enabled = true
			body_rtl.scroll_active = false
			body_rtl.fit_content = true
			body_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body_rtl.add_theme_font_size_override("normal_font_size", 11)
			body_rtl.add_theme_color_override("default_color", Color("#332920"))
			var fmt_word: String = str(_lang_mgr.call("format_item_bbcode", linked_item, true, false))
			var stamp: String = "[color=#1D4ED8][b]STAGE %d[/b][/color]" % st_lvl
			var state_tag: String = " · [color=#15803D][b]✓ LINKED[/b][/color]" if is_linked else ""
			body_rtl.text = "%s\n%s%s\n[color=#5C4E41]%s[/color]" % [
				fmt_word, stamp, state_tag, str(c.get("summary", ""))
			]
			tvb.add_child(body_rtl)

			_cards_root.add_child(card)
			_card_nodes[cid] = card

		if _string_overlay != null:
			_string_overlay.queue_redraw()

	func _add_locked_slot(rect: Rect2) -> void:
		var slot: PanelContainer = PanelContainer.new()
		slot.position = rect.position
		slot.size = rect.size
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(0.16, 0.11, 0.08, 0.45)
		st.set_corner_radius_all(8)
		st.set_border_width_all(2)
		st.border_color = Color(0.85, 0.72, 0.55, 0.25)
		slot.add_theme_stylebox_override("panel", st)
		var l: Label = Label.new()
		l.text = "?  UNCOLLECTED CLUE\nKeep exploring Ginkgo Lane"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", Color(0.88, 0.78, 0.64, 0.55))
		slot.add_child(l)
		_cards_root.add_child(slot)

	func pulse_card(cid: String) -> void:
		var card: Control = _card_nodes.get(cid, null)
		if card == null or not is_instance_valid(card):
			return
		var tw: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2(1.06, 1.06), 0.12)
		tw.tween_property(card, "scale", Vector2.ONE, 0.18)

	func shake_card(cid: String) -> void:
		var card: Control = _card_nodes.get(cid, null)
		if card == null or not is_instance_valid(card):
			return
		var ox: float = card.position.x
		var tw: Tween = create_tween()
		tw.tween_property(card, "position:x", ox - 9.0, 0.05)
		tw.tween_property(card, "position:x", ox + 9.0, 0.06)
		tw.tween_property(card, "position:x", ox - 5.0, 0.05)
		tw.tween_property(card, "position:x", ox, 0.05)


class _CaseBoardStringOverlay extends Control:
	var owner_board: _CaseBoardCanvas = null

	func _draw() -> void:
		if owner_board == null or owner_board._lang_mgr == null:
			return
		var unlocked: Dictionary = owner_board._lang_mgr.get("unlocked_clues")
		var pin_points: Dictionary = owner_board._pin_points
		var links: Array = owner_board._lang_mgr.get("connected_clues")

		# 1. Completed crimson yarn strings with catenary sag + pinned deduction tag!
		for pair: Array in links:
			var a: String = str(pair[0])
			var b: String = str(pair[1])
			if pin_points.has(a) and pin_points.has(b):
				var pa: Vector2 = pin_points[a]
				var pb: Vector2 = pin_points[b]
				var mid: Vector2 = _draw_catenary_yarn(pa, pb, Color("#DC2626"), 4.2)
				var note: String = str(owner_board._clue_meta.get(a, {}).get("linkNote", "✓ Connected!"))
				_draw_deduction_tag(mid, "✓ " + note)

		# 2. Live rubber-band red yarn following cursor when a card is selected or dragged!
		var active_src: String = owner_board._drag_from_id if not owner_board._drag_from_id.is_empty() else owner_board._selected_id
		if not active_src.is_empty() and pin_points.has(active_src):
			var p_start: Vector2 = pin_points[active_src]
			var p_end: Vector2 = owner_board._mouse_pos
			if not owner_board._hover_id.is_empty() and owner_board._hover_id != active_src and pin_points.has(owner_board._hover_id):
				p_end = pin_points[owner_board._hover_id]
				# Pulsing target ring on candidate pin!
				draw_circle(p_end, 14.0, Color(0.96, 0.81, 0.38, 0.35))
				draw_arc(p_end, 14.0, 0.0, TAU, 24, Color("#F6CE62"), 2.2, true)
			if p_end.distance_to(p_start) > 10.0:
				_draw_catenary_yarn(p_start, p_end, Color(0.96, 0.30, 0.28, 0.88), 3.4)

		# 3. Glossy 3D thumbtacks pinned cleanly ON TOP of every unlocked card!
		for cid: String in pin_points.keys():
			if not bool(unlocked.get(cid, false)):
				continue
			var p: Vector2 = pin_points[cid]
			var is_sel: bool = (cid == owner_board._selected_id or cid == owner_board._drag_from_id)
			var is_linked: bool = owner_board._is_clue_linked(cid)
			# Pin shadow
			draw_circle(p + Vector2(2.0, 3.0), 7.5, Color(0.05, 0.02, 0.01, 0.45))
			# Pin rim
			var pin_col: Color = Color("#F59E0B") if is_sel else (Color("#16A34A") if is_linked else Color("#DC2626"))
			draw_circle(p, 7.5, pin_col.darkened(0.28))
			draw_circle(p, 5.8, pin_col)
			# Specular highlight
			draw_circle(p + Vector2(-2.0, -2.0), 2.0, Color(1.0, 0.96, 0.90, 0.85))
			if is_sel:
				draw_arc(p, 11.5, 0.0, TAU, 24, Color("#F6CE62"), 2.0, true)

	func _draw_catenary_yarn(a: Vector2, b: Vector2, col: Color, width: float) -> Vector2:
		var dist: float = a.distance_to(b)
		var sag: float = clampf(dist * 0.10, 10.0, 34.0)
		var ctrl: Vector2 = (a + b) * 0.5 + Vector2(0.0, sag)
		var pts: PackedVector2Array = PackedVector2Array()
		var sh_pts: PackedVector2Array = PackedVector2Array()
		var steps: int = 20
		for i: int in range(steps + 1):
			var t: float = float(i) / float(steps)
			var omt: float = 1.0 - t
			var pt: Vector2 = (omt * omt) * a + (2.0 * omt * t) * ctrl + (t * t) * b
			pts.append(pt)
			sh_pts.append(pt + Vector2(1.5, 3.5))
		draw_polyline(sh_pts, Color(0.05, 0.02, 0.01, 0.42), width + 1.4, true)
		draw_polyline(pts, col, width, true)
		draw_polyline(pts, Color(1.0, 0.72, 0.68, 0.35), maxf(1.2, width * 0.35), true)
		return 0.25 * a + 0.5 * ctrl + 0.25 * b

	func _draw_deduction_tag(center: Vector2, text: String) -> void:
		var font: Font = ThemeDB.fallback_font
		var fsize: int = 11
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize).x
		var pad_x: float = 10.0
		var box_w: float = tw + pad_x * 2.0
		var box_h: float = 22.0
		var r: Rect2 = Rect2(center.x - box_w * 0.5, center.y - box_h * 0.5, box_w, box_h)
		draw_rect(Rect2(r.position + Vector2(1.5, 2.5), r.size), Color(0.04, 0.02, 0.01, 0.45), true)
		draw_rect(r, Color("#FEF3C7"), true)
		draw_rect(r, Color("#B45309"), false, 1.5)
		draw_string(font, Vector2(r.position.x + pad_x, r.position.y + 15.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#78350F"))
