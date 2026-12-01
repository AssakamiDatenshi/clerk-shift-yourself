shader_type canvas_item;
// A floor covering, quieter: its pattern pulled towards the mean colour of the tile, so that
// walls, people and things stand out against it. "shade" moves the whole floor in brightness.

uniform vec4 mean : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float calm : hint_range(0.0, 1.0) = 0.5;
uniform float shade = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, mean.rgb, calm) * shade;
	COLOR = c;
}
