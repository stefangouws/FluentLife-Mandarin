extends CanvasLayer
## Beat 5: Cainiao Parcel Station 5-Digit Keypad & Case #01 Finale Reveal (#52143)
## Steps:
##   1. Shows the locked locker panel, 5 glowing digit slots, and 5 clickable tile keys (1..5).
##   2. Lets player replay the clerk's code freely on Handheld Dictaphone [R] while tapping 5-2-1-4-3!
##   3. Once unlocked, clerk holds up parcel #52143 ("Is this yours?"): player confirms with Yes (是) or tests No (不是).
##   4. Parcel opens -> Brass Watch Key + Torn Fluent Life Cafe Receipt -> stamps Case #01 Solved & promotes 9 foundation words to Stage 2!

signal open_dictaphone_requested
signal case01_completed

const GOLD: Color = Color("#F6CE62")
const CREAM: Color = Color("#FBF4DF")
const TARGET_CODE: Array[int] = [5, 2, 1, 4, 3]

var _lang_mgr: Node = null
var _is_open: bool = false
var _phase: String = "keypad" # "keypad" | "confirm_parcel" | "revealed"
var _entered: Array[int] = []
var _start_t: float = 0.0
var _hints_used: int = 0

var _backdrop: ColorRect
var _title_lbl: Label
var _sub_lbl: Label
var _slots_hbox: HBoxContainer
var _slot_lbls: Array[Label] = []
var _keys_hbox: HBoxContainer
var _confirm_box: VBoxContainer
var _reveal_box: VBoxContainer
var _feedback_lbl: Label
var _sfx_player: AudioStreamPlayer
var _beep_ok_wav: AudioStreamWAV
var _beep_err_wav: AudioStreamWAV


func _ready() -> void:
	layer = 12
	visible = false
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	_beep_ok_wav = _build_tone_wav(880.0, 0.07)
	_beep_err_wav = _build_tone_wav(210.0, 0.14)
	_build_ui()


func setup(p_lang_mgr: Node) -> void:
	_lang_mgr = p_lang_mgr


func open_locker() -> void:
	if _lang_mgr == null:
		return
	_is_open = true
	visible = true
	_start_t = Time.get_unix_time_from_system()
	_hints_used = 0
	var flags: Dictionary = _lang_mgr.get("case_flags")
	if bool(flags.get("case_01_solved", false)):
		_phase = "revealed"
	elif bool(flags.get("cainiao_keypad_cracked", false)):
		_phase = "confirm_parcel"
	else:
		_phase = "keypad"
		_entered.clear()
	_refresh_ui()


func close_locker() -> void:
	_is_open = false
	visible = false


func _refresh_ui() -> void:
	_keys_hbox.get_parent().visible = (_phase == "keypad")
	_slots_hbox.visible = (_phase == "keypad")
	_confirm_box.visible = (_phase == "confirm_parcel")
	_reveal_box.visible = (_phase == "revealed")

	if _phase == "keypad":
		_title_lbl.text = "📦 CAINIAO PARCEL STATION — LOCKER #52143"
		_sub_lbl.text = "Tap the 5 numbers in order as spoken by the clerk. Need to hear it again? Press [R] Dictaphone!"
		for i: int in range(5):
			if i < _entered.size():
				_slot_lbls[i].text = str(_entered[i])
				_slot_lbls[i].add_theme_color_override("font_color", Color("#86EFAC"))
			else:
				_slot_lbls[i].text = "_"
				_slot_lbls[i].add_theme_color_override("font_color", Color("#94A3B8"))
	elif _phase == "confirm_parcel":
		_title_lbl.text = "📬 LOCKER UNLOCKED — PARCEL #52143"
		_sub_lbl.text = "Clerk Xiao Liu holds up Old Zhou's parcel box: \"Found #52143! Is this yours?\""
	else:
		_title_lbl.text = "★ CASE #01: SOLVED — THE FIVE-TILE CLUE (五张麻将牌)"
		_sub_lbl.text = "Inside Parcel #52143: Old Zhou's Brass Watch Key & a torn receipt from Fluent Life Cafe!"


