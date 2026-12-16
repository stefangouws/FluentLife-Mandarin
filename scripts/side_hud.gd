extends CanvasLayer
## Cozy Persona / Life-Sim HUD for Fluent Life 2D Side-Scroller:
## Clock + 1x/3x speed + Location + RMB Wallet + Energy + Mandarin Objectives + Phone Vocab + Fade curtain.

signal speed_toggled
signal phone_toggled
signal dictaphone_open_requested
signal sms_leads_logged
signal callback_sms_answered
signal prompt_activated
signal drink_ordered(hanzi: String, pinyin: String, en_name: String)

const PhoneUI = preload("res://scripts/phone_ui.gd")

const GOLD: Color = Color("#F5C451")
const CYAN: Color = Color("#4FD1E8")

var _clock_lbl: Label
var _speed_btn: Button
var _loc_lbl: Label
var _money_lbl: Label
var _energy_bar: ProgressBar
var _energy_lbl: Label
var _held_pill: PanelContainer
var _held_lbl: Label
var _dictaphone_btn: Button
var _phone_btn: Button
var _dict_pulse_active: bool = true
var _pulse_t: float = 0.0
var _obj_labels: Dictionary = {}
var _prompt_center: CenterContainer
var _prompt_pill: PanelContainer
var _prompt_lbl: Label
var _toast_pill: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _fade_rect: ColorRect
var _phone_ui: Control

var _top_left_pill: PanelContainer
var _top_right_pill: PanelContainer
var _obj_panel: PanelContainer


func _ready() -> void:
	layer = 4
	_build_top_bar()
	_build_objectives_card()
	_build_prompt_and_toast()

	_phone_ui = PhoneUI.new()
	_phone_ui.drink_ordered.connect(func(h: String, p: String, en: String) -> void:
		drink_ordered.emit(h, p, en)
	)
	_phone_ui.phone_closed.connect(func() -> void: toggle_phone(false))
	_phone_ui.dictaphone_open_requested.connect(func() -> void: dictaphone_open_requested.emit())
	_phone_ui.sms_leads_logged.connect(func() -> void: sms_leads_logged.emit())
	_phone_ui.callback_sms_answered.connect(func() -> void: callback_sms_answered.emit())
	add_child(_phone_ui)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.05, 0.09, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)


func _process(delta: float) -> void:
	_pulse_t += delta
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_pill.visible = false
	if _dictaphone_btn != null:
		if _dict_pulse_active:
			var p: float = 0.5 + 0.5 * sin(_pulse_t * 4.4)
			_dictaphone_btn.modulate = Color(1.0, lerpf(0.86, 1.0, p), lerpf(0.55, 0.92, p), 1.0)
			_dictaphone_btn.scale = Vector2.ONE * lerpf(1.0, 1.05, p)
		else:
			_dictaphone_btn.modulate = Color.WHITE
			_dictaphone_btn.scale = Vector2.ONE


func set_dictaphone_pulse(active: bool, badge_label: String = "") -> void:
	_dict_pulse_active = active
	if _dictaphone_btn != null:
		if not badge_label.is_empty():
			_dictaphone_btn.text = "[R] %s" % badge_label
		else:
			_dictaphone_btn.text = "[R] Tape"


func is_mouse_over_ui() -> bool:
	var mp: Vector2 = get_viewport().get_mouse_position()
	for c: Control in [_top_left_pill, _top_right_pill, _obj_panel, _phone_ui]:
		if c != null and c.visible and c.get_global_rect().has_point(mp):
			return true
	return false


func set_clock(text: String) -> void:
	if _clock_lbl != null:
		_clock_lbl.text = text


func set_speed(mult: float) -> void:
	if _speed_btn != null:
		_speed_btn.text = "3×" if mult > 1.5 else "1×"


func set_location(title_zh: String, title_en: String) -> void:
	if _loc_lbl != null:
		_loc_lbl.text = title_en if not title_en.is_empty() else title_zh


