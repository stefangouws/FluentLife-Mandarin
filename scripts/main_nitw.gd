extends Node2D
## Fluent Life — 100% Code-Drawn Night-in-the-Woods × Cozy Autumn Shanghai Vertical Slice.
## Zero PNGs / Zero Image Gen: articulated vector humans, triple-jump platforming,
## interactive fluttering ginkgo leaves, swaying bamboo, and NitW black speech-bubble Mandarin!

const NitWHumanRig = preload("res://scripts/nitw_human_rig.gd")
const NitWLeafSystem = preload("res://scripts/nitw_leaf_system.gd")
const NitWSpeechBubble = preload("res://scripts/nitw_speech_bubble.gd")
const NitWParallaxStage = preload("res://scripts/nitw_parallax_stage.gd")
const SideHUD = preload("res://scripts/side_hud.gd")
const WorldClock = preload("res://scripts/world_clock.gd")
const StartAudioHooks = preload("res://scripts/start_audio_hooks.gd")
const StreetAmbienceDirector = preload("res://scripts/street_ambience_director.gd")
const StartScreenUI = preload("res://scripts/start_screen_ui.gd")
const IntroSequence = preload("res://scripts/intro_sequence.gd")
const LanguageDisplayManager = preload("res://scripts/language_display_manager.gd")
const DictaphoneOverlay = preload("res://scripts/dictaphone_overlay.gd")
const MahjongMinigame = preload("res://scripts/mahjong_minigame.gd")
const CainiaoKeypadUI = preload("res://scripts/cainiao_keypad_ui.gd")
const DiglotSlotEngine = preload("res://scripts/diglot_slot_engine.gd")
const VoiceAudioEngine = preload("res://scripts/voice_audio_engine.gd")
const DialogueManager = preload("res://scripts/dialogue_manager.gd")
const MobileControlsUI = preload("res://scripts/mobile_controls_ui.gd")

const SAVE_PATH: String = "user://fluent_life_save.json"
const SETTINGS_PATH: String = "user://fluent_life_settings.json"

const WALK_SPEED: float = 285.0
const RUN_SPEED: float = 420.0
const ACCEL: float = 1900.0
const FRICTION: float = 2100.0
const GRAVITY: float = 1480.0
const JUMP_VELS: Array[float] = [-540.0, -625.0, -725.0] # NitW triple-hop momentum!

var _world: NitWParallaxStage
var _ambience: StreetAmbienceDirector
var _leaves: NitWLeafSystem
var _player: NitWHumanRig
var _camera: Camera2D
var _hud: SideHUD
var _world_clock: WorldClock
var _npc_bubble: NitWSpeechBubble
var _player_bubble: NitWSpeechBubble
var _prompt_badge: PanelContainer
var _prompt_lbl: Label
var _audio_hooks: StartAudioHooks
var _start_ui: StartScreenUI
var _intro: IntroSequence
var _lang_mgr: LanguageDisplayManager
var _dictaphone_ui: DictaphoneOverlay
var _mahjong_ui: MahjongMinigame
var _cainiao_ui: CainiaoKeypadUI
var _diglot: DiglotSlotEngine
var _voice_engine: VoiceAudioEngine
var _dialogue_mgr: DialogueManager
var _mobile_ui: MobileControlsUI
var _mobile_jump_queued: bool = false
var _awaiting_npc_reply: bool = false
var _reply_tween: Tween = null
var _tod_tint: CanvasModulate
var _auntie_entry_ref: Dictionary = {}
var _yesno_step: int = 0
var _highlighted_npc: NitWHumanRig = null
var _choice_hints_used: int = 0
var _choice_opened_t: float = 0.0

var _mode: String = "start_screen" # "start_screen" | "intro" | "playing"
var _settings: Dictionary = {
	"audio_enabled": true,
	"master_volume": 0.85,
	"show_hints": true,
	"voiceover_enabled": true,
	"device_mode": "",
}
var _save_data: Dictionary = {}

var _scene_id: String = "street"
var _scene_meta: Dictionary = {}
var _is_transitioning: bool = false

# Player NitW physics state
var _vel: Vector2 = Vector2.ZERO
var _is_grounded: bool = true
var _coyote_timer: float = 0.0
var _hop_combo: int = 0
var _hop_reset_timer: float = 0.0
var _drop_through_timer: float = 0.0
var _leaf_step_timer: float = 0.0

# Gameplay progression state
var _money_rmb: int = 120
var _energy: float = 85.0
var _rice_state: String = "idle"
var _rice_timer: float = 0.0
var _objectives_done: Dictionary = {}
var _affinity: Dictionary = {"auntie_wang": 30, "lin_hao": 30, "su_qing": 20, "old_zhou": 25}

# Scene NPCs & active conversation
var _npcs: Array[Dictionary] = [] # [{id, name_zh, name_en, fav_drink, fav_zh, node, patrol_min, patrol_max, patrol_dir, idle_t}]
var _nearest_target: Dictionary = {}
var _in_dialogue: bool = false
var _active_speaker_id: String = ""
var _active_speaker_node: NitWHumanRig = null
var _active_choices: Array[Dictionary] = []


