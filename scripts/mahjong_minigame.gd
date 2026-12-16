extends CanvasLayer
## Beat 4: Top-Down Emerald Felt Mahjong Table Mini-View (Case #01: The Five-Tile Clue)
## Displays 5 detailed jade-and-ivory Penpot Mahjong tiles (1..5 pips + stroke tallies 一, 二, 三, 四, 五).
## Zero pressure, zero score popup:
##   Turn 1: Auntie Wang calls "三! (Three)" -> tap Tile 3.
##   Turn 2: Auntie Wang holds up 4 fingers ("四") & 5 fingers ("五") -> tap Tiles 4 then 5.
##   Turn 3: Auntie Wang pauses on Tile 4 (四) -> reveals Old Zhou's 5-digit Cainiao parcel & waves "拜拜!".

signal mahjong_completed

const GOLD: Color = Color("#F6CE62")
const CREAM: Color = Color("#FBF4DF")

var _lang_mgr: Node = null
var _is_open: bool = false
var _turn: int = 0 # 0: 三, 1: 四 then 五, 2: Pause on 4 -> 拜拜 finish
var _t2_substep: int = 0 # 0 -> waiting for 4 (四), 1 -> waiting for 5 (五)

var _table_tex: TextureRect
var _auntie_hand: TextureRect
var _finger_badge: PanelContainer
var _finger_lbl: Label
var _bubble_panel: PanelContainer
var _bubble_rtl: RichTextLabel
var _tray_hbox: HBoxContainer
var _tile_btns: Array[TextureButton] = []
var _tile_lbls: Array[RichTextLabel] = []
var _bye_btn: Button
var _sfx_player: AudioStreamPlayer
var _tile_clack_wav: AudioStreamWAV


func _ready() -> void:
	layer = 12
	visible = false
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	_tile_clack_wav = _build_clack_wav()
	_build_ui()


func setup(p_lang_mgr: Node) -> void:
	_lang_mgr = p_lang_mgr


func start_round() -> void:
	_is_open = true
	_turn = 0
	_t2_substep = 0
	visible = true
	if _lang_mgr != null:
		for iid: String in ["w_yi", "w_er", "w_san", "w_si", "w_wu"]:
			_lang_mgr.call("expose_item", iid, "recognition")
	_setup_turn_0()


func _setup_turn_0() -> void:
	_turn = 0
	_bye_btn.visible = false
	_finger_badge.visible = false
	_auntie_hand.position = Vector2(930.0, 540.0)
	_refresh_tile_labels()
	if _lang_mgr != null:
		_lang_mgr.call("play_item_audio", "w_san")
	_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang · Mahjong Table (1–5)[/color]\n\"Look at all five jade tiles in front of you! Start by tossing tile [b]Three[/b] — listen: [color=#FF6B6B]sān[/color]!\"[/center]"


func _setup_turn_1() -> void:
	_turn = 1
	_t2_substep = 0
	_finger_badge.visible = true
	_finger_lbl.text = "🖐 Auntie holds up 4 fingers (sì)"
	_play_clack()
	var tw: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_auntie_hand, "position", Vector2(780.0, 315.0), 0.25)
	tw.tween_interval(0.30)
	tw.tween_property(_auntie_hand, "position", Vector2(930.0, 540.0), 0.35)
	_refresh_tile_labels()
	if _lang_mgr != null:
		_lang_mgr.call("play_item_audio", "w_si")
	_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang · Holds Up 4 Fingers, Then 5[/color]\n\"Nice! Now match my fingers — first tap [b]Four[/b] ([color=#3B82F6]sì[/color]), then [b]Five[/b] ([color=#10B981]wǔ[/color])!\"[/center]"


func _setup_turn_2() -> void:
	_turn = 2
	_finger_badge.visible = false
	for i: int in range(_tile_btns.size()):
		_tile_btns[i].modulate = Color("#F6CE62") if i == 3 else Color(0.70, 0.75, 0.72, 0.75)
	_play_clack()
	if _lang_mgr != null:
		_lang_mgr.call("set_flag", "beat4_mahjong_done", true)
		_lang_mgr.call("unlock_clue", "clue_auntie_4")
		_lang_mgr.call("adjust_goodwill", "auntie_wang", 12)
		_lang_mgr.call("play_audio_path", "res://assets/audio/case_01/wang_baibai.mp3")
	_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang · Pauses on Tile 4 (四 · sì)[/color]\n\"Four... like Apartment 402. Before Old Zhou vanished, he left a locked parcel down west at [b]Cainiao Station[/b]—the pickup code is five numbers! Go crack it! [b]Bye-bye (bàibai)![/b]\"[/center]"
	_bye_btn.visible = true


