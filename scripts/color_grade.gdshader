shader_type canvas_item;
// Floor colour grading: dull grey basement -> saturated roof (works for PNG sprites too).
// "shark" (0..1, scripts/mask.gd): the world through black shades - richer colours, a dark
// vignette in the corners and, with "bright" (the player's "Bright effects"), harder contrast
// and a hot pink neon edge round the floor. The interface is on a layer above and stays as is.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
uniform float shark = 0.0;
uniform float bright = 1.0;

const vec3 NEON = vec3(1.0, 0.16, 0.48);
const vec3 VIOLET = vec3(0.32, 0.12, 0.62);

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	float sat = mix(saturation, max(saturation, 1.0) * mix(1.25, 1.5, bright), shark);
	float lift = mix(brightness, brightness * 1.05, shark);
	color = mix(vec3(grey), color, sat) * lift;
	color = mix(color, (color - 0.5) * 1.18 + 0.5, shark * bright);
	// stepped, never smooth: whole bands of pixels, as the rest of the game
	vec2 off = abs(UV - 0.5) * 2.0;
	float corner = floor(clamp((length(off) - 0.85) / 0.55, 0.0, 1.0) * 4.0) / 4.0;
	color = mix(color, color * 0.45 + VIOLET * 0.12, corner * 0.7 * shark);
	float edge = max(off.x, off.y);
	float glow = floor(clamp((edge - 0.88) / 0.12, 0.0, 1.0) * 4.0) / 4.0;
	color = mix(color, NEON, glow * 0.5 * shark * bright);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