func _ready() -> void:
	_lang_mgr = LanguageDisplayManager.new()
	_lang_mgr.name = "LanguageDisplayManager"
	_lang_mgr.case_state_changed.connect(func(_b: String) -> void: _refresh_case_objective_hud())
	_lang_mgr.tape_word_discovered.connect(func(_wid: String) -> void:
		if _hud != null:
			_hud.set_dictaphone_pulse(true, "New Word!")
	)
	add_child(_lang_mgr)

	_voice_engine = VoiceAudioEngine.new()
	_voice_engine.name = "VoiceAudioEngine"
	_voice_engine.voice_started.connect(func(_nid: String) -> void:
		if _npc_bubble != null:
			_npc_bubble.set_voice_playing(true)
		if _dialogue_mgr != null:
			_dialogue_mgr.set_npc_speaking(true)
	)
	_voice_engine.voice_finished.connect(func(_nid: String) -> void:
		if _npc_bubble != null:
			_npc_bubble.set_voice_playing(false)
		if _dialogue_mgr != null:
			_dialogue_mgr.set_npc_speaking(false)
	)
	add_child(_voice_engine)

	_diglot = DiglotSlotEngine.new()
	_diglot.name = "DiglotSlotEngine"
	add_child(_diglot)
	_diglot.setup(_lang_mgr)

	_dialogue_mgr = DialogueManager.new()
	_dialogue_mgr.name = "DialogueManager"
	add_child(_dialogue_mgr)
	_dialogue_mgr.setup(_lang_mgr, _diglot, _voice_engine)

	_world = NitWParallaxStage.new()
	_world.name = "NitWParallaxStage"
	_world.z_index = 0
	add_child(_world)
	_world.set_language_manager(_lang_mgr)

	_tod_tint = CanvasModulate.new()
	_tod_tint.name = "TimeOfDayTint"
	_tod_tint.color = Color.WHITE
	add_child(_tod_tint)

	_audio_hooks = StartAudioHooks.new()
	_audio_hooks.name = "StartAudioHooks"
	add_child(_audio_hooks)

	_ambience = StreetAmbienceDirector.new()
	_ambience.name = "StreetAmbienceDirector"
	_ambience.chatter_hovered.connect(func(idx: int) -> void:
		_audio_hooks.play_chatter_snippet(idx)
	)
	_ambience.wind_gust_triggered.connect(func(cx: float) -> void:
		if _leaves != null:
			_leaves.trigger_wind_gust(cx)
		_audio_hooks.play_wind_gust()
	)
	add_child(_ambience)

	_player = NitWHumanRig.new()
	_player.setup(NitWHumanRig.make_preset("player"), 1)
	_player.z_index = 25
	add_child(_player)

	_leaves = NitWLeafSystem.new()
	_leaves.name = "GinkgoLeaves"
	_leaves.z_index = 38
	add_child(_leaves)

	_npc_bubble = NitWSpeechBubble.new()
	_npc_bubble.name = "NPCSpeechBubble"
	_npc_bubble.voice_replay_requested.connect(func() -> void:
		if _voice_engine != null:
			_voice_engine.replay_last()
	)
	add_child(_npc_bubble)

	_player_bubble = NitWSpeechBubble.new()
	_player_bubble.name = "PlayerChoiceBubble"
	_player_bubble.choice_picked.connect(_on_choice_picked)
	_player_bubble.planning_hint_requested.connect(_on_planning_hint_requested)
	add_child(_player_bubble)

	_build_inworld_prompt()

	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_bottom = 720
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.5
	add_child(_camera)
	_camera.make_current()

	_world_clock = WorldClock.new()
	_world_clock.name = "WorldClock"
	_world_clock.set_time(4, 17, 15) # Golden autumn dusk!
	add_child(_world_clock)
	_world_clock.minute_changed.connect(func(_d: int, _h: int, _m: int) -> void:
		_hud.set_clock(_world_clock.get_display_text())
		var tf: float = _world_clock.get_time_float()
		_world.set_time_hour(tf)
		_apply_time_of_day_tint(tf)
	)

	_hud = SideHUD.new()
	_hud.name = "SideHUD"
	_hud.visible = false # Revealed seamlessly after Start Screen / IntroSequence!
	add_child(_hud)
	_hud.set_language_manager(_lang_mgr)
	_hud.set_clock(_world_clock.get_display_text())
	_hud.set_money(_money_rmb)
	_hud.set_energy(_energy)
	_hud.speed_toggled.connect(func() -> void:
		var spd: float = _world_clock.cycle_speed()
		_hud.set_speed(spd)
		_hud.show_toast("Clock Speed: %d×" % int(spd), 1.3)
	)
	_hud.dictaphone_open_requested.connect(func() -> void:
		if _dictaphone_ui != null and _dictaphone_ui.visible:
			_dictaphone_ui.close_dictaphone()
		else:
			_open_case01_dictaphone()
	)
	_hud.prompt_activated.connect(func() -> void:
		if not _in_dialogue and not _nearest_target.is_empty() and not _is_modal_overlay_open():
			_interact_with(_nearest_target)
	)

	_dictaphone_ui = DictaphoneOverlay.new()
	_dictaphone_ui.name = "DictaphoneOverlay"
	add_child(_dictaphone_ui)
	_dictaphone_ui.setup(_lang_mgr)
	_dictaphone_ui.beat1_matched.connect(_on_dictaphone_beat1_matched)
	_dictaphone_ui.overlay_closed.connect(func() -> void:
		if _player != null:
			_player.is_holding_dictaphone = false
	)

	_mahjong_ui = MahjongMinigame.new()
	_mahjong_ui.name = "MahjongMinigame"
	add_child(_mahjong_ui)
	_mahjong_ui.setup(_lang_mgr)
	_mahjong_ui.mahjong_completed.connect(_on_mahjong_completed)

	_cainiao_ui = CainiaoKeypadUI.new()
	_cainiao_ui.name = "CainiaoKeypadUI"
	add_child(_cainiao_ui)
	_cainiao_ui.setup(_lang_mgr)
	_cainiao_ui.open_dictaphone_requested.connect(func() -> void:
		_open_case01_dictaphone("clerk_code_52143")
	)
	_cainiao_ui.case01_completed.connect(_on_case01_solved)

	_intro = IntroSequence.new()
	_intro.name = "IntroSequence"
	_intro.apartment_cutaway_requested.connect(_on_intro_apartment_cutaway)
	_intro.hud_reveal_requested.connect(_on_intro_hud_reveal)
	_intro.intro_finished.connect(_on_intro_finished)
	add_child(_intro)

	_load_settings_disk()
	_save_data = _load_save_disk()

	_load_scene("street", -1.0)
	var c_off: float = float(_scene_meta.get("center_offset", 0.0))

	# Frame Start Screen centered cleanly on FLUENT LIFE CAFE & ENGLISH CORNER (matches StartScreen.jpeg!)
	_mode = "start_screen"
	_player.visible = false
	_set_interactive_npcs_visible(false)
	_ambience.set_start_screen_cast_visible(true)
	_camera.position_smoothing_enabled = false
	_camera.position = Vector2(c_off + 1920.0, 360.0)
	_camera.reset_smoothing()

	# Sync Start Screen time-of-day tint with save file if one exists (default: glowing autumn twilight!)
	var start_hour: float = float(_save_data.get("time_hour", 17.25)) if not _save_data.is_empty() else 17.25
	_apply_time_of_day_tint(start_hour)
	_world.set_time_hour(start_hour)

	_start_ui = StartScreenUI.new()
	_start_ui.name = "StartScreenUI"
	add_child(_start_ui)
	_start_ui.configure(not _save_data.is_empty(), _settings)
	_start_ui.menu_item_focused.connect(func(vhook: String) -> void:
		_audio_hooks.play_menu_hover_tile_click()
		_audio_hooks.play_menu_voice(vhook)
	)
	_start_ui.settings_changed.connect(_on_settings_changed)
	_start_ui.new_game_requested.connect(_on_new_game_pressed)
	_start_ui.load_game_requested.connect(_on_load_game_pressed)

	_audio_hooks.apply_settings(bool(_settings["audio_enabled"]), bool(_settings["voiceover_enabled"]), float(_settings["master_volume"]))
	_audio_hooks.start_ambient_cafe_loop()

	_mobile_ui = MobileControlsUI.new()
	_mobile_ui.name = "MobileControlsUI"
	add_child(_mobile_ui)
	_mobile_ui.device_selected.connect(func(dev_mode: String) -> void:
		_settings["device_mode"] = dev_mode
		if _start_ui != null:
			_start_ui.input_blocked = false
			_start_ui.configure(not _save_data.is_empty(), _settings)
		_on_settings_changed(_settings)
		_hud.show_toast("Mobile Touch Controls enabled!" if dev_mode == "mobile" else "PC / Keyboard Controls enabled!", 2.4)
	)
	_mobile_ui.jump_pressed.connect(func() -> void:
		if _mode == "playing" and not _in_dialogue and not _is_modal_overlay_open():
			_mobile_jump_queued = true
	)
	_mobile_ui.interact_pressed.connect(func() -> void:
		if _mode == "playing" and not _in_dialogue and not _nearest_target.is_empty() and not _is_modal_overlay_open():
			_interact_with(_nearest_target)
	)
	_mobile_ui.dictaphone_pressed.connect(func() -> void:
		if _dictaphone_ui != null and _dictaphone_ui.visible:
			_dictaphone_ui.close_dictaphone()
		else:
			_open_case01_dictaphone()
	)
	_mobile_ui.phone_pressed.connect(func() -> void:
		if _hud != null:
			_hud.toggle_phone()
	)

	var saved_dev: String = str(_settings.get("device_mode", ""))
	if saved_dev == "pc" or saved_dev == "mobile":
		_mobile_ui.set_device_mode(saved_dev, false)
		_start_ui.input_blocked = false
	else:
		# Always ask PC vs Mobile on first launch!
		_start_ui.input_blocked = true
		_mobile_ui.show_device_prompt()


func _build_inworld_prompt() -> void:
	_prompt_badge = PanelContainer.new()
	_prompt_badge.z_index = 55
	_prompt_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_badge.visible = false
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color("#0D0F14")
	st.set_corner_radius_all(10)
	st.set_border_width_all(1)
	st.border_color = Color("#F6CE62")
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	_prompt_badge.add_theme_stylebox_override("panel", st)
	add_child(_prompt_badge)

	_prompt_lbl = Label.new()
	_prompt_lbl.add_theme_font_size_override("font_size", 12)
	_prompt_lbl.add_theme_color_override("font_color", Color.WHITE)
	_prompt_badge.add_child(_prompt_lbl)


func _load_scene(p_scene_id: String, spawn_x: float) -> void:
	_close_dialogue()
	for n_entry: Dictionary in _npcs:
		var n: NitWHumanRig = n_entry.get("node", null)
		if n != null and is_instance_valid(n):
			n.queue_free()
	_npcs.clear()

	_scene_id = p_scene_id
	_scene_meta = _world.load_scene(p_scene_id)
	var w: float = float(_scene_meta.get("width", 1600.0))
	var fy: float = float(_scene_meta.get("floor_y", 618.0))
	var c_off: float = float(_scene_meta.get("center_offset", 0.0))
	if spawn_x < 0.0:
		spawn_x = c_off + 1785.0

	_camera.limit_right = int(w)
	_player.is_sitting = false
	_player.position = Vector2(clampf(spawn_x, float(_scene_meta["walk_min_x"]), float(_scene_meta["walk_max_x"])), fy)
	_vel = Vector2.ZERO
	_is_grounded = true
	_camera.position = Vector2(_player.position.x, 360.0)

	var leaf_count: int = (320 if w > 6000.0 else (220 if w > 3000.0 else 110)) if p_scene_id == "street" else (0 if p_scene_id == "metro" else 10)
	_leaves.setup(w, fy, p_scene_id == "street", leaf_count)
	_hud.set_location(str(_scene_meta["title_zh"]), str(_scene_meta["title_en"]))

	if _ambience != null:
		_ambience.active_on_street = (p_scene_id == "street")
		_ambience.visible = (p_scene_id == "street")
		if p_scene_id == "street":
			_ambience.setup(c_off, fy)
			_ambience.show_english_hints = bool(_settings.get("show_hints", true))

	var e_off: float = c_off + 2560.0
	if p_scene_id == "street":
		# West Block (0..2560): Canal Bridge -> Bike/Tailor -> Bakery -> Pharmacy -> Barber -> Mahjong Park -> 24h Store -> Cainiao
		_spawn_npc("ah_jie", "阿杰", "Ah-Jie", "coffee", "热美式咖啡", 255.0, fy, 1, 180.0, 340.0, "")
		_spawn_npc("old_zhang", "老张", "Old Zhang", "water", "热茶水", 585.0, fy, 1, 540.0, 650.0, "")
		_spawn_npc("sister_mei", "梅姐", "Sister Mei", "milk_tea", "珍珠奶茶", 865.0, fy, 1, 825.0, 915.0, "")
		_spawn_npc("mantou", "馒头", "Mantou", "", "", 960.0, fy, -1, 810.0, 1045.0, "")
		_spawn_npc("doctor_fang", "方医生", "Doctor Fang", "water", "热茶水", 1155.0, fy, -1, 1110.0, 1210.0, "")
		_spawn_npc("uncle_wu", "吴叔", "Uncle Wu", "water", "热豆浆", 1320.0, fy, -1, 1300.0, 1350.0, "")
		_spawn_npc("master_li", "李师傅", "Master Li", "coffee", "热美式咖啡", 1455.0, fy, 1, 1425.0, 1495.0, "")
		_spawn_npc("auntie_wang", "王阿姨", "Auntie Wang", "water", "茉莉花茶", 1645.0, fy, 1, 1605.0, 1690.0, "")
		_spawn_npc("auntie_zhao", "赵阿姨", "Auntie Zhao", "water", "茉莉花茶", 1745.0, fy, -1, 1745.0, 1745.0, "", true)
		_spawn_npc("uncle_sun", "孙叔", "Uncle Sun", "water", "绿茶", 1835.0, fy, -1, 1835.0, 1835.0, "", true)
		_spawn_npc("ah_ming", "阿明", "Ah-Ming", "coffee", "热美式咖啡", 2080.0, fy, -1, 2030.0, 2140.0, "")
		_spawn_npc("xiao_liu", "小刘", "Xiao Liu", "coffee", "热美式咖啡", 2405.0, fy, -1, 2360.0, 2460.0, "")

		# Center Block (c_off..c_off+2560): Apartment 402 -> Delivery Lane -> Fluent Life Café
		_spawn_npc("old_zhou", "老周", "Old Zhou", "water", "热茶水", c_off + 475.0, fy, 1, c_off + 380.0, c_off + 580.0, "")
		_spawn_npc("xiao_bao", "小宝", "Xiao Bao", "milk_tea", "珍珠奶茶", c_off + 1220.0, fy, 1, c_off + 920.0, c_off + 1580.0, "")
		_spawn_npc("mr_chen", "陈先生", "Mr. Chen", "coffee", "热美式咖啡", c_off + 2055.0, fy, -1, c_off + 1960.0, c_off + 2140.0, "coffee")

		# East Block (e_off..e_off+2560): Sichuan Skewers -> Baozi Stand -> Metro
		if w > 5200.0:
			_spawn_npc("boss_ma", "马老板", "Boss Ma", "water", "冰水", e_off + 1540.0, fy, -1, e_off + 1480.0, e_off + 1600.0, "")
	elif p_scene_id == "cafe":
		_spawn_npc("lin_hao", "林浩", "Lin Hao", "coffee", "热美式咖啡", 836.0, fy - 14.0, -1, 836.0, 836.0, "")
		_spawn_npc("su_qing", "苏晴", "Su Qing", "milk_tea", "珍珠奶茶", 522.0, fy, -1, 522.0, 522.0, "milk_tea", true)
	elif p_scene_id == "metro":
		_spawn_npc("mr_chen", "陈先生", "Mr. Chen", "coffee", "热美式咖啡", 815.0, fy, -1, 815.0, 815.0, "coffee", true)


