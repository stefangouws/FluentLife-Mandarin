extends Node3D
## Universal reusable 2.5D cutout / paper-doll rig for Fluent Life characters.
## Supports smooth 60 FPS idle breathing, casual walking, true bent-knee sitting,
## reaching/scooping (e.g. rice cooker), waving, and a universal HandAnchor
## for holding any item (coffee, water, milk tea, rice bowl, plate of food, rice bag).

const HELD_PROP_DIR: String = "res://assets/sprites/props_held/"

enum Pose { IDLE, WALK, SIT, REACH, SCOOP_RICE, WAVE }

const SORT_FAR_LEG: int = -3
const SORT_FAR_ARM: int = -2
const SORT_TORSO: int = 0
const SORT_HEAD: int = 1
const SORT_NEAR_LEG: int = 2
const SORT_HELD_ITEM: int = 3
const SORT_NEAR_ARM: int = 4

@export var char_height_m: float = 1.75

var _root: Node3D
var _hip_pivot: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _far_arm_pivot: Node3D
var _near_arm_pivot: Node3D
var _far_forearm_pivot: Node3D
var _near_forearm_pivot: Node3D
var _far_thigh_pivot: Node3D
var _far_calf_pivot: Node3D
var _near_thigh_pivot: Node3D
var _near_calf_pivot: Node3D
var _hand_anchor: Node3D
var _held_sprite: Sprite3D
var _shadow: Decal

var _current_pose: Pose = Pose.IDLE
var _held_item: String = ""
var _anim_time: float = 0.0
var _action_timer: float = 0.0
var _flip_h: bool = false
var _dir_name: String = "down"
var _part_sprites: Dictionary = {} # part_key -> Sprite3D


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _root != null:
		return
	_build_hierarchy()
	_build_contact_shadow()


func _build_hierarchy() -> void:
	_root = Node3D.new()
	_root.name = "RigBillboard"
	add_child(_root)

	# Hip sits ~0.88 m above floor (roughly half of 1.75 m height).
	_hip_pivot = _make_pivot(_root, "HipPivot", Vector3(0.0, char_height_m * 0.49, 0.0))

	# Legs (2-segment: thigh -> knee/calf) for natural walking AND true bent-knee sitting.
	_far_thigh_pivot = _make_pivot(_hip_pivot, "FarThigh", Vector3(-0.07, 0.0, 0.0))
	_far_calf_pivot = _make_pivot(_far_thigh_pivot, "FarCalf", Vector3(0.0, -char_height_m * 0.24, 0.0))

	_near_thigh_pivot = _make_pivot(_hip_pivot, "NearThigh", Vector3(0.07, 0.0, 0.0))
	_near_calf_pivot = _make_pivot(_near_thigh_pivot, "NearCalf", Vector3(0.0, -char_height_m * 0.24, 0.0))

	# Torso & head
	_torso_pivot = _make_pivot(_hip_pivot, "TorsoPivot", Vector3(0.0, 0.02, 0.0))
	_head_pivot = _make_pivot(_torso_pivot, "HeadPivot", Vector3(0.0, char_height_m * 0.30, 0.0))

	# Arms (2-segment: upper arm -> forearm) + universal HandAnchor
	_far_arm_pivot = _make_pivot(_torso_pivot, "FarArm", Vector3(-0.14, char_height_m * 0.27, 0.0))
	_far_forearm_pivot = _make_pivot(_far_arm_pivot, "FarForearm", Vector3(0.0, -char_height_m * 0.16, 0.0))

	_near_arm_pivot = _make_pivot(_torso_pivot, "NearArm", Vector3(0.14, char_height_m * 0.27, 0.0))
	_near_forearm_pivot = _make_pivot(_near_arm_pivot, "NearForearm", Vector3(0.0, -char_height_m * 0.16, 0.0))

	_hand_anchor = _make_pivot(_near_forearm_pivot, "HandAnchor", Vector3(0.02, -char_height_m * 0.13, 0.0))

	_held_sprite = Sprite3D.new()
	_held_sprite.name = "HeldItemSprite"
	_held_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_held_sprite.shaded = false
	_held_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_held_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_held_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_held_sprite.render_priority = SORT_HELD_ITEM
	_held_sprite.layers = 2
	_held_sprite.visible = false
	_hand_anchor.add_child(_held_sprite)


