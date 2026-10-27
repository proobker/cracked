// Sharpens the 3D view after it is upscaled from a lower render scale, for
// renderers without FSR (Mobile). Contrast-adaptive, after AMD's CAS: flat
// areas and hard edges get less, so it sharpens without halos or noise.
shader_type canvas_item;

uniform sampler2D screen: hint_screen_texture, filter_linear;
// 0 = gentle, 1 = strongest.
uniform float sharpness: hint_range(0.0, 1.0) = 0.7;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec3 n = texture(screen, SCREEN_UV + vec2(0.0, -px.y)).rgb;
	vec3 s = texture(screen, SCREEN_UV + vec2(0.0, px.y)).rgb;
	vec3 e = texture(screen, SCREEN_UV + vec2(px.x, 0.0)).rgb;
	vec3 w = texture(screen, SCREEN_UV + vec2(-px.x, 0.0)).rgb;
	vec3 lo = min(c, min(min(n, s), min(e, w)));
	vec3 hi = max(c, max(max(n, s), max(e, w)));
	// How much room there is to sharpen before clipping, per channel.
	vec3 amount = sqrt(clamp(min(lo, 1.0 - hi) / max(hi, vec3(1e-4)), 0.0, 1.0));
	vec3 weight = -amount * mix(0.125, 0.2, sharpness);
	COLOR = vec4((c + (n + s + e + w) * weight) / (1.0 + 4.0 * weight), 1.0);
}
