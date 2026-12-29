shader_type canvas_item;

// Subtle ambient life shader for all 6 arena backgrounds (gl_compatibility safe).
// 0=valley, 1=chunin, 2=torii, 3=tokyo_neon, 4=crimson_snow, 5=sky_temple.
uniform int arena_mode = 0;

varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	if (arena_mode == 0) {
		float water_mask = smoothstep(0.22, 0.04, abs(uv.x - 0.50)) * smoothstep(0.18, 0.65, uv.y) * smoothstep(0.96, 0.72, uv.y);
		uv.x += sin(uv.y * 42.0 - t * 4.2) * 0.0022 * water_mask;
	} else if (arena_mode == 2) {
		float heat_mask = smoothstep(0.35, 0.92, uv.y);
		uv.x += sin(uv.y * 34.0 - t * 3.1) * 0.0018 * heat_mask;
	} else if (arena_mode == 3) {
		// Subtle wet asphalt neon ripple across the bottom deck
		float puddle_mask = smoothstep(0.76, 0.92, uv.y);
		uv.x += sin(uv.y * 65.0 - t * 5.2) * 0.0016 * puddle_mask;
	}

	vec4 tex = texture(TEXTURE, clamp(uv, vec2(0.001), vec2(0.999)));
	vec3 rgb = tex.rgb;

	if (arena_mode == 0) {
		float mist = smoothstep(0.32, 0.0, abs(uv.x - 0.50)) * smoothstep(0.88, 0.62, uv.y) * smoothstep(0.45, 0.68, uv.y);
		float shimmer = 0.5 + 0.5 * sin(t * 2.4 + uv.x * 18.0);
		rgb += vec3(0.06, 0.12, 0.14) * mist * shimmer;
	} else if (arena_mode == 1) {
		float beam = smoothstep(0.28, 0.0, abs(fract((uv.x + uv.y * 0.35) * 1.4 + t * 0.015) - 0.5));
		rgb += vec3(0.055, 0.048, 0.028) * beam * (1.0 - uv.y * 0.65);
	} else if (arena_mode == 2) {
		float glow = smoothstep(0.28, 0.98, uv.y) * (0.65 + 0.35 * sin(t * 3.2 + uv.x * 9.0));
		rgb += vec3(0.09, 0.025, 0.008) * glow;
	} else if (arena_mode == 3) {
		// Alternating cyan / vermilion neon breath reflecting off clouds & wet concrete
		float p_cyan = 0.5 + 0.5 * sin(t * 1.8 + uv.x * 6.0);
		float p_red = 0.5 + 0.5 * sin(t * 1.4 - uv.x * 5.0 + 1.2);
		float band = smoothstep(0.18, 0.85, uv.y);
		rgb += vec3(0.01, 0.05, 0.07) * p_cyan * band + vec3(0.06, 0.01, 0.018) * p_red * (1.0 - uv.y * 0.35);
	} else if (arena_mode == 4) {
		// Breathing blood-moon aura centered in the upper night sky
		float moon = smoothstep(0.42, 0.04, length((uv - vec2(0.50, 0.30)) * vec2(1.78, 1.0)));
		float pulse = 0.72 + 0.28 * sin(t * 1.5);
		rgb += vec3(0.10, 0.012, 0.018) * moon * pulse;
	} else if (arena_mode == 5) {
		// Drifting golden celestial sunbeams descending from upper center
		float ray = smoothstep(0.24, 0.0, abs(fract((uv.x - uv.y * 0.28) * 1.9 + t * 0.012) - 0.5));
		rgb += vec3(0.07, 0.055, 0.02) * ray * (1.0 - uv.y * 0.55);
	}

	COLOR = vec4(rgb * v_mod.rgb, tex.a * v_mod.a);
}
