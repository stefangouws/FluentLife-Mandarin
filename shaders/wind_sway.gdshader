shader_type canvas_item;
// Gentle Night-in-the-Woods wind sway for foliage, lanterns, and hanging signs.

uniform float speed : hint_range(0.2, 5.0) = 1.6;
uniform float strength : hint_range(0.0, 20.0) = 5.5;

void vertex() {
	float sway_mask = 1.0 - UV.y;
	VERTEX.x += sin(TIME * speed + VERTEX.y * 0.02) * strength * sway_mask;
}
