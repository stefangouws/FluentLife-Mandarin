extends RefCounted

const Materials3D = preload("res://scripts/materials_3d.gd")


static func build_asset_mesh(root: Node3D, item_id: String, tint: Color) -> Dictionary:
	var refs: Dictionary = {}
	match item_id:
		"door":
			refs = _build_door(root, tint, false)
		"french_door":
			refs = _build_door(root, tint, true)
		"archway":
			_build_archway(root, tint)
		"window_single":
			_build_window(root, tint, 1.1, false)
		"window_wide":
			_build_window(root, tint, 1.8, false)
		"window_bay":
			_build_window(root, tint, 1.5, true)
		"security_window":
			_build_security_window(root, tint)
		"bed":
			refs = _build_bed(root, tint)
		"nightstand_lamp":
			refs = _build_nightstand_lamp(root, tint)
		"bookshelf":
			_build_bookshelf(root, tint)
		"study_desk":
			refs = _build_study_desk(root, tint)
		"sofa":
			refs = _build_sofa(root, tint)
		"coffee_table":
			_build_coffee_table(root, tint)
		"dining_table":
			_build_dining_table(root, tint)
		"stool":
			refs = _build_stool(root, tint)
		"kitchen_cupboard":
			refs = _build_kitchen_cupboard(root, tint)
		"wall_cabinet":
			refs = _build_wall_cabinet(root, tint)
		"fridge":
			refs = _build_fridge(root, tint)
		"rice_cooker":
			refs = _build_rice_cooker(root, tint)
		"microwave":
			_build_microwave(root, tint)
		"toilet":
			_build_toilet(root, tint)
		"sink":
			_build_sink(root, tint)
		"shower_tray":
			_build_shower_tray(root, tint)
		"cafe_counter":
			_build_cafe_counter(root, tint)
		"sink_counter":
			_build_sink_counter(root, tint)
		"luckin_machine":
			refs = _build_luckin_machine(root, tint)
		"coffee_grinder":
			_build_coffee_grinder(root, tint)
		"pos_register":
			_build_pos_register(root, tint)
		"pickup_tray":
			_build_pickup_tray(root, tint)
		"condiment_caddy":
			_build_condiment_caddy(root, tint)
		"cafe_sign":
			_build_cafe_sign(root, tint)
		"display_case":
			refs = _build_display_case(root, tint)
		"bistro_set":
			refs = _build_bistro_set(root, tint)
		"cafe_booth":
			refs = _build_cafe_booth(root, tint)
		"tea_table":
			_build_tea_table(root, tint)
		"menu_board":
			_build_menu_board(root, tint)
		"pendant_light":
			refs = _build_pendant_light(root, tint)
		"lantern":
			refs = _build_lantern(root, tint)
		"ac_unit":
			_build_ac_unit(root, tint)
		"street_lamp":
			refs = _build_street_lamp(root, tint)
		"tree":
			_build_tree(root, tint)
		"shared_bike":
			_build_shared_bike(root, tint)
		"parcel_locker":
			_build_parcel_locker(root, tint)
		"planter":
			_build_planter(root, tint)
		"rug":
			_build_rug(root, tint)
		"stairs":
			_build_stairs(root, tint)
	return refs


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: StandardMaterial3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	parent.add_child(m)
	return m


static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: StandardMaterial3D, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	m.mesh = c
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	parent.add_child(m)
	return m


