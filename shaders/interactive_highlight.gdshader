shader_type canvas_item;
// Reusable warm golden-amber breathing outer rim glow for InteractiveHighlight.

uniform float highlight_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(0.98, 0.78, 0.32, 0.92);
uniform float outline_px : hint_range(1.0, 8.0) = 3.2;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (highlight_strength <= 0.01) {
		COLOR = base * COLOR;
	} else {
		float pulse = 0.72 + 0.28 * sin(TIME * 4.2);
		vec2 px = TEXTURE_PIXEL_SIZE * outline_px;
		float a_nbr = 0.0;
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(px.x, px.y) * 0.75).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(-px.x, px.y) * 0.75).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(px.x, -px.y) * 0.75).a);
		a_nbr = max(a_nbr, texture(TEXTURE, UV + vec2(-px.x, -px.y) * 0.75).a);
		float rim = clamp(a_nbr - base.a, 0.0, 1.0);
		vec4 lit = base * COLOR;
		lit.rgb += glow_color.rgb * (0.12 * highlight_strength * pulse) * base.a;
		vec4 col_out = mix(lit, vec4(glow_color.rgb, rim * glow_color.a * highlight_strength * pulse), rim * (1.0 - base.a));
		col_out.a = max(lit.a, rim * glow_color.a * highlight_strength * pulse);
		COLOR = col_out;
	}
}
