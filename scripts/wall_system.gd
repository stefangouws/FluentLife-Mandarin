extends Node2D

const LightingMaterials = preload("res://scripts/lighting_materials.gd")

const WALL_THICKNESS: float = 16.0
const WALL_BORDER_THICKNESS: float = 20.0
const WALL_INNER_THICKNESS: float = 14.0
const WALL_CROWN_THICKNESS: float = 6.0

var _next_id: int = 1
var _segments: Dictionary = {} # seg_id -> { id, p1, p2, pattern, tint, body }

var _ao_layer: Node2D
var _shadow_layer: Node2D
var _border_layer: Node2D
var _fill_layer: Node2D
var _crown_layer: Node2D


func _ready() -> void:
	_ao_layer = _WallPassLayer.new(self, "ao")
	_ao_layer.z_index = 1
	add_child(_ao_layer)

	_shadow_layer = _WallPassLayer.new(self, "shadow")
	_shadow_layer.z_index = 2
	add_child(_shadow_layer)

	_border_layer = _WallPassLayer.new(self, "border")
	_border_layer.z_index = 3
	add_child(_border_layer)

	_fill_layer = _WallPassLayer.new(self, "fill")
	_fill_layer.z_index = 4
	var wall_mat: ShaderMaterial = ShaderMaterial.new()
	wall_mat.shader = LightingMaterials.get_bevel_normal_shader()
	wall_mat.set_shader_parameter("shininess", 0.22)
	wall_mat.set_shader_parameter("specular_strength", 0.20)
	wall_mat.set_shader_parameter("bevel_strength", 0.25)
	_fill_layer.material = wall_mat
	add_child(_fill_layer)

	_crown_layer = _WallPassLayer.new(self, "crown")
	_crown_layer.z_index = 5
	_crown_layer.material = wall_mat
	add_child(_crown_layer)


func clear_all() -> void:
	for seg: Dictionary in _segments.values():
		var body: Node = seg["body"]
		if is_instance_valid(body):
			body.queue_free()
	_segments.clear()
	_next_id = 1
	_redraw_all_layers()


func add_segment(p1: Vector2, p2: Vector2, pattern: String = "plaster", tint: Color = Color("#F4EFE6"), forced_id: int = -1) -> int:
	if p1.distance_to(p2) < 6.0:
		return -1

	var seg_id: int = forced_id if forced_id > 0 else _next_id
	_next_id = maxi(_next_id, seg_id + 1)

	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var mid: Vector2 = (p1 + p2) * 0.5
	var angle: float = (p2 - p1).angle()
	var length: float = p1.distance_to(p2)
	body.position = mid
	body.rotation = angle
	add_child(body)

	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(length + 6.0, WALL_THICKNESS)
	col.shape = rect
	body.add_child(col)

	_segments[seg_id] = {
		"id": seg_id,
		"p1": p1,
		"p2": p2,
		"pattern": pattern,
		"tint": tint,
		"body": body,
	}
	_redraw_all_layers()
	return seg_id


func remove_segment(seg_id: int) -> Dictionary:
	if not _segments.has(seg_id):
		return {}
	var seg: Dictionary = _segments[seg_id]
	var data: Dictionary = {
		"id": seg["id"],
		"p1": seg["p1"],
		"p2": seg["p2"],
		"pattern": seg["pattern"],
		"tint": seg["tint"],
	}
	var body: Node = seg["body"]
	if is_instance_valid(body):
		body.queue_free()
	_segments.erase(seg_id)
	_redraw_all_layers()
	return data


func recolor_segment(seg_id: int, pattern: String, tint: Color) -> Dictionary:
	if not _segments.has(seg_id):
		return {}
	var seg: Dictionary = _segments[seg_id]
	var old_data: Dictionary = {"pattern": seg["pattern"], "tint": seg["tint"]}
	seg["pattern"] = pattern
	seg["tint"] = tint
	_redraw_all_layers()
	return old_data


func find_nearest_wall(world_pos: Vector2, max_dist: float = 28.0) -> Dictionary:
	var best_dist: float = max_dist
	var best_result: Dictionary = {}

	for seg_id: int in _segments.keys():
		var seg: Dictionary = _segments[seg_id]
		var p1: Vector2 = seg["p1"]
		var p2: Vector2 = seg["p2"]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(world_pos, p1, p2)
		var d: float = world_pos.distance_to(closest)
		if d < best_dist:
			best_dist = d
			best_result = {
				"seg_id": seg_id,
				"proj_pos": closest,
				"angle": (p2 - p1).angle(),
				"dist": d,
				"p1": p1,
				"p2": p2,
				"pattern": seg["pattern"],
				"tint": seg["tint"],
			}
	return best_result


func split_segment_for_door(seg_id: int, door_pos: Vector2, opening_width: float = 48.0) -> Dictionary:
	if not _segments.has(seg_id):
		return {}
	var seg: Dictionary = _segments[seg_id]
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

	if p1.distance_to(left_end) >= 10.0 and (left_end - p1).dot(dir) > 0.0:
		var lid: int = add_segment(p1, left_end, pattern, tint)
		if lid > 0:
			created_ids.append(lid)

	if right_start.distance_to(p2) >= 10.0 and (p2 - right_start).dot(dir) > 0.0:
		var rid: int = add_segment(right_start, p2, pattern, tint)
		if rid > 0:
			created_ids.append(rid)

	return {"removed": removed, "created_ids": created_ids}


