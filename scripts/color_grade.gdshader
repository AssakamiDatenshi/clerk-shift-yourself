shader_type canvas_item;
// Floor colour grading: dull grey basement -> saturated roof (works for PNG sprites too).
// "shark" (0..1, scripts/mask.gd): the world through black shades - richer colours, harder
// contrast and a hot pink neon edge round the floor.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
uniform float shark = 0.0;

const vec3 NEON = vec3(1.0, 0.16, 0.48);

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	float sat = mix(saturation, max(saturation, 1.0) * 1.45, shark);
	float bright = mix(brightness, brightness * 1.06, shark);
	color = mix(vec3(grey), color, sat) * bright;
	color = mix(color, (color - 0.5) * 1.15 + 0.5, shark);
	// stepped neon frame: whole pixels, no soft gradient across the floor
	vec2 off = abs(UV - 0.5) * 2.0;
	float edge = max(off.x, off.y);
	float glow = floor(clamp((edge - 0.86) / 0.14, 0.0, 1.0) * 4.0) / 4.0;
	color = mix(color, NEON, glow * 0.55 * shark);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
