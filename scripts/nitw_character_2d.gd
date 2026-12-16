extends Node2D
## 100% Code-Drawn Night-in-the-Woods style articulated human character rig.
## Zero images/PNGs — smooth 60fps procedural walk, run, jump, fall, sit, blink, talk,
## trailing scarf physics, held drink with steam, and parameterized NPC presets.

const OUTLINE: Color = Color("#1F1815")

var profile: Dictionary = {}
var facing: int = 1 # 1 = right, -1 = left
var move_speed_ratio: float = 0.0 # 0 = idle, 0..1 = walk/run
var is_grounded: bool = true
var vel_y: float = 0.0
var is_sitting: bool = false
var is_talking: bool = false
var held_item: String = "" # "", "coffee", "milk_tea", "rice_bowl", "uncooked_rice"
var look_target_x: float = 0.0
var has_look_target: bool = false

var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _blink_timer: float = 2.4
var _is_blinking: bool = false
var _talk_phase: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _scarf_trail: float = 0.0
var _steam_phase: float = 0.0


static func make_preset(preset_id: String) -> Dictionary:
	match preset_id:
		"player":
			return {
				"id": "player",
				"height": 1.0,
				"skin": Color("#F2C7A2"),
				"hair_color": Color("#2A211E"),
				"hair_style": "bob_parted",
				"jacket": Color("#235D63"), # Teal autumn jacket from reference!
				"shirt": Color("#E8E1D5"),
				"scarf": Color("#A99E8E"),
				"pants": Color("#2E435A"),
				"shoes": Color("#2A2F36"),
				"glasses": false,
				"backpack": Color("#383431"),
				"apron": Color(0, 0, 0, 0),
			}
		"neighbor":
			return {
				"id": "neighbor",
				"height": 1.04,
				"skin": Color("#EAB992"),
				"hair_color": Color("#2E2825"),
				"hair_style": "neat_short",
				"jacket": Color("#70573E"), # Warm brown blazer + mustard knit vest!
				"shirt": Color("#C9963B"),
				"scarf": Color(0, 0, 0, 0),
				"pants": Color("#2A3B4C"),
				"shoes": Color("#5C3A28"),
				"glasses": true,
				"backpack": Color(0, 0, 0, 0),
				"apron": Color(0, 0, 0, 0),
			}
		"student":
			return {
				"id": "student",
				"height": 0.96,
				"skin": Color("#F5CEAE"),
				"hair_color": Color("#33241E"),
				"hair_style": "bob_bangs",
				"jacket": Color("#E6D5BC"), # Cream knit cardigan + sage tee!
				"shirt": Color("#95B89A"),
				"scarf": Color("#C76D52"),
				"pants": Color("#8E7B5E"),
				"shoes": Color("#ECE7DF"),
				"glasses": true,
				"backpack": Color("#D8C7AE"),
				"apron": Color(0, 0, 0, 0),
			}
		"barista":
			return {
				"id": "barista",
				"height": 0.98,
				"skin": Color("#F3CAA6"),
				"hair_color": Color("#2E211C"),
				"hair_style": "ponytail",
				"jacket": Color("#F0EBE1"),
				"shirt": Color("#F0EBE1"),
				"scarf": Color(0, 0, 0, 0),
				"pants": Color("#2B313B"),
				"shoes": Color("#2A2F36"),
				"glasses": false,
				"backpack": Color(0, 0, 0, 0),
				"apron": Color("#263A59"), # Deep navy café apron
			}
		_:
			return make_preset("player")


func setup(p_profile: Dictionary, p_facing: int = 1) -> void:
	profile = p_profile
	facing = 1 if p_facing >= 0 else -1
	name = "NitWChar_" + str(profile.get("id", "npc"))


func trigger_jump_squash() -> void:
	_squash = Vector2(0.84, 1.18)


func trigger_land_squash() -> void:
	_squash = Vector2(1.18, 0.84)


func get_head_top_y() -> float:
	var h: float = float(profile.get("height", 1.0))
	return (-118.0 if is_sitting else -148.0) * h


