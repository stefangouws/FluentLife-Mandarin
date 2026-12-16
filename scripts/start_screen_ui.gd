extends CanvasLayer
## Interactive Bilingual Start Screen Overlay for Fluent Life (流利生活)
## Matches StartScreen.jpeg: top-left hand-lettered cream logo + speech bubble icon,
## vertical dark slate-and-gold menu buttons (keyboard + mouse), Settings modal,
## and 12% top/bottom cinematic letterbox bars for seamless IntroSequence handoff!

signal new_game_requested
signal load_game_requested
signal settings_changed(settings: Dictionary)
signal menu_item_focused(voice_hook: String)

const CREAM: Color = Color("#FBF4DF")
const GOLD: Color = Color("#F6CE62")
const GOLD_GLOW: Color = Color(0.96, 0.81, 0.38, 0.32)
const SLATE_BG: Color = Color(0.11, 0.16, 0.21, 0.82)
const SLATE_HOVER: Color = Color(0.16, 0.22, 0.28, 0.90)
const SLATE_DISABLED: Color = Color(0.10, 0.13, 0.17, 0.48)

var is_active: bool = true
var has_save: bool = false
var settings: Dictionary = {
	"audio_enabled": true,
	"master_volume": 0.85,
	"show_hints": true,
	"voiceover_enabled": true,
}

var _menu_root: Control
var _buttons: Array[Button] = []
var _voice_hooks: Array[String] = ["menuVoiceNewGame", "menuVoiceLoadGame", "menuVoiceSettings"]
var _pointer_lbl: Label
var _selected_idx: int = 0
var _settings_modal: PanelContainer
var _settings_open: bool = false

# 12% Cinematic Letterbox Bars + Prologue Caption Label
var _top_bar: ColorRect
var _bot_bar: ColorRect
var _caption_zh: Label
var _caption_en: Label
var _skip_lbl: Label

var _style_normal: StyleBoxFlat
var _style_focus: StyleBoxFlat
var _style_disabled: StyleBoxFlat


func _ready() -> void:
	layer = 8
	_build_styles()
	_build_letterbox_bars()
	_build_logo_and_menu()
	_build_settings_modal()
	_refresh_button_states(false)


func configure(p_has_save: bool, p_settings: Dictionary) -> void:
	has_save = p_has_save
	for k: String in p_settings.keys():
		settings[k] = p_settings[k]
	if _buttons.size() >= 3:
		_buttons[1].disabled = not has_save
		_refresh_button_states(false)
	_sync_settings_controls()


func play_fade_out_for_intro(on_done: Callable) -> void:
	is_active = false
	_settings_open = false
	if _settings_modal != null:
		_settings_modal.visible = false
	var tw: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_menu_root, "modulate:a", 0.0, 0.80)
	tw.tween_callback(func() -> void:
		_menu_root.visible = false
		on_done.call()
	)


func fade_out_for_load(on_done: Callable) -> void:
	is_active = false
	_settings_open = false
	if _settings_modal != null:
		_settings_modal.visible = false
	var tw: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_menu_root, "modulate:a", 0.0, 0.55)
	tw.tween_callback(func() -> void:
		_menu_root.visible = false
		on_done.call()
	)


func slide_letterbox(show_bars: bool, dur: float = 0.65) -> Tween:
	var vh: float = 720.0
	var bar_h: float = roundf(vh * 0.12) # Exact 12% letterbox bars (86px each!)
	_top_bar.visible = true
	_bot_bar.visible = true
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_top_bar, "position:y", 0.0 if show_bars else -bar_h, dur)
	tw.tween_property(_bot_bar, "position:y", (vh - bar_h) if show_bars else vh, dur)
	if not show_bars:
		set_intro_caption("", "")
		_skip_lbl.visible = false
		tw.chain().tween_callback(func() -> void:
			_top_bar.visible = false
			_bot_bar.visible = false
		)
	else:
		_skip_lbl.visible = true
	return tw


