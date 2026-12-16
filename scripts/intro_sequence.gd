extends Node
## 60-Second Steven Spielberg-Inspired Mystery Prologue ("IntroSequence")
## for Fluent Life (流利生活) — Opening Page of a Cozy Chengdu Mystery Novel.
## Updated Cinematography & Penpot Vector Asset Choreography:
##   - Subject / Bottom-Center Camera Anchoring across every zoom & push-in (zero generic dead-center zooms!)
##   - True Skeleton2D hand-locked suitcase telescoping handle & overnight tote carry across all walking/standing beats
##   - Shot 1 (0-16s): 1A Matte Title Card -> 1B Chengdu Metro Train Arriving & Doors Opening -> 1C Exiting Station Canopy
##   - Shot 2 (16-36s): Ginkgo Lane Tracking intercut with 3 Spielberg Close-Up Inserts:
##       Insert A (Shutters & Windows Closing w/ silhouette hand),
##       Insert B (Top-Down Overhead Mahjong Tile Slam w/ auntie's hand & missing gap + "...402..."),
##       Insert C (Hands-Only Mystery Parcel Drop revealing pinky silver signet ring & watch-gear/anchor wrist tattoo)
##   - Shot 3 (36-46s): 3A Entering Apartment Building on Ginkgo Lane -> 3B Floor 4 Hallway & Apt 402 Doorstep Parcel Reveal
##   - Shot 4 (46-54s): Inside Apartment 402 Listen-First Dictaphone Hook (raw audio/waveform -> decode lock -> 1.5s dead silence)
##   - Shot 5 (54-60s): Warm Light Reveal + "FLUENT LIFE / 流利生活" + letterbox retract + playable Apartment 402 handoff
##   - Hold [Space] for 1.2s circular progress skip straight into playable Apartment 402

const NitWHumanRig = preload("res://scripts/nitw_human_rig.gd")

signal apartment_cutaway_requested
signal hud_reveal_requested
signal intro_finished

const INTRO_AUDIO_DIR: String = "res://assets/audio/intro/"
const INTRO_ART_DIR: String = "res://assets/intro/"
const SKIP_HOLD_DURATION: float = 1.2
const TOTAL_DURATION: float = 60.0

const CREAM: Color = Color("#FBF4DF")
const GOLD: Color = Color("#F6CE62")

var is_running: bool = false

var _camera: Camera2D
var _player: Node2D
var _leaves: Node
var _world: Node
var _audio_hooks: Node
var _metro_x: float = 7450.0
var _floor_y: float = 652.0
var _c_off: float = 2560.0

var _t: float = 0.0
var _prev_cam_x: float = 0.0
var _skip_hold: float = 0.0
var external_skip_held: bool = false
var _triggered: Dictionary = {}
var _switched_to_apt: bool = false
var _hud_revealed: bool = false

# Dynamic English caption timer (strictly synced to real AudioStream duration!)
var _caption_timer: float = 0.0
var _caption_fade: float = 0.0

# Dedicated multi-channel cinematic audio players (existing VO/SFX intact + score & procedural Foley)
var _vo_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _score_player: AudioStreamPlayer
var _amb_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _tape_player: AudioStreamPlayer
var _foley_player: AudioStreamPlayer

var _foley_brake_hiss: AudioStreamWAV
var _foley_door_slide: AudioStreamWAV
var _foley_shutter_click: AudioStreamWAV
var _foley_mahjong_slam: AudioStreamWAV
var _foley_parcel_thump: AudioStreamWAV

var _world_fx: _IntroWorldFX
var _screen_layer: CanvasLayer
var _hallway_stage: _HallwayStage
var _screen_ui: _IntroScreenCanvas


func _ready() -> void:
	_vo_player = _make_player("IntroVOPlayer")
	_music_player = _make_player("IntroMusicPlayer")
	_score_player = _make_player("IntroScorePlayer")
	_amb_player = _make_player("IntroAmbiencePlayer")
	_sfx_player = _make_player("IntroSfxPlayer")
	_tape_player = _make_player("IntroTapePlayer")
	_foley_player = _make_player("IntroFoleyPlayer")

	_foley_brake_hiss = _build_brake_hiss_wav()
	_foley_door_slide = _build_door_slide_wav()
	_foley_shutter_click = _build_shutter_click_wav()
	_foley_mahjong_slam = _build_mahjong_slam_wav()
	_foley_parcel_thump = _build_parcel_thump_wav()


func _make_player(p_name: String) -> AudioStreamPlayer:
	var ap: AudioStreamPlayer = AudioStreamPlayer.new()
	ap.name = p_name
	add_child(ap)
	return ap


func start_sequence(
	p_camera: Camera2D,
	p_player: Node2D,
	p_leaves: Node,
	p_world: Node,
	p_audio_hooks: Node,
	p_metro_x: float,
	p_floor_y: float,
	p_c_off: float
) -> void:
	is_running = true
	_camera = p_camera
	_player = p_player
	_leaves = p_leaves
	_world = p_world
	_audio_hooks = p_audio_hooks
	_metro_x = p_metro_x
	_floor_y = p_floor_y
	_c_off = p_c_off

	_t = 0.0
	_skip_hold = 0.0
	_triggered.clear()
	_switched_to_apt = false
	_hud_revealed = false
	_caption_timer = 0.0
	_caption_fade = 0.0

	if _audio_hooks != null and _audio_hooks.has_method("set_intro_ducking"):
		_audio_hooks.call("set_intro_ducking", true)

	_apply_audio_volumes()

	# Allow bottom-center ground framing above the 12% letterbox bar without vertical clamp drift
	_camera.limit_bottom = 860
	_camera.position_smoothing_enabled = false
	_camera.zoom = Vector2.ONE
	_prev_cam_x = _camera.position.x

	# Position player cleanly inside Metro exit ready to step out gripping telescoping suitcase handle
	_player.position = Vector2(_metro_x + 48.0, _floor_y)
	_player.set("facing", -1)
	_player.set("move_speed_ratio", 0.0)
	_player.set("is_sitting", false)
	_player.set("is_pulling_luggage", true)
	_player.set("luggage_checking_ad", false)
	_player.visible = true

	_cleanup_overlays()
	_world_fx = _IntroWorldFX.new()
	_world_fx.name = "IntroWorldFX"
	_world_fx.z_index = 26
	_world_fx.setup(_c_off, _metro_x, _floor_y)
	get_parent().add_child(_world_fx)

	_screen_layer = CanvasLayer.new()
	_screen_layer.name = "IntroCinematicLayer"
	_screen_layer.layer = 9
	add_child(_screen_layer)

	# Dedicated Floor 4 Hallway stage (Beat 3B) rendered behind letterbox bars & HUD overlays!
	_hallway_stage = _HallwayStage.new()
	_hallway_stage.name = "IntroHallwayStage"
	_hallway_stage.visible = false
	_screen_layer.add_child(_hallway_stage)

	_screen_ui = _IntroScreenCanvas.new()
	_screen_ui.name = "IntroScreenCanvas"
	_screen_layer.add_child(_screen_ui)

	_fire_once("shot1_audio", func() -> void:
		_play_sfx("metroRumbleAndChime.wav", 0.0)
	)


func _process(delta: float) -> void:
	if not is_running:
		return

	# Hold [Space] (or Mobile SKIP button) for 1.2s circular progress skip
	if Input.is_key_pressed(KEY_SPACE) or external_skip_held:
		_skip_hold = minf(SKIP_HOLD_DURATION, _skip_hold + delta)
		if _skip_hold >= SKIP_HOLD_DURATION:
			skip_intro()
			return
	else:
		_skip_hold = maxf(0.0, _skip_hold - delta * 2.4)

	_t += delta
	_update_timeline_cues()
	_update_score_ducking(delta)
	_update_camera_and_actors(delta)
	_update_captions(delta)
	_update_visual_state(delta)

	if _t >= TOTAL_DURATION:
		_finish_intro()