func _on_digit_pressed(num: int) -> void:
	if _phase != "keypad":
		return
	var num_ids: Array[String] = ["", "w_yi", "w_er", "w_san", "w_si", "w_wu"]
	if _lang_mgr != null:
		_lang_mgr.call("play_item_audio", num_ids[num])
	var next_idx: int = _entered.size()
	if next_idx >= 5:
		return
	var elapsed: float = maxf(0.5, Time.get_unix_time_from_system() - _start_t)
	if num == TARGET_CODE[next_idx]:
		_entered.append(num)
		_play_wav(_beep_ok_wav)
		if _lang_mgr != null:
			_lang_mgr.call("record_review", num_ids[num], "listening", true, elapsed, _hints_used, "cainiao_keypad")
		_feedback_lbl.text = "✓ Digit %d/5 locked! (%d)" % [_entered.size(), num]
		if _entered.size() == 5:
			_phase = "confirm_parcel"
			if _lang_mgr != null:
				_lang_mgr.call("set_flag", "cainiao_keypad_cracked", true)
				_lang_mgr.call("unlock_clue", "clue_cainiao_52143")
				_lang_mgr.call("play_audio_path", "res://assets/audio/intro/keyboardDecodeLock.wav")
			_feedback_lbl.text = "🔓 Click! Locker #52143 swings open!"
	else:
		_hints_used += 1
		_play_wav(_beep_err_wav)
		if _lang_mgr != null:
			_lang_mgr.call("record_review", num_ids[TARGET_CODE[next_idx]], "listening", false, elapsed, _hints_used, "cainiao_keypad")
		_entered.clear()
		_feedback_lbl.text = "✗ Wrong digit—keypad reset! Press Replay Code [R] to check the 5 digits (wǔ - èr - yī - sì - sān)."
	_refresh_ui()


func _on_confirm_yes() -> void:
	if _lang_mgr != null:
		_lang_mgr.call("play_audio_path", "res://assets/audio/case_01/wang_shi.mp3")
		_lang_mgr.call("record_review", "w_shi", "building", true, 1.5, 0, "cainiao_confirm")
		_lang_mgr.call("set_flag", "case_01_solved", true)
		_lang_mgr.call("unlock_clue", "clue_watch_receipt")
		_lang_mgr.call("unlock_app", "casebook")
		_lang_mgr.call("promote_case01_to_stage2")
		_lang_mgr.call("push_sms", "Fluent Life Cafe (Seed)", "流利生活咖啡馆", "Notice from #52143: Brass Watch Key + Cafe Receipt point toward Lin Hao at Fluent Life Cafe — Case #02 awaits!", ["w_shi"], "sms_case02_seed")
	_phase = "revealed"
	_feedback_lbl.text = "✨ All Case #01 words graduated to Stage 2 (Tone-Colored Pinyin) across Ginkgo Lane!"
	_refresh_ui()
	case01_completed.emit()


func _on_confirm_no() -> void:
	if _lang_mgr != null:
		_lang_mgr.call("play_audio_path", "res://assets/audio/case_01/wang_bushi.mp3")
		_lang_mgr.call("record_review", "w_bushi", "recognition", true, 1.5, 0, "cainiao_confirm_no")
	_feedback_lbl.text = "Xiao Liu: \"Not box #109—no problem! Look at #52143 in my other hand—now confirm Yes (shì)!\""


func _play_wav(w: AudioStreamWAV) -> void:
	if _sfx_player != null and w != null:
		_sfx_player.stream = w
		_sfx_player.play()


