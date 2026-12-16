extends Node2D
## Living Chengdu Dusk Street Ambience & Detective Easter Egg Director.
## Powers:
##   1. Periodic 8-10s ginkgo leaf gusts + damped pendulum sway on hanging red lanterns
##   2. Start Screen strolling cast using approved NitWHumanRig NPCs (Auntie Wang, Xiao Bao, Su Qing, Mantou)
##   3. Environmental details: rising teacup steam, upstairs window warm flicker, blinking/tilting English Corner panda
##   4. Detective easter eggs: overheard hoverable Mandarin street chatter (~15s) & passing Mr. Chen suspect (~50s)

const NitWHumanRig = preload("res://scripts/nitw_human_rig.gd")

signal chatter_hovered(snippet_index: int)
signal wind_gust_triggered(center_x: float)

const CHATTER_LINES: Array[Dictionary] = [
	{"zh": "听说了吗？", "py": "Tīngshuō le ma?", "en": "Did you hear?"},
	{"zh": "402室...", "py": "Sì líng èr shì...", "en": "Room 402..."},
	{"zh": "好香啊！", "py": "Hǎo xiāng a!", "en": "Smells so good!"},
]

var center_offset: float = 2560.0
var floor_y: float = 652.0
var show_english_hints: bool = true
var active_on_street: bool = true
var _cast_visible: bool = true

var _t: float = 0.0
var _wind_timer: float = 5.5
var _chatter_timer: float = 6.5
var _suspect_timer: float = 14.0 # First pass at ~14s, then every ~50s!
var _panda_blink_t: float = 2.8
var _panda_blinking: bool = false
var _panda_tilt_phase: float = 0.0

# Swaying hanging red lanterns (damped pendulum physics!)
var _lanterns: Array[Dictionary] = []
# Rising steam wisps above outdoor gaiwan teacups
var _steam: Array[Dictionary] = []
# Upstairs glowing apartment windows with warm flicker
var _flicker_wins: Array[Dictionary] = []
# Start Screen strolling approved NPC rigs
var _cast_root: Node2D
var _walkers: Array[Dictionary] = []
# Passing Mr. Chen (wool-coat suspect) rig & state
var _suspect: Dictionary = {"active": false, "x": 0.0, "dir": -1, "state": "walk_in", "pause_t": 0.0, "node": null}
# Overheard chatter hoverable bubble
var _chatter: Dictionary = {"active": false, "idx": 0, "x": 0.0, "y": 0.0, "timer": 0.0, "hovered": false, "voiced": false}
var _chatter_panel: PanelContainer
var _chatter_lbl: Label
var _chatter_sub_lbl: Label


func setup(p_center_offset: float, p_floor_y: float) -> void:
	center_offset = p_center_offset
	floor_y = p_floor_y
	z_index = 21 # Behind Player (25) & foreground leaves (38), cleanly over buildings!
	_init_lanterns()
	_init_steam()
	_init_flicker_windows()
	_init_walkers()
	_build_chatter_bubble()


func set_start_screen_cast_visible(show_cast: bool) -> void:
	_cast_visible = show_cast
	if _cast_root != null and is_instance_valid(_cast_root):
		_cast_root.visible = show_cast
	if not show_cast and _chatter_panel != null:
		_chatter["active"] = false
		_chatter_panel.visible = false


func _init_lanterns() -> void:
	_lanterns.clear()
	var c: float = center_offset
	var coords: Array = [
		[c + 1501.0, 179.0, 61.0, 17.0],
		[c + 1566.0, 214.0, 61.0, 14.0],
		[c + 1768.0, 382.0, 58.0, 18.0],
		[c + 1936.0, 118.0, 70.0, 16.0],
		[c + 2149.0, 118.0, 70.0, 16.0],
		[c + 2358.0, 118.0, 70.0, 16.0],
		[c + 2466.0, 382.0, 58.0, 18.0],
	]
	for item: Array in coords:
		_lanterns.append({
			"x": float(item[0]), "top_y": float(item[1]),
			"len": float(item[2]), "r": float(item[3]),
			"ang": randf_range(-0.04, 0.04), "vel": 0.0,
			"phase": randf_range(0.0, TAU),
		})


