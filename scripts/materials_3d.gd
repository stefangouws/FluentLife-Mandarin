extends RefCounted

static var _mat_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}


static func get_material(mat_id: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = "%s_%s" % [mat_id, tint.to_html()]
	if _mat_cache.has(key):
		return _mat_cache[key]

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	match mat_id:
		"wood_oak":
			var base: Color = Color("#B58252") if tint == Color.WHITE else tint
			mat.albedo_color = base
			mat.albedo_texture = _get_wood_texture()
			mat.normal_enabled = true
			mat.normal_texture = _get_wood_normal()
			mat.normal_scale = 0.55
			mat.roughness = 0.62
		"wood_walnut":
			var base_w: Color = Color("#54351F") if tint == Color.WHITE else tint
			mat.albedo_color = base_w
			mat.albedo_texture = _get_wood_texture()
			mat.normal_enabled = true
			mat.normal_texture = _get_wood_normal()
			mat.normal_scale = 0.60
			mat.roughness = 0.64
		"plaster":
			var base_p: Color = Color("#DDD2BE") if tint == Color.WHITE else tint
			mat.albedo_color = base_p
			mat.albedo_texture = _get_plaster_texture()
			mat.normal_enabled = true
			mat.normal_texture = _get_noise_normal(64, 0.28)
			mat.roughness = 0.90
		"slate_cap":
			mat.albedo_color = Color("#475569") if tint == Color.WHITE else tint
			mat.roughness = 0.72
		"stone_plinth":
			mat.albedo_color = Color("#948E84") if tint == Color.WHITE else tint
			mat.albedo_texture = _get_brick_texture()
			mat.normal_enabled = true
			mat.normal_texture = _get_brick_normal()
			mat.normal_scale = 0.65
			mat.roughness = 0.85
		"roof_tile":
			mat.albedo_color = Color("#373D47") if tint == Color.WHITE else tint
			mat.albedo_texture = _get_roof_tile_texture()
			mat.normal_enabled = true
			mat.normal_texture = _get_roof_tile_normal()
			mat.normal_scale = 0.85
			mat.roughness = 0.52
			mat.metallic = 0.08
		"stone_tile":
			mat.albedo_color = Color("#CBBFA8") if tint == Color.WHITE else tint
			mat.albedo_texture = _get_grid_tile_texture(64, 32)
			mat.normal_enabled = true
			mat.normal_texture = _get_grid_tile_normal(64, 32)
			mat.roughness = 0.42
		"grass":
			mat.albedo_color = Color("#56964A") if tint == Color.WHITE else tint
			mat.normal_enabled = true
			mat.normal_texture = _get_noise_normal(64, 0.38)
			mat.roughness = 0.94
		"sidewalk":
			mat.albedo_color = Color("#9DA4AF") if tint == Color.WHITE else tint
			mat.albedo_texture = _get_grid_tile_texture(64, 32)
			mat.normal_enabled = true
			mat.normal_texture = _get_grid_tile_normal(64, 32)
			mat.roughness = 0.86
		"road":
			mat.albedo_color = Color("#3F444C") if tint == Color.WHITE else tint
			mat.normal_enabled = true
			mat.normal_texture = _get_noise_normal(64, 0.45)
			mat.roughness = 0.86
		"crosswalk":
			mat.albedo_color = Color.WHITE
			mat.albedo_texture = _get_crosswalk_texture()
			mat.roughness = 0.78
		"carpet":
			mat.albedo_color = Color("#B39B82") if tint == Color.WHITE else tint
			mat.normal_enabled = true
			mat.normal_texture = _get_noise_normal(64, 0.50)
			mat.roughness = 0.95
		"steel":
			mat.albedo_color = Color("#A8B4C2") if tint == Color.WHITE else tint
			mat.metallic = 0.70
			mat.roughness = 0.30
		"dark_metal":
			mat.albedo_color = Color("#2D333B") if tint == Color.WHITE else tint
			mat.metallic = 0.65
			mat.roughness = 0.38
		"brass":
			mat.albedo_color = Color("#EAB308") if tint == Color.WHITE else tint
			mat.metallic = 0.85
			mat.roughness = 0.24
		"ceramic":
			mat.albedo_color = Color("#E2E0DC") if tint == Color.WHITE else tint
			mat.roughness = 0.22
			mat.metallic = 0.05
		"fabric":
			mat.albedo_color = Color("#C2B29D") if tint == Color.WHITE else tint
			mat.normal_enabled = true
			mat.normal_texture = _get_noise_normal(64, 0.42)
			mat.roughness = 0.94
		"foliage":
			mat.albedo_color = Color("#3B873E") if tint == Color.WHITE else tint
			mat.roughness = 0.80
		"glass":
			mat.albedo_color = Color(0.72, 0.88, 0.98, 0.24)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.08
			mat.metallic = 0.12
		"lantern_glow":
			var lc: Color = Color("#DC2626") if tint == Color.WHITE else tint
			mat.albedo_color = lc
			mat.emission_enabled = true
			mat.emission = lc.lightened(0.20)
			mat.emission_energy_multiplier = 1.25
			mat.roughness = 0.45
		"warm_glow":
			mat.albedo_color = Color("#F5DFB0")
			mat.emission_enabled = true
			mat.emission = Color("#E8C87A")
			mat.emission_energy_multiplier = 0.85
		"matte":
			mat.albedo_color = tint
			mat.roughness = 0.75

	_mat_cache[key] = mat
	return mat


static func _get_wood_texture() -> ImageTexture:
	if _tex_cache.has("wood_diff"):
		return _tex_cache["wood_diff"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		var plank: int = y / 16
		var row: int = y % 16
		var shade: float = 0.96 if plank % 2 == 0 else 0.90
		if row == 0:
			shade = 0.72
		elif row == 1:
			shade = 1.04
		for x: int in range(sz):
			var grain: float = sin(float(x) * 0.18 + float(plank) * 2.1) * 0.03 + sin(float(y) * 0.9) * 0.02
			var v: float = clampf(shade + grain, 0.5, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["wood_diff"] = tex
	return tex


static func _get_wood_normal() -> ImageTexture:
	if _tex_cache.has("wood_norm"):
		return _tex_cache["wood_norm"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		var row: int = y % 16
		var ny: float = 0.25 if row == 0 else (0.72 if row == 1 else 0.5)
		for x: int in range(sz):
			img.set_pixel(x, y, Color(0.5, ny, 1.0, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["wood_norm"] = tex
	return tex


static func _get_plaster_texture() -> ImageTexture:
	if _tex_cache.has("plaster_diff"):
		return _tex_cache["plaster_diff"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		for x: int in range(sz):
			var n: float = sin(float(x) * 0.35) * cos(float(y) * 0.35) * 0.03 + 0.96
			img.set_pixel(x, y, Color(n, n, n, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["plaster_diff"] = tex
	return tex


static func _get_brick_texture() -> ImageTexture:
	if _tex_cache.has("brick_diff"):
		return _tex_cache["brick_diff"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		var row: int = y / 16
		var ly: int = y % 16
		for x: int in range(sz):
			var lx: int = (x + (16 if row % 2 == 1 else 0)) % 32
			var v: float = 0.65 if (ly <= 1 or lx <= 1) else (0.94 if ((x / 32 + row) % 2 == 0) else 0.86)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["brick_diff"] = tex
	return tex


static func _get_brick_normal() -> ImageTexture:
	if _tex_cache.has("brick_norm"):
		return _tex_cache["brick_norm"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		var row: int = y / 16
		var ly: int = y % 16
		for x: int in range(sz):
			var lx: int = (x + (16 if row % 2 == 1 else 0)) % 32
			var nx: float = 0.25 if lx <= 1 else 0.5
			var ny: float = 0.25 if ly <= 1 else 0.5
			img.set_pixel(x, y, Color(nx, ny, 1.0, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["brick_norm"] = tex
	return tex


static func _get_roof_tile_texture() -> ImageTexture:
	if _tex_cache.has("roof_diff"):
		return _tex_cache["roof_diff"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		var row: int = y % 16
		for x: int in range(sz):
			var col_wave: float = sin(float(x) * PI / 8.0) * 0.14
			var row_shade: float = -0.16 if row < 2 else 0.0
			var v: float = clampf(0.86 + col_wave + row_shade, 0.45, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["roof_diff"] = tex
	return tex


static func _get_roof_tile_normal() -> ImageTexture:
	if _tex_cache.has("roof_norm"):
		return _tex_cache["roof_norm"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		var row: int = y % 16
		for x: int in range(sz):
			var nx: float = 0.5 + cos(float(x) * PI / 8.0) * 0.35
			var ny: float = 0.22 if row < 2 else 0.55
			img.set_pixel(x, y, Color(nx, ny, 1.0, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["roof_norm"] = tex
	return tex


static func _get_grid_tile_texture(sz: int, step: int) -> ImageTexture:
	var key: String = "grid_diff_%d_%d" % [sz, step]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		for x: int in range(sz):
			var grout: bool = (x % step == 0) or (y % step == 0)
			var checker: bool = ((x / step) + (y / step)) % 2 == 0
			var v: float = 0.72 if grout else (0.98 if checker else 0.93)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func _get_grid_tile_normal(sz: int, step: int) -> ImageTexture:
	var key: String = "grid_norm_%d_%d" % [sz, step]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		for x: int in range(sz):
			var nx: float = 0.28 if (x % step == 0) else 0.5
			var ny: float = 0.28 if (y % step == 0) else 0.5
			img.set_pixel(x, y, Color(nx, ny, 1.0, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func _get_crosswalk_texture() -> ImageTexture:
	if _tex_cache.has("crosswalk_diff"):
		return _tex_cache["crosswalk_diff"]
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var asphalt: Color = Color("#3F444C")
	var stripe: Color = Color("#F1F5F9")
	for y: int in range(sz):
		var band: int = y % 16
		for x: int in range(sz):
			var c: Color = stripe if (band >= 3 and band <= 12 and x >= 8 and x <= 55) else asphalt
			img.set_pixel(x, y, c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["crosswalk_diff"] = tex
	return tex


static func _get_noise_normal(sz: int, strength: float) -> ImageTexture:
	var key: String = "noise_norm_%d_%.2f" % [sz, strength]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		for x: int in range(sz):
			var nx: float = 0.5 + sin(float(x) * 1.3 + float(y) * 0.7) * strength * 0.25
			var ny: float = 0.5 + cos(float(y) * 1.3 - float(x) * 0.7) * strength * 0.25
			img.set_pixel(x, y, Color(nx, ny, 1.0, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex
