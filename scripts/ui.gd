extends CanvasLayer

const TileSetBuilder = preload("res://scripts/tileset_builder.gd")
const Interactables = preload("res://scripts/interactables.gd")
const PhoneUI = preload("res://scripts/phone_ui.gd")

signal tool_selected(tool_name: String, swatch_color: Color)
signal undo_requested
signal redo_requested
signal grid_toggled
signal mode_toggled
signal save_requested
signal load_requested
signal reset_requested
signal drink_ordered(hanzi: String, pinyin: String, en_name: String)
signal action_selected(target_node: Node3D, action_id: String)
signal floor_changed(floor_idx: int)
signal wall_mode_cycled
signal camera_rotated(dir: int)
signal dev_camera_changed(zoom: float, pitch_deg: float, v_offset: float)
signal speed_toggled

const SIMS_BLUE: Color = Color("#2B7DE9")
const SIMS_GREEN: Color = Color("#34C759")
const NEED_GREEN: Color = Color("#34C759")
const NEED_YELLOW: Color = Color("#FFCC00")
const NEED_RED: Color = Color("#FF3B30")

## Cozy life-sim drain rates (points per real second: ~8-14 minutes from 100 -> 0).
const NEED_DRAIN_RATES: Dictionary = {
	"Hunger": 0.16,
	"Energy": 0.12,
	"Bladder": 0.20,
	"Hygiene": 0.14,
	"Fun": 0.15,
	"Social": 0.12,
}

var _top_pill: PanelContainer
var _bottom_drawer: PanelContainer
var _needs_panel: PanelContainer
var _prompt_center: CenterContainer
var _prompt_pill: PanelContainer
var _prompt_label: Label
var _toast_pill: PanelContainer
var _toast_label: Label
var _phone_ui: Control
var _action_menu: PanelContainer
var _action_menu_vbox: VBoxContainer
var _held_pill: PanelContainer
var _held_label: Label
var _dev_cam_panel: PanelContainer
var _zoom_slider: HSlider
var _zoom_val_lbl: Label
var _pitch_slider: HSlider
var _pitch_val_lbl: Label
var _voff_slider: HSlider
var _voff_val_lbl: Label
var _syncing_cam_sliders: bool = false

var _build_pill_group: HBoxContainer
var _play_pill_group: HBoxContainer

var _tool_buttons: Dictionary = {}
var _undo_btn: Button
var _redo_btn: Button
var _grid_btn: Button
var _mode_btn: Button
var _phone_btn: Button
var _clock_label: Label
var _speed_btn: Button
var _floor_btn: Button
var _wall_mode_btn: Button

# Sims 4 Drawer State
var _mode_tabs: Dictionary = {}
var _active_drawer_mode: String = "build" # build | room | function
var _active_subcat: String = "walls"
var _search_edit: LineEdit
var _subcat_container: VBoxContainer
var _catalog_grid: GridContainer
var _catalog_cards: Dictionary = {}
var _selected_swatches: Dictionary = {}
var _active_tool_id: String = "wall"
var _tile_textures: Dictionary = {}

var _needs_values: Dictionary = {}
var _needs_bars: Dictionary = {}
var _needs_fills: Dictionary = {}
var _is_play_mode: bool = true
var _grid_enabled: bool = false
var _toast_timer: float = 0.0


func setup(tile_textures: Dictionary) -> void:
	_tile_textures = tile_textures
	_build_top_pill()
	_build_prompt_and_toast()
	_build_action_menu()
	_build_bottom_drawer()
	_build_needs_hud()
	_build_dev_camera_panel()

	_phone_ui = PhoneUI.new()
	_phone_ui.drink_ordered.connect(func(h: String, p: String, en: String) -> void:
		drink_ordered.emit(h, p, en)
	)
	_phone_ui.phone_closed.connect(func() -> void: toggle_phone(false))
	add_child(_phone_ui)

	_set_drawer_mode("build")
	_select_tool("wall", Color("#F4EFE6"))
	set_grid_state(false)
	set_play_mode(true)
	set_undo_redo_state(false, false)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_pill.visible = false

	if not _is_play_mode:
		return

	for need_name: String in NEED_DRAIN_RATES.keys():
		var rate: float = NEED_DRAIN_RATES[need_name]
		var val: float = maxf(0.0, float(_needs_values[need_name]) - rate * delta)
		_needs_values[need_name] = val
		_update_need_bar_visual(need_name, val)


func restore_needs(effects: Dictionary) -> void:
	for need_name: String in effects.keys():
		if _needs_values.has(need_name):
			var new_val: float = clampf(float(_needs_values[need_name]) + float(effects[need_name]), 0.0, 100.0)
			_needs_values[need_name] = new_val
			_update_need_bar_visual(need_name, new_val)


func show_interact_prompt(text: String) -> void:
	if text.is_empty():
		_prompt_pill.visible = false
	else:
		_prompt_label.text = text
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


func show_mandarin_toast(text: String, duration: float = 3.2) -> void:
	_toast_label.text = text
	_toast_pill.visible = true
	_toast_timer = duration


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
	_apply_pill_button_style(_phone_btn, _phone_ui.visible)


func set_clock_display(text: String) -> void:
	if _clock_label != null:
		_clock_label.text = text


func set_speed_label(speed_mult: float) -> void:
	if _speed_btn != null:
		var is_fast: bool = speed_mult > 1.5
		_speed_btn.text = "3×" if is_fast else "1×"
		_apply_pill_button_style(_speed_btn, is_fast)