func _init_steam() -> void:
	_steam.clear()
	var c: float = center_offset
	for cup_x: float in [c + 1877.0, c + 1906.0, c + 2333.0, c + 2362.0]:
		for i: int in range(3):
			_steam.append({
				"base_x": cup_x, "base_y": floor_y - 54.0,
				"age": float(i) * 0.72, "life": 2.2,
				"drift": randf_range(-6.0, 6.0),
			})


func _init_flicker_windows() -> void:
	var c: float = center_offset
	_flicker_wins = [
		{"rect": Rect2(c + 1973.0, 171.0, 154.0, 139.0), "phase": 0.4},
		{"rect": Rect2(c + 2203.0, 171.0, 144.0, 139.0), "phase": 2.1},
		{"rect": Rect2(c + 1781.0, 438.0, 226.0, 130.0), "phase": 1.3},
	]


func _init_walkers() -> void:
	if _cast_root != null and is_instance_valid(_cast_root):
		_cast_root.queue_free()
	_walkers.clear()

	_cast_root = Node2D.new()
	_cast_root.name = "StartScreenApprovedCast"
	_cast_root.z_index = 2
	_cast_root.visible = _cast_visible
	add_child(_cast_root)

	var c: float = center_offset
	# 100% approved NitWHumanRig NPCs strolling past Fluent Life Café on the Start Screen!
	var specs: Array = [
		{"preset": "auntie_wang", "dir": 1, "speed": 58.0, "run_ratio": 0.50, "x": c + 1500.0, "delay": 0.0, "held": ""},
		{"preset": "xiao_bao", "dir": -1, "speed": 148.0, "run_ratio": 1.10, "x": c + 2580.0, "delay": 3.5, "held": ""},
		{"preset": "su_qing", "dir": 1, "speed": 72.0, "run_ratio": 0.62, "x": c + 1240.0, "delay": 1.5, "held": "milk_tea"},
		{"preset": "mantou", "dir": -1, "speed": 48.0, "run_ratio": 0.55, "x": c + 2300.0, "delay": 0.5, "held": ""},
	]
	for sp: Dictionary in specs:
		var rig: NitWHumanRig = NitWHumanRig.new()
		rig.setup(NitWHumanRig.make_preset(str(sp["preset"])), int(sp["dir"]))
		rig.position = Vector2(float(sp["x"]), floor_y)
		rig.held_item = str(sp["held"])
		rig.visible = float(sp["delay"]) <= 0.0
		_cast_root.add_child(rig)
		_walkers.append({
			"preset": str(sp["preset"]), "node": rig,
			"dir": int(sp["dir"]), "speed": float(sp["speed"]),
			"run_ratio": float(sp["run_ratio"]),
			"x": float(sp["x"]), "delay": float(sp["delay"]),
			"min_x": c + 1140.0, "max_x": c + 2780.0,
		})

	# Passing Detective Suspect: Mr. Chen in his camel wool trench coat!
	var chen_rig: NitWHumanRig = NitWHumanRig.new()
	chen_rig.setup(NitWHumanRig.make_preset("mr_chen"), -1)
	chen_rig.position = Vector2(c + 2680.0, floor_y)
	chen_rig.visible = false
	_cast_root.add_child(chen_rig)
	_suspect = {
		"active": false, "x": c + 2680.0, "dir": -1,
		"state": "walk_in", "pause_t": 0.0, "node": chen_rig,
	}


