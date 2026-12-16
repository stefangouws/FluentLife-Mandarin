extends RefCounted
## Builds 3 cozy, layered 2D side-scrolling Shanghai scenes (Apartment, Street, Café).
## Automatically uses painted drop-in panoramas at res://assets/scenes/<id>_bg.png when present,
## and falls back to warm illustrated layered Godot 2D architecture so every scene looks polished now.

const SCENE_WIDTH: float = 1920.0
const SCENE_HEIGHT: float = 720.0
const FLOOR_Y: float = 612.0


static func build_scene(scene_id: String, bg_root: Node2D, fg_root: Node2D) -> Dictionary:
	for ch: Node in bg_root.get_children():
		ch.queue_free()
	for ch: Node in fg_root.get_children():
		ch.queue_free()

	var panorama_path: String = "res://assets/scenes/%s_bg.png" % scene_id
	var has_panorama: bool = ResourceLoader.exists(panorama_path)
	if has_panorama:
		var sp: Sprite2D = Sprite2D.new()
		var tex: Texture2D = load(panorama_path)
		sp.texture = tex
		sp.centered = false
		sp.scale = Vector2(SCENE_WIDTH / maxf(1.0, float(tex.get_width())), SCENE_HEIGHT / maxf(1.0, float(tex.get_height())))
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg_root.add_child(sp)

	match scene_id:
		"apartment":
			return _build_apartment(bg_root, fg_root, has_panorama)
		"street":
			return _build_street(bg_root, fg_root, has_panorama)
		_:
			return _build_cafe(bg_root, fg_root, has_panorama)


