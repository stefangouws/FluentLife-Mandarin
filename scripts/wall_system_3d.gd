extends Node3D

const Materials3D = preload("res://scripts/materials_3d.gd")

const TILE_SIZE: float = 1.6
const FLOOR_HEIGHT: float = 3.0
const WALL_THICKNESS: float = 0.24
const CUTAWAY_HEIGHT: float = 0.55
const WALLS_DOWN_HEIGHT: float = 0.34

enum WallMode { WALLS_UP, CUTAWAY, WALLS_DOWN }

var active_floor: int = 0
var wall_mode: int = WallMode.CUTAWAY
var camera_quadrant: int = 0 # 0..3

var _next_id: int = 1
var _segments: Dictionary = {} # seg_id -> { id, floor, p1, p2, pattern, tint, node }
var _floor_tiles: Dictionary = {} # "floor_x_z" -> { floor, cell, type, mesh }
var _roofs_root: Node3D
var _roof_entries: Array[Dictionary] = [] # { top_floor, node }


func _ready() -> void:
	_roofs_root = Node3D.new()
	_roofs_root.name = "RoofsRoot"
	add_child(_roofs_root)


func clear_all() -> void:
	for seg: Dictionary in _segments.values():
		var n: Node = seg["node"]
		if is_instance_valid(n):
			n.queue_free()
	_segments.clear()
	_next_id = 1

	for ft: Dictionary in _floor_tiles.values():
		var m: Node = ft["mesh"]
		if is_instance_valid(m):
			m.queue_free()
	_floor_tiles.clear()

	for r: Dictionary in _roof_entries:
		var rn: Node = r["node"]
		if is_instance_valid(rn):
			rn.queue_free()
	_roof_entries.clear()


func set_floor_and_mode(p_floor: int, p_mode: int, p_quadrant: int) -> void:
	active_floor = clampi(p_floor, 0, 2)
	wall_mode = p_mode
	camera_quadrant = posmod(p_quadrant, 4)
	_refresh_visibility_and_cutaways()


func _refresh_visibility_and_cutaways() -> void:
	var show_all_floors: bool = (wall_mode == WallMode.WALLS_UP)
	for ft: Dictionary in _floor_tiles.values():
		var fl: int = int(ft["floor"])
		var m: Node3D = ft["mesh"]
		if is_instance_valid(m):
			m.visible = show_all_floors or (fl <= active_floor)

	var cam_view_dir: Vector3 = _get_camera_forward_xz()

	for seg: Dictionary in _segments.values():
		var fl: int = int(seg["floor"])
		var node: Node3D = seg["node"]
		if not is_instance_valid(node):
			continue
		if not show_all_floors and fl > active_floor:
			node.visible = false
			continue
		node.visible = true

		var target_h: float = FLOOR_HEIGHT
		if not show_all_floors and fl == active_floor:
			if wall_mode == WallMode.WALLS_DOWN:
				target_h = WALLS_DOWN_HEIGHT
			elif wall_mode == WallMode.CUTAWAY:
				var p1: Vector2 = seg["p1"]
				var p2: Vector2 = seg["p2"]
				var is_front_wall: bool = false
				var outward: Vector3 = _get_outward_normal(p1, p2, fl)
				if outward != Vector3.ZERO:
					# Exterior-facing wall whose outside faces the camera -> hide low (street / front-left / front-right sides).
					is_front_wall = outward.dot(-cam_view_dir) > 0.3
				else:
					# Interior partition (or ambiguous): legacy heuristic.
					var seg_dir: Vector3 = Vector3(p2.x - p1.x, 0.0, p2.y - p1.y).normalized()
					var seg_norm: Vector3 = Vector3(-seg_dir.z, 0.0, seg_dir.x)
					var mid: Vector3 = Vector3((p1.x + p2.x) * 0.5, 0.0, (p1.y + p2.y) * 0.5)
					var dot_cam: float = seg_norm.dot(cam_view_dir)
					is_front_wall = (mid.z > 20.0 and dot_cam < -0.15) or (dot_cam < -0.35)
					if absf(p2.y - p1.y) < 0.1 and cam_view_dir.z < 0.0:
						if int(roundf(p1.y / TILE_SIZE)) in [13, 18]:
							is_front_wall = true
					elif absf(p2.x - p1.x) < 0.1 and cam_view_dir.x < 0.0:
						if int(roundf(p1.x / TILE_SIZE)) in [16, 31]:
							is_front_wall = true
				if is_front_wall:
					target_h = CUTAWAY_HEIGHT

		node.set_wall_height(target_h)

	for r: Dictionary in _roof_entries:
		var rn: Node3D = r["node"]
		if is_instance_valid(rn):
			rn.visible = show_all_floors