func is_point_overlapping_wall(world_pos: Vector2, radius: float = 20.0) -> bool:
	return not find_nearest_wall(world_pos, radius).is_empty()


func export_data() -> Array:
	var out: Array = []
	for seg: Dictionary in _segments.values():
		var p1: Vector2 = seg["p1"]
		var p2: Vector2 = seg["p2"]
		var tint: Color = seg["tint"]
		out.append({
			"p1": [p1.x, p1.y],
			"p2": [p2.x, p2.y],
			"pattern": seg["pattern"],
			"tint": tint.to_html(),
		})
	return out


func import_data(arr: Array) -> void:
	clear_all()
	for item: Dictionary in arr:
		var p1a: Array = item["p1"]
		var p2a: Array = item["p2"]
		var p1: Vector2 = Vector2(float(p1a[0]), float(p1a[1]))
		var p2: Vector2 = Vector2(float(p2a[0]), float(p2a[1]))
		var pattern: String = str(item.get("pattern", "plaster"))
		var tint: Color = Color.html(str(item.get("tint", "#F4EFE6")))
		add_segment(p1, p2, pattern, tint)


func _redraw_all_layers() -> void:
	if _ao_layer != null:
		_ao_layer.queue_redraw()
	if _shadow_layer != null:
		_shadow_layer.queue_redraw()
	if _border_layer != null:
		_border_layer.queue_redraw()
	if _fill_layer != null:
		_fill_layer.queue_redraw()
	if _crown_layer != null:
		_crown_layer.queue_redraw()


func _pattern_color(pattern: String, tint: Color) -> Color:
	match pattern:
		"sage":
			return Color("#B8CBB8").lerp(tint, 0.35)
		"brick":
			return Color("#C67D63").lerp(tint, 0.25)
		_:
			return tint


class _WallPassLayer extends Node2D:
	var _owner_sys: Node2D
	var _pass_type: String

	func _init(owner_sys: Node2D, pass_type: String) -> void:
		_owner_sys = owner_sys
		_pass_type = pass_type

	func _draw() -> void:
		var segs: Dictionary = _owner_sys._segments
		var shadow_col: Color = Color(0.0, 0.0, 0.0, 0.14)
		var border_col: Color = Color("#2C313C")
		var shadow_off: Vector2 = Vector2(4.0, 6.0)

		for seg: Dictionary in segs.values():
			var p1: Vector2 = seg["p1"]
			var p2: Vector2 = seg["p2"]
			var dir: Vector2 = (p2 - p1).normalized()
			var cap_ext: Vector2 = dir * 9.0

			match _pass_type:
				"ao":
					draw_line(p1 - cap_ext, p2 + cap_ext, Color(0.02, 0.03, 0.06, 0.14), WALL_BORDER_THICKNESS + 18.0, true)
					draw_line(p1 - cap_ext, p2 + cap_ext, Color(0.02, 0.03, 0.06, 0.18), WALL_BORDER_THICKNESS + 8.0, true)
					draw_circle(p1, 14.0, Color(0.02, 0.03, 0.06, 0.12))
					draw_circle(p2, 14.0, Color(0.02, 0.03, 0.06, 0.12))
				"shadow":
					draw_line(p1 - cap_ext + shadow_off, p2 + cap_ext + shadow_off, Color(0.0, 0.0, 0.0, 0.10), WALL_BORDER_THICKNESS + 8.0, true)
					draw_line(p1 - cap_ext + shadow_off, p2 + cap_ext + shadow_off, shadow_col, WALL_BORDER_THICKNESS, true)
					if absf(p2.y - p1.y) < 4.0:
						draw_line(p1 - cap_ext + Vector2(0.0, 11.0), p2 + cap_ext + Vector2(0.0, 11.0), shadow_col, 12.0, true)
				"border":
					draw_line(p1 - cap_ext, p2 + cap_ext, border_col, WALL_BORDER_THICKNESS, true)
					if absf(p2.y - p1.y) < 4.0:
						draw_line(p1 - cap_ext + Vector2(0.0, 8.0), p2 + cap_ext + Vector2(0.0, 8.0), border_col, 10.0, true)
				"fill":
					var fill_col: Color = _owner_sys._pattern_color(seg["pattern"], seg["tint"])
					var inner_ext: Vector2 = dir * 6.5
					if absf(p2.y - p1.y) < 4.0:
						draw_line(p1 - inner_ext + Vector2(0.0, 7.0), p2 + inner_ext + Vector2(0.0, 7.0), fill_col.darkened(0.14), 8.0, true)
					draw_line(p1 - inner_ext, p2 + inner_ext, fill_col, WALL_INNER_THICKNESS, true)
				"crown":
					var fill_col: Color = _owner_sys._pattern_color(seg["pattern"], seg["tint"])
					var crown_col: Color = fill_col.lightened(0.22)
					var crown_ext: Vector2 = dir * 3.0
					draw_line(p1 - crown_ext, p2 + crown_ext, crown_col, WALL_CROWN_THICKNESS, true)
