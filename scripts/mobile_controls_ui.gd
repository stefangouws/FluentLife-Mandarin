extends CanvasLayer
## MobileControlsUI — PC vs. Mobile device prompt, virtual analog joystick,
## ergonomic thumb action buttons, and Intro hold-to-skip button for Fluent Life (流利生活).

signal device_selected(mode: String) # "pc" | "mobile"
signal jump_pressed
signal interact_pressed
signal dictaphone_pressed
signal phone_pressed

const CREAM: Color = Color("#FBF4DF")
const GOLD: Color = Color("#F6CE62")
const SLATE_BG: Color = Color(0.07, 0.10, 0.15, 0.92)
const BTN_BG: Color = Color(0.09, 0.13, 0.19, 0.70)
const BTN_ACTIVE: Color = Color(0.96, 0.81, 0.38, 0.92)

var device_mode: String = "" # "" | "pc" | "mobile"
var move_axis_x: float = 0.0
var is_sprinting: bool = false
var skip_held: bool = false

# Device Selector Modal
var _prompt_backdrop: ColorRect
var _prompt_card: PanelContainer

# Playing Controls Root
var _controls_root: Control
var _joy_base: _JoystickRing
var _joy_touch_id: int = -1
var _joy_mouse_down: bool = false
var _joy_center: Vector2 = Vector2(128.0, 588.0)
var _joy_radius: float = 64.0
var _joy_knob: Vector2 = Vector2.ZERO

var _btn_jump: Button
var _btn_interact: Button
var _btn_tape: Button
var _btn_phone: Button
var _interact_available: bool = false
var _tape_pulsing: bool = false
var _pulse_t: float = 0.0

# Intro Skip Button
var _intro_root: Control
var _btn_skip: Button


func _ready() -> void:
	layer = 12
	_build_device_prompt()
	_build_mobile_controls()
	_build_intro_skip()
	_refresh_visibility("start_screen", false)


func _process(delta: float) -> void:
	_pulse_t += delta
	if _btn_tape != null and _btn_tape.visible:
		if _tape_pulsing:
			var p: float = 0.5 + 0.5 * sin(_pulse_t * 4.4)
			_btn_tape.modulate = Color(1.0, lerpf(0.84, 1.0, p), lerpf(0.45, 0.95, p), 1.0)
		else:
			_btn_tape.modulate = Color.WHITE


func show_device_prompt() -> void:
	if _prompt_backdrop != null:
		_prompt_backdrop.visible = true


func hide_device_prompt() -> void:
	if _prompt_backdrop != null:
		_prompt_backdrop.visible = false


func is_prompt_open() -> bool:
	return _prompt_backdrop != null and _prompt_backdrop.visible


func set_device_mode(mode: String, emit_sig: bool = false) -> void:
	device_mode = "mobile" if mode == "mobile" else "pc"
	if device_mode == "pc":
		_reset_joystick()
		skip_held = false
	hide_device_prompt()
	if emit_sig:
		device_selected.emit(device_mode)


func set_interact_available(avail: bool, label_text: String = "TALK") -> void:
	_interact_available = avail
	if _btn_interact == null:
		return
	_btn_interact.disabled = not avail
	_btn_interact.text = label_text if avail else "ACT"
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.set_corner_radius_all(32)
	st.set_border_width_all(2)
	if avail:
		st.bg_color = Color(0.96, 0.78, 0.28, 0.92)
		st.border_color = CREAM
		_btn_interact.add_theme_color_override("font_color", Color("#111827"))
	else:
		st.bg_color = Color(0.09, 0.13, 0.19, 0.42)
		st.border_color = Color(1.0, 1.0, 1.0, 0.22)
		_btn_interact.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.50))
	_btn_interact.add_theme_stylebox_override("normal", st)
	_btn_interact.add_theme_stylebox_override("hover", st)
	_btn_interact.add_theme_stylebox_override("pressed", st)


func set_tape_pulse(active: bool) -> void:
	_tape_pulsing = active


func update_state(game_mode: String, overlay_open: bool, in_dialogue: bool) -> void:
	_refresh_visibility(game_mode, overlay_open or in_dialogue)


func _refresh_visibility(game_mode: String, blocked: bool) -> void:
	var is_mobile: bool = (device_mode == "mobile")
	var show_play: bool = is_mobile and game_mode == "playing" and not blocked and not is_prompt_open()
	var show_intro: bool = is_mobile and game_mode == "intro" and not is_prompt_open()
	if _controls_root != null:
		_controls_root.visible = show_play
	if _intro_root != null:
		_intro_root.visible = show_intro
	if not show_play:
		_reset_joystick()
	if not show_intro:
		skip_held = false