func _spawn_npc(id: String, zh: String, en: String, fav: String, fav_zh: String, x: float, y: float, dir: int, pmin: float, pmax: float, held: String = "", sitting: bool = false) -> void:
	var npc: NitWHumanRig = NitWHumanRig.new()
	npc.setup(NitWHumanRig.make_preset(id), dir)
	npc.position = Vector2(x, y)
	npc.held_item = held
	npc.is_sitting = sitting
	# Lin Hao stands behind Café Counter (z=22); all other NPCs walk/sit in front at z=24!
	npc.z_index = 8 if id == "lin_hao" else 24
	npc.visible = (_mode == "playing")
	add_child(npc)
	_npcs.append({
		"id": id, "name_zh": zh, "name_en": en,
		"fav_drink": fav, "fav_zh": fav_zh,
		"node": npc, "pmin": pmin, "pmax": pmax, "pdir": dir, "idle_t": randf_range(1.5, 4.0),
	})


func _process(delta: float) -> void:
	if _mode == "start_screen":
		if _mobile_ui != null:
			_mobile_ui.update_state(_mode, false, false)
		_update_npcs(delta)
		return
	if _mode == "intro":
		if _mobile_ui != null:
			_mobile_ui.update_state(_mode, false, false)
			if _intro != null:
				_intro.external_skip_held = _mobile_ui.skip_held
		_update_npcs(delta)
		return

	if _rice_state == "cooking":
		_rice_timer += delta
		if _rice_timer >= 3.5:
			_rice_state = "cooked"
			_world.set_rice_led(Color("#F59E0B"))
			_hud.show_toast("米饭熟了! Steamed rice is ready at the Rice Cooker (电饭锅)!", 3.5)

	_energy = maxf(0.0, _energy - 0.10 * delta)
	_hud.set_energy(_energy)

	if _mobile_ui != null:
		_mobile_ui.update_state(_mode, _is_modal_overlay_open(), _in_dialogue)
		if _intro != null:
			_intro.external_skip_held = _mobile_ui.skip_held
		if _hud != null:
			_mobile_ui.set_tape_pulse(_hud._dict_pulse_active)

	if not _is_transitioning and not _is_modal_overlay_open():
		_update_player_physics(delta)
		_update_npcs(delta)
		_update_nearest_interactable()
	elif _is_modal_overlay_open():
		_player.move_speed_ratio = 0.0
		_prompt_badge.visible = false

	# Smooth NitW camera follow
	_camera.position = _camera.position.lerp(Vector2(_player.position.x, 360.0), minf(1.0, 7.0 * delta))

	# Keep active dialogue bubbles anchored cleanly if player walks away
	if _in_dialogue and _active_speaker_node != null and is_instance_valid(_active_speaker_node):
		if absf(_player.position.x - _active_speaker_node.position.x) > 360.0:
			_close_dialogue()