static func _build_apartment(bg: Node2D, fg: Node2D, has_pano: bool) -> Dictionary:
	var refs: Dictionary = {}
	if not has_pano:
		# Warm plaster studio wall + wood wainscoting + floorboards
		_rect(bg, Rect2(0, 0, SCENE_WIDTH, 540), Color("#F4ECE0"))
		_rect(bg, Rect2(0, 405, SCENE_WIDTH, 135), Color("#DFD1BE"))
		_rect(bg, Rect2(0, 400, SCENE_WIDTH, 8), Color("#B89872"))
		_rect(bg, Rect2(0, 540, SCENE_WIDTH, 180), Color("#C49A6C"))
		for px: int in range(0, int(SCENE_WIDTH), 140):
			_rect(bg, Rect2(px, 540, 2, 180), Color(0.55, 0.38, 0.22, 0.25))

		# Sunlit Shanghai apartment window (with sky tint ref!)
		var sky_pane: ColorRect = _rect(bg, Rect2(440, 120, 340, 230), Color("#93C5FD"))
		refs["sky_tint_node"] = sky_pane
		_rect(bg, Rect2(455, 255, 80, 95), Color(0.55, 0.66, 0.80, 0.65))
		_rect(bg, Rect2(560, 215, 70, 135), Color(0.48, 0.60, 0.75, 0.65))
		_rect(bg, Rect2(665, 240, 90, 110), Color(0.52, 0.63, 0.78, 0.65))
		_frame(bg, Rect2(432, 112, 356, 246), Color("#6E472B"), 10)
		_rect(bg, Rect2(605, 118, 8, 234), Color("#6E472B"))
		# Warm sunlight diagonal glow
		var sun_beam: Polygon2D = Polygon2D.new()
		sun_beam.polygon = PackedVector2Array([Vector2(440, 350), Vector2(780, 350), Vector2(930, 620), Vector2(360, 620)])
		sun_beam.color = Color(1.0, 0.94, 0.78, 0.14)
		bg.add_child(sun_beam)

		# Cozy Bed (x=240)
		_rect(bg, Rect2(110, 415, 255, 135), Color("#8B5A36"))
		_rect(bg, Rect2(110, 385, 24, 165), Color("#6E472B"))
		_rect(bg, Rect2(134, 440, 224, 72), Color("#F8FAFC"))
		_rect(bg, Rect2(198, 440, 160, 74), Color("#4A7CC7"))
		_rect(bg, Rect2(138, 424, 58, 22), Color("#FFFFFF"))
		_sign_badge(bg, Vector2(235, 360), "床 · Bed")

		# Bookshelf & Poster (x=900)
		_rect(bg, Rect2(835, 220, 145, 322), Color("#8B5A36"))
		for sy: int in [260, 325, 390, 455]:
			_rect(bg, Rect2(847, sy, 121, 52), Color("#633E24"))
			for bx: int in range(854, 955, 18):
				var bcol: Color = [Color("#E07A5F"), Color("#3D405B"), Color("#81B29A"), Color("#F2CC8F")][(bx + sy) % 4]
				_rect(bg, Rect2(bx, sy + 10, 13, 40), bcol)

		# Kitchen Counter + Cupboard + Rice Cooker (x=1100..1500)
		_rect(bg, Rect2(1060, 418, 390, 124), Color("#E7DFD3"))
		_rect(bg, Rect2(1054, 408, 402, 16), Color("#FAF7F2"))
		_rect(bg, Rect2(1078, 442, 108, 86), Color("#D6C9B8"))
		_rect(bg, Rect2(1204, 442, 108, 86), Color("#D6C9B8"))
		_rect(bg, Rect2(1330, 442, 104, 86), Color("#D6C9B8"))
		# Wall cupboard above
		_rect(bg, Rect2(1065, 210, 220, 118), Color("#E7DFD3"))
		_frame(bg, Rect2(1065, 210, 220, 118), Color("#C4B5A0"), 4)
		_sign_badge(bg, Vector2(1175, 188), "橱柜 · Cupboard")
		# Electric Rice Cooker (电饭锅) on counter at x=1335
		_rect(bg, Rect2(1300, 344, 72, 64), Color("#FAF7F2"))
		_rect(bg, Rect2(1296, 336, 80, 14), Color("#CBD5E1"))
		var rc_led: ColorRect = _rect(bg, Rect2(1330, 366, 12, 12), Color("#34C759"))
		refs["rice_cooker_led"] = rc_led
		_sign_badge(bg, Vector2(1336, 314), "电饭锅 · Rice Cooker")

		# Retro Cream Fridge (x=1545)
		_rect(bg, Rect2(1490, 268, 118, 274), Color("#E2E8F0"))
		_frame(bg, Rect2(1490, 268, 118, 274), Color("#94A3B8"), 3)
		_rect(bg, Rect2(1496, 366, 106, 4), Color("#94A3B8"))
		_rect(bg, Rect2(1504, 312, 8, 38), Color("#64748B"))
		_rect(bg, Rect2(1504, 392, 8, 52), Color("#64748B"))
		_sign_badge(bg, Vector2(1548, 242), "冰箱 · Fridge")

		# Front Apartment Door -> Shanghai Street (x=1760)
		_rect(bg, Rect2(1695, 250, 132, 292), Color("#8D5B3C"))
		_frame(bg, Rect2(1695, 250, 132, 292), Color("#5C3A23"), 8)
		_rect(bg, Rect2(1716, 274, 90, 110), Color("#74492F"))
		_rect(bg, Rect2(1802, 396, 12, 12), Color("#F5C451"))
		_sign_badge(bg, Vector2(1760, 222), "出门 · To Street →")

		# Foreground cozy rug edge
		_rect(fg, Rect2(440, 622, 340, 28), Color(0.84, 0.77, 0.68, 0.85))

	var interactables: Array[Dictionary] = [
		{"id": "bed", "x": 240.0, "zh": "床", "py": "chuáng", "en": "Rest / Nap (+40 Energy)", "kind": "bed"},
		{"id": "cupboard", "x": 1175.0, "zh": "橱柜", "py": "chúguì", "en": "Get Uncooked Rice (拿生米)", "kind": "cupboard"},
		{"id": "rice_cooker", "x": 1336.0, "zh": "电饭锅", "py": "diànfànguō", "en": "Cook / Serve Rice", "kind": "rice_cooker"},
		{"id": "fridge", "x": 1548.0, "zh": "冰箱", "py": "bīngxiāng", "en": "Grab Cold Snack (+15 Energy)", "kind": "fridge"},
		{"id": "door_street", "x": 1760.0, "zh": "出门", "py": "chūmén", "en": "Go Outside to Shanghai Street", "kind": "door", "target_scene": "street", "spawn_x": 380.0},
	]
	return {
		"title_zh": "阳光公寓",
		"title_en": "Studio Apartment",
		"walk_min_x": 120.0,
		"walk_max_x": 1800.0,
		"floor_y": FLOOR_Y,
		"interactables": interactables,
		"refs": refs,
	}


