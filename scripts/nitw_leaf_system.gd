extends Node2D
## Night in the Woods interactive autumn ginkgo leaf system (100% code-drawn).
## Ground leaf clusters burst, spin, and flutter upward when characters run or land through them,
## plus ambient golden ginkgo leaves drifting across the dusk sky.

const LEAF_COLORS: Array[Color] = [
	Color("#F4CA4E"),
	Color("#E6A92E"),
	Color("#D88E24"),
	Color("#F9DE78"),
]

var scene_width: float = 2200.0
var floor_y: float = 612.0
var ambient_enabled: bool = true

var _ground_leaves: Array[Dictionary] = []
var _ambient_leaves: Array[Dictionary] = []


func setup(p_width: float, p_floor_y: float, p_ambient: bool = true, leaf_count: int = 95) -> void:
	scene_width = p_width
	floor_y = p_floor_y
	ambient_enabled = p_ambient
	_ground_leaves.clear()
	_ambient_leaves.clear()

	for i: int in range(leaf_count):
		var lx: float = randf_range(60.0, scene_width - 60.0)
		var ly: float = floor_y + randf_range(-4.0, 10.0)
		_ground_leaves.append({
			"x": lx, "y": ly, "rest_y": ly,
			"vx": 0.0, "vy": 0.0,
			"rot": randf_range(0.0, TAU), "vrot": 0.0,
			"scale": randf_range(0.75, 1.25),
			"col": LEAF_COLORS[i % LEAF_COLORS.size()],
			"airborne": false,
			"phase": randf_range(0.0, TAU),
		})

	if ambient_enabled:
		for j: int in range(28):
			_ambient_leaves.append({
				"x": randf_range(0.0, scene_width),
				"y": randf_range(0.0, floor_y),
				"vx": randf_range(-28.0, -14.0),
				"vy": randf_range(22.0, 42.0),
				"rot": randf_range(0.0, TAU),
				"phase": randf_range(0.0, TAU),
				"scale": randf_range(0.7, 1.15),
				"col": LEAF_COLORS[j % LEAF_COLORS.size()],
			})


## Sweeps a dramatic diagonal cluster of golden ginkgo leaves across the active camera!
func trigger_wind_gust(center_x: float) -> void:
	for leaf: Dictionary in _ground_leaves:
		var dx: float = absf(float(leaf["x"]) - center_x)
		if dx < 680.0 and randf() < 0.45:
			leaf["airborne"] = true
			leaf["vx"] = randf_range(-240.0, -135.0)
			leaf["vy"] = randf_range(-190.0, -75.0)
			leaf["vrot"] = randf_range(-11.0, -4.0)
	if ambient_enabled:
		for i: int in range(14):
			_ambient_leaves.append({
				"x": center_x + randf_range(380.0, 760.0),
				"y": randf_range(-30.0, 260.0),
				"vx": randf_range(-260.0, -165.0),
				"vy": randf_range(75.0, 145.0),
				"rot": randf_range(0.0, TAU),
				"phase": randf_range(0.0, TAU),
				"scale": randf_range(0.85, 1.30),
				"col": LEAF_COLORS[i % LEAF_COLORS.size()],
				"gust": true,
			})
		# Cap ambient list so gusts never accumulate unboundedly
		while _ambient_leaves.size() > 56:
			_ambient_leaves.pop_front()


## Call whenever the player or an NPC moves along the ground or lands from a jump!
func disturb_at(world_x: float, world_y: float, impulse_vx: float, strength: float = 1.0) -> void:
	var radius: float = 54.0 * strength
	for leaf: Dictionary in _ground_leaves:
		var dx: float = float(leaf["x"]) - world_x
		var dy: float = float(leaf["y"]) - world_y
		if absf(dx) < radius and absf(dy) < 42.0:
			var kick: float = (1.0 - absf(dx) / radius) * strength
			if kick > 0.15 and (not bool(leaf["airborne"]) or float(leaf["vy"]) > -30.0):
				leaf["airborne"] = true
				leaf["vx"] = impulse_vx * randf_range(0.35, 0.78) + randf_range(-65.0, 65.0) * kick
				leaf["vy"] = randf_range(-240.0, -110.0) * maxf(0.65, kick)
				leaf["vrot"] = randf_range(-9.0, 9.0)


func _process(delta: float) -> void:
	for leaf: Dictionary in _ground_leaves:
		if not bool(leaf["airborne"]):
			continue
		leaf["phase"] = float(leaf["phase"]) + delta * 6.5
		var vx: float = float(leaf["vx"])
		var vy: float = float(leaf["vy"])
		# Gentle gravity + strong flutter air drag (NitW leaf float!)
		vy = minf(vy + 340.0 * delta, 78.0)
		vx = lerpf(vx, sin(float(leaf["phase"])) * 42.0, minf(1.0, 2.8 * delta))
		var nx: float = float(leaf["x"]) + vx * delta
		var ny: float = float(leaf["y"]) + vy * delta
		leaf["rot"] = float(leaf["rot"]) + float(leaf["vrot"]) * delta
		leaf["vrot"] = lerpf(float(leaf["vrot"]), sin(float(leaf["phase"])) * 2.5, minf(1.0, 2.0 * delta))

		if ny >= float(leaf["rest_y"]):
			ny = float(leaf["rest_y"])
			vx = 0.0
			vy = 0.0
			leaf["airborne"] = false
		leaf["x"] = clampf(nx, 20.0, scene_width - 20.0)
		leaf["y"] = ny
		leaf["vx"] = vx
		leaf["vy"] = vy

	if ambient_enabled:
		for al: Dictionary in _ambient_leaves:
			al["phase"] = float(al["phase"]) + delta * 2.4
			var ax: float = float(al["x"]) + (float(al["vx"]) + sin(float(al["phase"])) * 24.0) * delta
			var ay: float = float(al["y"]) + float(al["vy"]) * delta
			al["rot"] = float(al["rot"]) + delta * 1.4
			if ay > floor_y + 12.0 or ax < -40.0:
				ax = randf_range(120.0, scene_width + 180.0)
				ay = randf_range(-60.0, -10.0)
			al["x"] = ax
			al["y"] = ay

	queue_redraw()


func _draw() -> void:
	for leaf: Dictionary in _ground_leaves:
		_draw_ginkgo_leaf(Vector2(float(leaf["x"]), float(leaf["y"])), float(leaf["rot"]), float(leaf["scale"]), leaf["col"])
	if ambient_enabled:
		for al: Dictionary in _ambient_leaves:
			_draw_ginkgo_leaf(Vector2(float(al["x"]), float(al["y"])), float(al["rot"]), float(al["scale"]), al["col"])


func _draw_ginkgo_leaf(pos: Vector2, rot: float, sc: float, col: Color) -> void:
	draw_set_transform(pos, rot, Vector2(sc, sc))
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 4.0),
		Vector2(-6.5, -2.5),
		Vector2(-2.0, -5.5),
		Vector2(0.0, -3.2),
		Vector2(2.0, -5.5),
		Vector2(6.5, -2.5),
	])
	draw_colored_polygon(pts, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
