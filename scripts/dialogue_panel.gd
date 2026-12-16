extends CanvasLayer
## Bottom-third glassmorphic dialogue overlay (left/right portraits + centre dialogue).

signal choice_selected(index: int)
signal push_to_talk_pressed
signal listen_pressed
signal closed

const LEFT_PORTRAIT_PATH: String = "res://assets/portraits/main_portrait.png"
const RIGHT_PORTRAIT_PATH: String = "res://assets/portraits/barista_portrait.png"
const PANEL_TOP_ANCHOR: float = 0.67
const GOLD: Color = Color("#F5C451")
const CYAN: Color = Color("#4FD1E8")

var _panel: PanelContainer
var _badge_label: Label
var _affinity_pill: PanelContainer
var _affinity_label: Label
var _hanzi_label: Label
var _pinyin_label: Label
var _en_label: Label
var _vocab_label: Label
var _choice_buttons: Array[Button] = []
var _left_holder: Control
var _right_holder: Control

const LEFT_CROP: Rect2 = Rect2(80, 110, 760, 914)
const RIGHT_CROP: Rect2 = Rect2(200, 90, 670, 934)


func _ready() -> void:
	layer = 5
	_build()
	set_content(_demo_content())
	visible = false


func is_mouse_over() -> bool:
	return visible and _panel.get_global_rect().has_point(_panel.get_viewport().get_mouse_position())


func set_content(c: Dictionary) -> void:
	_badge_label.text = str(c.get("badge", ""))
	var aff_txt: String = str(c.get("affinity_tag", ""))
	if _affinity_pill != null and _affinity_label != null:
		_affinity_label.text = aff_txt
		_affinity_pill.visible = not aff_txt.is_empty()
	_hanzi_label.text = str(c.get("hanzi", ""))
	_pinyin_label.text = str(c.get("pinyin", ""))
	_en_label.text = "\"%s\"" % str(c.get("en", ""))
	_vocab_label.text = str(c.get("vocab_tag", ""))
	_vocab_label.get_parent().visible = not _vocab_label.text.is_empty()
	var choices: Array = c.get("choices", [])
	for i: int in range(_choice_buttons.size()):
		var btn: Button = _choice_buttons[i]
		if i < choices.size():
			var ch: Dictionary = choices[i]
			btn.text = "[%d] %s  [%s]  (%s)" % [i + 1, ch.get("hanzi", ""), ch.get("pinyin", ""), ch.get("en", "")]
			btn.visible = true
		else:
			btn.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event
	if not ke.pressed or ke.echo:
		return
	match ke.keycode:
		KEY_1, KEY_2, KEY_3:
			var idx: int = ke.keycode - KEY_1
			if idx < _choice_buttons.size() and _choice_buttons[idx].visible:
				choice_selected.emit(idx)
		KEY_V:
			push_to_talk_pressed.emit()


func _demo_content() -> Dictionary:
	return {
		"badge": "LV.2  通行卡 2级 — Café Order",
		"hanzi": "你好！请问你想要喝点什么？",
		"pinyin": "Nǐ hǎo! Qǐngwèn nǐ xiǎng yào hē diǎn shénme?",
		"en": "Hello! May I ask what you would like to drink?",
		"vocab_tag": "咖啡 [kāfēi] - coffee",
		"choices": [
			{"hanzi": "我想要一杯冰美式咖啡。", "pinyin": "wǒ xiǎng yào yì bēi bīng měishì kāfēi", "en": "I would like an iced Americano."},
			{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
			{"hanzi": "我要一杯热拿铁，带走。", "pinyin": "wǒ yào yì bēi rè nátiě, dài zǒu.", "en": "I want a hot latte, to go."},
		],
	}


func _build() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = PANEL_TOP_ANCHOR
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 14.0
	_panel.offset_right = -14.0
	_panel.offset_top = 0.0
	_panel.offset_bottom = -10.0
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.10, 0.16, 0.80)
	st.set_corner_radius_all(22)
	st.set_border_width_all(2)
	st.border_color = Color(CYAN, 0.75)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	st.shadow_size = 14
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", st)
	root.add_child(_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	_panel.add_child(hbox)

	_left_holder = _make_portrait(LEFT_PORTRAIT_PATH, "Main\nPortrait", LEFT_CROP)
	hbox.add_child(_left_holder)

	var center: VBoxContainer = VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 3)
	hbox.add_child(center)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	center.add_child(top_row)

	var badge: PanelContainer = PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bst: StyleBoxFlat = StyleBoxFlat.new()
	bst.bg_color = Color(0.20, 0.16, 0.05, 0.90)
	bst.set_corner_radius_all(8)
	bst.set_border_width_all(1)
	bst.border_color = GOLD
	bst.content_margin_left = 10
	bst.content_margin_right = 10
	bst.content_margin_top = 3
	bst.content_margin_bottom = 3
	badge.add_theme_stylebox_override("panel", bst)
	top_row.add_child(badge)
	_badge_label = _make_label(12, GOLD)
	_badge_label.clip_text = false
	badge.add_child(_badge_label)

	_affinity_pill = PanelContainer.new()
	_affinity_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_affinity_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ast: StyleBoxFlat = StyleBoxFlat.new()
	ast.bg_color = Color(0.18, 0.09, 0.15, 0.90)
	ast.set_corner_radius_all(8)
	ast.set_border_width_all(1)
	ast.border_color = Color("#F472B6")
	ast.content_margin_left = 10
	ast.content_margin_right = 10
	ast.content_margin_top = 3
	ast.content_margin_bottom = 3
	_affinity_pill.add_theme_stylebox_override("panel", ast)
	_affinity_pill.visible = false
	top_row.add_child(_affinity_pill)
	_affinity_label = _make_label(12, Color("#FBCFE8"))
	_affinity_label.clip_text = false
	_affinity_pill.add_child(_affinity_label)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var ptt: Button = _make_action_button("[V] MIC · Push-to-Talk")
	ptt.pressed.connect(func() -> void: push_to_talk_pressed.emit())
	top_row.add_child(ptt)
	var listen: Button = _make_action_button("AUDIO · Listen")
	listen.pressed.connect(func() -> void: listen_pressed.emit())
	top_row.add_child(listen)
	var close_btn: Button = _make_action_button("✕")
	close_btn.tooltip_text = "Close Dialogue"
	close_btn.custom_minimum_size = Vector2(28.0, 24.0)
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	top_row.add_child(close_btn)

	var mid_row: HBoxContainer = HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 8)
	center.add_child(mid_row)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 0)
	mid_row.add_child(text_col)
	_hanzi_label = _make_label(22, Color.WHITE)
	text_col.add_child(_hanzi_label)
	_pinyin_label = _make_label(14, Color("#FDE68A"))
	text_col.add_child(_pinyin_label)
	_en_label = _make_label(13, Color("#CBD5E1"))
	text_col.add_child(_en_label)

	var tag: PanelContainer = PanelContainer.new()
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tst: StyleBoxFlat = StyleBoxFlat.new()
	tst.bg_color = Color(0.10, 0.20, 0.28, 0.90)
	tst.set_corner_radius_all(8)
	tst.set_border_width_all(1)
	tst.border_color = Color(CYAN, 0.6)
	tst.content_margin_left = 10
	tst.content_margin_right = 10
	tst.content_margin_top = 3
	tst.content_margin_bottom = 3
	tag.add_theme_stylebox_override("panel", tst)
	mid_row.add_child(tag)
	_vocab_label = _make_label(12, Color("#E0F7FA"))
	_vocab_label.clip_text = false
	tag.add_child(_vocab_label)

	for i: int in range(3):
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.clip_text = true
		btn.custom_minimum_size = Vector2(0.0, 28.0)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color("#F1F5F9"))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		var n: StyleBoxFlat = StyleBoxFlat.new()
		n.bg_color = Color(1.0, 1.0, 1.0, 0.07)
		n.set_corner_radius_all(8)
		n.set_border_width_all(1)
		n.border_color = Color(CYAN, 0.35)
		n.content_margin_left = 10
		var h: StyleBoxFlat = n.duplicate()
		h.bg_color = Color(CYAN, 0.25)
		h.border_color = CYAN
		btn.add_theme_stylebox_override("normal", n)
		btn.add_theme_stylebox_override("hover", h)
		btn.add_theme_stylebox_override("pressed", h)
		var idx: int = i
		btn.pressed.connect(func() -> void: choice_selected.emit(idx))
		center.add_child(btn)
		_choice_buttons.append(btn)

	_right_holder = _make_portrait(RIGHT_PORTRAIT_PATH, "Barista\nPortrait", RIGHT_CROP)
	hbox.add_child(_right_holder)


## Swap the speaker portraits at runtime (e.g. player character / any NPC).
func set_left_portrait(path: String, crop: Rect2 = LEFT_CROP) -> void:
	_fill_portrait(_left_holder, path, "Player\nPortrait", crop)


func set_right_portrait(path: String, crop: Rect2 = Rect2()) -> void:
	_fill_portrait(_right_holder, path, "NPC\nPortrait", crop)


func _make_portrait(path: String, fallback_text: String, crop: Rect2 = Rect2()) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(190.0, 0.0)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_portrait(holder, path, fallback_text, crop)
	return holder


func _fill_portrait(holder: Control, path: String, fallback_text: String, crop: Rect2) -> void:
	if holder == null:
		return
	for ch: Node in holder.get_children():
		ch.queue_free()
	if ResourceLoader.exists(path):
		var tr: TextureRect = TextureRect.new()
		var tex: Texture2D = load(path)
		if crop.size != Vector2.ZERO:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = crop
			tex = atlas
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tr)
	else:
		var ph: Label = _make_label(13, Color(1.0, 1.0, 1.0, 0.5))
		ph.text = "%s\n(add %s)" % [fallback_text, path.get_file()]
		ph.set_anchors_preset(Control.PRESET_FULL_RECT)
		ph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(ph)


func _make_label(size_px: int, col: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.clip_text = true
	return l


func _make_action_button(txt: String) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color("#E2E8F0"))
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(1.0, 1.0, 1.0, 0.10)
	s.set_corner_radius_all(10)
	s.set_border_width_all(1)
	s.border_color = Color(1.0, 1.0, 1.0, 0.25)
	s.content_margin_left = 8
	s.content_margin_right = 8
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("hover", s)
	b.add_theme_stylebox_override("pressed", s)
	return b
