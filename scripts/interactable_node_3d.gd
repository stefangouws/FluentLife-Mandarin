extends StaticBody3D

const Interactables = preload("res://scripts/interactables.gd")
const Interactables3D = preload("res://scripts/interactables_3d.gd")
const Materials3D = preload("res://scripts/materials_3d.gd")
const Prop25D = preload("res://scripts/prop_25d.gd")

const PROP_25D_MAP: Dictionary = {
	"cafe_counter": {"tex": "res://assets/sprites/cafe_props/cafe_counter.png", "height": 1.32, "y_offset": 0.0, "profile": "front_se_back_sw"},
	"display_case": {"tex": "res://assets/sprites/cafe_props/display_case.png", "height": 1.48, "y_offset": 0.0, "profile": "front_se_back_sw"},
	"luckin_machine": {"tex": "res://assets/sprites/cafe_props/espresso_machine.png", "height": 1.15, "y_offset": 0.0, "profile": "front_se_back_sw"},
	"menu_board": {"tex": "res://assets/sprites/cafe_props/menu_board.png", "height": 1.30, "y_offset": 0.0, "profile": "front_sw_back_sw"},
	"planter": {"tex": "res://assets/sprites/cafe_props/planter.png", "height": 1.15, "y_offset": 0.0, "profile": "all_four_iso"},
	"bistro_set": {"tex": "res://assets/sprites/cafe_props/window_bar.png", "height": 1.50, "y_offset": 0.0, "profile": "front_se_back_sw"},
	"tea_table": {"tex": "res://assets/sprites/cafe_props/round_table.png", "height": 1.05, "y_offset": 0.0, "profile": "all_four_iso"},
	"cafe_booth": {"tex": "res://assets/sprites/cafe_props/square_table.png", "height": 1.15, "y_offset": 0.0, "profile": "all_four_iso"},
	"stool": {"tex": "res://assets/sprites/cafe_props/cafe_chair.png", "height": 1.02, "y_offset": 0.0, "profile": "front_sw_back_sw"},
	"fridge": {"tex": "res://assets/sprites/cafe_props/drink_fridge.png", "height": 1.95, "y_offset": 0.0, "profile": "front_se_back_sw"},
}

signal cooking_finished(node: Node3D)
signal brewing_finished(node: Node3D, drink_type: String)

var item_id: String = ""
var floor_idx: int = 0
var tint_color: Color = Color.WHITE
var is_open: bool = false
var is_highlighted: bool = false
var wall_seg_id: int = -1

var cooker_state: String = "idle" # idle | cooking | cooked
var cook_timer: float = 0.0
var cook_duration: float = 4.0
var is_brewing: bool = false
var brew_timer: float = 0.0
var brew_duration: float = 2.6
var brew_type: String = "coffee"

var _collision_shape: CollisionShape3D
var _visual_root: Node3D
var _prop_25d: Prop25D = null
var _highlight_ring: MeshInstance3D
var _refs: Dictionary = {}
var _steam_puffs: Array[MeshInstance3D] = []
var _anim_time: float = 0.0
var _door_tween: Tween = null


func setup(p_item_id: String, p_pos_xz: Vector2, p_rot_y: float = 0.0, p_tint: Color = Color.WHITE, p_floor: int = 0, p_wall_seg_id: int = -1) -> void:
	item_id = p_item_id
	floor_idx = p_floor
	wall_seg_id = p_wall_seg_id
	position = Vector3(p_pos_xz.x, float(floor_idx) * 3.0, p_pos_xz.y)
	rotation.y = p_rot_y

	var data: Dictionary = Interactables.get_item_data(item_id)
	tint_color = p_tint if p_tint != Color.WHITE else Interactables.get_default_swatch(item_id)
	var is_solid: bool = bool(data.get("solid", true))

	collision_layer = 1
	collision_mask = 0

	_collision_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	if bool(data.get("wall_mounted", false)):
		box.size = Vector3(1.25, 2.2, 0.36)
		_collision_shape.position = Vector3(0.0, 1.1, 0.0)
	elif item_id == "stairs":
		box.size = Vector3(1.26, 2.8, 2.65)
		_collision_shape.position = Vector3(0.0, 1.4, 0.0)
	else:
		box.size = Vector3(1.15, 1.6, 0.95)
		_collision_shape.position = Vector3(0.0, 0.8, 0.0)
	_collision_shape.shape = box
	_collision_shape.disabled = not is_solid
	add_child(_collision_shape)

	_visual_root = Node3D.new()
	add_child(_visual_root)
	_refs = Interactables3D.build_asset_mesh(_visual_root, item_id, tint_color)

	if _refs.has("steam_root"):
		var sroot: Node3D = _refs["steam_root"]
		var smat: StandardMaterial3D = StandardMaterial3D.new()
		smat.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for i: int in range(4):
			var puff: MeshInstance3D = MeshInstance3D.new()
			var sph: SphereMesh = SphereMesh.new()
			sph.radius = 0.07
			sph.height = 0.14
			puff.mesh = sph
			puff.material_override = smat
			puff.visible = false
			sroot.add_child(puff)
			_steam_puffs.append(puff)

	# Selection highlight ring
	_highlight_ring = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.70
	_highlight_ring.mesh = torus
	var hmat: StandardMaterial3D = StandardMaterial3D.new()
	hmat.albedo_color = Color("#2B7DE9")
	hmat.emission_enabled = true
	hmat.emission = Color("#2B7DE9")
	hmat.emission_energy_multiplier = 1.2
	_highlight_ring.material_override = hmat
	_highlight_ring.position = Vector3(0.0, 0.04, 0.0)
	_highlight_ring.visible = false
	add_child(_highlight_ring)


