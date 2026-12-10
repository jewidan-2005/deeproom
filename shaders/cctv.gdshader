shader_type canvas_item;
// Security-camera post effect for the Operator view: slight lens bulge,
// green phosphor tint, scanlines, grain and vignette.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	vec2 uv = 0.5 + c * (1.0 - 0.06 * dot(c, c));
	vec3 col = texture(screen_tex, uv).rgb;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	vec3 phosphor = vec3(0.45, 1.0, 0.65) * l * 1.5;
	col = mix(col * vec3(0.95, 1.1, 1.0), phosphor, 0.15);
	float n = hash(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 24.0));
	float scan = 0.86 + 0.14 * sin(FRAGCOORD.y * 1.6);
	float vign = smoothstep(1.0, 0.45, length(c));
	COLOR = vec4((col + (n - 0.5) * 0.08) * scan * vign, 1.0);
}