func _update_timeline_cues() -> void:
	# ==========================================================================
	# SHOT 1 (0-16s): Station Title -> Train Pulling In -> Exiting Station
	# ==========================================================================
	if _t >= 0.65:
		_fire_once("vo_01", func() -> void:
			_play_vo_with_caption("vo_01_station.mp3", "Next stop... Ginkgo Lane, Chengdu.")
		)
	# Beat 1B (5-10s): Sleek Chengdu Metro train braking hiss + doors sliding open
	if _t >= 6.45:
		_fire_once("train_brake_hiss", func() -> void:
			_play_foley(_foley_brake_hiss, -3.0)
		)
	if _t >= 7.85:
		_fire_once("train_door_slide", func() -> void:
			_play_foley(_foley_door_slide, -4.0)
			_play_music("wonderThemeSwell.wav", -3.0)
		)
	# Beat 1C (10-16s): Protagonist exits Metro canopy into golden autumn air
	if _t >= 10.1:
		_fire_once("beat1c_exit_gust", func() -> void:
			if _leaves != null and _leaves.has_method("trigger_wind_gust"):
				_leaves.call("trigger_wind_gust", _metro_x - 240.0)
		)
	if _t >= 10.3:
		_fire_once("vo_02", func() -> void:
			_play_vo_with_caption("vo_02_arrival.mp3", "Two suitcases, an online rental ad, and one simple plan: finally learn Mandarin.")
		)
	# Crossfade into cohesive Chengdu autumn cozy-mystery background score (12.5-46.0s!)
	if _t >= 12.5:
		_fire_once("ginkgo_lane_score", func() -> void:
			_play_score("ginkgoLaneScore.wav", -5.0)
		)

	# ==========================================================================
	# SHOT 2 (16-36s): Ginkgo Lane & 3 Spielberg-Style Close-Up Inserts
	# ==========================================================================
	if _t >= 16.0:
		_fire_once("shot2_amb", func() -> void:
			_play_ambience("ambientStreetLayers.wav", -5.5)
		)
	if _t >= 36.2:
		_fire_once("shot3a_amb_continue", func() -> void:
			_play_ambience("ambientStreetLayers.wav", -7.5)
		)
	if _t >= 18.6:
		_fire_once("vo_03a", func() -> void:
			_play_vo_with_caption("vo_03_street_a.mp3", "Yet on Ginkgo Lane, no one is merely passing through...")
		)
	# Insert A (18.8-22.8s): Wooden shutter & shop slats click shut into shadow!
	if _t >= 20.65:
		_fire_once("insert_a_shutter_snap", func() -> void:
			_play_foley(_foley_shutter_click, -1.5)
		)
	# Insert B (24.8-29.4s): Overhead Mahjong tile slam + subtle ambient dip!
	if _t >= 26.35:
		_fire_once("insert_b_mahjong_slam", func() -> void:
			_play_foley(_foley_mahjong_slam, 0.5)
			if _amb_player != null and _amb_player.playing and _is_audio_on():
				var base_amb: float = _master_db() - 3.5
				var tw: Tween = create_tween()
				tw.tween_property(_amb_player, "volume_db", base_amb - 18.0, 0.08)
				tw.tween_interval(0.55)
				tw.tween_property(_amb_player, "volume_db", base_amb, 0.22)
		)
	if _t >= 27.0:
		_fire_once("vo_03b", func() -> void:
			_play_vo_with_caption("vo_03_street_b.mp3", "...behind every doorway and hurried whisper hides a secret you can't decode yet.")
		)
	# Insert C (31.0-36.0s): Hands-only mystery parcel set down on threshold
	if _t >= 32.45:
		_fire_once("insert_c_parcel_drop", func() -> void:
			_play_foley(_foley_parcel_thump, -2.0)
		)

	# ==========================================================================
	# SHOT 3 (36-46s): Entering Apartment Building & Floor 4 Hallway Reveal
	# ==========================================================================
	if _t >= 40.2:
		_fire_once("shot3b_hallway_drone", func() -> void:
			_fade_out_player(_amb_player, 1.2)
			_fade_out_player(_music_player, 1.0)
			_play_music("suspenseDrone.wav", -3.8)
		)
	if _t >= 45.2:
		_fire_once("shot3b_score_fadeout", func() -> void:
			_fade_out_player(_score_player, 1.1)
		)

	# ==========================================================================
	# SHOT 4 (46-54s): Inside Apartment 402 — Listen-First Dictaphone Hook
	# ==========================================================================
	if _t >= 46.0 and not _switched_to_apt:
		_switched_to_apt = true
		if _world_fx != null:
			_world_fx.visible = false
		if _hallway_stage != null:
			_hallway_stage.visible = false
		apartment_cutaway_requested.emit()
		if _world != null and _world.has_method("set_recorder_led_mode"):
			_world.call("set_recorder_led_mode", "pulse")
		if _player != null:
			_player.set("is_holding_dictaphone", true)
	if _t >= 46.2:
		_fire_once("shot4_rec_on", func() -> void:
			_play_sfx("recorderClickOn.wav", 1.2)
			_play_tape("tapeStaticLoop.wav", -4.5)
		)
	# LISTEN FIRST (46.2-49.3s): Raw whisper + faint background murmur + waveform/tone pitch ONLY (zero text!)
	if _t >= 46.6:
		_fire_once("shot4_whisper_raw", func() -> void:
			_caption_timer = 0.0
			_play_vo_only("muffledVoiceClip.mp3", 1.0)
		)
	# DECODE LOCK (49.3-52.5s): Pinyin-to-Hanzi locks "别告诉他们" + blurred [ ??? ] + English caption!
	if _t >= 49.3:
		_fire_once("shot4_decode", func() -> void:
			_play_sfx("keyboardDecodeLock.wav", -1.2)
			if _screen_ui != null:
				_screen_ui.caption_text = "[Static] Whatever you do, don't tell them... [indistinct background voice]"
			_caption_timer = 3.15
		)
	if _t >= 50.2:
		_fire_once("shot4_whisper_echo", func() -> void:
			_play_vo_only("muffledVoiceClip.mp3", -3.0)
		)
	# SHARP CLICK OFF -> 1.5s OF COMPLETE DEAD SILENCE (52.5-54.0s) while red LED pulses once!
	if _t >= 52.5:
		_fire_once("shot4_rec_off", func() -> void:
			_tape_player.stop()
			_vo_player.stop()
			_music_player.stop()
			_score_player.stop()
			_amb_player.stop()
			_caption_timer = 0.0
			_play_sfx("recorderClickOff.wav", 2.2)
			if _world != null and _world.has_method("set_recorder_led_mode"):
				_world.call("set_recorder_led_mode", "single_blink")
		)

	# ==========================================================================
	# SHOT 5 (54-60s): Title Reveal & Seamless Playable Handoff in Apt 402
	# ==========================================================================
	if _t >= 54.0:
		_fire_once("shot5_sting", func() -> void:
			_play_music("titleSting.wav", -0.8)
			if _world != null and _world.has_method("set_recorder_led_mode"):
				_world.call("set_recorder_led_mode", "pulse")
		)
	if _t >= 54.25:
		_fire_once("vo_04", func() -> void:
			_play_vo_with_caption("vo_04_title.mp3", "Fluent Life. Notice everything. Decode the street.", 4.8)
		)
	if _t >= 58.2 and not _hud_revealed:
		_hud_revealed = true
		hud_reveal_requested.emit()


## Places a world-space subject anchor (e.g., character's feet on ground plane) at an exact
## normalized viewport coordinate (default: bottom-center (0.50, 0.80), safely above the 12% letterbox bar!).
func _frame_subject(world_anchor: Vector2, zoom_val: float, screen_uv: Vector2 = Vector2(0.50, 0.80)) -> Vector2:
	var view_w: float = 1280.0 / maxf(0.1, zoom_val)
	var view_h: float = 720.0 / maxf(0.1, zoom_val)
	return Vector2(
		world_anchor.x - (screen_uv.x - 0.5) * view_w,
		world_anchor.y - (screen_uv.y - 0.5) * view_h
	)


func _update_camera_and_actors(delta: float) -> void:
	if _camera == null:
		return

	var cam_pos: Vector2 = _camera.position
	var cam_zoom: float = 1.0
	var player_walking: bool = false

	if _t < 10.0:
		# Shot 1A (0-5s matte title card) & 1B (5-10s Penpot Metro train arrival overlay):
		# Pre-stage street camera cleanly at the Metro exit canopy anchored bottom-center!
		cam_zoom = 1.24
		cam_pos = _frame_subject(Vector2(_metro_x - 80.0, _floor_y), cam_zoom, Vector2(0.50, 0.80))
		if _player != null:
			_player.position = Vector2(_metro_x + 48.0, _floor_y)
			_player.set("facing", -1)
			_player.set("move_speed_ratio", 0.0)
			_player.set("is_pulling_luggage", true)
			_player.set("luggage_checking_ad", false)
	elif _t < 16.0:
		# Beat 1C (10-16s): Protagonist steps out of Metro exit canopy gripping telescoping suitcase handle,
		# pauses beneath the blue-and-white station sign checking rental ad, then begins down Ginkgo Lane!
		if _player != null:
			var px: float = _metro_x + 48.0
			var checking_ad: bool = false
			if _t <= 12.6:
				var wp1: float = _smoothstep(10.0, 12.6, _t)
				px = lerpf(_metro_x + 48.0, _metro_x - 118.0, wp1)
				_player.set("move_speed_ratio", 0.50)
				player_walking = true
			elif _t < 14.1:
				px = _metro_x - 118.0
				_player.set("move_speed_ratio", 0.0)
				checking_ad = true
			else:
				var wp2: float = _smoothstep(14.1, 16.0, _t)
				px = lerpf(_metro_x - 118.0, _metro_x - 295.0, wp2)
				_player.set("move_speed_ratio", 0.48)
				player_walking = true
			_player.position = Vector2(px, _floor_y)
			_player.set("facing", -1)
			_player.set("is_pulling_luggage", true)
			_player.set("luggage_checking_ad", checking_ad)
			if player_walking and _leaves != null and _leaves.has_method("disturb_at"):
				if int(_t * 12.0) != int((_t - delta) * 12.0):
					_leaves.call("disturb_at", px + 18.0, _floor_y, -110.0, 0.55)

		# Gentle subject-targeted push-in toward protagonist anchored BOTTOM-CENTER (feet + suitcase wheels locked!)
		var push_p: float = _smoothstep(10.2, 14.4, _t)
		cam_zoom = lerpf(1.22, 1.44, push_p)
		var subj_x: float = (_player.position.x - 12.0) if _player != null else (_metro_x - 120.0)
		cam_pos = _frame_subject(Vector2(subj_x, _floor_y), cam_zoom, Vector2(0.52, 0.80))
	elif _t < 36.0:
		# Shot 2 (16-36s): Ginkgo Lane tracking intercut with 3 Penpot Close-Up Inserts
		# Keep protagonist walking naturally along Ginkgo Lane during live street windows (16-18.8s),
		# and frame Mr. Chen / Mahjong Park bottom-center during bridge beats!
		if _t < 18.8:
			var p_walk: float = _smoothstep(16.0, 18.8, _t)
			var px: float = lerpf(_metro_x - 295.0, 6820.0, p_walk)
			if _player != null:
				_player.position = Vector2(px, _floor_y)
				_player.set("facing", -1)
				_player.set("move_speed_ratio", 0.54)
				_player.set("is_pulling_luggage", true)
				_player.set("luggage_checking_ad", false)
				player_walking = true
			cam_zoom = lerpf(1.44, 1.24, p_walk)
			cam_pos = _frame_subject(Vector2(px - 28.0, _floor_y), cam_zoom, Vector2(0.54, 0.80))
		elif _t < 24.8:
			# During Insert A (18.8-22.8s) & Street Bridge 1 (22.8-24.8s): glide past Fluent Life Café & Mr. Chen
			var p_cafe: float = _smoothstep(22.6, 24.8, _t)
			var track_x: float = lerpf(_c_off + 2180.0, _c_off + 1960.0, p_cafe)
			cam_zoom = lerpf(1.22, 1.38, p_cafe)
			cam_pos = _frame_subject(Vector2(track_x, _floor_y), cam_zoom, Vector2(0.50, 0.80))
		elif _t < 31.0:
			# During Insert B (24.8-29.4s) & Street Bridge 2 (29.4-31.0s): pan west from Mahjong Park toward Apartment block
			var p_lane: float = _smoothstep(29.2, 31.0, _t)
			var track_x: float = lerpf(1810.0, _c_off + 820.0, p_lane)
			cam_zoom = lerpf(1.36, 1.20, p_lane)
			cam_pos = _frame_subject(Vector2(track_x, _floor_y), cam_zoom, Vector2(0.50, 0.80))
		else:
			# During Insert C (31.0-36.0s): pre-position protagonist & camera for Beat 3A Apartment Entrance!
			var start_3a_x: float = _c_off + 748.0
			if _player != null:
				_player.position = Vector2(start_3a_x, _floor_y)
				_player.set("facing", -1)
				_player.set("move_speed_ratio", 0.45)
				_player.set("is_pulling_luggage", true)
				_player.set("luggage_checking_ad", false)
			cam_zoom = 1.28
			cam_pos = _frame_subject(Vector2(start_3a_x, _floor_y), cam_zoom, Vector2(0.54, 0.80))
	elif _t < 40.2:
		# Beat 3A (36-40.2s): Subject-anchored tracking shot following protagonist (gripping suitcase handle!)
		# down Ginkgo Lane and stepping cleanly into the weathered entrance doorway (单元门) of Apartment 402's building!
		var door_x: float = _c_off + 482.0
		var walk_p: float = _smoothstep(36.0, 39.55, _t)
		var px: float = lerpf(_c_off + 748.0, door_x, walk_p)
		if _player != null:
			_player.position = Vector2(px, _floor_y)
			_player.set("facing", -1)
			_player.set("is_pulling_luggage", true)
			_player.set("luggage_checking_ad", false)
			_player.set("move_speed_ratio", 0.56 if _t < 39.55 else 0.0)
			# Smooth fade-in through the weathered apartment building entrance door!
			var enter_fade: float = 1.0 - _smoothstep(39.45, 40.05, _t)
			_player.modulate.a = enter_fade
			player_walking = (_t < 39.55)
			if player_walking and _leaves != null and _leaves.has_method("disturb_at"):
				if int(_t * 10.0) != int((_t - delta) * 10.0):
					_leaves.call("disturb_at", px + 14.0, _floor_y, -95.0, 0.45)
		cam_zoom = lerpf(1.28, 1.54, _smoothstep(36.2, 40.0, _t))
		var focus_x: float = lerpf(px, door_x, _smoothstep(38.4, 39.8, _t))
		cam_pos = _frame_subject(Vector2(focus_x, _floor_y), cam_zoom, Vector2(0.50, 0.80))
	elif _t < 46.0:
		# Beat 3B (40.2-46.0s): Dimly lit Floor 4 Hallway & Doorstep Reveal!
		# Driven by our dedicated Penpot _HallwayStage with live Skeleton2D hero gripping suitcase handle!
		if _player != null:
			_player.modulate.a = 1.0
		if _hallway_stage != null:
			_hallway_stage.visible = true
			_hallway_stage.update_hallway(_t, delta)
	elif _t < 54.0:
		# Shot 4 (46-54s): Inside Apartment 402 — Subject-Targeted Push-In onto Protagonist holding Portable Dictaphone beside Apt 402 Door!
		var prop_anchor: Vector2 = Vector2(532.0, 520.0)
		if _t < 49.3:
			var p0: float = _smoothstep(46.0, 49.3, _t)
			cam_zoom = lerpf(1.65, 1.92, p0)
			cam_pos = _frame_subject(prop_anchor, cam_zoom, Vector2(0.50, 0.68))
		elif _t < 52.5:
			var p1: float = _smoothstep(49.3, 52.5, _t)
			cam_zoom = lerpf(1.92, 1.50, p1)
			cam_pos = _frame_subject(prop_anchor, cam_zoom, Vector2(0.50, 0.68))
		else:
			# 52.5-54.0s: Hold tight in dead silence on protagonist raising the handheld Dictaphone!
			cam_zoom = 1.56
			cam_pos = _frame_subject(Vector2(540.0, 512.0), cam_zoom, Vector2(0.50, 0.68))
	else:
		# Shot 5 (54-60s): Warm light reveal & graceful pull-back from Apartment 402 to full playable frame!
		var p: float = _smoothstep(54.0, 58.6, _t)
		cam_zoom = lerpf(1.56, 1.0, p)
		var start_pos: Vector2 = _frame_subject(Vector2(540.0, 512.0), 1.56, Vector2(0.50, 0.68))
		cam_pos = start_pos.lerp(Vector2(640.0, 360.0), p)
		if p > 0.65 and _player != null:
			_player.set("is_holding_dictaphone", false)

	_camera.position = cam_pos
	_camera.zoom = Vector2(cam_zoom, cam_zoom)

	# Dynamic autumn ginkgo leaves swirling with camera pan momentum on live street shots!
	if not _switched_to_apt and _leaves != null and _t >= 10.0 and _t < 40.2:
		var cam_vx: float = (cam_pos.x - _prev_cam_x) / maxf(0.001, delta)
		if absf(cam_vx) > 85.0 and _leaves.has_method("disturb_at"):
			_leaves.call("disturb_at", cam_pos.x + randf_range(-420.0, 420.0), _floor_y - randf_range(0.0, 120.0), -cam_vx * 0.35, 0.58)
	_prev_cam_x = cam_pos.x

	if _world_fx != null and _world_fx.visible:
		_world_fx.update_cinematic(_t, delta, _player.position if _player != null else Vector2.ZERO, player_walking)