func set_floor_label(floor_idx: int) -> void:
	if _floor_btn != null:
		_floor_btn.text = "Floor %d" % (floor_idx + 1)


func set_wall_mode_label(mode_idx: int) -> void:
	if _wall_mode_btn != null:
		var names: Array[String] = ["Walls: Up", "Walls: Cutaway", "Walls: Down"]
		_wall_mode_btn.text = names[clampi(mode_idx, 0, 2)]


func set_active_tool(tool_name: String) -> void:
	_active_tool_id = tool_name
	for name_key: String in _tool_buttons.keys():
		_apply_pill_button_style(_tool_buttons[name_key], name_key == tool_name)
	for card_key: String in _catalog_cards.keys():
		_apply_card_style(_catalog_cards[card_key], card_key == tool_name)


func set_grid_state(enabled: bool) -> void:
	_grid_enabled = enabled
	if _grid_btn != null:
		_grid_btn.text = "Grid: ON" if enabled else "Grid: OFF"
		_apply_pill_button_style(_grid_btn, enabled)


func set_undo_redo_state(can_undo: bool, can_redo: bool) -> void:
	if _undo_btn != null:
		_undo_btn.disabled = not can_undo or _is_play_mode
	if _redo_btn != null:
		_redo_btn.disabled = not can_redo or _is_play_mode


func set_play_mode(play_mode: bool) -> void:
	_is_play_mode = play_mode
	_bottom_drawer.visible = not play_mode
	_needs_panel.visible = play_mode
	if _dev_cam_panel != null:
		_dev_cam_panel.visible = not play_mode
	_build_pill_group.visible = not play_mode
	_play_pill_group.visible = play_mode
	if not play_mode:
		_prompt_pill.visible = false
		hide_action_menu()
		toggle_phone(false)

	if play_mode:
		_mode_btn.text = "Dev Build"
		_apply_mode_button_style(SIMS_BLUE)
	else:
		_mode_btn.text = "Play Mode"
		_apply_mode_button_style(SIMS_GREEN)


func is_mouse_over_ui() -> bool:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	for ctrl: Control in [_top_pill, _bottom_drawer, _needs_panel, _dev_cam_panel, _phone_ui, _action_menu]:
		if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(mouse_pos):
			return true
	return false


func sync_dev_camera_sliders(zoom: float, pitch_deg: float, v_offset: float) -> void:
	if _zoom_slider == null:
		return
	_syncing_cam_sliders = true
	_zoom_slider.value = zoom
	_zoom_val_lbl.text = "%.1f" % zoom
	_pitch_slider.value = pitch_deg
	_pitch_val_lbl.text = "%.1f°" % pitch_deg
	_voff_slider.value = v_offset
	_voff_val_lbl.text = "%.1f" % v_offset
	_syncing_cam_sliders = false


func _build_dev_camera_panel() -> void:
	_dev_cam_panel = PanelContainer.new()
	_dev_cam_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dev_cam_panel.offset_left = -268.0
	_dev_cam_panel.offset_top = 86.0
	_dev_cam_panel.offset_right = -16.0
	_dev_cam_panel.offset_bottom = 264.0
	_dev_cam_panel.visible = false

	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.97, 0.98, 1.0, 0.94)
	st.set_corner_radius_all(16)
	st.set_border_width_all(1)
	st.border_width_bottom = 2
	st.border_color = Color(0.75, 0.81, 0.90, 0.95)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.14)
	st.shadow_size = 8
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	_dev_cam_panel.add_theme_stylebox_override("panel", st)
	add_child(_dev_cam_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_dev_cam_panel.add_child(vbox)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(hdr_row)
	var hdr: Label = Label.new()
	hdr.text = "CAMERA FRAMING"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color("#1B3C87"))
	hdr_row.add_child(hdr)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset"
	reset_btn.focus_mode = Control.FOCUS_NONE
	_apply_pill_button_style(reset_btn, false)
	reset_btn.custom_minimum_size = Vector2(48.0, 22.0)
	reset_btn.pressed.connect(func() -> void:
		sync_dev_camera_sliders(13.0, -35.264, 0.0)
		dev_camera_changed.emit(13.0, -35.264, 0.0)
	)
	hdr_row.add_child(reset_btn)

	var z_row: Dictionary = _make_cam_slider(vbox, "Zoom", 5.5, 28.0, 0.25, 13.0, "%.1f")
	_zoom_slider = z_row["slider"]
	_zoom_val_lbl = z_row["label"]

	var p_row: Dictionary = _make_cam_slider(vbox, "Tilt / Pitch", -65.0, -15.0, 0.5, -35.264, "%.1f°")
	_pitch_slider = p_row["slider"]
	_pitch_val_lbl = p_row["label"]

	var v_row: Dictionary = _make_cam_slider(vbox, "Pan Up/Down", -6.0, 6.0, 0.1, 0.0, "%.1f")
	_voff_slider = v_row["slider"]
	_voff_val_lbl = v_row["label"]


