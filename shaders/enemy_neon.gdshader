shader_type spatial;
// Enemy overlay: the type's neon fill, a rim light in the level's trim, and
// scan bands that appear and speed up on deeper levels (tier 0–4).
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(0.1, 0.9, 1.0, 1.0);
uniform float glow = 1.0;
uniform float tier = 0.0;

varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float scan = smoothstep(0.9, 1.0, sin(world_y * 9.0 - TIME * (2.0 + tier)));
	ALBEDO = tint.rgb * 0.25 * glow
		+ rim_color.rgb * fres * (0.7 + 0.3 * tier) * max(glow, 1.0)
		+ rim_color.rgb * scan * 0.15 * tier;
}