func set_intro_caption(zh: String, en: String) -> void:
	if _caption_zh == null or _caption_en == null:
		return
	_caption_zh.text = zh
	_caption_en.text = en
	_caption_zh.visible = not zh.is_empty()
	_caption_en.visible = not en.is_empty() and bool(settings.get("show_hints", true))


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or input_blocked:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			if _settings_open:
				if ke.keycode == KEY_ESCAPE:
					_toggle_settings(false)
					get_viewport().set_input_as_handled()
				return
			match ke.keycode:
				KEY_UP, KEY_W:
					_move_selection(-1)
					get_viewport().set_input_as_handled()
				KEY_DOWN, KEY_S:
					_move_selection(1)
					get_viewport().set_input_as_handled()
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					_activate_selected()
					get_viewport().set_input_as_handled()


func _move_selection(delta_i: int) -> void:
	var nxt: int = _selected_idx
	for _try: int in range(3):
		nxt = (nxt + delta_i + 3) % 3
		if nxt == 1 and not has_save:
			continue
		break
	if nxt != _selected_idx:
		_selected_idx = nxt
		_refresh_button_states(true)


func _activate_selected() -> void:
	match _selected_idx:
		0:
			new_game_requested.emit()
		1:
			if has_save:
				load_game_requested.emit()
		2:
			_toggle_settings(true)


func _refresh_button_states(emit_audio: bool) -> void:
	for i: int in range(_buttons.size()):
		var btn: Button = _buttons[i]
		if i == 1 and not has_save:
			btn.disabled = true
			btn.add_theme_stylebox_override("normal", _style_disabled)
			btn.add_theme_stylebox_override("hover", _style_disabled)
			btn.add_theme_stylebox_override("disabled", _style_disabled)
			btn.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72, 0.45))
			btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.66, 0.72, 0.45))
		elif i == _selected_idx:
			btn.disabled = false
			btn.add_theme_stylebox_override("normal", _style_focus)
			btn.add_theme_stylebox_override("hover", _style_focus)
			btn.add_theme_color_override("font_color", CREAM)
			btn.add_theme_color_override("font_hover_color", GOLD)
		else:
			btn.disabled = false
			btn.add_theme_stylebox_override("normal", _style_normal)
			btn.add_theme_stylebox_override("hover", _style_focus)
			btn.add_theme_color_override("font_color", Color("#E4E8EC"))
			btn.add_theme_color_override("font_hover_color", CREAM)

	if _pointer_lbl != null and _selected_idx < _buttons.size():
		_pointer_lbl.position = Vector2(20.0, 214.0 + float(_selected_idx) * 56.0)

	if emit_audio:
		menu_item_focused.emit(_voice_hooks[_selected_idx])


func _build_styles() -> void:
	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = SLATE_BG
	_style_normal.set_corner_radius_all(9)
	_style_normal.set_border_width_all(1)
	_style_normal.border_color = Color(0.76, 0.78, 0.80, 0.34)
	_style_normal.content_margin_left = 18
	_style_normal.content_margin_right = 18
	_style_normal.content_margin_top = 10
	_style_normal.content_margin_bottom = 10

	_style_focus = StyleBoxFlat.new()
	_style_focus.bg_color = SLATE_HOVER
	_style_focus.set_corner_radius_all(9)
	_style_focus.set_border_width_all(2)
	_style_focus.border_color = GOLD
	_style_focus.shadow_color = GOLD_GLOW
	_style_focus.shadow_size = 12
	_style_focus.content_margin_left = 18
	_style_focus.content_margin_right = 18
	_style_focus.content_margin_top = 10
	_style_focus.content_margin_bottom = 10

	_style_disabled = StyleBoxFlat.new()
	_style_disabled.bg_color = SLATE_DISABLED
	_style_disabled.set_corner_radius_all(9)
	_style_disabled.set_border_width_all(1)
	_style_disabled.border_color = Color(0.55, 0.58, 0.62, 0.18)
	_style_disabled.content_margin_left = 18
	_style_disabled.content_margin_right = 18
	_style_disabled.content_margin_top = 10
	_style_disabled.content_margin_bottom = 10