func _make_cam_slider(parent: VBoxContainer, title_txt: String, min_v: float, max_v: float, step_v: float, init_v: float, fmt: String) -> Dictionary:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var name_lbl: Label = Label.new()
	name_lbl.text = title_txt
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_color", Color("#374151"))
	row.add_child(name_lbl)
	var val_lbl: Label = Label.new()
	val_lbl.text = fmt % init_v
	val_lbl.add_theme_font_size_override("font_size", 11)
	val_lbl.add_theme_color_override("font_color", SIMS_BLUE)
	row.add_child(val_lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = init_v
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(_v: float) -> void:
		if _syncing_cam_sliders:
			return
		_zoom_val_lbl.text = "%.1f" % _zoom_slider.value
		_pitch_val_lbl.text = "%.1f°" % _pitch_slider.value
		_voff_val_lbl.text = "%.1f" % _voff_slider.value
		dev_camera_changed.emit(_zoom_slider.value, _pitch_slider.value, _voff_slider.value)
	)
	parent.add_child(slider)
	return {"slider": slider, "label": val_lbl}


func set_held_item_label(held_item: String) -> void:
	if _held_pill == null:
		return
	if held_item.is_empty():
		_held_pill.visible = false
	else:
		var text_map: Dictionary = {
			"uncooked_rice": "🌾 Holding: Uncooked Rice (生米)",
			"cooked_rice": "🍚 Holding: Steamed Rice (米饭)",
			"coffee": "☕ Holding: Luckin Coffee (咖啡)",
			"milk_tea": "🧋 Holding: Milk Tea (奶茶)",
			"snack": "🥤 Holding: Cold Drink (冷饮)",
		}
		_held_label.text = str(text_map.get(held_item, "📦 Holding: %s" % held_item))
		_held_pill.visible = true


func show_action_menu(screen_pos: Vector2, title: String, actions: Array[Dictionary], target_node: Node3D) -> void:
	if _action_menu == null:
		return
	for ch: Node in _action_menu_vbox.get_children():
		_action_menu_vbox.remove_child(ch)
		ch.queue_free()

	var title_lbl: Label = Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color("#1B3C87"))
	_action_menu_vbox.add_child(title_lbl)

	for act: Dictionary in actions:
		var act_id: String = str(act["id"])
		var btn: Button = _create_pill_button(str(act["label"]))
		_apply_pill_button_style(btn, false)
		btn.pressed.connect(func() -> void:
			hide_action_menu()
			action_selected.emit(target_node, act_id)
		)
		_action_menu_vbox.add_child(btn)

	_action_menu.size = Vector2.ZERO
	_action_menu.reset_size()
	var menu_size: Vector2 = _action_menu.get_combined_minimum_size()
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_action_menu.position = Vector2(
		clampf(screen_pos.x + 12.0, 16.0, vp_size.x - menu_size.x - 16.0),
		clampf(screen_pos.y - 20.0, 74.0, vp_size.y - menu_size.y - 24.0)
	)
	_action_menu.visible = true


func hide_action_menu() -> void:
	if _action_menu != null:
		_action_menu.visible = false


func _build_action_menu() -> void:
	_action_menu = PanelContainer.new()
	_action_menu.visible = false
	_action_menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_action_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.98, 0.99, 1.0, 0.96)
	st.corner_radius_top_left = 14
	st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14
	st.corner_radius_bottom_right = 14
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = SIMS_BLUE
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	st.shadow_size = 10
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	_action_menu.add_theme_stylebox_override("panel", st)
	add_child(_action_menu)

	_action_menu_vbox = VBoxContainer.new()
	_action_menu_vbox.add_theme_constant_override("separation", 6)
	_action_menu.add_child(_action_menu_vbox)

	# Held item HUD pill (top-left)
	_held_pill = PanelContainer.new()
	_held_pill.position = Vector2(16.0, 18.0)
	_held_pill.visible = false
	var hst: StyleBoxFlat = st.duplicate()
	hst.border_width_left = 1
	hst.border_width_top = 1
	hst.border_width_right = 1
	hst.border_width_bottom = 2
	hst.border_color = Color("#10B981")
	_held_pill.add_theme_stylebox_override("panel", hst)
	add_child(_held_pill)

	_held_label = Label.new()
	_held_label.add_theme_font_size_override("font_size", 12)
	_held_label.add_theme_color_override("font_color", Color("#1F2937"))
	_held_pill.add_child(_held_label)


func _select_tool(tool_id: String, swatch: Color) -> void:
	_active_tool_id = tool_id
	_selected_swatches[tool_id] = swatch
	set_active_tool(tool_id)
	tool_selected.emit(tool_id, swatch)


