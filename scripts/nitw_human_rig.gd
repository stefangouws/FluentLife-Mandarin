extends Node2D
## True Night-in-the-Woods 2D Skeletal Rig using Godot's native Skeleton2D + Bone2D + AnimationPlayer.
## Shares one silky 60fps keyframed AnimationLibrary (idle, walk, run, jump_up, fall, sit) across
## Player and every NPC — swap presets or edit any .svg in assets/rig_parts/ via Figma/Inkscape!

const InteractiveHighlight = preload("res://scripts/interactive_highlight.gd")
const RIG_PARTS_DIR: String = "res://assets/rig_parts/"
const HERO_PARTS_DIR: String = "res://assets/rig_parts/hero/"
const HELD_PROP_DIR: String = "res://assets/sprites/props_held/"

var profile: Dictionary = {}
var facing: int = 1 # 1 = right, -1 = left
var move_speed_ratio: float = 0.0
var is_grounded: bool = true
var vel_y: float = 0.0
var is_sitting: bool = false
var is_talking: bool = false
var is_eating: bool = false
var is_holding_dictaphone: bool = false
var is_pulling_luggage: bool = false
var luggage_checking_ad: bool = false
var held_item: String = ""
var _eat_timer: float = 0.0
var _eat_phase: float = 0.0
var _head_gesture_timer: float = 0.0
var _head_gesture_phase: float = 0.0
var _head_gesture_kind: String = ""
var _head_rest_x: float = 2.0
var _rim_mats: Array[ShaderMaterial] = []
var _rim_active: bool = false
var _luggage_phase: float = 0.0

var _luggage_root: Node2D = null
var _luggage_suitcase: Node2D = null
var _luggage_tote: Node2D = null
var _luggage_ad: Sprite2D = null
var _luggage_grip_fingers: Polygon2D = null
var _luggage_shadow: Sprite2D = null

var _flip_root: Node2D
var _skeleton: Skeleton2D
var _anim_player: AnimationPlayer
var _shadow: Sprite2D

# Bones
var _b_hip: Bone2D
var _b_torso: Bone2D
var _b_head: Bone2D
var _b_scarf: Bone2D
var _b_arm_b_u: Bone2D
var _b_arm_b_l: Bone2D
var _b_arm_f_u: Bone2D
var _b_arm_f_l: Bone2D
var _b_leg_b_u: Bone2D
var _b_leg_b_l: Bone2D
var _b_leg_f_u: Bone2D
var _b_leg_f_l: Bone2D

# Swappable visual sprites
var _sp_eyes: Sprite2D
var _sp_mouth: Sprite2D
var _sp_hand_item: Sprite2D
var _tex_eyes_open: Texture2D
var _tex_eyes_blink: Texture2D
var _tex_mouth_smile: Texture2D
var _tex_mouth_talk: Texture2D

var _is_hero_rig: bool = false
var _is_cat_rig: bool = false
var _b_cat_tail: Bone2D = null
var _rig_dir: String = HERO_PARTS_DIR
var _hip_stand_y: float = -106.0
var _hip_sit_y: float = -76.0
var _current_anim: String = ""
var _squash: Vector2 = Vector2.ONE
var _blink_timer: float = 2.6
var _is_blinking: bool = false
var _talk_phase: float = 0.0
var _last_held: String = "__init__"


