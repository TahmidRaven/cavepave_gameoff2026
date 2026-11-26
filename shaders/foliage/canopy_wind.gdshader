shader_type canvas_item;
render_mode unshaded;

// Driven by the room's clock, not TIME: menu/offscreen pauses really freeze wind.
uniform float animation_time = 0.0;
uniform float phase = 0.0;
uniform float wind_pixels : hint_range(0.0, 6.0, 0.1) = 2.2;
uniform float canopy_bottom : hint_range(0.2, 0.8) = 0.5;
uniform float dapple_strength : hint_range(0.0, 0.2) = 0.065;
uniform vec4 sunlight : source_color = vec4(1.0, 0.84, 0.57, 1.0);

varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	float canopy = 1.0 - smoothstep(canopy_bottom - 0.16, canopy_bottom, UV.y);
	float gust = 0.7 + 0.3 * sin(animation_time * 0.43 + phase);
	float sway = sin(animation_time * 1.15 + phase + UV.y * 5.0);
	float rustle = sin(animation_time * 2.7 + UV.y * 23.0 + phase) * 0.18;
	vec2 sample_uv = UV;
	sample_uv.x += (sway + rustle) * wind_pixels * TEXTURE_PIXEL_SIZE.x * canopy * gust;
	sample_uv.y += sin(animation_time * 1.4 + UV.x * 12.0 + phase)
		* 0.35 * TEXTURE_PIXEL_SIZE.y * canopy;
	vec4 leaf = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0)));
	float flecks = sin(UV.x * 29.0 + sin(UV.y * 17.0 + phase) * 1.7 + animation_time * 0.45)
		* sin(UV.y * 21.0 - animation_time * 0.3 + phase);
	float light = canopy * dapple_strength;
	leaf.rgb *= 1.0 + flecks * light;
	leaf.rgb = mix(leaf.rgb, leaf.rgb * sunlight.rgb * 1.12,
		max(flecks, 0.0) * light);
	COLOR = leaf * sprite_tint;
}
