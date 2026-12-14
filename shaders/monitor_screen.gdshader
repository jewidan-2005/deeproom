shader_type spatial;
render_mode unshaded, cull_disabled;
// Monitor screens in the camera room: shows a live camera feed, with
// scanlines and an adjustable amount of static ("SIGNAL LOST").

uniform sampler2D feed : source_color, filter_linear;
uniform float static_amt : hint_range(0.0, 1.0) = 0.0;
uniform float has_feed = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(feed, UV).rgb * has_feed;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.5, 1.0, 0.7) * l * 1.6, 0.45);
	float n = hash(floor(UV * vec2(160.0, 90.0)) + floor(TIME * 20.0));
	c = mix(c, vec3(n * 0.7), static_amt);
	c *= 0.82 + 0.18 * sin(UV.y * 420.0);
	ALBEDO = c * 1.3;
}
