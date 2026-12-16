extends CharacterBody2D

const MOVE_SPEED: float = 240.0

var is_active: bool = false
var skin_color: Color = Color("#F5C6A5")
var hair_color: Color = Color("#2C221E")
var shirt_color: Color = Color("#2B7DE9")
var pants_color: Color = Color("#334155")
var held_item: String = ""

var _rig: _HumanoidRig
var _plumbob: Polygon2D
var _collision_shape: CollisionShape2D
var _anim_time: float = 0.0
var _base_plumbob_y: float = -66.0
var _facing: Vector2 = Vector2(0.0, 1.0)

var _interact_timer: float = 0.0
var _is_sitting: bool = false
var _walk_target: Vector2 = Vector2.ZERO
var _has_walk_target: bool = false
var _walk_callback: Callable = Callable()


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	y_sort_enabled = true

	_collision_shape = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 14.0
	_collision_shape.shape = circle
	_collision_shape.position = Vector2(0.0, -4.0)
	add_child(_collision_shape)

	_rig = _HumanoidRig.new(self)
	add_child(_rig)

	_plumbob = Polygon2D.new()
	_plumbob.polygon = PackedVector2Array([
		Vector2(0.0, -10.0),
		Vector2(6.0, 0.0),
		Vector2(0.0, 10.0),
		Vector2(-6.0, 0.0),
	])
	_plumbob.color = Color("#39D353")
	_plumbob.position = Vector2(0.0, _base_plumbob_y)
	_plumbob.z_index = 20
	add_child(_plumbob)

	set_active(false)


func set_active(active: bool) -> void:
	is_active = active
	visible = active
	if _collision_shape != null:
		_collision_shape.disabled = not active or _is_sitting
	if not active:
		velocity = Vector2.ZERO
		_has_walk_target = false


func set_appearance(p_skin: Color, p_hair: Color, p_shirt: Color, p_pants: Color) -> void:
	skin_color = p_skin
	hair_color = p_hair
	shirt_color = p_shirt
	pants_color = p_pants
	if _rig != null:
		_rig.queue_redraw_all()


func set_held_item(item_name: String) -> void:
	held_item = item_name
	if _rig != null:
		_rig.queue_redraw_all()


func get_held_item() -> String:
	return held_item


func play_interact_anim() -> void:
	_interact_timer = 0.55


func set_sitting(sitting: bool, seat_world_pos: Vector2 = Vector2.ZERO) -> void:
	_is_sitting = sitting
	if _collision_shape != null:
		_collision_shape.disabled = not is_active or _is_sitting
	if sitting:
		_has_walk_target = false
		velocity = Vector2.ZERO
		global_position = seat_world_pos
		_facing = Vector2(0.0, 1.0)
	if _rig != null:
		_rig.queue_redraw_all()


func is_sitting() -> bool:
	return _is_sitting


func walk_to(target_pos: Vector2, on_arrived: Callable = Callable()) -> void:
	if _is_sitting:
		set_sitting(false)
	_walk_target = target_pos
	_has_walk_target = true
	_walk_callback = on_arrived


func _physics_process(delta: float) -> void:
	if not is_active:
		return

	_anim_time += delta
	if _interact_timer > 0.0:
		_interact_timer = maxf(0.0, _interact_timer - delta)

	var sit_offset: float = 8.0 if _is_sitting else 0.0
	_plumbob.position.y = _base_plumbob_y + sit_offset + sin(_anim_time * 3.5) * 3.0

	var input_vec: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		input_vec.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		input_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		input_vec.y += 1.0

	if input_vec.length_squared() > 0.0:
		if _is_sitting:
			set_sitting(false)
		_has_walk_target = false
		input_vec = input_vec.normalized()
		_facing = input_vec
		velocity = input_vec * MOVE_SPEED
	elif _has_walk_target:
		var to_target: Vector2 = _walk_target - global_position
		var dist: float = to_target.length()
		if dist <= 10.0:
			_has_walk_target = false
			velocity = Vector2.ZERO
			if dist > 0.5:
				_facing = to_target.normalized()
			if _walk_callback.is_valid():
				var cb: Callable = _walk_callback
				_walk_callback = Callable()
				cb.call()
		else:
			var dir: Vector2 = to_target / dist
			_facing = dir
			velocity = dir * MOVE_SPEED
	else:
		velocity = Vector2.ZERO

	if not _is_sitting:
		move_and_slide()

	var is_moving: bool = velocity.length_squared() > 25.0
	_rig.update_pose(_anim_time, _facing, is_moving, _interact_timer, _is_sitting)