static func _build_street(bg: Node2D, fg: Node2D, has_pano: bool) -> Dictionary:
	var refs: Dictionary = {}
	if not has_pano:
		# Sky backdrop (tinted dynamically by WorldClock)
		var sky: ColorRect = _rect(bg, Rect2(0, 0, SCENE_WIDTH, 470), Color("#A7D0F5"))
		refs["sky_tint_node"] = sky

		# Distant Shanghai skyline silhouettes
		var sky_cols: Array = [
			[120, 160, 95, 310], [260, 200, 110, 270], [430, 130, 88, 340],
			[620, 190, 130, 280], [860, 105, 76, 365], [970, 180, 115, 290],
			[1220, 150, 95, 320], [1410, 120, 84, 350], [1580, 175, 130, 295],
		]
		for b: Array in sky_cols:
			_rect(bg, Rect2(b[0], b[1], b[2], b[3]), Color(0.56, 0.67, 0.78, 0.48))

		# Sidewalk + Asphalt Road + Crosswalk
		_rect(bg, Rect2(0, 520, SCENE_WIDTH, 110), Color("#D8D3C8"))
		_rect(bg, Rect2(0, 630, SCENE_WIDTH, 90), Color("#3B4252"))
		for cx: int in range(860, 1070, 34):
			_rect(bg, Rect2(cx, 646, 20, 52), Color("#E5E7EB"))
		_rect(bg, Rect2(0, 624, SCENE_WIDTH, 8), Color("#A8A29E"))

		# Left Building: 阳光公寓 (Apartment Facade, x=140..640)
		_rect(bg, Rect2(140, 130, 500, 392), Color("#F5EFE6"))
		_rect(bg, Rect2(126, 114, 528, 26), Color("#5C3A23"))
		_rect(bg, Rect2(140, 130, 14, 392), Color("#6E472B"))
		_rect(bg, Rect2(626, 130, 14, 392), Color("#6E472B"))
		# Windows
		for wx: int in [190, 490]:
			_rect(bg, Rect2(wx, 185, 100, 95), Color("#7AA2C9"))
			_frame(bg, Rect2(wx, 185, 100, 95), Color("#6E472B"), 6)
			_rect(bg, Rect2(wx, 330, 100, 95), Color("#8AB4D8"))
			_frame(bg, Rect2(wx, 330, 100, 95), Color("#6E472B"), 6)
		# Entrance Door (x=380)
		_rect(bg, Rect2(325, 315, 115, 207), Color("#8D5B3C"))
		_frame(bg, Rect2(325, 315, 115, 207), Color("#5C3A23"), 6)
		_sign_badge(bg, Vector2(382, 278), "阳光公寓 · Apartment")

		# Parcel Locker (快递柜, x=710)
		_rect(bg, Rect2(665, 360, 96, 162), Color("#F59E0B"))
		_frame(bg, Rect2(665, 360, 96, 162), Color("#B45309"), 4)
		_rect(bg, Rect2(692, 405, 40, 34), Color("#1E293B"))
		_sign_badge(bg, Vector2(712, 336), "快递柜 · Parcel Locker")

		# Street Trees & Warm Lamps
		for tx: int in [88, 860, 1110, 1835]:
			_rect(bg, Rect2(tx - 10, 390, 20, 132), Color("#6B4F3A"))
			var canopy: Polygon2D = Polygon2D.new()
			canopy.polygon = _circle_poly(Vector2(tx, 345), 68.0, 16)
			canopy.color = Color("#4B8B52")
			bg.add_child(canopy)
		for lx: int in [790, 1175]:
			_rect(bg, Rect2(lx - 4, 240, 8, 282), Color("#374151"))
			var bulb: Polygon2D = Polygon2D.new()
			bulb.polygon = _circle_poly(Vector2(lx, 240), 18.0, 12)
			bulb.color = Color("#FDE68A")
			bg.add_child(bulb)

		# Shared Bikes (共享单车, x=980)
		_rect(bg, Rect2(945, 472, 72, 8), Color("#2563EB"))
		_rect(bg, Rect2(955, 480, 12, 36), Color("#1E293B"))
		_rect(bg, Rect2(1002, 480, 12, 36), Color("#1E293B"))
		_sign_badge(bg, Vector2(982, 444), "共享单车 · Shared Bike")

		# Right Building: Sip & Stroll 咖啡馆 (x=1230..1780)
		_rect(bg, Rect2(1230, 160, 550, 362), Color("#F5EFE6"))
		_rect(bg, Rect2(1216, 146, 578, 24), Color("#334155"))
		# Striped café awning
		for ax: int in range(1235, 1765, 44):
			var acol: Color = Color("#1B3C87") if ((ax / 44) % 2 == 0) else Color("#F8FAFC")
			_rect(bg, Rect2(ax, 275, 44, 34), acol)
		# Warm café windows glowing from inside
		_rect(bg, Rect2(1265, 322, 160, 140), Color("#FDE68A"))
		_frame(bg, Rect2(1265, 322, 160, 140), Color("#334155"), 6)
		_rect(bg, Rect2(1600, 322, 150, 140), Color("#FDE68A"))
		_frame(bg, Rect2(1600, 322, 150, 140), Color("#334155"), 6)
		# Café French Door (x=1512)
		_rect(bg, Rect2(1455, 320, 114, 202), Color("#334155"))
		_rect(bg, Rect2(1468, 334, 40, 152), Color("#FEF3C7"))
		_rect(bg, Rect2(1516, 334, 40, 152), Color("#FEF3C7"))
		_sign_badge(bg, Vector2(1512, 232), "Sip & Stroll · 咖啡馆")

		# Foreground sidewalk curb detail
		_rect(fg, Rect2(0, 688, SCENE_WIDTH, 32), Color(0.10, 0.12, 0.16, 0.55))

	var interactables: Array[Dictionary] = [
		{"id": "door_apartment", "x": 382.0, "zh": "回家", "py": "huíjiā", "en": "Enter Studio Apartment (阳光公寓)", "kind": "door", "target_scene": "apartment", "spawn_x": 1680.0},
		{"id": "parcel_locker", "x": 712.0, "zh": "快递柜", "py": "kuàidìguì", "en": "Check Parcel Locker", "kind": "inspect"},
		{"id": "shared_bike", "x": 982.0, "zh": "共享单车", "py": "gòngxiǎng dānchē", "en": "Inspect Shared Bike", "kind": "inspect"},
		{"id": "door_cafe", "x": 1512.0, "zh": "进咖啡馆", "py": "jìn kāfēiguǎn", "en": "Enter Sip & Stroll Café", "kind": "door", "target_scene": "cafe", "spawn_x": 220.0},
	]
	return {
		"title_zh": "上海街道",
		"title_en": "Shanghai Street",
		"walk_min_x": 120.0,
		"walk_max_x": 1800.0,
		"floor_y": FLOOR_Y,
		"interactables": interactables,
		"refs": refs,
	}


