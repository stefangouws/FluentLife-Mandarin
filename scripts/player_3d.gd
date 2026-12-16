extends CharacterBody3D

const Materials3D = preload("res://scripts/materials_3d.gd")
const PlayerSpriteRig = preload("res://scripts/player_sprite_rig.gd")

## Dialogue portrait used by the bottom-third DialoguePanel for this character.
const PORTRAIT_PATH: String = "res://assets/portraits/main_portrait.png"

const HERO_IDLE_PATH: String = "res://assets/models/hero_idle.glb"
const HERO_WALK_PATH: String = "res://assets/models/hero_walk.glb"
const HERO_MODEL_SCALE: float = 1.9
const HERO_FOOT_OFFSET_Y: float = 0.86

const MOVE_SPEED: float = 4.6
const FLOOR_HEIGHT: float = 3.0

var is_active: bool = false
var current_floor: int = 0
var camera_yaw_rad: float = deg_to_rad(45.0)

var skin_color: Color = Color("#F5C8A8")
var hair_color: Color = Color("#4A3327")
var jacket_color: Color = Color("#C59648")
var hoodie_color: Color = Color("#EAE3D2")
var tee_color: Color = Color("#1E293B")
var pants_color: Color = Color("#5B6647")
var held_item: String = ""

var _rig_root: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _torso: Node3D
var _head: Node3D
var _held_root: Node3D
var _plumbob: MeshInstance3D
var _collision_shape: CollisionShape3D
var _anim_player: AnimationPlayer = null
var _using_glb_rig: bool = false
var _using_sprite_rig: bool = false
var _sprite_rig: PlayerSpriteRig = null
var _current_anim: String = ""

var _anim_time: float = 0.0
var _interact_timer: float = 0.0
var _is_sitting: bool = false
var _walk_target: Vector3 = Vector3.ZERO
var _has_walk_target: bool = false
var _walk_callback: Callable = Callable()


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	_collision_shape = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.65
	_collision_shape.shape = cap
	_collision_shape.position = Vector3(0.0, 0.85, 0.0)
	add_child(_collision_shape)

	_build_humanoid_rig()
	_build_plumbob()
	set_active(false)