const INDOOR_TILES: Array[String] = ["floor", "stone_tile", "carpet"]


func _is_indoor_at(floor_idx: int, world_xz: Vector2) -> bool:
	var cell: Vector2i = Vector2i(floori(world_xz.x / TILE_SIZE), floori(world_xz.y / TILE_SIZE))
	return get_floor_tile_type(floor_idx, cell) in INDOOR_TILES


## Returns the unit outward normal (XZ) of an exterior wall (indoor on exactly one side), else Vector3.ZERO.
func _get_outward_normal(p1: Vector2, p2: Vector2, floor_idx: int) -> Vector3:
	var d: Vector2 = p2 - p1
	if d.length_squared() < 0.0001:
		return Vector3.ZERO
	var n2: Vector2 = Vector2(-d.y, d.x).normalized()
	var mid: Vector2 = (p1 + p2) * 0.5
	var side_a: bool = _is_indoor_at(floor_idx, mid + n2 * TILE_SIZE * 0.5)
	var side_b: bool = _is_indoor_at(floor_idx, mid - n2 * TILE_SIZE * 0.5)
	if side_a == side_b:
		return Vector3.ZERO
	var out2: Vector2 = -n2 if side_a else n2
	return Vector3(out2.x, 0.0, out2.y)


func _get_camera_forward_xz() -> Vector3:
	# Quadrant 0: camera looks from (+X, +Z) toward (-X, -Z)
	var yaw: float = deg_to_rad(45.0 + float(camera_quadrant) * 90.0)
	return Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()


func set_floor_tile(floor_idx: int, cell: Vector2i, tile_type: String) -> void:
	var key: String = "%d_%d_%d" % [floor_idx, cell.x, cell.y]
	if tile_type == "empty":
		if _floor_tiles.has(key):
			var old_m: Node = _floor_tiles[key]["mesh"]
			if is_instance_valid(old_m):
				old_m.queue_free()
			_floor_tiles.erase(key)
		return

	if _floor_tiles.has(key):
		var cur: Dictionary = _floor_tiles[key]
		if cur["type"] == tile_type:
			return
		var m: MeshInstance3D = cur["mesh"]
		m.material_override = _get_floor_material(tile_type)
		cur["type"] = tile_type
		return

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	var thickness: float = 0.12 if floor_idx == 0 else 0.14
	box.size = Vector3(TILE_SIZE, thickness, TILE_SIZE)
	mesh_inst.mesh = box
	mesh_inst.material_override = _get_floor_material(tile_type)
	mesh_inst.position = Vector3(
		(float(cell.x) + 0.5) * TILE_SIZE,
		float(floor_idx) * FLOOR_HEIGHT - thickness * 0.5,
		(float(cell.y) + 0.5) * TILE_SIZE
	)
	mesh_inst.visible = floor_idx <= active_floor
	add_child(mesh_inst)

	_floor_tiles[key] = {
		"floor": floor_idx,
		"cell": cell,
		"type": tile_type,
		"mesh": mesh_inst,
	}


func get_floor_tile_type(floor_idx: int, cell: Vector2i) -> String:
	var key: String = "%d_%d_%d" % [floor_idx, cell.x, cell.y]
	if _floor_tiles.has(key):
		return str(_floor_tiles[key]["type"])
	return "grass" if floor_idx == 0 else "empty"


func _get_floor_material(tile_type: String) -> StandardMaterial3D:
	match tile_type:
		"floor": return Materials3D.get_material("wood_oak", Color("#C99663"))
		"stone_tile": return Materials3D.get_material("stone_tile", Color("#EAE4D9"))
		"carpet": return Materials3D.get_material("carpet", Color("#D6C6B2"))
		"sidewalk": return Materials3D.get_material("sidewalk", Color("#C2C7CE"))
		"road": return Materials3D.get_material("road", Color("#3F444C"))
		"crosswalk": return Materials3D.get_material("crosswalk", Color("#F1F5F9"))
		_: return Materials3D.get_material("grass", Color("#6BB35C"))


func add_segment(p1: Vector2, p2: Vector2, pattern: String = "timber_plaster", tint: Color = Color("#F5F0E6"), floor_idx: int = 0, forced_id: int = -1) -> int:
	if p1.distance_to(p2) < 0.2:
		return -1

	var seg_id: int = forced_id if forced_id > 0 else _next_id
	_next_id = maxi(_next_id, seg_id + 1)

	var seg_node: _WallSegment3D = _WallSegment3D.new()
	seg_node.setup(p1, p2, pattern, tint, floor_idx)
	add_child(seg_node)

	_segments[seg_id] = {
		"id": seg_id,
		"floor": floor_idx,
		"p1": p1,
		"p2": p2,
		"pattern": pattern,
		"tint": tint,
		"node": seg_node,
	}
	_refresh_visibility_and_cutaways()
	return seg_id


func remove_segment(seg_id: int) -> Dictionary:
	if not _segments.has(seg_id):
		return {}
	var seg: Dictionary = _segments[seg_id]
	var data: Dictionary = {
		"id": seg["id"],
		"floor": seg["floor"],
		"p1": seg["p1"],
		"p2": seg["p2"],
		"pattern": seg["pattern"],
		"tint": seg["tint"],
	}
	var n: Node = seg["node"]
	if is_instance_valid(n):
		n.queue_free()
	_segments.erase(seg_id)
	return data


func recolor_segment(seg_id: int, pattern: String, tint: Color) -> Dictionary:
	if not _segments.has(seg_id):
		return {}
	var seg: Dictionary = _segments[seg_id]
	var old_data: Dictionary = {"pattern": seg["pattern"], "tint": seg["tint"]}
	seg["pattern"] = pattern
	seg["tint"] = tint
	var n: _WallSegment3D = seg["node"]
	if is_instance_valid(n):
		n.rebuild(pattern, tint)
	return old_data


func find_nearest_wall(world_xz: Vector2, floor_idx: int = 0, max_dist: float = 0.85) -> Dictionary:
	var best_dist: float = max_dist
	var best_result: Dictionary = {}

	for seg_id: int in _segments.keys():
		var seg: Dictionary = _segments[seg_id]
		if int(seg["floor"]) != floor_idx:
			continue
		var p1: Vector2 = seg["p1"]
		var p2: Vector2 = seg["p2"]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(world_xz, p1, p2)
		var d: float = world_xz.distance_to(closest)
		if d < best_dist:
			best_dist = d
			best_result = {
				"seg_id": seg_id,
				"floor": floor_idx,
				"proj_pos": closest,
				"angle": -(p2 - p1).angle(),
				"dist": d,
				"p1": p1,
				"p2": p2,
				"pattern": seg["pattern"],
				"tint": seg["tint"],
			}
	return best_result


func split_segment_for_door(seg_id: int, door_pos: Vector2, opening_width: float = 1.25) -> Dictionary:
	if not _segments.has(seg_id):
		return {}
	var seg: Dictionary = _segments[seg_id]
	var floor_idx: int = int(seg["floor"])
	var p1: Vector2 = seg["p1"]
	var p2: Vector2 = seg["p2"]
	var pattern: String = seg["pattern"]
	var tint: Color = seg["tint"]
	var dir: Vector2 = (p2 - p1).normalized()
	var half_open: float = opening_width * 0.5

	var removed: Dictionary = remove_segment(seg_id)
	var created_ids: Array[int] = []

	var left_end: Vector2 = door_pos - dir * half_open
	var right_start: Vector2 = door_pos + dir * half_open

	if p1.distance_to(left_end) >= 0.25 and (left_end - p1).dot(dir) > 0.0:
		var lid: int = add_segment(p1, left_end, pattern, tint, floor_idx)
		if lid > 0:
			created_ids.append(lid)

	if right_start.distance_to(p2) >= 0.25 and (p2 - right_start).dot(dir) > 0.0:
		var rid: int = add_segment(right_start, p2, pattern, tint, floor_idx)
		if rid > 0:
			created_ids.append(rid)

	return {"removed": removed, "created_ids": created_ids}


func is_point_overlapping_wall(world_xz: Vector2, floor_idx: int = 0, radius: float = 0.45) -> bool:
	return not find_nearest_wall(world_xz, floor_idx, radius).is_empty()