func _build_top_pill() -> void:
	var anchor_box: CenterContainer = CenterContainer.new()
	anchor_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor_box.offset_top = 14.0
	anchor_box.offset_bottom = 64.0
	anchor_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor_box)

	_top_pill = PanelContainer.new()
	var pill_style: StyleBoxFlat = StyleBoxFlat.new()
	pill_style.bg_color = Color(0.97, 0.98, 1.0, 0.94)
	pill_style.corner_radius_top_left = 24
	pill_style.corner_radius_top_right = 24
	pill_style.corner_radius_bottom_left = 24
	pill_style.corner_radius_bottom_right = 24
	pill_style.border_width_left = 1
	pill_style.border_width_top = 1
	pill_style.border_width_right = 1
	pill_style.border_width_bottom = 2
	pill_style.border_color = Color(0.80, 0.84, 0.90, 0.92)
	pill_style.shadow_color = Color(0.0, 0.0, 0.0, 0.14)
	pill_style.shadow_size = 8
	pill_style.shadow_offset = Vector2(0.0, 3.0)
	pill_style.content_margin_left = 14
	pill_style.content_margin_right = 14
	pill_style.content_margin_top = 6
	pill_style.content_margin_bottom = 6
	_top_pill.add_theme_stylebox_override("panel", pill_style)
	anchor_box.add_child(_top_pill)

	var main_hbox: HBoxContainer = HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 8)
	_top_pill.add_child(main_hbox)

	_play_pill_group = HBoxContainer.new()
	_play_pill_group.add_theme_constant_override("separation", 8)
	main_hbox.add_child(_play_pill_group)

	_phone_btn = _create_pill_button("手机 Phone (Tab)")
	_phone_btn.pressed.connect(func() -> void: toggle_phone())
	_apply_pill_button_style(_phone_btn, false)
	_play_pill_group.add_child(_phone_btn)

	_play_pill_group.add_child(_create_separator())

	_clock_label = Label.new()
	_clock_label.text = "FRI 08:00"
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock_label.add_theme_font_size_override("font_size", 12)
	_clock_label.add_theme_color_override("font_color", Color("#1B3C87"))
	_play_pill_group.add_child(_clock_label)

	_speed_btn = _create_pill_button("1×")
	_speed_btn.custom_minimum_size = Vector2(40.0, 28.0)
	_speed_btn.pressed.connect(func() -> void: speed_toggled.emit())
	_apply_pill_button_style(_speed_btn, false)
	_play_pill_group.add_child(_speed_btn)

	_build_pill_group = HBoxContainer.new()
	_build_pill_group.add_theme_constant_override("separation", 6)
	main_hbox.add_child(_build_pill_group)

	var select_btn: Button = _create_pill_button("Select")
	select_btn.pressed.connect(func() -> void: _select_tool("select", Color.WHITE))
	_build_pill_group.add_child(select_btn)
	_tool_buttons["select"] = select_btn

	var hammer_btn: Button = _create_pill_button("Sledgehammer")
	hammer_btn.pressed.connect(func() -> void: _select_tool("sledgehammer", Color.WHITE))
	_build_pill_group.add_child(hammer_btn)
	_tool_buttons["sledgehammer"] = hammer_btn

	_undo_btn = _create_pill_button("Undo")
	_undo_btn.pressed.connect(func() -> void: undo_requested.emit())
	_apply_pill_button_style(_undo_btn, false)
	_build_pill_group.add_child(_undo_btn)

	_redo_btn = _create_pill_button("Redo")
	_redo_btn.pressed.connect(func() -> void: redo_requested.emit())
	_apply_pill_button_style(_redo_btn, false)
	_build_pill_group.add_child(_redo_btn)

	_grid_btn = _create_pill_button("Grid: OFF")
	_grid_btn.pressed.connect(func() -> void: grid_toggled.emit())
	_build_pill_group.add_child(_grid_btn)

	var save_btn: Button = _create_pill_button("Save")
	save_btn.pressed.connect(func() -> void: save_requested.emit())
	_apply_pill_button_style(save_btn, false)
	_build_pill_group.add_child(save_btn)

	var load_btn: Button = _create_pill_button("Load")
	load_btn.pressed.connect(func() -> void: load_requested.emit())
	_apply_pill_button_style(load_btn, false)
	_build_pill_group.add_child(load_btn)

	var reset_btn: Button = _create_pill_button("Starter")
	reset_btn.pressed.connect(func() -> void: reset_requested.emit())
	_apply_pill_button_style(reset_btn, false)
	_build_pill_group.add_child(reset_btn)

	main_hbox.add_child(_create_separator())

	_floor_btn = _create_pill_button("Floor 1")
	_floor_btn.pressed.connect(func() -> void: floor_changed.emit(-1))
	_apply_pill_button_style(_floor_btn, false)
	main_hbox.add_child(_floor_btn)

	_wall_mode_btn = _create_pill_button("Walls: Cutaway")
	_wall_mode_btn.pressed.connect(func() -> void: wall_mode_cycled.emit())
	_apply_pill_button_style(_wall_mode_btn, false)
	main_hbox.add_child(_wall_mode_btn)

	var rot_l_btn: Button = _create_pill_button("Q ↺")
	rot_l_btn.pressed.connect(func() -> void: camera_rotated.emit(-1))
	_apply_pill_button_style(rot_l_btn, false)
	main_hbox.add_child(rot_l_btn)

	var rot_r_btn: Button = _create_pill_button("↻ E")
	rot_r_btn.pressed.connect(func() -> void: camera_rotated.emit(1))
	_apply_pill_button_style(rot_r_btn, false)
	main_hbox.add_child(rot_r_btn)

	_mode_btn = Button.new()
	_mode_btn.text = "Dev Build"
	_mode_btn.custom_minimum_size = Vector2(106.0, 34.0)
	_mode_btn.focus_mode = Control.FOCUS_NONE
	_mode_btn.pressed.connect(func() -> void: mode_toggled.emit())
	main_hbox.add_child(_mode_btn)


