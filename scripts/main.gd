extends Node3D

const TileSetBuilder = preload("res://scripts/tileset_builder.gd")
const WallSystem3D = preload("res://scripts/wall_system_3d.gd")
const Interactables = preload("res://scripts/interactables.gd")
const Interactables3D = preload("res://scripts/interactables_3d.gd")
const InteractableNode3D = preload("res://scripts/interactable_node_3d.gd")
const Materials3D = preload("res://scripts/materials_3d.gd")
const SimPlayer3D = preload("res://scripts/player_3d.gd")
const BaristaNPC3D = preload("res://scripts/barista_npc_3d.gd")
const NPCAgent3D = preload("res://scripts/npc_agent_3d.gd")
const Prop25D = preload("res://scripts/prop_25d.gd")
const GameUI = preload("res://scripts/ui.gd")
const DialoguePanel = preload("res://scripts/dialogue_panel.gd")
const WorldClock = preload("res://scripts/world_clock.gd")
const CafeQueue = preload("res://scripts/cafe_queue.gd")

const LOT_WIDTH: int = 40
const LOT_HEIGHT: int = 30
const TILE_SIZE: float = WallSystem3D.TILE_SIZE
const FLOOR_HEIGHT: float = WallSystem3D.FLOOR_HEIGHT
const WORLD_SAVE_PATH: String = "user://world_3d.json"
const NPCS_DATA_PATH: String = "res://data/npcs.json"

const PAN_SPEED: float = 16.0
const ZOOM_MIN: float = 5.5
const ZOOM_MAX: float = 28.0
const ZOOM_STEP: float = 1.2
const INTERACT_RANGE: float = 2.6
const DEFAULT_ZOOM: float = 13.0
const BOTTOM_RESERVE_FRAC: float = 0.33

var _wall_system: WallSystem3D
var _objects_root: Node3D
var _grid_overlay: _GridOverlay3D
var _ghost_overlay: _GhostOverlay3D
var _camera_pivot: Node3D
var _camera: Camera3D
var _player: SimPlayer3D
var _barista: BaristaNPC3D
var _ui: GameUI
var _dialogue: DialoguePanel
var _world_clock: WorldClock
var _cafe_queue: CafeQueue
var _env: Environment = null
var _sun: DirectionalLight3D = null

var _placed_objects: Array[Node3D] = []
var _extra_props_3d: Array[Node3D] = []
var _npcs: Array[NPCAgent3D] = []
var _npc_seat_claims: Dictionary = {}
var _nearest_interactable: Node3D = null
var _nearest_npc: NPCAgent3D = null
var _active_dialogue_npc: NPCAgent3D = null

var _is_play_mode: bool = true
var _grid_visible: bool = false
var _active_floor: int = 0
var _wall_mode: int = WallSystem3D.WallMode.CUTAWAY
var _camera_quadrant: int = 0
var _camera_turn_steps: int = 0
var _camera_tween: Tween = null
var _dev_cam_pitch_deg: float = -35.264
var _dev_cam_v_offset: float = 0.0

var _active_tool: String = "wall"
var _active_swatch: Color = Color("#F5F0E6")
var _preview_rotation_deg: int = 0

var _is_rubber_banding: bool = false
var _anchor_grid: Vector2i = Vector2i.ZERO
var _snapped_end_grid: Vector2i = Vector2i.ZERO

var _is_painting: bool = false
var _stroke_changes: Array[Dictionary] = []
var _stroke_visited: Dictionary = {}
var _undo_stack: Array[Array] = []
var _redo_stack: Array[Array] = []


func _ready() -> void:
	_setup_environment_and_sun()

	var built: Dictionary = TileSetBuilder.build_tileset()
	var tile_textures: Dictionary = built["textures"]

	_wall_system = WallSystem3D.new()
	_wall_system.name = "WallSystem3D"
	add_child(_wall_system)

	_objects_root = Node3D.new()
	_objects_root.name = "ObjectsRoot"
	add_child(_objects_root)

	_grid_overlay = _GridOverlay3D.new(LOT_WIDTH, LOT_HEIGHT, TILE_SIZE)
	_grid_overlay.visible = false
	add_child(_grid_overlay)

	_ghost_overlay = _GhostOverlay3D.new(TILE_SIZE)
	add_child(_ghost_overlay)

	var spawn_xz: Vector2 = Vector2(18.5 * TILE_SIZE, 19.5 * TILE_SIZE)
	_player = SimPlayer3D.new()
	_player.name = "SimPlayer3D"
	_player.position = Vector3(spawn_xz.x, 0.0, spawn_xz.y)
	add_child(_player)

	_barista = BaristaNPC3D.new()
	_barista.name = "BaristaNPC3D"
	_barista.position = Vector3(10.75 * TILE_SIZE, 0.0, 9.65 * TILE_SIZE)
	_barista.patrol_points_xz = [
		Vector2(10.2 * TILE_SIZE, 9.65 * TILE_SIZE),
		Vector2(11.6 * TILE_SIZE, 9.65 * TILE_SIZE),
	]
	add_child(_barista)

	_cafe_queue = CafeQueue.new()
	_cafe_queue.name = "CafeQueue"
	add_child(_cafe_queue)
	_barista.attach_queue(_cafe_queue)

	_camera_pivot = Node3D.new()
	_camera_pivot.position = _player.position
	_camera_pivot.rotation.y = deg_to_rad(45.0)
	add_child(_camera_pivot)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = DEFAULT_ZOOM
	_camera.near = 0.1
	_camera.far = 160.0
	_camera.rotation.x = deg_to_rad(-35.264)
	_camera.position = Vector3(0.0, 22.0, 27.0)
	_camera_pivot.add_child(_camera)
	_camera.make_current()

	_ui = GameUI.new()
	_ui.name = "GameUI"
	add_child(_ui)
	_ui.setup(tile_textures)

	_dialogue = DialoguePanel.new()
	_dialogue.name = "DialoguePanel"
	add_child(_dialogue)
	_dialogue.set_left_portrait(SimPlayer3D.PORTRAIT_PATH)
	_dialogue.visible = false
	_ui.set_dialogue_open(false)
	_dialogue.choice_selected.connect(_on_dialogue_choice_selected)
	_dialogue.closed.connect(_on_dialogue_closed)

	_ui.tool_selected.connect(_on_tool_selected)
	_ui.undo_requested.connect(_undo)
	_ui.redo_requested.connect(_redo)
	_ui.grid_toggled.connect(_on_grid_toggled)
	_ui.mode_toggled.connect(_on_mode_toggled)
	_ui.save_requested.connect(_save_world)
	_ui.load_requested.connect(_load_world)
	_ui.reset_requested.connect(_build_starter_chinese_world)
	_ui.drink_ordered.connect(_on_drink_ordered)
	_ui.action_selected.connect(_on_action_selected)
	_ui.floor_changed.connect(_on_floor_changed)
	_ui.wall_mode_cycled.connect(_on_wall_mode_cycled)
	_ui.camera_rotated.connect(_on_camera_rotated)
	_ui.dev_camera_changed.connect(_on_dev_camera_changed)
	_ui.speed_toggled.connect(func() -> void:
		var spd: float = _world_clock.cycle_speed()
		_ui.set_speed_label(spd)
		for npc: NPCAgent3D in _npcs:
			if is_instance_valid(npc):
				npc.time_scale = spd
		_ui.show_mandarin_toast("Clock Speed: %d×" % int(spd), 1.4)
	)

	_world_clock = WorldClock.new()
	_world_clock.name = "WorldClock"
	add_child(_world_clock)
	_world_clock.minute_changed.connect(_on_clock_minute_changed)
	_on_clock_minute_changed(_world_clock.day_idx, _world_clock.hour, _world_clock.minute)

	if FileAccess.file_exists(WORLD_SAVE_PATH):
		_load_world()
	else:
		_build_starter_chinese_world()

	_spawn_npcs_from_data()

	_player.set_active(true)
	_sync_floor_and_wall_mode()
	_ui.show_mandarin_toast("欢迎来到上海 3D! Q/E Orbit · Click floor/objects · [Tab] Phone", 4.8)


func _setup_environment_and_sun() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#7DAAD6")
	sky_mat.sky_horizon_color = Color("#C9D6E2")
	sky_mat.ground_bottom_color = Color("#9BA3AD")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.ssao_enabled = true
	env.ssao_radius = 0.90
	env.ssao_intensity = 1.65
	env.glow_enabled = true
	env.glow_intensity = 0.14
	env_node.environment = env
	_env = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFEAD2")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	sun.shadow_opacity = 0.72
	sun.directional_shadow_blend_splits = true
	sun.rotation_degrees = Vector3(-50.0, 36.0, 0.0)
	_sun = sun
	add_child(sun)


func _on_clock_minute_changed(day: int, _hour: int, _minute: int) -> void:
	if _ui != null and _world_clock != null:
		_ui.set_clock_display(_world_clock.get_display_text())
	if _world_clock != null:
		var t_float: float = _world_clock.get_time_float()
		for npc: NPCAgent3D in _npcs:
			if is_instance_valid(npc):
				npc.on_clock_tick(day, t_float)
	if _sun == null or _env == null or _world_clock == null:
		return
	var st: Dictionary = _world_clock.get_lighting_state()
	_sun.light_color = st["sun_color"]
	_sun.light_energy = float(st["sun_energy"])
	_env.ambient_light_energy = float(st["ambient_energy"])
	_sun.rotation_degrees.x = float(st["pitch_deg"])