func set_money(rmb: int) -> void:
	if _money_lbl != null:
		_money_lbl.text = "¥%d" % rmb


func set_energy(val: float) -> void:
	var clamped: float = clampf(val, 0.0, 100.0)
	if _energy_bar != null:
		_energy_bar.value = clamped
	if _energy_lbl != null:
		_energy_lbl.text = "Energy %d%%" % int(roundf(clamped))


func set_held_item(item_name: String) -> void:
	if _held_pill == null:
		return
	if item_name.is_empty():
		_held_pill.visible = false
		return
	var map: Dictionary = {
		"uncooked_rice": "Holding: Uncooked Rice",
		"cooked_rice": "Holding: Steamed Rice",
		"coffee": "Holding: Coffee",
		"milk_tea": "Holding: Milk Tea",
		"snack": "Holding: Cold Drink",
	}
	_held_lbl.text = str(map.get(item_name, "Holding: %s" % item_name))
	_held_pill.visible = true


func set_objective_done(obj_id: String, done: bool) -> void:
	if not _obj_labels.has(obj_id):
		return
	var entry: Dictionary = _obj_labels[obj_id]
	var lbl: Label = entry["label"]
	var raw_txt: String = str(entry["text"])
	if done:
		lbl.text = "✓  " + raw_txt
		lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	else:
		lbl.text = "○  " + raw_txt
		lbl.add_theme_color_override("font_color", Color("#E2E8F0"))


func show_prompt(txt: String) -> void:
	if txt.is_empty():
		_prompt_pill.visible = false
	else:
		_prompt_lbl.text = txt
		_prompt_pill.visible = true


func set_dialogue_open(is_open: bool) -> void:
	if _prompt_center == null:
		return
	var vp_h: float = get_viewport().get_visible_rect().size.y
	if is_open:
		var reserve_px: float = vp_h * 0.33
		_prompt_center.offset_top = -reserve_px - 52.0
		_prompt_center.offset_bottom = -reserve_px - 10.0
	else:
		_prompt_center.offset_top = -62.0
		_prompt_center.offset_bottom = -20.0


func show_toast(txt: String, duration: float = 3.2) -> void:
	_toast_lbl.text = txt
	_toast_pill.visible = true
	_toast_timer = duration


func play_slide_in() -> void:
	visible = true
	var targets: Array[Control] = []
	for c: Control in [_top_left_pill, _top_right_pill, _obj_panel]:
		if c != null:
			targets.append(c)
	for c: Control in targets:
		var orig_y: float = c.position.y
		c.modulate.a = 0.0
		c.position.y = orig_y - 26.0
		var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position:y", orig_y, 0.70)
		tw.tween_property(c, "modulate:a", 1.0, 0.65)


func set_language_manager(mgr: Node) -> void:
	if _phone_ui != null and _phone_ui.has_method("set_language_manager"):
		_phone_ui.call("set_language_manager", mgr)


func open_phone_tab(tab_id: String) -> void:
	if _phone_ui == null:
		return
	_phone_ui.visible = true
	if _phone_ui.has_method("open_tab"):
		_phone_ui.call("open_tab", tab_id)


func set_active_case_objective(txt: String) -> void:
	if _obj_labels.has("case_01_step"):
		var lbl: Label = _obj_labels["case_01_step"]["label"]
		lbl.text = "▸ " + txt
		lbl.add_theme_color_override("font_color", GOLD)


func unlock_vocab_word(item_id: String, hanzi: String, pinyin: String, en_name: String) -> void:
	if _phone_ui != null:
		_phone_ui.unlock_word(item_id, hanzi, pinyin, en_name)


func toggle_phone(force_state: Variant = null) -> void:
	if _phone_ui == null:
		return
	if force_state == null:
		_phone_ui.visible = not _phone_ui.visible
	else:
		_phone_ui.visible = bool(force_state)
	phone_toggled.emit()


func play_fade_transition(on_midpoint: Callable) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.22)
	tw.tween_callback(on_midpoint)
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.24)