func _update_player_physics(delta: float) -> void:
	var floor_y: float = float(_scene_meta.get("floor_y", 618.0))
	var min_x: float = float(_scene_meta.get("walk_min_x", 90.0))
	var max_x: float = float(_scene_meta.get("walk_max_x", 2100.0))

	if _drop_through_timer > 0.0:
		_drop_through_timer -= delta
	if _hop_reset_timer > 0.0:
		_hop_reset_timer -= delta
		if _hop_reset_timer <= 0.0:
			_hop_combo = 0

	var move_in: float = 0.0
	if not _in_dialogue:
		if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
			move_in -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
			move_in += 1.0
		if _mobile_ui != null and _mobile_ui.device_mode == "mobile" and absf(_mobile_ui.move_axis_x) > 0.01:
			move_in = clampf(move_in + _mobile_ui.move_axis_x, -1.0, 1.0)

	var sprinting: bool = Input.is_key_pressed(KEY_SHIFT) or (_mobile_ui != null and _mobile_ui.device_mode == "mobile" and _mobile_ui.is_sprinting)
	var max_spd: float = RUN_SPEED if sprinting else WALK_SPEED

	if absf(move_in) > 0.01:
		if _player.is_sitting:
			_player.is_sitting = false
		_vel.x = move_toward(_vel.x, move_in * max_spd, ACCEL * delta)
		_player.facing = 1 if move_in > 0.0 else -1
	else:
		_vel.x = move_toward(_vel.x, 0.0, FRICTION * delta)

	# Coyote time + Jump input
	if _is_grounded:
		_coyote_timer = 0.12
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# Drop through one-way platforms (S / Down + Space)
	var jump_pressed: bool = (not _in_dialogue) and (_mobile_jump_queued or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up") or (Input.is_key_pressed(KEY_SPACE) and _coyote_timer > 0.0 and _vel.y >= 0.0))
	_mobile_jump_queued = false
	if jump_pressed and _coyote_timer > 0.0:
		if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
			if _player.position.y < floor_y - 4.0:
				_drop_through_timer = 0.24
				_is_grounded = false
				_coyote_timer = 0.0
				_player.position.y += 4.0
		else:
			if _player.is_sitting:
				_player.is_sitting = false
			var jv: float = JUMP_VELS[clampi(_hop_combo, 0, JUMP_VELS.size() - 1)]
			_vel.y = jv
			_is_grounded = false
			_coyote_timer = 0.0
			_hop_combo = (_hop_combo + 1) % JUMP_VELS.size()
			_hop_reset_timer = 0.85
			_player.trigger_jump_squash()
			_leaves.disturb_at(_player.position.x, _player.position.y, _vel.x * 0.6, 1.35)

	var prev_y: float = _player.position.y
	if not _is_grounded:
		_vel.y = minf(_vel.y + GRAVITY * delta, 980.0)

	_player.position.x = clampf(_player.position.x + _vel.x * delta, min_x, max_x)
	_player.position.y += _vel.y * delta

	# Ground & one-way platform landing check
	var landed: bool = false
	var target_ground: float = floor_y
	if _drop_through_timer <= 0.0 and _vel.y >= 0.0:
		for plat: Dictionary in _scene_meta.get("platforms", []):
			if _player.position.x >= float(plat["x1"]) and _player.position.x <= float(plat["x2"]):
				var py: float = float(plat["y"])
				if prev_y <= py + 6.0 and _player.position.y >= py:
					target_ground = minf(target_ground, py)

	if _player.position.y >= target_ground:
		if not _is_grounded and _vel.y > 180.0:
			landed = true
		_player.position.y = target_ground
		_vel.y = 0.0
		_is_grounded = true
	else:
		# Check if walked off a platform edge
		var on_plat: bool = false
		for plat: Dictionary in _scene_meta.get("platforms", []):
			if _player.position.x >= float(plat["x1"]) and _player.position.x <= float(plat["x2"]) and absf(_player.position.y - float(plat["y"])) < 4.0:
				on_plat = true
				break
		if not on_plat and _player.position.y < floor_y - 2.0:
			_is_grounded = false

	if landed:
		_player.trigger_land_squash()
		_leaves.disturb_at(_player.position.x, _player.position.y, _vel.x, 1.65)

	# Continuous interactive leaf bursts & bamboo rustling while running!
	if _is_grounded and absf(_vel.x) > 45.0:
		_leaf_step_timer -= delta
		if _leaf_step_timer <= 0.0:
			_leaf_step_timer = 0.06 if sprinting else 0.11
			_leaves.disturb_at(_player.position.x, _player.position.y, _vel.x, 1.25 if sprinting else 0.85)
		_world.rustle_bamboo_at(_player.position.x, _vel.x)

	_player.is_grounded = _is_grounded
	_player.vel_y = _vel.y
	_player.move_speed_ratio = clampf(absf(_vel.x) / WALK_SPEED, 0.0, 1.35)


func _update_npcs(delta: float) -> void:
	for entry: Dictionary in _npcs:
		var npc: NitWHumanRig = entry["node"]
		if not is_instance_valid(npc):
			continue
		if _in_dialogue and _active_speaker_node == npc:
			npc.move_speed_ratio = 0.0
			npc.facing = 1 if _player.position.x > npc.position.x else -1
			continue
		if npc.is_sitting or absf(float(entry["pmax"]) - float(entry["pmin"])) < 8.0:
			npc.move_speed_ratio = 0.0
			continue

		if float(entry["idle_t"]) > 0.0:
			entry["idle_t"] = float(entry["idle_t"]) - delta
			npc.move_speed_ratio = 0.0
			continue

		var dir: int = int(entry["pdir"])
		var speed: float = 115.0
		npc.position.x += float(dir) * speed * delta
		npc.facing = dir
		npc.move_speed_ratio = 0.55
		_leaves.disturb_at(npc.position.x, npc.position.y, float(dir) * speed, 0.55)
		_world.rustle_bamboo_at(npc.position.x, float(dir) * speed)

		if npc.position.x <= float(entry["pmin"]):
			entry["pdir"] = 1
			entry["idle_t"] = randf_range(2.0, 4.5)
		elif npc.position.x >= float(entry["pmax"]):
			entry["pdir"] = -1
			entry["idle_t"] = randf_range(2.0, 4.5)


func _update_nearest_interactable() -> void:
	_nearest_target = {}
	if _in_dialogue:
		_prompt_badge.visible = false
		_clear_interactive_highlights()
		return

	var best_d: float = 125.0
	var anchor_pos: Vector2 = Vector2.ZERO
	var badge_txt: String = ""
	var hl_npc: NitWHumanRig = null
	var hl_prop_id: String = ""

	for entry: Dictionary in _npcs:
		var npc: NitWHumanRig = entry["node"]
		if not is_instance_valid(npc):
			continue
		var d: float = _player.position.distance_to(npc.position)
		if d < best_d:
			best_d = d
			_nearest_target = {"type": "npc", "entry": entry}
			hl_npc = npc
			hl_prop_id = ""
			anchor_pos = npc.position + Vector2(0.0, npc.get_head_top_y() - 18.0)
			var is_mob_p: bool = (_mobile_ui != null and _mobile_ui.device_mode == "mobile")
			badge_txt = ("TAP · TALK · %s" if is_mob_p else "[E] TALK · %s") % str(entry["name_en"])

	for prop: Dictionary in _scene_meta.get("interactables", []):
		var p_pos: Vector2 = Vector2(float(prop["x"]), float(prop["y"]))
		var d2: float = _player.position.distance_to(p_pos)
		if d2 < best_d:
			best_d = d2
			_nearest_target = {"type": "prop", "prop": prop}
			hl_npc = null
			hl_prop_id = str(prop.get("id", ""))
			anchor_pos = p_pos + Vector2(0.0, -155.0)
			var disp_name: String = str(prop["en"])
			var iid: String = str(prop.get("item_id", ""))
			if not iid.is_empty() and _lang_mgr != null:
				var st_lvl: int = _lang_mgr.get_stage(iid)
				var it_d: Dictionary = _lang_mgr.get_item(iid)
				if st_lvl == 2:
					disp_name = "%s (%s)" % [str(it_d.get("english", disp_name)), str(it_d.get("pinyin", ""))]
				elif st_lvl >= 3:
					disp_name = str(it_d.get("hanzi", disp_name))
			var is_mob_pr: bool = (_mobile_ui != null and _mobile_ui.device_mode == "mobile")
			badge_txt = ("TAP · %s · %s" if is_mob_pr else "[E] %s · %s") % [str(prop["verb"]), disp_name]

	if _highlighted_npc != hl_npc:
		if _highlighted_npc != null and is_instance_valid(_highlighted_npc):
			_highlighted_npc.set_rim_highlight(false)
		_highlighted_npc = hl_npc
		if _highlighted_npc != null and is_instance_valid(_highlighted_npc):
			_highlighted_npc.set_rim_highlight(true)
	if _world != null and _world.has_method("set_prop_highlight"):
		_world.call("set_prop_highlight", hl_prop_id)

	if _nearest_target.is_empty():
		_prompt_badge.visible = false
		if _mobile_ui != null:
			_mobile_ui.set_interact_available(false)
	else:
		_prompt_lbl.text = badge_txt
		_prompt_badge.visible = true
		_prompt_badge.reset_size()
		var sz: Vector2 = _prompt_badge.get_combined_minimum_size()
		_prompt_badge.position = Vector2(anchor_pos.x - sz.x * 0.5, anchor_pos.y - sz.y)
		if _mobile_ui != null:
			var act_lbl: String = "TALK" if str(_nearest_target.get("type", "")) == "npc" else str(_nearest_target["prop"].get("verb", "USE"))
			_mobile_ui.set_interact_available(true, act_lbl)


func _clear_interactive_highlights() -> void:
	if _highlighted_npc != null and is_instance_valid(_highlighted_npc):
		_highlighted_npc.set_rim_highlight(false)
	_highlighted_npc = null
	if _world != null and _world.has_method("set_prop_highlight"):
		_world.call("set_prop_highlight", "")


func _unhandled_input(event: InputEvent) -> void:
	if _mode == "start_screen" or _mode == "intro" or _is_transitioning:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			if _dictaphone_ui != null and _dictaphone_ui.visible:
				if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_R:
					_dictaphone_ui.close_dictaphone()
				return
			if _mahjong_ui != null and _mahjong_ui.visible:
				return
			if _cainiao_ui != null and _cainiao_ui.visible:
				if ke.keycode == KEY_ESCAPE:
					_cainiao_ui.close_locker()
				elif ke.keycode == KEY_R:
					_open_case01_dictaphone("clerk_code_52143")
				return
			if _hud != null and _hud._phone_ui != null and _hud._phone_ui.visible:
				if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_TAB or ke.keycode == KEY_P:
					_hud.toggle_phone(false)
				return
			if _in_dialogue:
				match ke.keycode:
					KEY_1, KEY_2, KEY_3, KEY_4:
						var idx: int = ke.keycode - KEY_1
						if idx < _active_choices.size():
							_on_choice_picked(idx)
						return
					KEY_ESCAPE:
						_close_dialogue()
						return
			else:
				if ke.keycode == KEY_R:
					_open_case01_dictaphone()
					return
				elif (ke.keycode == KEY_E or ke.keycode == KEY_F) and not _nearest_target.is_empty():
					_interact_with(_nearest_target)
					return
				elif ke.keycode == KEY_TAB or ke.keycode == KEY_P:
					_hud.toggle_phone()
					return


func _interact_with(t: Dictionary) -> void:
	if t["type"] == "npc":
		_start_npc_conversation(t["entry"])
		return
	var p: Dictionary = t["prop"]
	_hud.unlock_vocab_word(str(p["id"]), str(p["zh"]), str(p["py"]), str(p["en"]))

	match str(p["kind"]):
		"door":
			_transition_to_scene(str(p["target_scene"]), float(p["spawn_x"]))
		"barista":
			for e: Dictionary in _npcs:
				if str(e["id"]) == "lin_hao":
					_start_npc_conversation(e)
					return
		"seat":
			_player.position.x = float(p["x"])
			_player.is_sitting = true
			_player.facing = int(p.get("seat_facing", 1))
			_energy = minf(100.0, _energy + 12.0)
			_hud.set_energy(_energy)
			_hud.show_toast("坐下休息 · Sitting down (A/D or Space to stand up)", 2.6)
		"bed":
			_energy = minf(100.0, _energy + 40.0)
			_hud.set_energy(_energy)
			_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "睡得好香！", "Shuì de hǎo xiāng!", "What a cozy nap! (+40 Energy)", 3.0)
		"cupboard":
			_player.held_item = "uncooked_rice"
			_hud.set_held_item("uncooked_rice")
			_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "拿生米！", "Ná shēngmǐ!", "Got uncooked rice — head to the Rice Cooker!", 3.2)
		"rice_cooker":
			if _rice_state == "idle":
				if _player.held_item == "uncooked_rice":
					_player.held_item = ""
					_hud.set_held_item("")
					_rice_state = "cooking"
					_rice_timer = 0.0
					_world.set_rice_led(Color("#EF4444"))
					_hud.show_toast("煮米饭中… Cooking rice (3.5s)!", 3.0)
				else:
					_hud.show_toast("Grab uncooked rice from the Cupboard (橱柜) first!", 2.8)
			elif _rice_state == "cooked":
				_rice_state = "idle"
				_world.set_rice_led(Color("#34C759"))
				_player.play_eat_action(1.8)
				_energy = minf(100.0, _energy + 35.0)
				_hud.set_energy(_energy)
				_complete_objective("cook_rice", "Cooked & ate breakfast (煮米饭)! +35 Energy")
				_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "米饭真香！", "Mǐfàn zhēn xiāng!", "This steamed rice smells amazing! (+35 Energy)", 3.2, "", 0, _get_cam_bounds())
		"street_food":
			var price: int = int(p.get("price", 15))
			if _money_rmb < price:
				_hud.show_toast("Not enough RMB! Need ¥%d" % price, 2.5)
				return
			_money_rmb -= price
			_hud.set_money(_money_rmb)
			var gain: float = float(p.get("energy", 25.0))
			_energy = minf(100.0, _energy + gain)
			_hud.set_energy(_energy)
			var h_item: String = str(p.get("held", ""))
			if h_item in ["coffee", "milk_tea", "water"]:
				_player.held_item = h_item
				_hud.set_held_item(h_item)
				_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "好香！%s！" % str(p["zh"]), str(p["py"]), "Bought %s (-¥%d, +%d Energy)" % [str(p["en"]), price, int(gain)], 3.4, "", 0, _get_cam_bounds())
			else:
				_player.play_eat_action(1.8)
				_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "真好吃！%s！" % str(p["zh"]), str(p["py"]), "Ate %s (-¥%d, +%d Energy)" % [str(p["en"]), price, int(gain)], 3.4, "", 0, _get_cam_bounds())
		"panda":
			_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "熊猫你好！", "Xióngmāo nǐ hǎo!", "Hello, little English Corner panda!", 3.0)
		"mahjong_table":
			_mahjong_ui.start_round()
		"cainiao_counter":
			_open_cainiao_encounter()
		"old_zhou_strongbox":
			_interact_old_zhou_strongbox()
		"open_window":
			_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "", "", "Ginkgo Lane glows right below this window — Auntie Wang & the Mahjong Park are just down the street.", 4.2, "Open Window · Ginkgo Lane View", 0, _get_cam_bounds())
		"inspect":
			_player_bubble.show_line(_player.position + Vector2(0, _player.get_head_top_y()), "", "", "Look closer: %s" % str(p["en"]), 3.0)