func _build_prompt_and_toast() -> void:
	var toast_center: CenterContainer = CenterContainer.new()
	toast_center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_center.offset_top = 74.0
	toast_center.offset_bottom = 114.0
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_center)

	_toast_pill = PanelContainer.new()
	var t_style: StyleBoxFlat = StyleBoxFlat.new()
	t_style.bg_color = Color("#1B3C87")
	t_style.corner_radius_top_left = 18
	t_style.corner_radius_top_right = 18
	t_style.corner_radius_bottom_left = 18
	t_style.corner_radius_bottom_right = 18
	t_style.content_margin_left = 16
	t_style.content_margin_right = 16
	t_style.content_margin_top = 6
	t_style.content_margin_bottom = 6
	_toast_pill.add_theme_stylebox_override("panel", t_style)
	_toast_pill.visible = false
	toast_center.add_child(_toast_pill)

	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", Color.WHITE)
	_toast_pill.add_child(_toast_label)

	_prompt_center = CenterContainer.new()
	_prompt_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_center.offset_top = -62.0
	_prompt_center.offset_bottom = -20.0
	_prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_center)

	_prompt_pill = PanelContainer.new()
	var p_style: StyleBoxFlat = StyleBoxFlat.new()
	p_style.bg_color = Color(0.10, 0.12, 0.16, 0.88)
	p_style.corner_radius_top_left = 18
	p_style.corner_radius_top_right = 18
	p_style.corner_radius_bottom_left = 18
	p_style.corner_radius_bottom_right = 18
	p_style.content_margin_left = 16
	p_style.content_margin_right = 16
	p_style.content_margin_top = 6
	p_style.content_margin_bottom = 6
	_prompt_pill.add_theme_stylebox_override("panel", p_style)
	_prompt_pill.visible = false
	_prompt_center.add_child(_prompt_pill)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 14)
	_prompt_label.add_theme_color_override("font_color", Color.WHITE)
	_prompt_pill.add_child(_prompt_label)


func _build_bottom_drawer() -> void:
	_bottom_drawer = PanelContainer.new()
	_bottom_drawer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_drawer.offset_top = -236.0
	_bottom_drawer.offset_bottom = 0.0

	var drawer_style: StyleBoxFlat = StyleBoxFlat.new()
	drawer_style.bg_color = Color("#F2F4F7")
	drawer_style.bg_color.a = 0.96
	drawer_style.corner_radius_top_left = 18
	drawer_style.corner_radius_top_right = 18
	drawer_style.border_width_top = 2
	drawer_style.border_color = Color("#D6DCE5")
	drawer_style.shadow_color = Color(0.0, 0.0, 0.0, 0.14)
	drawer_style.shadow_size = 12
	drawer_style.content_margin_left = 12
	drawer_style.content_margin_right = 12
	drawer_style.content_margin_top = 10
	drawer_style.content_margin_bottom = 10
	_bottom_drawer.add_theme_stylebox_override("panel", drawer_style)
	add_child(_bottom_drawer)

	var root_hbox: HBoxContainer = HBoxContainer.new()
	root_hbox.add_theme_constant_override("separation", 12)
	_bottom_drawer.add_child(root_hbox)

	# 1. Far-Left Vertical Mode Tabs
	var mode_vbox: VBoxContainer = VBoxContainer.new()
	mode_vbox.custom_minimum_size = Vector2(54.0, 0.0)
	mode_vbox.add_theme_constant_override("separation", 8)
	root_hbox.add_child(mode_vbox)

	for m_info: Array in [["build", "🏠\nBuild"], ["room", "🪑\nRoom"], ["function", "🛋️\nFunc"]]:
		var m_id: String = m_info[0]
		var m_lbl: String = m_info[1]
		var m_btn: Button = Button.new()
		m_btn.text = m_lbl
		m_btn.custom_minimum_size = Vector2(52.0, 62.0)
		m_btn.focus_mode = Control.FOCUS_NONE
		m_btn.pressed.connect(func() -> void: _set_drawer_mode(m_id))
		mode_vbox.add_child(m_btn)
		_mode_tabs[m_id] = m_btn

	# 2. Left Panel: Search Bar + Interactive Sims 4 House Schematic
	var left_panel: VBoxContainer = VBoxContainer.new()
	left_panel.custom_minimum_size = Vector2(246.0, 0.0)
	left_panel.add_theme_constant_override("separation", 8)
	root_hbox.add_child(left_panel)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "🔍 Search assets (e.g. Door, Luckin)..."
	_search_edit.clear_button_enabled = true
	_search_edit.custom_minimum_size = Vector2(0.0, 32.0)
	_search_edit.text_changed.connect(func(_new_text: String) -> void: _rebuild_catalog())
	left_panel.add_child(_search_edit)

	_subcat_container = VBoxContainer.new()
	_subcat_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_subcat_container.add_theme_constant_override("separation", 4)
	left_panel.add_child(_subcat_container)

	root_hbox.add_child(_create_separator())

	# 3. Right Panel: 2-Row Horizontal Scrollable Visual Catalog
	var catalog_scroll: ScrollContainer = ScrollContainer.new()
	catalog_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_hbox.add_child(catalog_scroll)

	_catalog_grid = GridContainer.new()
	_catalog_grid.add_theme_constant_override("h_separation", 10)
	_catalog_grid.add_theme_constant_override("v_separation", 10)
	catalog_scroll.add_child(_catalog_grid)


func _set_drawer_mode(mode_id: String) -> void:
	_active_drawer_mode = mode_id
	for k: String in _mode_tabs.keys():
		_apply_pill_button_style(_mode_tabs[k], k == mode_id)

	match mode_id:
		"build":
			_active_subcat = "walls"
		"room":
			_active_subcat = "cafe"
		"function":
			_active_subcat = "all"

	_rebuild_left_schematic()
	_rebuild_catalog()