func _update_captions(delta: float) -> void:
	if _caption_timer > 0.0:
		_caption_timer = maxf(0.0, _caption_timer - delta)
		_caption_fade = minf(1.0, _caption_fade + delta * 5.2)
	else:
		_caption_fade = maxf(0.0, _caption_fade - delta * 3.8)


func _update_visual_state(delta: float) -> void:
	if _screen_ui == null:
		return

	# Letterbox bars: slide in 0.0-0.60s, stay full until 58.0s, retract smoothly 58.0-59.8s
	var bar_prog: float = 1.0
	if _t < 0.60:
		bar_prog = _smoothstep(0.0, 0.60, _t)
	elif _t >= 58.0:
		bar_prog = 1.0 - _smoothstep(58.0, 59.8, _t)

	# Shot 1A Matte Black Paper Grain curtain (0.0-5.15s)
	var matte_alpha: float = 0.0
	if _t < 0.55:
		matte_alpha = _smoothstep(0.0, 0.55, _t)
	elif _t < 4.75:
		matte_alpha = 1.0
	elif _t < 5.35:
		matte_alpha = 1.0 - _smoothstep(4.75, 5.35, _t)

	# Warm golden twilight flare wipes & transition blooms
	var flare_alpha: float = 0.0
	if _t >= 4.65 and _t <= 5.55:
		# Twilight flare wipe from Title Card -> Arriving Metro Train (Beat 1B)
		flare_alpha = sin(PI * ((_t - 4.65) / 0.90)) * 0.90
	elif _t >= 9.65 and _t <= 10.45:
		# Warm golden autumn sun wipe from Underground Platform -> Street Metro Exit Canopy (Beat 1C)
		flare_alpha = sin(PI * ((_t - 9.65) / 0.80)) * 0.88
	elif _t >= 54.0 and _t <= 56.2:
		# Shot 5 warm reveal light swell!
		flare_alpha = sin(PI * ((_t - 54.0) / 2.2)) * 0.44

	# Dark cinematic crossfade wipes (Entering Apartment -> Hallway; Hallway -> Apt 402 Interior)
	var fade_black: float = 0.0
	if _t >= 39.75 and _t <= 40.65:
		fade_black = sin(PI * ((_t - 39.75) / 0.90)) * 0.96
	elif _t >= 45.65 and _t <= 46.35:
		fade_black = sin(PI * ((_t - 45.65) / 0.70)) * 0.92

	# Atmospheric vignette tailored to every beat & Spielberg insert
	var vig: float = 0.16
	if _t >= 5.0 and _t < 10.0:
		vig = 0.30 # Underground Metro platform atmosphere
	elif _t >= 18.8 and _t <= 22.8:
		vig = 0.42 # Insert A: Shutters closing into shadow
	elif _t >= 24.8 and _t <= 29.4:
		vig = 0.36 # Insert B: Overhead Mahjong tile drop
	elif _t >= 31.0 and _t <= 36.0:
		vig = 0.50 # Insert C: Hands-only mystery parcel drop
	elif _t >= 40.2 and _t < 46.0:
		vig = 0.48 # Beat 3B: Dimly lit Floor 4 hallway
	elif _t >= 46.0 and _t < 52.5:
		vig = 0.54 # Shot 4: Noir Apartment 402 Dictaphone close-up
	elif _t >= 52.5 and _t < 54.0:
		vig = 0.84 # 1.5s dead silence & single red LED blink!
	elif _t >= 54.0:
		vig = lerpf(0.84, 0.0, _smoothstep(54.0, 58.6, _t))

	_screen_ui.t = _t
	_screen_ui.bar_progress = bar_prog
	_screen_ui.matte_alpha = matte_alpha
	_screen_ui.flare_alpha = flare_alpha
	_screen_ui.fade_black = fade_black
	_screen_ui.vignette_strength = vig
	_screen_ui.caption_alpha = _caption_fade
	_screen_ui.skip_progress = clampf(_skip_hold / SKIP_HOLD_DURATION, 0.0, 1.0)
	_screen_ui.dt_accum += delta
	_screen_ui.queue_redraw()


func skip_intro() -> void:
	if not is_running:
		return
	_stop_all_audio()
	if _player != null:
		_player.set("is_pulling_luggage", false)
		_player.set("luggage_checking_ad", false)
		_player.set("is_holding_dictaphone", false)
		_player.modulate.a = 1.0
	if not _switched_to_apt:
		_switched_to_apt = true
		apartment_cutaway_requested.emit()
	if _world != null and _world.has_method("set_recorder_led_mode"):
		_world.call("set_recorder_led_mode", "pulse")
	if _camera != null:
		_camera.limit_bottom = 720
		_camera.zoom = Vector2.ONE
		_camera.position = Vector2(640.0, 360.0)
		_camera.position_smoothing_enabled = true
	if not _hud_revealed:
		_hud_revealed = true
		hud_reveal_requested.emit()
	_finish_intro()


func _finish_intro() -> void:
	if not is_running:
		return
	is_running = false
	_stop_all_audio()
	if _player != null:
		_player.set("is_pulling_luggage", false)
		_player.set("luggage_checking_ad", false)
		_player.set("is_holding_dictaphone", false)
		_player.modulate.a = 1.0
	if _audio_hooks != null and _audio_hooks.has_method("set_intro_ducking"):
		_audio_hooks.call("set_intro_ducking", false)
	if _world != null and _world.has_method("set_recorder_led_mode"):
		_world.call("set_recorder_led_mode", "pulse")
	if _camera != null:
		_camera.limit_bottom = 720
		_camera.zoom = Vector2.ONE
		_camera.position = Vector2(640.0, 360.0)
		_camera.position_smoothing_enabled = true
	_cleanup_overlays()
	intro_finished.emit()


func _cleanup_overlays() -> void:
	if _world_fx != null and is_instance_valid(_world_fx):
		_world_fx.queue_free()
	_world_fx = null
	if _screen_layer != null and is_instance_valid(_screen_layer):
		_screen_layer.queue_free()
	_screen_layer = null
	_hallway_stage = null
	_screen_ui = null


func _stop_all_audio() -> void:
	for ap: AudioStreamPlayer in [_vo_player, _music_player, _score_player, _amb_player, _sfx_player, _tape_player, _foley_player]:
		if ap != null:
			ap.stop()


func _fire_once(key: String, fn: Callable) -> void:
	if _triggered.get(key, false):
		return
	_triggered[key] = true
	fn.call()


func _is_audio_on() -> bool:
	if _audio_hooks != null:
		return bool(_audio_hooks.get("audio_enabled"))
	return true


func _is_vo_on() -> bool:
	if _audio_hooks != null:
		return bool(_audio_hooks.get("audio_enabled")) and bool(_audio_hooks.get("voiceover_enabled"))
	return true


func _master_db() -> float:
	var mv: float = 0.85
	if _audio_hooks != null:
		mv = float(_audio_hooks.get("master_volume"))
	return linear_to_db(maxf(0.001, mv))


func _apply_audio_volumes() -> void:
	var base: float = _master_db() if _is_audio_on() else -80.0
	_vo_player.volume_db = base + 1.0 if _is_vo_on() else -80.0
	_music_player.volume_db = base - 3.0
	_score_player.volume_db = base - 5.0
	_amb_player.volume_db = base - 5.5
	_sfx_player.volume_db = base - 1.0
	_tape_player.volume_db = base - 4.5
	_foley_player.volume_db = base - 2.0


func _update_score_ducking(delta: float) -> void:
	if _score_player == null or not _score_player.playing or not _is_audio_on():
		return
	if _t >= 45.2:
		return
	var base_score: float = _master_db() - 5.0
	var target_db: float = base_score - (3.5 if (_vo_player != null and _vo_player.playing) else 0.0)
	_score_player.volume_db = lerpf(_score_player.volume_db, target_db, minf(1.0, delta * 3.5))


func _play_score(fname: String, db_off: float = -5.0) -> void:
	if not _is_audio_on():
		return
	var st: AudioStream = _load_audio(fname)
	if st != null:
		_score_player.stream = st
		_score_player.volume_db = _master_db() + db_off
		_score_player.play()


func _load_audio(fname: String) -> AudioStream:
	var full: String = INTRO_AUDIO_DIR + fname
	if ResourceLoader.exists(full):
		var res: Resource = load(full)
		if res is AudioStream:
			return res
	return null


func _play_vo_with_caption(fname: String, en_caption: String, min_dur: float = 0.0) -> void:
	var st: AudioStream = _load_audio(fname)
	var dur: float = 4.2
	if st != null:
		dur = maxf(min_dur, st.get_length() + 0.35)
		if _is_vo_on():
			_vo_player.stream = st
			_vo_player.volume_db = _master_db() + 1.0
			_vo_player.play()
	else:
		dur = maxf(min_dur, 4.2)
	if _screen_ui != null:
		_screen_ui.caption_text = en_caption
	_caption_timer = dur


func _play_vo_only(fname: String, db_off: float = 0.0) -> void:
	if not _is_vo_on():
		return
	var st: AudioStream = _load_audio(fname)
	if st != null:
		_vo_player.stream = st
		_vo_player.volume_db = _master_db() + db_off
		_vo_player.play()


func _play_music(fname: String, db_off: float = 0.0) -> void:
	if not _is_audio_on():
		return
	var st: AudioStream = _load_audio(fname)
	if st != null:
		_music_player.stream = st
		_music_player.volume_db = _master_db() + db_off
		_music_player.play()


func _play_ambience(fname: String, db_off: float = 0.0) -> void:
	if not _is_audio_on():
		return
	var st: AudioStream = _load_audio(fname)
	if st != null:
		_amb_player.stream = st
		_amb_player.volume_db = _master_db() + db_off
		_amb_player.play()


func _play_sfx(fname: String, db_off: float = 0.0) -> void:
	if not _is_audio_on():
		return
	var st: AudioStream = _load_audio(fname)
	if st != null:
		_sfx_player.stream = st
		_sfx_player.volume_db = _master_db() + db_off
		_sfx_player.play()


func _play_tape(fname: String, db_off: float = 0.0) -> void:
	if not _is_audio_on():
		return
	var st: AudioStream = _load_audio(fname)
	if st != null:
		_tape_player.stream = st
		_tape_player.volume_db = _master_db() + db_off
		_tape_player.play()


func _play_foley(st: AudioStreamWAV, db_off: float = 0.0) -> void:
	if not _is_audio_on() or st == null or _foley_player == null:
		return
	_foley_player.stream = st
	_foley_player.volume_db = _master_db() + db_off
	_foley_player.play()


func _fade_out_player(ap: AudioStreamPlayer, dur: float) -> void:
	if ap == null or not ap.playing:
		return
	var tw: Tween = create_tween()
	tw.tween_property(ap, "volume_db", -52.0, dur)
	tw.tween_callback(func() -> void:
		if ap != null:
			ap.stop()
	)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var u: float = clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


