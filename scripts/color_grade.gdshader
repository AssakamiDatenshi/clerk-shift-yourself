shader_type canvas_item;
// Floor colour grading: dull grey basement -> saturated roof (works for PNG sprites too).

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float saturation = 1.0;
uniform float brightness = 1.0;

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(vec3(grey), color, saturation) * brightness, 1.0);
}