func build_chinese_roof(gx1: int, gz1: int, gx2: int, gz2: int, top_floor: int, has_dormers: bool = false, sign_text: String = "") -> void:
	var roof_node: Node3D = Node3D.new()
	var x1: float = float(gx1) * TILE_SIZE
	var z1: float = float(gz1) * TILE_SIZE
	var w: float = float(gx2 - gx1) * TILE_SIZE
	var d: float = float(gz2 - gz1) * TILE_SIZE
	var base_y: float = float(top_floor + 1) * FLOOR_HEIGHT
	var cx: float = x1 + w * 0.5
	var cz: float = z1 + d * 0.5
	var roof_h: float = clampf(d * 0.24, 2.2, 3.4)

	# Eave timber overhang frame
	var eave: MeshInstance3D = MeshInstance3D.new()
	var eave_box: BoxMesh = BoxMesh.new()
	eave_box.size = Vector3(w + 1.0, 0.16, d + 1.0)
	eave.mesh = eave_box
	eave.material_override = Materials3D.get_material("wood_walnut")
	eave.position = Vector3(cx, base_y + 0.02, cz)
	roof_node.add_child(eave)

	# Smooth continuous hipped-gable pitched roof ArrayMesh (zero stepped blocks)
	var hw: float = w * 0.5 + 0.65
	var hd: float = d * 0.5 + 0.65
	var ridge_hw: float = maxf(1.2, hw - hd * 0.58)
	var eave_y: float = base_y + 0.10
	var corner_y: float = eave_y + 0.24 # Subtle upturned Feiyan eave corners
	var ridge_y: float = eave_y + roof_h

	var fl: Vector3 = Vector3(cx - hw, corner_y, cz + hd)
	var fr: Vector3 = Vector3(cx + hw, corner_y, cz + hd)
	var br: Vector3 = Vector3(cx + hw, corner_y, cz - hd)
	var bl: Vector3 = Vector3(cx - hw, corner_y, cz - hd)
	var rl: Vector3 = Vector3(cx - ridge_hw, ridge_y, cz)
	var rr: Vector3 = Vector3(cx + ridge_hw, ridge_y, cz)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Front slope (fl, fr, rr, rl)
	_add_roof_quad(st, fl, fr, rr, rl, Vector2(0.0, 0.0), Vector2(6.0, 3.0))
	# Back slope (br, bl, rl, rr)
	_add_roof_quad(st, br, bl, rl, rr, Vector2(0.0, 0.0), Vector2(6.0, 3.0))
	# Left hip (bl, fl, rl)
	_add_roof_tri(st, bl, fl, rl, Vector2(0.0, 0.0), Vector2(3.0, 0.0), Vector2(1.5, 3.0))
	# Right hip (fr, br, rr)
	_add_roof_tri(st, fr, br, rr, Vector2(0.0, 0.0), Vector2(3.0, 0.0), Vector2(1.5, 3.0))

	st.generate_normals()
	var roof_mesh_inst: MeshInstance3D = MeshInstance3D.new()
	roof_mesh_inst.mesh = st.commit()
	var rmat: StandardMaterial3D = Materials3D.get_material("roof_tile").duplicate()
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof_mesh_inst.material_override = rmat
	roof_node.add_child(roof_mesh_inst)

	# Central ridge cap beam
	var ridge: MeshInstance3D = MeshInstance3D.new()
	var rbox: BoxMesh = BoxMesh.new()
	rbox.size = Vector3(ridge_hw * 2.0 + 0.25, 0.20, 0.28)
	ridge.mesh = rbox
	ridge.material_override = Materials3D.get_material("roof_tile", Color("#252A33"))
	ridge.position = Vector3(cx, ridge_y + 0.06, cz)
	roof_node.add_child(ridge)

	# Dormer windows for 3-story apartment (matching dxvsdp)
	if has_dormers:
		for dx: float in [-w * 0.24, w * 0.24]:
			var dorm: MeshInstance3D = MeshInstance3D.new()
			var dbox: BoxMesh = BoxMesh.new()
			dbox.size = Vector3(1.8, 0.9, 1.3)
			dorm.mesh = dbox
			dorm.material_override = Materials3D.get_material("wood_walnut")
			dorm.position = Vector3(cx + dx, base_y + 0.85, cz + d * 0.22)
			roof_node.add_child(dorm)

			var droof: MeshInstance3D = MeshInstance3D.new()
			var drbox: BoxMesh = BoxMesh.new()
			drbox.size = Vector3(2.05, 0.20, 1.55)
			droof.mesh = drbox
			droof.material_override = Materials3D.get_material("roof_tile")
			droof.position = Vector3(cx + dx, base_y + 1.35, cz + d * 0.22)
			roof_node.add_child(droof)

	# Carved wooden signboard (e.g. 咖啡馆)
	if not sign_text.is_empty():
		var board: MeshInstance3D = MeshInstance3D.new()
		var bbox: BoxMesh = BoxMesh.new()
		bbox.size = Vector3(2.8, 0.85, 0.16)
		board.mesh = bbox
		board.material_override = Materials3D.get_material("wood_oak", Color("#A46C3C"))
		board.position = Vector3(cx, base_y - 0.15, z1 + d + 0.28)
		roof_node.add_child(board)

		var lbl: Label3D = Label3D.new()
		lbl.text = sign_text
		lbl.font_size = 72
		lbl.modulate = Color("#2C1A0E")
		lbl.position = Vector3(cx, base_y - 0.15, z1 + d + 0.38)
		roof_node.add_child(lbl)

	_roofs_root.add_child(roof_node)
	_roof_entries.append({"top_floor": top_floor, "node": roof_node})
	_refresh_visibility_and_cutaways()