func _build_logo_and_menu() -> void:
	_menu_root = Control.new()
	_menu_root.name = "StartMenuRoot"
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_root)

	# --- Top-Left Hand-Lettered Cream Logo + Speech Bubble Icon (matches StartScreen.jpeg!) ---
	var logo_box: Control = Control.new()
	logo_box.position = Vector2(40.0, 22.0)
	logo_box.size = Vector2(280.0, 170.0)
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.add_child(logo_box)

	var l1: Label = Label.new()
	l1.text = "FLUENT"
	l1.position = Vector2(0.0, 0.0)
	l1.rotation = -0.035
	l1.add_theme_font_size_override("font_size", 50)
	l1.add_theme_color_override("font_color", CREAM)
	l1.add_theme_color_override("font_shadow_color", Color(0.11, 0.07, 0.05, 0.85))
	l1.add_theme_constant_override("shadow_offset_x", 3)
	l1.add_theme_constant_override("shadow_offset_y", 4)
	logo_box.add_child(l1)

	var l2: Label = Label.new()
	l2.text = "LIFE"
	l2.position = Vector2(20.0, 52.0)
	l2.rotation = -0.025
	l2.add_theme_font_size_override("font_size", 46)
	l2.add_theme_color_override("font_color", CREAM)
	l2.add_theme_color_override("font_shadow_color", Color(0.11, 0.07, 0.05, 0.85))
	l2.add_theme_constant_override("shadow_offset_x", 3)
	l2.add_theme_constant_override("shadow_offset_y", 4)
	logo_box.add_child(l2)

	# Crisp cream speech bubble icon with 3 dots beside "LIFE"
	var icon_draw: Node2D = _LogoSpeechIcon.new()
	icon_draw.position = Vector2(158.0, 82.0)
	logo_box.add_child(icon_draw)

	var l3: Label = Label.new()
	l3.text = "· 流 利 生 活 ·"
	l3.position = Vector2(16.0, 114.0)
	l3.rotation = -0.02
	l3.add_theme_font_size_override("font_size", 24)
	l3.add_theme_color_override("font_color", CREAM)
	l3.add_theme_color_override("font_shadow_color", Color(0.11, 0.07, 0.05, 0.85))
	l3.add_theme_constant_override("shadow_offset_x", 2)
	l3.add_theme_constant_override("shadow_offset_y", 3)
	logo_box.add_child(l3)

	# Glowing golden chevron pointer to left of selected button
	_pointer_lbl = Label.new()
	_pointer_lbl.text = "»"
	_pointer_lbl.position = Vector2(20.0, 214.0)
	_pointer_lbl.add_theme_font_size_override("font_size", 26)
	_pointer_lbl.add_theme_color_override("font_color", GOLD)
	_pointer_lbl.add_theme_color_override("font_shadow_color", Color(0.1, 0.06, 0.02, 0.85))
	_pointer_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_pointer_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_menu_root.add_child(_pointer_lbl)

	# --- Vertical Bilingual Menu Directly Below Logo ---
	var labels: Array[String] = [
		"NEW GAME · 新游戏",
		"LOAD GAME · 继续游戏",
		"SETTINGS · 设置",
	]
	for i: int in range(labels.size()):
		var btn: Button = Button.new()
		btn.text = labels[i]
		btn.position = Vector2(42.0, 206.0 + float(i) * 56.0)
		btn.size = Vector2(268.0, 46.0)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 18)
		var idx: int = i
		btn.mouse_entered.connect(func() -> void:
			if not is_active or _settings_open:
				return
			if idx == 1 and not has_save:
				return
			if _selected_idx != idx:
				_selected_idx = idx
				_refresh_button_states(true)
		)
		btn.pressed.connect(func() -> void:
			if not is_active or _settings_open:
				return
			_selected_idx = idx
			_activate_selected()
		)
		_menu_root.add_child(btn)
		_buttons.append(btn)

	# --- Subtle Footer Navigation Hint ---
	var hint: Label = Label.new()
	hint.text = "▲▼ Navigate  ·  Enter Select"
	hint.position = Vector2(54.0, 380.0)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84, 0.82))
	hint.add_theme_color_override("font_shadow_color", Color(0.05, 0.05, 0.08, 0.90))
	hint.add_theme_constant_override("shadow_offset_x", 1)
	hint.add_theme_constant_override("shadow_offset_y", 1)
	_menu_root.add_child(hint)