func _process(delta: float) -> void:
	_idle_time += delta
	_steam_phase += delta * 2.2

	# Smooth squash-and-stretch recovery
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, 12.0 * delta))

	# Walk/run phase
	if not is_sitting and is_grounded and move_speed_ratio > 0.05:
		_walk_phase += delta * (7.5 + move_speed_ratio * 4.5)
	else:
		_walk_phase = lerpf(_walk_phase, 0.0, minf(1.0, 10.0 * delta))

	# Scarf wind trail
	var target_trail: float = (move_speed_ratio * 18.0 + sin(_idle_time * 3.0) * 3.5)
	_scarf_trail = lerpf(_scarf_trail, target_trail, minf(1.0, 8.0 * delta))

	# Natural blinking
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		if _is_blinking:
			_is_blinking = false
			_blink_timer = randf_range(2.2, 4.8)
		else:
			_is_blinking = true
			_blink_timer = 0.11

	if is_talking:
		_talk_phase += delta * 14.0
	else:
		_talk_phase = 0.0

	queue_redraw()


func _draw() -> void:
	if profile.is_empty():
		return

	var h_sc: float = float(profile.get("height", 1.0))
	var f: float = float(facing)
	var breath: float = sin(_idle_time * 2.3) * 1.4
	var lean_x: float = f * move_speed_ratio * 5.0 if (is_grounded and not is_sitting) else 0.0

	# Grounded soft shadow
	if is_grounded or is_sitting:
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 24.0 * h_sc, Color(0.08, 0.06, 0.05, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Apply squash & stretch anchored at feet (0, 0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_squash.x * h_sc, _squash.y * h_sc))

	var skin: Color = profile["skin"]
	var hair_c: Color = profile["hair_color"]
	var jacket_c: Color = profile["jacket"]
	var shirt_c: Color = profile["shirt"]
	var scarf_c: Color = profile["scarf"]
	var pants_c: Color = profile["pants"]
	var shoes_c: Color = profile["shoes"]
	var pack_c: Color = profile["backpack"]
	var apron_c: Color = profile["apron"]

	# Stride & limb kinematics
	var stride: float = sin(_walk_phase) * minf(1.0, move_speed_ratio * 1.3)
	var bounce: float = absf(cos(_walk_phase)) * 4.5 * minf(1.0, move_speed_ratio) if (is_grounded and not is_sitting) else 0.0
	var hip_y: float = (-40.0 if is_sitting else -56.0) - bounce
	var shoulder_y: float = hip_y - 46.0 + breath
	var head_center: Vector2 = Vector2(lean_x * 1.15, shoulder_y - 23.0)

	# 1. Backpack (behind torso)
	if pack_c.a > 0.05:
		var bp_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-15.0 * f + lean_x * 0.6, shoulder_y + 2.0),
			Vector2(-24.0 * f + lean_x * 0.6, shoulder_y + 10.0),
			Vector2(-22.0 * f + lean_x * 0.5, hip_y - 2.0),
			Vector2(-10.0 * f + lean_x * 0.5, hip_y - 2.0),
		])
		_poly_outlined(bp_pts, pack_c)

	# 2. Back Arm
	var back_arm_ang: float = -stride * 0.55 if not is_sitting else 0.25
	if not is_grounded:
		back_arm_ang = -0.65
	_draw_arm(Vector2(lean_x * 0.6 - 5.0 * f, shoulder_y + 6.0), back_arm_ang, f, jacket_c.darkened(0.14), skin.darkened(0.08), false)

	# 3. Back Leg + Front Leg
	if is_sitting:
		_draw_leg_sitting(Vector2(-3.0 * f, hip_y), f, pants_c.darkened(0.12), shoes_c.darkened(0.12))
		_draw_leg_sitting(Vector2(4.0 * f, hip_y), f, pants_c, shoes_c)
	else:
		var leg_b: float = -stride * 0.65 if is_grounded else -0.35
		var leg_f: float = stride * 0.65 if is_grounded else 0.45
		_draw_leg(Vector2(-4.0 * f, hip_y), leg_b, f, pants_c.darkened(0.14), shoes_c.darkened(0.12))
		_draw_leg(Vector2(4.0 * f, hip_y), leg_f, f, pants_c, shoes_c)

	# 4. Torso (NitW crisp tapered trapezoid coat + inner shirt panel)
	var torso_pts: PackedVector2Array = PackedVector2Array([
		Vector2(-13.0 + lean_x, shoulder_y),
		Vector2(13.0 + lean_x, shoulder_y),
		Vector2(16.0 + lean_x * 0.4, hip_y + 6.0),
		Vector2(-16.0 + lean_x * 0.4, hip_y + 6.0),
	])
	_poly_outlined(torso_pts, jacket_c)

	# Inner shirt / knit vest stripe on front side
	var shirt_pts: PackedVector2Array = PackedVector2Array([
		Vector2((2.0 if f > 0 else -8.0) + lean_x, shoulder_y + 1.0),
		Vector2((9.0 if f > 0 else -1.0) + lean_x, shoulder_y + 1.0),
		Vector2((10.0 if f > 0 else -2.0) + lean_x * 0.5, hip_y + 4.0),
		Vector2((1.0 if f > 0 else -9.0) + lean_x * 0.5, hip_y + 4.0),
	])
	draw_colored_polygon(shirt_pts, shirt_c)

	# Optional Café Apron (Barista)
	if apron_c.a > 0.05:
		var ap_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-11.0 + lean_x * 0.7, shoulder_y + 12.0),
			Vector2(11.0 + lean_x * 0.7, shoulder_y + 12.0),
			Vector2(14.0 + lean_x * 0.3, hip_y + 16.0),
			Vector2(-14.0 + lean_x * 0.3, hip_y + 16.0),
		])
		_poly_outlined(ap_pts, apron_c)

	# Optional Cozy Scarf (with trailing tail!)
	if scarf_c.a > 0.05:
		var tail_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-6.0 * f + lean_x, shoulder_y + 2.0),
			Vector2((-14.0 - _scarf_trail) * f + lean_x, shoulder_y + 14.0),
			Vector2((-8.0 - _scarf_trail * 0.8) * f + lean_x, shoulder_y + 21.0),
			Vector2(-2.0 * f + lean_x, shoulder_y + 8.0),
		])
		_poly_outlined(tail_pts, scarf_c.darkened(0.08))
		var collar: Rect2 = Rect2(lean_x - 13.0, shoulder_y - 3.0, 26.0, 10.0)
		draw_rect(collar, scarf_c)
		draw_rect(collar, OUTLINE, false, 1.8)

	# 5. Neck + Head + Hair + Expressive NitW Face
	draw_rect(Rect2(head_center.x - 4.0, shoulder_y - 9.0, 8.0, 10.0), skin.darkened(0.08))
	_draw_head(head_center, f, skin, hair_c, str(profile.get("hair_style", "bob_parted")), bool(profile.get("glasses", false)))

	# 6. Front Arm (raises naturally when holding coffee / milk tea / rice!)
	var holding: bool = not held_item.is_empty()
	var front_arm_ang: float = 0.0
	if holding:
		front_arm_ang = -0.68
	elif is_sitting:
		front_arm_ang = -0.35
	elif not is_grounded:
		front_arm_ang = 0.55
	else:
		front_arm_ang = stride * 0.55
	var hand_pos: Vector2 = _draw_arm(Vector2(lean_x * 0.7 + 4.0 * f, shoulder_y + 6.0), front_arm_ang, f, jacket_c, skin, holding)

	# 7. Held Item (100% vector coffee cup / boba milk tea / steamed rice bowl + steam!)
	if holding:
		_draw_held_item(hand_pos + Vector2(5.0 * f, -4.0), held_item)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_leg(hip: Vector2, ang: float, f: float, pants_c: Color, shoe_c: Color) -> void:
	var knee: Vector2 = hip + Vector2(sin(ang) * 24.0 * f, cos(ang) * 26.0)
	var foot: Vector2 = knee + Vector2(sin(ang * 0.65) * 22.0 * f, maxf(14.0, cos(ang * 0.65) * 26.0))
	foot.y = minf(foot.y, -4.0)
	draw_line(hip, knee, OUTLINE, 13.0, true)
	draw_line(knee, foot, OUTLINE, 11.5, true)
	draw_line(hip, knee, pants_c, 9.5, true)
	draw_line(knee, foot, pants_c, 8.2, true)
	# Crisp shoe
	var shoe_pts: PackedVector2Array = PackedVector2Array([
		foot + Vector2(-5.0 * f, -3.0),
		foot + Vector2(11.0 * f, -1.0),
		foot + Vector2(12.0 * f, 4.5),
		foot + Vector2(-6.0 * f, 4.5),
	])
	_poly_outlined(shoe_pts, shoe_c)


func _draw_leg_sitting(hip: Vector2, f: float, pants_c: Color, shoe_c: Color) -> void:
	var knee: Vector2 = hip + Vector2(22.0 * f, 3.0)
	var foot: Vector2 = knee + Vector2(2.0 * f, 32.0)
	draw_line(hip, knee, OUTLINE, 13.0, true)
	draw_line(knee, foot, OUTLINE, 11.5, true)
	draw_line(hip, knee, pants_c, 9.5, true)
	draw_line(knee, foot, pants_c, 8.2, true)
	var shoe_pts: PackedVector2Array = PackedVector2Array([
		foot + Vector2(-4.0 * f, -2.0),
		foot + Vector2(11.0 * f, -1.0),
		foot + Vector2(12.0 * f, 4.5),
		foot + Vector2(-5.0 * f, 4.5),
	])
	_poly_outlined(shoe_pts, shoe_c)


func _draw_arm(shoulder: Vector2, ang: float, f: float, sleeve_c: Color, skin_c: Color, bent_up: bool) -> Vector2:
	var elbow: Vector2 = shoulder + Vector2(sin(ang) * 18.0 * f, cos(ang) * 19.0)
	var hand: Vector2
	if bent_up:
		hand = elbow + Vector2(16.0 * f, -8.0)
	else:
		hand = elbow + Vector2(sin(ang * 1.1) * 16.0 * f, cos(ang * 1.1) * 17.0)
	draw_line(shoulder, elbow, OUTLINE, 10.8, true)
	draw_line(elbow, hand, OUTLINE, 9.8, true)
	draw_line(shoulder, elbow, sleeve_c, 7.6, true)
	draw_line(elbow, hand, sleeve_c, 6.8, true)
	draw_circle(hand, 4.6, OUTLINE)
	draw_circle(hand, 3.3, skin_c)
	return hand


