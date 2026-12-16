extends Node2D
## 100% Code-Drawn Night-in-the-Woods × Cozy Autumn Shanghai/Chengdu World Renderer.
## Renders the dusk autumn sky, parallax pagodas & powerlines, ginkgo trees, curved tile roofs,
## swinging glowing red lanterns, swaying potted bamboo, FLUENT LIFE CAFE storefront + Panda mascot,
## plus cozy Café Interior and Studio Apartment — zero PNGs, pure crisp vector art!

const OUTLINE: Color = Color("#211A17")
const FLOOR_Y: float = 618.0

var scene_id: String = "street"
var scene_width: float = 2200.0
var time_hour: float = 17.2 # Cozy golden dusk default (matches reference!)

var _anim_time: float = 0.0
var _lanterns: Array[Dictionary] = [] # {pos, len, phase}
var _bamboos: Array[Dictionary] = []  # {x, y, bend, vel}
var _rice_led_color: Color = Color("#34C759")


func load_scene(p_scene_id: String) -> Dictionary:
	scene_id = p_scene_id
	_lanterns.clear()
	_bamboos.clear()

	match scene_id:
		"street":
			scene_width = 2200.0
			_lanterns = [
				{"pos": Vector2(445, 224), "len": 46.0, "phase": 0.2},
				{"pos": Vector2(538, 258), "len": 38.0, "phase": 1.3},
				{"pos": Vector2(416, 405), "len": 32.0, "phase": 2.1},
				{"pos": Vector2(1140, 212), "len": 40.0, "phase": 0.8},
				{"pos": Vector2(1385, 212), "len": 42.0, "phase": 1.9},
				{"pos": Vector2(1618, 212), "len": 40.0, "phase": 2.8},
				{"pos": Vector2(1692, 412), "len": 36.0, "phase": 0.5},
			]
			_bamboos = [
				{"x": 335.0, "y": FLOOR_Y, "bend": 0.0, "vel": 0.0},
				{"x": 850.0, "y": FLOOR_Y, "bend": 0.0, "vel": 0.0},
				{"x": 1735.0, "y": FLOOR_Y, "bend": 0.0, "vel": 0.0},
			]
			return {
				"title_zh": "流利生活街",
				"title_en": "Fluent Life Alley",
				"width": scene_width,
				"floor_y": FLOOR_Y,
				"walk_min_x": 90.0,
				"walk_max_x": 2110.0,
				"platforms": [
					# Jumpable stone stairs + café curved tile awning roof (classic NitW!)
					{"x1": 570.0, "x2": 775.0, "y": 542.0, "name": "alley_steps"},
					{"x1": 890.0, "x2": 1685.0, "y": 386.0, "name": "cafe_roof"},
					{"x1": 345.0, "x2": 530.0, "y": 356.0, "name": "apt_awning"},
				],
				"interactables": [
					{"id": "bike", "x": 210.0, "y": FLOOR_Y, "zh": "自行车", "py": "zìxíngchē", "en": "Bicycle", "verb": "INSPECT", "kind": "inspect"},
					{"id": "door_apt", "x": 455.0, "y": FLOOR_Y, "zh": "阳光公寓", "py": "Yángguāng Gōngyù", "en": "Apartment", "verb": "ENTER", "kind": "door", "target_scene": "apartment", "spawn_x": 1410.0},
					{"id": "door_cafe", "x": 1335.0, "y": FLOOR_Y, "zh": "流利生活咖啡馆", "py": "Liúlì Shēnghuó Kāfēiguǎn", "en": "Fluent Life Café", "verb": "ENTER", "kind": "door", "target_scene": "cafe", "spawn_x": 210.0},
					{"id": "panda_corner", "x": 1570.0, "y": FLOOR_Y, "zh": "英语角熊猫", "py": "Yīngyǔjiǎo Xióngmāo", "en": "English Corner Panda", "verb": "WAVE", "kind": "panda"},
				],
			}
		"cafe":
			scene_width = 1600.0
			_lanterns = [
				{"pos": Vector2(460, 48), "len": 78.0, "phase": 0.4},
				{"pos": Vector2(820, 48), "len": 72.0, "phase": 1.6},
				{"pos": Vector2(1180, 48), "len": 78.0, "phase": 2.7},
			]
			_bamboos = [
				{"x": 295.0, "y": FLOOR_Y, "bend": 0.0, "vel": 0.0},
				{"x": 1475.0, "y": FLOOR_Y, "bend": 0.0, "vel": 0.0},
			]
			return {
				"title_zh": "流利生活咖啡馆",
				"title_en": "Fluent Life Café",
				"width": scene_width,
				"floor_y": FLOOR_Y,
				"walk_min_x": 100.0,
				"walk_max_x": 1500.0,
				"platforms": [
					{"x1": 490.0, "x2": 880.0, "y": 495.0, "name": "counter_top"},
				],
				"interactables": [
					{"id": "exit_street", "x": 185.0, "y": FLOOR_Y, "zh": "出门", "py": "chūmén", "en": "Exit to Alley", "verb": "EXIT", "kind": "door", "target_scene": "street", "spawn_x": 1335.0},
					{"id": "barista_counter", "x": 660.0, "y": FLOOR_Y, "zh": "点单", "py": "diǎndān", "en": "Order Coffee / Tea", "verb": "ORDER", "kind": "barista"},
					{"id": "cafe_seat_1", "x": 1020.0, "y": FLOOR_Y, "zh": "坐下", "py": "zuòxià", "en": "Sit at Tea Table", "verb": "SIT", "kind": "seat", "seat_facing": 1},
					{"id": "cafe_seat_2", "x": 1320.0, "y": FLOOR_Y, "zh": "坐下", "py": "zuòxià", "en": "Sit by Window", "verb": "SIT", "kind": "seat", "seat_facing": -1},
				],
			}
		_:
			scene_width = 1600.0
			_lanterns = [
				{"pos": Vector2(780, 40), "len": 74.0, "phase": 0.9},
			]
			_bamboos = [
				{"x": 640.0, "y": FLOOR_Y, "bend": 0.0, "vel": 0.0},
			]
			return {
				"title_zh": "阳光公寓",
				"title_en": "Studio Apartment",
				"width": scene_width,
				"floor_y": FLOOR_Y,
				"walk_min_x": 110.0,
				"walk_max_x": 1490.0,
				"platforms": [
					{"x1": 165.0, "x2": 395.0, "y": 532.0, "name": "bed_top"},
					{"x1": 940.0, "x2": 1245.0, "y": 506.0, "name": "kitchen_counter"},
				],
				"interactables": [
					{"id": "bed", "x": 280.0, "y": FLOOR_Y, "zh": "床", "py": "chuáng", "en": "Rest (+40 Energy)", "verb": "REST", "kind": "bed"},
					{"id": "cupboard", "x": 1005.0, "y": FLOOR_Y, "zh": "橱柜", "py": "chúguì", "en": "Get Uncooked Rice (生米)", "verb": "GRAB RICE", "kind": "cupboard"},
					{"id": "rice_cooker", "x": 1155.0, "y": FLOOR_Y, "zh": "电饭锅", "py": "diànfànguō", "en": "Cook / Eat Rice", "verb": "COOK", "kind": "rice_cooker"},
					{"id": "door_out", "x": 1410.0, "y": FLOOR_Y, "zh": "出门", "py": "chūmén", "en": "Go to Fluent Life Alley", "verb": "EXIT", "kind": "door", "target_scene": "street", "spawn_x": 455.0},
				],
			}