var _chk_audio: CheckButton
var _sld_vol: HSlider
var _chk_hints: CheckButton
var _chk_voice: CheckButton
var _btn_device: Button
var input_blocked: bool = false


func _build_settings_modal() -> void:
	_settings_modal = PanelContainer.new()
	_settings_modal.name = "SettingsModal"
	_settings_modal.visible = false
	_settings_modal.position = Vector2(420.0, 175.0)
	_settings_modal.size = Vector2(440.0, 340.0)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.13, 0.18, 0.95)
	st.set_corner_radius_all(16)
	st.set_border_width_all(2)
	st.border_color = GOLD
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	st.shadow_size = 18
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	_settings_modal.add_theme_stylebox_override("panel", st)
	add_child(_settings_modal)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_settings_modal.add_child(vb)

	var hdr: Label = Label.new()
	hdr.text = "SETTINGS · 设置"
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", GOLD)
	vb.add_child(hdr)

	_chk_audio = CheckButton.new()
	_chk_audio.text = "Audio & Ambient Sound · 音效与环境音"
	_chk_audio.add_theme_font_size_override("font_size", 14)
	_chk_audio.toggled.connect(func(v: bool) -> void:
		settings["audio_enabled"] = v
		settings_changed.emit(settings.duplicate())
	)
	vb.add_child(_chk_audio)

	var vol_row: HBoxContainer = HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	var vol_lbl: Label = Label.new()
	vol_lbl.text = "Volume · 音量"
	vol_lbl.add_theme_font_size_override("font_size", 13)
	vol_lbl.add_theme_color_override("font_color", Color("#D2DCE6"))
	vol_row.add_child(vol_lbl)
	_sld_vol = HSlider.new()
	_sld_vol.min_value = 0.0
	_sld_vol.max_value = 1.0
	_sld_vol.step = 0.05
	_sld_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sld_vol.value_changed.connect(func(v: float) -> void:
		settings["master_volume"] = v
		settings_changed.emit(settings.duplicate())
	)
	vol_row.add_child(_sld_vol)
	vb.add_child(vol_row)

	_chk_hints = CheckButton.new()
	_chk_hints.text = "Pinyin & English Hints · 拼音与英文提示"
	_chk_hints.add_theme_font_size_override("font_size", 14)
	_chk_hints.toggled.connect(func(v: bool) -> void:
		settings["show_hints"] = v
		settings_changed.emit(settings.duplicate())
	)
	vb.add_child(_chk_hints)

	_chk_voice = CheckButton.new()
	_chk_voice.text = "Mandarin Voiceover · 中文语音朗读"
	_chk_voice.add_theme_font_size_override("font_size", 14)
	_chk_voice.toggled.connect(func(v: bool) -> void:
		settings["voiceover_enabled"] = v
		settings_changed.emit(settings.duplicate())
	)
	vb.add_child(_chk_voice)

	_btn_device = Button.new()
	_btn_device.text = "Controls: PC / Keyboard  (Tap to switch)"
	_btn_device.focus_mode = Control.FOCUS_NONE
	_btn_device.add_theme_font_size_override("font_size", 14)
	_btn_device.pressed.connect(func() -> void:
		var cur: String = str(settings.get("device_mode", "pc"))
		settings["device_mode"] = "mobile" if cur == "pc" else "pc"
		_sync_settings_controls()
		settings_changed.emit(settings.duplicate())
	)
	vb.add_child(_btn_device)

	var close_btn: Button = Button.new()
	close_btn.text = "SAVE & CLOSE · 保存关闭"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 15)
	close_btn.add_theme_stylebox_override("normal", _style_focus)
	close_btn.add_theme_stylebox_override("hover", _style_focus)
	close_btn.add_theme_color_override("font_color", CREAM)
	close_btn.pressed.connect(func() -> void: _toggle_settings(false))
	vb.add_child(close_btn)

	_sync_settings_controls()


