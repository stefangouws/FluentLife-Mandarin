extends CharacterBody3D
## Reusable 2.5D billboarded autonomous NPC agent (Student, Neighbor, etc.).
## Handles 8-way camera-relative sprites (idle / walk / sit), universal HandItemSocket,
## floating Mandarin speech bubbles, CafeQueue integration, table seating, and daily schedule.

signal routine_state_changed(npc_id: String, state_name: String)
signal affinity_changed(npc_id: String, new_affinity: int)

const CafeQueue = preload("res://scripts/cafe_queue.gd")

const TILE_SIZE: float = 1.6
const ALL_DIRS: Array[String] = [
	"right", "up_right", "up", "up_left",
	"left", "down_left", "down", "down_right",
]

## Standard normalized sprite dimensions (matches barista_npc_3d.gd & player_sprite_rig.gd).
const IDLE_FRAME_H: float = 768.0
const IDLE_CHAR_PX: float = 690.0
const IDLE_FEET_MARGIN_PX: float = 24.0

const WALK_STRIP_COLS: int = 4
const WALK_FPS: float = 6.0

const SIT_FRAME_H: float = 660.0
const SIT_CHAR_PX: float = 590.0
const SIT_FEET_MARGIN_PX: float = 24.0

const HELD_PROP_DIR: String = "res://assets/sprites/props_held/"
const HELD_PROP_HEIGHTS: Dictionary = {
	"coffee": 0.24,
	"water": 0.25,
	"milk_tea": 0.26,
	"rice_bowl": 0.29,
	"food_plate": 0.34,
	"uncooked_rice": 0.30,
	"snack": 0.30,
}

const HAND_SOCKETS: Dictionary = {
	"down": Vector3(0.20, 0.94, 0.03),
	"down_right": Vector3(0.26, 0.94, 0.03),
	"right": Vector3(0.30, 0.94, 0.03),
	"up_right": Vector3(0.20, 0.94, -0.03),
	"up": Vector3(0.16, 0.94, -0.03),
	"up_left": Vector3(-0.20, 0.94, -0.03),
	"left": Vector3(-0.30, 0.94, 0.03),
	"down_left": Vector3(-0.26, 0.94, 0.03),
}

enum State {
	OFF_LOT,
	WALK_TO_CAFE,
	IN_QUEUE,
	WAITING_DRINK,
	WALK_TO_SEAT,
	SITTING,
	LEAVING,
}

var npc_id: String = ""
var npc_data: Dictionary = {}
var floor_idx: int = 0
var camera_yaw_rad: float = deg_to_rad(45.0)
var time_scale: float = 1.0
var affinity: int = 20

var _state: int = State.OFF_LOT
var _queue: CafeQueue = null
var _claim_seat_cb: Callable = Callable()
var _release_seat_cb: Callable = Callable()
var _open_door_cb: Callable = Callable()

var _sprite_dir: String = ""
var _char_height_m: float = 1.66
var _sit_height_m: float = 1.36
var _move_speed: float = 2.0
var _favorite_drink: String = "coffee"
var _spawn_xz: Vector2 = Vector2(4.5 * TILE_SIZE, 19.0 * TILE_SIZE)
var _despawn_xz: Vector2 = Vector2(34.5 * TILE_SIZE, 19.0 * TILE_SIZE)
var _preferred_seats: Array[String] = []
var _schedule_hours: Array[float] = []
var _triggered_visits: Dictionary = {}
var _last_day_idx: int = -1
var _sit_duration_sec: float = 28.0

var _waypoints: Array[Vector2] = []
var _after_walk_cb: Callable = Callable()
var _sit_timer: float = 0.0
var _sit_bubble_timer: float = 0.0
var _sit_bubble_idx: int = 0
var _claimed_seat: Dictionary = {}
var _is_sitting: bool = false
var _is_talking: bool = false
var _held_item: String = ""
var _walk_bob_time: float = 0.0
var _queue_retry_timer: float = 0.0

var _facing_dir: String = "down"
var _world_facing_xz: Vector2 = Vector2(0.0, 1.0)
var _seat_facing_xz: Vector2 = Vector2(0.0, 1.0)

var _collision_shape: CollisionShape3D = null
var _visual_root: Node3D = null
var _idle_sprite: AnimatedSprite3D = null
var _walk_sprite: AnimatedSprite3D = null
var _sit_sprite: AnimatedSprite3D = null
var _hand_item_sprite: Sprite3D = null
var _shadow: Decal = null
var _bubble_root: Node3D = null
var _bubble_label: Label3D = null
var _bubble_bg: MeshInstance3D = null
var _bubble_timer: float = 0.0

var _has_walk_strips: bool = false
var _has_sit_sprites: bool = false
var _play_floor_visible: bool = true


func setup(data: Dictionary, queue_ref: CafeQueue, claim_seat_cb: Callable, release_seat_cb: Callable, open_door_cb: Callable = Callable()) -> void:
	npc_data = data
	npc_id = str(data.get("id", "npc"))
	_sprite_dir = str(data.get("sprite_dir", ""))
	_char_height_m = float(data.get("char_height_m", 1.66))
	_sit_height_m = float(data.get("sit_height_m", 1.36))
	_move_speed = float(data.get("move_speed", 2.0))
	_favorite_drink = str(data.get("favorite_drink", "coffee"))
	_sit_duration_sec = float(data.get("sit_duration_sec", 28.0))

	var sp_arr: Array = data.get("spawn_tile", [4.5, 19.0])
	if sp_arr.size() >= 2:
		_spawn_xz = Vector2(float(sp_arr[0]) * TILE_SIZE, float(sp_arr[1]) * TILE_SIZE)
	var dp_arr: Array = data.get("despawn_tile", [34.5, 19.0])
	if dp_arr.size() >= 2:
		_despawn_xz = Vector2(float(dp_arr[0]) * TILE_SIZE, float(dp_arr[1]) * TILE_SIZE)

	_preferred_seats.clear()
	for s: Variant in data.get("preferred_seats", ["cafe_booth", "bistro_set", "tea_table"]):
		_preferred_seats.append(str(s))

	_schedule_hours.clear()
	for h: Variant in data.get("schedule_hours", [8.05]):
		_schedule_hours.append(float(h))

	_queue = queue_ref
	if _queue != null and not _queue.queue_changed.is_connected(_on_queue_changed):
		_queue.queue_changed.connect(_on_queue_changed)
	_claim_seat_cb = claim_seat_cb
	_release_seat_cb = release_seat_cb
	_open_door_cb = open_door_cb

	name = "NPCAgent3D_" + npc_id


func _ready() -> void:
	collision_layer = 1 # Clickable by raycast & solid against SimPlayer3D
	collision_mask = 0  # Waypoint-steered so NPCs never snag on furniture/doorways

	_collision_shape = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.60
	_collision_shape.shape = cap
	_collision_shape.position = Vector3(0.0, 0.80, 0.0)
	add_child(_collision_shape)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_build_visuals()
	_build_speech_bubble()
	_enter_off_lot()


func set_play_floor_visible(vis: bool) -> void:
	_play_floor_visible = vis
	_sync_visibility()


func _sync_visibility() -> void:
	var active_on_lot: bool = (_state != State.OFF_LOT)
	visible = active_on_lot and _play_floor_visible
	if _collision_shape != null:
		_collision_shape.disabled = not visible


func get_display_name() -> String:
	return "%s (%s)" % [str(npc_data.get("name_zh", npc_id)), str(npc_data.get("name_en", npc_id))]


func get_portrait_path() -> String:
	return str(npc_data.get("portrait", ""))


func get_affinity() -> int:
	return affinity


func add_affinity(delta_val: int) -> int:
	affinity = clampi(affinity + delta_val, 0, 100)
	affinity_changed.emit(npc_id, affinity)
	return affinity


func get_affinity_tier() -> String:
	if affinity >= 80:
		return "Best Friend · 挚友"
	elif affinity >= 55:
		return "Good Friend · 好友"
	elif affinity >= 30:
		return "Friendly · 熟人"
	return "Acquaintance · 初识"


func is_on_lot() -> bool:
	return _state != State.OFF_LOT


func set_talking_to(world_pos: Vector3, talking: bool) -> void:
	_is_talking = talking
	if talking:
		if not _is_sitting:
			var delta_xz: Vector2 = Vector2(world_pos.x - global_position.x, world_pos.z - global_position.z)
			if delta_xz.length_squared() > 0.001:
				_world_facing_xz = delta_xz.normalized()
				_update_facing_from_camera()
	elif _is_sitting:
		_world_facing_xz = _seat_facing_xz
		_update_facing_from_camera()


## Called by main.gd whenever WorldClock minute changes.
func on_clock_tick(day_idx: int, time_float: float) -> void:
	if day_idx != _last_day_idx:
		_last_day_idx = day_idx
		_triggered_visits.clear()
	if _state != State.OFF_LOT:
		return
	for idx: int in range(_schedule_hours.size()):
		if _triggered_visits.has(idx):
			continue
		var sched_h: float = _schedule_hours[idx]
		if time_float >= sched_h and time_float < sched_h + 0.35:
			_triggered_visits[idx] = true
			start_cafe_visit()
			return


## Starts a full living-café loop: walk in from sidewalk -> join queue -> order -> sit -> leave.
func start_cafe_visit() -> void:
	if _state != State.OFF_LOT:
		return
	position = Vector3(_spawn_xz.x, float(floor_idx) * 3.0, _spawn_xz.y)
	_set_held_item("")
	_set_sitting(false)
	_set_state(State.WALK_TO_CAFE)
	_sync_visibility()

	var door_out: Vector2 = Vector2(11.5 * TILE_SIZE, 19.0 * TILE_SIZE)
	var door_in: Vector2 = Vector2(11.5 * TILE_SIZE, 16.6 * TILE_SIZE)
	var lobby_mid: Vector2 = Vector2(11.2 * TILE_SIZE, 14.8 * TILE_SIZE)

	_show_bubble_key("entering", 3.6)
	_walk_path([door_out, door_in, lobby_mid], func() -> void:
		_try_join_queue()
	)


func _try_join_queue() -> void:
	if _queue == null:
		_go_find_seat()
		return
	var slot: int = _queue.enqueue(self, _favorite_drink, false, func() -> void:
		_on_served_by_barista()
	)
	if slot < 0:
		# Queue is full; wait politely in lobby and retry shortly.
		_queue_retry_timer = 1.6
		_set_state(State.IN_QUEUE)
		return
	_set_state(State.IN_QUEUE)
	var slot_xz: Vector2 = _queue.get_slot_pos_xz(slot)
	_walk_path([slot_xz], func() -> void:
		_world_facing_xz = Vector2(0.0, -1.0) # Face North toward Barista
		if _queue != null and _queue.get_slot_for_actor(self) == 0:
			_set_state(State.WAITING_DRINK)
			_show_bubble_key("ordering", 4.2)
	)


func _on_queue_changed() -> void:
	if _state != State.IN_QUEUE and _state != State.WAITING_DRINK:
		return
	if _queue == null:
		return
	var slot: int = _queue.get_slot_for_actor(self)
	if slot < 0:
		return
	var slot_xz: Vector2 = _queue.get_slot_pos_xz(slot)
	_walk_path([slot_xz], func() -> void:
		_world_facing_xz = Vector2(0.0, -1.0)
		if _queue != null and _queue.get_slot_for_actor(self) == 0 and _state == State.IN_QUEUE:
			_set_state(State.WAITING_DRINK)
			_show_bubble_key("ordering", 4.2)
	)


func _on_served_by_barista() -> void:
	_set_held_item(_favorite_drink)
	_show_bubble_key("received", 3.2)
	_go_find_seat()


