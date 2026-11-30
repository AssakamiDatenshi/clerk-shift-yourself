shader_type canvas_item;
// The Shark's glow (scripts/shark_trail.gd): a one-pixel neon outline round the hero's sprite,
// hard-edged like the rest of the pixel art, and a faint pink sheen on the sprite itself.

uniform float amount = 1.0;
const vec4 NEON = vec4(1.0, 0.16, 0.48, 1.0);

void fragment() {
	vec4 here = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float around = texture(TEXTURE, UV + vec2(px.x, 0.0)).a + texture(TEXTURE, UV - vec2(px.x, 0.0)).a
		+ texture(TEXTURE, UV + vec2(0.0, px.y)).a + texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	if (here.a < 0.5 && around > 0.5) {
		COLOR = vec4(NEON.rgb, 0.85 * amount);
	} else {
		COLOR = vec4(mix(here.rgb, NEON.rgb, 0.08 * amount), here.a);
	}
}