func _add_roof_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_uv(uvb)
	st.add_vertex(b)
	st.set_uv(uvc)
	st.add_vertex(c)


func _add_roof_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv_min: Vector2, uv_max: Vector2) -> void:
	_add_roof_tri(st, a, b, c, Vector2(uv_min.x, uv_min.y), Vector2(uv_max.x, uv_min.y), Vector2(uv_max.x, uv_max.y))
	_add_roof_tri(st, a, c, d, Vector2(uv_min.x, uv_min.y), Vector2(uv_max.x, uv_max.y), Vector2(uv_min.x, uv_max.y))


func export_data() -> Dictionary:
	var segs_out: Array = []
	for seg: Dictionary in _segments.values():
		var p1: Vector2 = seg["p1"]
		var p2: Vector2 = seg["p2"]
		var tint: Color = seg["tint"]
		segs_out.append({
			"floor": seg["floor"],
			"p1": [p1.x, p1.y],
			"p2": [p2.x, p2.y],
			"pattern": seg["pattern"],
			"tint": tint.to_html(),
		})
	var tiles_out: Array = []
	for ft: Dictionary in _floor_tiles.values():
		var c: Vector2i = ft["cell"]
		tiles_out.append([ft["floor"], c.x, c.y, ft["type"]])
	return {"walls": segs_out, "tiles": tiles_out}


func import_data(data: Dictionary) -> void:
	clear_all()
	for t: Array in data.get("tiles", []):
		set_floor_tile(int(t[0]), Vector2i(int(t[1]), int(t[2])), str(t[3]))
	for item: Dictionary in data.get("walls", []):
		var p1a: Array = item["p1"]
		var p2a: Array = item["p2"]
		add_segment(
			Vector2(float(p1a[0]), float(p1a[1])),
			Vector2(float(p2a[0]), float(p2a[1])),
			str(item.get("pattern", "timber_plaster")),
			Color.html(str(item.get("tint", "#F5F0E6"))),
			int(item.get("floor", 0))
		)