func _glass_style(border_col: Color = Color(CYAN, 0.55), radius: int = 16) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.10, 0.16, 0.84)
	st.set_corner_radius_all(radius)
	st.set_border_width_all(1)
	st.border_color = border_col
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	st.shadow_size = 10
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st


func _build_top_bar() -> void:
	_top_left_pill = PanelContainer.new()
	_top_left_pill.position = Vector2(18, 16)
	_top_left_pill.add_theme_stylebox_override("panel", _glass_style())
	add_child(_top_left_pill)

	var lbox: HBoxContainer = HBoxContainer.new()
	lbox.add_theme_constant_override("separation", 12)
	_top_left_pill.add_child(lbox)

	_clock_lbl = Label.new()
	_clock_lbl.text = "FRI 08:00"
	_clock_lbl.add_theme_font_size_override("font_size", 15)
	_clock_lbl.add_theme_color_override("font_color", GOLD)
	lbox.add_child(_clock_lbl)

	_speed_btn = _make_btn("1×")
	_speed_btn.pressed.connect(func() -> void: speed_toggled.emit())
	lbox.add_child(_speed_btn)

	_loc_lbl = Label.new()
	_loc_lbl.text = "阳光公寓 · Studio Apartment"
	_loc_lbl.add_theme_font_size_override("font_size", 14)
	_loc_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	lbox.add_child(_loc_lbl)

	_top_right_pill = PanelContainer.new()
	_top_right_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_top_right_pill.offset_left = -565
	_top_right_pill.offset_right = -18
	_top_right_pill.offset_top = 16
	_top_right_pill.offset_bottom = 64
	_top_right_pill.add_theme_stylebox_override("panel", _glass_style())
	add_child(_top_right_pill)

	var rbox: HBoxContainer = HBoxContainer.new()
	rbox.add_theme_constant_override("separation", 12)
	_top_right_pill.add_child(rbox)

	_money_lbl = Label.new()
	_money_lbl.text = "¥120"
	_money_lbl.add_theme_font_size_override("font_size", 15)
	_money_lbl.add_theme_color_override("font_color", GOLD)
	rbox.add_child(_money_lbl)

	var ebox: VBoxContainer = VBoxContainer.new()
	ebox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ebox.add_theme_constant_override("separation", 2)
	rbox.add_child(ebox)

	_energy_lbl = Label.new()
	_energy_lbl.text = "Energy 85%"
	_energy_lbl.add_theme_font_size_override("font_size", 11)
	_energy_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	ebox.add_child(_energy_lbl)

	_energy_bar = ProgressBar.new()
	_energy_bar.min_value = 0.0
	_energy_bar.max_value = 100.0
	_energy_bar.value = 85.0
	_energy_bar.show_percentage = false
	_energy_bar.custom_minimum_size = Vector2(110, 10)
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	bg_sb.set_corner_radius_all(5)
	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = Color("#34D399")
	fill_sb.set_corner_radius_all(5)
	_energy_bar.add_theme_stylebox_override("background", bg_sb)
	_energy_bar.add_theme_stylebox_override("fill", fill_sb)
	ebox.add_child(_energy_bar)

	_dictaphone_btn = _make_btn("[R] Tape", Color("#2B354B"))
	_dictaphone_btn.pivot_offset = Vector2(46.0, 14.0)
	if ResourceLoader.exists("res://assets/case_01/prop_handheld_dictaphone.svg"):
		_dictaphone_btn.icon = load("res://assets/case_01/prop_handheld_dictaphone.svg")
		_dictaphone_btn.expand_icon = true
	_dictaphone_btn.pressed.connect(func() -> void: dictaphone_open_requested.emit())
	rbox.add_child(_dictaphone_btn)

	_phone_btn = _make_btn("[Tab] Casebook")
	_phone_btn.pressed.connect(func() -> void: toggle_phone())
	rbox.add_child(_phone_btn)

	_held_pill = PanelContainer.new()
	_held_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_held_pill.offset_left = -280
	_held_pill.offset_right = -18
	_held_pill.offset_top = 72
	_held_pill.offset_bottom = 108
	_held_pill.add_theme_stylebox_override("panel", _glass_style(Color(GOLD, 0.7), 12))
	_held_pill.visible = false
	add_child(_held_pill)
	_held_lbl = Label.new()
	_held_lbl.add_theme_font_size_override("font_size", 13)
	_held_lbl.add_theme_color_override("font_color", Color("#FEF3C7"))
	_held_pill.add_child(_held_lbl)


