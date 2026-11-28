shader_type canvas_item;
render_mode unshaded;

// Open water: directional rolling wave bands and a pale sandy-edge wash.
uniform float animation_time = 0.0;
uniform float wave_strength : hint_range(0.0, 1.0) = 0.38;
uniform float foam_strength : hint_range(0.0, 1.0) = 0.65;
uniform vec4 foam_color : source_color = vec4(0.76, 0.9, 0.85, 1.0);
uniform sampler2D terrain_atlas : filter_nearest, repeat_disable;
varying vec2 world_position;
varying vec4 tile_tint;

float sand(vec3 c) {
	return step(c.b * 1.25, c.r) * step(0.25, c.g);
}

float coast(vec2 uv, vec2 texel, float radius) {
	return max(max(sand(texture(terrain_atlas, uv + vec2(texel.x * radius, 0.0)).rgb),
		sand(texture(terrain_atlas, uv - vec2(texel.x * radius, 0.0)).rgb)),
		max(sand(texture(terrain_atlas, uv + vec2(0.0, texel.y * radius)).rgb),
		sand(texture(terrain_atlas, uv - vec2(0.0, texel.y * radius)).rgb)));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tile_tint = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec3 surface = original.rgb;
	bool water = original.b > original.r * 1.15 && original.g > original.r * 1.05 && original.b > 0.16;
	if (water) {
		vec2 p = floor(world_position / 2.0) * 2.0;
		float phase = p.y * 0.095 + p.x * 0.022 - animation_time * 1.55;
		float wave = sin(phase + sin(p.x * 0.019 - animation_time * 0.24) * 0.6);
		float crest = smoothstep(0.84, 0.99, wave);
		surface *= 1.0 + wave * wave_strength * 0.12;
		surface = mix(surface, vec3(0.46, 0.76, 0.8), crest * wave_strength * 0.3);
		float lip = coast(UV, TEXTURE_PIXEL_SIZE, 1.5);
		float wash = coast(UV, TEXTURE_PIXEL_SIZE, 4.0);
		float backwash = coast(UV, TEXTURE_PIXEL_SIZE, 7.0);
		float surge = 0.5 + 0.5 * sin(animation_time * 1.3 + p.x * 0.035 + p.y * 0.041);
		float foam = lip * 0.5 + max(0.0, wash - lip) * surge * 0.3 + max(0.0, backwash - wash) * crest * 0.18;
		surface = mix(surface, foam_color.rgb, foam * foam_strength);
	}
	COLOR = vec4(surface, original.a) * tile_tint;
}
