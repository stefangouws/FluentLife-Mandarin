extends StaticBody2D

const Interactables = preload("res://scripts/interactables.gd")
const LightingMaterials = preload("res://scripts/lighting_materials.gd")

signal cooking_finished(node: Node2D)
signal brewing_finished(node: Node2D, drink_type: String)

var item_id: String = ""
var tint_color: Color = Color.WHITE
var is_open: bool = false
var is_highlighted: bool = false
var wall_seg_id: int = -1

# Multi-step appliance & door states
var cooker_state: String = "idle" # idle | cooking | cooked
var cook_timer: float = 0.0
var cook_duration: float = 4.0
var is_brewing: bool = false
var brew_timer: float = 0.0
var brew_duration: float = 2.6
var brew_type: String = "coffee"

var _collision_shape: CollisionShape2D
var _ao_shadow_sprite: Sprite2D
var _surface_sprite: Sprite2D
var _point_light: PointLight2D

var _door_progress: float = 0.0
var _open_progress: float = 0.0
var _lid_progress: float = 0.0
var _pulse_time: float = 0.0
var _anim_time: float = 0.0
var _door_tween: Tween = null


func setup(p_item_id: String, p_pos: Vector2, p_rot_rad: float = 0.0, p_tint: Color = Color.WHITE, p_wall_seg_id: int = -1) -> void:
	item_id = p_item_id
	position = p_pos
	rotation = p_rot_rad
	wall_seg_id = p_wall_seg_id

	var data: Dictionary = Interactables.get_item_data(item_id)
	tint_color = p_tint if p_tint != Color.WHITE else Interactables.get_default_swatch(item_id)
	var is_solid: bool = bool(data.get("solid", true))

	collision_layer = 1
	collision_mask = 0

	_collision_shape = CollisionShape2D.new()
	var rect_shape: RectangleShape2D = RectangleShape2D.new()
	if bool(data.get("wall_mounted", false)):
		rect_shape.size = Vector2(50.0, 14.0)
		z_index = 4
	elif item_id == "rug":
		rect_shape.size = Vector2(20.0, 20.0)
		z_index = 1
	elif item_id == "lantern" or item_id == "pendant_light":
		rect_shape.size = Vector2(20.0, 20.0)
		z_index = 9
	elif item_id == "tree" or item_id == "street_lamp":
		rect_shape.size = Vector2(22.0, 22.0)
		z_index = 6
	else:
		rect_shape.size = Vector2(46.0, 42.0)
		z_index = 3

	_collision_shape.shape = rect_shape
	_collision_shape.disabled = not is_solid
	add_child(_collision_shape)

	# Grounded AO & soft drop shadow pass for non-wall, non-rug props
	if item_id != "rug" and not bool(data.get("wall_mounted", false)):
		_ao_shadow_sprite = Sprite2D.new()
		_ao_shadow_sprite.texture = LightingMaterials.get_ao_blob_texture()
		_ao_shadow_sprite.position = Vector2(3.0, 6.0)
		_ao_shadow_sprite.scale = Vector2(1.1, 0.9)
		_ao_shadow_sprite.z_index = -1
		add_child(_ao_shadow_sprite)

	# CanvasTexture normal + specular surface layer for 2D lighting response
	var mat_kind: String = Interactables.get_material_kind(item_id)
	_surface_sprite = Sprite2D.new()
	_surface_sprite.texture = LightingMaterials.get_surface_canvas_texture(mat_kind)
	_surface_sprite.modulate = Color(1.0, 1.0, 1.0, 0.08)
	_surface_sprite.scale = Vector2(1.4, 1.4)
	add_child(_surface_sprite)

	_setup_point_light()
	queue_redraw()