static func _sphere(parent: Node3D, r: float, pos: Vector3, mat: StandardMaterial3D, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.material_override = mat
	m.position = pos
	m.scale = scale_v
	parent.add_child(m)
	return m


static func _build_door(root: Node3D, tint: Color, double_leaf: bool) -> Dictionary:
	var frame_mat: StandardMaterial3D = Materials3D.get_material("wood_walnut")
	var leaf_mat: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	var brass: StandardMaterial3D = Materials3D.get_material("brass")
	var glass: StandardMaterial3D = Materials3D.get_material("glass")

	# Static doorframe jambs & lintel
	_box(root, Vector3(0.12, 2.35, 0.30), Vector3(-0.62, 1.175, 0.0), frame_mat)
	_box(root, Vector3(0.12, 2.35, 0.30), Vector3(0.62, 1.175, 0.0), frame_mat)
	_box(root, Vector3(1.36, 0.14, 0.30), Vector3(0.0, 2.35, 0.0), frame_mat)
	_box(root, Vector3(1.24, 0.04, 0.32), Vector3(0.0, 0.02, 0.0), Materials3D.get_material("stone_plinth"))

	var refs: Dictionary = {}
	if double_leaf:
		var piv_l: Node3D = Node3D.new()
		piv_l.position = Vector3(-0.56, 0.0, 0.0)
		root.add_child(piv_l)
		_box(piv_l, Vector3(0.55, 2.24, 0.08), Vector3(0.275, 1.14, 0.0), leaf_mat)
		_box(piv_l, Vector3(0.38, 1.50, 0.09), Vector3(0.275, 1.25, 0.0), glass)
		_sphere(piv_l, 0.035, Vector3(0.48, 1.05, 0.06), brass)

		var piv_r: Node3D = Node3D.new()
		piv_r.position = Vector3(0.56, 0.0, 0.0)
		root.add_child(piv_r)
		_box(piv_r, Vector3(0.55, 2.24, 0.08), Vector3(-0.275, 1.14, 0.0), leaf_mat)
		_box(piv_r, Vector3(0.38, 1.50, 0.09), Vector3(-0.275, 1.25, 0.0), glass)
		_sphere(piv_r, 0.035, Vector3(-0.48, 1.05, 0.06), brass)
		refs["door_pivot"] = piv_l
		refs["door_pivot_r"] = piv_r
	else:
		var piv: Node3D = Node3D.new()
		piv.position = Vector3(-0.56, 0.0, 0.0)
		root.add_child(piv)
		_box(piv, Vector3(1.10, 2.24, 0.09), Vector3(0.55, 1.14, 0.0), leaf_mat)
		_box(piv, Vector3(0.86, 0.90, 0.10), Vector3(0.55, 1.55, 0.0), leaf_mat)
		_sphere(piv, 0.04, Vector3(0.98, 1.05, 0.07), brass)
		refs["door_pivot"] = piv
	return refs


static func _build_archway(root: Node3D, tint: Color) -> void:
	var mat: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	_box(root, Vector3(0.14, 2.35, 0.30), Vector3(-0.62, 1.175, 0.0), mat)
	_box(root, Vector3(0.14, 2.35, 0.30), Vector3(0.62, 1.175, 0.0), mat)
	_box(root, Vector3(1.38, 0.18, 0.30), Vector3(0.0, 2.35, 0.0), mat)


static func _build_window(root: Node3D, tint: Color, width: float, is_bay: bool) -> void:
	var frame: StandardMaterial3D = Materials3D.get_material("wood_walnut", tint)
	var glass: StandardMaterial3D = Materials3D.get_material("glass")
	var depth: float = 0.45 if is_bay else 0.26
	_box(root, Vector3(width, 0.10, depth), Vector3(0.0, 0.85, depth * 0.25 if is_bay else 0.0), frame)
	_box(root, Vector3(width, 0.10, depth), Vector3(0.0, 2.15, depth * 0.25 if is_bay else 0.0), frame)
	_box(root, Vector3(0.08, 1.30, depth), Vector3(-width * 0.48, 1.50, depth * 0.25 if is_bay else 0.0), frame)
	_box(root, Vector3(0.08, 1.30, depth), Vector3(width * 0.48, 1.50, depth * 0.25 if is_bay else 0.0), frame)
	_box(root, Vector3(0.06, 1.30, 0.10), Vector3(0.0, 1.50, depth * 0.45 if is_bay else 0.0), frame)
	_box(root, Vector3(width - 0.12, 1.22, 0.06), Vector3(0.0, 1.50, depth * 0.45 if is_bay else 0.0), glass)


static func _build_security_window(root: Node3D, tint: Color) -> void:
	_build_window(root, tint, 1.2, false)
	var steel: StandardMaterial3D = Materials3D.get_material("steel")
	var roof_mat: StandardMaterial3D = Materials3D.get_material("roof_tile", Color("#2563EB"))
	# Rain awning
	_box(root, Vector3(1.38, 0.08, 0.55), Vector3(0.0, 2.26, 0.28), roof_mat, Vector3(0.24, 0.0, 0.0))
	# Fangdaochuang cage bars
	for bx: float in [-0.45, -0.22, 0.0, 0.22, 0.45]:
		_cyl(root, 0.018, 1.26, Vector3(bx, 1.50, 0.24), steel)
	_box(root, Vector3(1.16, 0.04, 0.22), Vector3(0.0, 0.88, 0.14), steel)
	_box(root, Vector3(1.16, 0.04, 0.22), Vector3(0.0, 2.10, 0.14), steel)


static func _build_bed(root: Node3D, tint: Color) -> Dictionary:
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#D4A574"))
	var sheet: StandardMaterial3D = Materials3D.get_material("fabric", tint)
	var pillow: StandardMaterial3D = Materials3D.get_material("fabric", Color("#F8FAFC"))
	_box(root, Vector3(1.30, 0.28, 2.05), Vector3(0.0, 0.24, 0.0), oak)
	_box(root, Vector3(1.34, 0.95, 0.10), Vector3(0.0, 0.52, -0.98), oak)
	_box(root, Vector3(1.34, 0.42, 0.08), Vector3(0.0, 0.24, 1.00), oak)
	_box(root, Vector3(1.18, 0.24, 1.86), Vector3(0.0, 0.46, 0.02), pillow)
	_box(root, Vector3(1.22, 0.26, 1.25), Vector3(0.0, 0.48, 0.30), sheet)
	_box(root, Vector3(0.52, 0.14, 0.34), Vector3(-0.28, 0.62, -0.68), pillow)
	_box(root, Vector3(0.52, 0.14, 0.34), Vector3(0.28, 0.62, -0.68), pillow)
	return {"seat_anchors": [{"pos": Vector3(0.0, 0.12, 0.15), "yaw": 0.0}]}


static func _build_nightstand_lamp(root: Node3D, tint: Color) -> Dictionary:
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	var brass: StandardMaterial3D = Materials3D.get_material("brass")
	var shade: StandardMaterial3D = Materials3D.get_material("warm_glow")
	_box(root, Vector3(0.52, 0.52, 0.50), Vector3(0.0, 0.30, 0.0), oak)
	_box(root, Vector3(0.46, 0.18, 0.04), Vector3(0.0, 0.42, 0.25), oak)
	_cyl(root, 0.03, 0.24, Vector3(0.0, 0.68, 0.0), brass)
	_cyl(root, 0.15, 0.22, Vector3(0.0, 0.86, 0.0), shade)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#FFE3A8")
	light.light_energy = 1.1
	light.omni_range = 3.6
	light.position = Vector3(0.0, 0.92, 0.0)
	root.add_child(light)
	return {"light_node": light}


static func _build_bookshelf(root: Node3D, tint: Color) -> void:
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	_box(root, Vector3(1.10, 1.45, 0.36), Vector3(0.0, 0.725, 0.0), oak)
	for sy: float in [0.42, 0.88]:
		_box(root, Vector3(0.96, 0.04, 0.32), Vector3(0.0, sy, 0.04), oak.duplicate())
		for bx: int in range(-3, 4):
			var bcol: Color = [Color("#2B7DE9"), Color("#DC2626"), Color("#10B981"), Color("#F59E0B")][absi(bx) % 4]
			_box(root, Vector3(0.09, 0.28, 0.22), Vector3(float(bx) * 0.12, sy + 0.16, 0.06), Materials3D.get_material("matte", bcol))


static func _build_study_desk(root: Node3D, tint: Color) -> Dictionary:
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	var steel: StandardMaterial3D = Materials3D.get_material("steel")
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal")
	_box(root, Vector3(1.26, 0.08, 0.72), Vector3(0.0, 0.74, 0.0), oak)
	for lx: float in [-0.56, 0.56]:
		for lz: float in [-0.30, 0.30]:
			_box(root, Vector3(0.07, 0.72, 0.07), Vector3(lx, 0.36, lz), oak)
	# Laptop
	_box(root, Vector3(0.36, 0.02, 0.24), Vector3(-0.08, 0.79, 0.04), steel)
	_box(root, Vector3(0.36, 0.24, 0.02), Vector3(-0.08, 0.90, -0.07), dark, Vector3(-0.22, 0.0, 0.0))
	# Chair
	_box(root, Vector3(0.46, 0.06, 0.46), Vector3(0.0, 0.44, 0.56), oak)
	_box(root, Vector3(0.46, 0.46, 0.06), Vector3(0.0, 0.68, 0.76), oak)
	for cx: float in [-0.18, 0.18]:
		for cz: float in [0.38, 0.74]:
			_box(root, Vector3(0.05, 0.42, 0.05), Vector3(cx, 0.21, cz), oak)
	return {"seat_anchors": [{"pos": Vector3(0.0, 0.0, 0.56), "yaw": PI}]}


static func _build_sofa(root: Node3D, tint: Color) -> Dictionary:
	var fab: StandardMaterial3D = Materials3D.get_material("fabric", tint)
	var oak: StandardMaterial3D = Materials3D.get_material("wood_walnut")
	_box(root, Vector3(1.56, 0.26, 0.78), Vector3(0.0, 0.22, 0.0), fab)
	_box(root, Vector3(1.56, 0.56, 0.20), Vector3(0.0, 0.54, -0.30), fab)
	_box(root, Vector3(0.18, 0.42, 0.78), Vector3(-0.70, 0.40, 0.0), fab)
	_box(root, Vector3(0.18, 0.42, 0.78), Vector3(0.70, 0.40, 0.0), fab)
	for lx: float in [-0.68, 0.68]:
		for lz: float in [-0.30, 0.30]:
			_cyl(root, 0.04, 0.12, Vector3(lx, 0.06, lz), oak)
	return {"seat_anchors": [{"pos": Vector3(-0.28, 0.0, 0.08), "yaw": 0.0}, {"pos": Vector3(0.28, 0.0, 0.08), "yaw": 0.0}]}


static func _build_coffee_table(root: Node3D, tint: Color) -> void:
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	_box(root, Vector3(1.05, 0.07, 0.62), Vector3(0.0, 0.42, 0.0), oak)
	_box(root, Vector3(0.92, 0.04, 0.50), Vector3(0.0, 0.18, 0.0), oak)
	for lx: float in [-0.46, 0.46]:
		for lz: float in [-0.25, 0.25]:
			_box(root, Vector3(0.06, 0.40, 0.06), Vector3(lx, 0.20, lz), oak)


static func _build_dining_table(root: Node3D, tint: Color) -> void:
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	var cer: StandardMaterial3D = Materials3D.get_material("ceramic")
	_box(root, Vector3(1.25, 0.08, 0.90), Vector3(0.0, 0.76, 0.0), oak)
	for lx: float in [-0.54, 0.54]:
		for lz: float in [-0.36, 0.36]:
			_box(root, Vector3(0.07, 0.74, 0.07), Vector3(lx, 0.37, lz), oak)
	_cyl(root, 0.11, 0.08, Vector3(-0.26, 0.84, 0.0), cer)
	_cyl(root, 0.11, 0.08, Vector3(0.26, 0.84, 0.0), cer)


static func _build_stool(root: Node3D, tint: Color) -> Dictionary:
	# Slatted wooden café chair with cream padded cushion matching sprite sheet
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#9B6B43") if tint == Color.WHITE else tint)
	var cushion: StandardMaterial3D = Materials3D.get_material("fabric", Color("#EAE2D3"))
	# Tapered legs
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			_box(root, Vector3(0.048, 0.44, 0.048), Vector3(lx, 0.22, lz), wood)
	# Frame rails + seat + cream cushion
	_box(root, Vector3(0.42, 0.055, 0.42), Vector3(0.0, 0.43, 0.0), wood)
	_box(root, Vector3(0.39, 0.055, 0.39), Vector3(0.0, 0.475, 0.01), cushion)
	# Backrest posts & twin curved slats
	for bx: float in [-0.19, 0.19]:
		_box(root, Vector3(0.046, 0.48, 0.046), Vector3(bx, 0.69, -0.19), wood, Vector3(-0.08, 0.0, 0.0))
	_box(root, Vector3(0.38, 0.085, 0.032), Vector3(0.0, 0.87, -0.21), wood, Vector3(-0.08, 0.0, 0.0))
	_box(root, Vector3(0.36, 0.070, 0.028), Vector3(0.0, 0.72, -0.20), wood, Vector3(-0.08, 0.0, 0.0))
	return {"seat_anchors": [{"pos": Vector3(0.0, 0.0, 0.0), "yaw": 0.0}]}


static func _build_kitchen_cupboard(root: Node3D, tint: Color) -> Dictionary:
	var cab_mat: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	var top_mat: StandardMaterial3D = Materials3D.get_material("stone_tile", Color("#F8FAFC"))
	var steel: StandardMaterial3D = Materials3D.get_material("steel")
	_box(root, Vector3(1.30, 0.82, 0.68), Vector3(0.0, 0.41, -0.02), cab_mat)
	_box(root, Vector3(1.34, 0.07, 0.74), Vector3(0.0, 0.85, 0.0), top_mat)
	var piv_l: Node3D = Node3D.new()
	piv_l.position = Vector3(-0.62, 0.41, 0.33)
	root.add_child(piv_l)
	_box(piv_l, Vector3(0.60, 0.74, 0.04), Vector3(0.30, 0.0, 0.0), cab_mat)
	_box(piv_l, Vector3(0.03, 0.18, 0.04), Vector3(0.54, 0.05, 0.03), steel)
	var piv_r: Node3D = Node3D.new()
	piv_r.position = Vector3(0.62, 0.41, 0.33)
	root.add_child(piv_r)
	_box(piv_r, Vector3(0.60, 0.74, 0.04), Vector3(-0.30, 0.0, 0.0), cab_mat)
	_box(piv_r, Vector3(0.03, 0.18, 0.04), Vector3(-0.54, 0.05, 0.03), steel)
	return {"door_pivot": piv_l, "door_pivot_r": piv_r}


static func _build_wall_cabinet(root: Node3D, tint: Color) -> Dictionary:
	var cab_mat: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	_box(root, Vector3(1.20, 0.65, 0.36), Vector3(0.0, 1.85, 0.12), cab_mat)
	return {}


static func _build_fridge(root: Node3D, tint: Color) -> Dictionary:
	# Commercial glass-front drink chiller matching sprite sheet
	var silver: StandardMaterial3D = Materials3D.get_material("steel", Color("#CBD5E1") if tint == Color.WHITE else tint)
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#1F2937"))
	var glass: StandardMaterial3D = Materials3D.get_material("glass")
	var header_glow: StandardMaterial3D = Materials3D.get_material("lantern_glow", Color("#E0F2FE"))
	# Feet
	for fx: float in [-0.34, 0.34]:
		for fz: float in [-0.26, 0.26]:
			_cyl(root, 0.04, 0.06, Vector3(fx, 0.03, fz), dark)
	# Hollow cabinet shell (back, left, right, top, bottom) so interior shelves & drinks show through the glass door
	var inner_dark: StandardMaterial3D = Materials3D.get_material("matte", Color("#DCE6F0"))
	_box(root, Vector3(0.84, 1.72, 0.06), Vector3(0.0, 0.92, -0.32), silver) # back wall
	_box(root, Vector3(0.06, 1.72, 0.66), Vector3(-0.39, 0.92, -0.02), silver) # left side
	_box(root, Vector3(0.06, 1.72, 0.66), Vector3(0.39, 0.92, -0.02), silver) # right side
	_box(root, Vector3(0.84, 0.16, 0.66), Vector3(0.0, 1.70, -0.02), silver) # top canopy housing
	_box(root, Vector3(0.84, 0.24, 0.66), Vector3(0.0, 0.18, -0.02), silver) # lower compressor base
	_box(root, Vector3(0.72, 1.32, 0.02), Vector3(0.0, 0.96, -0.28), inner_dark) # cool lit back liner
	_box(root, Vector3(0.82, 0.20, 0.04), Vector3(0.0, 0.16, 0.30), dark)
	_box(root, Vector3(0.76, 0.28, 0.03), Vector3(0.0, 1.56, -0.35), dark)
	_box(root, Vector3(0.76, 0.22, 0.03), Vector3(0.0, 0.22, -0.35), dark)
	# Top lit canopy header
	_box(root, Vector3(0.82, 0.16, 0.08), Vector3(0.0, 1.70, 0.30), header_glow)
	# Colorful cans & bottles on interior shelves (visible through glass door)
	var drink_cols: Array[Color] = [Color("#EF4444"), Color("#3B82F6"), Color("#10B981"), Color("#F59E0B"), Color("#EC4899")]
	for sy: float in [0.44, 0.76, 1.08, 1.38]:
		_box(root, Vector3(0.72, 0.02, 0.44), Vector3(0.0, sy, 0.06), silver)
		for ci: int in range(5):
			var cx: float = -0.26 + float(ci) * 0.13
			var dm: StandardMaterial3D = Materials3D.get_material("matte", drink_cols[(ci + int(sy * 3.0)) % drink_cols.size()])
			_cyl(root, 0.042, 0.17, Vector3(cx, sy + 0.095, 0.18), dm)
	# Hinged glass door frame + handle
	var piv: Node3D = Node3D.new()
	piv.position = Vector3(-0.40, 0.92, 0.32)
	root.add_child(piv)
	_box(piv, Vector3(0.05, 1.34, 0.05), Vector3(0.025, 0.02, 0.0), dark)
	_box(piv, Vector3(0.05, 1.34, 0.05), Vector3(0.775, 0.02, 0.0), dark)
	_box(piv, Vector3(0.80, 0.05, 0.05), Vector3(0.40, 0.67, 0.0), dark)
	_box(piv, Vector3(0.80, 0.05, 0.05), Vector3(0.40, -0.63, 0.0), dark)
	_box(piv, Vector3(0.70, 1.24, 0.02), Vector3(0.40, 0.02, 0.0), glass)
	_box(piv, Vector3(0.035, 0.36, 0.045), Vector3(0.75, 0.04, 0.045), silver)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#BAE6FD")
	light.light_energy = 0.0
	light.omni_range = 2.5
	light.position = Vector3(0.0, 1.15, 0.24)
	root.add_child(light)
	return {"door_pivot": piv, "light_node": light}


static func _build_rice_cooker(root: Node3D, tint: Color) -> Dictionary:
	var body_mat: StandardMaterial3D = Materials3D.get_material("ceramic", tint)
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal")
	var led_mat: StandardMaterial3D = Materials3D.get_material("lantern_glow", Color("#34C759"))
	# Counter pedestal + Rice cooker
	_box(root, Vector3(0.80, 0.80, 0.66), Vector3(0.0, 0.40, 0.0), Materials3D.get_material("wood_oak", Color("#E7DFD3")))
	_cyl(root, 0.24, 0.32, Vector3(0.0, 0.96, 0.0), body_mat)
	_cyl(root, 0.21, 0.04, Vector3(0.0, 1.12, 0.0), dark)
	var lid_piv: Node3D = Node3D.new()
	lid_piv.position = Vector3(0.0, 1.14, -0.20)
	root.add_child(lid_piv)
	_cyl(lid_piv, 0.24, 0.08, Vector3(0.0, 0.02, 0.20), body_mat)
	var led: MeshInstance3D = _sphere(root, 0.03, Vector3(0.0, 0.94, 0.24), led_mat)
	var steam_root: Node3D = Node3D.new()
	steam_root.position = Vector3(0.0, 1.24, 0.0)
	root.add_child(steam_root)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#FF7A45")
	light.light_energy = 0.0
	light.omni_range = 1.8
	light.position = Vector3(0.0, 1.20, 0.20)
	root.add_child(light)
	return {"lid_pivot": lid_piv, "led_mesh": led, "steam_root": steam_root, "light_node": light}


static func _build_microwave(root: Node3D, tint: Color) -> void:
	var steel: StandardMaterial3D = Materials3D.get_material("steel", tint)
	var glass: StandardMaterial3D = Materials3D.get_material("dark_metal")
	_box(root, Vector3(0.62, 0.36, 0.42), Vector3(0.0, 0.98, 0.0), steel)
	_box(root, Vector3(0.38, 0.24, 0.04), Vector3(-0.06, 0.98, 0.21), glass)


static func _build_toilet(root: Node3D, tint: Color) -> void:
	var cer: StandardMaterial3D = Materials3D.get_material("ceramic", tint)
	_cyl(root, 0.20, 0.40, Vector3(0.0, 0.20, 0.12), cer)
	_box(root, Vector3(0.38, 0.46, 0.20), Vector3(0.0, 0.56, -0.18), cer)
	_cyl(root, 0.21, 0.05, Vector3(0.0, 0.41, 0.12), cer)


static func _build_sink(root: Node3D, tint: Color) -> void:
	var cer: StandardMaterial3D = Materials3D.get_material("ceramic", tint)
	var steel: StandardMaterial3D = Materials3D.get_material("steel")
	_cyl(root, 0.11, 0.70, Vector3(0.0, 0.35, 0.0), cer)
	_box(root, Vector3(0.56, 0.16, 0.46), Vector3(0.0, 0.76, 0.0), cer)
	_cyl(root, 0.025, 0.16, Vector3(0.0, 0.90, -0.16), steel)


static func _build_shower_tray(root: Node3D, tint: Color) -> void:
	var cer: StandardMaterial3D = Materials3D.get_material("ceramic", tint)
	_box(root, Vector3(1.10, 0.10, 1.10), Vector3(0.0, 0.05, 0.0), cer)
	_cyl(root, 0.05, 0.11, Vector3(0.0, 0.05, 0.0), Materials3D.get_material("steel"))


static func _build_cafe_counter(root: Node3D, tint: Color) -> void:
	# Warm oak paneled service counter with cream quartz top, rear shelves & mini POS
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#A47148") if tint == Color.WHITE else tint)
	var oak_dark: StandardMaterial3D = Materials3D.get_material("wood_walnut", Color("#7F5539"))
	var top: StandardMaterial3D = Materials3D.get_material("stone_tile", Color("#F3EDE2"))
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#2B303A"))
	# Kickplate + oak body + front decorative slat seams
	_box(root, Vector3(1.50, 0.09, 0.70), Vector3(0.0, 0.045, 0.0), dark)
	_box(root, Vector3(1.52, 0.80, 0.74), Vector3(0.0, 0.49, 0.0), oak)
	for sx: float in [-0.50, 0.0, 0.50]:
		_box(root, Vector3(0.025, 0.76, 0.02), Vector3(sx, 0.49, 0.375), oak_dark)
	# Rear shelf cubby trim on barista side
	_box(root, Vector3(1.40, 0.04, 0.03), Vector3(0.0, 0.48, -0.375), oak_dark)
	_box(root, Vector3(0.04, 0.72, 0.03), Vector3(-0.08, 0.49, -0.375), oak_dark)
	# Rounded-lip cream quartz countertop
	_box(root, Vector3(1.58, 0.07, 0.82), Vector3(0.0, 0.925, 0.0), top)


static func _build_sink_counter(root: Node3D, _tint: Color) -> void:
	# Brushed stainless steel prep/sink counter with oak lower doors & gooseneck faucet
	var oak: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#A47148"))
	var steel: StandardMaterial3D = Materials3D.get_material("steel", Color("#CBD5E1"))
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#334155"))
	_box(root, Vector3(1.50, 0.09, 0.70), Vector3(0.0, 0.045, 0.0), dark)
	_box(root, Vector3(1.52, 0.78, 0.74), Vector3(0.0, 0.48, 0.0), oak)
	# Stainless cabinet door handles
	for hx: float in [-0.36, -0.22, 0.22, 0.36]:
		_box(root, Vector3(0.02, 0.14, 0.03), Vector3(hx, 0.56, 0.38), steel)
	# Stainless top + raised backsplash + recessed sink basin
	_box(root, Vector3(1.56, 0.06, 0.80), Vector3(0.0, 0.90, 0.0), steel)
	_box(root, Vector3(1.56, 0.18, 0.05), Vector3(0.0, 0.99, -0.375), steel)
	_box(root, Vector3(0.56, 0.04, 0.44), Vector3(0.28, 0.915, 0.02), dark)
	_box(root, Vector3(0.48, 0.03, 0.36), Vector3(0.28, 0.922, 0.02), Materials3D.get_material("steel", Color("#94A3B8")))
	# Chrome gooseneck faucet
	_cyl(root, 0.024, 0.28, Vector3(0.28, 1.07, -0.18), steel)
	_cyl(root, 0.020, 0.16, Vector3(0.28, 1.20, -0.11), steel, Vector3(PI * 0.5, 0.0, 0.0))
	_cyl(root, 0.018, 0.07, Vector3(0.28, 1.16, -0.04), steel)


static func _build_luckin_machine(root: Node3D, tint: Color) -> Dictionary:
	# Commercial Luckin Blue double-group espresso machine with cups & pressure gauge
	var steel: StandardMaterial3D = Materials3D.get_material("steel", Color("#D1D5DB"))
	var blue: StandardMaterial3D = Materials3D.get_material("matte", Color("#2D5899") if tint == Color.WHITE else tint)
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#1F2937"))
	var wood: StandardMaterial3D = Materials3D.get_material("wood_walnut", Color("#5C4033"))
	var cer: StandardMaterial3D = Materials3D.get_material("ceramic", Color("#F8FAFC"))
	# Stainless support counter pedestal (fits neatly in row with cafe_counter)
	_box(root, Vector3(1.50, 0.09, 0.70), Vector3(0.0, 0.045, 0.0), dark)
	_box(root, Vector3(1.52, 0.80, 0.74), Vector3(0.0, 0.49, 0.0), steel)
	_box(root, Vector3(1.56, 0.06, 0.80), Vector3(0.0, 0.92, 0.0), steel)
	# Espresso machine body + stainless front panel + drip tray
	_box(root, Vector3(0.86, 0.44, 0.52), Vector3(0.0, 1.18, -0.04), blue)
	_box(root, Vector3(0.80, 0.24, 0.06), Vector3(0.0, 1.24, 0.22), steel)
	_box(root, Vector3(0.82, 0.09, 0.20), Vector3(0.0, 0.99, 0.26), steel)
	# Pressure gauge + twin portafilters
	_cyl(root, 0.045, 0.03, Vector3(0.0, 1.27, 0.25), cer, Vector3(PI * 0.5, 0.0, 0.0))
	for px: float in [-0.22, 0.22]:
		_cyl(root, 0.045, 0.06, Vector3(px, 1.14, 0.24), steel)
		_cyl(root, 0.018, 0.16, Vector3(px, 1.12, 0.34), wood, Vector3(PI * 0.42, 0.0, 0.0))
	# Top cup-warmer guard rail + 8 ceramic espresso cups
	_box(root, Vector3(0.76, 0.04, 0.02), Vector3(0.0, 1.44, 0.16), steel)
	_box(root, Vector3(0.76, 0.04, 0.02), Vector3(0.0, 1.44, -0.24), steel)
	for cx: float in [-0.26, -0.09, 0.09, 0.26]:
		for cz: float in [-0.14, 0.04]:
			_cyl(root, 0.042, 0.075, Vector3(cx, 1.435, cz), cer)
	var steam_root: Node3D = Node3D.new()
	steam_root.position = Vector3(0.0, 1.50, 0.22)
	root.add_child(steam_root)
	return {"steam_root": steam_root}


static func _build_coffee_grinder(root: Node3D, _tint: Color) -> void:
	var body_mat: StandardMaterial3D = Materials3D.get_material("steel", Color("#E5E7EB"))
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#3E2723"))
	var beans: StandardMaterial3D = Materials3D.get_material("matte", Color("#5C3A21"))
	var glass: StandardMaterial3D = Materials3D.get_material("glass")
	_box(root, Vector3(0.24, 0.04, 0.32), Vector3(0.0, 0.02, 0.04), dark)
	_cyl(root, 0.11, 0.34, Vector3(0.0, 0.20, -0.02), body_mat)
	_cyl(root, 0.065, 0.16, Vector3(0.0, 0.28, 0.11), body_mat)
	# Transparent bean hopper filled with coffee beans
	_cyl(root, 0.125, 0.22, Vector3(0.0, 0.48, -0.02), glass)
	_cyl(root, 0.11, 0.12, Vector3(0.0, 0.44, -0.02), beans)
	_cyl(root, 0.13, 0.03, Vector3(0.0, 0.60, -0.02), dark)


static func _build_pos_register(root: Node3D, _tint: Color) -> void:
	var drawer: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#2B303A"))
	var body: StandardMaterial3D = Materials3D.get_material("matte", Color("#E5E7EB"))
	var screen: StandardMaterial3D = Materials3D.get_material("lantern_glow", Color("#E0F2FE"))
	_box(root, Vector3(0.42, 0.11, 0.42), Vector3(0.0, 0.055, 0.0), drawer)
	_box(root, Vector3(0.36, 0.08, 0.26), Vector3(-0.02, 0.15, -0.02), body)
	# Angled touchscreen + receipt printer
	_box(root, Vector3(0.05, 0.14, 0.05), Vector3(0.0, 0.24, 0.04), drawer)
	_box(root, Vector3(0.32, 0.24, 0.03), Vector3(0.0, 0.32, 0.06), drawer, Vector3(-0.28, 0.0, 0.0))
	_box(root, Vector3(0.28, 0.20, 0.035), Vector3(0.0, 0.32, 0.065), screen, Vector3(-0.28, 0.0, 0.0))
	_box(root, Vector3(0.14, 0.10, 0.14), Vector3(0.14, 0.16, 0.10), body)
	_box(root, Vector3(0.08, 0.07, 0.015), Vector3(0.14, 0.22, 0.14), Materials3D.get_material("matte", Color.WHITE), Vector3(-0.35, 0.0, 0.0))


static func _build_pickup_tray(root: Node3D, _tint: Color) -> void:
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#9B6B43"))
	var cup_mat: StandardMaterial3D = Materials3D.get_material("ceramic", Color("#F8FAFC"))
	var sleeve: StandardMaterial3D = Materials3D.get_material("matte", Color("#C29B61"))
	var lid: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#E5E7EB"))
	var bag: StandardMaterial3D = Materials3D.get_material("matte", Color("#B68A57"))
	_box(root, Vector3(0.56, 0.03, 0.42), Vector3(0.0, 0.015, 0.0), wood)
	for sx: float in [-0.27, 0.27]:
		_box(root, Vector3(0.03, 0.07, 0.42), Vector3(sx, 0.04, 0.0), wood)
	for sz: float in [-0.20, 0.20]:
		_box(root, Vector3(0.56, 0.07, 0.03), Vector3(0.0, 0.04, sz), wood)
	# 3 takeaway cups + pastry bag + napkins
	for cp: Vector3 in [Vector3(-0.14, 0.10, -0.06), Vector3(-0.08, 0.10, 0.09), Vector3(0.14, 0.10, 0.04)]:
		_cyl(root, 0.048, 0.14, cp, cup_mat)
		_cyl(root, 0.046, 0.06, cp, sleeve)
		_cyl(root, 0.052, 0.02, cp + Vector3(0.0, 0.08, 0.0), lid)
	_box(root, Vector3(0.14, 0.22, 0.09), Vector3(0.04, 0.13, -0.08), bag)
	_box(root, Vector3(0.12, 0.04, 0.12), Vector3(0.10, 0.05, 0.12), cup_mat)


static func _build_condiment_caddy(root: Node3D, _tint: Color) -> void:
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#9B6B43"))
	var white: StandardMaterial3D = Materials3D.get_material("matte", Color("#F8FAFC"))
	var stir: StandardMaterial3D = Materials3D.get_material("matte", Color("#D4A574"))
	_box(root, Vector3(0.42, 0.04, 0.30), Vector3(0.0, 0.02, 0.0), wood)
	_box(root, Vector3(0.42, 0.22, 0.03), Vector3(0.0, 0.11, -0.14), wood)
	_box(root, Vector3(0.42, 0.12, 0.03), Vector3(0.0, 0.06, 0.14), wood)
	for sx: float in [-0.20, 0.0, 0.20]:
		_box(root, Vector3(0.03, 0.18, 0.30), Vector3(sx, 0.09, 0.0), wood)
	# Straws, stirrers, napkins & shakers
	for st_i: int in range(5):
		_cyl(root, 0.008, 0.26, Vector3(0.06 + float(st_i) * 0.022, 0.18, -0.06), white)
		_cyl(root, 0.007, 0.20, Vector3(-0.14 + float(st_i) * 0.020, 0.15, -0.06), stir)
	_box(root, Vector3(0.12, 0.08, 0.08), Vector3(-0.10, 0.08, 0.06), white)
	_cyl(root, 0.03, 0.10, Vector3(0.07, 0.09, 0.06), Materials3D.get_material("steel"))
	_cyl(root, 0.03, 0.10, Vector3(0.14, 0.09, 0.06), Materials3D.get_material("steel"))


static func _build_cafe_sign(root: Node3D, _tint: Color) -> void:
	# Hanging circular Luckin navy sign with steel bracket
	var navy: StandardMaterial3D = Materials3D.get_material("matte", Color("#1B3C87"))
	var steel: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#1F2937"))
	var rim: StandardMaterial3D = Materials3D.get_material("ceramic", Color("#FFFFFF"))
	_box(root, Vector3(0.16, 0.20, 0.05), Vector3(0.0, 0.42, -0.34), steel)
	_box(root, Vector3(0.06, 0.06, 0.72), Vector3(0.0, 0.44, 0.0), steel)
	_cyl(root, 0.36, 0.10, Vector3(0.0, 0.0, 0.08), navy, Vector3(0.0, 0.0, PI * 0.5))
	_cyl(root, 0.26, 0.11, Vector3(0.0, 0.0, 0.08), rim, Vector3(0.0, 0.0, PI * 0.5))
	_cyl(root, 0.22, 0.115, Vector3(0.0, 0.0, 0.08), navy, Vector3(0.0, 0.0, PI * 0.5))


static func _build_display_case(root: Node3D, _tint: Color) -> Dictionary:
	# Curved-top glass pastry display case with wood base & 3 stocked shelves
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#A47148"))
	var steel: StandardMaterial3D = Materials3D.get_material("steel", Color("#94A3B8"))
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#2B303A"))
	var glass: StandardMaterial3D = Materials3D.get_material("glass")
	_box(root, Vector3(1.50, 0.09, 0.80), Vector3(0.0, 0.045, 0.0), dark)
	_box(root, Vector3(1.52, 0.40, 0.82), Vector3(0.0, 0.29, 0.0), wood)
	# Rear service grille panel
	_box(root, Vector3(1.42, 0.28, 0.04), Vector3(0.0, 0.28, -0.40), steel)
	# Glass case + curved front arch simulation
	_box(root, Vector3(1.46, 0.56, 0.66), Vector3(0.0, 0.77, -0.04), glass)
	_cyl(root, 0.34, 1.46, Vector3(0.0, 0.90, -0.02), glass, Vector3(0.0, 0.0, PI * 0.5))
	# Side stainless trim posts
	for sx: float in [-0.73, 0.73]:
		_box(root, Vector3(0.04, 0.72, 0.05), Vector3(sx, 0.84, -0.37), dark)
		_box(root, Vector3(0.04, 0.52, 0.05), Vector3(sx, 0.74, 0.32), dark)
	# 3 shelves stocked with croissants, donuts & cakes
	var pastry_cols: Array[Color] = [Color("#D97706"), Color("#FDE68A"), Color("#F472B6"), Color("#92400E")]
	for si: int in range(3):
		var sy: float = 0.54 + float(si) * 0.24
		_box(root, Vector3(1.36, 0.025, 0.54 - float(si) * 0.08), Vector3(0.0, sy, -0.04), steel)
		for px: float in [-0.46, -0.16, 0.16, 0.46]:
			_cyl(root, 0.085, 0.065, Vector3(px, sy + 0.045, -0.02), Materials3D.get_material("matte", pastry_cols[(si + int(px * 3.0 + 2.0)) % pastry_cols.size()]))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#FFF4D6")
	light.light_energy = 0.95
	light.omni_range = 2.8
	light.position = Vector3(0.0, 1.18, 0.12)
	root.add_child(light)
	return {"light_node": light}


static func _build_bistro_set(root: Node3D, tint: Color) -> Dictionary:
	# Long wooden window counter bar with steel frame legs + 2 matching stools
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#A47148") if tint == Color.WHITE else tint)
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#2B303A"))
	_box(root, Vector3(1.88, 0.07, 0.56), Vector3(0.0, 0.94, -0.16), wood)
	for lx: float in [-0.86, 0.86]:
		_box(root, Vector3(0.055, 0.92, 0.055), Vector3(lx, 0.46, -0.38), dark)
		_box(root, Vector3(0.055, 0.92, 0.055), Vector3(lx, 0.46, 0.06), dark)
		_box(root, Vector3(0.055, 0.055, 0.46), Vector3(lx, 0.16, -0.16), dark)
	# Two matching wooden counter stools
	for sx: float in [-0.46, 0.46]:
		_box(root, Vector3(0.36, 0.05, 0.36), Vector3(sx, 0.62, 0.34), wood)
		_box(root, Vector3(0.36, 0.18, 0.04), Vector3(sx, 0.72, 0.50), wood)
		for slx: float in [-0.14, 0.14]:
			for slz: float in [-0.14, 0.14]:
				_box(root, Vector3(0.04, 0.60, 0.04), Vector3(sx + slx, 0.30, 0.34 + slz), wood)
	return {
		"seat_anchors": [
			{"pos": Vector3(-0.46, 0.0, 0.34), "yaw": PI},
			{"pos": Vector3(0.46, 0.0, 0.34), "yaw": PI},
		]
	}


static func _build_cafe_booth(root: Node3D, tint: Color) -> Dictionary:
	# Square wooden café dining table matching sprite sheet
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#A47148") if tint == Color.WHITE else tint)
	_box(root, Vector3(1.06, 0.07, 1.06), Vector3(0.0, 0.74, 0.0), wood)
	_box(root, Vector3(0.92, 0.08, 0.92), Vector3(0.0, 0.67, 0.0), Materials3D.get_material("wood_walnut", Color("#7F5539")))
	for lx: float in [-0.42, 0.42]:
		for lz: float in [-0.42, 0.42]:
			_box(root, Vector3(0.075, 0.70, 0.075), Vector3(lx, 0.35, lz), wood)
	return {"seat_anchors": [{"pos": Vector3(0.0, 0.0, 0.72), "yaw": PI}]}


static func _build_tea_table(root: Node3D, tint: Color) -> void:
	# Round wooden café pedestal table matching sprite sheet
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#B07D52") if tint == Color.WHITE else tint)
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#2B303A"))
	_cyl(root, 0.56, 0.065, Vector3(0.0, 0.74, 0.0), wood)
	_cyl(root, 0.06, 0.72, Vector3(0.0, 0.36, 0.0), dark)
	_cyl(root, 0.30, 0.045, Vector3(0.0, 0.025, 0.0), dark)


static func _build_menu_board(root: Node3D, _tint: Color) -> void:
	# Wooden A-frame chalkboard menu easel matching sprite sheet
	var wood: StandardMaterial3D = Materials3D.get_material("wood_oak", Color("#9B6B43"))
	var slate: StandardMaterial3D = Materials3D.get_material("dark_metal", Color("#263238"))
	var steel: StandardMaterial3D = Materials3D.get_material("steel", Color("#94A3B8"))
	# Front & back tilted A-frame panels (negative rot.x tilts top of front panel backward into an ^ shape)
	for side: float in [-1.0, 1.0]:
		var ang: float = -side * 0.24
		var pz: float = side * 0.16
		_box(root, Vector3(0.66, 1.06, 0.045), Vector3(0.0, 0.52, pz), wood, Vector3(ang, 0.0, 0.0))
		_box(root, Vector3(0.54, 0.78, 0.055), Vector3(0.0, 0.58, pz), slate, Vector3(ang, 0.0, 0.0))
	# Metal spreader bars
	for sx: float in [-0.32, 0.32]:
		_box(root, Vector3(0.02, 0.025, 0.32), Vector3(sx, 0.42, 0.0), steel)
	var lbl: Label3D = Label3D.new()
	lbl.text = "COFFEE\n美式 · 拿铁"
	lbl.font_size = 32
	lbl.modulate = Color("#F8FAFC")
	lbl.position = Vector3(0.0, 0.66, 0.16 + 0.035)
	lbl.rotation.x = -0.24
	root.add_child(lbl)


static func _build_planter(root: Node3D, _tint: Color) -> void:
	# Cream rounded ceramic pot with lush layered monstera leaves
	var pot: StandardMaterial3D = Materials3D.get_material("ceramic", Color("#E7DFD3"))
	var soil: StandardMaterial3D = Materials3D.get_material("wood_walnut", Color("#4E342E"))
	var stem: StandardMaterial3D = Materials3D.get_material("foliage", Color("#2E6F3E"))
	var leaf_a: StandardMaterial3D = Materials3D.get_material("foliage", Color("#3B8C4E"))
	var leaf_b: StandardMaterial3D = Materials3D.get_material("foliage", Color("#4FA360"))
	_cyl(root, 0.27, 0.38, Vector3(0.0, 0.20, 0.0), pot)
	_sphere(root, 0.27, Vector3(0.0, 0.16, 0.0), pot, Vector3(1.0, 0.65, 1.0))
	_cyl(root, 0.23, 0.04, Vector3(0.0, 0.38, 0.0), soil)
	for i: int in range(8):
		var ang: float = float(i) * (PI * 0.25)
		var tilt: float = 0.45 if (i % 2 == 0) else 0.72
		var r_off: float = 0.16 if (i % 2 == 0) else 0.28
		var ly: float = 0.80 if (i % 2 == 0) else 0.66
		_cyl(root, 0.015, 0.44, Vector3(cos(ang) * r_off * 0.5, 0.56, sin(ang) * r_off * 0.5), stem, Vector3(sin(ang) * tilt * 0.5, 0.0, -cos(ang) * tilt * 0.5))
		_sphere(root, 0.18, Vector3(cos(ang) * r_off, ly, sin(ang) * r_off), leaf_a if (i % 2 == 0) else leaf_b, Vector3(1.25, 0.18, 0.95))


static func _build_pendant_light(root: Node3D, tint: Color) -> Dictionary:
	var cord: StandardMaterial3D = Materials3D.get_material("dark_metal")
	var shade: StandardMaterial3D = Materials3D.get_material("steel", tint)
	_cyl(root, 0.02, 0.85, Vector3(0.0, 2.55, 0.0), cord)
	_cyl(root, 0.22, 0.22, Vector3(0.0, 2.08, 0.0), shade)
	_sphere(root, 0.09, Vector3(0.0, 1.98, 0.0), Materials3D.get_material("warm_glow"))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#FFD58A")
	light.light_energy = 1.45
	light.omni_range = 4.8
	light.position = Vector3(0.0, 1.85, 0.0)
	root.add_child(light)
	return {"light_node": light}


static func _build_lantern(root: Node3D, tint: Color) -> Dictionary:
	var glow: StandardMaterial3D = Materials3D.get_material("lantern_glow", tint)
	var gold: StandardMaterial3D = Materials3D.get_material("brass")
	var piv: Node3D = Node3D.new()
	piv.position = Vector3(0.0, 2.55, 0.0)
	root.add_child(piv)
	_cyl(piv, 0.018, 0.30, Vector3(0.0, -0.15, 0.0), gold)
	_sphere(piv, 0.24, Vector3(0.0, -0.45, 0.0), glow, Vector3(1.0, 1.25, 1.0))
	_cyl(piv, 0.13, 0.06, Vector3(0.0, -0.22, 0.0), gold)
	_cyl(piv, 0.11, 0.06, Vector3(0.0, -0.68, 0.0), gold)
	_cyl(piv, 0.02, 0.22, Vector3(0.0, -0.82, 0.0), gold)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#FF5A36")
	light.light_energy = 1.65
	light.omni_range = 4.6
	light.position = Vector3(0.0, -0.45, 0.0)
	piv.add_child(light)
	return {"sway_pivot": piv, "light_node": light}


static func _build_ac_unit(root: Node3D, tint: Color) -> void:
	var box_mat: StandardMaterial3D = Materials3D.get_material("steel", tint)
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal")
	var copper: StandardMaterial3D = Materials3D.get_material("matte", Color("#D97706"))
	_box(root, Vector3(0.84, 0.56, 0.34), Vector3(0.0, 1.55, 0.26), box_mat)
	_cyl(root, 0.20, 0.36, Vector3(-0.14, 1.55, 0.26), dark, Vector3(PI * 0.5, 0.0, 0.0))
	# L-brackets & copper pipe
	_box(root, Vector3(0.06, 0.18, 0.32), Vector3(-0.30, 1.22, 0.22), dark)
	_box(root, Vector3(0.06, 0.18, 0.32), Vector3(0.30, 1.22, 0.22), dark)
	_cyl(root, 0.025, 0.45, Vector3(0.46, 1.65, 0.18), copper)


static func _build_street_lamp(root: Node3D, tint: Color) -> Dictionary:
	var dark: StandardMaterial3D = Materials3D.get_material("dark_metal", tint)
	_cyl(root, 0.06, 3.2, Vector3(0.0, 1.6, 0.0), dark)
	_sphere(root, 0.22, Vector3(0.0, 3.25, 0.0), Materials3D.get_material("warm_glow"))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#FFE39F")
	light.light_energy = 1.8
	light.omni_range = 6.5
	light.position = Vector3(0.0, 3.3, 0.0)
	root.add_child(light)
	return {"light_node": light}


static func _build_tree(root: Node3D, tint: Color) -> void:
	var trunk: StandardMaterial3D = Materials3D.get_material("wood_walnut")
	var leaf: StandardMaterial3D = Materials3D.get_material("foliage", tint)
	_cyl(root, 0.15, 1.4, Vector3(0.0, 0.7, 0.0), trunk)
	_sphere(root, 0.78, Vector3(0.0, 1.85, 0.0), leaf)
	_sphere(root, 0.55, Vector3(0.35, 2.20, 0.20), Materials3D.get_material("foliage", tint.lightened(0.12)))


static func _build_shared_bike(root: Node3D, tint: Color) -> void:
	var frame: StandardMaterial3D = Materials3D.get_material("matte", tint)
	var wheel: StandardMaterial3D = Materials3D.get_material("dark_metal")
	_cyl(root, 0.26, 0.06, Vector3(-0.38, 0.26, 0.0), wheel, Vector3(PI * 0.5, 0.0, 0.0))
	_cyl(root, 0.26, 0.06, Vector3(0.38, 0.26, 0.0), wheel, Vector3(PI * 0.5, 0.0, 0.0))
	_box(root, Vector3(0.72, 0.08, 0.06), Vector3(0.0, 0.45, 0.0), frame)
	_box(root, Vector3(0.18, 0.14, 0.22), Vector3(0.34, 0.68, 0.0), wheel)


static func _build_parcel_locker(root: Node3D, tint: Color) -> void:
	var body: StandardMaterial3D = Materials3D.get_material("steel", tint)
	_box(root, Vector3(1.45, 1.85, 0.60), Vector3(0.0, 0.925, 0.0), body)
	_box(root, Vector3(0.38, 0.45, 0.62), Vector3(0.28, 1.15, 0.0), Materials3D.get_material("dark_metal"))


static func _build_rug(root: Node3D, tint: Color) -> void:
	_box(root, Vector3(2.20, 0.025, 1.65), Vector3(0.0, 0.015, 0.0), Materials3D.get_material("carpet", tint))


static func _build_stairs(root: Node3D, tint: Color) -> void:
	var tread_mat: StandardMaterial3D = Materials3D.get_material("wood_oak", tint)
	var stringer_mat: StandardMaterial3D = Materials3D.get_material("wood_walnut")
	var steps: int = 10
	var total_h: float = 3.0
	var total_d: float = 2.6
	var step_h: float = total_h / float(steps)
	var step_d: float = total_d / float(steps)

	# Solid risers & treads
	for i: int in range(steps):
		var y_top: float = float(i + 1) * step_h
		var z_pos: float = total_d * 0.5 - (float(i) + 0.5) * step_d
		# Solid riser block underneath
		_box(root, Vector3(1.16, y_top - 0.04, step_d + 0.01), Vector3(0.0, (y_top - 0.04) * 0.5, z_pos), stringer_mat)
		# Overhanging tread
		_box(root, Vector3(1.22, 0.06, step_d + 0.05), Vector3(0.0, y_top - 0.02, z_pos), tread_mat)

	# Side stringers & handrail
	var slope_len: float = sqrt(total_h * total_h + total_d * total_d)
	var slope_ang: float = atan2(total_h, total_d)
	for sx: float in [-0.60, 0.60]:
		_box(root, Vector3(0.07, 0.22, slope_len), Vector3(sx, total_h * 0.5 - 0.1, 0.0), stringer_mat, Vector3(slope_ang, 0.0, 0.0))
		# Handrail posts & rail
		_box(root, Vector3(0.06, 0.85, 0.06), Vector3(sx, 0.425 + step_h, total_d * 0.5 - 0.12), stringer_mat)
		_box(root, Vector3(0.06, 0.85, 0.06), Vector3(sx, total_h + 0.425, -total_d * 0.5 + 0.12), stringer_mat)
		_box(root, Vector3(0.06, 0.06, slope_len), Vector3(sx, total_h * 0.5 + 0.85, 0.0), tread_mat, Vector3(slope_ang, 0.0, 0.0))