func _rebuild_left_schematic() -> void:
	for ch: Node in _subcat_container.get_children():
		ch.queue_free()

	if _active_drawer_mode == "build":
		# Interactive Sims 4 House Schematic Layout
		var roof_btn: Button = _create_schematic_btn("🏠 Walls & Empty Rooms", "walls")
		_subcat_container.add_child(roof_btn)

		var mid_row: HBoxContainer = HBoxContainer.new()
		mid_row.add_theme_constant_override("separation", 4)
		_subcat_container.add_child(mid_row)
		mid_row.add_child(_create_schematic_btn("🚪 Doors", "doors", true))
		mid_row.add_child(_create_schematic_btn("🪟 Windows", "windows", true))

		var pat_row: HBoxContainer = HBoxContainer.new()
		pat_row.add_theme_constant_override("separation", 4)
		_subcat_container.add_child(pat_row)
		pat_row.add_child(_create_schematic_btn("🪵 Floors", "floors", true))
		pat_row.add_child(_create_schematic_btn("🧱 Wall Paint", "wall_paint", true))

		_subcat_container.add_child(_create_schematic_btn("🛋️ Basic Furniture", "furniture"))

	elif _active_drawer_mode == "room":
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		_subcat_container.add_child(grid)
		for r: Array in [["cafe", "☕ Café"], ["living", "🛋️ Living"], ["kitchen", "🍳 Kitchen"], ["bedroom", "🛏️ Bedroom"], ["bathroom", "🚿 Bath"], ["outdoor", "🌳 Street"]]:
			grid.add_child(_create_schematic_btn(r[1], r[0], true))

	else:
		var grid_f: GridContainer = GridContainer.new()
		grid_f.columns = 2
		grid_f.add_theme_constant_override("h_separation", 4)
		grid_f.add_theme_constant_override("v_separation", 4)
		_subcat_container.add_child(grid_f)
		for f: Array in [["all", "✨ All Items"], ["doors", "🚪 Doors"], ["windows", "🪟 Windows"], ["furniture", "🪑 Furniture"]]:
			grid_f.add_child(_create_schematic_btn(f[1], f[0], true))


func _create_schematic_btn(text_lbl: String, subcat_id: String, expand: bool = false) -> Button:
	var btn: Button = Button.new()
	btn.text = text_lbl
	btn.custom_minimum_size = Vector2(0.0, 36.0)
	if expand:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func() -> void:
		_active_subcat = subcat_id
		_rebuild_left_schematic()
		_rebuild_catalog()
	)
	_apply_pill_button_style(btn, _active_subcat == subcat_id)
	return btn


func _rebuild_catalog() -> void:
	for ch: Node in _catalog_grid.get_children():
		ch.queue_free()
	_catalog_cards.clear()

	var query: String = _search_edit.text.strip_edges().to_lower()
	var items: Array[Dictionary] = _get_filtered_catalog_items(query)

	_catalog_grid.columns = maxi(1, ceili(float(items.size()) / 2.0))

	for item: Dictionary in items:
		var card: PanelContainer = _create_visual_card(item)
		_catalog_grid.add_child(card)
		_catalog_cards[item["id"]] = card
		_apply_card_style(card, item["id"] == _active_tool_id)


func _get_filtered_catalog_items(query: String) -> Array[Dictionary]:
	var all_items: Array[Dictionary] = [
		{"id": "wall", "name": "Wall Tool", "price": 15, "cat": "walls", "room": "all", "swatches": [Color("#F4EFE6"), Color("#B8CBB8"), Color("#C67D63")], "kind": "wall"},
		{"id": "room", "name": "Room Tool", "price": 60, "cat": "walls", "room": "all", "swatches": [Color("#F4EFE6"), Color("#B8CBB8"), Color("#C67D63")], "kind": "room"},
		{"id": "wall_timber_plaster", "name": "Timber & Plaster", "price": 16, "cat": "wall_paint", "room": "all", "swatches": [Color("#F5F0E6"), Color("#EFEAE0")], "kind": "wall_paint"},
		{"id": "wall_plaster", "name": "Plaster White", "price": 10, "cat": "wall_paint", "room": "all", "swatches": [Color("#F4EFE6"), Color("#FFFDF9")], "kind": "wall_paint"},
		{"id": "wall_sage", "name": "Sage Paint", "price": 12, "cat": "wall_paint", "room": "all", "swatches": [Color("#B8CBB8"), Color("#9AB59A")], "kind": "wall_paint"},
		{"id": "wall_brick", "name": "Warm Brick", "price": 18, "cat": "wall_paint", "room": "all", "swatches": [Color("#C67D63"), Color("#A85D44")], "kind": "wall_paint"},
		{"id": "floor", "name": "Oak Planks", "price": 12, "cat": "floors", "room": "all", "tex": _tile_textures.get(TileSetBuilder.TILE_WOOD_FLOOR, null), "kind": "floor"},
		{"id": "stone_tile", "name": "Stone Tile", "price": 16, "cat": "floors", "room": "all", "tex": _tile_textures.get(TileSetBuilder.TILE_STONE_TILE, null), "kind": "floor"},
		{"id": "carpet", "name": "Cozy Carpet", "price": 14, "cat": "floors", "room": "all", "tex": _tile_textures.get(TileSetBuilder.TILE_CARPET, null), "kind": "floor"},
		{"id": "sidewalk", "name": "Sidewalk", "price": 8, "cat": "floors", "room": "outdoor", "tex": _tile_textures.get(TileSetBuilder.TILE_SIDEWALK, null), "kind": "floor"},
		{"id": "road", "name": "Asphalt Road", "price": 10, "cat": "floors", "room": "outdoor", "tex": _tile_textures.get(TileSetBuilder.TILE_ROAD, null), "kind": "floor"},
		{"id": "crosswalk", "name": "Crosswalk", "price": 12, "cat": "floors", "room": "outdoor", "tex": _tile_textures.get(TileSetBuilder.TILE_CROSSWALK, null), "kind": "floor"},
		{"id": "grass", "name": "Lush Grass", "price": 4, "cat": "floors", "room": "outdoor", "tex": _tile_textures.get(TileSetBuilder.TILE_GRASS, null), "kind": "floor"},
	]

	for oid: String in Interactables.CATALOG.keys():
		var d: Dictionary = Interactables.CATALOG[oid]
		all_items.append({
			"id": oid,
			"name": d["name_en"],
			"hanzi": d["hanzi"],
			"price": d["price"],
			"cat": d["category"],
			"room": d["room"],
			"swatches": d["swatches"],
			"kind": "asset",
		})

	var filtered: Array[Dictionary] = []
	for item: Dictionary in all_items:
		if not query.is_empty():
			var hay: String = (str(item["name"]) + " " + str(item.get("hanzi", "")) + " " + str(item["cat"])).to_lower()
			if not hay.contains(query):
				continue
		else:
			if _active_drawer_mode == "build":
				if item["cat"] != _active_subcat:
					continue
			elif _active_drawer_mode == "room":
				if item["room"] != _active_subcat and item["room"] != "all":
					continue
			elif _active_drawer_mode == "function":
				if _active_subcat != "all" and item["cat"] != _active_subcat:
					continue
		filtered.append(item)

	return filtered


