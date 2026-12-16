extends Node2D
## Polished Night-in-the-Woods pitch-black speech bubble with smooth curved Bézier tail,
## pixel-tight auto-sizing (never stretches vertically!), speaker name header,
## viewport clamping, and automatic side-by-side anti-overlap positioning.

signal choice_picked(index: int)
signal planning_hint_requested
signal voice_replay_requested

const BUBBLE_BG: Color = Color("#0D1017")
const BUBBLE_BORDER: Color = Color(0.96, 0.81, 0.38, 0.22)
const CHOICE_BG: Color = Color(1.0, 1.0, 1.0, 0.05)
const CHOICE_HOVER: Color = Color("#1F2636")
const GOLD: Color = Color("#F6CE62")
const PINYIN_COL: Color = Color("#B8C4D4")
const EN_COL: Color = Color("#E8EEF5")

const MAX_LINE_W: float = 330.0
const MAX_CHOICE_W: float = 370.0
const MIN_BUBBLE_W: float = 190.0
const HUD_SAFE_TOP: float = 86.0

var _speaker_anchor: Vector2 = Vector2.ZERO
var _bubble_rect: Rect2 = Rect2()
var _panel: PanelContainer
var _vbox: VBoxContainer
var _hdr_row: HBoxContainer
var _lbl_speaker: Label
var _lbl_wave: Label
var _replay_btn: Button
var _voice_playing: bool = false
var _wave_t: float = 0.0
var _lbl_rich: RichTextLabel
var _lbl_zh: Label
var _lbl_py: Label
var _lbl_en: Label
var _choices_box: VBoxContainer
var _plan_btn: Button
var _lbl_hint: Label
var _choice_btns: Array[Button] = []

var _auto_hide_timer: float = 0.0
var _is_showing: bool = false
var _is_choice_mode: bool = false
var _side_bias: int = 0 # -1 = shift left, 0 = centered, +1 = shift right
var _avoid_rect: Rect2 = Rect2()
var _viewport_bounds: Rect2 = Rect2(0.0, 0.0, 1280.0, 720.0)
var _tail_base_x: float = 0.0
var _active_tween: Tween = null


func _ready() -> void:
	z_index = 60
	_build_ui()
	visible = false


func set_voice_playing(playing: bool) -> void:
	_voice_playing = playing
	if _lbl_wave != null:
		_lbl_wave.visible = playing or (_replay_btn != null and _replay_btn.visible)


func _process(delta: float) -> void:
	if _auto_hide_timer > 0.0:
		_auto_hide_timer -= delta
		if _auto_hide_timer <= 0.0:
			hide_bubble()
	if _voice_playing and _lbl_wave != null and visible:
		_wave_t += delta * 10.0
		var bars: Array[String] = ["▁▃▅", "▃▅▇", "▅▇▃", "▇▃▁"]
		_lbl_wave.text = bars[int(_wave_t) % bars.size()]
	elif _lbl_wave != null:
		_lbl_wave.text = "▁▁▁"


func get_bubble_rect() -> Rect2:
	return _bubble_rect if _is_showing else Rect2()


func show_line(
	anchor_world: Vector2,
	zh: String,
	py: String,
	en: String = "",
	duration: float = 0.0,
	speaker_tag: String = "",
	side_bias: int = 0,
	view_bounds: Rect2 = Rect2(),
	avoid_rect: Rect2 = Rect2(),
	show_voice_btn: bool = true
) -> void:
	_speaker_anchor = anchor_world
	_auto_hide_timer = duration
	_side_bias = side_bias
	_avoid_rect = avoid_rect
	_viewport_bounds = view_bounds if view_bounds.size.x > 10.0 else _get_camera_view_rect()
	_is_showing = true
	_is_choice_mode = false
	visible = true

	_hdr_row.visible = not speaker_tag.is_empty() or show_voice_btn
	_replay_btn.visible = show_voice_btn
	_lbl_wave.visible = show_voice_btn and _voice_playing
	_lbl_speaker.text = speaker_tag
	_lbl_speaker.visible = not speaker_tag.is_empty()
	_lbl_rich.visible = false
	_lbl_zh.text = zh
	_lbl_zh.visible = not zh.is_empty()
	_lbl_py.text = py
	_lbl_py.visible = not py.is_empty()
	_lbl_en.text = en
	_lbl_en.visible = not en.is_empty()
	_choices_box.visible = false
	_plan_btn.visible = false
	_lbl_hint.visible = false

	# Measure exact natural width before deciding whether any label needs wrapping
	var max_natural_w: float = 160.0
	for lbl: Label in [_lbl_speaker, _lbl_zh, _lbl_py, _lbl_en]:
		if lbl.visible:
			var f: Font = lbl.get_theme_font("font")
			var fs: int = lbl.get_theme_font_size("font_size")
			var w: float = f.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x if f != null else float(lbl.text.length() * fs)
			max_natural_w = maxf(max_natural_w, w + 4.0)

	var inner_w: float = clampf(max_natural_w, MIN_BUBBLE_W - 36.0, MAX_LINE_W)
	for lbl: Label in [_lbl_speaker, _lbl_zh, _lbl_py, _lbl_en]:
		var f: Font = lbl.get_theme_font("font")
		var fs: int = lbl.get_theme_font_size("font_size")
		var sw: float = f.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x if f != null else 0.0
		if sw > inner_w:
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.custom_minimum_size = Vector2(inner_w, 0.0)
		else:
			lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
			lbl.custom_minimum_size = Vector2.ZERO

	_layout_and_animate(inner_w + 36.0)


