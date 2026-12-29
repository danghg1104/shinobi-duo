shader_type canvas_item;

// Lightweight arena rim-light, hit-flash, awakening edge aura, and bind tint for Intel UHD 605.
uniform vec4 rim_color : source_color = vec4(1.0, 0.84, 0.50, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.48;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 aura_color : source_color = vec4(1.0, 0.78, 0.18, 1.0);
uniform float aura_amount : hint_range(0.0, 1.0) = 0.0;
uniform float bind_amount : hint_range(0.0, 1.0) = 0.0;
uniform float outline_px : hint_range(0.5, 4.0) = 2.0;

varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float a = tex.a;
	vec3 rgb = tex.rgb * v_mod.rgb;

	vec2 step_uv = TEXTURE_PIXEL_SIZE * outline_px;
	float a_l = texture(TEXTURE, UV + vec2(-step_uv.x, 0.0)).a;
	float a_r = texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).a;
	float a_u = texture(TEXTURE, UV + vec2(0.0, -step_uv.y)).a;
	float a_d = texture(TEXTURE, UV + vec2(0.0, step_uv.y)).a;
	float neighbor_max = max(max(a_l, a_r), max(a_u, a_d));
	float neighbor_min = min(min(a_l, a_r), min(a_u, a_d));

	// Crisp inner rim light biased slightly toward top lighting matching the arena
	float inner_edge = a * (1.0 - neighbor_min);
	float top_bias = clamp(1.0 - UV.y * 0.55, 0.35, 1.0);
	rgb = mix(rgb, rim_color.rgb, inner_edge * rim_strength * top_bias);

	// Emerald tint when trapped by wood bind
	rgb = mix(rgb, vec3(0.45, 0.96, 0.42), bind_amount * 0.36);

	// Sharp anime white hit-flash
	rgb = mix(rgb, vec3(1.0, 0.97, 0.92), flash_amount * 0.90);

	// Awakening pulsing outer silhouette halo
	float out_alpha = a;
	if (aura_amount > 0.01 && a < 0.15 && neighbor_max > 0.2) {
		float pulse = 0.72 + 0.28 * sin(TIME * 14.0);
		rgb = aura_color.rgb * 1.25;
		out_alpha = aura_amount * pulse * 0.88;
	}

	COLOR = vec4(rgb, out_alpha * v_mod.a);
}