func _build_humanoid_rig() -> void:
	_rig_root = Node3D.new()
	add_child(_rig_root)

	# Preferred: 2.5D 8-way billboard sprite rig (falls back to GLB, then procedural).
	var rig: PlayerSpriteRig = PlayerSpriteRig.new()
	if rig.is_available():
		rig.name = "SpriteRig"
		add_child(rig) # child of the body (not _rig_root) so it never rotates / sit-drops
		rig.build()
		_sprite_rig = rig
		_using_sprite_rig = true
		_held_root = Node3D.new()
		_held_root.position = Vector3(0.0, 0.95, 0.0)
		_rig_root.add_child(_held_root)
		return
	rig.free()

	if ResourceLoader.exists(HERO_IDLE_PATH):
		var idle_scene: PackedScene = load(HERO_IDLE_PATH)
		if idle_scene != null:
			var model: Node3D = idle_scene.instantiate() as Node3D
			if model != null:
				model.scale = Vector3.ONE * HERO_MODEL_SCALE
				model.position = Vector3(0.0, HERO_FOOT_OFFSET_Y, 0.0)
				_rig_root.add_child(model)
				_setup_glb_animations(model)
				_using_glb_rig = true
				_held_root = Node3D.new()
				_held_root.position = Vector3(0.0, 0.96, 0.34)
				_rig_root.add_child(_held_root)
				return

	var skin_mat: StandardMaterial3D = Materials3D.get_material("matte", skin_color)
	var hair_mat: StandardMaterial3D = Materials3D.get_material("matte", hair_color)
	var jacket_mat: StandardMaterial3D = Materials3D.get_material("fabric", jacket_color)
	var hoodie_mat: StandardMaterial3D = Materials3D.get_material("fabric", hoodie_color)
	var tee_mat: StandardMaterial3D = Materials3D.get_material("fabric", tee_color)
	var pants_mat: StandardMaterial3D = Materials3D.get_material("fabric", pants_color)
	var cuff_mat: StandardMaterial3D = Materials3D.get_material("fabric", pants_color.darkened(0.14))
	var sneaker_mat: StandardMaterial3D = Materials3D.get_material("matte", Color("#EAE3D5"))
	var sole_mat: StandardMaterial3D = Materials3D.get_material("matte", Color("#B38B59"))
	var btn_mat: StandardMaterial3D = Materials3D.get_material("steel", Color("#94A3B8"))

	# Tapered Olive Trousers + Rolled Cuffs + Cream Sneakers with Tan Soles
	for side_idx: int in range(2):
		var sx: float = -0.105 if side_idx == 0 else 0.105
		var leg: Node3D = Node3D.new()
		leg.position = Vector3(sx, 0.76, 0.0)
		_rig_root.add_child(leg)
		_add_cyl(leg, 0.088, 0.070, 0.56, Vector3(0.0, -0.28, 0.0), pants_mat)
		_add_cyl(leg, 0.076, 0.076, 0.07, Vector3(0.0, -0.57, 0.0), cuff_mat)
		_add_cyl(leg, 0.048, 0.048, 0.08, Vector3(0.0, -0.63, 0.0), skin_mat)
		# Sneaker upper + rubber sole
		_add_box(leg, Vector3(0.125, 0.075, 0.23), Vector3(0.0, -0.685, 0.04), sneaker_mat)
		_add_box(leg, Vector3(0.132, 0.032, 0.24), Vector3(0.0, -0.735, 0.04), sole_mat)
		if side_idx == 0:
			_leg_l = leg
		else:
			_leg_r = leg

	# Layered Torso: Dark Navy Tee + Cream Hoodie Collar/Hood + Mustard Corduroy Jacket
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 1.04, 0.0)
	_rig_root.add_child(_torso)
	_add_box(_torso, Vector3(0.32, 0.52, 0.21), Vector3(0.0, 0.0, 0.0), tee_mat)
	# Open corduroy jacket left/right panels + back + lapels + chest pockets
	_add_box(_torso, Vector3(0.13, 0.50, 0.235), Vector3(-0.125, 0.01, 0.0), jacket_mat)
	_add_box(_torso, Vector3(0.13, 0.50, 0.235), Vector3(0.125, 0.01, 0.0), jacket_mat)
	_add_box(_torso, Vector3(0.38, 0.50, 0.11), Vector3(0.0, 0.01, -0.065), jacket_mat)
	_add_box(_torso, Vector3(0.10, 0.10, 0.025), Vector3(-0.125, 0.12, 0.12), jacket_mat)
	_add_box(_torso, Vector3(0.10, 0.10, 0.025), Vector3(0.125, 0.12, 0.12), jacket_mat)
	_add_sphere(_torso, 0.014, Vector3(-0.08, 0.16, 0.125), btn_mat)
	_add_sphere(_torso, 0.014, Vector3(-0.08, 0.04, 0.125), btn_mat)
	_add_sphere(_torso, 0.014, Vector3(-0.08, -0.08, 0.125), btn_mat)
	# Cream hoodie collar & back hood + drawstrings
	_add_cyl(_torso, 0.145, 0.155, 0.10, Vector3(0.0, 0.27, -0.03), hoodie_mat)
	_add_box(_torso, Vector3(0.24, 0.10, 0.12), Vector3(0.0, 0.24, -0.10), hoodie_mat)
	_add_cyl(_torso, 0.011, 0.011, 0.16, Vector3(-0.04, 0.17, 0.115), hoodie_mat)
	_add_cyl(_torso, 0.011, 0.011, 0.16, Vector3(0.04, 0.17, 0.115), hoodie_mat)

	# Corduroy Sleeves + Cuffs + Hands
	for arm_idx: int in range(2):
		var ax: float = -0.24 if arm_idx == 0 else 0.24
		var arm: Node3D = Node3D.new()
		arm.position = Vector3(ax, 1.24, 0.0)
		_rig_root.add_child(arm)
		_add_cyl(arm, 0.064, 0.055, 0.40, Vector3(0.0, -0.20, 0.0), jacket_mat)
		_add_cyl(arm, 0.058, 0.058, 0.06, Vector3(0.0, -0.40, 0.0), jacket_mat)
		_add_sphere(arm, 0.054, Vector3(0.0, -0.46, 0.0), skin_mat, Vector3(0.95, 1.1, 0.95))
		if arm_idx == 0:
			_arm_l = arm
		else:
			_arm_r = arm

	# Sculpted Head, Neck, Expressive Face & Wavy Brown Hair
	_head = Node3D.new()
	_head.position = Vector3(0.0, 1.49, 0.0)
	_rig_root.add_child(_head)
	_add_cyl(_head, 0.065, 0.070, 0.12, Vector3(0.0, -0.14, 0.0), skin_mat)
	_add_sphere(_head, 0.165, Vector3(0.0, 0.0, 0.0), skin_mat, Vector3(0.95, 1.05, 0.98))
	# Ears & soft nose
	_add_sphere(_head, 0.034, Vector3(-0.155, -0.01, -0.01), skin_mat, Vector3(0.6, 1.0, 0.8))
	_add_sphere(_head, 0.034, Vector3(0.155, -0.01, -0.01), skin_mat, Vector3(0.6, 1.0, 0.8))
	_add_sphere(_head, 0.025, Vector3(0.0, -0.02, 0.162), skin_mat)
	# Expressive eyes (sclera + dark brown iris + eyebrows)
	var sclera: StandardMaterial3D = Materials3D.get_material("ceramic", Color.WHITE)
	var iris: StandardMaterial3D = Materials3D.get_material("matte", Color("#2C1A10"))
	for ex: float in [-0.056, 0.056]:
		_add_sphere(_head, 0.029, Vector3(ex, 0.015, 0.142), sclera, Vector3(1.1, 1.0, 0.6))
		_add_sphere(_head, 0.020, Vector3(ex, 0.015, 0.153), iris)
		_add_box(_head, Vector3(0.055, 0.014, 0.015), Vector3(ex, 0.055, 0.148), hair_mat)
	# Gentle smile
	_add_box(_head, Vector3(0.055, 0.010, 0.015), Vector3(0.0, -0.065, 0.150), Materials3D.get_material("matte", Color("#B96B59")))

	# Sculpted Wavy Hair Locks
	_add_sphere(_head, 0.178, Vector3(0.0, 0.05, -0.025), hair_mat, Vector3(1.02, 0.92, 1.02))
	_add_sphere(_head, 0.095, Vector3(-0.08, 0.14, 0.06), hair_mat, Vector3(1.1, 0.75, 1.1))
	_add_sphere(_head, 0.095, Vector3(0.07, 0.15, 0.05), hair_mat, Vector3(1.1, 0.78, 1.1))
	_add_sphere(_head, 0.075, Vector3(0.0, 0.16, 0.09), hair_mat, Vector3(1.2, 0.65, 1.0))
	_add_sphere(_head, 0.070, Vector3(-0.13, 0.05, 0.03), hair_mat, Vector3(0.75, 1.1, 0.9))
	_add_sphere(_head, 0.070, Vector3(0.13, 0.05, 0.03), hair_mat, Vector3(0.75, 1.1, 0.9))

	_held_root = Node3D.new()
	_held_root.position = Vector3(0.0, 0.96, 0.30)
	_rig_root.add_child(_held_root)