func _refresh_tile_labels() -> void:
	var en_names: Array[String] = ["1 · One", "2 · Two", "3 · Three", "4 · Four", "5 · Five"]
	var ids: Array[String] = ["w_yi", "w_er", "w_san", "w_si", "w_wu"]
	for i: int in range(5):
		_tile_btns[i].modulate = Color.WHITE
		if _lang_mgr != null:
			var st: int = int(_lang_mgr.call("get_stage", ids[i]))
			if st >= 2:
				_tile_lbls[i].text = "[center]%s[/center]" % str(_lang_mgr.call("format_item_bbcode", ids[i], true, false))
			else:
				_tile_lbls[i].text = "[center][b]%s[/b][/center]" % en_names[i]
		else:
			_tile_lbls[i].text = "[center][b]%s[/b][/center]" % en_names[i]


func _on_tile_pressed(idx: int) -> void:
	var ids: Array[String] = ["w_yi", "w_er", "w_san", "w_si", "w_wu"]
	var tile_num: int = idx + 1
	_play_clack()
	if _lang_mgr != null:
		_lang_mgr.call("play_item_audio", ids[idx])

	if _turn == 0:
		if tile_num == 3:
			if _lang_mgr != null:
				_lang_mgr.call("record_review", "w_san", "recognition", true, 2.0, 0, "mahjong_beat4")
			_setup_turn_1()
		else:
			_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang[/color]\n\"Close! Count the three pips with three strokes — tap tile [b]3 (Three)[/b]!\"[/center]"
	elif _turn == 1:
		if _t2_substep == 0:
			if tile_num == 4:
				_t2_substep = 1
				_tile_btns[idx].modulate = Color("#86EFAC")
				_finger_lbl.text = "🖐 Auntie holds up all 5 fingers (wǔ)!"
				if _lang_mgr != null:
					_lang_mgr.call("record_review", "w_si", "recognition", true, 2.0, 0, "mahjong_beat4")
					_lang_mgr.call("play_item_audio", "w_wu")
				_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang · Holds Up 5 Fingers[/color]\n\"Spot on! Now tap tile [b]5 (Five)[/b] to finish the hand!\"[/center]"
			else:
				_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang[/color]\n\"Look at my 4 fingers! Count four pips in the corners — tap tile [b]4[/b] first!\"[/center]"
		else:
			if tile_num == 5:
				if _lang_mgr != null:
					_lang_mgr.call("record_review", "w_wu", "recognition", true, 2.0, 0, "mahjong_beat4")
				_setup_turn_2()
			else:
				_bubble_rtl.text = "[center][color=#F6CE62]Auntie Wang[/color]\n\"One more — tap the 5-pip tile in the center for [b]Five (wǔ)[/b]!\"[/center]"


func _on_finish_clicked() -> void:
	_is_open = false
	visible = false
	mahjong_completed.emit()


func _play_clack() -> void:
	if _sfx_player != null and _tile_clack_wav != null:
		_sfx_player.stream = _tile_clack_wav
		_sfx_player.pitch_scale = randf_range(0.95, 1.06)
		_sfx_player.play()


