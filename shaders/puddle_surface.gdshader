shader_type canvas_item;
render_mode unshaded;

// Still cavern pools: a soft inner meniscus and occasional slow circular rings.
// Only existing purple pixels change; painted boundaries stay exactly put.
uniform float animation_time = 0.0;
uniform float edge_strength : hint_range(0.0, 1.0) = 0.65;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.32;
uniform vec4 rim_color : source_color = vec4(0.31, 0.16, 0.42, 1.0);
uniform sampler2D terrain_atlas : filter_nearest, repeat_disable;
uniform sampler2D puddle_mask : filter_linear, repeat_disable;
uniform vec2 mask_origin = vec2(0.0);
uniform vec2 mask_extent = vec2(1.0);
uniform bool use_world_mask = false;
uniform vec2 player_position = vec2(0.0);
uniform float player_contact : hint_range(0.0, 1.0) = 0.0;
varying vec2 world_position;
varying vec4 tile_tint;

float purple(vec3 c) {
	return float(c.b > c.r * 1.3 && c.b > c.g * 1.3 && c.b > 0.07843);
}

float pool_sample(vec2 uv, vec2 offset, vec2 texel) {
	// Atlas neighbours are not world neighbours. Never create a false rim by
	// sampling a different atlas tile when the pool crosses a tile boundary.
	vec2 local = mod(uv / texel, vec2(50.0)) + offset;
	if (local.x < 0.0 || local.y < 0.0 || local.x >= 50.0 || local.y >= 50.0) {
		return 1.0;
	}
	return purple(texture(terrain_atlas, uv + offset * texel).rgb);
}

float inner_edge(vec2 uv, float radius, vec2 texel) {
	return 1.0 - min(min(pool_sample(uv, vec2(radius, 0.0), texel),
		pool_sample(uv, vec2(-radius, 0.0), texel)),
		min(pool_sample(uv, vec2(0.0, radius), texel),
		pool_sample(uv, vec2(0.0, -radius), texel)));
}

float world_edge(vec2 point, float radius) {
	vec2 uv = (point - mask_origin) / mask_extent;
	vec2 offset = vec2(radius) / mask_extent;
	return 1.0 - min(min(texture(puddle_mask, uv + vec2(offset.x, 0.0)).r,
		texture(puddle_mask, uv - vec2(offset.x, 0.0)).r),
		min(texture(puddle_mask, uv + vec2(0.0, offset.y)).r,
		texture(puddle_mask, uv - vec2(0.0, offset.y)).r));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tile_tint = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec3 surface = original.rgb;
	if (purple(original.rgb) > 0.5) {
		float edge = inner_edge(UV, 1.5, TEXTURE_PIXEL_SIZE);
		float shoulder = inner_edge(UV, 4.0, TEXTURE_PIXEL_SIZE);
		if (use_world_mask) {
			edge = world_edge(world_position, 1.5);
			shoulder = world_edge(world_position, 4.0);
		}
		float breathing = 0.88 + 0.12 * sin(animation_time * 0.65 + world_position.x * 0.023);
		// A dark submerged shoulder softens into a thin mauve meniscus, not foam.
		surface *= 1.0 - shoulder * edge_strength * 0.18;
		surface = mix(surface, rim_color.rgb, edge * edge_strength * breathing * 0.6);
		surface = mix(surface, rim_color.rgb * 0.6, max(0.0, shoulder - edge) * edge_strength * 0.16);
		vec2 p = floor(world_position / 2.0) * 2.0;
		vec2 patch = floor(p / 190.0);
		float seed = fract(sin(dot(patch, vec2(127.1, 311.7))) * 43758.5453);
		vec2 center = (patch + vec2(0.3 + seed * 0.4, 0.65 - seed * 0.3)) * 190.0;
		float age = mod(animation_time * 9.0 + seed * 95.0, 110.0);
		float distance = length(p - center);
		float ring = (1.0 - smoothstep(0.8, 2.0, abs(distance - age))) * (1.0 - age / 110.0);
		surface += vec3(0.13, 0.065, 0.18) * ring * ripple_strength * (1.0 - shoulder * 0.7);
		// Shallow water reacts at Arthur's feet, never over dry rock or his art.
		// Pixel-quantized, flattened rings read as a small ground-plane wake.
		vec2 contact_offset = (p - player_position) * vec2(1.0, 1.65);
		float contact_distance = length(contact_offset);
		float wake = 0.0;
		for (int i = 0; i < 2; i++) {
			float radius = mod(animation_time * 32.0 + float(i) * 23.0, 46.0);
			wake += (1.0 - smoothstep(1.0, 3.0, abs(contact_distance - radius)))
				* (1.0 - radius / 46.0);
		}
		float foot_ring = (1.0 - smoothstep(1.0, 3.0, abs(contact_distance - 10.0))) * 0.3;
		surface += vec3(0.3, 0.17, 0.4) * (wake + foot_ring) * player_contact;
	}
	COLOR = vec4(surface, original.a) * tile_tint;
}
