extends CharacterBody3D
## 2.5D billboarded barista NPC placed behind the Sip & Stroll café counter.
## Solid collision prevents the player from walking through her.
## Uses barista_idle_down.png immediately and auto-enables 8-way walking once
## transparent 1x4 strips are added under res://assets/sprites/barista/walk/.

signal coffee_passed(drink_type: String)

const CafeQueue = preload("res://scripts/cafe_queue.gd")

const IDLE_DOWN_TEX: String = "res://assets/sprites/barista/barista_idle_down.png"
const IDLE_DIR_PATH: String = "res://assets/sprites/barista/idle/"
const WALK_DIR_PATH: String = "res://assets/sprites/barista/walk/"
const PORTRAIT_PATH: String = "res://assets/portraits/barista_portrait.png"

const ALL_DIRS: Array[String] = [
	"right", "up_right", "up", "up_left",
	"left", "down_left", "down", "down_right",
]
const WALK_STRIP_COLS: int = 4
const WALK_FPS: float = 6.0

const CHAR_HEIGHT_M: float = 1.66
## Measured from barista_idle_down.png: 768 x 1024, y_range = 65..973 (h = 909), bottom margin = 51.
const IDLE_FRAME_H: float = 1024.0
const IDLE_CHAR_PX: float = 909.0
const IDLE_FEET_MARGIN_PX: float = 51.0

## Standard normalized walk strip dimensions (matches player_sprite_rig.gd).
const WALK_STRIP_FRAME_H: float = 768.0
const WALK_STRIP_CHAR_PX: float = 690.0
const WALK_STRIP_FEET_MARGIN_PX: float = 24.0

var floor_idx: int = 0
var patrol_points_xz: Array[Vector2] = []
var patrol_speed: float = 1.25
var camera_yaw_rad: float = deg_to_rad(45.0)

var _collision_shape: CollisionShape3D = null
var _visual_root: Node3D = null
var _idle_sprite: AnimatedSprite3D = null
var _walk_sprite: AnimatedSprite3D = null
var _shadow: Decal = null
var _has_walk_strips: bool = false
var _has_multi_idle: bool = false
var _facing_dir: String = "down"
var _world_facing_xz: Vector2 = Vector2(0.0, 1.0) # faces South (+Z) toward customers
var _patrol_idx: int = 0
var _wait_timer: float = 2.0
var _is_serving: bool = false
var _active_cup: Node3D = null
var _queue: CafeQueue = null
var _queue_poll_timer: float = 0.0


func _ready() -> void:
	collision_layer = 1 # Solid against SimPlayer3D (collision_mask = 1)
	collision_mask = 1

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
	visibility_changed.connect(_sync_collision_enabled)
	_sync_collision_enabled()


func _sync_collision_enabled() -> void:
	if _collision_shape != null:
		_collision_shape.disabled = not is_visible_in_tree()


func is_serving() -> bool:
	return _is_serving


func attach_queue(q: CafeQueue) -> void:
	_queue = q
	if _queue != null and not _queue.front_ready.is_connected(_on_queue_front_ready):
		_queue.front_ready.connect(_on_queue_front_ready)


func _on_queue_front_ready(_entry: Dictionary) -> void:
	try_serve_next()


## Checks slot 0 of the attached CafeQueue and serves them if ready and barista is free.
func try_serve_next() -> bool:
	if _is_serving or _queue == null or _queue.is_empty():
		return false
	var front: Dictionary = _queue.peek_front()
	var actor: Node3D = front.get("actor", null)
	if actor == null or not is_instance_valid(actor):
		_queue.dequeue_front()
		return false
	# Wait until the customer has actually walked close to counter slot 0.
	var front_xz: Vector2 = _queue.get_slot_pos_xz(0)
	var actor_xz: Vector2 = Vector2(actor.global_position.x, actor.global_position.z)
	if actor_xz.distance_to(front_xz) > 0.9:
		return false

	var drink_type: String = str(front.get("drink_type", "coffee"))
	var on_served: Callable = front.get("on_served", Callable())
	play_make_and_pass_coffee(actor.global_position, drink_type, func() -> void:
		if on_served.is_valid():
			on_served.call()
		if _queue != null:
			_queue.dequeue_front()
		call_deferred("try_serve_next")
	)
	return true