func _sync_settings_controls() -> void:
	if _chk_audio == null:
		return
	_chk_audio.set_pressed_no_signal(bool(settings.get("audio_enabled", true)))
	_sld_vol.set_value_no_signal(float(settings.get("master_volume", 0.85)))
	_chk_hints.set_pressed_no_signal(bool(settings.get("show_hints", true)))
	_chk_voice.set_pressed_no_signal(bool(settings.get("voiceover_enabled", true)))
	if _btn_device != null:
		var is_mob: bool = (str(settings.get("device_mode", "pc")) == "mobile")
		_btn_device.text = "Controls: %s  (Tap to switch)" % ("Mobile / Touch" if is_mob else "PC / Keyboard")


func _toggle_settings(open_it: bool) -> void:
	_settings_open = open_it
	_settings_modal.visible = open_it
	if not open_it:
		settings_changed.emit(settings.duplicate())


func _build_letterbox_bars() -> void:
	var bar_h: float = roundf(720.0 * 0.12) # 86px top & 86px bottom!
	_top_bar = ColorRect.new()
	_top_bar.color = Color("#06070A")
	_top_bar.position = Vector2(0.0, -bar_h)
	_top_bar.size = Vector2(1280.0, bar_h)
	_top_bar.visible = false
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_bar)

	_bot_bar = ColorRect.new()
	_bot_bar.color = Color("#06070A")
	_bot_bar.position = Vector2(0.0, 720.0)
	_bot_bar.size = Vector2(1280.0, bar_h)
	_bot_bar.visible = false
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bot_bar)

	var cap_box: VBoxContainer = VBoxContainer.new()
	cap_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	cap_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cap_box.add_theme_constant_override("separation", 2)
	_bot_bar.add_child(cap_box)

	_caption_zh = Label.new()
	_caption_zh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_zh.add_theme_font_size_override("font_size", 18)
	_caption_zh.add_theme_color_override("font_color", CREAM)
	_caption_zh.visible = false
	cap_box.add_child(_caption_zh)

	_caption_en = Label.new()
	_caption_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_en.add_theme_font_size_override("font_size", 13)
	_caption_en.add_theme_color_override("font_color", Color("#D2DCE6"))
	_caption_en.visible = false
	cap_box.add_child(_caption_en)

	_skip_lbl = Label.new()
	_skip_lbl.text = "[Space / Esc] Skip"
	_skip_lbl.position = Vector2(1145.0, 56.0)
	_skip_lbl.add_theme_font_size_override("font_size", 11)
	_skip_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84, 0.60))
	_skip_lbl.visible = false
	_bot_bar.add_child(_skip_lbl)


class _LogoSpeechIcon extends Node2D:
	func _draw() -> void:
		# Hand-crafted cream speech bubble with 3 dark dots & curved bottom-left tail
		draw_circle(Vector2(0.0, 0.0), 21.0, Color("#FBF4DF"))
		draw_circle(Vector2(14.0, -1.0), 18.0, Color("#FBF4DF"))
		draw_circle(Vector2(-10.0, 1.0), 17.0, Color("#FBF4DF"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-18.0, 10.0), Vector2(-29.0, 23.0), Vector2(-6.0, 16.0)
		]), Color("#FBF4DF"))
		draw_circle(Vector2(-10.0, 0.0), 3.6, Color("#241B16"))
		draw_circle(Vector2(3.0, 0.0), 3.6, Color("#241B16"))
		draw_circle(Vector2(16.0, 0.0), 3.6, Color("#241B16"))