func _go_find_seat() -> void:
	_set_state(State.WALK_TO_SEAT)
	var seat: Dictionary = {}
	if _claim_seat_cb.is_valid():
		seat = _claim_seat_cb.call(npc_id, _preferred_seats)
	if seat.is_empty():
		# Fallback: linger near tea table for a moment, then leave.
		var linger_xz: Vector2 = Vector2(12.2 * TILE_SIZE, 14.5 * TILE_SIZE)
		_walk_path([linger_xz], func() -> void:
			_sit_timer = _sit_duration_sec * 0.5
			_sit_bubble_timer = 5.0
			_set_state(State.SITTING)
		)
		return

	_claimed_seat = seat
	var seat_pos: Vector3 = seat["pos"]
	var approach_xz: Vector2 = Vector2(seat_pos.x, seat_pos.z)
	_walk_path([approach_xz], func() -> void:
		_set_sitting(true, seat_pos, float(seat.get("yaw", 0.0)))
		_sit_timer = _sit_duration_sec
		_sit_bubble_timer = 4.5
		_set_state(State.SITTING)
	)


func _start_leaving() -> void:
	_set_sitting(false)
	if not _claimed_seat.is_empty() and _release_seat_cb.is_valid():
		_release_seat_cb.call(npc_id)
	_claimed_seat.clear()
	_set_held_item("")
	_set_state(State.LEAVING)
	_show_bubble_key("leaving", 3.6)

	var lobby_exit: Vector2 = Vector2(11.5 * TILE_SIZE, 16.6 * TILE_SIZE)
	var door_out: Vector2 = Vector2(11.5 * TILE_SIZE, 19.0 * TILE_SIZE)
	_walk_path([lobby_exit, door_out, _despawn_xz], func() -> void:
		_enter_off_lot()
	)


func _enter_off_lot() -> void:
	_waypoints.clear()
	_after_walk_cb = Callable()
	_set_sitting(false)
	_set_held_item("")
	if _queue != null:
		_queue.remove_actor(self)
	if not _claimed_seat.is_empty() and _release_seat_cb.is_valid():
		_release_seat_cb.call(npc_id)
	_claimed_seat.clear()
	_hide_bubble()
	_set_state(State.OFF_LOT)
	_sync_visibility()


func _set_state(new_state: int) -> void:
	_state = new_state
	routine_state_changed.emit(npc_id, State.keys()[new_state])


func _walk_path(pts: Array[Vector2], on_done: Callable = Callable()) -> void:
	_waypoints = pts.duplicate()
	_after_walk_cb = on_done


func _set_sitting(sit: bool, seat_pos: Vector3 = Vector3.ZERO, seat_yaw: float = 0.0) -> void:
	_is_sitting = sit
	if sit:
		position = Vector3(seat_pos.x, float(floor_idx) * 3.0, seat_pos.z)
		# Always face the exact direction of the chair regardless of approach angle.
		_seat_facing_xz = Vector2(sin(seat_yaw), cos(seat_yaw)).normalized()
		_world_facing_xz = _seat_facing_xz
		_update_facing_from_camera()
		if not _has_sit_sprites and _visual_root != null:
			_visual_root.position.y = -0.22
	else:
		if _visual_root != null:
			_visual_root.position.y = 0.0


func _set_held_item(item_name: String) -> void:
	_held_item = item_name
	if _hand_item_sprite == null:
		return
	if item_name.is_empty():
		_hand_item_sprite.visible = false
		_hand_item_sprite.texture = null
		return
	var path: String = HELD_PROP_DIR + item_name + ".png"
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		_hand_item_sprite.texture = tex
		var target_h: float = float(HELD_PROP_HEIGHTS.get(item_name, 0.25))
		_hand_item_sprite.pixel_size = target_h / maxf(1.0, float(tex.get_height()))
		_hand_item_sprite.visible = true
		_sync_hand_socket()
	else:
		_hand_item_sprite.visible = false


func _sync_hand_socket() -> void:
	if _hand_item_sprite == null or not _hand_item_sprite.visible:
		return
	var sock: Vector3 = HAND_SOCKETS.get(_facing_dir, Vector3(0.24, 0.94, 0.03))
	var y_off: float = sock.y - (0.24 if _is_sitting else 0.0)
	var right_v: Vector3 = Vector3(cos(camera_yaw_rad), 0.0, -sin(camera_yaw_rad))
	var back_v: Vector3 = Vector3(sin(camera_yaw_rad), 0.0, cos(camera_yaw_rad))
	_hand_item_sprite.position = right_v * sock.x + back_v * sock.z + Vector3(0.0, y_off, 0.0)
	_hand_item_sprite.render_priority = 2 if sock.z >= 0.0 else -1


func _physics_process(delta: float) -> void:
	if _state == State.OFF_LOT:
		return

	var eff_delta: float = delta * maxf(1.0, time_scale)

	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0:
			_hide_bubble()

	if _is_talking:
		velocity = Vector3.ZERO
		_update_facing_from_camera()
		_update_visual_state(false, delta)
		return

	if _state == State.IN_QUEUE and _queue_retry_timer > 0.0:
		_queue_retry_timer -= eff_delta
		if _queue_retry_timer <= 0.0:
			_try_join_queue()

	if _state == State.SITTING:
		_sit_timer -= eff_delta
		_sit_bubble_timer -= delta
		if _sit_bubble_timer <= 0.0:
			_sit_bubble_timer = 9.5
			_show_next_sitting_bubble()
		if _sit_timer <= 0.0:
			_start_leaving()
		_update_facing_from_camera()
		_update_visual_state(false, delta)
		return

	var moving: bool = false
	if not _waypoints.is_empty():
		var target: Vector2 = _waypoints[0]
		var cur: Vector2 = Vector2(position.x, position.z)
		var to_target: Vector2 = target - cur
		var dist: float = to_target.length()
		var step: float = _move_speed * eff_delta

		# Gently nudge café door open as the NPC passes through it.
		if _open_door_cb.is_valid() and cur.distance_to(Vector2(11.5 * TILE_SIZE, 18.0 * TILE_SIZE)) < 1.9:
			_open_door_cb.call()

		if dist <= maxf(0.10, step):
			position.x = target.x
			position.z = target.y
			_waypoints.pop_front()
			if _waypoints.is_empty() and _after_walk_cb.is_valid():
				var cb: Callable = _after_walk_cb
				_after_walk_cb = Callable()
				cb.call()
		else:
			var dir2: Vector2 = to_target / dist
			position.x += dir2.x * step
			position.z += dir2.y * step
			_world_facing_xz = dir2
			moving = true

	_update_facing_from_camera()
	_update_visual_state(moving, delta)


func _update_facing_from_camera() -> void:
	var vel3: Vector3 = Vector3(_world_facing_xz.x, 0.0, _world_facing_xz.y)
	var right_v: Vector3 = Vector3(cos(camera_yaw_rad), 0.0, -sin(camera_yaw_rad))
	var up_v: Vector3 = Vector3(-sin(camera_yaw_rad), 0.0, -cos(camera_yaw_rad))
	var sx: float = vel3.dot(right_v)
	var sy: float = vel3.dot(up_v)
	var octant: int = posmod(roundi(atan2(sy, sx) / (PI * 0.25)), 8)
	_facing_dir = ALL_DIRS[octant]
	_sync_hand_socket()


