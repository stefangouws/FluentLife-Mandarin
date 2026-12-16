extends Node2D

const TILE_SIZE: int = 64

var _cafe_exterior: Node2D
var _apt_exterior: Node2D
var _cafe_target_alpha: float = 1.0
var _apt_target_alpha: float = 1.0


func _ready() -> void:
	_cafe_exterior = _CafeExteriorNode.new()
	_cafe_exterior.z_index = 11
	add_child(_cafe_exterior)

	_apt_exterior = _AptExteriorNode.new()
	_apt_exterior.z_index = 11
	add_child(_apt_exterior)


func set_building_visibility(show_cafe: bool, show_apt: bool) -> void:
	_cafe_target_alpha = 1.0 if show_cafe else 0.0
	_apt_target_alpha = 1.0 if show_apt else 0.0


func _process(delta: float) -> void:
	if _cafe_exterior != null:
		_cafe_exterior.modulate.a = lerpf(_cafe_exterior.modulate.a, _cafe_target_alpha, minf(1.0, 10.0 * delta))
		_cafe_exterior.visible = _cafe_exterior.modulate.a > 0.02
	if _apt_exterior != null:
		_apt_exterior.modulate.a = lerpf(_apt_exterior.modulate.a, _apt_target_alpha, minf(1.0, 10.0 * delta))
		_apt_exterior.visible = _apt_exterior.modulate.a > 0.02


func _draw() -> void:
	var ts: float = float(TILE_SIZE)

	# Always-visible Raised Concrete Curbs along Road Edges (y = 20 and y = 23)
	var curb_top_y: float = 20.0 * ts
	var curb_bot_y: float = 23.0 * ts
	var total_w: float = 40.0 * ts
	draw_line(Vector2(0.0, curb_top_y), Vector2(total_w, curb_top_y), Color("#8D95A0"), 8.0)
	draw_line(Vector2(0.0, curb_top_y - 2.0), Vector2(total_w, curb_top_y - 2.0), Color("#D4D8DE"), 3.0)
	draw_line(Vector2(0.0, curb_bot_y), Vector2(total_w, curb_bot_y), Color("#8D95A0"), 8.0)
	draw_line(Vector2(0.0, curb_bot_y + 2.0), Vector2(total_w, curb_bot_y + 2.0), Color("#6D747E"), 3.0)

	# Welcome Mats at Entrances
	draw_rect(Rect2(11.5 * ts - 24.0, 18.0 * ts + 28.0, 48.0, 18.0), Color("#1E3A8A"))
	draw_rect(Rect2(11.5 * ts - 21.0, 18.0 * ts + 31.0, 42.0, 12.0), Color("#93C5FD"), false, 1.5)
	draw_rect(Rect2(26.0 * ts - 22.0, 18.0 * ts + 28.0, 44.0, 16.0), Color("#7C2D12"))

	# Shanghai-style Chinese Street Sign near Crosswalk
	_draw_street_sign(Vector2(16.6 * ts, 19.5 * ts))


func _draw_street_sign(pos: Vector2) -> void:
	draw_circle(pos + Vector2(2.0, 4.0), 6.0, Color(0.0, 0.0, 0.0, 0.2))
	draw_circle(pos, 5.0, Color("#475569"))
	var sign_rect: Rect2 = Rect2(pos.x - 54.0, pos.y - 26.0, 108.0, 20.0)
	draw_rect(sign_rect, Color("#1D4ED8"))
	draw_rect(sign_rect, Color.WHITE, false, 1.5)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(sign_rect.position.x + 8.0, sign_rect.position.y + 14.0),
		"南京东路 Nanjing Rd",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color.WHITE
	)