func _build_chatter_bubble() -> void:
	if _chatter_panel != null and is_instance_valid(_chatter_panel):
		_chatter_panel.queue_free()
	_chatter_panel = PanelContainer.new()
	_chatter_panel.z_index = 50
	_chatter_panel.visible = false
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	st.set_corner_radius_all(12)
	st.set_border_width_all(1)
	st.border_color = Color(0.96, 0.81, 0.38, 0.35)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	_chatter_panel.add_theme_stylebox_override("panel", st)
	add_child(_chatter_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	_chatter_panel.add_child(vb)

	_chatter_lbl = Label.new()
	_chatter_lbl.add_theme_font_size_override("font_size", 13)
	_chatter_lbl.add_theme_color_override("font_color", Color("#FAF4E4"))
	vb.add_child(_chatter_lbl)

	_chatter_sub_lbl = Label.new()
	_chatter_sub_lbl.add_theme_font_size_override("font_size", 10)
	_chatter_sub_lbl.add_theme_color_override("font_color", Color("#F6CE62"))
	_chatter_sub_lbl.visible = false
	vb.add_child(_chatter_sub_lbl)


func _process(delta: float) -> void:
	if not visible or not active_on_street:
		return
	_t += delta
	_panda_tilt_phase += delta * 1.15

	# Panda occasional blink
	_panda_blink_t -= delta
	if _panda_blink_t <= 0.0:
		_panda_blinking = not _panda_blinking
		_panda_blink_t = 0.14 if _panda_blinking else randf_range(2.6, 5.4)

	# Periodic 8-10s wind gust -> leaves + pendulum lantern impulse!
	_wind_timer -= delta
	if _wind_timer <= 0.0:
		_wind_timer = randf_range(8.0, 10.0)
		for l: Dictionary in _lanterns:
			l["vel"] = float(l["vel"]) - randf_range(1.15, 1.75)
		wind_gust_triggered.emit(center_offset + 1920.0)

	# Damped pendulum physics on all hanging red lanterns
	for l: Dictionary in _lanterns:
		var ang: float = float(l["ang"])
		var vel: float = float(l["vel"])
		var breeze: float = sin(_t * 1.35 + float(l["phase"])) * 0.04
		var acc: float = -12.5 * (ang - breeze) - 1.65 * vel
		vel += acc * delta
		ang += vel * delta
		l["ang"] = clampf(ang, -0.34, 0.34)
		l["vel"] = vel

	# Rising teacup steam wisps
	for st: Dictionary in _steam:
		st["age"] = float(st["age"]) + delta
		if float(st["age"]) >= float(st["life"]):
			st["age"] = 0.0

	if _cast_visible:
		_update_start_screen_cast(delta)
		_update_chatter(delta)

	queue_redraw()


func _update_start_screen_cast(delta: float) -> void:
	# Strolling approved NPC cast
	for w: Dictionary in _walkers:
		var rig: NitWHumanRig = w.get("node", null)
		if rig == null or not is_instance_valid(rig):
			continue
		if float(w["delay"]) > 0.0:
			w["delay"] = float(w["delay"]) - delta
			rig.visible = false
			rig.move_speed_ratio = 0.0
			continue
		rig.visible = true
		var dir: int = int(w["dir"])
		var nx: float = float(w["x"]) + float(dir) * float(w["speed"]) * delta
		if dir > 0 and nx > float(w["max_x"]):
			w["dir"] = -1
			w["delay"] = randf_range(2.2, 5.5)
		elif dir < 0 and nx < float(w["min_x"]):
			w["dir"] = 1
			w["delay"] = randf_range(2.2, 5.5)
		w["x"] = nx
		rig.position = Vector2(nx, floor_y)
		rig.facing = int(w["dir"])
		rig.move_speed_ratio = float(w["run_ratio"])

	# Passing Mr. Chen (camel wool trench coat) pausing to glance up the alley stairs!
	var chen: NitWHumanRig = _suspect.get("node", null)
	if chen == null or not is_instance_valid(chen):
		return
	if not bool(_suspect["active"]):
		chen.visible = false
		_suspect_timer -= delta
		if _suspect_timer <= 0.0:
			_suspect_timer = randf_range(46.0, 56.0)
			_suspect["active"] = true
			_suspect["x"] = center_offset + 2680.0
			_suspect["dir"] = -1
			_suspect["state"] = "walk_in"
			_suspect["pause_t"] = 0.0
			chen.visible = true
	else:
		chen.visible = true
		var sx: float = float(_suspect["x"])
		var stairs_x: float = center_offset + 1655.0
		if str(_suspect["state"]) == "walk_in":
			sx -= 128.0 * delta
			chen.facing = -1
			chen.move_speed_ratio = 0.72
			if sx <= stairs_x:
				sx = stairs_x
				_suspect["state"] = "glance"
				_suspect["pause_t"] = 2.6
		elif str(_suspect["state"]) == "glance":
			chen.facing = 1 # Turns toward the alley stairs & café!
			chen.move_speed_ratio = 0.0
			_suspect["pause_t"] = float(_suspect["pause_t"]) - delta
			if float(_suspect["pause_t"]) <= 0.0:
				_suspect["state"] = "walk_out"
		else:
			sx -= 150.0 * delta
			chen.facing = -1
			chen.move_speed_ratio = 0.85
			if sx < center_offset + 1100.0:
				_suspect["active"] = false
				chen.visible = false
		_suspect["x"] = sx
		chen.position = Vector2(sx, floor_y)


func _update_chatter(delta: float) -> void:
	if not bool(_chatter["active"]):
		_chatter_timer -= delta
		if _chatter_timer <= 0.0:
			_chatter_timer = randf_range(13.5, 16.5)
			var idx: int = randi() % CHATTER_LINES.size()
			var anchor_x: float = center_offset + 1900.0
			var anchor_y: float = floor_y - 122.0
			# Anchor above a visible strolling human NPC if one is near the café!
			for w: Dictionary in _walkers:
				if str(w["preset"]) != "mantou" and float(w["delay"]) <= 0.0:
					var wx: float = float(w["x"])
					if wx > center_offset + 1480.0 and wx < center_offset + 2380.0:
						anchor_x = wx
						anchor_y = floor_y - 156.0
						break
			_chatter["active"] = true
			_chatter["idx"] = idx
			_chatter["x"] = anchor_x
			_chatter["y"] = anchor_y
			_chatter["timer"] = 5.4
			_chatter["hovered"] = false
			_chatter["voiced"] = false
			var line: Dictionary = CHATTER_LINES[idx]
			_chatter_lbl.text = str(line["zh"])
			_chatter_sub_lbl.text = "%s · %s" % [str(line["py"]), str(line["en"])]
			_chatter_sub_lbl.visible = false
			_chatter_panel.visible = true
			_chatter_panel.modulate = Color(1.0, 1.0, 1.0, 0.66)
			_chatter_panel.reset_size()
			var sz: Vector2 = _chatter_panel.get_combined_minimum_size()
			_chatter_panel.position = Vector2(anchor_x - sz.x * 0.5, anchor_y - sz.y)
	else:
		_chatter["timer"] = float(_chatter["timer"]) - delta
		var mp: Vector2 = get_global_mouse_position()
		var rect: Rect2 = Rect2(_chatter_panel.global_position, _chatter_panel.size)
		var is_hov: bool = rect.has_point(mp)
		if is_hov != bool(_chatter["hovered"]):
			_chatter["hovered"] = is_hov
			_chatter_sub_lbl.visible = is_hov and show_english_hints
			_chatter_panel.reset_size()
			var sz2: Vector2 = _chatter_panel.get_combined_minimum_size()
			_chatter_panel.position = Vector2(float(_chatter["x"]) - sz2.x * 0.5, float(_chatter["y"]) - sz2.y)
			if is_hov and not bool(_chatter["voiced"]):
				_chatter["voiced"] = true
				chatter_hovered.emit(int(_chatter["idx"]))
		var target_a: float = 1.0 if is_hov else (clampf(float(_chatter["timer"]) * 0.9, 0.0, 0.68))
		_chatter_panel.modulate.a = lerpf(_chatter_panel.modulate.a, target_a, minf(1.0, 10.0 * delta))
		if float(_chatter["timer"]) <= 0.0:
			_chatter["active"] = false
			_chatter_panel.visible = false


func _draw() -> void:
	if not active_on_street:
		return

	# 1. Soft warm indoor flicker in upstairs apartment & café windows
	for fw: Dictionary in _flicker_wins:
		var pulse: float = 0.04 + 0.045 * (0.5 + 0.5 * sin(_t * 2.3 + float(fw["phase"])) * cos(_t * 0.9 + float(fw["phase"])))
		draw_rect(fw["rect"], Color(1.0, 0.86, 0.52, pulse), true)

	# 2. Idle English Corner Window Panda (occasional blink + gentle head tilt!)
	_draw_english_corner_panda(Vector2(center_offset + 2350.0, 558.0))

	# 3. Rising warm steam curls above outdoor teacups
	for st: Dictionary in _steam:
		var prog: float = float(st["age"]) / float(st["life"])
		var alpha: float = sin(PI * prog) * 0.42
		var px: float = float(st["base_x"]) + sin(prog * TAU + float(st["drift"])) * 6.0
		var py: float = float(st["base_y"]) - prog * 34.0
		draw_circle(Vector2(px, py), 3.0 + prog * 3.5, Color(1.0, 0.97, 0.90, alpha))

	# 4. Animated swaying hanging red lanterns (damped pendulum motion!)
	for l: Dictionary in _lanterns:
		var top: Vector2 = Vector2(float(l["x"]), float(l["top_y"]))
		var length: float = float(l["len"])
		var ang: float = float(l["ang"])
		var r: float = float(l["r"])
		var center: Vector2 = top + Vector2(sin(ang) * length, cos(ang) * length)
		draw_line(top, center - Vector2(sin(ang) * r, cos(ang) * r), Color("#261E1A"), 2.2)
		draw_circle(center, r * 2.2, Color(1.0, 0.56, 0.22, 0.16))
		draw_circle(center, r, Color("#E33F26"))
		draw_circle(center, r * 0.52, Color(1.0, 0.72, 0.30, 0.55))
		var tassel_tip: Vector2 = center + Vector2(sin(ang * 1.4) * (r + 14.0), cos(ang * 1.4) * (r + 14.0))
		draw_line(center + Vector2(sin(ang) * r, cos(ang) * r), tassel_tip, Color("#D6321E"), 2.5)


func _draw_english_corner_panda(base: Vector2) -> void:
	var tilt: float = sin(_panda_tilt_phase) * 0.08 if sin(_panda_tilt_phase * 0.35) > 0.3 else 0.0
	draw_circle(base + Vector2(0.0, -14.0), 19.0, Color("#1E2126"))
	draw_circle(base + Vector2(0.0, -12.0), 13.0, Color("#F5F1E8"))
	draw_set_transform(base + Vector2(0.0, -34.0), tilt, Vector2.ONE)
	draw_circle(Vector2(-14.0, -13.0), 6.5, Color("#1E2126"))
	draw_circle(Vector2(14.0, -13.0), 6.5, Color("#1E2126"))
	draw_circle(Vector2.ZERO, 17.0, Color("#FAF7F0"))
	draw_circle(Vector2(-6.5, -1.0), 5.0, Color("#1E2126"))
	draw_circle(Vector2(6.5, -1.0), 5.0, Color("#1E2126"))
	if not _panda_blinking:
		draw_circle(Vector2(-5.5, -1.5), 1.8, Color("#FFFFFF"))
		draw_circle(Vector2(7.5, -1.5), 1.8, Color("#FFFFFF"))
	else:
		draw_line(Vector2(-9.0, -1.0), Vector2(-3.5, -1.0), Color("#FAF7F0"), 1.6)
		draw_line(Vector2(3.5, -1.0), Vector2(9.0, -1.0), Color("#FAF7F0"), 1.6)
	draw_circle(Vector2(0.0, 5.0), 2.5, Color("#1E2126"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