# ==============================================================================
# PROCEDURAL TACTILE FOLEY (Zero modifications to existing VO/SFX assets!)
# ==============================================================================
func _build_brake_hiss_wav() -> AudioStreamWAV:
	var rate: int = 16000
	var samples: int = int(rate * 1.15)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var hp: float = 0.0
	var prev: float = 0.0
	for i: int in range(samples):
		var p: float = float(i) / float(samples)
		var env: float = sin(PI * clampf(p * 1.2, 0.0, 1.0)) * (1.0 - p * 0.65)
		var n: float = randf_range(-1.0, 1.0)
		hp = 0.72 * (hp + n - prev)
		prev = n
		var squeal: float = sin(TAU * lerpf(1680.0, 1340.0, p) * (float(i) / float(rate))) * 0.045 * (1.0 - p)
		var sig: float = clampf((hp * 0.16 + squeal) * env, -0.9, 0.9)
		var s16: int = int(sig * 32767.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_door_slide_wav() -> AudioStreamWAV:
	var rate: int = 16000
	var samples: int = int(rate * 0.72)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	var lp: float = 0.0
	for i: int in range(samples):
		var p: float = float(i) / float(samples)
		var t_s: float = float(i) / float(rate)
		var chime: float = sin(TAU * 880.0 * t_s) * exp(-t_s * 14.0) * 0.22
		var n: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.18)
		var slide: float = lp * sin(PI * p) * 0.16
		var sig: float = clampf(chime + slide, -0.9, 0.9)
		var s16: int = int(sig * 32767.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_shutter_click_wav() -> AudioStreamWAV:
	var rate: int = 22050
	var samples: int = int(rate * 0.14)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var t_s: float = float(i) / float(rate)
		var env1: float = exp(-t_s * 65.0)
		var env2: float = exp(-maxf(0.0, t_s - 0.045) * 110.0) if t_s >= 0.045 else 0.0
		var wood: float = (sin(TAU * 320.0 * t_s) * 0.45 + randf_range(-0.35, 0.35)) * env1
		var latch: float = (sin(TAU * 2150.0 * t_s) * 0.38 + sin(TAU * 940.0 * t_s) * 0.28) * env2
		var sig: float = clampf((wood + latch) * 0.52, -0.9, 0.9)
		var s16: int = int(sig * 32767.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_mahjong_slam_wav() -> AudioStreamWAV:
	var rate: int = 22050
	var samples: int = int(rate * 0.085)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var t_s: float = float(i) / float(rate)
		var env: float = exp(-t_s * 72.0)
		var clack: float = (sin(TAU * 1380.0 * t_s) * 0.55 + sin(TAU * 2920.0 * t_s) * 0.34 + sin(TAU * 520.0 * t_s) * 0.22 + randf_range(-0.22, 0.22)) * env * 0.58
		var s16: int = clampi(int(clack * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _build_parcel_thump_wav() -> AudioStreamWAV:
	var rate: int = 16000
	var samples: int = int(rate * 0.16)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples * 2)
	for i: int in range(samples):
		var t_s: float = float(i) / float(rate)
		var env: float = exp(-t_s * 36.0)
		var sig: float = (sin(TAU * lerpf(165.0, 82.0, t_s * 5.0) * t_s) * 0.62 + randf_range(-0.18, 0.18) * exp(-t_s * 85.0)) * env * 0.45
		var s16: int = clampi(int(sig * 32767.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# ==============================================================================
# IN-WORLD STREET ATMOSPHERE & LIVE BRIDGE CHOREOGRAPHY
# (Protagonist luggage is now natively hand-locked inside NitWHumanRig!)
# ==============================================================================
class _IntroWorldFX extends Node2D:
	var c_off: float = 2560.0
	var metro_x: float = 7450.0
	var floor_y: float = 652.0
	var t: float = 0.0
	var player_pos: Vector2 = Vector2.ZERO
	var player_walking: bool = false
	var _chen_rig: NitWHumanRig = null
	var _ac_cat_rig: NitWHumanRig = null

	func setup(p_c_off: float, p_metro_x: float, p_floor_y: float) -> void:
		c_off = p_c_off
		metro_x = p_metro_x
		floor_y = p_floor_y

		# Chubby ginger cat (Mantou) perched calmly watching Ginkgo Lane
		_ac_cat_rig = NitWHumanRig.new()
		_ac_cat_rig.setup(NitWHumanRig.make_preset("mantou"), -1)
		_ac_cat_rig.position = Vector2(6854.0, floor_y - 166.0)
		_ac_cat_rig.is_sitting = true
		add_child(_ac_cat_rig)

		# Mr. Chen in camel wool coat glimpsed outside Fluent Life Café during Street Bridge 1 (22.8-24.8s)
		_chen_rig = NitWHumanRig.new()
		_chen_rig.setup(NitWHumanRig.make_preset("mr_chen"), -1)
		_chen_rig.position = Vector2(c_off + 2080.0, floor_y)
		_chen_rig.visible = false
		add_child(_chen_rig)

	func update_cinematic(p_t: float, _delta: float, p_player_pos: Vector2, p_walking: bool) -> void:
		t = p_t
		player_pos = p_player_pos
		player_walking = p_walking

		if _chen_rig != null and is_instance_valid(_chen_rig):
			if t >= 22.4 and t <= 25.2:
				_chen_rig.visible = true
				var p: float = clampf((t - 23.2) / 1.7, 0.0, 1.0)
				_chen_rig.position = Vector2(lerpf(c_off + 2080.0, c_off + 1890.0, p), floor_y)
				_chen_rig.facing = 1 if t < 23.2 else -1
				_chen_rig.move_speed_ratio = 0.0 if t < 23.2 else 0.78
				_chen_rig.modulate.a = clampf(1.0 - maxf(0.0, (p - 0.65) / 0.35), 0.0, 1.0)
			else:
				_chen_rig.visible = false
		queue_redraw()

	func _draw() -> void:
		# Subtle dark ground skirt below y=720 so bottom-center letterboxed framing never shows empty clear color
		draw_rect(Rect2(0.0, 720.0, 8200.0, 220.0), Color("#19171B"), true)

		# Warm Volumetric Light Beams (God Rays) spilling from Metro canopy & shop windows
		var rays: Array = [
			[metro_x - 10.0, 290.0, 220.0, 380.0, Color(0.84, 0.94, 1.0, 0.14)],
			[metro_x - 180.0, 310.0, 180.0, 350.0, Color(1.0, 0.86, 0.56, 0.13)],
			[7035.0, 395.0, 165.0, 260.0, Color(1.0, 0.84, 0.48, 0.12)],
			[c_off + 2110.0, 380.0, 270.0, 280.0, Color(1.0, 0.84, 0.48, 0.16)],
			[c_off + 482.0, 390.0, 170.0, 275.0, Color(1.0, 0.84, 0.50, 0.17)],
		]
		for r: Array in rays:
			var rx: float = float(r[0])
			var ry: float = float(r[1])
			var rw: float = float(r[2])
			var rh: float = float(r[3])
			var col: Color = r[4]
			var shimmer: float = 0.86 + 0.14 * sin(t * 1.4 + rx * 0.01)
			var c_top: Color = Color(col.r, col.g, col.b, col.a * shimmer)
			var c_bot: Color = Color(col.r, col.g, col.b, 0.0)
			draw_polygon(PackedVector2Array([
				Vector2(rx - rw * 0.35, ry),
				Vector2(rx + rw * 0.35, ry),
				Vector2(rx + rw * 0.72, ry + rh),
				Vector2(rx - rw * 0.85, ry + rh),
			]), PackedColorArray([c_top, c_top, c_bot, c_bot]))

		for lx: float in [7035.0, 6660.0, c_off + 2149.0, c_off + 1936.0, c_off + 482.0, 1720.0]:
			var pulse: float = 0.85 + 0.15 * sin(t * 2.1 + lx * 0.02)
			draw_circle(Vector2(lx, 368.0), 76.0, Color(1.0, 0.60, 0.22, 0.085 * pulse))

		# Rising Baozi steam
		var base: Vector2 = Vector2(7035.0, floor_y - 78.0)
		for i: int in range(4):
			var prog: float = fmod(t * 0.42 + float(i) * 0.25, 1.0)
			var a: float = sin(PI * prog) * 0.36
			var sx: float = base.x + sin(prog * TAU + float(i)) * 9.0 + float(i - 1.5) * 14.0
			var sy: float = base.y - prog * 46.0
			draw_circle(Vector2(sx, sy), 5.0 + prog * 7.0, Color(1.0, 0.97, 0.90, a))


# ==============================================================================
# BEAT 3B: FLOOR 4 INTERIOR HALLWAY & DOORSTEP REVEAL STAGE (40.2s - 46.0s)
# Renders Penpot hallway art + live Skeleton2D hero gripping suitcase handle,
# with dynamic subject-targeted bottom-center camera push-in to Apt 402's parcel!
# ==============================================================================
class _HallwayStage extends Node2D:
	var _opaque_bg: ColorRect
	var _cam_xform_root: Node2D
	var _bg_sp: Sprite2D
	var _clues_sp: Sprite2D
	var _hero: NitWHumanRig
	var _flicker_overlay: _HallwaySignageAndLight
	var _t: float = 40.2

	func _ready() -> void:
		# Solid full-viewport opaque backdrop so the underlying Street scene NEVER bleeds through!
		_opaque_bg = ColorRect.new()
		_opaque_bg.name = "HallwayOpaqueBackdrop"
		_opaque_bg.color = Color("#141418")
		_opaque_bg.size = Vector2(1280.0, 720.0)
		_opaque_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_opaque_bg)

		_cam_xform_root = Node2D.new()
		_cam_xform_root.name = "HallwayCameraPivot"
		add_child(_cam_xform_root)

		# Expanded 1920x720 hallway background shifted -640px left to seamlessly cover all left-pan framing!
		_bg_sp = Sprite2D.new()
		_bg_sp.centered = false
		_bg_sp.position = Vector2(-640.0, 0.0)
		_bg_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if ResourceLoader.exists(INTRO_ART_DIR + "beat3b_hallway_bg.svg"):
			_bg_sp.texture = load(INTRO_ART_DIR + "beat3b_hallway_bg.svg")
		_cam_xform_root.add_child(_bg_sp)

		# Dynamic door numbers ("401" and "402" — zero text baked into SVGs!) + subtle corridor lamp flicker
		_flicker_overlay = _HallwaySignageAndLight.new()
		_flicker_overlay.z_index = 2
		_cam_xform_root.add_child(_flicker_overlay)

		# Exact unmarked brown/red-tied parcel from Insert C + faded red notice on Apt 402's doorstep!
		_clues_sp = Sprite2D.new()
		_clues_sp.centered = false
		_clues_sp.position = Vector2(882.0, 526.0)
		_clues_sp.z_index = 4
		_clues_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if ResourceLoader.exists(INTRO_ART_DIR + "beat3b_doorstep_clues.svg"):
			_clues_sp.texture = load(INTRO_ART_DIR + "beat3b_doorstep_clues.svg")
		_cam_xform_root.add_child(_clues_sp)

		# Live Skeleton2D Protagonist walking down Floor 4 corridor gripping suitcase handle & tote!
		_hero = NitWHumanRig.new()
		var prof: Dictionary = NitWHumanRig.make_preset("player")
		prof["scale"] = 0.215 # Sized cleanly to hallway door height (~200px tall for 300px door)
		_hero.setup(prof, 1)
		_hero.position = Vector2(180.0, 588.0)
		_hero.is_pulling_luggage = true
		_hero.luggage_checking_ad = false
		_hero.z_index = 6
		_cam_xform_root.add_child(_hero)

	func update_hallway(p_t: float, _delta: float) -> void:
		_t = p_t
		if _flicker_overlay != null:
			_flicker_overlay.t = p_t
			_flicker_overlay.queue_redraw()

		# Protagonist walks down Floor 4 corridor toward Apartment 402 (40.2 -> 43.3s), then slows to a stop!
		var walk_p: float = smoothstep(40.3, 43.3, p_t)
		var hx: float = lerpf(190.0, 778.0, walk_p)
		var is_moving: bool = (p_t >= 40.3 and p_t < 43.25)
		if _hero != null:
			_hero.position = Vector2(hx, 588.0)
			_hero.facing = 1
			_hero.move_speed_ratio = 0.56 if is_moving else 0.0
			_hero.is_pulling_luggage = true

		# Subject-Targeted Bottom-Center Camera Transform:
		# Track protagonist feet bottom-center while walking, then push directly onto Apt 402's doorstep parcel & red notice!
		# Clamped strictly inside expanded -640..1280 hallway bounds so zero background ever leaks on left or right!
		var reveal_p: float = smoothstep(43.1, 45.7, p_t)
		var zoom_val: float = lerpf(1.16, 1.88, reveal_p)
		var subject_pt: Vector2 = Vector2(lerpf(hx + 60.0, 938.0, reveal_p), lerpf(588.0, 582.0, reveal_p))
		var target_screen: Vector2 = Vector2(lerpf(620.0, 660.0, reveal_p), lerpf(570.0, 540.0, reveal_p))
		var cam_pos: Vector2 = target_screen - subject_pt * zoom_val
		var max_x: float = 640.0 * zoom_val
		var min_x: float = 1280.0 - 1280.0 * zoom_val
		cam_pos.x = clampf(cam_pos.x, min_x, max_x)
		_cam_xform_root.scale = Vector2(zoom_val, zoom_val)
		_cam_xform_root.position = cam_pos


class _HallwaySignageAndLight extends Node2D:
	var t: float = 0.0
	var _font: Font

	func _ready() -> void:
		_font = ThemeDB.fallback_font

	func _draw() -> void:
		if _font == null:
			return
		# Crisp code-rendered apartment door plaques ("401" and "402")
		_draw_plaque_text("401", Vector2(510.0, 263.0), 13, Color("#CFD6DE"))
		_draw_plaque_text("402", Vector2(945.0, 261.0), 16, Color("#F6CE62"))

		# Subtle warm tungsten hallway bulb flicker over Apartment 402!
		var flick: float = 0.88 + 0.12 * sin(t * 7.5) * sin(t * 19.0)
		draw_circle(Vector2(945.0, 178.0), 42.0, Color(1.0, 0.86, 0.50, 0.18 * flick))
		draw_circle(Vector2(946.0, 578.0), 96.0, Color(1.0, 0.82, 0.44, 0.12 * flick))

	func _draw_plaque_text(txt: String, center: Vector2, fsz: int, col: Color) -> void:
		var sz: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		draw_string(_font, Vector2(center.x - sz.x * 0.5, center.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


# ==============================================================================
# SCREEN-SPACE CINEMATIC CANVAS
# Renders:
#   - Beat 1B: Penpot Chengdu Metro Train Arriving & Doors Opening (5-10s)
#   - Shot 2 Inserts A, B, C (Penpot Spielberg Close-Up Inserts w/ subject-targeted zooms!)
#   - Shot 1A Matte Paper Grain Title Card, Shot 4 Listen-First Dictaphone UI,
#     Shot 5 Title Reveal, 12% Letterbox Bars, Captions, & Hold [Space] Skip Ring
# ==============================================================================
class _IntroScreenCanvas extends Control:
	var t: float = 0.0
	var dt_accum: float = 0.0
	var bar_progress: float = 0.0
	var matte_alpha: float = 0.0
	var flare_alpha: float = 0.0
	var fade_black: float = 0.0
	var vignette_strength: float = 0.0
	var caption_text: String = ""
	var caption_alpha: float = 0.0
	var skip_progress: float = 0.0

	var _font: Font
	var _grain_pts: Array[Vector2] = []
	var _tex: Dictionary = {}

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_font = ThemeDB.fallback_font
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 402026
		for _i: int in range(360):
			_grain_pts.append(Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 720.0)))

		for k: String in [
			"beat1b_platform_bg", "beat1b_metro_train", "beat1b_door_left", "beat1b_door_right",
			"insert_a_window_bg", "insert_a_hand_silhouette", "insert_a_shutter_left", "insert_a_shutter_right", "insert_a_metal_slats",
			"insert_b_mahjong_table", "insert_b_jade_tile", "insert_b_auntie_hand",
			"insert_c_doorstep_bg", "insert_c_parcel", "insert_c_mystery_hands",
		]:
			var p: String = INTRO_ART_DIR + k + ".svg"
			if ResourceLoader.exists(p):
				_tex[k] = load(p)

	func _apply_subject_zoom(subject_pt: Vector2, screen_anchor: Vector2, zoom_val: float) -> void:
		# Anchors subject_pt directly to screen_anchor at zoom_val (NEVER generic dead-center zoom!)
		var origin: Vector2 = screen_anchor - subject_pt * zoom_val
		draw_set_transform(origin, 0.0, Vector2(zoom_val, zoom_val))

	func _reset_transform() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw() -> void:
		var vw: float = 1280.0
		var vh: float = 720.0
		var bar_h: float = roundf(vh * 0.12) # Exact 12% letterbox bars (86px)

		# 1. FULL-SCREEN PENPOT INSERTS (with subject-targeted / bottom-center zooms!)
		if t >= 4.9 and t <= 10.15:
			_draw_beat1b_metro_arrival(vw, vh)
		elif t >= 18.8 and t <= 22.8:
			_draw_insert_a_shutters_closing(vw, vh)
		elif t >= 24.8 and t <= 29.4:
			_draw_insert_b_mahjong_overhead(vw, vh)
		elif t >= 31.0 and t <= 36.0:
			_draw_insert_c_mystery_parcel_hands(vw, vh)

		# 2. Atmospheric Spotlight Vignette
		if vignette_strength > 0.01:
			var edge_col: Color = Color(0.02, 0.03, 0.06, vignette_strength)
			for i: int in range(6):
				var frac: float = float(i + 1) / 6.0
				var thick: float = lerpf(195.0, 28.0, frac)
				var a: float = edge_col.a * (0.20 + 0.18 * frac)
				var c: Color = Color(edge_col.r, edge_col.g, edge_col.b, a)
				draw_rect(Rect2(0.0, 0.0, vw, thick), c, true)
				draw_rect(Rect2(0.0, vh - thick, vw, thick), c, true)
				draw_rect(Rect2(0.0, 0.0, thick * 1.15, vh), c, true)
				draw_rect(Rect2(vw - thick * 1.15, 0.0, thick * 1.15, vh), c, true)

		# 3. Beat 1A (0-5s): Pure Black Matte Paper Grain Title Card
		if matte_alpha > 0.01:
			draw_rect(Rect2(0.0, 0.0, vw, vh), Color(0.035, 0.040, 0.048, matte_alpha), true)
			var jitter: Vector2 = Vector2(sin(dt_accum * 19.0) * 3.0, cos(dt_accum * 23.0) * 3.0)
			for idx: int in range(_grain_pts.size()):
				var p: Vector2 = _grain_pts[idx] + jitter
				var ga: float = (0.045 if (idx % 3 == 0) else 0.025) * matte_alpha
				draw_rect(Rect2(p, Vector2(2.0, 2.0)), Color(0.95, 0.90, 0.80, ga), true)

			if t >= 0.35 and t <= 3.35:
				var in_p: float = clampf((t - 0.35) / 1.1, 0.0, 1.0)
				var out_p: float = 1.0 - clampf((t - 2.65) / 0.70, 0.0, 1.0)
				var alpha: float = in_p * out_p * matte_alpha
				var blur_spread: float = (1.0 - in_p * in_p) * 9.0
				_draw_focus_pull_text("下一站，银杏巷...", Vector2(vw * 0.5, vh * 0.50), 44, Color(0.98, 0.95, 0.87, alpha), blur_spread)
			if t >= 2.80 and t <= 5.05:
				var in_p2: float = clampf((t - 2.80) / 0.75, 0.0, 1.0)
				var out_p2: float = 1.0 - clampf((t - 4.35) / 0.65, 0.0, 1.0)
				var alpha2: float = in_p2 * out_p2 * matte_alpha
				var blur2: float = (1.0 - in_p2) * 5.0
				_draw_focus_pull_text("Ginkgo Lane, Chengdu", Vector2(vw * 0.5, vh * 0.50), 34, Color(0.96, 0.81, 0.38, alpha2), blur2)

		# 4. Shot 4 "Listen First" Handheld Dictaphone UI (46.2-52.5s):
		#    46.2-49.3s: Raw waveform & tone pitch contour ONLY (zero text!)
		#    49.3-52.5s: Pinyin-to-Hanzi decoding bar locks "别告诉他们" + blurred [ ??? ]!
		if t >= 46.2 and t < 52.5:
			_draw_detective_audio_ui(vw, vh, bar_h)

		# 5. Dark Transition Crossfades & Warm Golden Twilight Flare Wipes
		if fade_black > 0.01:
			draw_rect(Rect2(0.0, 0.0, vw, vh), Color(0.03, 0.035, 0.045, fade_black), true)

		if flare_alpha > 0.01:
			draw_rect(Rect2(0.0, 0.0, vw, vh), Color(1.0, 0.86, 0.54, flare_alpha * 0.78), true)
			draw_circle(Vector2(vw * 0.62, vh * 0.45), 520.0, Color(1.0, 0.95, 0.78, flare_alpha * 0.55))

		# 6. Shot 5 Bold Centered Title Card (54.1-58.4s)
		if t >= 54.1 and t <= 58.4:
			var ti: float = clampf((t - 54.1) / 0.95, 0.0, 1.0)
			var to: float = 1.0 - clampf((t - 57.1) / 1.15, 0.0, 1.0)
			var ta: float = ti * to
			draw_circle(Vector2(vw * 0.5, vh * 0.47), 330.0, Color(0.04, 0.05, 0.08, 0.44 * ta))
			_draw_centered_shadow_text("FLUENT LIFE", Vector2(vw * 0.5, vh * 0.43), 58, Color(0.98, 0.95, 0.87, ta))
			_draw_centered_shadow_text("流利生活", Vector2(vw * 0.5, vh * 0.52), 34, Color(0.96, 0.81, 0.38, ta))
			var tag_a: float = clampf((t - 54.9) / 0.85, 0.0, 1.0) * to
			_draw_centered_shadow_text("Notice Everything. Decode the Street.", Vector2(vw * 0.5, vh * 0.59), 18, Color(0.88, 0.91, 0.95, tag_a))

		# 7. Top & Bottom 12% Black Cinematic Letterbox Bars
		var cur_bar_h: float = bar_h * bar_progress
		if cur_bar_h > 0.5:
			draw_rect(Rect2(0.0, 0.0, vw, cur_bar_h), Color("#050609"), true)
			draw_rect(Rect2(0.0, vh - cur_bar_h, vw, cur_bar_h), Color("#050609"), true)

		# 8. Synced English Captions (suppressed completely during 46.2-49.25s "Listen First" raw audio!)
		if caption_alpha > 0.02 and not caption_text.is_empty() and bar_progress > 0.4:
			if not (t >= 46.2 and t < 49.25):
				_draw_wrapped_caption(caption_text, vw, vh - bar_h * 0.50, 17, Color(0.98, 0.97, 0.94, caption_alpha))

		# 9. Subtle "Hold [Space] to Skip" Circular Progress Indicator
		if bar_progress > 0.35 and t < 57.5:
			_draw_skip_ring(Vector2(vw - 172.0, vh - bar_h * 0.50), bar_progress)

	# --------------------------------------------------------------------------
	# BEAT 1B (5.0-10.0s): Chengdu Metro Train Gliding In & Doors Opening
	# --------------------------------------------------------------------------
	func _draw_beat1b_metro_arrival(vw: float, vh: float) -> void:
		var lt: float = clampf(t - 5.0, 0.0, 5.0)
		# Smooth braking deceleration curve: train glides in from off-screen left (-1120 -> 0) over 0.0..2.8s!
		var raw_arr: float = clampf(lt / 2.8, 0.0, 1.0)
		var ease_out_cubic: float = 1.0 - pow(1.0 - raw_arr, 3.0)
		var train_x: float = lerpf(-1120.0, 0.0, ease_out_cubic)
		# Sliding glass doors glide cleanly apart over 2.95..4.15s!
		var door_open: float = smoothstep(2.95, 4.15, lt) * 66.0

		# Subject-Targeted Bottom-Center Camera Anchor:
		# Tracks sweeping train nose onto the platform edge, then pushes gently toward the opening doorway bottom-center!
		var push_p: float = smoothstep(2.4, 4.8, lt)
		var z: float = lerpf(1.06, 1.28, push_p)
		var subj: Vector2 = Vector2(lerpf(620.0, 556.0, push_p), lerpf(510.0, 488.0, push_p))
		_apply_subject_zoom(subj, Vector2(vw * 0.50, vh * 0.72), z)

		if _tex.has("beat1b_platform_bg"):
			draw_texture_rect(_tex["beat1b_platform_bg"], Rect2(0.0, 0.0, vw, vh), false)

		# Dynamic sweeping warm headlight reflection skating across platform floor tiles as train approaches!
		var beam_x: float = train_x + 1045.0
		var beam_a: float = clampf(1.0 - smoothstep(2.7, 3.6, lt) * 0.55, 0.35, 1.0)
		draw_polygon(PackedVector2Array([
			Vector2(beam_x, 486.0),
			Vector2(beam_x + 360.0, 486.0),
			Vector2(beam_x + 480.0, 660.0),
			Vector2(beam_x - 30.0, 660.0),
		]), PackedColorArray([
			Color(1.0, 0.94, 0.72, 0.28 * beam_a),
			Color(1.0, 0.94, 0.72, 0.04 * beam_a),
			Color(1.0, 0.94, 0.72, 0.0),
			Color(1.0, 0.94, 0.72, 0.14 * beam_a),
		]))

		# Train body + animated left/right sliding doors
		if _tex.has("beat1b_metro_train"):
			draw_texture_rect(_tex["beat1b_metro_train"], Rect2(train_x, 170.0, 1280.0, 330.0), false)
		if _tex.has("beat1b_door_left"):
			draw_texture_rect(_tex["beat1b_door_left"], Rect2(train_x + 478.0 - door_open, 254.0, 78.0, 196.0), false)
		if _tex.has("beat1b_door_right"):
			draw_texture_rect(_tex["beat1b_door_right"], Rect2(train_x + 556.0 + door_open, 254.0, 78.0, 196.0), false)

		# Warm carriage interior spill onto platform tiles once doors open!
		if door_open > 2.0:
			var sp_a: float = clampf(door_open / 66.0, 0.0, 1.0) * 0.30
			draw_polygon(PackedVector2Array([
				Vector2(490.0, 450.0),
				Vector2(622.0, 450.0),
				Vector2(688.0, 620.0),
				Vector2(424.0, 620.0),
			]), PackedColorArray([
				Color(1.0, 0.92, 0.68, sp_a),
				Color(1.0, 0.92, 0.68, sp_a),
				Color(1.0, 0.92, 0.68, 0.0),
				Color(1.0, 0.92, 0.68, 0.0),
			]))
		_reset_transform()

	# --------------------------------------------------------------------------
	# INSERT A (18.8-22.8s): Shutters & Windows Closing (Silhouette Hand!)
	# --------------------------------------------------------------------------
	func _draw_insert_a_shutters_closing(vw: float, vh: float) -> void:
		var lt: float = clampf(t - 18.8, 0.0, 4.0)
		var env_a: float = clampf(lt / 0.22, 0.0, 1.0) * clampf((4.0 - lt) / 0.25, 0.0, 1.0)

		# Subject-Targeted Push-In anchored on the closing shutter latch & silhouette hand!
		var z: float = lerpf(1.04, 1.24, smoothstep(0.0, 3.5, lt))
		_apply_subject_zoom(Vector2(640.0, 395.0), Vector2(vw * 0.50, vh * 0.56), z)

		if _tex.has("insert_a_window_bg"):
			draw_texture_rect(_tex["insert_a_window_bg"], Rect2(0.0, 0.0, vw, vh), false, Color(1, 1, 1, env_a))

		# Silhouette hand reaches into the warm window light (0.4..1.4s), pulls shutters shut (1.2..2.05s), vanishes into shadow!
		var hand_in: float = smoothstep(0.25, 1.05, lt)
		var close_p: float = smoothstep(1.15, 2.02, lt)
		if _tex.has("insert_a_hand_silhouette") and close_p < 0.94:
			var hx: float = lerpf(565.0, 524.0, hand_in) + close_p * 28.0
			var hy: float = lerpf(286.0, 232.0, hand_in) + close_p * 34.0
			var ha: float = env_a * clampf(1.0 - maxf(0.0, (close_p - 0.55) / 0.38), 0.0, 1.0)
			draw_texture_rect(_tex["insert_a_hand_silhouette"], Rect2(hx, hy, 260.0, 310.0), false, Color(1, 1, 1, ha))

		# Left & Right hinged wooden shutters swing sharply shut toward center!
		var left_w: float = lerpf(62.0, 322.0, close_p)
		var right_w: float = lerpf(62.0, 322.0, close_p)
		if _tex.has("insert_a_shutter_left"):
			draw_texture_rect(_tex["insert_a_shutter_left"], Rect2(318.0, 112.0, left_w, 482.0), false, Color(1, 1, 1, env_a))
		if _tex.has("insert_a_shutter_right"):
			draw_texture_rect(_tex["insert_a_shutter_right"], Rect2(962.0 - right_w, 112.0, right_w, 482.0), false, Color(1, 1, 1, env_a))

		# Rolling street-level shop shutter slats drop down in sync for the last beat (2.0..3.1s)!
		var slat_p: float = smoothstep(1.95, 2.95, lt)
		if slat_p > 0.01 and _tex.has("insert_a_metal_slats"):
			var slat_h: float = 504.0 * slat_p
			draw_texture_rect_region(
				_tex["insert_a_metal_slats"],
				Rect2(292.0, 88.0, 696.0, slat_h),
				Rect2(0.0, 504.0 - slat_h, 696.0, slat_h),
				Color(1, 1, 1, env_a * 0.94)
			)

		# Shadow deepens cleanly once shutters click shut
		if close_p > 0.65:
			var dark_a: float = ((close_p - 0.65) / 0.35) * 0.42 * env_a
			draw_rect(Rect2(0.0, 0.0, vw, vh), Color(0.03, 0.03, 0.05, dark_a), true)
		_reset_transform()

	# --------------------------------------------------------------------------
	# INSERT B (24.8-29.4s): Top-Down Overhead Mahjong Tile Drop + "...402..."
	# --------------------------------------------------------------------------
	func _draw_insert_b_mahjong_overhead(vw: float, vh: float) -> void:
		var lt: float = clampf(t - 24.8, 0.0, 4.6)
		var env_a: float = clampf(lt / 0.20, 0.0, 1.0) * clampf((4.6 - lt) / 0.25, 0.0, 1.0)

		# Sharp slam timing at lt = 1.55s (t = 26.35s)!
		var approach_p: float = smoothstep(0.25, 1.48, lt)
		var slam_p: float = smoothstep(1.42, 1.58, lt)
		var withdraw_p: float = smoothstep(2.05, 3.35, lt)
		var impact_shake: Vector2 = Vector2.ZERO
		if lt >= 1.55 and lt <= 1.82:
			var sp: float = (lt - 1.55) / 0.27
			impact_shake = Vector2(sin(sp * 38.0), cos(sp * 44.0)) * (1.0 - sp) * 5.0

		# Subject-Targeted Zoom anchored directly on the empty tile gap & slammed tile!
		var z: float = lerpf(1.04, 1.28, smoothstep(1.5, 4.2, lt))
		_apply_subject_zoom(Vector2(575.0, 412.0), Vector2(vw * 0.50, vh * 0.56) + impact_shake, z)

		if _tex.has("insert_b_mahjong_table"):
			draw_texture_rect(_tex["insert_b_mahjong_table"], Rect2(0.0, 0.0, vw, vh), false, Color(1, 1, 1, env_a))

		# Subtle amber pulse highlighting the intriguing EMPTY GAP beside the slammed tile!
		if lt >= 1.55:
			var gp: float = 0.45 + 0.55 * sin((lt - 1.55) * 6.0)
			draw_rect(Rect2(492.0, 340.0, 84.0, 112.0), Color(0.96, 0.81, 0.38, 0.22 * gp * env_a), true)
			draw_rect(Rect2(492.0, 340.0, 84.0, 112.0), Color(0.96, 0.81, 0.38, 0.82 * gp * env_a), false, 3.0)

		# Jade Mahjong tile carried in by Auntie's hand & slammed crisply into slot (590, 338)!
		var tile_scale: float = lerpf(1.16, 1.0, slam_p)
		var tile_x: float = lerpf(650.0, 590.0, approach_p)
		var tile_y: float = lerpf(485.0, 338.0, approach_p) - (1.0 - slam_p) * 18.0
		if _tex.has("insert_b_jade_tile"):
			var tw: float = 92.0 * tile_scale
			var th: float = 122.0 * tile_scale
			draw_texture_rect(_tex["insert_b_jade_tile"], Rect2(tile_x - (tw - 92.0) * 0.5, tile_y - (th - 122.0) * 0.5, tw, th), false, Color(1, 1, 1, env_a))

		# Auntie's weathered hand (with jade bracelet!) enters, slams tile, pauses a beat, then draws back
		if _tex.has("insert_b_auntie_hand"):
			var hx: float = lerpf(560.0, 486.0, approach_p) + withdraw_p * 115.0
			var hy: float = lerpf(640.0, 392.0, approach_p) + withdraw_p * 260.0 - (1.0 - slam_p) * 14.0
			draw_texture_rect(_tex["insert_b_auntie_hand"], Rect2(hx, hy, 340.0, 340.0), false, Color(1, 1, 1, env_a))

		# Half-blurred "...402..." murmur floating cleanly above the empty jade tile gap!
		if lt >= 1.75 and lt <= 4.35:
			var mp: float = clampf((lt - 1.75) / 2.6, 0.0, 1.0)
			var ma: float = sin(PI * mp) * env_a
			var bpos: Vector2 = Vector2(536.0, 290.0 - mp * 26.0)
			draw_rect(Rect2(bpos - Vector2(78.0, 22.0), Vector2(156.0, 42.0)), Color(0.05, 0.06, 0.10, 0.86 * ma), true)
			draw_rect(Rect2(bpos - Vector2(78.0, 22.0), Vector2(156.0, 42.0)), Color(0.96, 0.81, 0.38, 0.78 * ma), false, 1.8)
			draw_rect(Rect2(bpos + Vector2(-64.0, -5.0), Vector2(26.0, 9.0)), Color(0.84, 0.86, 0.90, 0.28 * ma), true)
			draw_rect(Rect2(bpos + Vector2(38.0, -5.0), Vector2(24.0, 9.0)), Color(0.84, 0.86, 0.90, 0.25 * ma), true)
			_draw_centered_shadow_text("...402...", bpos + Vector2(0.0, 1.0), 19, Color(0.98, 0.86, 0.46, ma))
		_reset_transform()

	# --------------------------------------------------------------------------
	# INSERT C (31.0-36.0s): Side-On Mystery Parcel Left at Door (Wrist Tattoo, No Rings!)
	# --------------------------------------------------------------------------
	func _draw_insert_c_mystery_parcel_hands(vw: float, vh: float) -> void:
		var lt: float = clampf(t - 31.0, 0.0, 5.0)
		var env_a: float = clampf(lt / 0.24, 0.0, 1.0) * clampf((5.0 - lt) / 0.28, 0.0, 1.0)

		# Side-on arm enters from left & lowers brown/red-tied parcel onto Apt 402's doorstep (0.0..1.45s),
		# pauses revealing the faded watch-gear/anchor wrist tattoo (1.45..3.30s), then withdraws swiftly left (3.30..4.75s)!
		var lower_p: float = smoothstep(0.10, 1.48, lt)
		var withdraw_p: float = smoothstep(3.30, 4.72, lt)
		var enter_x: float = lerpf(-220.0, 0.0, lower_p)
		var drop_y: float = lerpf(-110.0, 0.0, lower_p)

		# Subject-Targeted Bottom-Center Push-In locked onto the wrist tattoo & side-on parcel at the threshold!
		var z: float = lerpf(1.04, 1.26, smoothstep(1.25, 3.55, lt))
		_apply_subject_zoom(Vector2(610.0, 456.0), Vector2(vw * 0.50, vh * 0.64), z)

		if _tex.has("insert_c_doorstep_bg"):
			draw_texture_rect(_tex["insert_c_doorstep_bg"], Rect2(0.0, 0.0, vw, vh), false, Color(1, 1, 1, env_a))

		# Side-on brown kraft / crimson-tied parcel set gently onto the floor right beside Apt 402's door!
		if _tex.has("insert_c_parcel"):
			draw_texture_rect(_tex["insert_c_parcel"], Rect2(590.0 + enter_x * 0.35, 364.0 + drop_y, 290.0, 200.0), false, Color(1, 1, 1, env_a))

		# Side-on mystery arm & hand (NO rings; prominent faded watch-gear/anchor tattoo on exposed wrist!)
		if _tex.has("insert_c_mystery_hands"):
			var hand_x: float = enter_x - withdraw_p * 690.0
			var hand_y: float = 204.0 + drop_y - withdraw_p * 26.0
			draw_texture_rect(_tex["insert_c_mystery_hands"], Rect2(hand_x, hand_y, 780.0, 360.0), false, Color(1, 1, 1, env_a))
		_reset_transform()

	# --------------------------------------------------------------------------
	# SHOT 4 (46.2-52.5s): "Listen First" Handheld Dictaphone UI
	# --------------------------------------------------------------------------
	func _draw_detective_audio_ui(vw: float, vh: float, bar_h: float) -> void:
		var ui_in: float = clampf((t - 46.2) / 0.45, 0.0, 1.0)
		var ui_out: float = 1.0 - clampf((t - 52.0) / 0.45, 0.0, 1.0)
		var a: float = ui_in * ui_out
		var show_decoder: bool = (t >= 49.3)
		var panel_w: float = 780.0
		var panel_h: float = 132.0 if show_decoder else 88.0
		var px: float = (vw - panel_w) * 0.5
		var py: float = vh - bar_h - panel_h - 18.0

		draw_rect(Rect2(px, py, panel_w, panel_h), Color(0.05, 0.07, 0.11, 0.84 * a), true)
		draw_rect(Rect2(px, py, panel_w, panel_h), Color(0.96, 0.81, 0.38, 0.45 * a), false, 1.5)

		var blink_on: bool = sin(t * 7.2) > 0.0
		draw_circle(Vector2(px + 20.0, py + 18.0), 4.5, Color(0.96, 0.22, 0.20, (0.95 if blink_on else 0.30) * a))

		# Live animated waveform + color-coded Mandarin tone pitch contour
		var wave_y: float = py + 52.0
		var bar_count: int = 58
		var bar_step: float = (panel_w - 48.0) / float(bar_count)
		var speech_burst: float = 0.22
		if (t >= 46.6 and t <= 49.25) or (t >= 49.6 and t <= 52.2):
			speech_burst = 1.0
		for i: int in range(bar_count):
			var bx: float = px + 24.0 + float(i) * bar_step
			var h_noise: float = absf(sin(t * 14.0 + float(i) * 0.55) * cos(t * 6.5 - float(i) * 0.28))
			var bh: float = (4.0 + h_noise * 24.0 * speech_burst)
			draw_line(Vector2(bx, wave_y - bh), Vector2(bx, wave_y + bh), Color(0.45, 0.78, 0.92, 0.55 * a), 3.0)

		var tone_segs: Array = [
			[0.06, 0.18, 12.0, -12.0, Color(0.28, 0.86, 0.56, 0.95 * a)], # bié (2nd rising)
			[0.21, 0.33, -14.0, 14.0, Color(0.96, 0.34, 0.34, 0.95 * a)], # gào (4th falling)
			[0.36, 0.45, 4.0, 6.0, Color(0.68, 0.74, 0.82, 0.85 * a)],    # su (neutral)
			[0.48, 0.60, -12.0, -12.0, Color(0.96, 0.81, 0.38, 0.95 * a)],# tā (1st flat high)
			[0.63, 0.72, 5.0, 7.0, Color(0.68, 0.74, 0.82, 0.85 * a)],    # men (neutral)
			[0.77, 0.94, 2.0, -4.0, Color(0.64, 0.68, 0.76, 0.34 * a)],   # faint indistinct second voice murmur
		]
		for ts: Array in tone_segs:
			var x0: float = px + 24.0 + float(ts[0]) * (panel_w - 48.0)
			var x1: float = px + 24.0 + float(ts[1]) * (panel_w - 48.0)
			var y0: float = wave_y + float(ts[2])
			var y1: float = wave_y + float(ts[3])
			var col: Color = ts[4]
			draw_line(Vector2(x0, y0), Vector2(x1, y1), col, 3.0, true)
			draw_circle(Vector2(x0, y0), 3.0, col)
			draw_circle(Vector2(x1, y1), 3.0, col)

		# DELAYED UNTIL 49.3s: Pinyin-to-Hanzi decoding bar locks "别 告 诉 他 们" + blurred "[ ??? ]"
		if show_decoder:
			var glyphs: Array = [
				["bié", "别", 49.45, Color("#4ADE80")],
				["gào", "告", 49.75, Color("#F87171")],
				["su",  "诉", 50.05, Color("#CBD5E1")],
				["tā",  "他", 50.35, Color("#F6CE62")],
				["men", "们", 50.65, Color("#CBD5E1")],
			]
			var bar_y: float = py + 112.0
			var slot_w: float = 96.0
			var start_x: float = px + 92.0
			var all_locked: bool = (t >= 50.95)
			for idx: int in range(glyphs.size()):
				var g: Array = glyphs[idx]
				var gx: float = start_x + float(idx) * slot_w
				var locked: bool = (t >= float(g[2]))
				var tcol: Color = g[3]
				var box: Rect2 = Rect2(gx - 38.0, bar_y - 24.0, 76.0, 32.0)
				if all_locked:
					draw_rect(box, Color(0.96, 0.81, 0.38, 0.22 * a), true)
					draw_rect(box, Color(0.96, 0.81, 0.38, 0.90 * a), false, 1.8)
				elif locked:
					draw_rect(box, Color(tcol.r, tcol.g, tcol.b, 0.16 * a), true)
					draw_rect(box, Color(tcol.r, tcol.g, tcol.b, 0.72 * a), false, 1.4)
				else:
					draw_rect(box, Color(1.0, 1.0, 1.0, 0.05 * a), true)
					draw_rect(box, Color(1.0, 1.0, 1.0, 0.22 * a), false, 1.0)
				var disp: String = str(g[1]) if locked else str(g[0])
				var dsz: int = 21 if locked else 15
				var dcol: Color = Color(1.0, 0.98, 0.92, a) if locked else Color(tcol.r, tcol.g, tcol.b, 0.80 * a)
				_draw_centered_shadow_text(disp, Vector2(gx, bar_y - 2.0), dsz, dcol)

			# Faint second background voice left blurred as [ ??? ]!
			var unk_x: float = start_x + 5.0 * slot_w + 54.0
			var unk_box: Rect2 = Rect2(unk_x - 68.0, bar_y - 24.0, 136.0, 32.0)
			var flicker: float = 0.55 + 0.35 * sin(t * 9.0)
			draw_rect(unk_box, Color(0.55, 0.60, 0.70, 0.12 * a), true)
			draw_rect(unk_box, Color(0.68, 0.74, 0.84, 0.35 * a * flicker), false, 1.2)
			_draw_focus_pull_text("[ ??? ]", Vector2(unk_x, bar_y - 2.0), 17, Color(0.76, 0.82, 0.90, 0.78 * a * flicker), 3.2)

	func _draw_skip_ring(pos: Vector2, alpha: float) -> void:
		var r: float = 12.0
		draw_arc(pos, r, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.24 * alpha), 2.2, true)
		if skip_progress > 0.01:
			draw_arc(pos, r, -PI * 0.5, -PI * 0.5 + TAU * skip_progress, 32, Color(0.96, 0.81, 0.38, 0.95 * alpha), 3.0, true)
		draw_string(_font, pos + Vector2(20.0, 4.5), "Hold [Space] to Skip", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.86, 0.89, 0.94, 0.74 * alpha))

	func _draw_focus_pull_text(txt: String, center: Vector2, fsz: int, col: Color, blur_spread: float) -> void:
		if _font == null or col.a <= 0.01:
			return
		var sz: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var base: Vector2 = Vector2(center.x - sz.x * 0.5, center.y + sz.y * 0.32)
		if blur_spread > 0.4:
			var halo_c: Color = Color(col.r, col.g, col.b, col.a * 0.20)
			for off: Vector2 in [
				Vector2(-blur_spread, 0.0), Vector2(blur_spread, 0.0),
				Vector2(0.0, -blur_spread * 0.7), Vector2(0.0, blur_spread * 0.7),
				Vector2(-blur_spread * 0.7, -blur_spread * 0.5), Vector2(blur_spread * 0.7, blur_spread * 0.5),
			]:
				draw_string(_font, base + off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, halo_c)
		draw_string(_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	func _draw_wrapped_caption(txt: String, vw: float, center_y: float, fsz: int, col: Color) -> void:
		if _font == null or col.a <= 0.01:
			return
		var max_w: float = vw - 390.0
		var full_w: float = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		if full_w <= max_w:
			_draw_centered_shadow_text(txt, Vector2(vw * 0.5, center_y), fsz, col)
			return
		var words: PackedStringArray = txt.split(" ")
		var line1: String = ""
		var line2: String = ""
		var split_idx: int = words.size() / 2
		for i: int in range(words.size()):
			if i <= split_idx:
				line1 += ("" if line1.is_empty() else " ") + words[i]
			else:
				line2 += ("" if line2.is_empty() else " ") + words[i]
		_draw_centered_shadow_text(line1, Vector2(vw * 0.5, center_y - 11.0), fsz, col)
		_draw_centered_shadow_text(line2, Vector2(vw * 0.5, center_y + 13.0), fsz, col)

	func _draw_centered_shadow_text(txt: String, center: Vector2, fsz: int, col: Color) -> void:
		if _font == null or col.a <= 0.01:
			return
		var sz: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var base: Vector2 = Vector2(center.x - sz.x * 0.5, center.y + sz.y * 0.32)
		draw_string(_font, base + Vector2(1.5, 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.0, 0.0, 0.0, 0.70 * col.a))
		draw_string(_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
