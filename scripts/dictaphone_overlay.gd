extends CanvasLayer
## Portable Handheld Dictaphone Overlay ([R] hotkey or HUD recorder icon)
## Case #01 ("The Five-Tile Clue" / 五张麻将牌):
##   - Raised right in the player's hand anywhere in the world!
##   - Pitch-preserving 1.0x Normal / 0.75x Slow / -2s / Loop controls.
##   - Dynamic waveform + color-coded Mandarin tone pitch contour + pulsing red LED.
##   - Beat 1 ("Listen First"): ZERO text shown on first play — only waveform + 3 visual knock ripples!
##     After playback finishes, 3 interactive pip/stroke cards (1 一, 2 二, 3 三) unlock for sound matching.
##   - Beat 5: Also replays the Cainiao clerk's 5-digit locker code ("五 — 二 — 一 — 四 — 三").

signal beat1_matched
signal overlay_closed

const GOLD: Color = Color("#F6CE62")
const CREAM: Color = Color("#FBF4DF")

var _lang_mgr: Node = null
var _clip_data: Dictionary = {}
var _tape_id: String = "tape_402_knock"

var _backdrop: ColorRect
var _chassis_tex: TextureRect
var _wave_canvas: _DictaphoneVisuals
var _status_lbl: Label
var _tape_switch_hb: HBoxContainer
var _btn_tape_402: Button
var _btn_tape_52143: Button

var _match_panel: VBoxContainer
var _match_prompt_lbl: Label
var _cards_hbox: HBoxContainer
var _card_btns: Array[TextureButton] = []
var _card_lbls: Array[RichTextLabel] = []
var _feedback_lbl: Label

var _btn_play: Button
var _btn_back2: Button
var _btn_loop: Button
var _btn_slow: Button
var _btn_close: Button

var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _is_open: bool = false
var _is_playing: bool = false
var _slow_mode: bool = false
var _loop_mode: bool = false
var _play_pos: float = 0.0
var _clip_dur: float = 4.6
var _match_step: int = 0 # 0 -> 1(一), 1 -> 2(二), 2 -> 3(三)
var _hints_used: int = 0
var _open_time: float = 0.0
var _ui_wav_click: AudioStreamWAV = null


func _ready() -> void:
	layer = 12
	visible = false

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "DictVoice"
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "DictSfx"
	add_child(_sfx_player)
	_ui_wav_click = _build_click_wav()

	_build_ui()


func setup(p_lang_mgr: Node) -> void:
	_lang_mgr = p_lang_mgr
	_sync_clip_data()


func _sync_clip_data() -> void:
	if _lang_mgr == null:
		return
	_tape_id = str(_lang_mgr.call("get_active_tape_id"))
	_clip_data = _lang_mgr.call("get_tape_clip", _tape_id)


func open_dictaphone(auto_play: bool = true, preferred_tape: String = "") -> void:
	if _lang_mgr == null:
		return
	if not preferred_tape.is_empty():
		_lang_mgr.call("set_active_tape_id", preferred_tape)
	if _lang_mgr.has_method("clear_tape_badge"):
		_lang_mgr.call("clear_tape_badge")
	_sync_clip_data()
	var flags: Dictionary = _lang_mgr.get("case_flags")
	_match_step = 3 if bool(flags.get("dictaphone_beat1_solved", false)) else 0
	_hints_used = 0
	_open_time = Time.get_unix_time_from_system()
	_is_open = true
	visible = true
	_refresh_ui()
	_play_click_sfx("res://assets/audio/intro/recorderClickOn.wav")
	if auto_play:
		_start_playback(0.0)


func close_dictaphone() -> void:
	if not _is_open:
		return
	_stop_playback(true)
	_is_open = false
	visible = false
	overlay_closed.emit()