func _setup_point_light() -> void:
	match item_id:
		"lantern":
			_point_light = PointLight2D.new()
			_point_light.texture = LightingMaterials.get_radial_light_texture(256, 1.7)
			_point_light.color = Color("#FF5A36")
			_point_light.energy = 1.15
			_point_light.texture_scale = 1.15
			add_child(_point_light)
		"street_lamp":
			_point_light = PointLight2D.new()
			_point_light.texture = LightingMaterials.get_radial_light_texture(256, 1.6)
			_point_light.color = Color("#FFE39F")
			_point_light.energy = 1.10
			_point_light.texture_scale = 1.55
			add_child(_point_light)
		"pendant_light":
			_point_light = PointLight2D.new()
			_point_light.texture = LightingMaterials.get_radial_light_texture(256, 1.6)
			_point_light.color = Color("#FFD58A")
			_point_light.energy = 1.05
			_point_light.texture_scale = 1.30
			add_child(_point_light)
		"fridge", "display_case", "rice_cooker":
			_point_light = PointLight2D.new()
			_point_light.texture = LightingMaterials.get_radial_light_texture(128, 1.8)
			_point_light.color = Color("#BAE6FD") if item_id != "rice_cooker" else Color("#FF7A45")
			_point_light.energy = 0.55 if item_id == "display_case" else 0.0
			_point_light.texture_scale = 0.85
			add_child(_point_light)


func set_highlighted(active: bool) -> void:
	if is_highlighted != active:
		is_highlighted = active
		queue_redraw()


func set_door_open(open_state: bool) -> void:
	var data: Dictionary = Interactables.get_item_data(item_id)
	is_open = open_state
	if bool(data.get("is_door", false)) and bool(data.get("solid", true)):
		_collision_shape.disabled = is_open
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var target: float = 1.0 if is_open else 0.0
	if bool(data.get("is_door", false)):
		_door_tween.tween_method(func(v: float) -> void:
			_door_progress = v
			queue_redraw()
		, _door_progress, target, 0.38)
	else:
		_door_tween.tween_method(func(v: float) -> void:
			_open_progress = v
			queue_redraw()
		, _open_progress, target, 0.32)


func animate_lid_peek() -> void:
	var tw: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		_lid_progress = v
		queue_redraw()
	, _lid_progress, 1.0, 0.25)
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float) -> void:
		_lid_progress = v
		queue_redraw()
	, 1.0, 0.0, 0.25)


func animate_door_peek() -> void:
	set_door_open(true)
	var tw: Tween = create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void: set_door_open(false))


func start_cooking_rice() -> void:
	cooker_state = "cooking"
	cook_timer = 0.0
	animate_lid_peek()
	queue_redraw()


func start_brewing(d_type: String) -> void:
	is_brewing = true
	brew_timer = 0.0
	brew_type = d_type
	queue_redraw()


func get_available_actions(held_item: String) -> Array[Dictionary]:
	var data: Dictionary = Interactables.get_item_data(item_id)
	var actions: Array[Dictionary] = []

	if bool(data.get("is_door", false)) and bool(data.get("solid", true)):
		var lbl: String = "Close Door (关门)" if is_open else "Open Door (开门)"
		actions.append({"id": "toggle_door", "label": lbl})
		return actions

	match item_id:
		"kitchen_cupboard", "wall_cabinet":
			actions.append({"id": "get_rice", "label": "Get Uncooked Rice (拿生米)"})
		"rice_cooker":
			if cooker_state == "idle":
				if held_item == "uncooked_rice":
					actions.append({"id": "cook_rice", "label": "Add Rice & Cook (加米煮饭)"})
				else:
					actions.append({"id": "need_rice_hint", "label": "Need Uncooked Rice from Cupboard"})
			elif cooker_state == "cooking":
				var pct: int = int((cook_timer / cook_duration) * 100.0)
				actions.append({"id": "cooking_wait", "label": "Cooking Rice... %d%%" % pct})
			elif cooker_state == "cooked":
				actions.append({"id": "serve_rice", "label": "Serve & Eat Rice (盛饭吃)"})
		"fridge":
			actions.append({"id": "grab_snack", "label": "Grab Cold Drink & Snack (拿冷饮)"})
			actions.append({"id": "toggle_fridge", "label": "Close Fridge" if is_open else "Open Fridge"})
		"stool", "bistro_set", "sofa":
			actions.append({"id": "sit_rest", "label": "Sit & Rest (坐下休息)"})
		"bed":
			actions.append({"id": "sit_rest", "label": "Rest / Nap (休息睡觉)"})
		"cafe_counter", "luckin_machine":
			if is_brewing:
				actions.append({"id": "brewing_wait", "label": "Brewing... (制作中)"})
			else:
				actions.append({"id": "brew_coffee", "label": "Brew Coffee (做咖啡)"})
				actions.append({"id": "brew_milk_tea", "label": "Make Milk Tea (做奶茶)"})
		"display_case":
			actions.append({"id": "buy_pastry", "label": "Grab Pastry (拿甜品)"})
		_:
			actions.append({"id": "use", "label": "Use %s (%s)" % [data.get("name_en", ""), data.get("hanzi", "")]})

	return actions