func set_rice_led(col: Color) -> void:
	_rice_led_color = col


func rustle_bamboo_at(world_x: float, impulse_vx: float) -> void:
	for b: Dictionary in _bamboos:
		if absf(float(b["x"]) - world_x) < 58.0:
			b["vel"] = float(b["vel"]) + clampf(impulse_vx * 0.045, -18.0, 18.0)


func _process(delta: float) -> void:
	_anim_time += delta
	# Spring-damper physics on potted bamboo stalks!
	for b: Dictionary in _bamboos:
		var bend: float = float(b["bend"])
		var vel: float = float(b["vel"])
		var wind: float = sin(_anim_time * 1.8 + float(b["x"]) * 0.01) * 4.0
		var force: float = (wind - bend) * 28.0 - vel * 5.2
		vel += force * delta
		bend += vel * delta
		b["bend"] = clampf(bend, -26.0, 26.0)
		b["vel"] = vel
	queue_redraw()


func _draw() -> void:
	match scene_id:
		"street":
			_draw_street()
		"cafe":
			_draw_cafe_interior()
		_:
			_draw_apartment_interior()


func _draw_dusk_sky(r: Rect2) -> void:
	# Multi-band NitW warm autumn dusk sky gradient
	var top_c: Color = Color("#4B4063")
	var mid_c: Color = Color("#A76E6F")
	var low_c: Color = Color("#F2AC72")
	var hor_c: Color = Color("#FBE0A4")
	var steps: int = 12
	var sh: float = r.size.y / float(steps)
	for i: int in range(steps):
		var k: float = float(i) / float(steps - 1)
		var col: Color
		if k < 0.35:
			col = top_c.lerp(mid_c, k / 0.35)
		elif k < 0.72:
			col = mid_c.lerp(low_c, (k - 0.35) / 0.37)
		else:
			col = low_c.lerp(hor_c, (k - 0.72) / 0.28)
		draw_rect(Rect2(r.position.x, r.position.y + float(i) * sh, r.size.x, sh + 1.5), col)


