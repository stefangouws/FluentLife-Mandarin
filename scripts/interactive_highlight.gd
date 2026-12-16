extends RefCounted
## Reusable InteractiveHighlight component for Fluent Life.
## Applies a warm golden-amber breathing outer rim glow to any Sprite2D prop
## or Skeleton2D character rig when the player walks within interaction range.

const HIGHLIGHT_SHADER: Shader = preload("res://shaders/interactive_highlight.gdshader")
const DEFAULT_GLOW_COLOR: Color = Color(0.98, 0.78, 0.32, 0.94)


static func create_material(outline_px: float = 3.2, glow_col: Color = DEFAULT_GLOW_COLOR) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = HIGHLIGHT_SHADER
	mat.set_shader_parameter("highlight_strength", 0.0)
	mat.set_shader_parameter("glow_color", glow_col)
	mat.set_shader_parameter("outline_px", outline_px)
	return mat


static func attach_to_sprite(sp: Sprite2D, outline_px: float = 3.2, glow_col: Color = DEFAULT_GLOW_COLOR) -> ShaderMaterial:
	if sp == null:
		return null
	if sp.material is ShaderMaterial and (sp.material as ShaderMaterial).shader == HIGHLIGHT_SHADER:
		return sp.material as ShaderMaterial
	var mat: ShaderMaterial = create_material(outline_px, glow_col)
	sp.material = mat
	return mat


static func attach_to_hierarchy(root: Node, outline_px: float = 4.2, glow_col: Color = DEFAULT_GLOW_COLOR) -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	if root == null:
		return mats
	for ch: Node in root.get_children():
		if ch is Sprite2D:
			var sp: Sprite2D = ch as Sprite2D
			# Skip ground shadow sprites
			if sp.name == "Shadow" or (sp.texture != null and sp.texture is GradientTexture2D):
				continue
			var m: ShaderMaterial = attach_to_sprite(sp, outline_px, glow_col)
			if m != null:
				mats.append(m)
		mats.append_array(attach_to_hierarchy(ch, outline_px, glow_col))
	return mats


static func set_strength(materials: Array, strength: float) -> void:
	var clamped: float = clampf(strength, 0.0, 1.0)
	for m: Variant in materials:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("highlight_strength", clamped)