class _HumanoidRig extends Node2D:
	var _owner_sim: CharacterBody2D
	var _shadow: Node2D
	var _leg_l: Node2D
	var _leg_r: Node2D
	var _torso: Node2D
	var _arm_l: Node2D
	var _arm_r: Node2D
	var _head: Node2D
	var _face: Node2D
	var _held_node: Node2D

	var _facing: Vector2 = Vector2(0.0, 1.0)
	var _blink: float = 0.0

	func _init(owner_sim: CharacterBody2D) -> void:
		_owner_sim = owner_sim

	func _ready() -> void:
		_shadow = _PartDraw.new(func(c: CanvasItem) -> void:
			c.draw_circle(Vector2(0.0, 0.0), 14.0, Color(0.0, 0.0, 0.0, 0.24))
			c.draw_circle(Vector2(0.0, 0.0), 9.0, Color(0.0, 0.0, 0.0, 0.16))
		)
		_shadow.scale = Vector2(1.15, 0.55)
		add_child(_shadow)

		_leg_l = _PartDraw.new(_draw_leg)
		_leg_l.position = Vector2(-4.5, -16.0)
		add_child(_leg_l)

		_leg_r = _PartDraw.new(_draw_leg)
		_leg_r.position = Vector2(4.5, -16.0)
		add_child(_leg_r)

		_arm_l = _PartDraw.new(_draw_arm)
		_arm_l.position = Vector2(-10.5, -31.0)
		add_child(_arm_l)

		_torso = _PartDraw.new(_draw_torso)
		_torso.position = Vector2(0.0, -24.0)
		add_child(_torso)

		_arm_r = _PartDraw.new(_draw_arm)
		_arm_r.position = Vector2(10.5, -31.0)
		add_child(_arm_r)

		_head = _PartDraw.new(_draw_head)
		_head.position = Vector2(0.0, -42.0)
		add_child(_head)

		_face = _PartDraw.new(_draw_face)
		_head.add_child(_face)

		_held_node = _PartDraw.new(_draw_held_item)
		_held_node.position = Vector2(0.0, -22.0)
		add_child(_held_node)

	func queue_redraw_all() -> void:
		for ch: Node in [_leg_l, _leg_r, _arm_l, _arm_r, _torso, _head, _face, _held_node]:
			if ch != null:
				ch.queue_redraw()

	func update_pose(t: float, facing: Vector2, is_moving: bool, interact_t: float, is_sitting: bool) -> void:
		_facing = facing
		var blink_cycle: float = fmod(t, 4.2)
		var new_blink: float = 1.0 if blink_cycle > 4.05 else 0.0
		if new_blink != _blink:
			_blink = new_blink
			_face.queue_redraw()

		var stride: float = sin(t * 11.0) if is_moving else 0.0
		var bob: float = absf(sin(t * 11.0)) * -2.2 if is_moving else sin(t * 2.4) * 0.8
		var sit_y: float = 8.0 if is_sitting else 0.0

		var facing_up: bool = facing.y < -0.25
		_face.visible = not facing_up

		if is_sitting:
			_leg_l.rotation = -0.55
			_leg_r.rotation = 0.55
			_leg_l.position = Vector2(-5.0, -10.0 + sit_y)
			_leg_r.position = Vector2(5.0, -10.0 + sit_y)
		else:
			_leg_l.rotation = stride * 0.42
			_leg_r.rotation = -stride * 0.42
			_leg_l.position = Vector2(-4.5, -16.0)
			_leg_r.position = Vector2(4.5, -16.0)

		_torso.position = Vector2(0.0, -24.0 + bob + sit_y)
		_head.position = Vector2(facing.x * 1.2, -42.0 + bob * 1.1 + sit_y)

		var has_item: bool = not _owner_sim.held_item.is_empty()
		if interact_t > 0.0:
			var reach: float = sin(interact_t * PI * 3.5) * 0.65
			_arm_l.rotation = -0.8 - reach * 0.4
			_arm_r.rotation = 0.8 + reach * 0.4
		elif has_item:
			_arm_l.rotation = -0.55 + stride * 0.1
			_arm_r.rotation = 0.55 - stride * 0.1
		else:
			_arm_l.rotation = -stride * 0.38 + sin(t * 2.4) * 0.04
			_arm_r.rotation = stride * 0.38 - sin(t * 2.4) * 0.04

		_arm_l.position = Vector2(-10.5, -31.0 + bob + sit_y)
		_arm_r.position = Vector2(10.5, -31.0 + bob + sit_y)

		var hold_dir: Vector2 = facing.normalized() * 6.0
		_held_node.position = Vector2(hold_dir.x, -23.0 + bob + sit_y + hold_dir.y * 0.35)
		_held_node.visible = has_item
		_face.queue_redraw()

	func _draw_leg(c: CanvasItem) -> void:
		var pants: Color = _owner_sim.pants_color
		c.draw_rect(Rect2(-3.2, 0.0, 6.4, 12.0), pants)
		c.draw_rect(Rect2(-3.2, 0.0, 2.2, 12.0), pants.lightened(0.12))
		c.draw_rect(Rect2(-3.6, 11.0, 7.6, 5.0), Color("#1F2937"))
		c.draw_rect(Rect2(-3.6, 14.5, 7.6, 1.5), Color("#E2E8F0"))

	func _draw_arm(c: CanvasItem) -> void:
		var sleeve: Color = _owner_sim.shirt_color.darkened(0.08)
		var skin: Color = _owner_sim.skin_color
		c.draw_rect(Rect2(-2.6, 0.0, 5.2, 10.0), sleeve)
		c.draw_circle(Vector2(0.0, 12.0), 2.8, skin)

	func _draw_torso(c: CanvasItem) -> void:
		var shirt: Color = _owner_sim.shirt_color
		c.draw_rect(Rect2(-9.5, -9.5, 19.0, 19.0), shirt.darkened(0.28))
		c.draw_rect(Rect2(-8.5, -8.5, 17.0, 17.0), shirt)
		c.draw_rect(Rect2(-7.5, -8.5, 6.0, 16.0), shirt.lightened(0.14))
		c.draw_polygon(PackedVector2Array([Vector2(-4.0, -8.5), Vector2(4.0, -8.5), Vector2(0.0, -4.0)]), PackedColorArray([Color.WHITE, Color.WHITE, Color("#E2E8F0")]))

	func _draw_head(c: CanvasItem) -> void:
		var skin: Color = _owner_sim.skin_color
		var hair: Color = _owner_sim.hair_color
		c.draw_rect(Rect2(-3.0, 6.0, 6.0, 5.0), skin.darkened(0.08))
		c.draw_circle(Vector2(-9.5, 0.0), 2.5, skin.darkened(0.06))
		c.draw_circle(Vector2(9.5, 0.0), 2.5, skin.darkened(0.06))
		c.draw_circle(Vector2(0.0, -1.0), 11.0, hair)
		c.draw_circle(Vector2(0.0, 0.5), 9.2, skin)
		c.draw_circle(Vector2(0.0, -5.5), 8.8, hair)
		c.draw_rect(Rect2(-8.5, -9.0, 17.0, 5.0), hair)

	func _draw_face(c: CanvasItem) -> void:
		var eye_off: Vector2 = _facing.normalized() * 2.2
		if _blink > 0.5:
			c.draw_line(Vector2(-5.0, 0.0) + eye_off, Vector2(-1.5, 0.0) + eye_off, Color("#1F2937"), 1.6)
			c.draw_line(Vector2(1.5, 0.0) + eye_off, Vector2(5.0, 0.0) + eye_off, Color("#1F2937"), 1.6)
		else:
			c.draw_circle(Vector2(-3.2, 0.0) + eye_off, 1.6, Color("#1F2937"))
			c.draw_circle(Vector2(3.2, 0.0) + eye_off, 1.6, Color("#1F2937"))
			c.draw_circle(Vector2(-3.6, -0.5) + eye_off, 0.5, Color.WHITE)
			c.draw_circle(Vector2(2.8, -0.5) + eye_off, 0.5, Color.WHITE)
		c.draw_line(Vector2(-2.0, 4.2) + eye_off * 0.7, Vector2(2.0, 4.2) + eye_off * 0.7, Color("#9F4A3B"), 1.3)

	func _draw_held_item(c: CanvasItem) -> void:
		match _owner_sim.held_item:
			"uncooked_rice":
				c.draw_rect(Rect2(-6.0, -7.0, 12.0, 14.0), Color("#FAF7F2"))
				c.draw_rect(Rect2(-6.0, -7.0, 12.0, 14.0), Color("#DC2626"), false, 1.4)
				c.draw_rect(Rect2(-4.0, -3.0, 8.0, 5.0), Color("#DC2626"))
			"cooked_rice":
				c.draw_circle(Vector2(0.0, 1.0), 6.5, Color("#F8FAFC"))
				c.draw_circle(Vector2(0.0, -1.0), 4.8, Color.WHITE)
				c.draw_line(Vector2(-2.0, -5.0), Vector2(3.0, -9.0), Color("#92400E"), 1.3)
			"coffee", "milk_tea":
				c.draw_rect(Rect2(-4.0, -6.0, 8.0, 11.0), Color("#1B3C87") if _owner_sim.held_item == "coffee" else Color("#FDE68A"))
				c.draw_rect(Rect2(-4.5, -7.5, 9.0, 2.5), Color.WHITE)
				c.draw_line(Vector2(1.5, -7.5), Vector2(3.0, -12.0), Color("#DC2626"), 1.4)
			"snack":
				c.draw_rect(Rect2(-4.0, -5.0, 8.0, 10.0), Color("#38BDF8"))
				c.draw_rect(Rect2(-4.0, -2.0, 8.0, 3.0), Color.WHITE)


class _PartDraw extends Node2D:
	var _draw_fn: Callable

	func _init(draw_fn: Callable) -> void:
		_draw_fn = draw_fn

	func _draw() -> void:
		if _draw_fn.is_valid():
			_draw_fn.call(self)