func _setup_glb_animations(model: Node3D) -> void:
	_anim_player = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if _anim_player == null:
		return
	var lib: AnimationLibrary = AnimationLibrary.new()
	var idle_src: String = "ArmatureAction" if _anim_player.has_animation("ArmatureAction") else ""
	if idle_src.is_empty() and not _anim_player.get_animation_list().is_empty():
		idle_src = _anim_player.get_animation_list()[0]
	if not idle_src.is_empty():
		var idle_anim: Animation = _anim_player.get_animation(idle_src).duplicate() as Animation
		idle_anim.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation("idle", idle_anim)

	if ResourceLoader.exists(HERO_WALK_PATH):
		var walk_scene: PackedScene = load(HERO_WALK_PATH)
		if walk_scene != null:
			var walk_inst: Node = walk_scene.instantiate()
			var walk_ap: AnimationPlayer = walk_inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
			if walk_ap != null and not walk_ap.get_animation_list().is_empty():
				var wname: String = "ArmatureAction" if walk_ap.has_animation("ArmatureAction") else walk_ap.get_animation_list()[0]
				var walk_anim: Animation = walk_ap.get_animation(wname).duplicate() as Animation
				walk_anim.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation("walk", walk_anim)
			walk_inst.queue_free()

	for existing_lib: StringName in _anim_player.get_animation_library_list():
		_anim_player.remove_animation_library(existing_lib)
	_anim_player.add_animation_library("", lib)
	if _anim_player.has_animation("idle"):
		_anim_player.play("idle")
		_current_anim = "idle"