func _get_cam_bounds() -> Rect2:
	var vsize: Vector2 = get_viewport_rect().size
	if vsize.x <= 1.0:
		vsize = Vector2(1280.0, 720.0)
	var c: Vector2 = _camera.get_screen_center_position() if _camera != null else Vector2(_player.position.x, 360.0)
	return Rect2(c - vsize * 0.5, vsize)


func _start_npc_conversation(entry: Dictionary) -> void:
	if _reply_tween != null and _reply_tween.is_valid():
		_reply_tween.kill()
	_awaiting_npc_reply = false
	_in_dialogue = true
	_active_speaker_id = str(entry["id"])
	_active_speaker_node = entry["node"]
	_active_speaker_node.is_talking = true
	_player.facing = 1 if _active_speaker_node.position.x >= _player.position.x else -1

	var cam_rect: Rect2 = _get_cam_bounds()
	var npc_side: int = 1 if _active_speaker_node.position.x >= _player.position.x else -1
	var plr_side: int = -npc_side
	var speaker_tag: String = str(entry["name_en"])

	var npc_anchor: Vector2 = _active_speaker_node.position + Vector2(0.0, _active_speaker_node.get_head_top_y())
	var plr_anchor: Vector2 = _player.position + Vector2(0.0, _player.get_head_top_y())

	# Check favorite drink gift!
	var fav: String = str(entry["fav_drink"])
	if not fav.is_empty() and _player.held_item == fav:
		_player.held_item = ""
		_hud.set_held_item("")
		_affinity[_active_speaker_id] = mini(100, int(_affinity.get(_active_speaker_id, 20)) + 25)
		_complete_objective("gift_drink", "Gifted %s to %s! (+25 Affinity ♥ %d)" % [fav, str(entry["name_en"]), int(_affinity[_active_speaker_id])])
		var gift_opener: Dictionary = _dialogue_mgr.start_conversation(entry, _lang_mgr.case_flags)
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice(_active_speaker_id, 0, str(gift_opener.get("voice_clip", "")), [], _lang_mgr)
		_npc_bubble.show_rich_line(npc_anchor, "Whoa, is this drink for me? Thank you so much! Pull up a chair—let's chat!", speaker_tag, 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices = [
			{"id": "gift_welcome", "label": "You're welcome! Enjoy!", "player_say": "You're welcome! Enjoy!", "kind": "turn"},
			{"id": "gift_close", "label": "See you later (Leave)", "player_say": "Enjoy! See you later!", "kind": "close"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect())
		return

	if _active_speaker_id == "auntie_wang":
		_auntie_entry_ref = entry
		_choice_hints_used = 0
		_choice_opened_t = Time.get_unix_time_from_system()
		_yesno_step = 0

	# Multi-Turn Conversation State Machine: English-first opener + selective Mandarin audio + 2–4 choices!
	var opener: Dictionary = _dialogue_mgr.start_conversation(entry, _lang_mgr.case_flags)
	var op_spoken_ids: Array[String] = []
	for sid: Variant in opener.get("spoken_mandarin_ids", []):
		op_spoken_ids.append(str(sid))
	if _voice_engine != null:
		_voice_engine.play_mixed_turn_voice(_active_speaker_id, 0, str(opener.get("voice_clip", "")), op_spoken_ids, _lang_mgr)

	var op_tag: String = str(opener.get("speaker_tag", speaker_tag))
	var op_text: String = str(opener.get("npc_text", ""))
	_npc_bubble.show_rich_line(npc_anchor, op_text, op_tag, 0.0, npc_side, cam_rect, Rect2(), true)

	_active_choices.clear()
	for ch: Dictionary in opener.get("choices", []):
		_active_choices.append(ch)
	_player_bubble.show_choices(
		plr_anchor,
		_active_choices,
		plr_side,
		cam_rect,
		_npc_bubble.get_bubble_rect(),
		bool(opener.get("show_planning_btn", false))
	)


func _on_choice_picked(idx: int) -> void:
	if _awaiting_npc_reply or idx < 0 or idx >= _active_choices.size():
		return
	var ch: Dictionary = _active_choices[idx]
	var kind: String = str(ch.get("kind", "turn"))
	var npc_anchor: Vector2 = _active_speaker_node.position + Vector2(0.0, _active_speaker_node.get_head_top_y()) if is_instance_valid(_active_speaker_node) else Vector2.ZERO
	var cam_rect: Rect2 = _get_cam_bounds()
	var npc_side: int = 1 if (is_instance_valid(_active_speaker_node) and _active_speaker_node.position.x >= _player.position.x) else -1
	var plr_side: int = -npc_side
	var plr_anchor: Vector2 = _player.position + Vector2(0.0, _player.get_head_top_y())

	# 1. Player Choice-First Echo: display/speak the player's chosen line first!
	var player_say: String = str(ch.get("player_say", ch.get("label", ch.get("en", ""))))
	var word_audio: String = str(ch.get("word_audio", ""))
	if not word_audio.is_empty() and _lang_mgr != null and kind != "case01_greet" and kind != "case01_yesno":
		_lang_mgr.play_item_audio(word_audio)

	if kind == "close":
		if _dialogue_mgr != null:
			_dialogue_mgr.submit_choice(ch, _lang_mgr.case_flags)
		_close_dialogue()
		if not player_say.is_empty():
			_player_bubble.show_rich_line(plr_anchor, player_say, "You", 1.5, plr_side, cam_rect, Rect2(), false)
		return

	if kind == "case01_start_mahjong":
		if _dialogue_mgr != null:
			_dialogue_mgr.end_conversation()
		_close_dialogue()
		_mahjong_ui.start_round()
		return
	if kind == "case01_cainiao_open":
		if _dialogue_mgr != null:
			_dialogue_mgr.end_conversation()
		_close_dialogue()
		_cainiao_ui.open_locker()
		return
	if kind == "open_case_board":
		if _dialogue_mgr != null:
			_dialogue_mgr.end_conversation()
		_close_dialogue()
		_hud.open_phone_tab("board")
		return

	# Show the player's spoken choice bubble first so it feels like a real two-way exchange!
	if not player_say.is_empty():
		_player_bubble.show_rich_line(plr_anchor, "[color=#F6CE62]%s[/color]" % player_say, "You", 0.0, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), false)

	var exec_reply: Callable = func() -> void:
		_awaiting_npc_reply = false
		if not _in_dialogue:
			return
		_execute_npc_turn_reply(ch, kind, npc_anchor)

	# Brief natural two-way pacing beat in live play; synchronous in headless verification!
	if DisplayServer.get_name() == "headless":
		exec_reply.call()
	else:
		_awaiting_npc_reply = true
		if _reply_tween != null and _reply_tween.is_valid():
			_reply_tween.kill()
		_reply_tween = create_tween()
		_reply_tween.tween_interval(0.48)
		_reply_tween.tween_callback(exec_reply)


func _execute_npc_turn_reply(ch: Dictionary, kind: String, npc_anchor: Vector2) -> void:
	var cam_rect: Rect2 = _get_cam_bounds()
	var npc_side: int = 1 if (is_instance_valid(_active_speaker_node) and _active_speaker_node.position.x >= _player.position.x) else -1
	var plr_side: int = -npc_side
	var plr_anchor: Vector2 = _player.position + Vector2(0.0, _player.get_head_top_y())

	if kind == "case01_greet":
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["turn_index"] = int(_dialogue_mgr.conversation_state.get("turn_index", 0)) + 1
			_dialogue_mgr.conversation_state["history"].append({"role": "player", "text": str(ch.get("player_say", ch.get("label", "")))})
		_handle_case01_greeting(str(ch.get("choice_tag", "")), npc_anchor)
		return
	if kind == "case01_yesno":
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["turn_index"] = int(_dialogue_mgr.conversation_state.get("turn_index", 0)) + 1
			_dialogue_mgr.conversation_state["history"].append({"role": "player", "text": str(ch.get("player_say", ch.get("label", "")))})
		_handle_case01_yesno(str(ch.get("ans", "")), npc_anchor)
		return
	if kind == "case01_cainiao_hear":
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["turn_index"] = int(_dialogue_mgr.conversation_state.get("turn_index", 0)) + 1
			_dialogue_mgr.conversation_state["history"].append({"role": "player", "text": str(ch.get("player_say", ch.get("label", "")))})
		_handle_case01_cainiao_hear(npc_anchor)
		return

	if kind == "buy_coffee" or kind == "buy_milk_tea":
		var is_c: bool = (kind == "buy_coffee")
		var price: int = 28 if is_c else 22
		if _money_rmb < price:
			_hud.show_toast("Not enough RMB! Need ¥%d" % price, 2.5)
			_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), false)
			return
		_money_rmb -= price
		_hud.set_money(_money_rmb)
		var d_id: String = "coffee" if is_c else "milk_tea"
		var d_zh: String = "热美式咖啡" if is_c else "珍珠奶茶"
		var d_py: String = "rè měishì kāfēi" if is_c else "zhēnzhū nǎichá"
		var d_en: String = "Hot Americano" if is_c else "Boba Milk Tea"
		_player.held_item = d_id
		_hud.set_held_item(d_id)
		_energy = minf(100.0, _energy + 25.0)
		_hud.set_energy(_energy)
		_hud.unlock_vocab_word("drink_" + d_id, d_zh, d_py, d_en)
		_complete_objective("order_drink", "Ordered %s (¥%d)! +25 Energy" % [d_en, price])
		var buy_res: Dictionary = _dialogue_mgr.submit_choice(ch, _lang_mgr.case_flags)
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("lin_hao", int(buy_res.get("turn_index", 1)), "res://assets/audio/voices/linhao_cafe_welcome.mp3", [], _lang_mgr)
		_npc_bubble.show_rich_line(npc_anchor, "One fresh [b]%s[/b], coming right up! Enjoy—and pull up a stool if you want to ask about Old Zhou or English Corner!" % d_en, "Lin Hao · Fluent Life Cafe", 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices.clear()
		for nc: Dictionary in buy_res.get("choices", []):
			_active_choices.append(nc)
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), false)
		return

	# Multi-turn conversation turn: stays open with English-spine + allowed-Mandarin voice + follow-up choices!
	var turn_res: Dictionary = _dialogue_mgr.submit_choice(ch, _lang_mgr.case_flags)
	if bool(turn_res.get("close", false)):
		_close_dialogue()
		return

	_affinity[_active_speaker_id] = mini(100, int(_affinity.get(_active_speaker_id, 20)) + 8)
	_complete_objective("chat_npc", "Chatted with %s! (♥ %d/100)" % [str(turn_res.get("speaker_tag", _active_speaker_id)), int(_affinity[_active_speaker_id])])

	var turn_idx: int = int(turn_res.get("turn_index", 1))
	var turn_spoken_ids: Array[String] = []
	for sid: Variant in turn_res.get("spoken_mandarin_ids", []):
		turn_spoken_ids.append(str(sid))
	if _voice_engine != null:
		_voice_engine.play_mixed_turn_voice(_active_speaker_id, turn_idx, str(turn_res.get("voice_clip", "")), turn_spoken_ids, _lang_mgr)

	_npc_bubble.show_rich_line(
		npc_anchor,
		str(turn_res.get("npc_text", "")),
		str(turn_res.get("speaker_tag", _active_speaker_id)),
		0.0,
		npc_side,
		cam_rect,
		Rect2(),
		true
	)

	_active_choices.clear()
	for nc: Dictionary in turn_res.get("choices", []):
		_active_choices.append(nc)
	_player_bubble.show_choices(
		plr_anchor,
		_active_choices,
		plr_side,
		cam_rect,
		_npc_bubble.get_bubble_rect(),
		bool(turn_res.get("show_planning_btn", false))
	)