func _create_visual_card(item: Dictionary) -> PanelContainer:
	var item_id: String = item["id"]
	var swatches: Array = item.get("swatches", [])
	var active_tint: Color = _selected_swatches.get(item_id, swatches[0] if not swatches.is_empty() else Color.WHITE)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(116.0, 96.0)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	card.add_child(vbox)

	# Clickable Visual Preview Area
	var preview_btn: Button = Button.new()
	preview_btn.custom_minimum_size = Vector2(104.0, 52.0)
	preview_btn.focus_mode = Control.FOCUS_NONE
	preview_btn.flat = true
	preview_btn.pressed.connect(func() -> void:
		var chosen_tint: Color = _selected_swatches.get(item_id, active_tint)
		_select_tool(item_id, chosen_tint)
	)
	vbox.add_child(preview_btn)

	var preview_canvas: _CardPreviewWidget = _CardPreviewWidget.new(item, active_tint)
	preview_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_btn.add_child(preview_canvas)

	# Name + § Price
	var name_lbl: Label = Label.new()
	name_lbl.text = "%s" % item["name"]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color", Color("#1F2937"))
	vbox.add_child(name_lbl)

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_row.add_theme_constant_override("separation", 4)
	vbox.add_child(bottom_row)

	var price_lbl: Label = Label.new()
	price_lbl.text = "§%d" % int(item["price"])
	price_lbl.add_theme_font_size_override("font_size", 10)
	price_lbl.add_theme_color_override("font_color", Color("#059669"))
	bottom_row.add_child(price_lbl)

	# Clickable Color Swatch Dots
	for sw: Color in swatches:
		var dot: Button = Button.new()
		dot.custom_minimum_size = Vector2(12.0, 12.0)
		dot.focus_mode = Control.FOCUS_NONE
		var dot_style: StyleBoxFlat = StyleBoxFlat.new()
		dot_style.bg_color = sw
		dot_style.corner_radius_top_left = 6
		dot_style.corner_radius_top_right = 6
		dot_style.corner_radius_bottom_left = 6
		dot_style.corner_radius_bottom_right = 6
		dot_style.border_width_left = 1
		dot_style.border_width_top = 1
		dot_style.border_width_right = 1
		dot_style.border_width_bottom = 1
		dot_style.border_color = Color("#64748B")
		dot.add_theme_stylebox_override("normal", dot_style)
		dot.add_theme_stylebox_override("hover", dot_style)
		dot.pressed.connect(func() -> void:
			_selected_swatches[item_id] = sw
			preview_canvas.set_tint(sw)
			_select_tool(item_id, sw)
		)
		bottom_row.add_child(dot)

	return card


