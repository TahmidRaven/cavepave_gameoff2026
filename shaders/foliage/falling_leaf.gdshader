shader_type canvas_item;
render_mode unshaded;

uniform float animation_time = 0.0;
uniform float shimmer_strength : hint_range(0.0, 0.3) = 0.14;
uniform vec4 sunlight : source_color = vec4(1.0, 0.88, 0.63, 1.0);

varying vec4 leaf_tint;

void vertex() {
	leaf_tint = COLOR;
}

void fragment() {
	vec4 leaf = texture(TEXTURE, UV);
	// A narrow moving highlight, not an emissive glow, preserves the artist's colors.
	float glint = pow(max(0.0, sin(UV.x * 5.0 + UV.y * 3.0 - animation_time * 1.6)), 8.0);
	float fold = sin(UV.x * 3.14159265);
	vec3 light = mix(vec3(1.0 - shimmer_strength * 0.4), sunlight.rgb * 1.2,
		glint * shimmer_strength + fold * shimmer_strength * 0.2);
	COLOR = vec4(leaf.rgb * light, leaf.a) * leaf_tint;
}