func _draw_street() -> void:
	_draw_dusk_sky(Rect2(0, 0, scene_width, 520))

	# Distant hazy Shanghai towers + traditional pagoda silhouette
	var haze_far: Color = Color("#9B7278")
	var haze_mid: Color = Color("#7A5F6B")
	for bx: Array in [[580, 175, 72, 260], [670, 220, 66, 215], [820, 190, 95, 245], [1760, 165, 88, 280], [1890, 210, 105, 235]]:
		draw_rect(Rect2(bx[0], bx[1], bx[2], bx[3]), haze_far)
	# Iconic curved pagoda silhouette in the dusk valley (center-left)
	_draw_pagoda_silhouette(Vector2(760, 325), haze_mid)

	# Utility pole + drooping catenary powerlines across the alleyway!
	draw_rect(Rect2(922, 65, 11, 360), Color("#3D3741"))
	draw_rect(Rect2(902, 105, 52, 7), Color("#3D3741"))
	draw_rect(Rect2(906, 132, 44, 6), Color("#3D3741"))
	_draw_catenary(Vector2(280, 95), Vector2(924, 108), 52.0, Color("#2E2832"), 2.0)
	_draw_catenary(Vector2(310, 130), Vector2(924, 134), 46.0, Color("#2E2832"), 1.6)
	_draw_catenary(Vector2(928, 108), Vector2(1580, 118), 44.0, Color("#2E2832"), 1.8)
	_draw_catenary(Vector2(928, 134), Vector2(1690, 152), 54.0, Color("#2E2832"), 1.5)

	# Sidewalk & cobbled street apron
	draw_rect(Rect2(0, 560, scene_width, 74), Color("#7B7C82"))
	draw_rect(Rect2(0, 634, scene_width, 86), Color("#464850"))
	draw_line(Vector2(0, 634), Vector2(scene_width, 634), Color("#9CA0A8"), 4.0)
	for sx: int in range(0, int(scene_width), 110):
		draw_line(Vector2(sx, 562), Vector2(sx - 18, 632), Color(0.28, 0.29, 0.34, 0.45), 2.0)

	# --- LEFT BUILDING: 阳光公寓 Charcoal Brick Apartment (x=90..540) ---
	draw_rect(Rect2(95, 105, 430, 470), Color("#595A61"))
	# Subtle brick courses
	for by: int in range(130, 565, 22):
		draw_line(Vector2(100, by), Vector2(520, by), Color(0.26, 0.27, 0.31, 0.35), 1.5)
	# Upturned Chinese eave over balcony + upper wood window
	_draw_curved_roof(Rect2(80, 86, 465, 36), Color("#252A34"))
	_draw_lattice_window(Rect2(170, 175, 145, 135), Color("#F6B856"))
	_draw_lattice_window(Rect2(360, 220, 120, 115), Color("#F4A948"))
	# Wooden awning over door (jumpable!)
	_draw_curved_roof(Rect2(345, 354, 190, 26), Color("#4A3428"))
	# Apartment entrance door (x=455)
	draw_rect(Rect2(405, 404, 100, 168), Color("#633D29"))
	draw_rect(Rect2(405, 404, 100, 168), OUTLINE, false, 2.5)
	draw_rect(Rect2(422, 422, 66, 80), Color("#F7C469"))
	# AC outdoor unit on brick wall
	draw_rect(Rect2(252, 344, 62, 44), Color("#CBC9C5"))
	draw_rect(Rect2(252, 344, 62, 44), OUTLINE, false, 2.0)
	draw_circle(Vector2(276, 366), 14.0, Color("#6D7078"))
	# Warm vertical wooden sign "阳光公寓"
	draw_rect(Rect2(376, 396, 22, 76), Color("#4F3323"))
	# Parked pastel-peach bicycle against the brick wall (x=210)
	_draw_bicycle(Vector2(210, 566))

	# --- CENTER STONE ALLEYWAY STEPS (x=545..805) ---
	draw_rect(Rect2(545, 340, 250, 232), Color("#6A686E"))
	for i: int in range(6):
		var sy: float = 555.0 - float(i) * 18.0
		draw_rect(Rect2(552.0 + float(i) * 8.0, sy, 230.0 - float(i) * 12.0, 14.0), Color("#9D9992"))
		draw_rect(Rect2(552.0 + float(i) * 8.0, sy, 230.0 - float(i) * 12.0, 14.0), OUTLINE, false, 1.5)

	# --- RIGHT HERO BUILDING: FLUENT LIFE CAFE · 流利生活 + ENGLISH CORNER (x=885..1705) ---
	# Upper 2nd floor cream stucco + glowing lattice windows + balcony + AC
	draw_rect(Rect2(980, 60, 710, 330), Color("#CFC0AB"))
	draw_rect(Rect2(980, 60, 710, 330), OUTLINE, false, 2.5)
	_draw_lattice_window(Rect2(1140, 200, 185, 138), Color("#F5B655"))
	_draw_lattice_window(Rect2(1425, 200, 165, 138), Color("#F5B655"))
	# 2nd floor iron balcony railing + potted plants
	draw_rect(Rect2(1070, 92, 235, 58), Color(0, 0, 0, 0))
	for rx: int in range(1078, 1300, 16):
		draw_line(Vector2(rx, 92), Vector2(rx, 150), Color("#2B313B"), 2.5)
	draw_line(Vector2(1070, 92), Vector2(1305, 92), Color("#2B313B"), 4.0)
	draw_rect(Rect2(1345, 96, 62, 42), Color("#CBC9C5"))
	draw_circle(Vector2(1368, 117), 13.0, Color("#6D7078"))

	# Ground-floor Café wooden facade + warm golden interior glow!
	draw_rect(Rect2(920, 412, 765, 164), Color("#4E3526"))
	# Left glowing lattice window
	_draw_lattice_window(Rect2(950, 444, 225, 126), Color("#F8C56E"))
	# Open café doorway (x=1255..1415) with warm inviting interior shelves!
	draw_rect(Rect2(1255, 434, 160, 142), Color("#F6CA7A"))
	draw_rect(Rect2(1272, 466, 95, 10), Color("#9B6B43"))
	draw_rect(Rect2(1272, 496, 95, 10), Color("#9B6B43"))
	draw_rect(Rect2(1285, 568, 105, 12), Color("#9A4735")) # Welcome mat!
	# Right English Corner window + adorable seated Panda mascot!!
	draw_rect(Rect2(1450, 442, 200, 132), Color("#F3C272"))
	draw_rect(Rect2(1450, 442, 200, 132), OUTLINE, false, 2.5)
	_draw_cafe_panda(Vector2(1568, 566))

	# Iconic curved Chinese tiled café roof (jumpable!)
	_draw_curved_roof(Rect2(882, 368, 825, 48), Color("#252B36"))
	# Signboards ("FLUENT LIFE CAFE · 流利生活" & "ENGLISH CORNER · 英语角")
	_draw_sign_plate(Rect2(1235, 398, 198, 42), "FLUENT LIFE\nCAFE · 流利生活")
	_draw_sign_plate(Rect2(1475, 404, 142, 36), "ENGLISH CORNER\n英语角")

	# Outdoor Rattan Tea Tables & Chairs in front of Café!
	_draw_rattan_set(Vector2(1045, 578))
	_draw_rattan_set(Vector2(1545, 578))

	# --- GOLDEN GINKGO TREES (Left & Far Right framing the scene!) ---
	_draw_ginkgo_tree(Vector2(82, 575), 1.15)
	_draw_ginkgo_tree(Vector2(1890, 575), 1.25)

	# --- SWAYING POTTED BAMBOO + SWINGING GLOWING RED LANTERNS ---
	for b: Dictionary in _bamboos:
		_draw_potted_bamboo(Vector2(float(b["x"]), float(b["y"])), float(b["bend"]))
	for l: Dictionary in _lanterns:
		_draw_lantern(l["pos"], float(l["len"]), float(l["phase"]))