func _build_needs_hud() -> void:
	_needs_panel = PanelContainer.new()
	_needs_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_needs_panel.offset_left = -268.0
	_needs_panel.offset_top = 96.0
	_needs_panel.offset_right = -16.0
	_needs_panel.offset_bottom = 316.0

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.97, 0.98, 1.0, 0.92)
	panel_style.corner_radius_top_left = 16
	panel_style.corner_radius_top_right = 16
	panel_style.corner_radius_bottom_left = 16
	panel_style.corner_radius_bottom_right = 16
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.80, 0.84, 0.90, 0.95)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.14)
	panel_style.shadow_size = 8
	panel_style.content_margin_left = 14
	panel_style.content_margin_right = 14
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	_needs_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_needs_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_needs_panel.add_child(vbox)

	var header: Label = Label.new()
	header.text = "SIM NEEDS · 状态"
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", Color("#1F2937"))
	vbox.add_child(header)

	for need_name: String in ["Hunger", "Energy", "Bladder", "Hygiene", "Fun", "Social"]:
		_needs_values[need_name] = 90.0

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var lbl: Label = Label.new()
		lbl.text = need_name
		lbl.custom_minimum_size = Vector2(64.0, 18.0)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#374151"))
		row.add_child(lbl)

		var bar: ProgressBar = ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = 90.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(146.0, 14.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var bg_style: StyleBoxFlat = StyleBoxFlat.new()
		bg_style.bg_color = Color("#E2E8F0")
		bg_style.corner_radius_top_left = 6
		bg_style.corner_radius_top_right = 6
		bg_style.corner_radius_bottom_left = 6
		bg_style.corner_radius_bottom_right = 6
		bar.add_theme_stylebox_override("background", bg_style)

		var fill_style: StyleBoxFlat = StyleBoxFlat.new()
		fill_style.bg_color = NEED_GREEN
		fill_style.corner_radius_top_left = 6
		fill_style.corner_radius_top_right = 6
		fill_style.corner_radius_bottom_left = 6
		fill_style.corner_radius_bottom_right = 6
		bar.add_theme_stylebox_override("fill", fill_style)

		row.add_child(bar)
		_needs_bars[need_name] = bar
		_needs_fills[need_name] = fill_style


func _update_need_bar_visual(need_name: String, val: float) -> void:
	var bar: ProgressBar = _needs_bars[need_name]
	var fill: StyleBoxFlat = _needs_fills[need_name]
	bar.value = val
	var t: float = clampf(val / 100.0, 0.0, 1.0)
	if t > 0.5:
		fill.bg_color = NEED_YELLOW.lerp(NEED_GREEN, (t - 0.5) * 2.0)
	else:
		fill.bg_color = NEED_RED.lerp(NEED_YELLOW, t * 2.0)


func _create_pill_button(label_text: String) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0.0, 34.0)
	btn.focus_mode = Control.FOCUS_NONE
	return btn


func _create_separator() -> VSeparator:
	var sep: VSeparator = VSeparator.new()
	sep.custom_minimum_size = Vector2(2.0, 22.0)
	return sep


func _apply_pill_button_style(btn: Button, active: bool) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = SIMS_BLUE if active else Color(0.95, 0.96, 0.98, 0.95)
	normal.corner_radius_top_left = 14
	normal.corner_radius_top_right = 14
	normal.corner_radius_bottom_left = 14
	normal.corner_radius_bottom_right = 14
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.border_color = SIMS_BLUE if active else Color("#D8DEE9")
	normal.content_margin_left = 10
	normal.content_margin_right = 10

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = SIMS_BLUE.lightened(0.12) if active else Color("#E5E9F0")

	var disabled_style: StyleBoxFlat = normal.duplicate()
	disabled_style.bg_color = Color(0.90, 0.91, 0.93, 0.45)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled_style)

	var font_col: Color = Color.WHITE if active else Color("#1F2937")
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color("#9CA3AF"))
	btn.add_theme_font_size_override("font_size", 11)


func _apply_card_style(card: PanelContainer, active: bool) -> void:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color("#EAF2FE") if active else Color.WHITE
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_left = 12
	st.corner_radius_bottom_right = 12
	st.border_width_left = 3 if active else 1
	st.border_width_top = 3 if active else 1
	st.border_width_right = 3 if active else 1
	st.border_width_bottom = 3 if active else 2
	st.border_color = SIMS_BLUE if active else Color("#D8DEE9")
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	card.add_theme_stylebox_override("normal", st)
	card.add_theme_stylebox_override("panel", st)


func _apply_mode_button_style(base_color: Color) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = base_color
	normal.corner_radius_top_left = 16
	normal.corner_radius_top_right = 16
	normal.corner_radius_bottom_left = 16
	normal.corner_radius_bottom_right = 16
	normal.content_margin_left = 14
	normal.content_margin_right = 14

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = base_color.lightened(0.12)

	_mode_btn.add_theme_stylebox_override("normal", normal)
	_mode_btn.add_theme_stylebox_override("hover", hover)
	_mode_btn.add_theme_stylebox_override("pressed", hover)
	_mode_btn.add_theme_color_override("font_color", Color.WHITE)
	_mode_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_mode_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	_mode_btn.add_theme_font_size_override("font_size", 12)


class _CardPreviewWidget extends Control:
	var _item: Dictionary
	var _tint: Color

	func _init(item: Dictionary, tint: Color) -> void:
		_item = item
		_tint = tint

	func set_tint(new_tint: Color) -> void:
		_tint = new_tint
		queue_redraw()

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var kind: String = str(_item.get("kind", "asset"))
		if kind == "asset":
			draw_set_transform(center, 0.0, Vector2(0.76, 0.76))
			Interactables.draw_asset(self, _item["id"], _tint, 0.0, false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif kind == "wall":
			draw_line(center + Vector2(-34.0, 0.0), center + Vector2(34.0, 0.0), Color("#333842"), 12.0)
			draw_line(center + Vector2(-34.0, 0.0), center + Vector2(34.0, 0.0), _tint, 8.0)
		elif kind == "room":
			draw_rect(Rect2(center.x - 24.0, center.y - 16.0, 48.0, 32.0), Color("#D4A373"), true)
			draw_rect(Rect2(center.x - 24.0, center.y - 16.0, 48.0, 32.0), Color("#333842"), false, 4.0)
		elif kind == "wall_paint":
			draw_rect(Rect2(center.x - 22.0, center.y - 18.0, 44.0, 36.0), _tint, true)
			draw_rect(Rect2(center.x - 22.0, center.y - 18.0, 44.0, 36.0), Color("#64748B"), false, 2.0)
		elif kind == "floor":
			var tex: Texture2D = _item.get("tex", null)
			if tex != null:
				draw_texture_rect(tex, Rect2(center.x - 20.0, center.y - 20.0, 40.0, 40.0), false)