static func _build_cafe(bg: Node2D, fg: Node2D, has_pano: bool) -> Dictionary:
	var refs: Dictionary = {}
	if not has_pano:
		# Cozy warm cream café interior + tile dado + warm stone floor
		_rect(bg, Rect2(0, 0, SCENE_WIDTH, 535), Color("#F6EFE4"))
		_rect(bg, Rect2(0, 380, SCENE_WIDTH, 155), Color("#E6D8C3"))
		_rect(bg, Rect2(0, 535, SCENE_WIDTH, 185), Color("#CFC2AE"))
		for tx: int in range(0, int(SCENE_WIDTH), 120):
			_rect(bg, Rect2(tx, 535, 2, 185), Color(0.45, 0.38, 0.30, 0.22))

		# Large café window looking out to Shanghai street
		var sky_w: ColorRect = _rect(bg, Rect2(1050, 125, 440, 240), Color("#A7D0F5"))
		refs["sky_tint_node"] = sky_w
		_frame(bg, Rect2(1042, 117, 456, 256), Color("#334155"), 10)
		_rect(bg, Rect2(1266, 122, 8, 246), Color("#334155"))

		# Chalkboard Menu Board on back wall (x=660)
		_rect(bg, Rect2(540, 125, 260, 150), Color("#1E293B"))
		_frame(bg, Rect2(540, 125, 260, 150), Color("#8B5A36"), 8)
		_sign_badge(bg, Vector2(670, 170), "美式 ¥28 · 拿铁 ¥28")
		_sign_badge(bg, Vector2(670, 215), "珍珠奶茶 ¥22")

		# Warm Pendant Lights hanging from ceiling
		for px: int in [560, 960, 1440]:
			_rect(bg, Rect2(px - 2, 0, 4, 112), Color("#334155"))
			var shade: Polygon2D = Polygon2D.new()
			shade.polygon = PackedVector2Array([Vector2(px - 28, 134), Vector2(px + 28, 134), Vector2(px + 14, 108), Vector2(px - 14, 108)])
			shade.color = Color("#D97706")
			bg.add_child(shade)
			var glow: Polygon2D = Polygon2D.new()
			glow.polygon = _circle_poly(Vector2(px, 168), 86.0, 16)
			glow.color = Color(1.0, 0.88, 0.56, 0.14)
			bg.add_child(glow)

		# Exit Door back to Shanghai Street (x=180)
		_rect(bg, Rect2(115, 255, 128, 282), Color("#334155"))
		_rect(bg, Rect2(128, 270, 46, 180), Color("#FEF3C7"))
		_rect(bg, Rect2(184, 270, 46, 180), Color("#FEF3C7"))
		_sign_badge(bg, Vector2(180, 228), "← 街道 · Exit to Street")

		# Espresso Machine + Barista Counter (x=470..920)
		# Note: Barista stands behind counter in background layer, counter front renders in fg_root!
		_rect(bg, Rect2(475, 365, 110, 74), Color("#1B3C87"))
		_rect(bg, Rect2(488, 378, 84, 24), Color("#94A3B8"))
		# Counter front (placed in fg so Barista stands naturally behind it!)
		_rect(fg, Rect2(465, 440, 430, 118), Color("#8B5A36"))
		_rect(fg, Rect2(455, 430, 450, 18), Color("#F8FAFC"))
		for slx: int in range(485, 880, 28):
			_rect(fg, Rect2(slx, 456, 8, 92), Color("#724829"))
		# Glass Pastry Display Case on right end of counter
		_rect(fg, Rect2(785, 378, 98, 54), Color(0.86, 0.94, 0.99, 0.55))
		_frame(fg, Rect2(785, 378, 98, 54), Color("#6E472B"), 3)
		_sign_badge(bg, Vector2(680, 326), "点单台 · Order Counter")

		# Cozy Seating Table 1 (x=1220) — Stools + Wooden Table
		_rect(bg, Rect2(1110, 470, 52, 84), Color("#8B5A36"))
		_rect(bg, Rect2(1280, 470, 52, 84), Color("#8B5A36"))
		_rect(fg, Rect2(1170, 462, 102, 14), Color("#A47148"))
		_rect(fg, Rect2(1214, 476, 14, 82), Color("#334155"))
		_rect(fg, Rect2(1190, 554, 62, 10), Color("#334155"))
		_sign_badge(bg, Vector2(1220, 424), "靠窗座 · Window Table")

		# Cozy Seating Table 2 (x=1590) — Café Booth Table
		_rect(bg, Rect2(1480, 470, 52, 84), Color("#8B5A36"))
		_rect(bg, Rect2(1650, 470, 52, 84), Color("#8B5A36"))
		_rect(fg, Rect2(1540, 462, 102, 14), Color("#A47148"))
		_rect(fg, Rect2(1584, 476, 14, 82), Color("#334155"))
		_rect(fg, Rect2(1560, 554, 62, 10), Color("#334155"))
		_sign_badge(bg, Vector2(1590, 424), "咖啡桌 · Café Table")

	var interactables: Array[Dictionary] = [
		{"id": "door_street_from_cafe", "x": 180.0, "zh": "出门", "py": "chūmén", "en": "Exit to Shanghai Street", "kind": "door", "target_scene": "street", "spawn_x": 1512.0},
		{"id": "cafe_counter", "x": 680.0, "zh": "点单", "py": "diǎndān", "en": "Order with Barista (咖啡师)", "kind": "barista"},
		{"id": "seat_window", "x": 1136.0, "zh": "坐下", "py": "zuòxià", "en": "Sit at Window Table", "kind": "seat", "seat_facing": 1},
		{"id": "seat_booth", "x": 1506.0, "zh": "坐下", "py": "zuòxià", "en": "Sit at Café Table", "kind": "seat", "seat_facing": 1},
	]
	return {
		"title_zh": "Sip & Stroll · 咖啡馆",
		"title_en": "Sip & Stroll Café",
		"walk_min_x": 120.0,
		"walk_max_x": 1800.0,
		"floor_y": FLOOR_Y,
		"interactables": interactables,
		"npc_seats": [
			{"id": "window_r", "x": 1304.0, "facing": -1},
			{"id": "booth_r", "x": 1676.0, "facing": -1},
		],
		"refs": refs,
	}


