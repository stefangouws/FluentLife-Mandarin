extends RefCounted

static var _light_tex_cache: Dictionary = {}
static var _surface_tex_cache: Dictionary = {}
static var _ao_tex_cache: ImageTexture = null


static func get_radial_light_texture(size_px: int = 256, falloff: float = 1.8) -> ImageTexture:
	var key: String = "%d_%.2f" % [size_px, falloff]
	if _light_tex_cache.has(key):
		return _light_tex_cache[key]

	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var half: float = float(size_px) * 0.5
	for y: int in range(size_px):
		for x: int in range(size_px):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var dist: float = sqrt(dx * dx + dy * dy)
			var alpha: float = clampf(1.0 - dist, 0.0, 1.0)
			alpha = pow(alpha, falloff)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_light_tex_cache[key] = tex
	return tex


static func get_ao_blob_texture(size_px: int = 64) -> ImageTexture:
	if _ao_tex_cache != null:
		return _ao_tex_cache
	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var half: float = float(size_px) * 0.5
	for y: int in range(size_px):
		for x: int in range(size_px):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var dist: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(1.0 - dist, 0.0, 1.0)
			a = a * a * 0.55
			img.set_pixel(x, y, Color(0.03, 0.04, 0.08, a))
	_ao_tex_cache = ImageTexture.create_from_image(img)
	return _ao_tex_cache


static func create_canvas_texture(diffuse_img: Image, normal_img: Image, specular_img: Image, shininess: float = 0.55, spec_color: Color = Color.WHITE) -> CanvasTexture:
	var ct: CanvasTexture = CanvasTexture.new()
	ct.diffuse_texture = ImageTexture.create_from_image(diffuse_img)
	ct.normal_texture = ImageTexture.create_from_image(normal_img)
	ct.specular_texture = ImageTexture.create_from_image(specular_img)
	ct.specular_shininess = shininess
	ct.specular_color = spec_color
	return ct


static func get_bevel_normal_shader() -> Shader:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float shininess : hint_range(0.0, 1.0) = 0.45;
uniform float specular_strength : hint_range(0.0, 2.0) = 0.65;
uniform float bevel_strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 col = texture(TEXTURE, UV) * COLOR;
	COLOR = col;
	// Subtle procedural 2.5D bevel normal from UV edges
	vec2 centered = UV * 2.0 - 1.0;
	vec3 n = normalize(vec3(-centered.x * bevel_strength, -centered.y * bevel_strength, 1.0));
	NORMAL = n;
}
"""
	return shader


static func get_surface_canvas_texture(surface_kind: String) -> CanvasTexture:
	if _surface_tex_cache.has(surface_kind):
		return _surface_tex_cache[surface_kind]

	var sz: int = 32
	var diff: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var norm: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var spec: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	var shininess: float = 0.4
	var spec_val: float = 0.35

	match surface_kind:
		"glossy_metal", "glass", "ceramic":
			shininess = 0.85
			spec_val = 0.90
		"wood":
			shininess = 0.45
			spec_val = 0.42
		"fabric", "foliage", "matte":
			shininess = 0.15
			spec_val = 0.10

	for y: int in range(sz):
		for x: int in range(sz):
			var nx: float = 0.5
			var ny: float = 0.5
			var nz: float = 1.0
			var sv: float = spec_val

			if surface_kind == "wood":
				var grain: float = sin(float(y) * 0.6 + sin(float(x) * 0.2) * 1.5) * 0.08
				ny = 0.5 + grain
			elif surface_kind == "glass":
				var sheen: float = 1.0 if ((x + y) % 16 < 3) else 0.75
				sv = spec_val * sheen
				nx = 0.45
				ny = 0.42
			elif surface_kind == "glossy_metal":
				nx = 0.5 + (float(x) / float(sz) - 0.5) * 0.18
				ny = 0.5 + (float(y) / float(sz) - 0.5) * 0.18

			diff.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0))
			norm.set_pixel(x, y, Color(nx, ny, nz, 1.0))
			spec.set_pixel(x, y, Color(sv, sv, sv, 1.0))

	var ct: CanvasTexture = create_canvas_texture(diff, norm, spec, shininess)
	_surface_tex_cache[surface_kind] = ct
	return ct