func _build_tone_wav(freq: float, dur: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(rate)
		var sig: float = sin(TAU * freq * t) * exp(-t * 28.0) * 0.35
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.05, 0.09, 0.80)
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 500.0)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color("#141B29")
	st.set_corner_radius_all(20)
	st.set_border_width_all(2)
	st.border_color = Color(GOLD, 0.65)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", GOLD)
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", CREAM)
	vb.add_child(_sub_lbl)

	# 5 Glowing Keypad Readout Slots
	_slots_hbox = HBoxContainer.new()
	_slots_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots_hbox.add_theme_constant_override("separation", 14)
	vb.add_child(_slots_hbox)
	for i: int in range(5):
		var slot_p: PanelContainer = PanelContainer.new()
		slot_p.custom_minimum_size = Vector2(68.0, 68.0)
		var sst: StyleBoxFlat = StyleBoxFlat.new()
		sst.bg_color = Color("#0A1320")
		sst.set_corner_radius_all(10)
		sst.set_border_width_all(2)
		sst.border_color = Color("#38BDF8")
		slot_p.add_theme_stylebox_override("panel", sst)
		_slots_hbox.add_child(slot_p)

		var l: Label = Label.new()
		l.text = "_"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 26)
		slot_p.add_child(l)
		_slot_lbls.append(l)

	# Keypad Tile Panel (Tiles 1..5 + Replay Dictaphone [R] button)
	var kp_vb: VBoxContainer = VBoxContainer.new()
	kp_vb.add_theme_constant_override("separation", 10)
	vb.add_child(kp_vb)

	_keys_hbox = HBoxContainer.new()
	_keys_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys_hbox.add_theme_constant_override("separation", 14)
	kp_vb.add_child(_keys_hbox)

	for i: int in range(1, 6):
		var b_vb: VBoxContainer = VBoxContainer.new()
		b_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		_keys_hbox.add_child(b_vb)

		var tb: TextureButton = TextureButton.new()
		tb.custom_minimum_size = Vector2(78.0, 102.0)
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tp: String = "res://assets/case_01/mj_tile_%d.svg" % i
		if ResourceLoader.exists(tp):
			tb.texture_normal = load(tp)
		var d: int = i
		tb.pressed.connect(func() -> void: _on_digit_pressed(d))
		b_vb.add_child(tb)

		var kl: Label = Label.new()
		kl.text = "%d" % i
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kl.add_theme_font_size_override("font_size", 14)
		kl.add_theme_color_override("font_color", GOLD)
		b_vb.add_child(kl)

	var replay_hb: HBoxContainer = HBoxContainer.new()
	replay_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	kp_vb.add_child(replay_hb)
	var rep_btn: Button = _make_btn("🎙 Open Handheld Dictaphone [R] to Replay Code", Color("#1D4ED8"), Color.WHITE)
	rep_btn.pressed.connect(func() -> void:
		_hints_used += 1
		if _lang_mgr != null:
			_lang_mgr.call("set_active_tape_id", "clerk_code_52143")
		open_dictaphone_requested.emit()
	)
	replay_hb.add_child(rep_btn)

	# Phase 2: Confirm Parcel Box (#52143 vs Wrong Box #109) with Yes (是) / No (不是)
	_confirm_box = VBoxContainer.new()
	_confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_box.add_theme_constant_override("separation", 12)
	_confirm_box.visible = false
	vb.add_child(_confirm_box)

	var c_hb: HBoxContainer = HBoxContainer.new()
	c_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	c_hb.add_theme_constant_override("separation", 18)
	_confirm_box.add_child(c_hb)

	var yes_b: Button = _make_btn("✓ Yes! That's parcel #52143 (shì · 是)", Color("#15803D"), Color("#ECFDF5"))
	yes_b.pressed.connect(_on_confirm_yes)
	c_hb.add_child(yes_b)

	var no_b: Button = _make_btn("✗ No, not #109 (bú shì · 不是)", Color("#7F1D1D"), Color("#FEE2E2"))
	no_b.pressed.connect(_on_confirm_no)
	c_hb.add_child(no_b)

	# Phase 3: Case #01 Finale Clue Reveal (Brass Watch Key + Torn Fluent Life Cafe Receipt!)
	_reveal_box = VBoxContainer.new()
	_reveal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_reveal_box.add_theme_constant_override("separation", 10)
	_reveal_box.visible = false
	vb.add_child(_reveal_box)

	var rev_tex: TextureRect = TextureRect.new()
	rev_tex.custom_minimum_size = Vector2(220.0, 140.0)
	rev_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/case_01/prop_watch_key_receipt.svg"):
		rev_tex.texture = load("res://assets/case_01/prop_watch_key_receipt.svg")
	_reveal_box.add_child(rev_tex)

	var rev_lbl: Label = Label.new()
	rev_lbl.text = "Clues Found: Brass Watch Key + Torn Receipt from Fluent Life Cafe (Case #02)\n9 Foundation Words promoted from English -> Stage 2 (Tone-Colored Pinyin)!"
	rev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rev_lbl.add_theme_font_size_override("font_size", 13)
	rev_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	_reveal_box.add_child(rev_lbl)

	var done_btn: Button = _make_btn("★ View Stamped Casebook [Tab] / Continue", Color("#B8453E"), Color("#FFFBEB"))
	done_btn.pressed.connect(close_locker)
	_reveal_box.add_child(done_btn)

	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 12)
	_feedback_lbl.add_theme_color_override("font_color", Color("#93C5FD"))
	vb.add_child(_feedback_lbl)

	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(foot_hb)
	var cls_b: Button = _make_btn("Close [Esc]", Color("#1E293B"), Color("#CBD5E1"))
	cls_b.pressed.connect(close_locker)
	foot_hb.add_child(cls_b)


func _make_btn(txt: String, bg: Color, fg: Color) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", fg)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(10)
	st.set_border_width_all(1)
	st.border_color = Color(1, 1, 1, 0.16)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", st)
	var hs: StyleBoxFlat = st.duplicate()
	hs.bg_color = bg.lightened(0.14)
	hs.border_color = GOLD
	b.add_theme_stylebox_override("hover", hs)
	return b