func show_rich_line(
	anchor_world: Vector2,
	bbcode_text: String,
	speaker_tag: String = "",
	duration: float = 0.0,
	side_bias: int = 0,
	view_bounds: Rect2 = Rect2(),
	avoid_rect: Rect2 = Rect2(),
	show_voice_btn: bool = true
) -> void:
	_speaker_anchor = anchor_world
	_auto_hide_timer = duration
	_side_bias = side_bias
	_avoid_rect = avoid_rect
	_viewport_bounds = view_bounds if view_bounds.size.x > 10.0 else _get_camera_view_rect()
	_is_showing = true
	_is_choice_mode = false
	visible = true

	_hdr_row.visible = not speaker_tag.is_empty() or show_voice_btn
	_replay_btn.visible = show_voice_btn
	_lbl_wave.visible = show_voice_btn and _voice_playing
	_lbl_speaker.text = speaker_tag
	_lbl_speaker.visible = not speaker_tag.is_empty()
	_lbl_zh.visible = false
	_lbl_py.visible = false
	_lbl_en.visible = false
	_choices_box.visible = false
	_plan_btn.visible = false
	_lbl_hint.visible = false

	_lbl_rich.visible = true
	_lbl_rich.text = "[center]" + bbcode_text + "[/center]"
	var inner_w: float = MAX_LINE_W
	_lbl_rich.custom_minimum_size = Vector2(inner_w, 0.0)
	_layout_and_animate(inner_w + 36.0)