func _build_objectives_card() -> void:
	_obj_panel = PanelContainer.new()
	_obj_panel.position = Vector2(18, 72)
	_obj_panel.add_theme_stylebox_override("panel", _glass_style(Color(GOLD, 0.45), 14))
	add_child(_obj_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_obj_panel.add_child(vbox)

	var hdr: Label = Label.new()
	hdr.text = "CASE #01 · THE WATCHMAKER'S LOCKED BOX (54 WORDS · DAYS 1–4)"
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", GOLD)
	vbox.add_child(hdr)

	var goals: Array = [
		["case_01_step", "Open Handheld Dictaphone [R] & listen to Old Zhou's 1-2-3 tape"],
		["beat1_dictaphone", "Beat 1: Decode knocks & One, Two, Three (一、二、三)"],
		["beat2_greet", "Beat 2: Greet Auntie Wang casually (嗨 / 拜拜)"],
		["beat3_yesno", "Beat 3: Confirm clues over tea (是 / 不是)"],
		["beat4_mahjong", "Beat 4: Count tiles 1–5 at Mahjong Park Table"],
		["case_01_solved", "Beat 5: Crack Cainiao locker code #52143"],
	]
	for g: Array in goals:
		var lbl: Label = Label.new()
		lbl.text = "○  " + str(g[1])
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
		vbox.add_child(lbl)
		_obj_labels[str(g[0])] = {"label": lbl, "text": str(g[1])}


func _build_prompt_and_toast() -> void:
	_prompt_center = CenterContainer.new()
	_prompt_center.anchor_left = 0.0
	_prompt_center.anchor_right = 1.0
	_prompt_center.anchor_top = 1.0
	_prompt_center.anchor_bottom = 1.0
	_prompt_center.offset_top = -62.0
	_prompt_center.offset_bottom = -20.0
	_prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_center)

	_prompt_pill = PanelContainer.new()
	_prompt_pill.add_theme_stylebox_override("panel", _glass_style(Color(CYAN, 0.8), 14))
	_prompt_pill.visible = false
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	_prompt_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_prompt_pill.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			prompt_activated.emit()
	)
	_prompt_center.add_child(_prompt_pill)

	_prompt_lbl = Label.new()
	_prompt_lbl.add_theme_font_size_override("font_size", 14)
	_prompt_lbl.add_theme_color_override("font_color", Color.WHITE)
	_prompt_pill.add_child(_prompt_lbl)

	var toast_center: CenterContainer = CenterContainer.new()
	toast_center.anchor_left = 0.0
	toast_center.anchor_right = 1.0
	toast_center.anchor_top = 0.0
	toast_center.anchor_bottom = 0.0
	toast_center.offset_top = 74.0
	toast_center.offset_bottom = 114.0
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_center)

	_toast_pill = PanelContainer.new()
	_toast_pill.add_theme_stylebox_override("panel", _glass_style(Color(GOLD, 0.8), 14))
	_toast_pill.visible = false
	toast_center.add_child(_toast_pill)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.add_theme_color_override("font_color", Color("#FEF3C7"))
	_toast_pill.add_child(_toast_lbl)


func _make_btn(txt: String, bg: Color = Color(1.0, 1.0, 1.0, 0.12)) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color("#F8FAFC"))
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(1)
	sb.border_color = Color(CYAN, 0.5)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	return b