func _reset_joystick() -> void:
	_joy_touch_id = -1
	_joy_mouse_down = false
	_joy_knob = Vector2.ZERO
	move_axis_x = 0.0
	is_sprinting = false
	if _joy_base != null:
		_joy_base.knob_offset = Vector2.ZERO
		_joy_base.queue_redraw()


func _update_joystick_from_pos(screen_pos: Vector2) -> void:
	var diff: Vector2 = screen_pos - _joy_center
	var dist: float = diff.length()
	if dist > _joy_radius:
		diff = diff.normalized() * _joy_radius
	_joy_knob = diff
	var norm_x: float = diff.x / _joy_radius
	move_axis_x = 0.0 if absf(norm_x) < 0.12 else clampf(norm_x, -1.0, 1.0)
	is_sprinting = absf(move_axis_x) > 0.78
	if _joy_base != null:
		_joy_base.knob_offset = _joy_knob
		_joy_base.queue_redraw()


func _input(event: InputEvent) -> void:
	if _controls_root == null or not _controls_root.visible:
		return

	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event
		if te.pressed:
			if _joy_touch_id == -1 and te.position.distance_to(_joy_center) <= _joy_radius * 1.95:
				_joy_touch_id = te.index
				_update_joystick_from_pos(te.position)
		else:
			if te.index == _joy_touch_id:
				_reset_joystick()
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event
		if de.index == _joy_touch_id:
			_update_joystick_from_pos(de.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mb.position.distance_to(_joy_center) <= _joy_radius * 1.65:
				_joy_mouse_down = true
				_update_joystick_from_pos(mb.position)
			elif not mb.pressed and _joy_mouse_down:
				_reset_joystick()
	elif event is InputEventMouseMotion and _joy_mouse_down:
		_update_joystick_from_pos((event as InputEventMouseMotion).position)


func _build_device_prompt() -> void:
	_prompt_backdrop = ColorRect.new()
	_prompt_backdrop.name = "DevicePromptBackdrop"
	_prompt_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prompt_backdrop.color = Color(0.03, 0.05, 0.09, 0.78)
	add_child(_prompt_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prompt_backdrop.add_child(center)

	_prompt_card = PanelContainer.new()
	var card_st: StyleBoxFlat = StyleBoxFlat.new()
	card_st.bg_color = SLATE_BG
	card_st.border_color = Color(0.96, 0.81, 0.38, 0.75)
	card_st.set_border_width_all(2)
	card_st.set_corner_radius_all(18)
	card_st.content_margin_left = 36
	card_st.content_margin_right = 36
	card_st.content_margin_top = 28
	card_st.content_margin_bottom = 28
	_prompt_card.add_theme_stylebox_override("panel", card_st)
	center.add_child(_prompt_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_prompt_card.add_child(vb)

	var title: Label = Label.new()
	title.text = "How are you playing?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", CREAM)
	vb.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Choose your controls — you can switch anytime in Settings"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color("#CBD5E1"))
	vb.add_child(sub)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)

	var pc_btn: Button = _make_device_card("PC / Keyboard", "A / D · Space · E · R · Tab")
	pc_btn.name = "SelectPCButton"
	pc_btn.pressed.connect(func() -> void: set_device_mode("pc", true))
	row.add_child(pc_btn)

	var mob_btn: Button = _make_device_card("Mobile / Touch", "Joystick · Jump · Talk · Tape")
	mob_btn.name = "SelectMobileButton"
	mob_btn.pressed.connect(func() -> void: set_device_mode("mobile", true))
	row.add_child(mob_btn)


func _make_device_card(heading: String, detail: String) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(236.0, 96.0)
	btn.text = "%s\n%s" % [heading, detail]
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", CREAM)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.19, 0.27, 0.96)
	st.border_color = Color(0.96, 0.81, 0.38, 0.55)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	var hover: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.20, 0.27, 0.38, 0.98)
	hover.border_color = GOLD
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn


func _make_round_btn(label: String, pos: Vector2, sz: Vector2, font_sz: int, corner_r: int, bg_col: Color = BTN_BG) -> Button:
	var b: Button = Button.new()
	b.text = label
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", CREAM)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = Color(0.96, 0.81, 0.38, 0.58)
	st.set_border_width_all(2)
	st.set_corner_radius_all(corner_r)
	var pr: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	pr.bg_color = BTN_ACTIVE
	pr.border_color = CREAM
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_color_override("font_pressed_color", Color("#111827"))
	return b