func _build_visuals() -> void:
	if ResourceLoader.exists(IDLE_DIR_PATH + "idle_down.png") and ResourceLoader.exists(IDLE_DIR_PATH + "idle_up.png"):
		_has_multi_idle = true
		_idle_sprite = _make_sprite(CHAR_HEIGHT_M / WALK_STRIP_CHAR_PX)
		var isf: SpriteFrames = SpriteFrames.new()
		isf.remove_animation("default")
		for dir_name: String in ALL_DIRS:
			var p: String = IDLE_DIR_PATH + "idle_" + dir_name + ".png"
			if ResourceLoader.exists(p):
				var anim_name: String = "idle_" + dir_name
				isf.add_animation(anim_name)
				isf.set_animation_loop(anim_name, false)
				isf.set_animation_speed(anim_name, 1.0)
				isf.add_frame(anim_name, load(p))
		_idle_sprite.sprite_frames = isf
		_idle_sprite.offset = Vector2(0.0, WALK_STRIP_FRAME_H * 0.5 - WALK_STRIP_FEET_MARGIN_PX)
		_visual_root.add_child(_idle_sprite)
		_idle_sprite.play("idle_down")
	elif ResourceLoader.exists(IDLE_DOWN_TEX):
		_idle_sprite = _make_sprite(CHAR_HEIGHT_M / IDLE_CHAR_PX)
		var isf2: SpriteFrames = SpriteFrames.new()
		isf2.remove_animation("default")
		isf2.add_animation("idle_down")
		isf2.set_animation_loop("idle_down", false)
		isf2.set_animation_speed("idle_down", 1.0)
		isf2.add_frame("idle_down", load(IDLE_DOWN_TEX))
		_idle_sprite.sprite_frames = isf2
		_idle_sprite.offset = Vector2(0.0, IDLE_FRAME_H * 0.5 - IDLE_FEET_MARGIN_PX)
		_visual_root.add_child(_idle_sprite)
		_idle_sprite.play("idle_down")

	if ResourceLoader.exists(WALK_DIR_PATH + "walk_down.png"):
		_has_walk_strips = true
		_walk_sprite = _make_sprite(CHAR_HEIGHT_M / WALK_STRIP_CHAR_PX)
		_walk_sprite.sprite_frames = _build_walk_frames()
		_walk_sprite.offset = Vector2(0.0, WALK_STRIP_FRAME_H * 0.5 - WALK_STRIP_FEET_MARGIN_PX)
		_walk_sprite.visible = false
		_visual_root.add_child(_walk_sprite)

	_build_contact_shadow()


