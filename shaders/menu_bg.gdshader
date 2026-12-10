shader_type canvas_item;
// Dark CRT-monitor background for the main menu: noise, scanlines,
// a rolling bar and vignette.

uniform vec4 tint : source_color = vec4(0.05, 0.16, 0.10, 1.0);
uniform float seed = 0.0;
uniform float intensity = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float n = hash(floor(uv * vec2(320.0, 180.0)) + floor(t * 12.0));
	float scan = 0.5 + 0.5 * sin(uv.y * 700.0 + t * 4.0);
	float vign = smoothstep(0.95, 0.2, length(uv - 0.5));
	float bar = smoothstep(0.0, 0.06, abs(fract(uv.y * 0.6 - t * 0.07) - 0.5));
	vec3 col = tint.rgb * (0.35 + 0.3 * n) * (0.82 + 0.18 * scan) * vign;
	col *= mix(1.6, 1.0, bar);
	float flick = 0.94 + 0.06 * sin(t * 37.0) * sin(t * 3.1);
	COLOR = vec4(col * flick * intensity, 1.0);
}