static func make_preset(preset_id: String) -> Dictionary:
	match preset_id:
		"player":
			return {
				"id": "player", "scale": 0.158, "hero_svg_rig": true,
				"svg_rig_dir": "res://assets/rig_parts/hero/",
				"skin": Color("#F4B878"), "hair_color": Color("#2A1F1A"), "hair_style": "bob",
				"jacket": Color("#1E565E"), "shirt": Color("#E1D7C7"), "scarf": Color("#9B8A70"),
				"pants": Color("#233A4E"), "shoes": Color("#232C38"),
				"glasses": false, "backpack": Color("#261F1C"), "apron": Color(0, 0, 0, 0),
			}
		"auntie_wang":
			return {"id": "auntie_wang", "scale": 0.150, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/auntie_wang/"}
		"old_zhou":
			return {"id": "old_zhou", "scale": 0.168, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/old_zhou/"}
		"mr_chen":
			return {"id": "mr_chen", "scale": 0.168, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/mr_chen/"}
		"lin_hao":
			return {"id": "lin_hao", "scale": 0.162, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/lin_hao/"}
		"uncle_wu":
			return {"id": "uncle_wu", "scale": 0.162, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/uncle_wu/"}
		"boss_ma":
			return {"id": "boss_ma", "scale": 0.164, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/boss_ma/"}
		"doctor_fang":
			return {"id": "doctor_fang", "scale": 0.156, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/doctor_fang/"}
		"master_li":
			return {"id": "master_li", "scale": 0.160, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/master_li/"}
		"old_zhang":
			return {"id": "old_zhang", "scale": 0.158, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/old_zhang/"}
		"sister_mei":
			return {"id": "sister_mei", "scale": 0.155, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/sister_mei/"}
		"xiao_liu":
			return {"id": "xiao_liu", "scale": 0.160, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/xiao_liu/"}
		"ah_ming":
			return {"id": "ah_ming", "scale": 0.158, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/ah_ming/"}
		"xiao_bao":
			return {"id": "xiao_bao", "scale": 0.160, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/xiao_bao/"}
		"su_qing":
			return {"id": "su_qing", "scale": 0.154, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/su_qing/"}
		"ah_jie":
			return {"id": "ah_jie", "scale": 0.166, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/ah_jie/"}
		"auntie_zhao":
			return {"id": "auntie_zhao", "scale": 0.150, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/auntie_zhao/"}
		"uncle_sun":
			return {"id": "uncle_sun", "scale": 0.160, "hero_svg_rig": true, "svg_rig_dir": "res://assets/rig_parts/uncle_sun/"}
		"mantou":
			return {"id": "mantou", "scale": 0.28, "is_cat": true, "svg_rig_dir": "res://assets/rig_parts/mantou/"}
		_:
			return make_preset("player")


func setup(p_profile: Dictionary, p_facing: int = 1) -> void:
	profile = p_profile
	facing = 1 if p_facing >= 0 else -1
	name = "NitWHumanRig_" + str(profile.get("id", "npc"))


func trigger_jump_squash() -> void:
	_squash = Vector2(0.84, 1.18)


func trigger_land_squash() -> void:
	_squash = Vector2(1.18, 0.84)


func play_eat_action(duration: float = 1.8) -> void:
	is_eating = true
	_eat_timer = duration
	_eat_phase = 0.0
	_squash = Vector2(1.08, 0.93)


func play_nod(duration: float = 0.85) -> void:
	_head_gesture_kind = "nod"
	_head_gesture_timer = duration
	_head_gesture_phase = 0.0
	_squash = Vector2(1.03, 0.97)


func play_shake_head(duration: float = 0.85) -> void:
	_head_gesture_kind = "shake"
	_head_gesture_timer = duration
	_head_gesture_phase = 0.0


func set_rim_highlight(active: bool) -> void:
	if _rim_active == active:
		return
	_rim_active = active
	if active and _rim_mats.is_empty():
		_rim_mats = InteractiveHighlight.attach_to_hierarchy(_skeleton, 6.5)
	InteractiveHighlight.set_strength(_rim_mats, 1.0 if active else 0.0)


func get_head_top_y() -> float:
	var sc: float = float(profile.get("scale", 0.56))
	if _is_cat_rig:
		return (-195.0 if is_sitting else -235.0) * sc
	if _is_hero_rig:
		return (-760.0 if is_sitting else -880.0) * sc
	return (-225.0 if is_sitting else -272.0) * sc


func _ready() -> void:
	# Run after AnimationPlayer (priority 0) so procedural luggage-grip & held-item poses never get overwritten!
	process_priority = 10
	if profile.is_empty():
		profile = make_preset("player")
	_rig_dir = str(profile.get("svg_rig_dir", HERO_PARTS_DIR))
	_is_cat_rig = bool(profile.get("is_cat", false)) and ResourceLoader.exists(_rig_dir + "body.svg")
	_is_hero_rig = (not _is_cat_rig) and bool(profile.get("hero_svg_rig", false)) and ResourceLoader.exists(_rig_dir + "head.svg")
	_hip_stand_y = -82.0 if _is_cat_rig else (-394.0 if _is_hero_rig else -106.0)
	_hip_sit_y = -62.0 if _is_cat_rig else (-275.0 if _is_hero_rig else -76.0)
	_load_face_textures()
	_build_shadow()
	_build_skeleton_and_parts()
	_build_animations()
	if _b_head != null:
		_head_rest_x = _b_head.position.x
	_play_anim("idle")


func _process(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, 12.0 * delta))
	var base_sc: float = float(profile.get("scale", 0.56))
	_flip_root.scale = Vector2(float(facing) * base_sc * _squash.x, base_sc * _squash.y)
	_shadow.visible = is_grounded or is_sitting

	# Choose target skeletal animation with smooth 60fps crossfade
	if is_eating:
		_eat_timer -= delta
		_eat_phase += delta * 9.5
		if _eat_timer <= 0.0 or move_speed_ratio > 0.15 or not is_grounded:
			is_eating = false
			_eat_timer = 0.0

	var target: String = "idle"
	if is_sitting:
		target = "sit"
	elif not is_grounded:
		target = "jump_up" if vel_y < 40.0 else "fall"
	elif move_speed_ratio > 0.95:
		target = "run"
	elif move_speed_ratio > 0.08:
		target = "walk"
	_play_anim(target)

	# Procedural cozy eating action: hand lifts to mouth in happy bites + subtle head nod!
	if is_eating and _b_arm_f_u != null and _b_arm_f_l != null:
		var bite: float = 0.5 + 0.5 * sin(_eat_phase)
		_b_arm_f_u.rotation = lerpf(-0.55, -1.05, bite)
		_b_arm_f_l.rotation = lerpf(-0.95, -1.65, bite)
		if _b_head != null:
			_b_head.rotation = lerpf(-0.04, 0.10, bite)
		if _b_torso != null:
			_b_torso.rotation = lerpf(0.0, 0.04, bite)

	# Sync held drink prop + gentle raised front arm override (drinks only, never food!)
	var active_held: String = "dictaphone" if is_holding_dictaphone else held_item
	if active_held != _last_held:
		_last_held = active_held
		_sync_held_item_texture(active_held)
	if _b_arm_f_u != null and _b_arm_f_l != null:
		if is_holding_dictaphone:
			# Raise handheld Dictaphone cleanly near mouth/chest height!
			_b_arm_f_u.rotation = lerpf(_b_arm_f_u.rotation, -0.52, minf(1.0, delta * 14.0))
			_b_arm_f_l.rotation = lerpf(_b_arm_f_l.rotation, -1.18, minf(1.0, delta * 14.0))
		elif not is_eating and _sp_hand_item != null and _sp_hand_item.visible:
			_b_arm_f_u.rotation = lerpf(_b_arm_f_u.rotation, -0.45, 0.85)
			_b_arm_f_l.rotation = lerpf(_b_arm_f_l.rotation, -1.05, 0.85)

	if _head_gesture_timer > 0.0 and _b_head != null:
		_head_gesture_timer = maxf(0.0, _head_gesture_timer - delta)
		_head_gesture_phase += delta * 15.0
		if _head_gesture_kind == "nod":
			_b_head.rotation = sin(_head_gesture_phase) * 0.22
		elif _head_gesture_kind == "shake":
			_b_head.position.x = _head_rest_x + sin(_head_gesture_phase * 1.15) * 14.0
		if _head_gesture_timer <= 0.0:
			_head_gesture_kind = ""
			_b_head.position.x = _head_rest_x

	# Dedicated suitcase-grip & overnight-tote rig pose (locks handle directly to live Skeleton2D hand bone!)
	_update_luggage_pose(delta)

	# Automatic eye blinking
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_is_blinking = not _is_blinking
		_blink_timer = 0.11 if _is_blinking else randf_range(2.2, 4.8)
		if _sp_eyes != null:
			_sp_eyes.texture = _tex_eyes_blink if _is_blinking else _tex_eyes_open

	# Animated talking or chewing mouth
	if is_talking:
		_talk_phase += delta * 14.0
		if _sp_mouth != null:
			_sp_mouth.texture = _tex_mouth_talk if sin(_talk_phase) > 0.0 else _tex_mouth_smile
	elif is_eating:
		if _sp_mouth != null:
			_sp_mouth.texture = _tex_mouth_talk if sin(_eat_phase * 1.4) > 0.15 else _tex_mouth_smile
	else:
		_talk_phase = 0.0
		if _sp_mouth != null:
			_sp_mouth.texture = _tex_mouth_smile


func _play_anim(anim_name: String) -> void:
	if _anim_player == null or _current_anim == anim_name:
		return
	if _anim_player.has_animation(anim_name):
		_current_anim = anim_name
		_anim_player.play(anim_name, 0.14)


func _sync_held_item_texture(item_name: String = "") -> void:
	if _sp_hand_item == null:
		return
	var target_id: String = item_name if not item_name.is_empty() else held_item
	if target_id == "dictaphone":
		var dp: String = "res://assets/case_01/prop_handheld_dictaphone.svg"
		if ResourceLoader.exists(dp):
			var tex: Texture2D = load(dp)
			_sp_hand_item.texture = tex
			var desired_h: float = 160.0 if _is_hero_rig else 54.0
			var sc: float = desired_h / maxf(1.0, float(tex.get_height()))
			_sp_hand_item.scale = Vector2(sc, sc)
			_sp_hand_item.visible = true
			return
	# Only show portable drink cups or handheld Dictaphone in hand
	var drink_items: Array[String] = ["coffee", "milk_tea", "water"]
	if not drink_items.has(target_id):
		_sp_hand_item.visible = false
		_sp_hand_item.texture = null
		return
	var p: String = HELD_PROP_DIR + target_id + ".png"
	if ResourceLoader.exists(p):
		var tex: Texture2D = load(p)
		_sp_hand_item.texture = tex
		var desired_h: float = 165.0 if _is_hero_rig else 52.0
		var sc: float = desired_h / maxf(1.0, float(tex.get_height()))
		_sp_hand_item.scale = Vector2(sc, sc)
		_sp_hand_item.visible = true
	else:
		_sp_hand_item.visible = false


func _load_face_textures() -> void:
	var base: String = _rig_dir if (_is_hero_rig or _is_cat_rig) else RIG_PARTS_DIR
	_tex_eyes_open = load(base + "eyes_open.svg")
	_tex_eyes_blink = load(base + "eyes_blink.svg")
	if not _is_cat_rig:
		_tex_mouth_smile = load(base + "mouth_smile.svg")
		_tex_mouth_talk = load(base + "mouth_talk.svg")


func _build_shadow() -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.06, 0.04, 0.03, 0.36))
	grad.set_color(1, Color(0.06, 0.04, 0.03, 0.0))
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 96
	gtex.height = 48
	_shadow = Sprite2D.new()
	_shadow.texture = gtex
	_shadow.scale = Vector2(0.62, 0.30)
	_shadow.position = Vector2(0.0, 2.0)
	add_child(_shadow)


func _build_skeleton_and_parts() -> void:
	_flip_root = Node2D.new()
	_flip_root.name = "FlipRoot"
	add_child(_flip_root)

	_skeleton = Skeleton2D.new()
	_skeleton.name = "Skeleton2D"
	_flip_root.add_child(_skeleton)

	if _is_cat_rig:
		_build_cat_svg_skeleton()
		return
	if _is_hero_rig:
		_build_hero_svg_skeleton()
		return

	var skin: Color = profile["skin"]
	var hair_c: Color = profile["hair_color"]
	var jacket_c: Color = profile["jacket"]
	var shirt_c: Color = profile["shirt"]
	var scarf_c: Color = profile["scarf"]
	var pants_c: Color = profile["pants"]
	var shoes_c: Color = profile["shoes"]
	var pack_c: Color = profile["backpack"]
	var apron_c: Color = profile["apron"]
	var hair_style: String = str(profile.get("hair_style", "bob"))

	# Root Hip bone (at standing hip height: y = -106)
	_b_hip = _make_bone("Hip", _skeleton, Vector2(0.0, -106.0))

	# Legs
	_b_leg_b_u = _make_bone("LegBackUpper", _b_hip, Vector2(-6.0, 6.0))
	_b_leg_b_l = _make_bone("LegBackLower", _b_leg_b_u, Vector2(0.0, 48.0))
	_add_part(_b_leg_b_u, "limb_upper.svg", Vector2(0.0, 24.0), pants_c.darkened(0.14), 1)
	_add_part(_b_leg_b_l, "limb_lower.svg", Vector2(0.0, 24.0), pants_c.darkened(0.14), 1)
	_add_part(_b_leg_b_l, "shoe.svg", Vector2(10.0, 50.0), shoes_c.darkened(0.12), 2)

	_b_leg_f_u = _make_bone("LegFrontUpper", _b_hip, Vector2(6.0, 6.0))
	_b_leg_f_l = _make_bone("LegFrontLower", _b_leg_f_u, Vector2(0.0, 48.0))
	_add_part(_b_leg_f_u, "limb_upper.svg", Vector2(0.0, 24.0), pants_c, 7)
	_add_part(_b_leg_f_l, "limb_lower.svg", Vector2(0.0, 24.0), pants_c, 7)
	_add_part(_b_leg_f_l, "shoe.svg", Vector2(10.0, 50.0), shoes_c, 8)

	# Torso
	_b_torso = _make_bone("Torso", _b_hip, Vector2(0.0, -4.0))
	if pack_c.a > 0.05:
		_add_part(_b_torso, "backpack.svg", Vector2(-34.0, -48.0), pack_c, 2)
	_add_part(_b_torso, "torso.svg", Vector2(0.0, -48.0), jacket_c, 4)
	_add_part(_b_torso, "shirt_panel.svg", Vector2(0.0, -48.0), shirt_c, 5)
	if apron_c.a > 0.05:
		_add_part(_b_torso, "apron.svg", Vector2(0.0, -42.0), apron_c, 6)

	# Back Arm
	_b_arm_b_u = _make_bone("ArmBackUpper", _b_torso, Vector2(-8.0, -86.0))
	_b_arm_b_l = _make_bone("ArmBackLower", _b_arm_b_u, Vector2(0.0, 44.0))
	_add_part(_b_arm_b_u, "limb_upper.svg", Vector2(0.0, 20.0), jacket_c.darkened(0.15), 0, Vector2(0.84, 0.86))
	_add_part(_b_arm_b_l, "limb_lower.svg", Vector2(0.0, 20.0), jacket_c.darkened(0.15), 0, Vector2(0.82, 0.84))
	_add_part(_b_arm_b_l, "hand.svg", Vector2(0.0, 44.0), skin.darkened(0.08), 0, Vector2(0.85, 0.85))

	# Scarf bone (overlaps slightly behind/over neck!)
	_b_scarf = _make_bone("Scarf", _b_torso, Vector2(0.0, -94.0))
	if scarf_c.a > 0.05:
		_add_part(_b_scarf, "scarf.svg", Vector2(-10.0, 10.0), scarf_c, 8)

	# Head + Hair + Swappable Face
	_b_head = _make_bone("Head", _b_torso, Vector2(2.0, -104.0))
	if hair_style == "bob":
		_add_part(_b_head, "hair_bob_back.svg", Vector2(-4.0, -34.0), hair_c, 3)
	elif hair_style == "ponytail":
		_add_part(_b_head, "hair_ponytail_back.svg", Vector2(-18.0, -28.0), hair_c, 3)
	_add_part(_b_head, "head.svg", Vector2(0.0, -34.0), skin, 6)
	var front_hair: String = "hair_bob_front.svg" if hair_style == "bob" else "hair_short_front.svg"
	_add_part(_b_head, front_hair, Vector2(-2.0, -36.0), hair_c, 9)

	_sp_eyes = _add_part(_b_head, "eyes_open.svg", Vector2(14.0, -34.0), Color.WHITE, 9, Vector2(0.82, 0.82))
	_sp_mouth = _add_part(_b_head, "mouth_smile.svg", Vector2(15.0, -16.0), Color.WHITE, 9, Vector2(0.82, 0.82))
	if bool(profile.get("glasses", false)):
		_add_part(_b_head, "glasses.svg", Vector2(14.0, -34.0), Color.WHITE, 10, Vector2(0.85, 0.85))

	# Front Arm + HandItemSocket
	_b_arm_f_u = _make_bone("ArmFrontUpper", _b_torso, Vector2(6.0, -86.0))
	_b_arm_f_l = _make_bone("ArmFrontLower", _b_arm_f_u, Vector2(0.0, 44.0))
	_add_part(_b_arm_f_u, "limb_upper.svg", Vector2(0.0, 20.0), jacket_c, 10, Vector2(0.86, 0.86))
	_add_part(_b_arm_f_l, "limb_lower.svg", Vector2(0.0, 20.0), jacket_c, 11, Vector2(0.84, 0.84))
	_add_part(_b_arm_f_l, "hand.svg", Vector2(0.0, 44.0), skin, 11, Vector2(0.88, 0.88))

	_sp_hand_item = Sprite2D.new()
	_sp_hand_item.name = "HandItemSocket"
	_sp_hand_item.position = Vector2(12.0, 42.0)
	_sp_hand_item.z_index = 12
	_sp_hand_item.visible = false
	_b_arm_f_l.add_child(_sp_hand_item)


func _build_hero_svg_skeleton() -> void:
	# Exact Figma lineless faceted vector rig (768x1024 artboard proportions, feet at y = 0)
	_b_hip = _make_bone("Hip", _skeleton, Vector2(0.0, _hip_stand_y))

	# Back & Front Legs (cuffed indigo jeans + peach ankles + laced navy canvas sneakers)
	_b_leg_b_u = _make_bone("LegBackUpper", _b_hip, Vector2(-16.0, 0.0))
	_b_leg_b_l = _make_bone("LegBackLower", _b_leg_b_u, Vector2(0.0, 164.0))
	_add_hero_part(_b_leg_b_u, "leg_back_upper.svg", Vector2(0.0, 81.0), 2)
	_add_hero_part(_b_leg_b_l, "leg_back_lower.svg", Vector2(24.0, 112.0), 2)

	_b_leg_f_u = _make_bone("LegFrontUpper", _b_hip, Vector2(12.0, 0.0))
	_b_leg_f_l = _make_bone("LegFrontLower", _b_leg_f_u, Vector2(0.0, 164.0))
	_add_hero_part(_b_leg_f_u, "leg_front_upper.svg", Vector2(0.0, 81.0), 4)
	_add_hero_part(_b_leg_f_l, "leg_front_lower.svg", Vector2(24.0, 112.0), 4)

	# Torso (optional backpack + outfit torso)
	_b_torso = _make_bone("Torso", _b_hip, Vector2(0.0, -6.0))
	if ResourceLoader.exists(_rig_dir + "backpack.svg"):
		_add_hero_part(_b_torso, "backpack.svg", Vector2(-122.0, -156.0), 1)
	_add_hero_part(_b_torso, "torso.svg", Vector2(-5.0, -125.0), 5)

	# Back Arm
	_b_arm_b_u = _make_bone("ArmBackUpper", _b_torso, Vector2(56.0, -242.0))
	_b_arm_b_l = _make_bone("ArmBackLower", _b_arm_b_u, Vector2(0.0, 120.0))
	_add_hero_part(_b_arm_b_u, "arm_back_upper.svg", Vector2(0.0, 62.0), 0)
	_add_hero_part(_b_arm_b_l, "arm_back_lower.svg", Vector2(0.0, 89.0), 0)

	# Optional Scarf (always keep Scarf bone so shared AnimationPlayer tracks never warn!)
	_b_scarf = _make_bone("Scarf", _b_torso, Vector2(17.0, -285.0))
	if ResourceLoader.exists(_rig_dir + "scarf.svg"):
		_add_hero_part(_b_scarf, "scarf.svg", Vector2(1.0, 70.0), 7)

	# Faceted Head, Hair, Eyes, Optional Glasses & Smile
	_b_head = _make_bone("Head", _b_torso, Vector2(21.0, -304.0))
	_add_hero_part(_b_head, "head.svg", Vector2(0.0, -93.0), 8)
	_sp_eyes = _add_hero_part(_b_head, "eyes_open.svg", Vector2(44.0, -73.0), 9)
	if ResourceLoader.exists(_rig_dir + "glasses.svg"):
		_add_hero_part(_b_head, "glasses.svg", Vector2(44.0, -73.0), 10)
	_sp_mouth = _add_hero_part(_b_head, "mouth_smile.svg", Vector2(45.0, -28.0), 9)

	# Front Arm (sunlit teal bomber sleeve + cuff + hand + HandItemSocket)
	_b_arm_f_u = _make_bone("ArmFrontUpper", _b_torso, Vector2(-60.0, -252.0))
	_b_arm_f_l = _make_bone("ArmFrontLower", _b_arm_f_u, Vector2(0.0, 120.0))
	_add_hero_part(_b_arm_f_u, "arm_front_upper.svg", Vector2(0.0, 62.0), 10)
	_add_hero_part(_b_arm_f_l, "arm_front_lower.svg", Vector2(0.0, 89.0), 11)

	_sp_hand_item = Sprite2D.new()
	_sp_hand_item.name = "HandItemSocket"
	_sp_hand_item.position = Vector2(26.0, 158.0)
	_sp_hand_item.z_index = 12
	_sp_hand_item.visible = false
	_b_arm_f_l.add_child(_sp_hand_item)


func _add_hero_part(parent: Node, svg_file: String, offset_pos: Vector2, z_ord: int) -> Sprite2D:
	var sp: Sprite2D = Sprite2D.new()
	sp.texture = load(_rig_dir + svg_file)
	sp.position = offset_pos
	sp.z_index = z_ord
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sp)
	return sp


func _make_bone(b_name: String, parent: Node, pos: Vector2) -> Bone2D:
	var b: Bone2D = Bone2D.new()
	b.name = b_name
	b.set_autocalculate_length_and_angle(false)
	b.set_length(36.0)
	b.position = pos
	b.rest = Transform2D(0.0, pos)
	parent.add_child(b)
	return b


func _add_part(parent: Node, svg_file: String, offset_pos: Vector2, tint: Color, z_ord: int, sc: Vector2 = Vector2.ONE) -> Sprite2D:
	var sp: Sprite2D = Sprite2D.new()
	sp.texture = load(RIG_PARTS_DIR + svg_file)
	sp.position = offset_pos
	sp.scale = sc
	sp.self_modulate = tint
	sp.z_index = z_ord
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sp)
	return sp


func _build_cat_svg_skeleton() -> void:
	# Articulated lineless vector rig for Mantou the stray orange cat
	_b_hip = _make_bone("Hip", _skeleton, Vector2(0.0, _hip_stand_y))
	_b_torso = _make_bone("Torso", _b_hip, Vector2.ZERO)
	_add_hero_part(_b_torso, "body.svg", Vector2(-8.0, 2.0), 4)

	_b_cat_tail = _make_bone("Tail", _b_torso, Vector2(-92.0, -14.0))
	_add_hero_part(_b_cat_tail, "tail.svg", Vector2(-28.0, -56.0), 2)

	_b_head = _make_bone("Head", _b_torso, Vector2(88.0, -48.0))
	_add_hero_part(_b_head, "head.svg", Vector2(4.0, -28.0), 8)
	_sp_eyes = _add_hero_part(_b_head, "eyes_open.svg", Vector2(10.0, -24.0), 9)
	_shadow.scale = Vector2(0.55, 0.24)


func _build_animations() -> void:
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "AnimationPlayer"
	_flip_root.add_child(_anim_player)

	var lib: AnimationLibrary = AnimationLibrary.new()
	if _is_cat_rig:
		lib.add_animation("idle", _anim_cat_idle())
		lib.add_animation("walk", _anim_cat_walk())
		lib.add_animation("run", _anim_cat_walk())
		lib.add_animation("sit", _anim_cat_idle())
	else:
		lib.add_animation("idle", _anim_idle())
		lib.add_animation("walk", _anim_walk(0.68, 1.0))
		lib.add_animation("run", _anim_walk(0.46, 1.45, 0.16))
		lib.add_animation("jump_up", _anim_air(-0.55, 0.65, -0.85, -0.45))
		lib.add_animation("fall", _anim_air(0.32, 0.25, -1.15, -0.95))
		lib.add_animation("sit", _anim_sit())
	_anim_player.add_animation_library("", lib)


func _anim_cat_idle() -> Animation:
	var a: Animation = Animation.new()
	a.length = 2.4
	a.loop_mode = Animation.LOOP_LINEAR
	var hy: float = _hip_stand_y
	_add_pos_y_track(a, "Hip", [[0.0, hy], [1.2, hy + 4.0], [2.4, hy]])
	_add_rot_track(a, "Hip/Torso/Tail", [[0.0, -0.14], [1.2, 0.18], [2.4, -0.14]])
	_add_rot_track(a, "Hip/Torso/Head", [[0.0, -0.04], [1.2, 0.05], [2.4, -0.04]])
	return a


func _anim_cat_walk() -> Animation:
	var a: Animation = Animation.new()
	a.length = 0.56
	a.loop_mode = Animation.LOOP_LINEAR
	var hy: float = _hip_stand_y
	_add_pos_y_track(a, "Hip", [[0.0, hy], [0.14, hy - 10.0], [0.28, hy], [0.42, hy - 10.0], [0.56, hy]])
	_add_rot_track(a, "Hip/Torso", [[0.0, -0.04], [0.28, 0.04], [0.56, -0.04]])
	_add_rot_track(a, "Hip/Torso/Tail", [[0.0, -0.22], [0.28, 0.22], [0.56, -0.22]])
	_add_rot_track(a, "Hip/Torso/Head", [[0.0, 0.05], [0.28, -0.05], [0.56, 0.05]])
	return a


func _add_rot_track(anim: Animation, bone_path: String, keys: Array) -> void:
	var idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, "Skeleton2D/" + bone_path + ":rotation")
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_CUBIC)
	for k: Array in keys:
		anim.track_insert_key(idx, float(k[0]), float(k[1]))


func _add_pos_y_track(anim: Animation, bone_path: String, keys: Array) -> void:
	var idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, "Skeleton2D/" + bone_path + ":position:y")
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_CUBIC)
	for k: Array in keys:
		anim.track_insert_key(idx, float(k[0]), float(k[1]))


func _anim_idle() -> Animation:
	var a: Animation = Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	var hy: float = _hip_stand_y
	var bob: float = 8.0 if _is_hero_rig else 2.5
	_add_pos_y_track(a, "Hip", [[0.0, hy], [1.0, hy + bob], [2.0, hy]])
	_add_rot_track(a, "Hip/Torso", [[0.0, 0.0], [1.0, 0.025], [2.0, 0.0]])
	_add_rot_track(a, "Hip/Torso/Head", [[0.0, 0.0], [1.0, -0.03], [2.0, 0.0]])
	_add_rot_track(a, "Hip/Torso/Scarf", [[0.0, 0.0], [1.0, 0.06], [2.0, 0.0]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper", [[0.0, 0.05], [1.0, -0.04], [2.0, 0.05]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper", [[0.0, -0.05], [1.0, 0.04], [2.0, -0.05]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper/ArmFrontLower", [[0.0, -0.10], [2.0, -0.10]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper/ArmBackLower", [[0.0, -0.08], [2.0, -0.08]])
	_add_rot_track(a, "Hip/LegFrontUpper", [[0.0, 0.0], [2.0, 0.0]])
	_add_rot_track(a, "Hip/LegFrontUpper/LegFrontLower", [[0.0, 0.0], [2.0, 0.0]])
	_add_rot_track(a, "Hip/LegBackUpper", [[0.0, 0.0], [2.0, 0.0]])
	_add_rot_track(a, "Hip/LegBackUpper/LegBackLower", [[0.0, 0.0], [2.0, 0.0]])
	return a


func _anim_walk(dur: float, amp: float, lean: float = 0.05) -> Animation:
	var a: Animation = Animation.new()
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR
	var q: float = dur * 0.25
	var h: float = dur * 0.50
	var t3: float = dur * 0.75

	var hy: float = _hip_stand_y
	var lift: float = (22.0 + amp * 10.0) if _is_hero_rig else (8.0 + amp * 3.0)
	_add_pos_y_track(a, "Hip", [[0.0, hy + 4.0], [q, hy - lift], [h, hy + 4.0], [t3, hy - lift], [dur, hy + 4.0]])
	_add_rot_track(a, "Hip/Torso", [[0.0, lean], [q, lean + 0.04], [h, lean], [t3, lean + 0.04], [dur, lean]])
	_add_rot_track(a, "Hip/Torso/Head", [[0.0, -lean * 0.5], [q, -lean * 0.5 - 0.04], [h, -lean * 0.5], [t3, -lean * 0.5 - 0.04], [dur, -lean * 0.5]])
	_add_rot_track(a, "Hip/Torso/Scarf", [[0.0, 0.14 * amp], [q, 0.26 * amp], [h, 0.14 * amp], [t3, 0.26 * amp], [dur, 0.14 * amp]])

	var l_sw: float = 0.52 * amp
	var a_sw: float = 0.48 * amp
	_add_rot_track(a, "Hip/LegFrontUpper", [[0.0, -l_sw], [q, 0.0], [h, l_sw], [t3, -0.15 * amp], [dur, -l_sw]])
	_add_rot_track(a, "Hip/LegFrontUpper/LegFrontLower", [[0.0, 0.12], [q, 0.55 * amp], [h, 0.08], [t3, 0.65 * amp], [dur, 0.12]])
	_add_rot_track(a, "Hip/LegBackUpper", [[0.0, l_sw], [q, -0.15 * amp], [h, -l_sw], [t3, 0.0], [dur, l_sw]])
	_add_rot_track(a, "Hip/LegBackUpper/LegBackLower", [[0.0, 0.08], [q, 0.65 * amp], [h, 0.12], [t3, 0.55 * amp], [dur, 0.08]])

	_add_rot_track(a, "Hip/Torso/ArmFrontUpper", [[0.0, a_sw], [h, -a_sw], [dur, a_sw]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper/ArmFrontLower", [[0.0, -0.22 * amp], [h, -0.45 * amp], [dur, -0.22 * amp]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper", [[0.0, -a_sw], [h, a_sw], [dur, -a_sw]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper/ArmBackLower", [[0.0, -0.45 * amp], [h, -0.22 * amp], [dur, -0.45 * amp]])
	return a


func _anim_air(leg_u: float, leg_l: float, arm_f: float, arm_b: float) -> Animation:
	var a: Animation = Animation.new()
	a.length = 0.25
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_y_track(a, "Hip", [[0.0, _hip_stand_y]])
	_add_rot_track(a, "Hip/Torso", [[0.0, 0.10]])
	_add_rot_track(a, "Hip/Torso/Head", [[0.0, -0.08]])
	_add_rot_track(a, "Hip/Torso/Scarf", [[0.0, 0.42]])
	_add_rot_track(a, "Hip/LegFrontUpper", [[0.0, leg_u]])
	_add_rot_track(a, "Hip/LegFrontUpper/LegFrontLower", [[0.0, leg_l]])
	_add_rot_track(a, "Hip/LegBackUpper", [[0.0, leg_u + 0.35]])
	_add_rot_track(a, "Hip/LegBackUpper/LegBackLower", [[0.0, leg_l]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper", [[0.0, arm_f]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper/ArmFrontLower", [[0.0, -0.35]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper", [[0.0, arm_b]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper/ArmBackLower", [[0.0, -0.35]])
	return a


func _anim_sit() -> Animation:
	var a: Animation = Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	var sy: float = _hip_sit_y
	var sbob: float = 5.0 if _is_hero_rig else 1.5
	_add_pos_y_track(a, "Hip", [[0.0, sy], [1.0, sy + sbob], [2.0, sy]])
	_add_rot_track(a, "Hip/Torso", [[0.0, 0.02], [1.0, 0.04], [2.0, 0.02]])
	_add_rot_track(a, "Hip/Torso/Head", [[0.0, 0.0], [1.0, -0.02], [2.0, 0.0]])
	_add_rot_track(a, "Hip/Torso/Scarf", [[0.0, 0.04], [2.0, 0.04]])
	_add_rot_track(a, "Hip/LegFrontUpper", [[0.0, -1.42], [2.0, -1.42]])
	_add_rot_track(a, "Hip/LegFrontUpper/LegFrontLower", [[0.0, 1.42], [2.0, 1.42]])
	_add_rot_track(a, "Hip/LegBackUpper", [[0.0, -1.36], [2.0, -1.36]])
	_add_rot_track(a, "Hip/LegBackUpper/LegBackLower", [[0.0, 1.36], [2.0, 1.36]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper", [[0.0, -0.22], [2.0, -0.22]])
	_add_rot_track(a, "Hip/Torso/ArmFrontUpper/ArmFrontLower", [[0.0, -0.65], [2.0, -0.65]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper", [[0.0, -0.18], [2.0, -0.18]])
	_add_rot_track(a, "Hip/Torso/ArmBackUpper/ArmBackLower", [[0.0, -0.55], [2.0, -0.55]])
	return a


func _ensure_luggage_nodes() -> void:
	if _luggage_root != null:
		return
	_luggage_root = Node2D.new()
	_luggage_root.name = "LuggagePropRoot"
	_luggage_root.visible = false
	add_child(_luggage_root)

	# Ground contact shadow under the rolling suitcase wheels
	_luggage_shadow = Sprite2D.new()
	_luggage_shadow.texture = _shadow.texture if _shadow != null else null
	_luggage_shadow.scale = Vector2(0.42, 0.20)
	_luggage_shadow.z_index = 1
	_luggage_root.add_child(_luggage_shadow)

	# Rolling suitcase pivoted precisely at its telescoping handle grip (120, 26 in 240x440 SVG!)
	_luggage_suitcase = Node2D.new()
	_luggage_suitcase.name = "SuitcaseRollerPivot"
	_luggage_suitcase.z_index = 9
	_luggage_root.add_child(_luggage_suitcase)
	var sp_suit: Sprite2D = Sprite2D.new()
	sp_suit.centered = false
	sp_suit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists("res://assets/intro/prop_suitcase_roller.svg"):
		sp_suit.texture = load("res://assets/intro/prop_suitcase_roller.svg")
	sp_suit.position = Vector2(-120.0, -26.0)
	_luggage_suitcase.add_child(sp_suit)
	_luggage_suitcase.scale = Vector2(0.152, 0.152)

	# Skin-toned curled fingers overlay locking visibly around the telescoping grip bar!
	_luggage_grip_fingers = Polygon2D.new()
	_luggage_grip_fingers.name = "SuitcaseGripFingers"
	_luggage_grip_fingers.color = Color("#F4B878")
	_luggage_grip_fingers.polygon = PackedVector2Array([
		Vector2(-3.2, -1.6), Vector2(3.2, -1.6),
		Vector2(3.6, 2.2), Vector2(1.4, 3.2),
		Vector2(-1.6, 3.2), Vector2(-3.6, 2.2),
	])
	_luggage_grip_fingers.z_index = 14
	_luggage_root.add_child(_luggage_grip_fingers)

	# Second overnight tote bag pivoted precisely at its leather handle arch (110, 26 in 220x240 SVG!)
	_luggage_tote = Node2D.new()
	_luggage_tote.name = "OvernightTotePivot"
	_luggage_tote.z_index = 1
	_luggage_root.add_child(_luggage_tote)
	var sp_tote: Sprite2D = Sprite2D.new()
	sp_tote.centered = false
	sp_tote.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists("res://assets/intro/prop_overnight_tote.svg"):
		sp_tote.texture = load("res://assets/intro/prop_overnight_tote.svg")
	sp_tote.position = Vector2(-110.0, -26.0)
	_luggage_tote.add_child(sp_tote)
	_luggage_tote.scale = Vector2(0.150, 0.150)

	# Crumpled printed rental ad tucked into the protagonist's leading hand during Beat 1C!
	_luggage_ad = Sprite2D.new()
	_luggage_ad.name = "CrumpledRentalAd"
	_luggage_ad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists("res://assets/intro/prop_rental_ad.svg"):
		_luggage_ad.texture = load("res://assets/intro/prop_rental_ad.svg")
	_luggage_ad.scale = Vector2(0.145, 0.145)
	_luggage_ad.z_index = 13
	_luggage_ad.visible = false
	_luggage_root.add_child(_luggage_ad)


func _update_luggage_pose(delta: float) -> void:
	if not is_pulling_luggage or not _is_hero_rig:
		if _luggage_root != null:
			_luggage_root.visible = false
		return

	_ensure_luggage_nodes()
	_luggage_root.visible = true

	var walking: bool = move_speed_ratio > 0.08
	if walking:
		_luggage_phase += delta * (7.8 * clampf(move_speed_ratio, 0.45, 1.35))
	else:
		_luggage_phase += delta * 1.8

	# Override trailing front arm (_b_arm_f_u / _b_arm_f_l) into natural telescoping-handle grip pose
	if _b_arm_f_u != null and _b_arm_f_l != null:
		var walk_pull_bob: float = sin(_luggage_phase) * 0.05 if walking else sin(_luggage_phase) * 0.015
		_b_arm_f_u.rotation = (0.34 if walking else 0.20) + walk_pull_bob
		_b_arm_f_l.rotation = (0.06 if walking else 0.02) - walk_pull_bob * 0.4

	# Override leading back arm (_b_arm_b_u / _b_arm_b_l) for natural overnight tote carry (or checking rental ad!)
	if _b_arm_b_u != null and _b_arm_b_l != null:
		if luggage_checking_ad:
			_b_arm_b_u.rotation = -0.38
			_b_arm_b_l.rotation = -0.78
			if _b_head != null:
				_b_head.rotation = 0.14
		else:
			var tote_sway: float = sin(_luggage_phase + 0.6) * 0.08 if walking else 0.0
			_b_arm_b_u.rotation = -0.08 + tote_sway
			_b_arm_b_l.rotation = -0.10 - tote_sway * 0.35

	# Query LIVE global transforms of the hero's hands after pose override, convert to local rig space!
	var trail_hand_local: Vector2 = to_local(_b_arm_f_l.to_global(Vector2(2.0, 156.0)))
	var lead_hand_local: Vector2 = to_local(_b_arm_b_l.to_global(Vector2(2.0, 156.0)))

	# Exact rigid-body kinematics: keep handle grip LOCKED to trail_hand_local & wheels LOCKED on floor y=0!
	var suit_len: float = 408.0 * 0.152 # 62.016px from grip center to wheel ground contact
	var h_above_ground: float = clampf(-trail_hand_local.y, 18.0, suit_len - 3.0)
	var trail_dx: float = sqrt(maxf(9.0, suit_len * suit_len - h_above_ground * h_above_ground))
	var wheel_x: float = trail_hand_local.x - float(facing) * trail_dx
	var wheel_bounce: float = absf(sin(_luggage_phase)) * 1.4 if walking else 0.0
	var dx_vec: float = wheel_x - trail_hand_local.x
	var dy_vec: float = (-wheel_bounce) - trail_hand_local.y

	_luggage_suitcase.position = trail_hand_local
	_luggage_suitcase.rotation = atan2(-dx_vec, dy_vec)
	_luggage_suitcase.scale = Vector2(float(facing) * 0.152, 0.152)

	_luggage_grip_fingers.position = trail_hand_local
	_luggage_grip_fingers.rotation = _luggage_suitcase.rotation

	if _luggage_shadow != null:
		_luggage_shadow.position = Vector2(wheel_x, 2.0)

	# Overnight tote suspended directly from the protagonist's leading hand with natural momentum swing
	_luggage_tote.position = lead_hand_local
	_luggage_tote.scale = Vector2(float(facing) * 0.150, 0.150)
	var tote_swing: float = (-float(facing) * 0.08 + sin(_luggage_phase) * 0.09) if walking else 0.0
	_luggage_tote.rotation = tote_swing

	# Crumpled rental ad held visibly in leading palm when checking the address
	if _luggage_ad != null:
		_luggage_ad.visible = luggage_checking_ad
		if luggage_checking_ad:
			_luggage_ad.position = lead_hand_local + Vector2(float(facing) * 7.0, -5.0)
			_luggage_ad.rotation = float(facing) * 0.22


func get_luggage_hand_world_pos() -> Vector2:
	if _b_arm_f_l != null:
		return _b_arm_f_l.to_global(Vector2(2.0, 156.0))
	return global_position + Vector2(0.0, -58.0)