func _draw_cafe_interior() -> void:
	# Warm wooden paneling + dusk window looking out to golden ginkgo trees
	draw_rect(Rect2(0, 0, scene_width, 540), Color("#463226"))
	draw_rect(Rect2(0, 395, scene_width, 145), Color("#36251C"))
	draw_rect(Rect2(0, 540, scene_width, 180), Color("#7D583B"))
	for fx: int in range(0, int(scene_width), 120):
		draw_line(Vector2(fx, 540), Vector2(fx, 720), Color(0.28, 0.18, 0.12, 0.35), 2.0)

	# Large lattice window showing the autumn dusk sky & ginkgo branches!
	_draw_dusk_sky(Rect2(930, 140, 440, 240))
	_draw_lattice_window(Rect2(930, 140, 440, 240), Color(0, 0, 0, 0))

	# Exit door to street (x=185)
	draw_rect(Rect2(125, 290, 120, 250), Color("#6B422B"))
	draw_rect(Rect2(125, 290, 120, 250), OUTLINE, false, 3.0)
	draw_rect(Rect2(142, 310, 86, 125), Color("#F6C472"))
	_draw_sign_plate(Rect2(115, 244, 140, 36), "← 流利生活街\nExit to Alley")

	# Chalkboard Menu behind counter
	draw_rect(Rect2(540, 145, 270, 140), Color("#1E242D"))
	draw_rect(Rect2(540, 145, 270, 140), Color("#8B5A36"), false, 6.0)
	_draw_sign_plate(Rect2(558, 165, 234, 98), "FLUENT LIFE CAFE\n热美式 ¥28 · 珍珠奶茶 ¥22")

	# Wooden Espresso Counter (x=490..880)
	draw_rect(Rect2(490, 495, 390, 120), Color("#8A5B39"))
	draw_rect(Rect2(482, 484, 406, 16), Color("#E8DCC8"))
	draw_rect(Rect2(490, 495, 390, 120), OUTLINE, false, 2.5)
	# Espresso machine
	draw_rect(Rect2(520, 418, 86, 66), Color("#263A59"))
	draw_rect(Rect2(520, 418, 86, 66), OUTLINE, false, 2.0)
	draw_rect(Rect2(534, 432, 58, 20), Color("#CBD5E1"))

	# Cozy indoor rattan tea tables + Panda mascot!
	_draw_rattan_set(Vector2(1075, 585))
	_draw_rattan_set(Vector2(1280, 585))
	_draw_cafe_panda(Vector2(1430, 610))

	for b: Dictionary in _bamboos:
		_draw_potted_bamboo(Vector2(float(b["x"]), float(b["y"])), float(b["bend"]))
	for l: Dictionary in _lanterns:
		_draw_lantern(l["pos"], float(l["len"]), float(l["phase"]))


func _draw_apartment_interior() -> void:
	draw_rect(Rect2(0, 0, scene_width, 540), Color("#E6D7C3"))
	draw_rect(Rect2(0, 410, scene_width, 130), Color("#CDB89E"))
	draw_rect(Rect2(0, 540, scene_width, 180), Color("#A67C52"))
	for fx: int in range(0, int(scene_width), 130):
		draw_line(Vector2(fx, 540), Vector2(fx, 720), Color(0.42, 0.28, 0.16, 0.28), 2.0)

	# Dusk window looking out at Shanghai skyline & ginkgo branches
	_draw_dusk_sky(Rect2(465, 135, 310, 215))
	_draw_pagoda_silhouette(Vector2(620, 310), Color("#7A5F6B"))
	_draw_lattice_window(Rect2(465, 135, 310, 215), Color(0, 0, 0, 0))

	# Cozy Bed (x=165..395)
	draw_rect(Rect2(165, 496, 230, 120), Color("#6E472B"))
	draw_rect(Rect2(165, 456, 24, 160), Color("#4F3321"))
	draw_rect(Rect2(189, 512, 202, 56), Color("#FAF7F2"))
	draw_rect(Rect2(246, 512, 145, 58), Color("#2D6A6F")) # Cozy teal quilt!
	draw_rect(Rect2(165, 496, 230, 120), OUTLINE, false, 2.2)

	# Kitchen Counter + Cupboard + Rice Cooker (x=940..1245)
	draw_rect(Rect2(940, 506, 305, 110), Color("#D8C8B4"))
	draw_rect(Rect2(934, 496, 317, 14), Color("#FAF7F2"))
	draw_rect(Rect2(940, 506, 305, 110), OUTLINE, false, 2.2)
	draw_rect(Rect2(945, 290, 150, 115), Color("#D8C8B4"))
	draw_rect(Rect2(945, 290, 150, 115), OUTLINE, false, 2.2)
	# Electric Rice Cooker (电饭锅)
	draw_rect(Rect2(1122, 438, 66, 58), Color("#FAF7F2"))
	draw_rect(Rect2(1122, 438, 66, 58), OUTLINE, false, 2.2)
	draw_rect(Rect2(1118, 430, 74, 12), Color("#94A3B8"))
	draw_circle(Vector2(1155, 464), 6.0, _rice_led_color)

	# Front Door -> Alleyway (x=1410)
	draw_rect(Rect2(1350, 310, 120, 232), Color("#6E472B"))
	draw_rect(Rect2(1350, 310, 120, 232), OUTLINE, false, 2.8)
	draw_circle(Vector2(1450, 435), 5.5, Color("#F6CE62"))
	_draw_sign_plate(Rect2(1340, 260, 140, 36), "流利生活街 →\nGo Outside")

	for b: Dictionary in _bamboos:
		_draw_potted_bamboo(Vector2(float(b["x"]), float(b["y"])), float(b["bend"]))
	for l: Dictionary in _lanterns:
		_draw_lantern(l["pos"], float(l["len"]), float(l["phase"]))


func _draw_curved_roof(r: Rect2, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(r.position.x - 16.0, r.position.y + r.size.y * 0.55),
		Vector2(r.position.x + 28.0, r.position.y + r.size.y * 0.12),
		Vector2(r.position.x + r.size.x - 28.0, r.position.y + r.size.y * 0.12),
		Vector2(r.position.x + r.size.x + 16.0, r.position.y + r.size.y * 0.55),
		Vector2(r.position.x + r.size.x - 6.0, r.position.y + r.size.y),
		Vector2(r.position.x + 6.0, r.position.y + r.size.y),
	])
	draw_colored_polygon(pts, col)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, OUTLINE, 2.2, true)
	# Scalloped tile ridge trim along bottom edge
	for tx: int in range(int(r.position.x) + 12, int(r.position.x + r.size.x) - 12, 22):
		draw_circle(Vector2(tx, r.position.y + r.size.y - 2.0), 6.0, col.lightened(0.08))


func _draw_lattice_window(r: Rect2, glow_col: Color) -> void:
	if glow_col.a > 0.01:
		draw_rect(r, glow_col)
	draw_rect(r, Color("#4D3122"), false, 6.0)
	var mx: float = r.position.x + r.size.x * 0.5
	var my: float = r.position.y + r.size.y * 0.5
	draw_line(Vector2(mx, r.position.y), Vector2(mx, r.position.y + r.size.y), Color("#4D3122"), 4.0)
	draw_line(Vector2(r.position.x, my), Vector2(r.position.x + r.size.x, my), Color("#4D3122"), 4.0)
	# Traditional Chinese geometric inner frame
	draw_rect(r.grow(-14.0), Color("#4D3122"), false, 2.5)


func _draw_lantern(anchor: Vector2, cord_len: float, phase: float) -> void:
	var swing: float = sin(_anim_time * 1.6 + phase) * 0.10
	var center: Vector2 = anchor + Vector2(sin(swing) * cord_len, cos(swing) * cord_len)
	draw_line(anchor, center - Vector2(0, 14), OUTLINE, 2.0)
	# Warm outer glow halo
	draw_circle(center, 46.0, Color(1.0, 0.55, 0.20, 0.14))
	draw_circle(center, 28.0, Color(1.0, 0.65, 0.25, 0.22))
	# Red lantern body + gold caps + tassel
	draw_circle(center, 15.0, Color("#E5442A"))
	draw_circle(center, 15.0, OUTLINE, false, 1.8)
	draw_circle(center, 7.5, Color("#FF9938", 0.55))
	draw_rect(Rect2(center.x - 7, center.y - 17, 14, 4), Color("#F2C44E"))
	draw_rect(Rect2(center.x - 6, center.y + 13, 12, 4), Color("#F2C44E"))
	draw_line(center + Vector2(0, 17), center + Vector2(sin(swing * 1.4) * 8.0, 32.0), Color("#D63324"), 2.5)


func _draw_ginkgo_tree(base: Vector2, sc: float) -> void:
	# Trunk + branches
	var trunk: PackedVector2Array = PackedVector2Array([
		base + Vector2(-22, 0) * sc, base + Vector2(18, 0) * sc,
		base + Vector2(10, -290) * sc, base + Vector2(-12, -290) * sc,
	])
	draw_colored_polygon(trunk, Color("#4D3324"))
	draw_line(base + Vector2(0, -240) * sc, base + Vector2(120, -370) * sc, Color("#4D3324"), 16.0 * sc)
	draw_line(base + Vector2(0, -260) * sc, base + Vector2(-90, -390) * sc, Color("#4D3324"), 14.0 * sc)
	# Lush layered golden ginkgo canopy clusters
	var clusters: Array = [
		[Vector2(-75, -400), 86, Color("#D89322")],
		[Vector2(30, -430), 105, Color("#E8B42E")],
		[Vector2(140, -375), 92, Color("#F4CE52")],
		[Vector2(70, -335), 76, Color("#E0A026")],
		[Vector2(-25, -330), 72, Color("#F4CE52")],
	]
	for cl: Array in clusters:
		draw_circle(base + cl[0] * sc, float(cl[1]) * sc, cl[2])


func _draw_potted_bamboo(base: Vector2, bend: float) -> void:
	# Terracotta pot
	var pot: PackedVector2Array = PackedVector2Array([
		base + Vector2(-18, -32), base + Vector2(18, -32),
		base + Vector2(13, 0), base + Vector2(-13, 0),
	])
	draw_colored_polygon(pot, Color("#8D6648"))
	draw_polyline(pot, OUTLINE, 1.8)
	# 3 swaying bamboo stalks + crisp leaves
	for sx: float in [-8.0, 0.0, 8.0]:
		var p0: Vector2 = base + Vector2(sx, -32.0)
		var p1: Vector2 = base + Vector2(sx + bend * 0.5, -92.0)
		var p2: Vector2 = base + Vector2(sx + bend, -148.0)
		draw_line(p0, p1, Color("#5F8748"), 4.2, true)
		draw_line(p1, p2, Color("#6F9B52"), 3.6, true)
		for ly: Vector2 in [p1, p2]:
			draw_colored_polygon(PackedVector2Array([ly, ly + Vector2(-14, -7), ly + Vector2(-6, 3)]), Color("#77A658"))
			draw_colored_polygon(PackedVector2Array([ly, ly + Vector2(15, -6), ly + Vector2(6, 4)]), Color("#648F49"))


func _draw_rattan_set(center: Vector2) -> void:
	# Cozy bamboo/rattan table + 2 chairs + little tea cups!
	draw_rect(Rect2(center.x - 24, center.y - 34, 48, 7), Color("#A47148"))
	draw_rect(Rect2(center.x - 24, center.y - 34, 48, 7), OUTLINE, false, 1.6)
	draw_line(center + Vector2(-18, -27), center + Vector2(-18, 0), Color("#7D5333"), 3.5)
	draw_line(center + Vector2(18, -27), center + Vector2(18, 0), Color("#7D5333"), 3.5)
	draw_rect(Rect2(center.x - 10, center.y - 42, 7, 8), Color("#F8FAFC"))
	draw_rect(Rect2(center.x + 4, center.y - 42, 7, 8), Color("#F8FAFC"))
	for side: float in [-42.0, 42.0]:
		var cx: float = center.x + side
		draw_rect(Rect2(cx - 14, center.y - 24, 28, 6), Color("#C29563"))
		draw_line(Vector2(cx - 12, center.y - 18), Vector2(cx - 12, center.y), Color("#8B5A36"), 3.0)
		draw_line(Vector2(cx + 12, center.y - 18), Vector2(cx + 12, center.y), Color("#8B5A36"), 3.0)
		var back_x: float = cx - 12.0 if side < 0.0 else cx + 12.0
		draw_line(Vector2(back_x, center.y - 46), Vector2(back_x, center.y - 22), Color("#C29563"), 4.0)


func _draw_cafe_panda(base: Vector2) -> void:
	# Adorable seated Panda mascot inside English Corner window (from reference!)
	draw_circle(base + Vector2(0, -34), 24.0, Color("#F8FAFC"))
	draw_circle(base + Vector2(0, -34), 24.0, OUTLINE, false, 2.0)
	# Black shoulder band + paws
	draw_circle(base + Vector2(-18, -32), 10.0, Color("#242428"))
	draw_circle(base + Vector2(18, -32), 10.0, Color("#242428"))
	draw_circle(base + Vector2(-14, -10), 10.0, Color("#242428"))
	draw_circle(base + Vector2(14, -10), 10.0, Color("#242428"))
	# Head + ears + eye patches + smile
	draw_circle(base + Vector2(-15, -80), 8.5, Color("#242428"))
	draw_circle(base + Vector2(15, -80), 8.5, Color("#242428"))
	draw_circle(base + Vector2(0, -64), 21.0, Color("#F8FAFC"))
	draw_circle(base + Vector2(0, -64), 21.0, OUTLINE, false, 2.0)
	draw_circle(base + Vector2(-8, -66), 5.5, Color("#242428"))
	draw_circle(base + Vector2(8, -66), 5.5, Color("#242428"))
	draw_circle(base + Vector2(-7, -67), 1.6, Color.WHITE)
	draw_circle(base + Vector2(9, -67), 1.6, Color.WHITE)
	draw_circle(base + Vector2(0, -59), 2.8, Color("#242428"))


func _draw_bicycle(base: Vector2) -> void:
	var w1: Vector2 = base + Vector2(-28, -16)
	var w2: Vector2 = base + Vector2(28, -16)
	draw_arc(w1, 16.0, 0.0, TAU, 18, Color("#2C303A"), 3.2, true)
	draw_arc(w2, 16.0, 0.0, TAU, 18, Color("#2C303A"), 3.2, true)
	var frame_c: Color = Color("#E89D72")
	draw_line(w1, base + Vector2(-4, -34), frame_c, 3.2)
	draw_line(w1, base + Vector2(2, -16), frame_c, 3.2)
	draw_line(base + Vector2(-4, -34), base + Vector2(18, -36), frame_c, 3.2)
	draw_line(base + Vector2(2, -16), base + Vector2(18, -36), frame_c, 3.2)
	draw_line(w2, base + Vector2(16, -46), frame_c, 3.2)
	draw_line(base + Vector2(10, -46), base + Vector2(24, -46), Color("#2C303A"), 3.0)


func _draw_pagoda_silhouette(base: Vector2, col: Color) -> void:
	for tier: int in range(3):
		var ty: float = base.y - float(tier) * 32.0
		var hw: float = 42.0 - float(tier) * 8.0
		draw_rect(Rect2(base.x - hw * 0.65, ty - 22.0, hw * 1.3, 24.0), col)
		var roof: PackedVector2Array = PackedVector2Array([
			Vector2(base.x - hw - 10.0, ty - 16.0),
			Vector2(base.x - hw * 0.6, ty - 26.0),
			Vector2(base.x + hw * 0.6, ty - 26.0),
			Vector2(base.x + hw + 10.0, ty - 16.0),
		])
		draw_colored_polygon(roof, col.darkened(0.08))


func _draw_catenary(p0: Vector2, p1: Vector2, sag: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(15):
		var t: float = float(i) / 14.0
		var pt: Vector2 = p0.lerp(p1, t)
		pt.y += sin(t * PI) * sag
		pts.append(pt)
	draw_polyline(pts, col, width, true)


func _draw_sign_plate(r: Rect2, txt: String) -> void:
	draw_rect(r, Color("#3A251B"))
	draw_rect(r, Color("#C99E67"), false, 2.0)
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var lines: PackedStringArray = txt.split("\n")
	for i: int in range(lines.size()):
		var ly: float = r.position.y + 16.0 + float(i) * 16.0
		draw_string(font, Vector2(r.position.x + 8.0, ly), lines[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, 12, Color("#FCE7B2"))