func show_choices(
	anchor_world: Vector2,
	choices: Array,
	side_bias: int = 0,
	view_bounds: Rect2 = Rect2(),
	avoid_rect: Rect2 = Rect2(),
	show_planning_btn: bool = false
) -> void:
	_speaker_anchor = anchor_world
	_auto_hide_timer = 0.0
	_side_bias = side_bias
	_avoid_rect = avoid_rect
	_viewport_bounds = view_bounds if view_bounds.size.x > 10.0 else _get_camera_view_rect()
	_is_showing = true
	_is_choice_mode = true
	visible = true

	_hdr_row.visible = false
	_replay_btn.visible = false
	_lbl_wave.visible = false
	_lbl_speaker.visible = false
	_lbl_rich.visible = false
	_lbl_zh.visible = false
	_lbl_py.visible = false
	_lbl_en.visible = false
	_choices_box.visible = true
	_plan_btn.visible = show_planning_btn
	_lbl_hint.visible = true

	var max_btn_w: float = 250.0
	for i: int in range(_choice_btns.size()):
		var btn: Button = _choice_btns[i]
		if i < choices.size():
			var ch: Dictionary = choices[i]
			var custom_lbl: String = str(ch.get("label", ""))
			var l1: String = ""
			var en: String = str(ch.get("en", ""))
			if not custom_lbl.is_empty():
				l1 = "[%d]  %s" % [i + 1, custom_lbl]
				btn.text = l1
			else:
				var hanzi: String = str(ch.get("hanzi", ""))
				var py: String = str(ch.get("pinyin", ""))
				l1 = "[%d]  %s" % [i + 1, hanzi]
				if not py.is_empty():
					l1 += "  (%s)" % py
				btn.text = "%s\n      %s" % [l1, en] if not en.is_empty() else l1
			btn.visible = true
			var f: Font = btn.get_theme_font("font")
			var fs: int = btn.get_theme_font_size("font_size")
			if f != null:
				var w1: float = f.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
				var w2: float = f.get_string_size("      " + en, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x if custom_lbl.is_empty() else 0.0
				max_btn_w = maxf(max_btn_w, maxf(w1, w2) + 28.0)
		else:
			btn.visible = false

	var target_inner: float = clampf(max_btn_w, 250.0, MAX_CHOICE_W)
	for btn: Button in _choice_btns:
		btn.custom_minimum_size = Vector2(target_inner, 0.0)

	_layout_and_animate(target_inner + 34.0)


func hide_bubble() -> void:
	_is_showing = false
	_auto_hide_timer = 0.0
	visible = false
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()


func is_mouse_over() -> bool:
	if not visible or _panel == null:
		return false
	return _panel.get_global_rect().has_point(get_global_mouse_position())


func _layout_and_animate(target_w: float) -> void:
	_panel.custom_minimum_size = Vector2(target_w, 0.0)
	_panel.size = Vector2(target_w, 0.0)
	_panel.reset_size()
	_position_panel_cleanly(target_w)
	# Re-verify once Godot completes its deferred label wrap pass (prevents any tall void!)
	call_deferred("_post_layout_snap", target_w)

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_panel.scale = Vector2(0.88, 0.88)
	_active_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(_panel, "scale", Vector2.ONE, 0.18)
	queue_redraw()


func _post_layout_snap(target_w: float) -> void:
	if not _is_showing or not is_instance_valid(_panel):
		return
	_panel.size = Vector2(target_w, 0.0)
	_panel.reset_size()
	_position_panel_cleanly(target_w)
	queue_redraw()


func _position_panel_cleanly(target_w: float) -> void:
	var min_sz: Vector2 = _panel.get_combined_minimum_size()
	var sz: Vector2 = Vector2(maxf(target_w, min_sz.x), min_sz.y)
	_panel.size = sz

	var cam_left: float = _viewport_bounds.position.x
	var cam_right: float = _viewport_bounds.position.x + _viewport_bounds.size.x
	var min_x: float = cam_left + 16.0
	var max_x: float = maxf(min_x, cam_right - sz.x - 16.0)

	# Side-biased horizontal placement so NPC & Player bubbles open away from each other!
	var bx: float = _speaker_anchor.x - sz.x * 0.5
	if _side_bias < 0:
		bx = _speaker_anchor.x - sz.x + 42.0
	elif _side_bias > 0:
		bx = _speaker_anchor.x - 42.0

	# Always sit strictly ABOVE the speaker's head so characters are NEVER covered!
	var clearance_y: float = 34.0 if _is_choice_mode else 44.0
	var by: float = _speaker_anchor.y - sz.y - clearance_y

	# Resolve any overlap with the sibling bubble (e.g. NPC line vs Player choices)
	if _avoid_rect.size.x > 1.0 and _avoid_rect.size.y > 1.0:
		var cand: Rect2 = Rect2(Vector2(bx, by), sz)
		var pad_avoid: Rect2 = _avoid_rect.grow(14.0)
		if cand.intersects(pad_avoid):
			if _side_bias <= 0:
				var try_left: float = _avoid_rect.position.x - sz.x - 18.0
				if try_left >= min_x:
					bx = try_left
				else:
					var try_right: float = _avoid_rect.end.x + 18.0
					if try_right <= max_x:
						bx = try_right
					else:
						# Last resort: stack cleanly ABOVE the other bubble (still above both characters!)
						by = minf(by, _avoid_rect.position.y - sz.y - 14.0)
			else:
				var try_right: float = _avoid_rect.end.x + 18.0
				if try_right <= max_x:
					bx = try_right
				else:
					var try_left: float = _avoid_rect.position.x - sz.x - 18.0
					if try_left >= min_x:
						bx = try_left
					else:
						by = minf(by, _avoid_rect.position.y - sz.y - 14.0)

	bx = clampf(bx, min_x, max_x)
	by = maxf(HUD_SAFE_TOP, by)
	# Never dip below speaker's head if viewport is super tight
	if by + sz.y > _speaker_anchor.y - 14.0:
		by = maxf(HUD_SAFE_TOP, _speaker_anchor.y - sz.y - 14.0)

	_panel.position = Vector2(bx, by)
	_panel.pivot_offset = Vector2(sz.x * 0.5, sz.y)
	_bubble_rect = Rect2(Vector2(bx, by), sz)
	_tail_base_x = clampf(_speaker_anchor.x, bx + 28.0, bx + sz.x - 28.0)


func _get_camera_view_rect() -> Rect2:
	var vp: Viewport = get_viewport()
	var vsize: Vector2 = vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var cam: Camera2D = vp.get_camera_2d() if vp != null else null
	if cam != null:
		var center: Vector2 = cam.get_screen_center_position()
		return Rect2(center - vsize * 0.5, vsize)
	return Rect2(Vector2.ZERO, vsize)


func _draw() -> void:
	if not _is_showing or _bubble_rect.size.x <= 1.0:
		return
	# Smooth curved quadratic Bézier NitW pointer tail curving gracefully to the speaker's head!
	var base_y: float = _bubble_rect.position.y + _bubble_rect.size.y - 2.0
	var tip: Vector2 = Vector2(_speaker_anchor.x, _speaker_anchor.y - 4.0)
	if tip.y <= base_y + 4.0:
		return

	# Build a tapered ribbon along a single center quadratic Bézier curve so left/right edges never cross!
	var base: Vector2 = Vector2(_tail_base_x, base_y)
	var bend_dir: float = -10.0 if tip.x >= _tail_base_x else 10.0
	var ctrl: Vector2 = Vector2(lerpf(base.x, tip.x, 0.48) + bend_dir * 0.55, lerpf(base_y, tip.y, 0.56))
	var left_pts: PackedVector2Array = PackedVector2Array()
	var right_pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 8
	var max_half_w: float = minf(10.0, (tip - base).length() * 0.35)
	for i: int in range(steps):
		var t: float = float(i) / float(steps)
		var q: Vector2 = (1.0 - t) * (1.0 - t) * base + 2.0 * (1.0 - t) * t * ctrl + t * t * tip
		var tangent: Vector2 = 2.0 * (1.0 - t) * (ctrl - base) + 2.0 * t * (tip - ctrl)
		var normal: Vector2 = Vector2(-tangent.y, tangent.x).normalized() if tangent.length_squared() > 0.001 else Vector2.LEFT
		var half_w: float = max_half_w * (1.0 - t)
		left_pts.append(q - normal * half_w)
		right_pts.append(q + normal * half_w)

	var pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in left_pts:
		pts.append(p)
	pts.append(tip)
	for i: int in range(right_pts.size() - 1, -1, -1):
		pts.append(right_pts[i])

	if not Geometry2D.triangulate_polygon(pts).is_empty():
		draw_colored_polygon(pts, BUBBLE_BG)
	else:
		# Guaranteed-convex simple triangle fallback
		var tri: PackedVector2Array = PackedVector2Array([
			Vector2(_tail_base_x - 10.0, base_y),
			tip,
			Vector2(_tail_base_x + 10.0, base_y),
		])
		draw_colored_polygon(tri, BUBBLE_BG)


func _build_ui() -> void:
	_panel = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = BUBBLE_BG
	st.set_corner_radius_all(18)
	st.set_border_width_all(1)
	st.border_color = BUBBLE_BORDER
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	st.shadow_size = 12
	st.shadow_offset = Vector2(0.0, 4.0)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", st)
	add_child(_panel)

	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 3)
	_panel.add_child(_vbox)

	_hdr_row = HBoxContainer.new()
	_hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hdr_row.add_theme_constant_override("separation", 6)
	_vbox.add_child(_hdr_row)

	_lbl_wave = Label.new()
	_lbl_wave.text = "▁▃▅"
	_lbl_wave.add_theme_font_size_override("font_size", 10)
	_lbl_wave.add_theme_color_override("font_color", Color("#10B981"))
	_lbl_wave.visible = false
	_hdr_row.add_child(_lbl_wave)

	_lbl_speaker = Label.new()
	_lbl_speaker.add_theme_font_size_override("font_size", 11)
	_lbl_speaker.add_theme_color_override("font_color", GOLD)
	_lbl_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_speaker.visible = false
	_hdr_row.add_child(_lbl_speaker)

	_replay_btn = Button.new()
	_replay_btn.text = "🔊"
	_replay_btn.focus_mode = Control.FOCUS_NONE
	_replay_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_replay_btn.custom_minimum_size = Vector2(22.0, 18.0)
	_replay_btn.add_theme_font_size_override("font_size", 10)
	var rb_st: StyleBoxFlat = StyleBoxFlat.new()
	rb_st.bg_color = Color(1.0, 1.0, 1.0, 0.10)
	rb_st.set_corner_radius_all(5)
	_replay_btn.add_theme_stylebox_override("normal", rb_st)
	_replay_btn.add_theme_stylebox_override("hover", rb_st)
	_replay_btn.pressed.connect(func() -> void: voice_replay_requested.emit())
	_hdr_row.add_child(_replay_btn)

	_lbl_rich = RichTextLabel.new()
	_lbl_rich.bbcode_enabled = true
	_lbl_rich.fit_content = true
	_lbl_rich.scroll_active = false
	_lbl_rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rich.add_theme_font_size_override("normal_font_size", 15)
	_lbl_rich.add_theme_color_override("default_color", Color("#F8FAFC"))
	_lbl_rich.visible = false
	_vbox.add_child(_lbl_rich)

	_lbl_zh = Label.new()
	_lbl_zh.add_theme_font_size_override("font_size", 17)
	_lbl_zh.add_theme_color_override("font_color", Color.WHITE)
	_lbl_zh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(_lbl_zh)

	_lbl_py = Label.new()
	_lbl_py.add_theme_font_size_override("font_size", 12)
	_lbl_py.add_theme_color_override("font_color", PINYIN_COL)
	_lbl_py.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(_lbl_py)

	_lbl_en = Label.new()
	_lbl_en.add_theme_font_size_override("font_size", 13)
	_lbl_en.add_theme_color_override("font_color", EN_COL)
	_lbl_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vbox.add_child(_lbl_en)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 6)
	_choices_box.visible = false
	_vbox.add_child(_choices_box)

	for i: int in range(4):
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color("#F8FAFC"))
		btn.add_theme_color_override("font_hover_color", GOLD)
		var ns: StyleBoxFlat = StyleBoxFlat.new()
		ns.bg_color = CHOICE_BG
		ns.set_corner_radius_all(10)
		ns.set_border_width_all(1)
		ns.border_color = Color(1.0, 1.0, 1.0, 0.13)
		ns.content_margin_left = 12
		ns.content_margin_right = 12
		ns.content_margin_top = 7
		ns.content_margin_bottom = 7
		var hs: StyleBoxFlat = ns.duplicate()
		hs.bg_color = CHOICE_HOVER
		hs.border_color = GOLD
		btn.add_theme_stylebox_override("normal", ns)
		btn.add_theme_stylebox_override("hover", hs)
		btn.add_theme_stylebox_override("pressed", hs)
		var idx: int = i
		btn.pressed.connect(func() -> void: choice_picked.emit(idx))
		_choices_box.add_child(btn)
		_choice_btns.append(btn)

	_plan_btn = Button.new()
	_plan_btn.text = "💡 Recent Words / Hint (Free Planning Time)"
	_plan_btn.focus_mode = Control.FOCUS_NONE
	_plan_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_plan_btn.add_theme_font_size_override("font_size", 11)
	_plan_btn.add_theme_color_override("font_color", GOLD)
	var ps: StyleBoxFlat = StyleBoxFlat.new()
	ps.bg_color = Color(0.96, 0.81, 0.38, 0.10)
	ps.set_corner_radius_all(8)
	ps.set_border_width_all(1)
	ps.border_color = Color(0.96, 0.81, 0.38, 0.38)
	ps.content_margin_left = 10
	ps.content_margin_right = 10
	ps.content_margin_top = 4
	ps.content_margin_bottom = 4
	_plan_btn.add_theme_stylebox_override("normal", ps)
	_plan_btn.add_theme_stylebox_override("hover", ps)
	_plan_btn.visible = false
	_plan_btn.pressed.connect(func() -> void: planning_hint_requested.emit())
	_vbox.add_child(_plan_btn)

	_lbl_hint = Label.new()
	_lbl_hint.text = "Press 1–4 or click · [Esc] Close"
	_lbl_hint.add_theme_font_size_override("font_size", 10)
	_lbl_hint.add_theme_color_override("font_color", Color(0.66, 0.72, 0.80, 0.78))
	_lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_hint.visible = false
	_vbox.add_child(_lbl_hint)
