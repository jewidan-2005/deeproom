shader_type canvas_item;
// Security-camera "recorded footage" look for the 3D cutscenes:
// lens bulge, green phosphor tint, scanlines, grain, vignette,
// plus controllable tearing (glitch) and full static (signal loss).

uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float static_amt : hint_range(0.0, 1.0) = 0.0;
uniform float tint_mix : hint_range(0.0, 1.0) = 0.3;
uniform float brightness = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 c = UV - 0.5;
	vec2 uv = 0.5 + c * (1.0 - 0.05 * dot(c, c));
	float band = floor(uv.y * 90.0);
	float tear = (hash(vec2(band, floor(TIME * 30.0))) - 0.5) * 0.07 * glitch;
	uv.x += tear;
	vec3 col = texture(TEXTURE, uv).rgb;
	col.r = texture(TEXTURE, uv + vec2(0.005 * glitch, 0.0)).r;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(0.55, 1.0, 0.7) * l * 1.4, tint_mix);
	float n = hash(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 24.0));
	col += (n - 0.5) * 0.07;
	col = mix(col, vec3(n * 0.8), static_amt);
	float scan = 0.88 + 0.12 * sin(FRAGCOORD.y * 1.6);
	float vign = smoothstep(0.95, 0.35, length(c));
	COLOR = vec4(col * scan * vign * brightness, 1.0);
}