func _build_plumbob() -> void:
	_plumbob = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.22, 0.32, 0.22)
	_plumbob.mesh = prism
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#39D353")
	pmat.emission_enabled = true
	pmat.emission = Color("#39D353")
	pmat.emission_energy_multiplier = 0.85
	_plumbob.material_override = pmat
	_plumbob.position = Vector3(0.0, 2.08, 0.0)
	add_child(_plumbob)


func _add_box(p: Node3D, sz: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = mat
	m.position = pos
	p.add_child(m)


func _add_cyl(p: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: StandardMaterial3D) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	m.mesh = c
	m.material_override = mat
	m.position = pos
	p.add_child(m)


func _add_sphere(p: Node3D, r: float, pos: Vector3, mat: StandardMaterial3D, sc: Vector3 = Vector3.ONE) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.material_override = mat
	m.position = pos
	m.scale = sc
	p.add_child(m)


func set_active(active: bool) -> void:
	is_active = active
	visible = active
	if _collision_shape != null:
		_collision_shape.disabled = not active or _is_sitting
	if not active:
		velocity = Vector3.ZERO
		_has_walk_target = false


func set_floor(floor_idx: int) -> void:
	current_floor = clampi(floor_idx, 0, 2)
	position.y = float(current_floor) * FLOOR_HEIGHT


func set_held_item(item_name: String) -> void:
	held_item = item_name
	for ch: Node in _held_root.get_children():
		ch.queue_free()
	if _using_sprite_rig:
		_sprite_rig.set_held_overlay(item_name)
		return
	match item_name:
		"uncooked_rice":
			_add_box(_held_root, Vector3(0.22, 0.26, 0.14), Vector3.ZERO, Materials3D.get_material("matte", Color("#FAF7F2")))
		"cooked_rice":
			_add_sphere(_held_root, 0.13, Vector3.ZERO, Materials3D.get_material("ceramic"))
		"coffee":
			_add_box(_held_root, Vector3(0.11, 0.18, 0.11), Vector3.ZERO, Materials3D.get_material("matte", Color("#1B3C87")))
		"milk_tea":
			_add_box(_held_root, Vector3(0.11, 0.18, 0.11), Vector3.ZERO, Materials3D.get_material("matte", Color("#FDE68A")))
		"snack":
			_add_box(_held_root, Vector3(0.12, 0.16, 0.12), Vector3.ZERO, Materials3D.get_material("matte", Color("#38BDF8")))


func _is_cup_item(item_name: String) -> bool:
	return item_name == "coffee" or item_name == "milk_tea"


## Plays the receive-coffee sprite sequence (if available) then sets the held item.
func receive_item(item_name: String, on_done: Callable = Callable()) -> void:
	if _using_sprite_rig and _is_cup_item(item_name):
		velocity = Vector3.ZERO
		_has_walk_target = false
		var cb: Callable = func() -> void:
			set_held_item(item_name)
			if on_done.is_valid():
				on_done.call()
		_sprite_rig.receive_finished.connect(cb, CONNECT_ONE_SHOT)
		_sprite_rig.play_receive_coffee()
	else:
		set_held_item(item_name)
		if on_done.is_valid():
			on_done.call()


func get_held_item() -> String:
	return held_item


func face_direction(dir_name: String) -> void:
	if _using_sprite_rig and _sprite_rig != null:
		_sprite_rig.set_facing_dir(dir_name, camera_yaw_rad)


func play_interact_anim() -> void:
	_interact_timer = 0.55


func set_sitting(sitting: bool, seat_world_pos: Vector3 = Vector3.ZERO, seat_yaw: float = 0.0) -> void:
	_is_sitting = sitting
	if _collision_shape != null:
		_collision_shape.disabled = not is_active or _is_sitting
	if sitting:
		_has_walk_target = false
		velocity = Vector3.ZERO
		global_position = seat_world_pos
		if _rig_root != null:
			_rig_root.rotation.y = seat_yaw
		if _using_sprite_rig and _sprite_rig != null:
			var seat_fwd_xz: Vector2 = Vector2(sin(seat_yaw), cos(seat_yaw)).normalized()
			_sprite_rig.set_world_facing(seat_fwd_xz, camera_yaw_rad, not held_item.is_empty(), true)


func is_sitting() -> bool:
	return _is_sitting


func walk_to(target_pos_xz: Vector2, on_arrived: Callable = Callable()) -> void:
	if _is_sitting:
		set_sitting(false)
	_walk_target = Vector3(target_pos_xz.x, position.y, target_pos_xz.y)
	_has_walk_target = true
	_walk_callback = on_arrived


func _physics_process(delta: float) -> void:
	if not is_active:
		return

	_anim_time += delta
	if _interact_timer > 0.0:
		_interact_timer = maxf(0.0, _interact_timer - delta)

	_plumbob.rotation.y = _anim_time * 1.4
	_plumbob.position.y = (1.82 if _is_sitting else 2.08) + sin(_anim_time * 3.5) * 0.06

	if _using_sprite_rig and _sprite_rig.is_receiving():
		velocity = Vector3.ZERO
		return

	var input_2d: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		input_2d.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		input_2d.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		input_2d.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		input_2d.y += 1.0

	if input_2d.length_squared() > 0.0:
		if _is_sitting:
			set_sitting(false)
		_has_walk_target = false
		input_2d = input_2d.normalized()
		var right_v: Vector3 = Vector3(cos(camera_yaw_rad), 0.0, -sin(camera_yaw_rad))
		var fwd_v: Vector3 = Vector3(-sin(camera_yaw_rad), 0.0, -cos(camera_yaw_rad))
		var move_dir: Vector3 = (right_v * input_2d.x - fwd_v * input_2d.y).normalized()
		velocity = move_dir * MOVE_SPEED
		_rig_root.rotation.y = lerp_angle(_rig_root.rotation.y, atan2(move_dir.x, move_dir.z), minf(1.0, 14.0 * delta))
	elif _has_walk_target:
		var delta_v: Vector3 = Vector3(_walk_target.x - position.x, 0.0, _walk_target.z - position.z)
		var dist: float = delta_v.length()
		if dist <= 0.25:
			_has_walk_target = false
			velocity = Vector3.ZERO
			if _walk_callback.is_valid():
				var cb: Callable = _walk_callback
				_walk_callback = Callable()
				cb.call()
		else:
			var move_dir: Vector3 = delta_v / dist
			velocity = move_dir * MOVE_SPEED
			_rig_root.rotation.y = lerp_angle(_rig_root.rotation.y, atan2(move_dir.x, move_dir.z), minf(1.0, 14.0 * delta))
	else:
		velocity = Vector3.ZERO

	if not _is_sitting:
		move_and_slide()
		position.y = float(current_floor) * FLOOR_HEIGHT

	var is_moving: bool = velocity.length_squared() > 0.2
	var sit_drop: float = (-0.34 if _using_glb_rig else -0.26) if _is_sitting else 0.0
	_rig_root.position.y = sit_drop

	if _using_sprite_rig:
		var use_raised_hand: bool = not held_item.is_empty()
		_sprite_rig.update_motion(velocity if not _is_sitting else Vector3.ZERO, camera_yaw_rad, use_raised_hand, _is_sitting)
		return

	if _using_glb_rig:
		if _anim_player != null:
			var target_anim: String = "walk" if (is_moving and not _is_sitting and _anim_player.has_animation("walk")) else "idle"
			if _current_anim != target_anim and _anim_player.has_animation(target_anim):
				_anim_player.play(target_anim, 0.18)
				_current_anim = target_anim
		return

	var stride: float = sin(_anim_time * 11.0) if is_moving else 0.0

	if _is_sitting:
		_leg_l.rotation.x = -1.30
		_leg_r.rotation.x = -1.30
	else:
		_leg_l.rotation.x = stride * 0.52
		_leg_r.rotation.x = -stride * 0.52

	if _interact_timer > 0.0:
		var reach: float = -1.1 - sin(_interact_timer * PI * 3.0) * 0.35
		_arm_l.rotation.x = reach
		_arm_r.rotation.x = reach
	elif not held_item.is_empty():
		_arm_l.rotation.x = -0.75
		_arm_r.rotation.x = -0.75
	else:
		_arm_l.rotation.x = -stride * 0.42
		_arm_r.rotation.x = stride * 0.42