func _build_mobile_controls() -> void:
	_controls_root = Control.new()
	_controls_root.name = "MobileControlsRoot"
	_controls_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_controls_root)

	# Bottom-Left Analog Joystick
	_joy_base = _JoystickRing.new()
	_joy_base.name = "VirtualJoystick"
	_joy_base.position = _joy_center
	_joy_base.radius = _joy_radius
	_controls_root.add_child(_joy_base)

	var joy_hint: Label = Label.new()
	joy_hint.text = "MOVE"
	joy_hint.position = Vector2(_joy_center.x - 28.0, _joy_center.y + _joy_radius + 8.0)
	joy_hint.add_theme_font_size_override("font_size", 11)
	joy_hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.65))
	_controls_root.add_child(joy_hint)

	# Bottom-Right Thumb Cluster (large ergonomic touch targets for 1280×720)
	_btn_jump = _make_round_btn("JUMP", Vector2(1152.0, 560.0), Vector2(92.0, 92.0), 17, 46)
	_btn_jump.name = "MobileJumpBtn"
	_btn_jump.button_down.connect(func() -> void: jump_pressed.emit())
	_controls_root.add_child(_btn_jump)

	_btn_interact = _make_round_btn("ACT", Vector2(1038.0, 574.0), Vector2(92.0, 76.0), 15, 38)
	_btn_interact.name = "MobileInteractBtn"
	_btn_interact.pressed.connect(func() -> void:
		if _interact_available:
			interact_pressed.emit()
	)
	_controls_root.add_child(_btn_interact)
	set_interact_available(false)

	_btn_tape = _make_round_btn("TAPE", Vector2(1056.0, 492.0), Vector2(82.0, 52.0), 13, 18, Color(0.14, 0.12, 0.18, 0.78))
	_btn_tape.name = "MobileTapeBtn"
	_btn_tape.pressed.connect(func() -> void: dictaphone_pressed.emit())
	_controls_root.add_child(_btn_tape)

	_btn_phone = _make_round_btn("PHONE", Vector2(1154.0, 492.0), Vector2(88.0, 52.0), 13, 18, Color(0.10, 0.16, 0.24, 0.78))
	_btn_phone.name = "MobilePhoneBtn"
	_btn_phone.pressed.connect(func() -> void: phone_pressed.emit())
	_controls_root.add_child(_btn_phone)


func _build_intro_skip() -> void:
	_intro_root = Control.new()
	_intro_root.name = "MobileIntroSkipRoot"
	_intro_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro_root)

	_btn_skip = _make_round_btn("HOLD\nSKIP", Vector2(1140.0, 616.0), Vector2(108.0, 72.0), 13, 20, Color(0.08, 0.10, 0.16, 0.80))
	_btn_skip.name = "MobileSkipBtn"
	_btn_skip.button_down.connect(func() -> void: skip_held = true)
	_btn_skip.button_up.connect(func() -> void: skip_held = false)
	_intro_root.add_child(_btn_skip)


class _JoystickRing extends Node2D:
	var radius: float = 64.0
	var knob_offset: Vector2 = Vector2.ZERO

	func _draw() -> void:
		# Outer soft ring
		draw_circle(Vector2.ZERO, radius, Color(0.08, 0.12, 0.18, 0.52))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.96, 0.81, 0.38, 0.62), 2.5, true)
		# Left/Right chevron hints
		draw_line(Vector2(-radius + 14.0, 0.0), Vector2(-radius + 22.0, -7.0), Color(1, 1, 1, 0.45), 2.0, true)
		draw_line(Vector2(-radius + 14.0, 0.0), Vector2(-radius + 22.0, 7.0), Color(1, 1, 1, 0.45), 2.0, true)
		draw_line(Vector2(radius - 14.0, 0.0), Vector2(radius - 22.0, -7.0), Color(1, 1, 1, 0.45), 2.0, true)
		draw_line(Vector2(radius - 14.0, 0.0), Vector2(radius - 22.0, 7.0), Color(1, 1, 1, 0.45), 2.0, true)
		# Inner thumbstick knob
		draw_circle(knob_offset, 26.0, Color(0.96, 0.81, 0.38, 0.85))
		draw_arc(knob_offset, 26.0, 0.0, TAU, 32, Color("#FBF4DF"), 2.0, true)