func _close_dialogue() -> void:
	if _reply_tween != null and _reply_tween.is_valid():
		_reply_tween.kill()
	_awaiting_npc_reply = false
	_in_dialogue = false
	if _dialogue_mgr != null and _dialogue_mgr.is_active():
		_dialogue_mgr.end_conversation()
	if _active_speaker_node != null and is_instance_valid(_active_speaker_node):
		_active_speaker_node.is_talking = false
	_active_speaker_node = null
	_active_speaker_id = ""
	if _npc_bubble != null:
		_npc_bubble.hide_bubble()
	if _player_bubble != null:
		_player_bubble.hide_bubble()


func _transition_to_scene(target_scene: String, spawn_x: float) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_hud.play_fade_transition(func() -> void:
		_load_scene(target_scene, spawn_x)
		_save_game()
		_is_transitioning = false
	)


func _complete_objective(obj_id: String, msg: String) -> void:
	if not _objectives_done.get(obj_id, false):
		_objectives_done[obj_id] = true
		_hud.set_objective_done(obj_id, true)
	_hud.show_toast(msg, 3.4)
	_save_game()


func _on_new_game_pressed() -> void:
	if _mode != "start_screen":
		return
	_audio_hooks.play_menu_hover_tile_click()
	if _lang_mgr != null:
		_lang_mgr.reset_state()
	_objectives_done.clear()
	_mode = "intro"
	_world_clock.set_time(4, 17, 15)
	_apply_time_of_day_tint(17.25)
	var c_off: float = float(_scene_meta.get("center_offset", 0.0))
	var fy: float = float(_scene_meta.get("floor_y", 652.0))
	var metro_x: float = c_off + 2560.0 + 2330.0 if float(_scene_meta.get("width", 2560.0)) > 4000.0 else c_off + 2300.0
	# Keep real street NPCs visible during the sweeping Spielberg street tracking shot (IntroWorldFX choreographs Mr. Chen!)
	_ambience.set_start_screen_cast_visible(false)
	_set_interactive_npcs_visible(true, true)
	_start_ui.play_fade_out_for_intro(func() -> void:
		_intro.start_sequence(_camera, _player, _leaves, _world, _audio_hooks, metro_x, fy, c_off)
	)


func _on_load_game_pressed() -> void:
	if _mode != "start_screen" or _save_data.is_empty():
		return
	_audio_hooks.play_menu_hover_tile_click()
	_mode = "playing"
	_start_ui.fade_out_for_load(func() -> void:
		_ambience.set_start_screen_cast_visible(false)
		_apply_save_data(_save_data)
		_set_interactive_npcs_visible(true)
		_player.visible = true
		_camera.position_smoothing_enabled = true
		_hud.visible = true
		_hud.show_toast("Welcome back to Fluent Life · 欢迎回到流利生活", 3.5)
	)


func _on_intro_apartment_cutaway() -> void:
	_load_scene("apartment", 548.0)
	_player.is_pulling_luggage = false
	_player.luggage_checking_ad = false
	_player.facing = -1
	_player.move_speed_ratio = 0.0
	_player.visible = true
	_camera.limit_bottom = 860
	_camera.position_smoothing_enabled = false
	_camera.position = Vector2(476.0, 440.0)


func _on_intro_hud_reveal() -> void:
	if _hud != null and not _hud.visible:
		_hud.play_slide_in()


func _on_intro_finished() -> void:
	_mode = "playing"
	if _scene_id != "apartment":
		_load_scene("apartment", 548.0)
	else:
		_player.position.x = 548.0
	_player.is_pulling_luggage = false
	_player.luggage_checking_ad = false
	_player.is_holding_dictaphone = false
	_player.facing = -1
	_player.move_speed_ratio = 0.0
	_player.visible = true
	_ambience.set_start_screen_cast_visible(false)
	_set_interactive_npcs_visible(true)
	_camera.limit_bottom = 720
	_camera.zoom = Vector2.ONE
	_camera.position = Vector2(640.0, 360.0)
	_camera.position_smoothing_enabled = true
	if not _hud.visible:
		_hud.play_slide_in()
	_hud.set_dictaphone_pulse(_lang_mgr != null and not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)))
	_save_game()
	_hud.show_toast("Apartment 402 — Press [R] or click the pulsing Tape icon to listen to Old Zhou's recording!", 5.2)
	_refresh_case_objective_hud()
	_hud.set_dictaphone_pulse(not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)) or bool(_lang_mgr.tape_new_word_badge), "New Tape Word!" if bool(_lang_mgr.tape_new_word_badge) else "")


func _set_interactive_npcs_visible(vis: bool, skip_intro_actors: bool = false) -> void:
	for n_entry: Dictionary in _npcs:
		var n: NitWHumanRig = n_entry.get("node", null)
		if n != null and is_instance_valid(n):
			var nid: String = str(n_entry.get("id", ""))
			if skip_intro_actors and (nid == "mr_chen" or nid == "xiao_bao" or nid == "mantou"):
				n.visible = false
			else:
				n.visible = vis


func _on_settings_changed(new_s: Dictionary) -> void:
	_settings = new_s.duplicate()
	if _mobile_ui != null:
		var dm: String = str(_settings.get("device_mode", ""))
		if dm == "pc" or dm == "mobile":
			_mobile_ui.set_device_mode(dm, false)
	_audio_hooks.apply_settings(bool(_settings["audio_enabled"]), bool(_settings["voiceover_enabled"]), float(_settings["master_volume"]))
	if _ambience != null:
		_ambience.show_english_hints = bool(_settings.get("show_hints", true))
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_settings))
		f.close()


func _load_settings_disk() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k: String in parsed.keys():
			_settings[k] = parsed[k]


func _save_game() -> void:
	var payload: Dictionary = {
		"scene_id": _scene_id,
		"player_x": _player.position.x,
		"time_hour": _world_clock.get_time_float(),
		"money_rmb": _money_rmb,
		"energy": _energy,
		"affinity": _affinity,
		"objectives": _objectives_done,
		"lang_state": _lang_mgr.export_save_state() if _lang_mgr != null else {},
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()


func _load_save_disk() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}


func _apply_save_data(data: Dictionary) -> void:
	_money_rmb = int(data.get("money_rmb", 120))
	_energy = float(data.get("energy", 85.0))
	var saved_h: float = float(data.get("time_hour", 17.25))
	var hh: int = int(saved_h) % 24
	var mm: int = int((saved_h - float(int(saved_h))) * 60.0)
	_world_clock.set_time(4, hh, mm)
	_apply_time_of_day_tint(saved_h)
	_hud.set_clock(_world_clock.get_display_text())
	_hud.set_money(_money_rmb)
	_hud.set_energy(_energy)
	var saved_obj: Variant = data.get("objectives", {})
	if saved_obj is Dictionary:
		_objectives_done = saved_obj
		for k: String in _objectives_done.keys():
			_hud.set_objective_done(k, bool(_objectives_done[k]))
	var saved_aff: Variant = data.get("affinity", {})
	if saved_aff is Dictionary:
		_affinity = saved_aff
	var saved_lang: Variant = data.get("lang_state", {})
	if saved_lang is Dictionary and _lang_mgr != null:
		_lang_mgr.import_save_state(saved_lang)
	var sid: String = str(data.get("scene_id", "street"))
	var px: float = float(data.get("player_x", -1.0))
	_load_scene(sid, px)
	_refresh_case_objective_hud()
	_hud.set_dictaphone_pulse(not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)) or bool(_lang_mgr.tape_new_word_badge), "New Tape Word!" if bool(_lang_mgr.tape_new_word_badge) else "")


func _apply_time_of_day_tint(hour_f: float) -> void:
	if _tod_tint == null:
		return
	# Dynamic Save-State Lighting: warm golden morning light vs glowing red-lantern twilight vs cozy night
	if hour_f >= 6.0 and hour_f < 11.5:
		_tod_tint.color = Color(1.06, 1.03, 0.96, 1.0) # Warm morning sunlight
	elif hour_f >= 11.5 and hour_f < 16.0:
		_tod_tint.color = Color(1.00, 1.00, 1.00, 1.0) # Crisp afternoon
	elif hour_f >= 16.0 and hour_f < 20.5:
		_tod_tint.color = Color(0.98, 0.92, 0.90, 1.0) # Glowing autumn red-lantern twilight (default)
	else:
		_tod_tint.color = Color(0.76, 0.80, 0.94, 1.0) # Deep cozy evening


# ==============================================================================
# CASE #01 HANDLERS ("The Five-Tile Clue" / 五张麻将牌)
# ==============================================================================
func _is_modal_overlay_open() -> bool:
	if _dictaphone_ui != null and _dictaphone_ui.visible:
		return true
	if _mahjong_ui != null and _mahjong_ui.visible:
		return true
	if _cainiao_ui != null and _cainiao_ui.visible:
		return true
	if _hud != null and _hud._phone_ui != null and _hud._phone_ui.visible:
		return true
	return false


func _refresh_case_objective_hud() -> void:
	if _hud == null or _lang_mgr == null:
		return
	_hud.set_active_case_objective(_lang_mgr.get_current_case_objective_text())
	_hud.set_dictaphone_pulse(not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)))


func _open_case01_dictaphone(preferred_tape: String = "") -> void:
	if _in_dialogue:
		_close_dialogue()
	if _hud != null and _hud._phone_ui != null and _hud._phone_ui.visible:
		_hud.toggle_phone(false)
	if _player != null:
		_player.is_holding_dictaphone = true
	if _dictaphone_ui != null:
		var tape: String = preferred_tape
		if tape.is_empty() and _lang_mgr != null and bool(_lang_mgr.case_flags.get("cainiao_code_heard", false)) and not bool(_lang_mgr.case_flags.get("case_01_solved", false)):
			tape = "clerk_code_52143"
		_dictaphone_ui.open_dictaphone(true, tape)


func _on_dictaphone_beat1_matched() -> void:
	_complete_objective("beat1_dictaphone", "Beat 1 Complete! Decoded knocks & One, Two, Three (一、二、三).")
	_hud.set_dictaphone_pulse(false)
	if _lang_mgr != null and not bool(_lang_mgr.case_flags.get("sms_auntie_sent", false)):
		_lang_mgr.expose_item("w_yi", "listening")
		_lang_mgr.expose_item("w_er", "listening")
		_lang_mgr.expose_item("w_san", "listening")
		_lang_mgr.set_flag("sms_auntie_sent", true)
		_lang_mgr.unlock_app("casebook")
		_lang_mgr.push_sms(
			"Auntie Wang",
			"王阿姨",
			"I saw you move into 402! Come down to the Mahjong Park—I'll teach you how we actually say hello here.",
			["w_yi", "w_er", "w_san"],
			"sms_auntie_park"
		)
		if _audio_hooks != null:
			_audio_hooks.play_menu_hover_tile_click()
		_hud.show_toast("📱 New Text from Auntie Wang! Check [Tab] Messages & head out [E] to Mahjong Park.", 5.2)
	_refresh_case_objective_hud()
	_hud.set_dictaphone_pulse(not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)) or bool(_lang_mgr.tape_new_word_badge), "New Tape Word!" if bool(_lang_mgr.tape_new_word_badge) else "")
	_save_game()


func _handle_case01_greeting(choice_tag: String, npc_anchor: Vector2) -> void:
	var cam_rect: Rect2 = _get_cam_bounds()
	var npc_side: int = 1 if (is_instance_valid(_active_speaker_node) and _active_speaker_node.position.x >= _player.position.x) else -1
	var plr_side: int = -npc_side
	var plr_anchor: Vector2 = _player.position + Vector2(0.0, _player.get_head_top_y())
	var elapsed: float = maxf(0.5, Time.get_unix_time_from_system() - _choice_opened_t)

	if choice_tag == "hai":
		_lang_mgr.expose_item("w_hai", "listening")
		_lang_mgr.expose_item("w_baibai", "listening")
		_lang_mgr.record_review("w_hai", "building", true, elapsed, _choice_hints_used, "beat2_greeting")
		_lang_mgr.record_review("w_baibai", "listening", true, 2.0, 0, "beat2_greeting")
		_lang_mgr.adjust_goodwill("auntie_wang", 10)
		_lang_mgr.set_flag("beat2_greeting_done", true)
		_complete_objective("beat2_greet", "Beat 2 Complete! Learned local greeting & goodbye.")
		var greet_tpl: String = "\"{w_hai}!\" See how warm that sounds? And when a neighbor heads home, we wave and say \"{w_baibai}!\" Come sit for tea with me!"
		var greet_line: String = _diglot.render_line(greet_tpl, "w_baibai")
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 1, "res://assets/audio/voices/wang_teach_greetings.mp3", ["w_hai", "w_baibai"], _lang_mgr)
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": greet_line})
		_npc_bubble.show_rich_line(
			npc_anchor,
			greet_line,
			"Auntie Wang · Mahjong Park",
			0.0,
			npc_side,
			cam_rect,
			Rect2(),
			true
		)
		_active_choices = [
			{"id": "wang_teach_yn", "label": "Sit for tea & learn Yes / No!", "player_say": "Thanks! Teach me Yes and No over tea!", "kind": "turn"},
			{"id": "wang_why_zhou", "label": "Ask about Old Zhou first", "player_say": "Before tea—what happened to Old Zhou?", "kind": "turn"},
			{"id": "wang_close", "label": "Bye-bye · bài · bai (Leave)", "player_say": "Bye-bye (bài · bai), Auntie Wang!", "kind": "close", "word_audio": "w_baibai"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), false)
		_save_game()
	else:
		# Friendly English recast + clear 0.85x Mandarin pronunciation of the target word `w_hai`!
		_lang_mgr.expose_item("w_hai", "listening")
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 1, "res://assets/audio/voices/wang_recast_english.mp3", ["w_hai"], _lang_mgr)
		_lang_mgr.record_review("w_hai", "building", false, elapsed, _choice_hints_used, "beat2_recast")
		var recast_line: String = _diglot.render_line("Oh, skip the stiff textbook greeting! Nobody talks like that on our street—just smile and say {w_hai}!", "w_hai")
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": recast_line})
		_npc_bubble.show_rich_line(
			npc_anchor,
			recast_line,
			"Auntie Wang · Friendly Recast",
			0.0,
			npc_side,
			cam_rect,
			Rect2(),
			true
		)
		_active_choices = [
			{"id": "wang_hi", "label": "Hi · hāi!", "player_say": "Hi (hāi), Auntie Wang!", "kind": "case01_greet", "choice_tag": "hai", "word_audio": "w_hai"},
			{"id": "wang_why_zhou", "label": "Wait—why did Old Zhou leave?", "player_say": "Wait—why did Old Zhou leave 402?", "kind": "turn"},
			{"id": "wang_close", "label": "See you later (Leave)", "player_say": "See you later!", "kind": "close"},
		]
		_choice_opened_t = Time.get_unix_time_from_system()
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), true)