func _build_clack_wav() -> AudioStreamWAV:
	var rate: int = 22050
	var samples: int = int(rate * 0.065)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var ts: float = float(i) / float(rate)
		var env: float = exp(-ts * 82.0)
		var sig: float = (sin(TAU * 1340.0 * ts) * 0.55 + sin(TAU * 2780.0 * ts) * 0.30 + randf_range(-0.18, 0.18)) * env * 0.50
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_ui() -> void:
	_table_tex = TextureRect.new()
	_table_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_table_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if ResourceLoader.exists("res://assets/intro/insert_b_mahjong_table.svg"):
		_table_tex.texture = load("res://assets/intro/insert_b_mahjong_table.svg")
	add_child(_table_tex)

	_auntie_hand = TextureRect.new()
	_auntie_hand.position = Vector2(930.0, 540.0)
	_auntie_hand.size = Vector2(260.0, 260.0)
	_auntie_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_auntie_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/intro/insert_b_auntie_hand.svg"):
		_auntie_hand.texture = load("res://assets/intro/insert_b_auntie_hand.svg")
	add_child(_auntie_hand)

	# Finger visual cue pill
	_finger_badge = PanelContainer.new()
	_finger_badge.position = Vector2(465.0, 168.0)
	_finger_badge.size = Vector2(350.0, 42.0)
	_finger_badge.visible = false
	var fst: StyleBoxFlat = StyleBoxFlat.new()
	fst.bg_color = Color("#1F2A3C")
	fst.set_corner_radius_all(12)
	fst.set_border_width_all(2)
	fst.border_color = GOLD
	fst.content_margin_left = 14
	fst.content_margin_right = 14
	fst.content_margin_top = 6
	fst.content_margin_bottom = 6
	_finger_badge.add_theme_stylebox_override("panel", fst)
	add_child(_finger_badge)

	_finger_lbl = Label.new()
	_finger_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finger_lbl.add_theme_font_size_override("font_size", 14)
	_finger_lbl.add_theme_color_override("font_color", GOLD)
	_finger_badge.add_child(_finger_lbl)

	# Dialogue banner
	_bubble_panel = PanelContainer.new()
	_bubble_panel.position = Vector2(180.0, 42.0)
	_bubble_panel.size = Vector2(920.0, 108.0)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color("#0D1017")
	st.set_corner_radius_all(18)
	st.set_border_width_all(2)
	st.border_color = Color(GOLD, 0.55)
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	_bubble_panel.add_theme_stylebox_override("panel", st)
	add_child(_bubble_panel)

	_bubble_rtl = RichTextLabel.new()
	_bubble_rtl.bbcode_enabled = true
	_bubble_rtl.fit_content = true
	_bubble_rtl.scroll_active = false
	_bubble_rtl.add_theme_font_size_override("normal_font_size", 15)
	_bubble_rtl.add_theme_color_override("default_color", CREAM)
	_bubble_panel.add_child(_bubble_rtl)

	# Foreground 5-Tile Tray (Tiles 1..5 with pips + horizontal stroke tallies!)
	var tray_bg: PanelContainer = PanelContainer.new()
	tray_bg.position = Vector2(215.0, 438.0)
	tray_bg.size = Vector2(850.0, 214.0)
	var tst: StyleBoxFlat = StyleBoxFlat.new()
	tst.bg_color = Color(0.06, 0.14, 0.10, 0.88)
	tst.set_corner_radius_all(18)
	tst.set_border_width_all(2)
	tst.border_color = Color(GOLD, 0.45)
	tst.content_margin_left = 24
	tst.content_margin_right = 24
	tst.content_margin_top = 14
	tst.content_margin_bottom = 12
	tray_bg.add_theme_stylebox_override("panel", tst)
	add_child(tray_bg)

	_tray_hbox = HBoxContainer.new()
	_tray_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_tray_hbox.add_theme_constant_override("separation", 24)
	tray_bg.add_child(_tray_hbox)

	for i: int in range(5):
		var slot: VBoxContainer = VBoxContainer.new()
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_theme_constant_override("separation", 6)
		_tray_hbox.add_child(slot)

		var tb: TextureButton = TextureButton.new()
		tb.custom_minimum_size = Vector2(96.0, 128.0)
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tpath: String = "res://assets/case_01/mj_tile_%d.svg" % (i + 1)
		if ResourceLoader.exists(tpath):
			tb.texture_normal = load(tpath)
		var idx: int = i
		tb.pressed.connect(func() -> void: _on_tile_pressed(idx))
		slot.add_child(tb)
		_tile_btns.append(tb)

		var lbl: RichTextLabel = RichTextLabel.new()
		lbl.bbcode_enabled = true
		lbl.fit_content = true
		lbl.scroll_active = false
		lbl.custom_minimum_size = Vector2(106.0, 32.0)
		lbl.add_theme_font_size_override("normal_font_size", 13)
		lbl.add_theme_color_override("default_color", CREAM)
		slot.add_child(lbl)
		_tile_lbls.append(lbl)

	# Bottom Send-off Button on Turn 3
	_bye_btn = Button.new()
	_bye_btn.text = "👋 Wave Bye-bye & Head to Cainiao Station →"
	_bye_btn.position = Vector2(440.0, 662.0)
	_bye_btn.size = Vector2(400.0, 40.0)
	_bye_btn.visible = false
	_bye_btn.focus_mode = Control.FOCUS_NONE
	_bye_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bst: StyleBoxFlat = StyleBoxFlat.new()
	bst.bg_color = Color("#B8453E")
	bst.set_corner_radius_all(12)
	bst.set_border_width_all(2)
	bst.border_color = GOLD
	_bye_btn.add_theme_stylebox_override("normal", bst)
	_bye_btn.add_theme_stylebox_override("hover", bst)
	_bye_btn.add_theme_color_override("font_color", Color("#FFFBEB"))
	_bye_btn.pressed.connect(_on_finish_clicked)
	add_child(_bye_btn)