func _draw_head(c: Vector2, f: float, skin: Color, hair_c: Color, hair_style: String, has_glasses: bool) -> void:
	# Back hair silhouette
	if hair_style == "bob_parted" or hair_style == "bob_bangs":
		var back_h: PackedVector2Array = PackedVector2Array([
			c + Vector2(-17.0 * f, -12.0),
			c + Vector2(8.0 * f, -18.0),
			c + Vector2(16.0 * f, -4.0),
			c + Vector2(-18.0 * f, 15.0),
			c + Vector2(-20.0 * f, 2.0),
		])
		_poly_outlined(back_h, hair_c)
	elif hair_style == "ponytail":
		var pt: PackedVector2Array = PackedVector2Array([
			c + Vector2(-14.0 * f, -4.0),
			c + Vector2(-24.0 * f, 2.0),
			c + Vector2(-21.0 * f, 16.0),
			c + Vector2(-13.0 * f, 8.0),
		])
		_poly_outlined(pt, hair_c)

	# Head oval
	draw_circle(c, 16.2, OUTLINE)
	draw_circle(c, 14.4, skin)

	# Subtle warm cheek blush (NitW cozy touch)
	draw_circle(c + Vector2(6.5 * f, 3.8), 3.2, Color(0.92, 0.50, 0.44, 0.35))

	# Top hair cap & bangs
	var top_h: PackedVector2Array = PackedVector2Array([
		c + Vector2(-16.0 * f, -3.0),
		c + Vector2(-14.0 * f, -15.0),
		c + Vector2(0.0, -18.5),
		c + Vector2(14.0 * f, -14.0),
		c + Vector2(15.0 * f, -5.0),
		c + Vector2(4.0 * f, -8.5),
		c + Vector2(-6.0 * f, -6.0),
	])
	_poly_outlined(top_h, hair_c)

	# Expressive NitW Eyes (blink + slight look direction)
	var e1: Vector2 = c + Vector2(3.5 * f, -1.0)
	var e2: Vector2 = c + Vector2(10.5 * f, -1.0)
	if _is_blinking:
		draw_line(e1 + Vector2(-2.2, 0.0), e1 + Vector2(2.2, 0.0), OUTLINE, 2.0, true)
		draw_line(e2 + Vector2(-2.2, 0.0), e2 + Vector2(2.2, 0.0), OUTLINE, 2.0, true)
	else:
		draw_circle(e1, 2.2, OUTLINE)
		draw_circle(e2, 2.2, OUTLINE)
		draw_circle(e1 + Vector2(0.6 * f, -0.7), 0.75, Color.WHITE)
		draw_circle(e2 + Vector2(0.6 * f, -0.7), 0.75, Color.WHITE)

	# Optional glasses
	if has_glasses:
		draw_arc(e1, 4.2, 0.0, TAU, 14, OUTLINE, 1.4, true)
		draw_arc(e2, 4.2, 0.0, TAU, 14, OUTLINE, 1.4, true)
		draw_line(e1 + Vector2(4.2 * f, 0.0), e2 - Vector2(4.2 * f, 0.0), OUTLINE, 1.4)

	# Mouth (warm smile or animated talking oval)
	var mouth_c: Vector2 = c + Vector2(7.0 * f, 6.2)
	if is_talking and sin(_talk_phase) > 0.0:
		draw_circle(mouth_c, 2.6, Color("#7F3B36"))
		draw_arc(mouth_c, 2.6, 0.0, TAU, 10, OUTLINE, 1.2)
	else:
		draw_arc(mouth_c + Vector2(0.0, -1.5), 3.4, 0.25, PI - 0.25, 8, OUTLINE, 1.6, true)