func _make_pivot(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


## Loads an 8-piece side-profile cutout folder: head, torso, upper_arm, forearm,
## near_thigh, near_calf, far_thigh, far_calf.
func load_side_parts_dir(dir_path: String) -> bool:
	_ensure_built()
	if not ResourceLoader.exists(dir_path + "torso.png"):
		return false

	# Unified scale matched to torso height (~0.55 m on a 1.75 m character).
	var torso_tex: Texture2D = load(dir_path + "torso.png")
	var px: float = (char_height_m * 0.34) / maxf(1.0, float(torso_tex.get_height()))

	set_part_texture("torso", torso_tex, px, Vector2(0.0, float(torso_tex.get_height()) * 0.44), SORT_TORSO)

	var head_tex: Texture2D = load(dir_path + "head.png")
	if head_tex != null:
		set_part_texture("head", head_tex, px * 0.92, Vector2(8.0, float(head_tex.get_height()) * 0.36), SORT_HEAD)

	var ua_tex: Texture2D = load(dir_path + "upper_arm.png")
	var fa_tex: Texture2D = load(dir_path + "forearm.png")
	if ua_tex != null:
		set_part_texture("near_arm", ua_tex, px * 0.96, Vector2(0.0, -float(ua_tex.get_height()) * 0.36), SORT_NEAR_ARM)
		set_part_texture("far_arm", ua_tex, px * 0.96, Vector2(0.0, -float(ua_tex.get_height()) * 0.36), SORT_FAR_ARM)
	if fa_tex != null:
		set_part_texture("near_forearm", fa_tex, px * 0.86, Vector2(0.0, -float(fa_tex.get_height()) * 0.40), SORT_NEAR_ARM)
		set_part_texture("far_forearm", fa_tex, px * 0.86, Vector2(0.0, -float(fa_tex.get_height()) * 0.40), SORT_FAR_ARM)

	var nt_tex: Texture2D = load(dir_path + "near_thigh.png")
	var nc_tex: Texture2D = load(dir_path + "near_calf.png")
	var ft_tex: Texture2D = load(dir_path + "far_thigh.png")
	var fc_tex: Texture2D = load(dir_path + "far_calf.png")
	if nt_tex != null:
		set_part_texture("near_thigh", nt_tex, px * 0.96, Vector2(0.0, -float(nt_tex.get_height()) * 0.36), SORT_NEAR_LEG)
	if nc_tex != null:
		set_part_texture("near_calf", nc_tex, px * 0.92, Vector2(18.0, -float(nc_tex.get_height()) * 0.42), SORT_NEAR_LEG)
	if ft_tex != null:
		set_part_texture("far_thigh", ft_tex, px * 0.96, Vector2(0.0, -float(ft_tex.get_height()) * 0.36), SORT_FAR_LEG)
	if fc_tex != null:
		set_part_texture("far_calf", fc_tex, px * 0.92, Vector2(18.0, -float(fc_tex.get_height()) * 0.42), SORT_FAR_LEG)

	return true


## Attach a layered part texture onto one of the skeletal pivots.
func set_part_texture(part_key: String, tex: Texture2D, pixel_size: float, local_offset: Vector2, sort_order: int) -> void:
	_ensure_built()
	var pivot_map: Dictionary = {
		"head": _head_pivot,
		"torso": _torso_pivot,
		"far_arm": _far_arm_pivot,
		"far_forearm": _far_forearm_pivot,
		"near_arm": _near_arm_pivot,
		"near_forearm": _near_forearm_pivot,
		"far_thigh": _far_thigh_pivot,
		"far_calf": _far_calf_pivot,
		"near_thigh": _near_thigh_pivot,
		"near_calf": _near_calf_pivot,
	}
	if not pivot_map.has(part_key):
		return
	var sp: Sprite3D = _part_sprites.get(part_key, null)
	if sp == null:
		sp = Sprite3D.new()
		sp.name = "Part_" + part_key
		sp.shaded = false
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.layers = 2
		(pivot_map[part_key] as Node3D).add_child(sp)
		_part_sprites[part_key] = sp
	sp.texture = tex
	sp.pixel_size = pixel_size
	sp.offset = local_offset
	sp.render_priority = sort_order


## Attach any handheld prop by ID: "coffee", "water", "milk_tea", "rice_bowl", "food_plate", "uncooked_rice", or "".
func set_held_item(item_id: String) -> void:
	_ensure_built()
	_held_item = item_id
	if item_id.is_empty():
		_held_sprite.visible = false
		_held_sprite.texture = null
		return
	var path: String = HELD_PROP_DIR + item_id + ".png"
	if ResourceLoader.exists(path):
		_held_sprite.texture = load(path)
		var size_map: Dictionary = {
			"coffee": 0.24,
			"water": 0.24,
			"milk_tea": 0.25,
			"rice_bowl": 0.28,
			"food_plate": 0.34,
			"uncooked_rice": 0.30,
		}
		var target_h: float = float(size_map.get(item_id, 0.24))
		var tex_h: float = maxf(1.0, float(_held_sprite.texture.get_height()))
		_held_sprite.pixel_size = target_h / tex_h
		_held_sprite.visible = true
	else:
		_held_sprite.visible = false


func get_held_item() -> String:
	return _held_item


func set_pose(pose: Pose, duration: float = 0.0) -> void:
	_current_pose = pose
	_action_timer = duration


func get_pose() -> Pose:
	return _current_pose


func set_facing_flip(flip: bool, dir_name: String = "down") -> void:
	_flip_h = flip
	_dir_name = dir_name
	_root.scale.x = -1.0 if _flip_h else 1.0


func _process(delta: float) -> void:
	_anim_time += delta
	if _action_timer > 0.0:
		_action_timer -= delta
		if _action_timer <= 0.0 and _current_pose in [Pose.REACH, Pose.SCOOP_RICE, Pose.WAVE]:
			_current_pose = Pose.IDLE

	# Billboard the entire cutout rig smoothly around world Y toward the active camera.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var look_pos: Vector3 = cam.global_position
		look_pos.y = global_position.y
		_root.look_at(look_pos, Vector3.UP, true)

	var t: float = _anim_time
	var hold_raised: bool = not _held_item.is_empty()
	var two_hand_hold: bool = _held_item in ["food_plate", "rice_bowl", "uncooked_rice"]

	# Default neutral joint targets (radians around Z for side-plane limb swing)
	var hip_y: float = char_height_m * 0.49
	var torso_rz: float = 0.0
	var head_rz: float = sin(t * 1.4) * 0.03
	var near_thigh_rz: float = 0.0
	var near_calf_rz: float = 0.0
	var far_thigh_rz: float = 0.0
	var far_calf_rz: float = 0.0
	var near_arm_rz: float = 0.0
	var near_fore_rz: float = 0.0
	var far_arm_rz: float = 0.0
	var far_fore_rz: float = 0.0

	match _current_pose:
		Pose.IDLE:
			_torso_pivot.scale.y = 1.0 + sin(t * 2.2) * 0.012
			near_arm_rz = 0.06 + sin(t * 1.8) * 0.02
			far_arm_rz = -0.06 - sin(t * 1.8) * 0.02
		Pose.WALK:
			var w: float = t * 6.5
			var swing: float = sin(w) * 0.42
			hip_y += absf(cos(w)) * 0.025
			torso_rz = -0.04
			near_thigh_rz = swing
			near_calf_rz = -maxf(0.0, -sin(w - 0.5)) * 0.48
			far_thigh_rz = -swing
			far_calf_rz = -maxf(0.0, sin(w - 0.5)) * 0.48
			near_arm_rz = -swing * 0.72
			far_arm_rz = swing * 0.72
			_torso_pivot.scale.y = 1.0
		Pose.SIT:
			# True bent-knee sitting pose onto chair cushion
			hip_y = char_height_m * 0.31
			torso_rz = 0.05
			near_thigh_rz = 1.45
			near_calf_rz = -1.45
			far_thigh_rz = 1.38
			far_calf_rz = -1.38
			near_arm_rz = 0.25
			near_fore_rz = 0.65
			far_arm_rz = 0.22
			far_fore_rz = 0.60
			_torso_pivot.scale.y = 1.0 + sin(t * 1.6) * 0.010
		Pose.REACH:
			torso_rz = -0.14
			near_arm_rz = 1.15 + sin(t * 5.0) * 0.08
			near_fore_rz = 0.25
		Pose.SCOOP_RICE:
			# Dip torso forward & arc forearm gently as if scooping rice from Dianfanguo
			torso_rz = -0.22 + sin(t * 4.5) * 0.06
			near_arm_rz = 0.85 + sin(t * 4.5) * 0.22
			near_fore_rz = 0.75 + cos(t * 4.5) * 0.20
			far_arm_rz = 0.65
			far_fore_rz = 0.55
		Pose.WAVE:
			near_arm_rz = 2.15
			near_fore_rz = sin(t * 9.0) * 0.35

	# Override arm(s) cleanly whenever holding coffee, water, milk tea, rice bowl, or plate
	if hold_raised and _current_pose in [Pose.IDLE, Pose.WALK, Pose.SIT]:
		near_arm_rz = 0.55
		near_fore_rz = 1.05
		if two_hand_hold:
			far_arm_rz = 0.50
			far_fore_rz = 1.00

	var k: float = minf(1.0, 12.0 * delta)
	_hip_pivot.position.y = lerpf(_hip_pivot.position.y, hip_y, k)
	_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, torso_rz, k)
	_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, head_rz, k)
	_near_thigh_pivot.rotation.z = lerpf(_near_thigh_pivot.rotation.z, near_thigh_rz, k)
	_near_calf_pivot.rotation.z = lerpf(_near_calf_pivot.rotation.z, near_calf_rz, k)
	_far_thigh_pivot.rotation.z = lerpf(_far_thigh_pivot.rotation.z, far_thigh_rz, k)
	_far_calf_pivot.rotation.z = lerpf(_far_calf_pivot.rotation.z, far_calf_rz, k)
	_near_arm_pivot.rotation.z = lerpf(_near_arm_pivot.rotation.z, near_arm_rz, k)
	_near_forearm_pivot.rotation.z = lerpf(_near_forearm_pivot.rotation.z, near_fore_rz, k)
	_far_arm_pivot.rotation.z = lerpf(_far_arm_pivot.rotation.z, far_arm_rz, k)
	_far_forearm_pivot.rotation.z = lerpf(_far_forearm_pivot.rotation.z, far_fore_rz, k)
	# Counter-rotate held item so cups/bowls/plates stay upright regardless of arm swing!
	_held_sprite.rotation.z = -(_torso_pivot.rotation.z + _near_arm_pivot.rotation.z + _near_forearm_pivot.rotation.z)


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
	_shadow.size = Vector3(0.90, 0.6, 0.68)
	_shadow.position = Vector3(0.0, 0.25, 0.0)
	_shadow.upper_fade = 0.2
	_shadow.lower_fade = 0.2
	_shadow.cull_mask = 1
	add_child(_shadow)