func set_wall_cutaway_mode(is_cutaway: bool) -> void:
	if item_id == "pendant_light" and _visual_root != null:
		# Hide ceiling cord & shade in Cutaway/Walls-Down so they don't look like floor bollards,
		# while keeping the OmniLight3D illuminating the café floor warmly.
		for ch: Node in _visual_root.get_children():
			if ch is MeshInstance3D:
				(ch as MeshInstance3D).visible = not is_cutaway


func _hide_meshes_keep_anchors(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).visible = false
	for ch: Node in node.get_children():
		_hide_meshes_keep_anchors(ch)


func is_prop_25d() -> bool:
	return _prop_25d != null


func update_camera_yaw(camera_yaw_rad: float) -> void:
	if _prop_25d != null:
		_prop_25d.update_view(camera_yaw_rad)


func rotate_prop_90(camera_yaw_rad: float) -> int:
	if _prop_25d != null:
		var idx: int = _prop_25d.rotate_cw(camera_yaw_rad)
		rotation.y = float(idx) * (PI * 0.5)
		return idx
	rotation.y += PI * 0.5
	return posmod(roundi(rad_to_deg(rotation.y) / 90.0), 4)


func get_facing_label() -> String:
	if _prop_25d != null:
		return _prop_25d.get_facing_label()
	return "%d°" % (posmod(roundi(rad_to_deg(rotation.y)), 360))


func set_highlighted(active: bool) -> void:
	is_highlighted = active
	if _highlight_ring != null:
		_highlight_ring.visible = active


func get_seat_transform(from_world_pos: Vector3) -> Dictionary:
	var anchors: Array = _refs.get("seat_anchors", [])
	if anchors.is_empty():
		return {"pos": global_position + Vector3(0.0, 0.0, 0.15), "yaw": rotation.y}
	var best_pos: Vector3 = global_position
	var best_yaw: float = rotation.y
	var best_d: float = 1e9
	for a: Dictionary in anchors:
		var world_p: Vector3 = to_global(a["pos"])
		var d: float = from_world_pos.distance_to(world_p)
		if d < best_d:
			best_d = d
			best_pos = world_p
			best_yaw = rotation.y + float(a.get("yaw", 0.0))
	return {"pos": best_pos, "yaw": best_yaw}


func set_door_open(open_state: bool) -> void:
	var data: Dictionary = Interactables.get_item_data(item_id)
	is_open = open_state
	if bool(data.get("is_door", false)) and bool(data.get("solid", true)):
		_collision_shape.disabled = is_open
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel(true)
	var target_ang: float = PI * 0.46 if is_open else 0.0
	if _refs.has("door_pivot"):
		var piv_l: Node3D = _refs["door_pivot"]
		_door_tween.tween_property(piv_l, "rotation:y", target_ang, 0.38)
	if _refs.has("door_pivot_r"):
		var piv_r: Node3D = _refs["door_pivot_r"]
		_door_tween.tween_property(piv_r, "rotation:y", -target_ang, 0.38)


func animate_lid_peek() -> void:
	if not _refs.has("lid_pivot"):
		return
	var lid: Node3D = _refs["lid_pivot"]
	var tw: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lid, "rotation:x", -1.25, 0.25)
	tw.tween_interval(0.35)
	tw.tween_property(lid, "rotation:x", 0.0, 0.25)