## Smooth animation: barista crafts a steaming takeaway cup, then slides/passes it across the counter.
func play_make_and_pass_coffee(target_world_pos: Vector3, drink_type: String = "coffee", on_passed: Callable = Callable()) -> void:
	if _is_serving:
		if on_passed.is_valid():
			on_passed.call()
		return
	_is_serving = true
	_world_facing_xz = Vector2(0.0, 1.0)
	_update_facing_from_camera()
	_show_idle()

	if _active_cup != null and is_instance_valid(_active_cup):
		_active_cup.queue_free()

	var cup: Node3D = _build_takeaway_cup(drink_type)
	cup.position = Vector3(0.0, 0.92, 0.25)
	cup.scale = Vector3.ONE * 0.05
	add_child(cup)
	_active_cup = cup

	var local_target: Vector3 = to_local(target_world_pos)
	local_target.y = 1.02

	var steam_puffs: Array[MeshInstance3D] = _add_steam_puffs(cup)
	var tw: Tween = create_tween()

	# Stage 1: Barista preps the drink (gentle rhythmic craft motion + cup appears & warms up).
	tw.tween_property(cup, "scale", Vector3.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_visual_root, "scale", Vector3(1.03, 0.97, 1.0), 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_visual_root, "scale", Vector3(0.99, 1.02, 1.0), 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_visual_root, "scale", Vector3(1.02, 0.98, 1.0), 0.20).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_visual_root, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_SINE)

	# Rise steam puffs while preparing.
	for i: int in range(steam_puffs.size()):
		var puff: MeshInstance3D = steam_puffs[i]
		var ptw: Tween = create_tween()
		ptw.tween_interval(0.18 + float(i) * 0.14)
		ptw.tween_property(puff, "position:y", 0.50, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ptw.parallel().tween_property(puff, "scale", Vector3.ONE * 1.4, 0.55)
		ptw.parallel().tween_property(puff.material_override, "albedo_color:a", 0.0, 0.55)

	# Stage 2: Pass the cup cleanly forward across the counter toward the recipient.
	tw.tween_interval(0.18)
	tw.tween_property(cup, "position", local_target * 0.55 + Vector3(0.0, 1.24, 0.0), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cup, "position", local_target, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(cup, "scale", Vector3.ONE * 0.72, 0.24)
	tw.tween_callback(func() -> void:
		if _active_cup != null and is_instance_valid(_active_cup):
			_active_cup.queue_free()
			_active_cup = null
		_is_serving = false
		coffee_passed.emit(drink_type)
		if on_passed.is_valid():
			on_passed.call()
	)


func _build_takeaway_cup(drink_type: String) -> Node3D:
	var cup_root: Node3D = Node3D.new()
	var body_mat: StandardMaterial3D = StandardMaterial3D.new()
	body_mat.albedo_color = Color("#F8FAFC") if drink_type == "coffee" else Color("#FEF3C7")
	body_mat.roughness = 0.55

	var sleeve_mat: StandardMaterial3D = StandardMaterial3D.new()
	sleeve_mat.albedo_color = Color("#A47148") if drink_type == "coffee" else Color("#EC4899")
	sleeve_mat.roughness = 0.85

	var lid_mat: StandardMaterial3D = StandardMaterial3D.new()
	lid_mat.albedo_color = Color("#1F2937")
	lid_mat.roughness = 0.40

	var body: MeshInstance3D = MeshInstance3D.new()
	var bm: CylinderMesh = CylinderMesh.new()
	bm.top_radius = 0.085
	bm.bottom_radius = 0.062
	bm.height = 0.20
	body.mesh = bm
	body.material_override = body_mat
	cup_root.add_child(body)

	var sleeve: MeshInstance3D = MeshInstance3D.new()
	var sm: CylinderMesh = CylinderMesh.new()
	sm.top_radius = 0.081
	sm.bottom_radius = 0.072
	sm.height = 0.085
	sleeve.mesh = sm
	sleeve.material_override = sleeve_mat
	sleeve.position = Vector3(0.0, -0.01, 0.0)
	cup_root.add_child(sleeve)

	var lid: MeshInstance3D = MeshInstance3D.new()
	var lm: CylinderMesh = CylinderMesh.new()
	lm.top_radius = 0.092
	lm.bottom_radius = 0.092
	lm.height = 0.035
	lid.mesh = lm
	lid.material_override = lid_mat
	lid.position = Vector3(0.0, 0.11, 0.0)
	cup_root.add_child(lid)

	return cup_root


func _add_steam_puffs(parent: Node3D) -> Array[MeshInstance3D]:
	var puffs: Array[MeshInstance3D] = []
	for i: int in range(3):
		var p: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.055
		sph.height = 0.11
		p.mesh = sph
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 1.0, 1.0, 0.72)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p.material_override = mat
		p.position = Vector3((float(i) - 1.0) * 0.05, 0.16, 0.0)
		parent.add_child(p)
		puffs.append(p)
	return puffs


func _update_facing_from_camera() -> void:
	var vel3: Vector3 = Vector3(_world_facing_xz.x, 0.0, _world_facing_xz.y)
	var right_v: Vector3 = Vector3(cos(camera_yaw_rad), 0.0, -sin(camera_yaw_rad))
	var up_v: Vector3 = Vector3(-sin(camera_yaw_rad), 0.0, -cos(camera_yaw_rad))
	var sx: float = vel3.dot(right_v)
	var sy: float = vel3.dot(up_v)
	var octant: int = posmod(roundi(atan2(sy, sx) / (PI * 0.25)), 8)
	_facing_dir = ALL_DIRS[octant]


func _physics_process(delta: float) -> void:
	if not visible:
		return

	_update_facing_from_camera()

	if not _is_serving and _queue != null and not _queue.is_empty():
		_queue_poll_timer -= delta
		if _queue_poll_timer <= 0.0:
			_queue_poll_timer = 0.25
			if try_serve_next():
				return

	if _is_serving or not _has_walk_strips or patrol_points_xz.size() < 2:
		_show_idle()
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		_show_idle()
		return

	var target: Vector2 = patrol_points_xz[_patrol_idx]
	var cur: Vector2 = Vector2(position.x, position.z)
	var delta_xz: Vector2 = target - cur
	var dist: float = delta_xz.length()
	if dist <= 0.08:
		_patrol_idx = (_patrol_idx + 1) % patrol_points_xz.size()
		_wait_timer = 2.6
		velocity = Vector3.ZERO
		_show_idle()
		return

	var dir2: Vector2 = delta_xz / dist
	velocity = Vector3(dir2.x, 0.0, dir2.y) * patrol_speed
	move_and_slide()

	var vel3: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if vel3.length() < 0.1:
		_show_idle()
		return

	_world_facing_xz = Vector2(velocity.x, velocity.z).normalized()
	_update_facing_from_camera()

	if _idle_sprite != null:
		_idle_sprite.visible = false
	_walk_sprite.visible = true
	var anim: String = "walk_" + _facing_dir
	if _walk_sprite.sprite_frames.has_animation(anim):
		if _walk_sprite.animation != anim or not _walk_sprite.is_playing():
			_walk_sprite.play(anim)


func _show_idle() -> void:
	if _has_multi_idle and _idle_sprite != null:
		var anim_m: String = "idle_" + _facing_dir
		if _idle_sprite.sprite_frames.has_animation(anim_m):
			_idle_sprite.visible = true
			if _walk_sprite != null:
				_walk_sprite.visible = false
			if _idle_sprite.animation != anim_m:
				_idle_sprite.play(anim_m)
			return
	if _facing_dir == "down" and _idle_sprite != null:
		_idle_sprite.visible = true
		if _walk_sprite != null:
			_walk_sprite.visible = false
		return
	if _walk_sprite != null:
		var anim: String = "idle_" + _facing_dir
		if _walk_sprite.sprite_frames.has_animation(anim):
			if _idle_sprite != null:
				_idle_sprite.visible = false
			_walk_sprite.visible = true
			if _walk_sprite.animation != anim:
				_walk_sprite.play(anim)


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


func _build_walk_frames() -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")
	for dir_name: String in ALL_DIRS:
		var strip_path: String = WALK_DIR_PATH + "walk_" + dir_name + ".png"
		if not ResourceLoader.exists(strip_path):
			continue
		var tex: Texture2D = load(strip_path)
		var fw: float = float(tex.get_width()) / float(WALK_STRIP_COLS)
		var fh: float = float(tex.get_height())

		var walk_anim: String = "walk_" + dir_name
		sf.add_animation(walk_anim)
		sf.set_animation_loop(walk_anim, true)
		sf.set_animation_speed(walk_anim, WALK_FPS)

		var idle_anim: String = "idle_" + dir_name
		sf.add_animation(idle_anim)
		sf.set_animation_loop(idle_anim, false)
		sf.set_animation_speed(idle_anim, 1.0)

		for c: int in range(WALK_STRIP_COLS):
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(floorf(float(c) * fw), 0.0, floorf(fw), fh)
			sf.add_frame(walk_anim, at)
			if c == 1:
				sf.add_frame(idle_anim, at)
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
	_shadow.size = Vector3(0.88, 0.6, 0.65)
	_shadow.position = Vector3(0.0, 0.25, 0.0)
	_shadow.upper_fade = 0.2
	_shadow.lower_fade = 0.2
	_shadow.cull_mask = 1
	add_child(_shadow)