class _WallSegment3D extends Node3D:
	var _p1: Vector2
	var _p2: Vector2
	var _pattern: String
	var _tint: Color
	var _floor_idx: int
	var _length: float
	var _cur_height: float = FLOOR_HEIGHT

	var _body: StaticBody3D
	var _col: CollisionShape3D
	var _visual_root: Node3D

	func setup(p1: Vector2, p2: Vector2, pattern: String, tint: Color, floor_idx: int) -> void:
		_p1 = p1
		_p2 = p2
		_pattern = pattern
		_tint = tint
		_floor_idx = floor_idx
		_length = p1.distance_to(p2)

		var mid: Vector2 = (p1 + p2) * 0.5
		position = Vector3(mid.x, float(floor_idx) * FLOOR_HEIGHT, mid.y)
		rotation.y = -(p2 - p1).angle()

		_body = StaticBody3D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		add_child(_body)

		_col = CollisionShape3D.new()
		var bshape: BoxShape3D = BoxShape3D.new()
		bshape.size = Vector3(_length + 0.16, FLOOR_HEIGHT, WALL_THICKNESS)
		_col.shape = bshape
		_col.position = Vector3(0.0, FLOOR_HEIGHT * 0.5, 0.0)
		_body.add_child(_col)

		_visual_root = Node3D.new()
		add_child(_visual_root)
		rebuild(pattern, tint)

	func set_wall_height(h: float) -> void:
		if absf(_cur_height - h) < 0.02:
			return
		_cur_height = h
		rebuild(_pattern, _tint)

	func rebuild(pattern: String, tint: Color) -> void:
		_pattern = pattern
		_tint = tint
		for ch: Node in _visual_root.get_children():
			ch.queue_free()

		var h: float = _cur_height
		var plinth_h: float = 0.28 if _floor_idx == 0 else 0.0
		var cap_h: float = 0.08
		var main_h: float = maxf(0.10, h - plinth_h - cap_h)
		# Tiny deterministic offset on Z-oriented walls to eliminate corner Z-fighting
		var is_z_wall: bool = absf(_p2.x - _p1.x) < 0.05
		var y_bias: float = 0.002 if is_z_wall else 0.0

		# Base stone-brick plinth (no overlap with infill)
		if plinth_h > 0.0:
			var plinth: MeshInstance3D = MeshInstance3D.new()
			var pbox: BoxMesh = BoxMesh.new()
			pbox.size = Vector3(_length + (0.04 if is_z_wall else 0.22), plinth_h, WALL_THICKNESS + 0.05)
			plinth.mesh = pbox
			plinth.material_override = Materials3D.get_material("stone_plinth")
			plinth.position = Vector3(0.0, plinth_h * 0.5 + y_bias, 0.0)
			_visual_root.add_child(plinth)

		# Main wall infill (sits strictly between plinth and cap)
		var infill: MeshInstance3D = MeshInstance3D.new()
		var ibox: BoxMesh = BoxMesh.new()
		ibox.size = Vector3(_length + (0.02 if is_z_wall else 0.16), main_h, WALL_THICKNESS)
		infill.mesh = ibox
		var mat_id: String = "plaster"
		var use_tint: Color = tint
		if pattern == "sage":
			use_tint = Color("#B8CBB8").lerp(tint, 0.35)
		elif pattern == "brick":
			mat_id = "stone_plinth"
			use_tint = Color("#C67D63").lerp(tint, 0.30)
		infill.material_override = Materials3D.get_material(mat_id, use_tint)
		infill.position = Vector3(0.0, plinth_h + main_h * 0.5 + y_bias, 0.0)
		_visual_root.add_child(infill)

		# Cutaway slate/wood top cap (sits strictly on top of infill)
		var cap: MeshInstance3D = MeshInstance3D.new()
		var cbox: BoxMesh = BoxMesh.new()
		cbox.size = Vector3(_length + (0.04 if is_z_wall else 0.20), cap_h, WALL_THICKNESS + 0.04)
		cap.mesh = cbox
		cap.material_override = Materials3D.get_material("slate_cap" if pattern != "timber_plaster" else "wood_walnut")
		cap.position = Vector3(0.0, h - cap_h * 0.5 + y_bias, 0.0)
		_visual_root.add_child(cap)

		# Timber-frame posts & cross-beams (strictly below cap to avoid Z-fighting)
		if pattern == "timber_plaster" and h > 0.7:
			var post_h: float = h - cap_h - 0.004
			var post_count: int = maxi(2, int(roundf(_length / 1.6)) + 1)
			for i: int in range(post_count):
				var px: float = -_length * 0.5 + (float(i) / float(post_count - 1)) * _length
				var post: MeshInstance3D = MeshInstance3D.new()
				var post_box: BoxMesh = BoxMesh.new()
				post_box.size = Vector3(0.16, post_h, WALL_THICKNESS + 0.05)
				post.mesh = post_box
				post.material_override = Materials3D.get_material("wood_walnut")
				post.position = Vector3(px, post_h * 0.5 + y_bias, 0.0)
				_visual_root.add_child(post)

			var beam: MeshInstance3D = MeshInstance3D.new()
			var bbox: BoxMesh = BoxMesh.new()
			bbox.size = Vector3(_length + 0.06, 0.14, WALL_THICKNESS + 0.04)
			beam.mesh = bbox
			beam.material_override = Materials3D.get_material("wood_walnut")
			beam.position = Vector3(0.0, h * 0.68 + y_bias, 0.0)
			_visual_root.add_child(beam)