func interact() -> Dictionary:
	var data: Dictionary = Interactables.get_item_data(item_id)
	if bool(data.get("is_door", false)) and bool(data.get("solid", true)):
		set_door_open(not is_open)
	else:
		_pulse_time = 0.45
	queue_redraw()
	return data


func _process(delta: float) -> void:
	_anim_time += delta
	var needs_redraw: bool = false

	if _pulse_time > 0.0:
		_pulse_time = maxf(0.0, _pulse_time - delta)
		needs_redraw = true

	if item_id == "lantern" or item_id == "pendant_light":
		needs_redraw = true
		if _point_light != null:
			_point_light.energy = (1.10 if item_id == "lantern" else 1.02) + sin(_anim_time * 3.0 + position.x * 0.02) * 0.12

	if item_id == "fridge" and _point_light != null:
		_point_light.energy = lerpf(_point_light.energy, 0.95 if is_open else 0.0, minf(1.0, 10.0 * delta))

	if item_id == "rice_cooker":
		if cooker_state == "cooking":
			cook_timer += delta
			needs_redraw = true
			if _point_light != null:
				_point_light.energy = 0.65 + sin(_anim_time * 6.0) * 0.15
			if cook_timer >= cook_duration:
				cook_timer = cook_duration
				cooker_state = "cooked"
				cooking_finished.emit(self)
		elif cooker_state == "cooked":
			needs_redraw = true
			if _point_light != null:
				_point_light.energy = 0.40
		elif _point_light != null:
			_point_light.energy = 0.0

	if is_brewing:
		brew_timer += delta
		needs_redraw = true
		if brew_timer >= brew_duration:
			is_brewing = false
			brew_timer = 0.0
			brewing_finished.emit(self, brew_type)

	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	var s: float = 1.0 + sin(_pulse_time * 14.0) * 0.06 if _pulse_time > 0.0 else 1.0
	if s != 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))

	var extra: Dictionary = {
		"open_progress": _open_progress,
		"lid_progress": _lid_progress,
		"is_cooking": cooker_state == "cooking",
		"has_cooked_rice": cooker_state == "cooked",
		"has_raw_rice": cooker_state != "idle",
		"is_brewing": is_brewing,
		"anim_time": _anim_time,
		"sway_angle": sin(_anim_time * 1.9 + position.x * 0.03) * 0.07,
	}

	Interactables.draw_asset(self, item_id, tint_color, _door_progress, is_highlighted, extra)

	if s != 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Progress ring / bar for cooking or brewing
	if item_id == "rice_cooker" and cooker_state == "cooking":
		var frac: float = clampf(cook_timer / cook_duration, 0.0, 1.0)
		_draw_progress_bar(Vector2(0.0, -30.0), frac, Color("#EF4444"))
	elif is_brewing:
		var frac_b: float = clampf(brew_timer / brew_duration, 0.0, 1.0)
		_draw_progress_bar(Vector2(0.0, -34.0), frac_b, Color("#2B7DE9"))


func _draw_progress_bar(offset: Vector2, frac: float, fill_col: Color) -> void:
	var w: float = 34.0
	var h: float = 6.0
	var rect_bg: Rect2 = Rect2(offset.x - w * 0.5, offset.y, w, h)
	draw_rect(rect_bg, Color(0.1, 0.12, 0.16, 0.88))
	draw_rect(Rect2(rect_bg.position.x + 1.0, rect_bg.position.y + 1.0, (w - 2.0) * frac, h - 2.0), fill_col)