func animate_door_peek() -> void:
	set_door_open(true)
	var tw: Tween = create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void: set_door_open(false))


func start_cooking_rice() -> void:
	cooker_state = "cooking"
	cook_timer = 0.0
	animate_lid_peek()
	if _refs.has("led_mesh"):
		var led: MeshInstance3D = _refs["led_mesh"]
		led.material_override = Materials3D.get_material("lantern_glow", Color("#EF4444"))


func start_brewing(d_type: String) -> void:
	is_brewing = true
	brew_timer = 0.0
	brew_type = d_type


func get_available_actions(held_item: String) -> Array[Dictionary]:
	var data: Dictionary = Interactables.get_item_data(item_id)
	var actions: Array[Dictionary] = []

	if bool(data.get("is_door", false)) and bool(data.get("solid", true)):
		actions.append({"id": "toggle_door", "label": "Close Door (关门)" if is_open else "Open Door (开门)"})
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
		"stool", "bistro_set", "sofa", "cafe_booth", "study_desk":
			actions.append({"id": "sit_rest", "label": "Sit & Rest (坐下休息)"})
		"bed":
			actions.append({"id": "sit_rest", "label": "Rest / Nap (休息睡觉)"})
		"stairs":
			actions.append({"id": "use_stairs_up", "label": "Go Upstairs (上楼)"})
			actions.append({"id": "use_stairs_down", "label": "Go Downstairs (下楼)"})
		"cafe_counter", "luckin_machine":
			if is_brewing:
				actions.append({"id": "brewing_wait", "label": "Brewing... (制作中)"})
			else:
				actions.append({"id": "order_barista", "label": "Order with Barista (找咖啡师点单)"})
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
	return data


func _process(delta: float) -> void:
	_anim_time += delta

	if _refs.has("sway_pivot"):
		var sp: Node3D = _refs["sway_pivot"]
		sp.rotation.z = sin(_anim_time * 1.9 + position.x) * 0.06
		if _refs.has("light_node"):
			var l: OmniLight3D = _refs["light_node"]
			l.light_energy = 1.55 + sin(_anim_time * 3.5 + position.x) * 0.18

	if item_id == "fridge" and _refs.has("light_node"):
		var fl: OmniLight3D = _refs["light_node"]
		fl.light_energy = lerpf(fl.light_energy, 1.45 if is_open else 0.65, minf(1.0, 10.0 * delta))

	if item_id == "rice_cooker":
		if cooker_state == "cooking":
			cook_timer += delta
			if _refs.has("light_node"):
				var rl: OmniLight3D = _refs["light_node"]
				rl.light_energy = 0.8 + sin(_anim_time * 6.0) * 0.2
			if cook_timer >= cook_duration:
				cook_timer = cook_duration
				cooker_state = "cooked"
				if _refs.has("led_mesh"):
					var led: MeshInstance3D = _refs["led_mesh"]
					led.material_override = Materials3D.get_material("lantern_glow", Color("#F59E0B"))
				cooking_finished.emit(self)
		elif cooker_state == "idle" and _refs.has("led_mesh"):
			var led2: MeshInstance3D = _refs["led_mesh"]
			led2.material_override = Materials3D.get_material("lantern_glow", Color("#34C759"))
			if _refs.has("light_node"):
				var rl2: OmniLight3D = _refs["light_node"]
				rl2.light_energy = 0.0

	if is_brewing:
		brew_timer += delta
		if brew_timer >= brew_duration:
			is_brewing = false
			brew_timer = 0.0
			brewing_finished.emit(self, brew_type)

	# 3D rising steam puffs
	if not _steam_puffs.is_empty():
		var active_steam: bool = (item_id == "rice_cooker" and cooker_state != "idle") or is_brewing
		for i: int in range(_steam_puffs.size()):
			var puff: MeshInstance3D = _steam_puffs[i]
			puff.visible = active_steam
			if active_steam:
				var phase: float = fmod(_anim_time * 0.9 + float(i) * 0.25, 1.0)
				puff.position = Vector3(sin(_anim_time * 3.0 + float(i)) * 0.08, phase * 0.65, cos(_anim_time * 2.5 + float(i)) * 0.08)
				var sc: float = 0.7 + phase * 0.9
				puff.scale = Vector3(sc, sc, sc)
