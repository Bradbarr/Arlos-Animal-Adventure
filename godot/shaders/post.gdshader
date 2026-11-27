shader_type canvas_item;
// Gentle colour grading, a soft sun glow, a vignette, and at night a warm lantern glow
// around the ranger while the rest of the scene turns cool blue.
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform vec3 tint = vec3(1.0);
uniform float sat = 1.12;
uniform float contrast = 1.06;
uniform float vignette = 0.32;
uniform vec2 sun = vec2(0.76, 0.17);
uniform vec4 sun_col = vec4(1.0, 0.92, 0.65, 0.16);
uniform float night = 0.0;
uniform vec2 lamp = vec2(0.5, 0.65);
uniform float aspect = 1.7778;

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, sat);
	c = (c - 0.5) * contrast + 0.5;
	c *= tint;
	vec2 d = SCREEN_UV - sun; d.x *= aspect;
	c += sun_col.rgb * sun_col.a * exp(-dot(d, d) * 5.0);
	vec2 q = SCREEN_UV - lamp; q.x *= aspect;
	float lamp_l = exp(-dot(q, q) * 9.0);
	c = mix(c, c * vec3(0.5, 0.6, 0.9), night * (1.0 - lamp_l));
	c += night * lamp_l * vec3(0.14, 0.09, 0.03);
	vec2 v = SCREEN_UV - 0.5; v.x *= aspect * 0.62;
	c *= 1.0 - vignette * smoothstep(0.32, 0.95, length(v));
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
