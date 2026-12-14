shader_type canvas_item;
// Transparent overlay for the 3D menu backdrop: dark band on the left so the
// buttons stay readable, plus vignette, scanlines and fine grain.

uniform float left_dark = 0.82;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float side = smoothstep(0.72, 0.05, uv.x) * left_dark;
	float vign = smoothstep(0.35, 0.95, length(uv - 0.5));
	float scan = 0.5 + 0.5 * sin(FRAGCOORD.y * 1.4);
	float grain = hash(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 20.0));
	float a = clamp(side + vign * 0.85 + scan * 0.07 + (grain - 0.5) * 0.06, 0.0, 0.95);
	COLOR = vec4(0.0, 0.015, 0.008, a);
}