func _process(delta: float) -> void:
	if not _is_open:
		return
	if _is_playing:
		_play_pos += delta * (0.75 if _slow_mode else 1.0)
		if not _voice_player.playing:
			if _loop_mode:
				_start_playback(0.0)
			else:
				_on_playback_finished()
	if _wave_canvas != null:
		_wave_canvas.is_playing = _is_playing
		_wave_canvas.play_pos = _play_pos
		_wave_canvas.clip_dur = maxf(1.0, _clip_dur)
		_wave_canvas.tape_id = _tape_id
		_wave_canvas.knock_times = _clip_data.get("knockTimes", [])
		_wave_canvas.progress_ratio = _compute_progress()
		_wave_canvas.dt_accum += delta
		_wave_canvas.queue_redraw()


func _compute_progress() -> float:
	if _lang_mgr == null:
		return 0.0
	var flags: Dictionary = _lang_mgr.get("case_flags")
	if bool(flags.get("dictaphone_beat1_solved", false)):
		return 1.0
	if _match_step > 0:
		return clampf(0.35 + float(_match_step) * 0.2, 0.0, 0.95)
	if bool(flags.get("dictaphone_first_listen_done", false)):
		return 0.30
	return 0.0


func _start_playback(from_sec: float = 0.0) -> void:
	_sync_clip_data()
	var path: String = str(_clip_data.get("audioSlow" if _slow_mode else "audioNormal", "res://assets/audio/voices/tape_402_master.mp3"))
	if ResourceLoader.exists(path):
		var st: Resource = load(path)
		if st is AudioStream:
			var stream: AudioStream = st as AudioStream
			_voice_player.stream = stream
			_clip_dur = maxf(1.5, stream.get_length())
			var start_at: float = clampf(from_sec * (1.333 if _slow_mode else 1.0), 0.0, maxf(0.0, _clip_dur - 0.1))
			_voice_player.play(start_at)
	_play_pos = from_sec
	_is_playing = true
	_btn_play.text = "⏸ Pause"
	_refresh_ui()


func _stop_playback(play_click: bool = false) -> void:
	_is_playing = false
	_voice_player.stop()
	_btn_play.text = "▶ Play"
	if play_click:
		_play_click_sfx("res://assets/audio/intro/recorderClickOff.wav")


func _on_playback_finished() -> void:
	_stop_playback(false)
	if _lang_mgr != null and (_tape_id == "tape_402_master" or _tape_id == "tape_402_knock"):
		var flags: Dictionary = _lang_mgr.get("case_flags")
		if not bool(flags.get("dictaphone_first_listen_done", false)):
			_lang_mgr.call("set_flag", "dictaphone_first_listen_done", true)
			_open_time = Time.get_unix_time_from_system()
	_refresh_ui()


func _refresh_ui() -> void:
	if _lang_mgr == null:
		return
	var flags: Dictionary = _lang_mgr.get("case_flags")
	var first_done: bool = bool(flags.get("dictaphone_first_listen_done", false))
	var beat1_done: bool = bool(flags.get("dictaphone_beat1_solved", false))
	var code_heard: bool = bool(flags.get("cainiao_code_heard", false))

	if _tape_switch_hb != null:
		_tape_switch_hb.visible = code_heard
		_btn_tape_402.modulate = Color.WHITE if _tape_id == "tape_402_knock" else Color(0.75, 0.78, 0.85, 0.8)
		_btn_tape_52143.modulate = Color.WHITE if _tape_id == "clerk_code_52143" else Color(0.75, 0.78, 0.85, 0.8)

	if _tape_id == "clerk_code_52143":
		_match_panel.visible = true
		_status_lbl.text = "📦 CAINIAO PARCEL CODE TAPE — Listen & enter 5 digits at the locker keypad!"
		_match_prompt_lbl.text = "Replay at 1.0× or 0.75× slow while cracking locker #52143 at Cainiao Station."
		_cards_hbox.visible = false
		_feedback_lbl.text = "🎧 Listen to the 5 spoken numbers and match them on the Cainiao keypad!"
		return

	_cards_hbox.visible = true
	# STRICT LISTEN FIRST RULE: ZERO text & ZERO number cards during first play!
	if not first_done:
		_status_lbl.text = "🎧 LISTEN FIRST — Watch the 3 knocks & tone contour (Cards unlock after playback)"
		_match_panel.visible = false
		_feedback_lbl.text = "Audio only on first play — count the 3 knocks & three falling/flat tones..."
		return

	_match_panel.visible = true
	var pct: int = int(_lang_mgr.call("get_tape_decode_percent"))
	var master_tx: String = str(_lang_mgr.call("get_tape_master_transcript_bbcode"))
	if beat1_done:
		_status_lbl.text = "✓ MASTER TAPE — %d%% DECODED (Cases #02–#03 Locked!)" % pct
		_match_prompt_lbl.text = "Decoded: %s" % master_tx
		_feedback_lbl.text = "Keep learning words in Cases #02–#03 to unlock the blurred segments!"
	else:
		_status_lbl.text = "🔍 MATCH THE THREE COUNTS IN ORDER (1 → 2 → 3) · %d%%" % pct
		var step_prompts: Array[String] = [
			"Tap card [1] matching the first flat high tone you heard!",
			"Good! Now tap card [2] matching the sharp falling second tone!",
			"One left! Tap card [3] matching the steady third tone!"
		]
		_match_prompt_lbl.text = step_prompts[clampi(_match_step, 0, 2)]

	var item_ids: Array[String] = ["w_yi", "w_er", "w_san"]
	var en_labels: Array[String] = ["One · 一", "Two · 二", "Three · 三"]
	for i: int in range(_card_btns.size()):
		var iid: String = item_ids[i]
		var solved_this: bool = beat1_done or (i < _match_step)
		_card_btns[i].modulate = Color("#86EFAC") if solved_this else Color.WHITE
		_card_lbls[i].text = "[center][b]%s[/b][/center]" % en_labels[i] if not solved_this else "[center]✓ %s[/center]" % str(_lang_mgr.call("format_item_bbcode", iid, true, false))


func _on_card_clicked(idx: int) -> void:
	if _lang_mgr == null:
		return
	var item_ids: Array[String] = ["w_yi", "w_er", "w_san"]
	var chosen: String = item_ids[idx]
	_lang_mgr.call("play_item_audio", chosen)
	var flags: Dictionary = _lang_mgr.get("case_flags")
	if bool(flags.get("dictaphone_beat1_solved", false)):
		return

	var elapsed: float = maxf(0.5, Time.get_unix_time_from_system() - _open_time)
	if idx == _match_step:
		_lang_mgr.call("record_review", chosen, "listening", true, elapsed, _hints_used, "dictaphone_beat1")
		_play_click_sfx("res://assets/audio/intro/keyboardDecodeLock.wav")
		_match_step += 1
		if _match_step >= 3:
			_lang_mgr.call("set_flag", "dictaphone_beat1_solved", true)
			_lang_mgr.call("unlock_clue", "clue_tape_123")
			_feedback_lbl.text = "✓ Decoded! 1, 2, 3 logged. Check your Phone [Tab] for Auntie Wang's message!"
			_refresh_ui()
			beat1_matched.emit()
		else:
			_feedback_lbl.text = "✓ Nice ear! Match count #%d next." % (_match_step + 1)
			_refresh_ui()
	else:
		_hints_used += 1
		_lang_mgr.call("record_review", item_ids[_match_step], "listening", false, elapsed, _hints_used, "dictaphone_beat1")
		_feedback_lbl.text = "Close! Count up from One (%d of 3) — try tapping tile #%d!" % [_match_step + 1, _match_step + 1]


func _play_click_sfx(path: String) -> void:
	if _sfx_player != null:
		if not path.is_empty() and ResourceLoader.exists(path):
			_sfx_player.stream = load(path)
			_sfx_player.play()
		elif _ui_wav_click != null:
			_sfx_player.stream = _ui_wav_click
			_sfx_player.play()


func _build_click_wav() -> AudioStreamWAV:
	var rate: int = 22050
	var samples: int = int(rate * 0.04)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var t: float = float(i) / float(rate)
		var sig: float = sin(TAU * 1120.0 * t) * exp(-t * 95.0) * 0.32
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.04, 0.07, 0.76)
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var root_box: Control = Control.new()
	root_box.custom_minimum_size = Vector2(920.0, 520.0)
	center.add_child(root_box)

	_chassis_tex = TextureRect.new()
	_chassis_tex.position = Vector2.ZERO
	_chassis_tex.size = Vector2(920.0, 520.0)
	_chassis_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if ResourceLoader.exists("res://assets/case_01/ui_dictaphone_panel.svg"):
		_chassis_tex.texture = load("res://assets/case_01/ui_dictaphone_panel.svg")
	root_box.add_child(_chassis_tex)

	_wave_canvas = _DictaphoneVisuals.new()
	_wave_canvas.position = Vector2.ZERO
	_wave_canvas.size = Vector2(920.0, 520.0)
	_wave_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(_wave_canvas)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(292.0, 48.0)
	_status_lbl.size = Vector2(560.0, 24.0)
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", GOLD)
	root_box.add_child(_status_lbl)

	# Tape selector (hidden until Beat 5 unlocks the Cainiao Clerk recording)
	_tape_switch_hb = HBoxContainer.new()
	_tape_switch_hb.position = Vector2(292.0, 178.0)
	_tape_switch_hb.size = Vector2(556.0, 28.0)
	_tape_switch_hb.add_theme_constant_override("separation", 8)
	_tape_switch_hb.visible = false
	root_box.add_child(_tape_switch_hb)

	_btn_tape_402 = _make_btn("Master Tape · 402", Color("#233048"), CREAM)
	_btn_tape_402.pressed.connect(func() -> void:
		if _lang_mgr != null:
			_lang_mgr.call("set_active_tape_id", "tape_402_master")
		_start_playback(0.0)
	)
	_tape_switch_hb.add_child(_btn_tape_402)

	_btn_tape_52143 = _make_btn("Recording 02 · Cainiao Code", Color("#1D4ED8"), Color.WHITE)
	_btn_tape_52143.pressed.connect(func() -> void:
		if _lang_mgr != null:
			_lang_mgr.call("set_active_tape_id", "clerk_code_52143")
		_start_playback(0.0)
	)
	_tape_switch_hb.add_child(_btn_tape_52143)

	# Interactive 1-2-3 Audio/Pip Cards Bay (hidden during first listen!)
	_match_panel = VBoxContainer.new()
	_match_panel.position = Vector2(294.0, 210.0)
	_match_panel.size = Vector2(556.0, 176.0)
	_match_panel.add_theme_constant_override("separation", 8)
	root_box.add_child(_match_panel)

	_match_prompt_lbl = Label.new()
	_match_prompt_lbl.add_theme_font_size_override("font_size", 13)
	_match_prompt_lbl.add_theme_color_override("font_color", CREAM)
	_match_panel.add_child(_match_prompt_lbl)

	_cards_hbox = HBoxContainer.new()
	_cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_hbox.add_theme_constant_override("separation", 28)
	_match_panel.add_child(_cards_hbox)

	for i: int in range(3):
		var vb_c: VBoxContainer = VBoxContainer.new()
		vb_c.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_c.add_theme_constant_override("separation", 4)
		_cards_hbox.add_child(vb_c)

		var tb: TextureButton = TextureButton.new()
		tb.custom_minimum_size = Vector2(78.0, 102.0)
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tpath: String = "res://assets/case_01/mj_tile_%d.svg" % (i + 1)
		if ResourceLoader.exists(tpath):
			tb.texture_normal = load(tpath)
		var ci: int = i
		tb.pressed.connect(func() -> void: _on_card_clicked(ci))
		vb_c.add_child(tb)
		_card_btns.append(tb)

		var l: RichTextLabel = RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.custom_minimum_size = Vector2(96.0, 24.0)
		l.add_theme_font_size_override("normal_font_size", 12)
		l.add_theme_color_override("default_color", CREAM)
		vb_c.add_child(l)
		_card_lbls.append(l)

	# Bottom Feedback & Transport Controls
	_feedback_lbl = Label.new()
	_feedback_lbl.position = Vector2(294.0, 396.0)
	_feedback_lbl.size = Vector2(560.0, 24.0)
	_feedback_lbl.add_theme_font_size_override("font_size", 12)
	_feedback_lbl.add_theme_color_override("font_color", Color("#93C5FD"))
	root_box.add_child(_feedback_lbl)

	var ctrl_hb: HBoxContainer = HBoxContainer.new()
	ctrl_hb.position = Vector2(294.0, 434.0)
	ctrl_hb.size = Vector2(560.0, 40.0)
	ctrl_hb.add_theme_constant_override("separation", 10)
	root_box.add_child(ctrl_hb)

	_btn_play = _make_btn("▶ Play", Color("#B8453E"), CREAM)
	_btn_play.pressed.connect(func() -> void:
		if _is_playing:
			_stop_playback(true)
		else:
			_start_playback(0.0)
	)
	ctrl_hb.add_child(_btn_play)

	_btn_back2 = _make_btn("↺ -2s", Color("#233048"), CREAM)
	_btn_back2.pressed.connect(func() -> void:
		_start_playback(maxf(0.0, _play_pos - 2.0))
	)
	ctrl_hb.add_child(_btn_back2)

	_btn_loop = _make_btn("🔁 Loop: OFF", Color("#233048"), CREAM)
	_btn_loop.pressed.connect(func() -> void:
		_loop_mode = not _loop_mode
		_btn_loop.text = "🔁 Loop: ON" if _loop_mode else "🔁 Loop: OFF"
	)
	ctrl_hb.add_child(_btn_loop)

	_btn_slow = _make_btn("🐢 0.75× Slow", Color("#233048"), GOLD)
	_btn_slow.pressed.connect(func() -> void:
		_slow_mode = not _slow_mode
		_btn_slow.text = "⚡ 1.0× Normal" if _slow_mode else "🐢 0.75× Slow"
		if _is_playing:
			_start_playback(0.0)
	)
	ctrl_hb.add_child(_btn_slow)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_hb.add_child(spacer)

	_btn_close = _make_btn("Put Away [R]", Color("#1E293B"), Color("#CBD5E1"))
	_btn_close.pressed.connect(close_dictaphone)
	ctrl_hb.add_child(_btn_close)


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
	st.border_color = Color(1, 1, 1, 0.16)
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


class _DictaphoneVisuals extends Control:
	var is_playing: bool = false
	var play_pos: float = 0.0
	var clip_dur: float = 4.6
	var tape_id: String = "tape_402_knock"
	var knock_times: Array = []
	var progress_ratio: float = 0.0
	var dt_accum: float = 0.0

	func _draw() -> void:
		var play_ratio: float = clampf(play_pos / maxf(1.0, clip_dur), 0.0, 1.0)
		# 1. Animated Cassette Reels inside the Penpot Chassis Bay
		var spin: float = dt_accum * (5.2 if is_playing else 0.0)
		for cy: float in [132.0, 224.0]:
			var c: Vector2 = Vector2(142.0, cy)
			draw_circle(c, 22.0, Color("#1E2530"))
			draw_arc(c, 22.0, 0.0, TAU, 24, Color("#62738D"), 2.0, true)
			for spoke: int in range(3):
				var ang: float = spin + float(spoke) * TAU / 3.0
				draw_line(c, c + Vector2(cos(ang), sin(ang)) * 18.0, Color("#F6CE62"), 2.2, true)
			draw_circle(c, 6.0, Color("#FBF4DF"))

		# 2. Pulsing Red Recording LED + Decoding Progress Ring
		var led_pos: Vector2 = Vector2(198.0, 66.0)
		var led_p: float = 0.45 + 0.55 * sin(dt_accum * (6.5 if is_playing else 2.8))
		draw_circle(led_pos, 14.0, Color(0.95, 0.22, 0.20, 0.28 * led_p))
		draw_circle(led_pos, 6.0, Color("#EF4444"))
		draw_arc(Vector2(214.0, 442.0), 18.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress_ratio, 0.04, 1.0), 24, Color("#10B981") if progress_ratio >= 0.99 else Color("#F6CE62"), 4.0, true)

		# 3. LCD Waveform + Color-Coded Mandarin Tone Contour Line + 3 Visual Knock Ripples!
		var lcd_rect: Rect2 = Rect2(294.0, 82.0, 554.0, 86.0)
		var base_y: float = lcd_rect.position.y + lcd_rect.size.y * 0.62
		var bar_n: int = 44
		for bi: int in range(bar_n):
			var u: float = float(bi) / float(bar_n)
			var bx: float = lcd_rect.position.x + 12.0 + u * (lcd_rect.size.x - 24.0)
			var dist_head: float = absf(u - play_ratio)
			var wave_h: float = 8.0
			if is_playing:
				wave_h += (18.0 + 14.0 * sin(u * 26.0 + dt_accum * 11.0)) * maxf(0.18, 1.0 - dist_head * 2.8)
			else:
				wave_h += 5.0 * sin(u * 16.0)
			var col: Color = Color("#F6CE62") if u <= play_ratio else Color(0.55, 0.68, 0.85, 0.55)
			draw_line(Vector2(bx, base_y - wave_h * 0.5), Vector2(bx, base_y + wave_h * 0.5), col, 3.2, true)

		# Color-coded Mandarin Tone Pitch Contour (Coral Tone 1 / Gold Tone 2 / Emerald Tone 3 / Cobalt Tone 4)
		var pitch_pts: PackedVector2Array = PackedVector2Array()
		var p_start: float = 0.34 if tape_id == "tape_402_knock" else 0.08
		for si: int in range(28):
			var su: float = lerpf(p_start, 0.95, float(si) / 27.0)
			var px: float = lcd_rect.position.x + 12.0 + su * (lcd_rect.size.x - 24.0)
			var py: float = lcd_rect.position.y + 22.0 + sin(float(si) * 0.55) * 9.0
			pitch_pts.append(Vector2(px, py))
		draw_polyline(pitch_pts, Color("#FF6B6B") if tape_id == "tape_402_knock" else Color("#10B981"), 2.4, true)

		# 3 Visual Knock Ripples during knock beats (Listen First cue!)
		if tape_id == "tape_402_knock":
			for ki: int in range(knock_times.size()):
				var kt: float = float(knock_times[ki])
				var kx: float = lcd_rect.position.x + 28.0 + float(ki) * 48.0
				var ky: float = lcd_rect.position.y + 42.0
				var age: float = play_pos - kt
				if is_playing and age >= 0.0 and age < 0.9:
					var rad: float = 6.0 + age * 26.0
					var alp: float = clampf(1.0 - age / 0.9, 0.0, 1.0)
					draw_arc(Vector2(kx, ky), rad, 0.0, TAU, 20, Color(0.96, 0.81, 0.38, alp), 2.5, true)
					draw_circle(Vector2(kx, ky), 5.0, Color("#F6CE62"))
				else:
					draw_circle(Vector2(kx, ky), 4.0, Color(0.96, 0.81, 0.38, 0.45))