func _update_visual_state(moving: bool, delta: float) -> void:
	if _is_sitting and _has_sit_sprites and _sit_sprite != null:
		if _idle_sprite != null:
			_idle_sprite.visible = false
		if _walk_sprite != null:
			_walk_sprite.visible = false
		_sit_sprite.visible = true
		var s_anim: String = "sit_" + _facing_dir
		if _sit_sprite.sprite_frames.has_animation(s_anim) and _sit_sprite.animation != s_anim:
			_sit_sprite.play(s_anim)
		_visual_root.position.y = 0.0
		return
	elif _sit_sprite != null:
		_sit_sprite.visible = false

	if moving and _has_walk_strips and _walk_sprite != null:
		if _idle_sprite != null:
			_idle_sprite.visible = false
		_walk_sprite.visible = true
		var w_anim: String = "walk_" + _facing_dir
		if _walk_sprite.sprite_frames.has_animation(w_anim):
			if _walk_sprite.animation != w_anim or not _walk_sprite.is_playing():
				_walk_sprite.play(w_anim)
		_visual_root.position.y = 0.0
		return

	if _walk_sprite != null:
		_walk_sprite.visible = false
	if _idle_sprite != null:
		_idle_sprite.visible = true
		var i_anim: String = "idle_" + _facing_dir
		if _idle_sprite.sprite_frames.has_animation(i_anim) and _idle_sprite.animation != i_anim:
			_idle_sprite.play(i_anim)
		if moving:
			# Subtle, natural stroll bounce when walk strips aren't supplied yet.
			_walk_bob_time += delta * 9.5
			_visual_root.position.y = absf(sin(_walk_bob_time)) * 0.065
		else:
			_walk_bob_time = 0.0
			_visual_root.position.y = -0.22 if _is_sitting else 0.0


func _build_visuals() -> void:
	var idle_dir: String = _sprite_dir + "idle/"
	if ResourceLoader.exists(idle_dir + "idle_down.png"):
		_idle_sprite = _make_sprite(_char_height_m / IDLE_CHAR_PX)
		var isf: SpriteFrames = SpriteFrames.new()
		isf.remove_animation("default")
		for dir_name: String in ALL_DIRS:
			var p: String = idle_dir + "idle_" + dir_name + ".png"
			if ResourceLoader.exists(p):
				var anim_name: String = "idle_" + dir_name
				isf.add_animation(anim_name)
				isf.set_animation_loop(anim_name, false)
				isf.set_animation_speed(anim_name, 1.0)
				isf.add_frame(anim_name, load(p))
		_idle_sprite.sprite_frames = isf
		_idle_sprite.offset = Vector2(0.0, IDLE_FRAME_H * 0.5 - IDLE_FEET_MARGIN_PX)
		_visual_root.add_child(_idle_sprite)
		_idle_sprite.play("idle_down")

	var walk_dir: String = _sprite_dir + "walk/"
	if ResourceLoader.exists(walk_dir + "walk_down.png"):
		_has_walk_strips = true
		_walk_sprite = _make_sprite(_char_height_m / IDLE_CHAR_PX)
		_walk_sprite.sprite_frames = _build_walk_frames(walk_dir)
		_walk_sprite.offset = Vector2(0.0, IDLE_FRAME_H * 0.5 - IDLE_FEET_MARGIN_PX)
		_walk_sprite.visible = false
		_visual_root.add_child(_walk_sprite)

	var sit_dir: String = _sprite_dir + "sit/"
	if ResourceLoader.exists(sit_dir + "sit_down.png"):
		_has_sit_sprites = true
		_sit_sprite = _make_sprite(_sit_height_m / SIT_CHAR_PX)
		var ssf: SpriteFrames = SpriteFrames.new()
		ssf.remove_animation("default")
		for dir_name: String in ALL_DIRS:
			var sp: String = sit_dir + "sit_" + dir_name + ".png"
			if ResourceLoader.exists(sp):
				var sanim: String = "sit_" + dir_name
				ssf.add_animation(sanim)
				ssf.set_animation_loop(sanim, false)
				ssf.set_animation_speed(sanim, 1.0)
				ssf.add_frame(sanim, load(sp))
		_sit_sprite.sprite_frames = ssf
		_sit_sprite.offset = Vector2(0.0, SIT_FRAME_H * 0.5 - SIT_FEET_MARGIN_PX)
		_sit_sprite.visible = false
		_visual_root.add_child(_sit_sprite)

	_hand_item_sprite = Sprite3D.new()
	_hand_item_sprite.name = "HandItemSocket"
	_hand_item_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_hand_item_sprite.shaded = false
	_hand_item_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_hand_item_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand_item_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_item_sprite.layers = 2
	_hand_item_sprite.visible = false
	_visual_root.add_child(_hand_item_sprite)

	_build_contact_shadow()