func _build_starter_chinese_world() -> void:
	_clear_world()
	for z: int in range(LOT_HEIGHT):
		for x: int in range(LOT_WIDTH):
			_wall_system.set_floor_tile(0, Vector2i(x, z), "grass")

	# City Asphalt Road (z=20..22) + Crosswalk (x=17..19)
	for z: int in range(20, 23):
		for x: int in range(LOT_WIDTH):
			var t: String = "crosswalk" if (x >= 17 and x <= 19) else "road"
			_wall_system.set_floor_tile(0, Vector2i(x, z), t)

	# Sidewalks
	for x: int in range(LOT_WIDTH):
		for z: int in [18, 19, 23, 24]:
			_wall_system.set_floor_tile(0, Vector2i(x, z), "sidewalk")

	for tx: int in [4, 15, 22, 34]:
		_spawn_object("tree", _cell_center_xz(Vector2i(tx, 24)), 0.0, Color("#3D8B40"), 0)
	for lx: int in [6, 16, 20, 31]:
		_spawn_object("street_lamp", _cell_center_xz(Vector2i(lx, 19)), 0.0, Color("#374151"), 0)

	_spawn_object("shared_bike", _cell_center_xz(Vector2i(14, 19)), 0.0, Color("#2563EB"), 0)
	_spawn_object("shared_bike", _cell_center_xz(Vector2i(15, 19)), 0.4, Color("#FACC15"), 0)

	# 1. Hero Building A: Sip & Stroll / 咖啡馆 Café (x=7..16, z=9..18)
	_build_starter_room(7, 9, 16, 18, "stone_tile", "plaster", Color("#F5F0E6"), 0)
	_place_wall_asset_at("french_door", Vector2(11.5 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#334155"), 0)
	_place_wall_asset_at("window_wide", Vector2(9.0 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#334155"), 0)
	_place_wall_asset_at("window_wide", Vector2(14.0 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#334155"), 0)
	_wall_system.build_chinese_roof(7, 9, 16, 18, 0, false, "Sip & Stroll · 咖啡馆")

	_spawn_object("luckin_machine", _cell_center_xz(Vector2i(9, 10)), 0.0, Color("#1B3C87"), 0)
	_spawn_object("cafe_counter", _cell_center_xz(Vector2i(10, 10)), 0.0, Color("#8B5A36"), 0)
	_spawn_object("cafe_counter", _cell_center_xz(Vector2i(11, 10)), 0.0, Color("#8B5A36"), 0)
	_spawn_object("display_case", _cell_center_xz(Vector2i(12, 10)), 0.0, Color("#8B5A36"), 0)
	_spawn_object("cafe_booth", _cell_center_xz(Vector2i(14, 11)), -PI * 0.5, Color("#B58252"), 0)
	_spawn_object("bistro_set", Vector2(8.85 * TILE_SIZE, 17.15 * TILE_SIZE), PI, Color("#8B5A36"), 0)
	_spawn_object("tea_table", _cell_center_xz(Vector2i(10, 14)), 0.0, Color("#8B5A36"), 0)
	_spawn_object("pendant_light", _cell_center_xz(Vector2i(11, 12)), 0.0, Color("#F59E0B"), 0)
	_spawn_object("pendant_light", _cell_center_xz(Vector2i(13, 14)), 0.0, Color("#F59E0B"), 0)
	_spawn_object("menu_board", Vector2(10.35 * TILE_SIZE, 18.75 * TILE_SIZE), -0.22, Color("#6E472B"), 0)
	_spawn_object("planter", _cell_center_xz(Vector2i(8, 18)), 0.0, Color("#6B4F3A"), 0)
	_spawn_object("planter", _cell_center_xz(Vector2i(13, 18)), 0.0, Color("#6B4F3A"), 0)
	_spawn_object("lantern", _cell_center_xz(Vector2i(10, 18)), 0.0, Color("#DC2626"), 0)
	_spawn_object("lantern", _cell_center_xz(Vector2i(12, 18)), 0.0, Color("#DC2626"), 0)

	# Extra true 3D café props matching the 4 reference sheets
	_spawn_cafe_prop_3d("coffee_grinder", Vector2(9.55 * TILE_SIZE, 10.0 * TILE_SIZE), 0.95, 0.0)
	_spawn_cafe_prop_3d("pos_register", Vector2(10.50 * TILE_SIZE, 10.0 * TILE_SIZE), 0.96, 0.0)
	_spawn_cafe_prop_3d("pickup_tray", Vector2(11.35 * TILE_SIZE, 10.0 * TILE_SIZE), 0.96, 0.0)
	_spawn_cafe_prop_3d("condiment_caddy", Vector2(11.95 * TILE_SIZE, 10.0 * TILE_SIZE), 0.96, 0.0)
	_spawn_cafe_prop_3d("sink_counter", Vector2(13.25 * TILE_SIZE, 9.55 * TILE_SIZE), 0.0, 0.0)
	_spawn_cafe_prop_3d("cafe_sign", Vector2(12.65 * TILE_SIZE, 18.28 * TILE_SIZE), 2.05, 0.0)

	# 2. Hero Building B: 3-Story Chinese Timber-Frame Apartment (阳光公寓, x=21..31, z=8..18)
	for fl: int in range(3):
		_build_starter_room(21, 8, 31, 18, "floor", "timber_plaster", Color("#F5F0E6"), fl)
		_spawn_object("stairs", _cell_center_xz(Vector2i(29, 15)), 0.0, Color("#8B5A36"), fl)
		_place_wall_asset_at("security_window", Vector2(22.8 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#6E472B"), fl)
		_place_wall_asset_at("window_wide", Vector2(28.5 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#6E472B"), fl)
		if fl > 0:
			_place_wall_asset_at("ac_unit", Vector2(22.0 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#E2E8F0"), fl)
			_spawn_object("bed", _cell_center_xz(Vector2i(23, 10)), 0.0, Color("#4A7CC7"), fl)
			_spawn_object("study_desk", _cell_center_xz(Vector2i(26, 12)), 0.0, Color("#D4A574"), fl)
			_spawn_object("lantern", _cell_center_xz(Vector2i(26, 18)), 0.0, Color("#DC2626"), fl)

	# Floor 0 Studio Apartment Interior (matching s3htu0)
	for bz: int in range(8, 13):
		for bx: int in range(27, 31):
			_wall_system.set_floor_tile(0, Vector2i(bx, bz), "stone_tile")
	_wall_system.add_segment(Vector2(27.0, 8.0) * TILE_SIZE, Vector2(27.0, 13.0) * TILE_SIZE, "plaster", Color("#F5F0E6"), 0)
	_wall_system.add_segment(Vector2(27.0, 13.0) * TILE_SIZE, Vector2(31.0, 13.0) * TILE_SIZE, "plaster", Color("#F5F0E6"), 0)
	_place_wall_asset_at("door", Vector2(26.0 * TILE_SIZE, 18.0 * TILE_SIZE), Color("#8D5B3C"), 0)
	_place_wall_asset_at("door", Vector2(27.0 * TILE_SIZE, 11.5 * TILE_SIZE), Color("#F2EFE9"), 0)
	_wall_system.build_chinese_roof(21, 8, 31, 18, 2, true, "阳光公寓")

	_spawn_object("rug", _cell_center_xz(Vector2i(24, 14)), 0.0, Color("#D6C6B2"), 0)
	_spawn_object("toilet", _cell_center_xz(Vector2i(28, 9)), 0.0, Color("#F4F7FA"), 0)
	_spawn_object("sink", _cell_center_xz(Vector2i(29, 9)), 0.0, Color("#F8FAFC"), 0)
	_spawn_object("shower_tray", _cell_center_xz(Vector2i(30, 10)), 0.0, Color("#F8FAFC"), 0)
	_spawn_object("bed", _cell_center_xz(Vector2i(22, 9)), 0.0, Color("#E5DDD0"), 0)
	_spawn_object("nightstand_lamp", _cell_center_xz(Vector2i(24, 9)), 0.0, Color("#D4A574"), 0)
	_spawn_object("bookshelf", _cell_center_xz(Vector2i(26, 9)), 0.0, Color("#D4A574"), 0)
	_spawn_object("study_desk", _cell_center_xz(Vector2i(24, 12)), 0.0, Color("#D4A574"), 0)
	_spawn_object("sofa", _cell_center_xz(Vector2i(24, 14)), PI, Color("#E5DDD0"), 0)
	_spawn_object("coffee_table", _cell_center_xz(Vector2i(24, 15)), 0.0, Color("#D4A574"), 0)
	_spawn_object("fridge", _cell_center_xz(Vector2i(21, 15)), PI * 0.5, Color("#E2E8F0"), 0)
	_spawn_object("rice_cooker", _cell_center_xz(Vector2i(22, 16)), PI, Color("#FAF7F2"), 0)
	_spawn_object("kitchen_cupboard", _cell_center_xz(Vector2i(23, 16)), PI, Color("#E7DFD3"), 0)
	_spawn_object("dining_table", _cell_center_xz(Vector2i(25, 16)), 0.0, Color("#D4A574"), 0)
	_spawn_object("stool", _cell_center_xz(Vector2i(26, 16)), 0.0, Color("#D4A574"), 0)
	_spawn_object("parcel_locker", Vector2(30.4 * TILE_SIZE, 18.6 * TILE_SIZE), 0.0, Color("#F59E0B"), 0)
	_spawn_object("lantern", _cell_center_xz(Vector2i(25, 18)), 0.0, Color("#DC2626"), 0)
	_spawn_object("lantern", _cell_center_xz(Vector2i(27, 18)), 0.0, Color("#DC2626"), 0)

	_undo_stack.clear()
	_redo_stack.clear()
	_update_undo_redo_ui()
	_sync_floor_and_wall_mode()


func _build_starter_room(gx1: int, gz1: int, gx2: int, gz2: int, floor_type: String, pattern: String, wall_tint: Color, floor_idx: int) -> void:
	for z: int in range(gz1, gz2):
		for x: int in range(gx1, gx2):
			_wall_system.set_floor_tile(floor_idx, Vector2i(x, z), floor_type)
	var p1: Vector2 = Vector2(float(gx1), float(gz1)) * TILE_SIZE
	var p2: Vector2 = Vector2(float(gx2), float(gz1)) * TILE_SIZE
	var p3: Vector2 = Vector2(float(gx2), float(gz2)) * TILE_SIZE
	var p4: Vector2 = Vector2(float(gx1), float(gz2)) * TILE_SIZE
	_wall_system.add_segment(p1, p2, pattern, wall_tint, floor_idx)
	_wall_system.add_segment(p2, p3, pattern, wall_tint, floor_idx)
	_wall_system.add_segment(p3, p4, pattern, wall_tint, floor_idx)
	_wall_system.add_segment(p4, p1, pattern, wall_tint, floor_idx)


func _place_wall_asset_at(item_id: String, world_xz: Vector2, tint: Color, floor_idx: int) -> void:
	var hit: Dictionary = _wall_system.find_nearest_wall(world_xz, floor_idx, 1.0)
	if hit.is_empty():
		return
	var data: Dictionary = Interactables.get_item_data(item_id)
	var seg_id: int = hit["seg_id"]
	if bool(data.get("is_door", false)):
		_wall_system.split_segment_for_door(seg_id, hit["proj_pos"], 1.25)
	_spawn_object(item_id, hit["proj_pos"], hit["angle"], tint, floor_idx, seg_id)


func _clear_world() -> void:
	_wall_system.clear_all()
	for obj: Node in _placed_objects:
		if is_instance_valid(obj):
			obj.queue_free()
	_placed_objects.clear()
	for p3d: Node in _extra_props_3d:
		if is_instance_valid(p3d):
			p3d.queue_free()
	_extra_props_3d.clear()
	_nearest_interactable = null


func _spawn_cafe_prop_3d(prop_id: String, pos_xz: Vector2, y_off: float, rot_y: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "CafeProp3D_" + prop_id
	holder.position = Vector3(pos_xz.x, y_off, pos_xz.y)
	holder.rotation.y = rot_y
	Interactables3D.build_asset_mesh(holder, prop_id, Color.WHITE)
	_objects_root.add_child(holder)
	_extra_props_3d.append(holder)


func _process(delta: float) -> void:
	# Shift the frustum only when the bottom-third dialogue overlay is open.
	var dlg_open: bool = _is_play_mode and _dialogue != null and _dialogue.visible
	if _is_play_mode and dlg_open:
		var speaker_node: Node3D = _active_dialogue_npc if _active_dialogue_npc != null else _barista
		var busy_serving: bool = (_active_dialogue_npc == null and _barista != null and _barista.is_serving())
		if speaker_node != null and is_instance_valid(speaker_node) and not busy_serving:
			if _player.position.distance_to(speaker_node.position) > 6.2 or _active_floor != 0:
				_close_active_dialogue()
				dlg_open = false
	var target_v_off: float = _dev_cam_v_offset + (-0.5 * BOTTOM_RESERVE_FRAC * _camera.size if dlg_open else 0.0)
	_camera.v_offset = lerpf(_camera.v_offset, target_v_off, minf(1.0, 10.0 * delta))
	if _is_play_mode:
		_camera_pivot.position = _camera_pivot.position.lerp(_player.position, minf(1.0, 10.0 * delta))
		# Feed live animated camera yaw so 2.5D character sprites turn smoothly mid-orbit!
		_player.camera_yaw_rad = _camera_pivot.rotation.y
		if _barista != null:
			_barista.camera_yaw_rad = _camera_pivot.rotation.y
		for npc: NPCAgent3D in _npcs:
			if is_instance_valid(npc):
				npc.camera_yaw_rad = _camera_pivot.rotation.y
		_update_nearest_interactable()
		return
	_handle_build_camera_pan(delta)
	_update_build_previews()


func _mouse_over_ui() -> bool:
	return _ui.is_mouse_over_ui() or (_dialogue != null and _dialogue.is_mouse_over())


func _update_nearest_interactable() -> void:
	var best: Node3D = null
	var best_dist: float = INTERACT_RANGE
	for obj: Node3D in _placed_objects:
		if not is_instance_valid(obj) or obj.floor_idx != _player.current_floor:
			continue
		var d: float = _player.position.distance_to(obj.position)
		if d < best_dist:
			best_dist = d
			best = obj

	if _nearest_interactable != best:
		if _nearest_interactable != null and is_instance_valid(_nearest_interactable):
			_nearest_interactable.set_highlighted(false)
		_nearest_interactable = best
		if _nearest_interactable != null:
			_nearest_interactable.set_highlighted(true)

	var best_npc: NPCAgent3D = null
	var best_npc_dist: float = INTERACT_RANGE
	for npc: NPCAgent3D in _npcs:
		if not is_instance_valid(npc) or not npc.is_on_lot() or npc.floor_idx != _player.current_floor:
			continue
		var dn: float = _player.position.distance_to(npc.position)
		if dn < best_npc_dist:
			best_npc_dist = dn
			best_npc = npc
	_nearest_npc = best_npc

	if _nearest_npc != null and (_nearest_interactable == null or best_npc_dist <= best_dist):
		_ui.show_interact_prompt("[F] Talk to %s" % _nearest_npc.get_display_name())
	elif _nearest_interactable != null:
		var data: Dictionary = Interactables.get_item_data(_nearest_interactable.item_id)
		_ui.show_interact_prompt("[F] %s · %s (%s)" % [data.get("hanzi", ""), data.get("pinyin", ""), data.get("name_en", "")])
	else:
		_ui.show_interact_prompt("")


func _open_interaction_menu(target: Node3D, screen_pos: Vector2) -> void:
	if target == null or not is_instance_valid(target):
		return
	var data: Dictionary = Interactables.get_item_data(target.item_id)
	var actions: Array[Dictionary] = target.get_available_actions(_player.get_held_item())
	var title: String = "%s · %s" % [data.get("hanzi", ""), data.get("name_en", "")]
	_ui.show_action_menu(screen_pos, title, actions, target)


func _on_action_selected(target: Node3D, action_id: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	var p_xz: Vector2 = Vector2(_player.position.x, _player.position.z)
	var t_xz: Vector2 = Vector2(target.position.x, target.position.z)
	if p_xz.distance_to(t_xz) > 1.55:
		var dir: Vector2 = (p_xz - t_xz).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2(0.0, 1.0)
		_player.walk_to(t_xz + dir * 1.15, func() -> void: _execute_object_action(target, action_id))
	else:
		_execute_object_action(target, action_id)


func _execute_object_action(target: Node3D, action_id: String) -> void:
	if not is_instance_valid(target):
		return
	var data: Dictionary = Interactables.get_item_data(target.item_id)
	var hanzi: String = str(data.get("hanzi", ""))
	var pinyin: String = str(data.get("pinyin", ""))
	var en_name: String = str(data.get("name_en", ""))
	var brand: String = str(data.get("brand", ""))
	_ui.unlock_vocab_word(target.item_id, hanzi, pinyin, en_name)
	_player.play_interact_anim()

	match action_id:
		"toggle_door":
			target.interact()
			var state_zh: String = "开门 kāi mén (Opened)" if target.is_open else "关门 guān mén (Closed)"
			_ui.show_mandarin_toast("🚪 %s" % state_zh, 2.2)
		"get_rice":
			target.animate_door_peek()
			_player.set_held_item("uncooked_rice")
			_ui.set_held_item_label("uncooked_rice")
			_ui.show_mandarin_toast("🌾 拿生米! Got Uncooked Rice — click Rice Cooker to cook!", 3.5)
		"cook_rice":
			_player.set_held_item("")
			_ui.set_held_item_label("")
			target.start_cooking_rice()
			_ui.show_mandarin_toast("🍲 煮米饭! Cooking rice in Dianfanguo...", 3.0)
		"need_rice_hint":
			_ui.show_mandarin_toast("💡 Get Uncooked Rice from the Kitchen Cupboard (橱柜) first!", 3.2)
		"cooking_wait":
			_ui.show_mandarin_toast("⏳ Rice is still steaming!", 2.2)
		"serve_rice":
			target.cooker_state = "idle"
			target.animate_lid_peek()
			_player.set_held_item("cooked_rice")
			_ui.set_held_item_label("cooked_rice")
			_ui.restore_needs({"Hunger": 42.0})
			_ui.show_mandarin_toast("🍚 吃米饭! Served & ate hot steamed rice! (+42 Hunger)", 3.5)
		"grab_snack":
			target.animate_door_peek()
			_player.set_held_item("snack")
			_ui.set_held_item_label("snack")
			_ui.restore_needs({"Hunger": 25.0, "Energy": 8.0})
			_ui.show_mandarin_toast("🥤 冰箱冷饮! Grabbed a cold drink & snack!", 3.2)
		"toggle_fridge":
			target.set_door_open(not target.is_open)
		"sit_rest":
			var seat: Dictionary = target.get_seat_transform(_player.global_position)
			_player.set_sitting(true, seat["pos"], seat["yaw"])
			_ui.restore_needs(data.get("needs", {"Energy": 18.0}))
			_ui.show_mandarin_toast("🪑 休息中 Resting — move with WASD to stand up!", 3.0)
		"use_stairs_up":
			_set_active_floor(mini(_active_floor + 1, 2))
			_player.set_floor(_active_floor)
		"use_stairs_down":
			_set_active_floor(maxi(_active_floor - 1, 0))
			_player.set_floor(_active_floor)
		"order_barista":
			_start_cafe_order_interaction()
		"brew_coffee":
			target.start_brewing("coffee")
			_ui.show_mandarin_toast("☕ 制作咖啡中... Brewing Luckin Coffee!", 2.6)
		"brew_milk_tea":
			target.start_brewing("milk_tea")
			_ui.show_mandarin_toast("🧋 制作奶茶中... Making Milk Tea!", 2.6)
		"buy_pastry":
			_ui.restore_needs(data.get("needs", {"Hunger": 18.0, "Fun": 8.0}))
			_ui.show_mandarin_toast("🥐 甜品! Enjoyed a fresh pastry!", 3.0)
		_:
			var needs: Dictionary = data.get("needs", {})
			if not needs.is_empty():
				_ui.restore_needs(needs)
			_ui.show_mandarin_toast("✨ %s · %s — %s (%s)" % [hanzi, pinyin, en_name, brand], 3.2)


func _on_cooking_finished(_node: Node3D) -> void:
	_ui.show_mandarin_toast("🔔 米饭熟了! Rice is cooked! Click the Rice Cooker to serve & eat!", 4.0)


func _cafe_order_spot_xz() -> Vector2:
	if _cafe_queue != null:
		return _cafe_queue.get_slot_pos_xz(0)
	return Vector2(10.75 * TILE_SIZE, 11.45 * TILE_SIZE)


func _start_cafe_order_interaction() -> void:
	if _active_dialogue_npc != null and is_instance_valid(_active_dialogue_npc):
		_active_dialogue_npc.set_talking_to(_player.global_position, false)
	_active_dialogue_npc = null
	_dialogue.set_right_portrait(BaristaNPC3D.PORTRAIT_PATH, DialoguePanel.RIGHT_CROP)
	_dialogue.visible = true
	_ui.set_dialogue_open(true)
	_dialogue.set_content({
		"badge": "LV.2  通行卡 2级 — Café Order",
		"affinity_tag": "",
		"hanzi": "你好！请问你想要喝点什么？",
		"pinyin": "Nǐ hǎo! Qǐngwèn nǐ xiǎng yào hē diǎn shénme?",
		"en": "Hello! May I ask what you would like to drink?",
		"vocab_tag": "咖啡 [kāfēi] - coffee",
		"choices": [
			{"hanzi": "我想要一杯冰美式咖啡。", "pinyin": "wǒ xiǎng yào yì bēi bīng měishì kāfēi", "en": "I would like an iced Americano."},
			{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
			{"hanzi": "我要一杯热拿铁，带走。", "pinyin": "wǒ yào yì bēi rè nátiě, dài zǒu.", "en": "I want a hot latte, to go."},
		],
	})
	var spot: Vector2 = _cafe_order_spot_xz()
	var p_xz: Vector2 = Vector2(_player.position.x, _player.position.z)
	if p_xz.distance_to(spot) > 0.35:
		_player.walk_to(spot, func() -> void:
			_player.face_direction("up_right")
		)
	else:
		_player.face_direction("up_right")
	_ui.show_mandarin_toast("☕ Welcome to Sip & Stroll! Choose [1], [2], or [3] to order!", 3.0)


func _on_dialogue_closed() -> void:
	if _active_dialogue_npc != null and is_instance_valid(_active_dialogue_npc):
		_active_dialogue_npc.set_talking_to(_player.global_position, false)
	_active_dialogue_npc = null
	_ui.set_dialogue_open(false)


func _close_active_dialogue() -> void:
	if _dialogue != null:
		_dialogue.visible = false
	_on_dialogue_closed()


func _format_npc_affinity_tag(npc: NPCAgent3D) -> String:
	var fav_zh: String = str(npc.npc_data.get("favorite_drink_zh", "咖啡"))
	return "♥ %d/100 · %s  |  Fav: %s" % [npc.get_affinity(), npc.get_affinity_tier(), fav_zh]


func _start_npc_dialogue(npc: NPCAgent3D) -> void:
	if npc == null or not is_instance_valid(npc) or not npc.is_on_lot():
		return
	if _active_dialogue_npc != null and _active_dialogue_npc != npc and is_instance_valid(_active_dialogue_npc):
		_active_dialogue_npc.set_talking_to(_player.global_position, false)
	_active_dialogue_npc = npc
	npc.set_talking_to(_player.global_position, true)

	var portrait_path: String = npc.get_portrait_path()
	if not portrait_path.is_empty():
		_dialogue.set_right_portrait(portrait_path, Rect2())

	var dlg: Dictionary = npc.npc_data.get("dialogue", {})
	var fav_id: String = str(npc.npc_data.get("favorite_drink", ""))
	var fav_zh: String = str(npc.npc_data.get("favorite_drink_zh", ""))
	var fav_en: String = str(npc.npc_data.get("favorite_drink_en", ""))

	# Check if player is bringing the NPC's favorite drink as a gift!
	var greeting_zh: String = str(dlg.get("greeting_zh", "你好！"))
	var greeting_py: String = str(dlg.get("greeting_py", "Nǐ hǎo!"))
	var greeting_en: String = str(dlg.get("greeting_en", "Hello!"))
	if not fav_id.is_empty() and _player.get_held_item() == fav_id:
		_player.set_held_item("")
		_ui.set_held_item_label("")
		npc.add_affinity(25)
		_ui.restore_needs({"Social": 22.0, "Fun": 10.0})
		greeting_zh = "哇！这是给我的%s吗？太感谢你了，你真贴心！" % fav_zh
		greeting_py = "Wā! Zhè shì gěi wǒ de %s ma? Tài gǎnxiè nǐ le, nǐ zhēn tiēxīn!" % str(npc.npc_data.get("favorite_drink_py", ""))
		greeting_en = "Whoa! Is this %s for me? Thank you so much, how thoughtful!" % fav_en
		_ui.show_mandarin_toast("♥ Gifted %s! +25 Affinity with %s!" % [fav_en, npc.get_display_name()], 3.6)

	_dialogue.visible = true
	_ui.set_dialogue_open(true)
	_dialogue.set_content({
		"badge": str(npc.npc_data.get("badge", "LV.2 — Neighbor Chat")),
		"affinity_tag": _format_npc_affinity_tag(npc),
		"hanzi": greeting_zh,
		"pinyin": greeting_py,
		"en": greeting_en,
		"vocab_tag": str(dlg.get("vocab_tag", "")),
		"choices": dlg.get("choices", []),
	})


func _on_npc_dialogue_choice_selected(i: int) -> void:
	if _active_dialogue_npc == null or not is_instance_valid(_active_dialogue_npc):
		return
	var npc: NPCAgent3D = _active_dialogue_npc
	var dlg: Dictionary = npc.npc_data.get("dialogue", {})
	var choices: Array = dlg.get("choices", [])
	if i < 0 or i >= choices.size():
		return
	var ch: Dictionary = choices[i]
	var v_id: String = str(ch.get("vocab_id", ""))
	if not v_id.is_empty():
		_ui.unlock_vocab_word(v_id, str(ch.get("vocab_zh", "")), str(ch.get("vocab_py", "")), str(ch.get("vocab_en", "")))
	var aff_delta: int = int(ch.get("affinity_delta", 10))
	var soc_delta: float = float(ch.get("social_delta", 12.0))
	var new_aff: int = npc.add_affinity(aff_delta)
	_ui.restore_needs({"Social": soc_delta, "Fun": 6.0})
	npc.show_speech_bubble(str(ch.get("reply_zh", "")), str(ch.get("reply_py", "")), 3.6)

	_dialogue.set_content({
		"badge": str(npc.npc_data.get("badge", "LV.2 — Neighbor Chat")),
		"affinity_tag": _format_npc_affinity_tag(npc),
		"hanzi": str(ch.get("reply_zh", "")),
		"pinyin": str(ch.get("reply_py", "")),
		"en": str(ch.get("reply_en", "")),
		"vocab_tag": "%s [%s] - %s" % [str(ch.get("vocab_zh", "")), str(ch.get("vocab_py", "")), str(ch.get("vocab_en", ""))],
		"choices": choices,
	})
	_ui.show_mandarin_toast("♥ +%d Affinity (%d/100) · +%d Social!" % [aff_delta, new_aff, int(soc_delta)], 2.8)


func _on_dialogue_choice_selected(i: int) -> void:
	if _active_dialogue_npc != null:
		_on_npc_dialogue_choice_selected(i)
		return
	if _barista != null and _barista.is_serving():
		return

	if i == 1:
		_ui.unlock_vocab_word("ask_price", "多少钱", "duōshao qián", "how much is it")
		_ui.restore_needs({"Social": 8.0})
		_dialogue.set_content({
			"badge": "LV.2  通行卡 2级 — Café Order",
			"hanzi": "一杯二十八块！你要哪种？",
			"pinyin": "Yì bēi èrshíbā kuài! Nǐ yào nǎ zhǒng?",
			"en": "28 RMB per cup! Which one would you like?",
			"vocab_tag": "多少钱 [duōshao qián] - how much",
			"choices": [
				{"hanzi": "我想要一杯冰美式咖啡。", "pinyin": "wǒ xiǎng yào yì bēi bīng měishì kāfēi", "en": "I would like an iced Americano."},
				{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
				{"hanzi": "我要一杯热拿铁，带走。", "pinyin": "wǒ yào yì bēi rè nátiě, dài zǒu.", "en": "I want a hot latte, to go."},
			],
		})
		_ui.show_mandarin_toast("💰 一杯28块 (28 RMB) — +8 Social!", 2.8)
		return

	var is_americano: bool = (i == 0)
	var zh_drink: String = "冰美式咖啡" if is_americano else "热拿铁"
	var py_drink: String = "bīng měishì kāfēi" if is_americano else "rè nátiě"
	var en_drink: String = "Iced Americano" if is_americano else "Hot Latte"
	_ui.unlock_vocab_word("drink_" + ("americano" if is_americano else "latte"), zh_drink, py_drink, en_drink)

	_dialogue.set_content({
		"badge": "LV.2  通行卡 2级 — Preparing Order",
		"hanzi": "好的！一杯%s，马上为您制作！" % zh_drink,
		"pinyin": "Hǎo de! Yì bēi %s, mǎshàng wèi nín zhìzuò!" % py_drink,
		"en": "Got it! One %s coming right up!" % en_drink,
		"vocab_tag": "%s [%s] - %s" % [zh_drink, py_drink, en_drink],
		"choices": [
			{"hanzi": "谢谢！", "pinyin": "Xièxie!", "en": "Thank you!"},
			{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
			{"hanzi": "我要一杯热拿铁，带走。", "pinyin": "wǒ yào yì bēi rè nátiě, dài zǒu.", "en": "I want a hot latte, to go."},
		],
	})
	_ui.show_mandarin_toast("☕ 咖啡师正在为您制作%s…" % zh_drink, 2.8)

	var spot: Vector2 = _cafe_order_spot_xz()
	var p_xz: Vector2 = Vector2(_player.position.x, _player.position.z)
	var start_serve: Callable = func() -> void:
		_player.face_direction("up_right")
		_trigger_barista_handoff("coffee", func() -> void:
			_dialogue.set_content({
				"badge": "LV.2  通行卡 2级 — Order Complete",
				"hanzi": "咖啡好了，请慢用！欢迎下次光临！",
				"pinyin": "Kāfēi hǎo le, qǐng màn yòng! Huānyíng xià cì guānglín!",
				"en": "Your coffee is ready, enjoy! See you next time!",
				"vocab_tag": "请慢用 [qǐng màn yòng] - enjoy",
				"choices": [
					{"hanzi": "我想要一杯冰美式咖啡。", "pinyin": "wǒ xiǎng yào yì bēi bīng měishì kāfēi", "en": "Order an iced Americano again."},
					{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
					{"hanzi": "我要一杯热拿铁，带走。", "pinyin": "wǒ yào yì bēi rè nátiě, dài zǒu.", "en": "Order a hot latte again."},
				],
			})
		)

	if p_xz.distance_to(spot) > 0.45 and _active_floor == 0:
		_player.walk_to(spot, start_serve)
	else:
		start_serve.call()


func _on_brewing_finished(_node: Node3D, drink_type: String) -> void:
	_trigger_barista_handoff(drink_type)


func _trigger_barista_handoff(drink_type: String, on_complete: Callable = Callable()) -> void:
	var finish_cb: Callable = func() -> void:
		_player.face_direction("up_right")
		_player.receive_item(drink_type, on_complete)
		_ui.set_held_item_label(drink_type)
		_ui.restore_needs({"Energy": 25.0, "Fun": 15.0, "Social": 15.0})
		var label: String = "☕ Luckin Coffee (瑞幸咖啡)" if drink_type == "coffee" else "🧋 Boba Milk Tea (珍珠奶茶)"
		_ui.show_mandarin_toast("✨ %s ready! 请慢用! (+25 Energy, +15 Fun, +15 Social)" % label, 3.5)

	if _barista != null and _barista.visible and _active_floor == 0 and _cafe_queue != null:
		var slot: int = _cafe_queue.enqueue(_player, drink_type, true, finish_cb)
		if slot > 0:
			var wait_spot: Vector2 = _cafe_queue.get_slot_pos_xz(slot)
			_player.walk_to(wait_spot, func() -> void: _player.face_direction("up_right"))
			_ui.show_mandarin_toast("⏳ Queued #%d at Sip & Stroll!" % (slot + 1), 2.5)
		elif slot == -1:
			_ui.show_mandarin_toast("Queue is full! Please wait a moment.", 2.5)
		else:
			_barista.try_serve_next()
	elif _barista != null and _barista.visible and _active_floor == 0:
		_barista.play_make_and_pass_coffee(_player.global_position, drink_type, finish_cb)
	else:
		finish_cb.call()


func _on_drink_ordered(hanzi: String, pinyin: String, en_name: String) -> void:
	_ui.restore_needs({"Energy": 22.0, "Fun": 10.0})
	_ui.show_mandarin_toast("☕ 瑞幸咖啡: %s (%s) — %s!" % [hanzi, pinyin, en_name], 3.5)


func _handle_build_camera_pan(delta: float) -> void:
	var pan: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		pan.y += 1.0

	if pan.length_squared() > 0.0:
		pan = pan.normalized()
		var yaw: float = _camera_pivot.rotation.y
		var right_v: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))
		var fwd_v: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw))
		_camera_pivot.position += (right_v * pan.x - fwd_v * pan.y) * PAN_SPEED * delta
		_camera_pivot.position.x = clampf(_camera_pivot.position.x, -4.0, float(LOT_WIDTH) * TILE_SIZE + 4.0)
		_camera_pivot.position.z = clampf(_camera_pivot.position.z, -4.0, float(LOT_HEIGHT) * TILE_SIZE + 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_camera.size = clampf(_camera.size - ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
			_ui.sync_dev_camera_sliders(_camera.size, _dev_cam_pitch_deg, _dev_cam_v_offset)
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_camera.size = clampf(_camera.size + ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
			_ui.sync_dev_camera_sliders(_camera.size, _dev_cam_pitch_deg, _dev_cam_v_offset)
			return

	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_Q:
				_on_camera_rotated(-1)
				return
			elif ke.keycode == KEY_E:
				if not _is_play_mode:
					if _active_tool == "select":
						var hovered: Node3D = _raycast_interactable(get_viewport().get_mouse_position())
						if hovered != null:
							hovered.rotate_prop_90(_camera_pivot.rotation.y)
							var pdata: Dictionary = Interactables.get_item_data(hovered.item_id)
							_ui.show_mandarin_toast("↻ %s → %s" % [pdata.get("name_en", "Prop"), hovered.get_facing_label()], 1.4)
							return
					_preview_rotation_deg = (_preview_rotation_deg + 90) % 360
					_ui.show_mandarin_toast("↻ Preview Rotation: %d°" % _preview_rotation_deg, 1.2)
				else:
					_on_camera_rotated(1)
				return
			elif ke.keycode == KEY_PAGEUP:
				_set_active_floor(mini(_active_floor + 1, 2))
				return
			elif ke.keycode == KEY_PAGEDOWN:
				_set_active_floor(maxi(_active_floor - 1, 0))
				return

			if _is_play_mode:
				if ke.keycode == KEY_F:
					if _nearest_npc != null and (_nearest_interactable == null or _player.position.distance_to(_nearest_npc.position) <= _player.position.distance_to(_nearest_interactable.position)):
						_start_npc_dialogue(_nearest_npc)
						return
					elif _nearest_interactable != null:
						var sp: Vector2 = _camera.unproject_position(_nearest_interactable.global_position)
						_open_interaction_menu(_nearest_interactable, sp)
						return
				elif ke.keycode == KEY_TAB or ke.keycode == KEY_P:
					_ui.toggle_phone()
					return
			else:
				if ke.keycode == KEY_ESCAPE and _is_rubber_banding:
					_cancel_rubber_band()
					return
				elif ke.keycode == KEY_R or ke.keycode == KEY_PERIOD:
					_preview_rotation_deg = (_preview_rotation_deg + 90) % 360
					return
				elif ke.keycode == KEY_COMMA:
					_preview_rotation_deg = (_preview_rotation_deg + 270) % 360
					return
				var mod_held: bool = ke.ctrl_pressed or ke.meta_pressed
				if mod_held and ke.keycode == KEY_Z:
					if ke.shift_pressed:
						_redo()
					else:
						_undo()
					return
				elif mod_held and ke.keycode == KEY_Y:
					_redo()
					return

	if _is_play_mode:
		if event is InputEventMouseButton:
			var mb_play: InputEventMouseButton = event
			if mb_play.button_index == MOUSE_BUTTON_LEFT and mb_play.pressed and not _mouse_over_ui():
				_ui.hide_action_menu()
				if _raycast_barista(mb_play.position):
					_start_cafe_order_interaction()
					return
				var hit_npc: NPCAgent3D = _raycast_npc(mb_play.position)
				if hit_npc != null:
					var p_xz: Vector2 = Vector2(_player.position.x, _player.position.z)
					var n_xz: Vector2 = Vector2(hit_npc.position.x, hit_npc.position.z)
					if p_xz.distance_to(n_xz) > 2.4:
						var dir_n: Vector2 = (p_xz - n_xz).normalized()
						if dir_n.length_squared() < 0.01:
							dir_n = Vector2(0.0, 1.0)
						_player.walk_to(n_xz + dir_n * 1.4, func() -> void: _start_npc_dialogue(hit_npc))
					else:
						_start_npc_dialogue(hit_npc)
					return
				var hit_obj: Node3D = _raycast_interactable(mb_play.position)
				if hit_obj != null:
					_open_interaction_menu(hit_obj, mb_play.position)
				else:
					var floor_xz: Variant = _raycast_floor_xz(mb_play.position, _player.current_floor)
					if floor_xz is Vector2:
						_player.walk_to(floor_xz)
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _is_rubber_banding:
			_cancel_rubber_band()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _mouse_over_ui():
					return
				_handle_build_click(mb.position)
			elif _is_painting:
				_end_paint_stroke()


func _raycast_floor_xz(screen_pos: Vector2, floor_idx: int) -> Variant:
	var origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var normal: Vector3 = _camera.project_ray_normal(screen_pos)
	var plane: Plane = Plane(Vector3.UP, float(floor_idx) * FLOOR_HEIGHT)
	var hit: Variant = plane.intersects_ray(origin, normal)
	if hit is Vector3:
		var v: Vector3 = hit
		return Vector2(v.x, v.z)
	return null


func _raycast_barista(screen_pos: Vector2) -> bool:
	if _barista == null or not _barista.visible or _active_floor != 0:
		return false
	var origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var normal: Vector3 = _camera.project_ray_normal(screen_pos)
	var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + normal * 120.0, 1)
	var res: Dictionary = get_world_3d().direct_space_state.intersect_ray(params)
	if res.is_empty():
		return false
	return res.get("collider", null) == _barista


func _raycast_npc(screen_pos: Vector2) -> NPCAgent3D:
	if _active_floor != 0 or _npcs.is_empty():
		return null
	var origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var normal: Vector3 = _camera.project_ray_normal(screen_pos)
	var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + normal * 120.0, 1)
	var res: Dictionary = get_world_3d().direct_space_state.intersect_ray(params)
	if res.is_empty():
		return null
	var col: Node = res.get("collider", null)
	if col is NPCAgent3D and _npcs.has(col):
		return col as NPCAgent3D
	return null


func _spawn_npcs_from_data() -> void:
	for old_npc: NPCAgent3D in _npcs:
		if is_instance_valid(old_npc):
			old_npc.queue_free()
	_npcs.clear()
	_npc_seat_claims.clear()

	if not FileAccess.file_exists(NPCS_DATA_PATH):
		return
	var f: FileAccess = FileAccess.open(NPCS_DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return

	var list: Variant = (parsed as Dictionary).get("npcs", [])
	if not (list is Array):
		return
	for item: Variant in list:
		if not (item is Dictionary):
			continue
		var npc: NPCAgent3D = NPCAgent3D.new()
		npc.setup(item, _cafe_queue, _claim_cafe_seat, _release_cafe_seat, _open_cafe_door_for_npc)
		npc.camera_yaw_rad = _camera_pivot.rotation.y
		npc.time_scale = _world_clock.speed_multiplier if _world_clock != null else 1.0
		add_child(npc)
		_npcs.append(npc)


func _claim_cafe_seat(npc_id: String, preferred_types: Array[String]) -> Dictionary:
	_release_cafe_seat(npc_id)
	var cafe_min_x: float = 7.0 * TILE_SIZE
	var cafe_max_x: float = 16.0 * TILE_SIZE
	var cafe_min_z: float = 9.0 * TILE_SIZE
	var cafe_max_z: float = 18.0 * TILE_SIZE

	for pref_id: String in preferred_types:
		for obj: Node3D in _placed_objects:
			if not is_instance_valid(obj) or obj.floor_idx != 0 or obj.item_id != pref_id:
				continue
			if obj.position.x < cafe_min_x or obj.position.x > cafe_max_x or obj.position.z < cafe_min_z or obj.position.z > cafe_max_z:
				continue
			if _npc_seat_claims.values().has(obj):
				continue
			_npc_seat_claims[npc_id] = obj
			return obj.get_seat_transform(obj.global_position + Vector3(0.0, 0.0, 0.5))
	return {}


func _release_cafe_seat(npc_id: String) -> void:
	if _npc_seat_claims.has(npc_id):
		_npc_seat_claims.erase(npc_id)


func _open_cafe_door_for_npc() -> void:
	for obj: Node3D in _placed_objects:
		if is_instance_valid(obj) and obj.floor_idx == 0 and obj.item_id == "french_door":
			if not obj.is_open:
				obj.set_door_open(true)
			return


func _raycast_interactable(screen_pos: Vector2) -> Node3D:
	var origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var normal: Vector3 = _camera.project_ray_normal(screen_pos)
	var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + normal * 120.0, 1)
	var res: Dictionary = get_world_3d().direct_space_state.intersect_ray(params)
	if res.is_empty():
		return null
	var col: Node = res.get("collider", null)
	if col != null and _placed_objects.has(col):
		return col as Node3D
	return null


func _cancel_rubber_band() -> void:
	_is_rubber_banding = false
	_ghost_overlay.clear()


func _update_build_previews() -> void:
	if _mouse_over_ui():
		_ghost_overlay.clear()
		return
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var hit_v: Variant = _raycast_floor_xz(mouse_pos, _active_floor)
	if not (hit_v is Vector2):
		_ghost_overlay.clear()
		return
	var world_xz: Vector2 = hit_v

	if _active_tool == "wall" or _active_tool == "room":
		var cursor_grid: Vector2i = _world_to_grid_vertex(world_xz)
		if _is_rubber_banding:
			if _active_tool == "wall":
				_snapped_end_grid = _snap_grid_angle(_anchor_grid, cursor_grid)
				_ghost_overlay.set_wall_rubber_band(Vector2(_anchor_grid) * TILE_SIZE, Vector2(_snapped_end_grid) * TILE_SIZE, _active_floor)
			else:
				_snapped_end_grid = cursor_grid
				_ghost_overlay.set_room_rubber_band(Vector2(_anchor_grid) * TILE_SIZE, Vector2(_snapped_end_grid) * TILE_SIZE, _active_floor)
		else:
			_ghost_overlay.set_vertex_dot(Vector2(cursor_grid) * TILE_SIZE, _active_floor)
		return

	if _is_painting:
		var cell: Vector2i = _world_to_cell(world_xz)
		if _is_cell_in_bounds(cell):
			if _is_terrain_tool(_active_tool):
				_apply_terrain_at_cell(cell, _active_tool)
			elif _active_tool == "sledgehammer":
				_apply_sledgehammer_at(world_xz, cell)

	if Interactables.CATALOG.has(_active_tool):
		var data: Dictionary = Interactables.get_item_data(_active_tool)
		if bool(data.get("wall_mounted", false)):
			var hit: Dictionary = _wall_system.find_nearest_wall(world_xz, _active_floor, 1.0)
			if not hit.is_empty():
				_ghost_overlay.set_asset_ghost(_active_tool, hit["proj_pos"], hit["angle"], _active_swatch, _active_floor, true)
			else:
				_ghost_overlay.set_asset_ghost(_active_tool, world_xz, deg_to_rad(float(_preview_rotation_deg)), _active_swatch, _active_floor, false)
		else:
			var cell: Vector2i = _world_to_cell(world_xz)
			var snap_xz: Vector2 = _cell_center_xz(cell)
			var valid: bool = _is_cell_in_bounds(cell) and not _wall_system.is_point_overlapping_wall(snap_xz, _active_floor, 0.45)
			_ghost_overlay.set_asset_ghost(_active_tool, snap_xz, deg_to_rad(float(_preview_rotation_deg)), _active_swatch, _active_floor, valid)
		return

	if _is_terrain_tool(_active_tool):
		var cell: Vector2i = _world_to_cell(world_xz)
		if _is_cell_in_bounds(cell):
			_ghost_overlay.set_tile_ghost(cell, _active_floor, Color(0.17, 0.49, 0.91, 0.45))
		else:
			_ghost_overlay.clear()
	elif _active_tool == "sledgehammer":
		var cell: Vector2i = _world_to_cell(world_xz)
		_ghost_overlay.set_tile_ghost(cell, _active_floor, Color(0.92, 0.24, 0.20, 0.45))
	else:
		_ghost_overlay.clear()


func _handle_build_click(screen_pos: Vector2) -> void:
	var hit_v: Variant = _raycast_floor_xz(screen_pos, _active_floor)
	if not (hit_v is Vector2):
		return
	var world_xz: Vector2 = hit_v

	if _active_tool == "wall" or _active_tool == "room":
		var grid_pt: Vector2i = _world_to_grid_vertex(world_xz)
		if not _is_rubber_banding:
			_is_rubber_banding = true
			_anchor_grid = grid_pt
			_snapped_end_grid = grid_pt
		else:
			_commit_rubber_band()
		return

	if _active_tool.begins_with("wall_"):
		var hit: Dictionary = _wall_system.find_nearest_wall(world_xz, _active_floor, 0.9)
		if not hit.is_empty():
			var pattern: String = _active_tool.replace("wall_", "")
			var old_d: Dictionary = _wall_system.recolor_segment(hit["seg_id"], pattern, _active_swatch)
			_undo_stack.append([{"type": "wall_paint", "seg_id": hit["seg_id"], "old": old_d, "new": {"pattern": pattern, "tint": _active_swatch}}])
			_redo_stack.clear()
			_update_undo_redo_ui()
		return

	if Interactables.CATALOG.has(_active_tool):
		_place_catalog_asset(_active_tool, world_xz)
		return

	_is_painting = true
	_stroke_changes.clear()
	_stroke_visited.clear()
	var cell: Vector2i = _world_to_cell(world_xz)
	if _is_terrain_tool(_active_tool):
		_apply_terrain_at_cell(cell, _active_tool)
	elif _active_tool == "sledgehammer":
		_apply_sledgehammer_at(world_xz, cell)


func _commit_rubber_band() -> void:
	_is_rubber_banding = false
	_ghost_overlay.clear()

	if _active_tool == "wall":
		var p1: Vector2 = Vector2(_anchor_grid) * TILE_SIZE
		var p2: Vector2 = Vector2(_snapped_end_grid) * TILE_SIZE
		var seg_id: int = _wall_system.add_segment(p1, p2, "timber_plaster", _active_swatch, _active_floor)
		if seg_id > 0:
			_undo_stack.append([{"type": "wall_add", "seg_id": seg_id, "floor": _active_floor, "p1": p1, "p2": p2, "pattern": "timber_plaster", "tint": _active_swatch}])
			_redo_stack.clear()
			_update_undo_redo_ui()
	elif _active_tool == "room":
		var gx1: int = mini(_anchor_grid.x, _snapped_end_grid.x)
		var gx2: int = maxi(_anchor_grid.x, _snapped_end_grid.x)
		var gz1: int = mini(_anchor_grid.y, _snapped_end_grid.y)
		var gz2: int = maxi(_anchor_grid.y, _snapped_end_grid.y)
		if gx2 - gx1 < 1 or gz2 - gz1 < 1:
			return
		var batch: Array[Dictionary] = []
		var corners: Array[Vector2] = [
			Vector2(float(gx1), float(gz1)) * TILE_SIZE,
			Vector2(float(gx2), float(gz1)) * TILE_SIZE,
			Vector2(float(gx2), float(gz2)) * TILE_SIZE,
			Vector2(float(gx1), float(gz2)) * TILE_SIZE,
		]
		for i: int in range(4):
			var p1: Vector2 = corners[i]
			var p2: Vector2 = corners[(i + 1) % 4]
			var sid: int = _wall_system.add_segment(p1, p2, "timber_plaster", _active_swatch, _active_floor)
			if sid > 0:
				batch.append({"type": "wall_add", "seg_id": sid, "floor": _active_floor, "p1": p1, "p2": p2, "pattern": "timber_plaster", "tint": _active_swatch})
		for z: int in range(gz1, gz2):
			for x: int in range(gx1, gx2):
				var c: Vector2i = Vector2i(x, z)
				if _is_cell_in_bounds(c):
					var old_t: String = _wall_system.get_floor_tile_type(_active_floor, c)
					_wall_system.set_floor_tile(_active_floor, c, "floor")
					batch.append({"type": "ground", "floor": _active_floor, "cell": c, "old": old_t, "new": "floor"})
		if not batch.is_empty():
			_undo_stack.append(batch)
			_redo_stack.clear()
			_update_undo_redo_ui()


func _place_catalog_asset(item_id: String, world_xz: Vector2) -> void:
	var data: Dictionary = Interactables.get_item_data(item_id)
	if bool(data.get("wall_mounted", false)):
		var hit: Dictionary = _wall_system.find_nearest_wall(world_xz, _active_floor, 1.0)
		if hit.is_empty():
			return
		var seg_id: int = hit["seg_id"]
		var batch: Array[Dictionary] = []
		if bool(data.get("is_door", false)):
			var split_res: Dictionary = _wall_system.split_segment_for_door(seg_id, hit["proj_pos"], 1.25)
			batch.append({"type": "wall_split", "removed": split_res["removed"], "created_ids": split_res["created_ids"]})
		var node: Node3D = _spawn_object(item_id, hit["proj_pos"], hit["angle"], _active_swatch, _active_floor, seg_id)
		batch.append({"type": "obj_add", "node": node, "id": item_id, "pos": hit["proj_pos"], "rot": hit["angle"], "tint": _active_swatch, "floor": _active_floor})
		_undo_stack.append(batch)
		_redo_stack.clear()
		_update_undo_redo_ui()
	else:
		var cell: Vector2i = _world_to_cell(world_xz)
		var snap_xz: Vector2 = _cell_center_xz(cell)
		if not _is_cell_in_bounds(cell) or _wall_system.is_point_overlapping_wall(snap_xz, _active_floor, 0.45):
			return
		var rot_rad: float = deg_to_rad(float(_preview_rotation_deg))
		var node: Node3D = _spawn_object(item_id, snap_xz, rot_rad, _active_swatch, _active_floor)
		_undo_stack.append([{"type": "obj_add", "node": node, "id": item_id, "pos": snap_xz, "rot": rot_rad, "tint": _active_swatch, "floor": _active_floor}])
		_redo_stack.clear()
		_update_undo_redo_ui()


func _end_paint_stroke() -> void:
	_is_painting = false
	if not _stroke_changes.is_empty():
		_undo_stack.append(_stroke_changes.duplicate(true))
		_redo_stack.clear()
		_update_undo_redo_ui()
	_stroke_changes.clear()
	_stroke_visited.clear()


func _apply_terrain_at_cell(cell: Vector2i, tile_type: String) -> void:
	if not _is_cell_in_bounds(cell) or _stroke_visited.has(cell):
		return
	_stroke_visited[cell] = true
	var old_t: String = _wall_system.get_floor_tile_type(_active_floor, cell)
	if old_t == tile_type:
		return
	_wall_system.set_floor_tile(_active_floor, cell, tile_type)
	_stroke_changes.append({"type": "ground", "floor": _active_floor, "cell": cell, "old": old_t, "new": tile_type})


func _apply_sledgehammer_at(world_xz: Vector2, cell: Vector2i) -> void:
	for i: int in range(_placed_objects.size() - 1, -1, -1):
		var obj: Node3D = _placed_objects[i]
		if is_instance_valid(obj) and obj.floor_idx == _active_floor:
			var oxz: Vector2 = Vector2(obj.position.x, obj.position.z)
			if oxz.distance_to(world_xz) < 0.85:
				_stroke_changes.append({"type": "obj_del", "id": obj.item_id, "pos": oxz, "rot": obj.rotation.y, "tint": obj.tint_color, "floor": obj.floor_idx})
				_remove_object_node(obj)
				return

	var hit: Dictionary = _wall_system.find_nearest_wall(world_xz, _active_floor, 0.85)
	if not hit.is_empty():
		var rem: Dictionary = _wall_system.remove_segment(hit["seg_id"])
		if not rem.is_empty():
			_stroke_changes.append({"type": "wall_del", "data": rem})
		return

	if _is_cell_in_bounds(cell) and not _stroke_visited.has(cell):
		_stroke_visited[cell] = true
		var old_t: String = _wall_system.get_floor_tile_type(_active_floor, cell)
		var fallback: String = "grass" if _active_floor == 0 else "empty"
		if old_t != fallback:
			_wall_system.set_floor_tile(_active_floor, cell, fallback)
			_stroke_changes.append({"type": "ground", "floor": _active_floor, "cell": cell, "old": old_t, "new": fallback})


func _spawn_object(item_id: String, pos_xz: Vector2, rot_y: float = 0.0, tint: Color = Color.WHITE, floor_idx: int = 0, wall_seg_id: int = -1) -> Node3D:
	var node: Node3D = InteractableNode3D.new()
	node.setup(item_id, pos_xz, rot_y, tint, floor_idx, wall_seg_id)
	node.update_camera_yaw(_camera_pivot.rotation.y)
	node.cooking_finished.connect(_on_cooking_finished)
	node.brewing_finished.connect(_on_brewing_finished)
	node.visible = floor_idx <= _active_floor
	_objects_root.add_child(node)
	_placed_objects.append(node)
	return node


func _remove_object_node(obj: Node3D) -> void:
	if _nearest_interactable == obj:
		_nearest_interactable = null
	_placed_objects.erase(obj)
	if is_instance_valid(obj):
		obj.queue_free()


func _undo() -> void:
	if _is_play_mode or _undo_stack.is_empty():
		return
	var batch: Array = _undo_stack.pop_back()
	for i: int in range(batch.size() - 1, -1, -1):
		var act: Dictionary = batch[i]
		match act["type"]:
			"ground":
				_wall_system.set_floor_tile(act["floor"], act["cell"], act["old"])
			"wall_add":
				_wall_system.remove_segment(act["seg_id"])
			"wall_del":
				var d: Dictionary = act["data"]
				act["restored_id"] = _wall_system.add_segment(d["p1"], d["p2"], d["pattern"], d["tint"], d["floor"], d["id"])
			"wall_paint":
				_wall_system.recolor_segment(act["seg_id"], act["old"]["pattern"], act["old"]["tint"])
			"wall_split":
				for cid: int in act["created_ids"]:
					_wall_system.remove_segment(cid)
				var rd: Dictionary = act["removed"]
				if not rd.is_empty():
					_wall_system.add_segment(rd["p1"], rd["p2"], rd["pattern"], rd["tint"], rd["floor"], rd["id"])
			"obj_add":
				_remove_object_node(act["node"])
			"obj_del":
				act["restored_node"] = _spawn_object(act["id"], act["pos"], act["rot"], act["tint"], act["floor"])
	_redo_stack.append(batch)
	_update_undo_redo_ui()


func _redo() -> void:
	if _is_play_mode or _redo_stack.is_empty():
		return
	var batch: Array = _redo_stack.pop_back()
	for act: Dictionary in batch:
		match act["type"]:
			"ground":
				_wall_system.set_floor_tile(act["floor"], act["cell"], act["new"])
			"wall_add":
				act["seg_id"] = _wall_system.add_segment(act["p1"], act["p2"], act["pattern"], act["tint"], act["floor"])
			"wall_del":
				_wall_system.remove_segment(act.get("restored_id", act["data"]["id"]))
			"wall_paint":
				_wall_system.recolor_segment(act["seg_id"], act["new"]["pattern"], act["new"]["tint"])
			"wall_split":
				var rd: Dictionary = act["removed"]
				if not rd.is_empty():
					var sp: Dictionary = _wall_system.split_segment_for_door(rd["id"], (rd["p1"] + rd["p2"]) * 0.5, 1.25)
					act["created_ids"] = sp["created_ids"]
			"obj_add":
				act["node"] = _spawn_object(act["id"], act["pos"], act["rot"], act["tint"], act["floor"])
			"obj_del":
				_remove_object_node(act["restored_node"])
	_undo_stack.append(batch)
	_update_undo_redo_ui()


func _update_undo_redo_ui() -> void:
	_ui.set_undo_redo_state(not _undo_stack.is_empty(), not _redo_stack.is_empty())


func _is_terrain_tool(t: String) -> bool:
	return t in ["grass", "floor", "stone_tile", "carpet", "sidewalk", "road", "crosswalk"]


func _world_to_cell(w: Vector2) -> Vector2i:
	return Vector2i(floori(w.x / TILE_SIZE), floori(w.y / TILE_SIZE))


func _world_to_grid_vertex(w: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi(w.x / TILE_SIZE), 0, LOT_WIDTH), clampi(roundi(w.y / TILE_SIZE), 0, LOT_HEIGHT))


func _snap_grid_angle(start: Vector2i, target: Vector2i) -> Vector2i:
	var delta: Vector2 = Vector2(target - start)
	if delta.length_squared() < 0.5:
		return start
	var angle: float = delta.angle()
	var snapped_angle: float = roundf(angle / (PI * 0.25)) * (PI * 0.25)
	var dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var steps: int = maxi(1, roundi(maxf(absf(delta.x), absf(delta.y))))
	return Vector2i(clampi(start.x + roundi(signf(dir.x)) * steps, 0, LOT_WIDTH), clampi(start.y + roundi(signf(dir.y)) * steps, 0, LOT_HEIGHT))


func _cell_center_xz(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * TILE_SIZE, (float(cell.y) + 0.5) * TILE_SIZE)


func _is_cell_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < LOT_WIDTH and cell.y >= 0 and cell.y < LOT_HEIGHT


func _on_tool_selected(tool_name: String, swatch_color: Color) -> void:
	_active_tool = tool_name
	_active_swatch = swatch_color
	_is_rubber_banding = false
	_is_painting = false
	_ghost_overlay.clear()


func _on_grid_toggled() -> void:
	_grid_visible = not _grid_visible
	_grid_overlay.visible = _grid_visible and not _is_play_mode
	_ui.set_grid_state(_grid_visible)


func _on_mode_toggled() -> void:
	_is_play_mode = not _is_play_mode
	_is_rubber_banding = false
	_is_painting = false
	_ghost_overlay.clear()
	_grid_overlay.visible = _grid_visible and not _is_play_mode
	_ui.set_play_mode(_is_play_mode)
	_update_undo_redo_ui()
	_player.set_active(_is_play_mode)
	_sync_floor_and_wall_mode()
	if not _is_play_mode:
		_close_active_dialogue()


func _on_floor_changed(fl: int) -> void:
	if fl < 0:
		_set_active_floor((_active_floor + 1) % 3)
	else:
		_set_active_floor(fl)


func _set_active_floor(fl: int) -> void:
	_active_floor = clampi(fl, 0, 2)
	if _is_play_mode:
		_player.set_floor(_active_floor)
	_sync_floor_and_wall_mode()


func _on_wall_mode_cycled() -> void:
	_wall_mode = (_wall_mode + 1) % 3
	_sync_floor_and_wall_mode()


func _on_dev_camera_changed(zoom: float, pitch_deg: float, v_offset: float) -> void:
	_camera.size = clampf(zoom, ZOOM_MIN, ZOOM_MAX)
	_dev_cam_pitch_deg = clampf(pitch_deg, -65.0, -15.0)
	_dev_cam_v_offset = clampf(v_offset, -6.0, 6.0)
	_camera.rotation.x = deg_to_rad(_dev_cam_pitch_deg)
	var dist: float = 34.8
	var pitch_rad: float = deg_to_rad(-_dev_cam_pitch_deg)
	_camera.position = Vector3(0.0, sin(pitch_rad) * dist, cos(pitch_rad) * dist)


func _on_camera_rotated(dir: int) -> void:
	# Unbounded step counter so rotating past 360° continues smoothly instead of reversing 270°.
	_camera_turn_steps += dir
	_camera_quadrant = posmod(_camera_turn_steps, 4)
	var target_yaw: float = deg_to_rad(45.0 + float(_camera_turn_steps) * 90.0)
	_player.camera_yaw_rad = target_yaw
	if _barista != null:
		_barista.camera_yaw_rad = target_yaw
	for npc: NPCAgent3D in _npcs:
		if is_instance_valid(npc):
			npc.camera_yaw_rad = target_yaw
	for obj: Node3D in _placed_objects:
		if is_instance_valid(obj):
			obj.update_camera_yaw(target_yaw)
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_camera_tween.tween_property(_camera_pivot, "rotation:y", target_yaw, 0.35)
	_sync_floor_and_wall_mode()


func _sync_floor_and_wall_mode() -> void:
	_wall_system.set_floor_and_mode(_active_floor, _wall_mode, _camera_quadrant)
	_grid_overlay.position.y = float(_active_floor) * FLOOR_HEIGHT + 0.02
	var is_cutaway: bool = (_wall_mode != WallSystem3D.WallMode.WALLS_UP)
	for obj: Node3D in _placed_objects:
		if is_instance_valid(obj):
			obj.visible = obj.floor_idx <= _active_floor
			obj.set_wall_cutaway_mode(is_cutaway)
	if _barista != null:
		_barista.visible = (_active_floor == 0 and _is_play_mode)
	for npc: NPCAgent3D in _npcs:
		if is_instance_valid(npc):
			npc.set_play_floor_visible(_active_floor == 0 and _is_play_mode)
	_ui.set_floor_label(_active_floor)
	_ui.set_wall_mode_label(_wall_mode)


func _save_world() -> void:
	var objects_data: Array = []
	for obj: Node3D in _placed_objects:
		if is_instance_valid(obj):
			objects_data.append({
				"id": obj.item_id,
				"x": obj.position.x,
				"z": obj.position.z,
				"floor": obj.floor_idx,
				"rot": obj.rotation.y,
				"tint": obj.tint_color.to_html(),
			})
	var payload: Dictionary = {
		"world": _wall_system.export_data(),
		"objects": objects_data,
	}
	var file: FileAccess = FileAccess.open(WORLD_SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload))
		file.close()
		_ui.show_mandarin_toast("💾 3D World saved!", 2.5)


func _load_world() -> void:
	if not FileAccess.file_exists(WORLD_SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(WORLD_SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return
	_clear_world()
	var data: Dictionary = parsed
	_wall_system.import_data(data.get("world", {}))
	for o: Variant in data.get("objects", []):
		if o is Dictionary:
			var od: Dictionary = o
			_spawn_object(str(od["id"]), Vector2(float(od["x"]), float(od["z"])), float(od["rot"]), Color.html(str(od.get("tint", "#FFFFFF"))), int(od.get("floor", 0)))


class _GridOverlay3D extends Node3D:
	func _init(w: int, h: int, tile_size: float) -> void:
		var im: ImmediateMesh = ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		var total_w: float = float(w) * tile_size
		var total_h: float = float(h) * tile_size
		for x: int in range(w + 1):
			var fx: float = float(x) * tile_size
			im.surface_add_vertex(Vector3(fx, 0.0, 0.0))
			im.surface_add_vertex(Vector3(fx, 0.0, total_h))
		for z: int in range(h + 1):
			var fz: float = float(z) * tile_size
			im.surface_add_vertex(Vector3(0.0, 0.0, fz))
			im.surface_add_vertex(Vector3(total_w, 0.0, fz))
		im.surface_end()
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = im
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		add_child(mi)


class _GhostOverlay3D extends Node3D:
	var _tile_size: float
	var _box: MeshInstance3D
	var _mat: StandardMaterial3D

	func _init(tile_size: float) -> void:
		_tile_size = tile_size
		_box = MeshInstance3D.new()
		_box.mesh = BoxMesh.new()
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = Color(0.17, 0.49, 0.91, 0.45)
		_box.material_override = _mat
		add_child(_box)
		visible = false

	func set_vertex_dot(p: Vector2, fl: int) -> void:
		visible = true
		_box.scale = Vector3(0.28, 0.12, 0.28)
		_box.position = Vector3(p.x, float(fl) * FLOOR_HEIGHT + 0.06, p.y)
		_box.rotation.y = 0.0
		_mat.albedo_color = Color(0.17, 0.49, 0.91, 0.85)

	func set_wall_rubber_band(p1: Vector2, p2: Vector2, fl: int) -> void:
		visible = true
		var mid: Vector2 = (p1 + p2) * 0.5
		var len: float = maxf(0.25, p1.distance_to(p2))
		_box.scale = Vector3(len, 1.8, 0.26)
		_box.position = Vector3(mid.x, float(fl) * FLOOR_HEIGHT + 0.9, mid.y)
		_box.rotation.y = -(p2 - p1).angle()
		_mat.albedo_color = Color(0.17, 0.49, 0.91, 0.55)

	func set_room_rubber_band(p1: Vector2, p2: Vector2, fl: int) -> void:
		visible = true
		var mid: Vector2 = (p1 + p2) * 0.5
		_box.scale = Vector3(maxf(0.4, absf(p2.x - p1.x)), 1.6, maxf(0.4, absf(p2.y - p1.y)))
		_box.position = Vector3(mid.x, float(fl) * FLOOR_HEIGHT + 0.8, mid.y)
		_box.rotation.y = 0.0
		_mat.albedo_color = Color(0.17, 0.49, 0.91, 0.28)

	func set_tile_ghost(cell: Vector2i, fl: int, col: Color) -> void:
		visible = true
		_box.scale = Vector3(_tile_size, 0.12, _tile_size)
		_box.position = Vector3((float(cell.x) + 0.5) * _tile_size, float(fl) * FLOOR_HEIGHT + 0.06, (float(cell.y) + 0.5) * _tile_size)
		_box.rotation.y = 0.0
		_mat.albedo_color = col

	func set_asset_ghost(_id: String, pos: Vector2, rot: float, _tint: Color, fl: int, valid: bool) -> void:
		visible = true
		_box.scale = Vector3(1.1, 1.2, 1.1)
		_box.position = Vector3(pos.x, float(fl) * FLOOR_HEIGHT + 0.6, pos.y)
		_box.rotation.y = rot
		_mat.albedo_color = Color(0.20, 0.78, 0.45, 0.45) if valid else Color(0.92, 0.24, 0.20, 0.45)

	func clear() -> void:
		visible = false