func _draw_held_item(pos: Vector2, item: String) -> void:
	match item:
		"coffee", "milk_tea":
			var body_c: Color = Color("#F8FAFC") if item == "coffee" else Color("#F5D0A9")
			var sleeve_c: Color = Color("#A47148") if item == "coffee" else Color("#EC4899")
			var cup_pts: PackedVector2Array = PackedVector2Array([
				pos + Vector2(-5.5, -8.0), pos + Vector2(5.5, -8.0),
				pos + Vector2(4.2, 7.0), pos + Vector2(-4.2, 7.0),
			])
			_poly_outlined(cup_pts, body_c)
			draw_rect(Rect2(pos.x - 4.8, pos.y - 2.5, 9.6, 5.5), sleeve_c)
			draw_rect(Rect2(pos.x - 6.2, pos.y - 10.5, 12.4, 3.0), Color("#262B35"))
			# Gentle rising steam curl
			for i: int in range(2):
				var sy: float = fmod(_steam_phase + float(i) * 0.5, 1.0)
				var sx: float = sin(_steam_phase * 2.5 + float(i) * 2.0) * 3.0
				draw_circle(pos + Vector2(sx, -13.0 - sy * 16.0), 2.8 - sy * 1.2, Color(1.0, 1.0, 1.0, (1.0 - sy) * 0.55))
		"rice_bowl", "cooked_rice", "uncooked_rice":
			var bowl_c: Color = Color("#3B82F6") if item != "uncooked_rice" else Color("#D6C3A5")
			draw_arc(pos + Vector2(0.0, 1.0), 8.5, 0.0, PI, 12, bowl_c, 7.0)
			draw_circle(pos + Vector2(0.0, -2.0), 6.2, Color("#FFFDF7"))


func _poly_outlined(pts: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(pts, fill)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, OUTLINE, 1.8, true)