func _build_speech_bubble() -> void:
	_bubble_root = Node3D.new()
	_bubble_root.name = "SpeechBubble"
	_bubble_root.position = Vector3(0.0, _char_height_m + 0.42, 0.0)
	_bubble_root.visible = false
	add_child(_bubble_root)

	_bubble_label = Label3D.new()
	_bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble_label.no_depth_test = true
	_bubble_label.render_priority = 12
	_bubble_label.pixel_size = 0.0042
	_bubble_label.font_size = 38
	_bubble_label.outline_size = 10
	_bubble_label.outline_modulate = Color(0.05, 0.10, 0.16, 0.92)
	_bubble_label.modulate = Color("#FFFDF7")
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble_label.line_spacing = 4.0
	_bubble_root.add_child(_bubble_label)


func show_speech_bubble(zh: String, py: String = "", duration: float = 3.8) -> void:
	if _bubble_root == null or _bubble_label == null:
		return
	_bubble_label.text = "%s\n%s" % [zh, py] if not py.is_empty() else zh
	_bubble_root.position.y = (_sit_height_m + 0.36) if _is_sitting else (_char_height_m + 0.42)
	_bubble_root.visible = true
	_bubble_root.scale = Vector3.ONE * 0.75
	var tw: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bubble_root, "scale", Vector3.ONE, 0.24)
	_bubble_timer = duration


func _hide_bubble() -> void:
	if _bubble_root != null:
		_bubble_root.visible = false
	_bubble_timer = 0.0


func _show_bubble_key(key: String, duration: float = 3.8) -> void:
	var bubbles: Dictionary = npc_data.get("bubbles", {})
	var entry: Variant = bubbles.get(key, null)
	if entry is Dictionary:
		show_speech_bubble(str(entry.get("zh", "")), str(entry.get("py", "")), duration)


func _show_next_sitting_bubble() -> void:
	var bubbles: Dictionary = npc_data.get("bubbles", {})
	var arr: Variant = bubbles.get("sitting", [])
	if arr is Array and not arr.is_empty():
		var item: Dictionary = arr[_sit_bubble_idx % arr.size()]
		_sit_bubble_idx += 1
		show_speech_bubble(str(item.get("zh", "")), str(item.get("py", "")), 4.2)


func _make_sprite(px_size: float) -> AnimatedSprite3D:
	var s: AnimatedSprite3D = AnimatedSprite3D.new()
	s.pixel_size = px_size
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.centered = true
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.layers = 2
	return s


func _build_walk_frames(walk_dir: String) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")
	for dir_name: String in ALL_DIRS:
		var strip_path: String = walk_dir + "walk_" + dir_name + ".png"
		if not ResourceLoader.exists(strip_path):
			continue
		var tex: Texture2D = load(strip_path)
		var fw: float = float(tex.get_width()) / float(WALK_STRIP_COLS)
		var fh: float = float(tex.get_height())
		var walk_anim: String = "walk_" + dir_name
		sf.add_animation(walk_anim)
		sf.set_animation_loop(walk_anim, true)
		sf.set_animation_speed(walk_anim, WALK_FPS)
		for c: int in range(WALK_STRIP_COLS):
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(floorf(float(c) * fw), 0.0, floorf(fw), fh)
			sf.add_frame(walk_anim, at)
	return sf


func _build_contact_shadow() -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.50))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 128
	gtex.height = 128

	_shadow = Decal.new()
	_shadow.texture_albedo = gtex
	_shadow.size = Vector3(0.86, 0.6, 0.64)
	_shadow.position = Vector3(0.0, 0.25, 0.0)
	_shadow.upper_fade = 0.2
	_shadow.lower_fade = 0.2
	_shadow.cull_mask = 1
	add_child(_shadow)