func _handle_case01_yesno(ans: String, npc_anchor: Vector2) -> void:
	var cam_rect: Rect2 = _get_cam_bounds()
	var npc_side: int = 1 if (is_instance_valid(_active_speaker_node) and _active_speaker_node.position.x >= _player.position.x) else -1
	var plr_side: int = -npc_side
	var plr_anchor: Vector2 = _player.position + Vector2(0.0, _player.get_head_top_y())

	if ans == "start":
		_lang_mgr.expose_item("w_shi", "recognition")
		_lang_mgr.expose_item("w_bushi", "recognition")
		_yesno_step = 0
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 2, "res://assets/audio/voices/wang_tea_q1.mp3", [], _lang_mgr)
		var q1: String = "Alright, warm-up #1: [b]\"You moved into Apartment 402, right?\"[/b]"
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": q1})
		_npc_bubble.show_rich_line(npc_anchor, q1, "Auntie Wang · Tea Warm-Up (1/3)", 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices = [
			{"id": "yn_shi", "label": "Yes · shì (nod)", "player_say": "Yes · shì!", "kind": "case01_yesno", "ans": "shi", "word_audio": "w_shi"},
			{"id": "yn_bushi", "label": "No · bú · shì (shake head)", "player_say": "No · bú · shì!", "kind": "case01_yesno", "ans": "bushi", "word_audio": "w_bushi"},
			{"id": "wang_close", "label": "See you later (Leave)", "player_say": "Let's continue later!", "kind": "close"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), true)
		return

	var expected: String = ["shi", "bushi", "shi"][clampi(_yesno_step, 0, 2)]
	if ans == "shi":
		_player.play_nod()
	else:
		_player.play_shake_head()

	if ans != expected:
		var target_yn: String = "w_shi" if expected == "shi" else "w_bushi"
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 2, "res://assets/audio/voices/wang_teach_yesno.mp3", [target_yn], _lang_mgr)
		var nudge: String = _diglot.render_line("Wait—didn't I see your suitcases at 402? Try {w_shi}!", "w_shi") if expected == "shi" else _diglot.render_line("Haha, just teasing—you're new in town, not a badge-carrying detective yet! Try {w_bushi}!", "w_bushi")
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": nudge})
		_npc_bubble.show_rich_line(npc_anchor, nudge, "Auntie Wang · Tea Warm-Up", 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices = [
			{"id": "yn_shi", "label": "Yes · shì (nod)", "player_say": "Yes · shì!", "kind": "case01_yesno", "ans": "shi", "word_audio": "w_shi"},
			{"id": "yn_bushi", "label": "No · bú · shì (shake head)", "player_say": "No · bú · shì!", "kind": "case01_yesno", "ans": "bushi", "word_audio": "w_bushi"},
			{"id": "wang_close", "label": "See you later (Leave)", "player_say": "See you later!", "kind": "close"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), true)
		return

	_lang_mgr.record_review("w_shi" if ans == "shi" else "w_bushi", "building", true, 1.8, 0, "beat3_yesno")
	_yesno_step += 1
	if _yesno_step == 1:
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 3, "res://assets/audio/voices/wang_tea_q2.mp3", [], _lang_mgr)
		var q2: String = "Good! Question #2: [b]\"Are you a professional detective?\"[/b]"
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": q2})
		_npc_bubble.show_rich_line(npc_anchor, q2, "Auntie Wang · Tea Warm-Up (2/3)", 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices = [
			{"id": "yn_shi", "label": "Yes · shì (nod)", "player_say": "Yes · shì!", "kind": "case01_yesno", "ans": "shi", "word_audio": "w_shi"},
			{"id": "yn_bushi", "label": "No · bú · shì (shake head)", "player_say": "No · bú · shì!", "kind": "case01_yesno", "ans": "bushi", "word_audio": "w_bushi"},
			{"id": "wang_close", "label": "See you later (Leave)", "player_say": "See you later!", "kind": "close"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), true)
	elif _yesno_step == 2:
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 4, "res://assets/audio/voices/wang_tea_q3.mp3", [], _lang_mgr)
		var q3: String = "Ha! Honest neighbor. Last one #3: [b]\"Ready to learn how we count here?\"[/b]"
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": q3})
		_npc_bubble.show_rich_line(npc_anchor, q3, "Auntie Wang · Tea Warm-Up (3/3)", 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices = [
			{"id": "yn_shi", "label": "Yes · shì (nod)", "player_say": "Yes · shì!", "kind": "case01_yesno", "ans": "shi", "word_audio": "w_shi"},
			{"id": "yn_bushi", "label": "No · bú · shì (shake head)", "player_say": "No · bú · shì!", "kind": "case01_yesno", "ans": "bushi", "word_audio": "w_bushi"},
			{"id": "wang_close", "label": "See you later (Leave)", "player_say": "See you later!", "kind": "close"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), true)
	else:
		_lang_mgr.set_flag("beat3_yesno_done", true)
		_complete_objective("beat3_yesno", "Beat 3 Complete! Practiced Yes & No over tea.")
		if _voice_engine != null:
			_voice_engine.play_mixed_turn_voice("auntie_wang", 5, "res://assets/audio/voices/wang_teach_numbers_1_10.mp3", [], _lang_mgr)
		var done_line: String = "Great! Pull up to the emerald [b]Mahjong Table[/b]—let's count the five jade tiles together!"
		if _dialogue_mgr != null:
			_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": done_line})
		_npc_bubble.show_rich_line(npc_anchor, done_line, "Auntie Wang · To the Table!", 0.0, npc_side, cam_rect, Rect2(), true)
		_active_choices = [
			{"id": "wang_mj", "label": "Open Mahjong Table (1–5)", "player_say": "Let's play! Open the Mahjong table!", "kind": "case01_start_mahjong"},
			{"id": "wang_chen_spy", "label": "Ask about Mr. Chen first", "player_say": "Wait—who is that man in the camel coat?", "kind": "turn"},
			{"id": "wang_close", "label": "See you later (Leave)", "player_say": "See you at the table!", "kind": "close"},
		]
		_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), false)
		_save_game()


func _on_mahjong_completed() -> void:
	_complete_objective("beat4_mahjong", "Beat 4 Complete! Counted tiles 1–5 on Auntie Wang's table.")
	_refresh_case_objective_hud()
	_hud.set_dictaphone_pulse(not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)) or bool(_lang_mgr.tape_new_word_badge), "New Tape Word!" if bool(_lang_mgr.tape_new_word_badge) else "")
	_save_game()
	_hud.show_toast("Head west to Cainiao Parcel Station [E] to crack Old Zhou's 5-digit locker code!", 5.0)


func _open_cainiao_encounter() -> void:
	if _lang_mgr == null:
		return
	var cflags: Dictionary = _lang_mgr.case_flags
	if not bool(cflags.get("cainiao_code_heard", false)):
		for e: Dictionary in _npcs:
			if str(e.get("id", "")) == "xiao_liu":
				_start_npc_conversation(e)
				return
	if _cainiao_ui != null:
		_cainiao_ui.open_locker()


func _handle_case01_cainiao_hear(npc_anchor: Vector2) -> void:
	var cam_rect: Rect2 = _get_cam_bounds()
	var npc_side: int = 1 if (is_instance_valid(_active_speaker_node) and _active_speaker_node.position.x >= _player.position.x) else -1
	var plr_side: int = -npc_side
	var plr_anchor: Vector2 = _player.position + Vector2(0.0, _player.get_head_top_y())

	_lang_mgr.set_flag("cainiao_code_heard", true)
	_lang_mgr.set_active_tape_id("clerk_code_52143")
	if _voice_engine != null:
		_voice_engine.play_mixed_turn_voice("xiao_liu", 1, "res://assets/audio/voices/xiaobao_parcel_intro.mp3", ["w_wu", "w_er"], _lang_mgr)
	var code_line: String = _diglot.render_line("{w_hai}! Here's the pickup code Old Zhou left for locker #52143—listen closely: [color=#F6CE62][b]\"Five... Two... One... Four... Three\"[/b][/color]. Replay it on your Dictaphone [R] anytime!")
	if _dialogue_mgr != null:
		_dialogue_mgr.conversation_state["history"].append({"role": "npc", "text": code_line})
	_npc_bubble.show_rich_line(
		npc_anchor,
		code_line,
		"Clerk Xiao Liu · Cainiao Station",
		0.0,
		npc_side,
		cam_rect,
		Rect2(),
		true
	)
	_active_choices = [
		{"id": "xl_open", "label": "Enter Code on Locker Keypad", "player_say": "Got it—let me enter 5-2-1-4-3 on the keypad!", "kind": "case01_cainiao_open"},
		{"id": "xl_zhou", "label": "Ask about Old Zhou's parcel", "player_say": "Did Old Zhou say what's inside the parcel?", "kind": "turn"},
		{"id": "xl_close", "label": "See you later (Leave)", "player_say": "Thanks, Xiao Liu! See you later!", "kind": "close"},
	]
	_player_bubble.show_choices(plr_anchor, _active_choices, plr_side, cam_rect, _npc_bubble.get_bubble_rect(), false)
	_save_game()


func _on_case01_solved() -> void:
	_lang_mgr.expose_item("w_ba", "listening") # Resolves '8' on Old Zhou's master tape (~30% decoded!)
	_lang_mgr.expose_item("w_bushi", "listening")
	_complete_objective("case_01_solved", "Case #01 Solved! Replay [R] to hear ~30% decoded on Old Zhou's Master Tape!")
	_refresh_case_objective_hud()
	_hud.set_dictaphone_pulse(not bool(_lang_mgr.case_flags.get("dictaphone_beat1_solved", false)) or bool(_lang_mgr.tape_new_word_badge), "New Tape Word!" if bool(_lang_mgr.tape_new_word_badge) else "")
	_save_game()
	_hud.set_dictaphone_pulse(true, "New Tape Word!")
	_hud.show_toast("★ CASE #01: SOLVED! Replay [R] Dictaphone — Old Zhou's tape now decodes ~30%!", 5.6)


func _interact_old_zhou_strongbox() -> void:
	var cflags: Dictionary = _lang_mgr.case_flags
	if bool(cflags.get("case_01_solved", false)):
		for cid: String in ["d4_c1", "d4_c2", "d4_c3", "d4_c4"]:
			_lang_mgr.expose_cluster(cid, "recognition")
		_lang_mgr.unlock_clue("clue_watch_receipt")
		_lang_mgr.play_item_audio("w_dakai")
		var line: String = _diglot.render_line("The brass {w_yaoshi} clicks! {w_dakai} — {w_limian} sits a faded {w_zhaopian} of Old Zhou's {w_pengyou} and a Cafe receipt!", ["w_dakai", "w_zhaopian"])
		_player_bubble.show_rich_line(_player.position + Vector2(0, _player.get_head_top_y()), line, "Old Zhou's Strongbox · Unlocked!", 5.2, 0, _get_cam_bounds())
		_save_game()
	else:
		_lang_mgr.expose_cluster("d4_c1", "recognition")
		var line: String = _diglot.render_line("Old Zhou's locked strongbox! Still missing the {w_yaoshi}—maybe {w_baoguo} #52143 at Cainiao Station has it.")
		_player_bubble.show_rich_line(_player.position + Vector2(0, _player.get_head_top_y()), line, "Old Zhou's Strongbox · Locked", 4.4, 0, _get_cam_bounds())


func _on_planning_hint_requested() -> void:
	_choice_hints_used += 1
	if _lang_mgr == null:
		return
	var known: Array[String] = []
	for id: String in _lang_mgr.items.keys():
		if _lang_mgr.is_exposed(id):
			var it: Dictionary = _lang_mgr.items[id]
			known.append("%s (%s)" % [str(it.get("english", id)), str(it.get("pinyin", ""))])
	var summary: String = ", ".join(known.slice(0, 6)) if known.size() > 0 else "Listen closely & greet Auntie Wang casually!"
	_hud.show_toast("💡 Case #01 Words (No penalty): " + summary, 4.8)