class _CafeExteriorNode extends Node2D:
	func _draw() -> void:
		var ts: float = float(TILE_SIZE)
		var x1: float = 7.0 * ts
		var y1: float = 9.0 * ts
		var w: float = 9.0 * ts
		var h: float = 9.0 * ts
		var roof_h: float = 5.4 * ts
		var face_y: float = y1 + roof_h
		var face_h: float = h - roof_h

		# Drop shadow around building
		draw_rect(Rect2(x1 + 10.0, y1 + 12.0, w, h + 14.0), Color(0.0, 0.0, 0.0, 0.18))

		# 1. Modern Sims 4 Architectural Roof (slate navy-charcoal with standing seams & skylight)
		draw_rect(Rect2(x1 - 6.0, y1 - 6.0, w + 12.0, roof_h + 6.0), Color("#252D3D"))
		draw_rect(Rect2(x1, y1, w, roof_h - 6.0), Color("#323D52"))
		for rx: int in range(1, 9):
			var lx: float = x1 + float(rx) * ts
			draw_line(Vector2(lx, y1 + 4.0), Vector2(lx, face_y - 8.0), Color("#283142"), 2.0)

		# Skylight & rooftop unit
		draw_rect(Rect2(x1 + 1.5 * ts, y1 + 1.2 * ts, 3.0 * ts, 1.8 * ts), Color("#60A5FA"))
		draw_rect(Rect2(x1 + 1.5 * ts, y1 + 1.2 * ts, 3.0 * ts, 1.8 * ts), Color("#E2E8F0"), false, 3.0)
		draw_rect(Rect2(x1 + 6.2 * ts, y1 + 1.4 * ts, 1.4 * ts, 1.2 * ts), Color("#64748B"))

		# Roof eave trim + Tiled Eave Overhang (瓦檐)
		draw_rect(Rect2(x1 - 8.0, face_y - 10.0, w + 16.0, 12.0), Color("#1B3C87"))
		for tx: int in range(0, int(w + 12.0), 14):
			draw_line(Vector2(x1 - 6.0 + float(tx), face_y - 10.0), Vector2(x1 - 6.0 + float(tx), face_y + 2.0), Color("#132B63"), 2.0)

		# 2. Front Exterior Shopfront Facade
		draw_rect(Rect2(x1, face_y + 2.0, w, face_h - 2.0), Color("#F5F2EB"))
		draw_rect(Rect2(x1, y1 + h - 18.0, w, 18.0), Color("#CBD5E1")) # Stone plinth

		# Large Warm-Lit Café Display Windows
		for wx: float in [x1 + 0.5 * ts, x1 + 6.0 * ts]:
			draw_rect(Rect2(wx, face_y + 28.0, 2.5 * ts, face_h - 52.0), Color("#FEF3C7"))
			draw_rect(Rect2(wx, face_y + 28.0, 2.5 * ts, face_h - 52.0), Color("#93C5FD", 0.45))
			draw_rect(Rect2(wx, face_y + 28.0, 2.5 * ts, face_h - 52.0), Color("#334155"), false, 4.0)

		# Double Glass Entrance Door at x=11.5
		var door_x: float = 11.5 * ts
		draw_rect(Rect2(door_x - 32.0, face_y + 26.0, 64.0, face_h - 26.0), Color("#1E293B"))
		draw_rect(Rect2(door_x - 27.0, face_y + 32.0, 24.0, face_h - 36.0), Color("#BAE6FD"))
		draw_rect(Rect2(door_x + 3.0, face_y + 32.0, 24.0, face_h - 36.0), Color("#BAE6FD"))

		# 2.5D Striped Awning projecting over sidewalk
		var aw_y: float = y1 + h - 6.0
		draw_rect(Rect2(x1 + 8.0, aw_y + 6.0, w - 16.0, 28.0), Color(0.0, 0.0, 0.0, 0.16))
		var stripe_w: float = 28.0
		var count: int = int((w - 16.0) / stripe_w)
		for i: int in range(count):
			var sx: float = x1 + 8.0 + float(i) * stripe_w
			draw_rect(Rect2(sx, aw_y, stripe_w, 24.0), Color("#1B3C87") if (i % 2 == 0) else Color("#F8FAFC"))
		draw_rect(Rect2(x1 + 8.0, aw_y + 22.0, w - 16.0, 5.0), Color("#132B63"))

		# Illuminated Luckin Signboard
		var sign_rect: Rect2 = Rect2(door_x - 116.0, face_y - 4.0, 232.0, 30.0)
		draw_rect(Rect2(sign_rect.position + Vector2(3.0, 4.0), sign_rect.size), Color(0.0, 0.0, 0.0, 0.25))
		draw_rect(sign_rect, Color("#1B3C87"))
		draw_rect(sign_rect, Color.WHITE, false, 2.0)
		draw_circle(Vector2(sign_rect.position.x + 20.0, sign_rect.position.y + 15.0), 8.0, Color.WHITE)
		draw_circle(Vector2(sign_rect.position.x + 20.0, sign_rect.position.y + 15.0), 4.0, Color("#1B3C87"))
		draw_string(ThemeDB.fallback_font, Vector2(sign_rect.position.x + 36.0, sign_rect.position.y + 20.0), "瑞幸咖啡  luckin coffee", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


class _AptExteriorNode extends Node2D:
	func _draw() -> void:
		var ts: float = float(TILE_SIZE)
		var x1: float = 21.0 * ts
		var y1: float = 8.0 * ts
		var w: float = 10.0 * ts
		var h: float = 10.0 * ts
		var roof_h: float = 6.0 * ts
		var face_y: float = y1 + roof_h
		var face_h: float = h - roof_h

		# Drop shadow
		draw_rect(Rect2(x1 + 10.0, y1 + 12.0, w, h + 14.0), Color(0.0, 0.0, 0.0, 0.18))

		# 1. Warm Modern Chinese Terracotta-Slate Roof
		draw_rect(Rect2(x1 - 6.0, y1 - 6.0, w + 12.0, roof_h + 6.0), Color("#4A3531"))
		draw_rect(Rect2(x1, y1, w, roof_h - 6.0), Color("#6D4C44"))
		for ry: int in range(1, 6):
			var ly: float = y1 + float(ry) * ts
			draw_line(Vector2(x1 + 6.0, ly), Vector2(x1 + w - 6.0, ly), Color("#593D36"), 2.0)
		# Rooftop solar water heater (classic Chinese apartment detail)
		draw_rect(Rect2(x1 + 6.8 * ts, y1 + 1.5 * ts, 1.8 * ts, 1.0 * ts), Color("#1E3A8A"))
		draw_rect(Rect2(x1 + 6.8 * ts, y1 + 1.3 * ts, 1.8 * ts, 0.3 * ts), Color("#E2E8F0"))

		# Roof eave trim + Chinese Tiled Eave Overhang (瓦檐)
		draw_rect(Rect2(x1 - 8.0, face_y - 12.0, w + 16.0, 14.0), Color("#2D3748"))
		for tx: int in range(0, int(w + 12.0), 12):
			var rx: float = x1 - 6.0 + float(tx)
			draw_rect(Rect2(rx, face_y - 10.0, 9.0, 12.0), Color("#4A5568"))
			draw_circle(Vector2(rx + 4.5, face_y + 2.0), 4.5, Color("#374151"))

		# 2. Front Exterior Apartment Facade
		draw_rect(Rect2(x1, face_y + 2.0, w, face_h - 2.0), Color("#EFEAE0"))
		draw_rect(Rect2(x1, y1 + h - 20.0, w, 20.0), Color("#94A3B8"))

		# Apartment Front Windows with Security Cages (防盗窗) & Rain Awnings
		for wx: float in [x1 + 1.2 * ts, x1 + 7.2 * ts]:
			var ww: float = 1.8 * ts
			var wh: float = face_h - 68.0
			var wy: float = face_y + 32.0
			# Rain awning above cage
			draw_rect(Rect2(wx - 6.0, wy - 10.0, ww + 12.0, 10.0), Color("#2563EB"))
			draw_rect(Rect2(wx - 6.0, wy - 2.0, ww + 12.0, 3.0), Color("#1E40AF"))
			# Window glass
			draw_rect(Rect2(wx, wy, ww, wh), Color("#FEF9C3"))
			draw_rect(Rect2(wx, wy, ww, wh), Color("#60A5FA", 0.38))
			draw_rect(Rect2(wx, wy, ww, wh), Color("#475569"), false, 4.0)
			# Stainless steel Fangdaochuang cage bars
			draw_rect(Rect2(wx - 3.0, wy + 2.0, ww + 6.0, wh + 4.0), Color("#CBD5E1"), false, 2.5)
			for bx: float in range(int(wx + 8.0), int(wx + ww), 12):
				draw_line(Vector2(bx, wy + 2.0), Vector2(bx, wy + wh + 6.0), Color("#E2E8F0"), 1.6)
			for by: float in range(int(wy + 16.0), int(wy + wh), 18):
				draw_line(Vector2(wx - 3.0, by), Vector2(wx + ww + 3.0, by), Color("#CBD5E1"), 1.6)

		# Wall-Mounted Outdoor AC Condenser Units (空调外机) with L-brackets, fan grille & copper pipe
		for ac_x: float in [x1 + 1.0 * ts, x1 + 8.8 * ts]:
			var ac_y: float = y1 + h - 44.0
			# L-brackets
			draw_rect(Rect2(ac_x + 3.0, ac_y + 20.0, 4.0, 8.0), Color("#475569"))
			draw_rect(Rect2(ac_x + 27.0, ac_y + 20.0, 4.0, 8.0), Color("#475569"))
			# Insulated copper pipe
			draw_line(Vector2(ac_x + 34.0, ac_y + 12.0), Vector2(ac_x + 40.0, ac_y + 12.0), Color("#D97706"), 2.5)
			draw_line(Vector2(ac_x + 40.0, ac_y + 12.0), Vector2(ac_x + 40.0, ac_y - 6.0), Color("#E2E8F0"), 3.0)
			# Main unit box
			draw_rect(Rect2(ac_x + 2.0, ac_y + 2.0, 34.0, 20.0), Color(0.0, 0.0, 0.0, 0.22))
			draw_rect(Rect2(ac_x, ac_y, 34.0, 20.0), Color("#E2E8F0"))
			draw_rect(Rect2(ac_x, ac_y, 34.0, 20.0), Color("#64748B"), false, 1.5)
			# Fan grille
			draw_circle(Vector2(ac_x + 11.0, ac_y + 10.0), 6.5, Color("#334155"))
			draw_circle(Vector2(ac_x + 11.0, ac_y + 10.0), 2.0, Color("#94A3B8"))
			draw_line(Vector2(ac_x + 5.0, ac_y + 10.0), Vector2(ac_x + 17.0, ac_y + 10.0), Color("#64748B"), 1.2)
			draw_line(Vector2(ac_x + 11.0, ac_y + 4.0), Vector2(ac_x + 11.0, ac_y + 16.0), Color("#64748B"), 1.2)

		# Apartment Entrance Door + Canopy + Doorway Couplets (春联) at x=26.0
		var door_x: float = 26.0 * ts
		draw_rect(Rect2(door_x - 24.0, face_y + 34.0, 48.0, face_h - 34.0), Color("#7C4A27"))
		draw_rect(Rect2(door_x - 24.0, face_y + 34.0, 48.0, face_h - 34.0), Color("#3D2B1F"), false, 3.0)
		draw_circle(Vector2(door_x + 14.0, face_y + 84.0), 3.0, Color("#F5CE53"))

		# Chunlian (春联) Red Vertical Scrolls & Horizontal Banner
		draw_rect(Rect2(door_x - 35.0, face_y + 36.0, 9.0, face_h - 46.0), Color("#DC2626"))
		draw_rect(Rect2(door_x - 35.0, face_y + 36.0, 9.0, face_h - 46.0), Color("#F59E0B"), false, 1.0)
		draw_rect(Rect2(door_x + 26.0, face_y + 36.0, 9.0, face_h - 46.0), Color("#DC2626"))
		draw_rect(Rect2(door_x + 26.0, face_y + 36.0, 9.0, face_h - 46.0), Color("#F59E0B"), false, 1.0)
		draw_rect(Rect2(door_x - 20.0, face_y + 24.0, 40.0, 8.0), Color("#DC2626"))
		draw_rect(Rect2(door_x - 20.0, face_y + 24.0, 40.0, 8.0), Color("#F59E0B"), false, 1.0)

		# Entrance Canopy
		draw_rect(Rect2(door_x - 44.0, y1 + h - 4.0, 88.0, 22.0), Color("#374151"))
		draw_rect(Rect2(door_x - 44.0, y1 + h + 15.0, 88.0, 5.0), Color("#B45309"))

		# Apartment Plaque (阳光公寓 · Sunshine Apt)
		var plaque_rect: Rect2 = Rect2(door_x - 84.0, face_y - 2.0, 168.0, 26.0)
		draw_rect(plaque_rect, Color("#1F2937"))
		draw_rect(plaque_rect, Color("#F59E0B"), false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(plaque_rect.position.x + 14.0, plaque_rect.position.y + 18.0), "阳光公寓 · Sunshine Apt", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#FEF3C7"))