static func _rect(parent: Node2D, r: Rect2, col: Color) -> ColorRect:
	var cr: ColorRect = ColorRect.new()
	cr.position = r.position
	cr.size = r.size
	cr.color = col
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cr)
	return cr


static func _frame(parent: Node2D, r: Rect2, col: Color, thickness: float) -> void:
	_rect(parent, Rect2(r.position.x, r.position.y, r.size.x, thickness), col)
	_rect(parent, Rect2(r.position.x, r.position.y + r.size.y - thickness, r.size.x, thickness), col)
	_rect(parent, Rect2(r.position.x, r.position.y, thickness, r.size.y), col)
	_rect(parent, Rect2(r.position.x + r.size.x - thickness, r.position.y, thickness, r.size.y), col)


static func _sign_badge(parent: Node2D, center_pos: Vector2, text_str: String) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.12, 0.18, 0.78)
	st.set_corner_radius_all(8)
	st.set_border_width_all(1)
	st.border_color = Color(0.96, 0.77, 0.32, 0.55)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", st)
	var lbl: Label = Label.new()
	lbl.text = text_str
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("#FEF3C7"))
	panel.add_child(lbl)
	parent.add_child(panel)
	var sz: Vector2 = panel.get_combined_minimum_size()
	panel.position = Vector2(center_pos.x - sz.x * 0.5, center_pos.y - sz.y * 0.5)


static func _circle_poly(center: Vector2, radius: float, segs: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(segs):
		var a: float = float(i) / float(segs) * TAU
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts
