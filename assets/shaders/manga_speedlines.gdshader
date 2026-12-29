shader_type canvas_item;

// Zero-texture procedural manga radial speed-lines & subtle halftone corner burst.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 line_color : source_color = vec4(0.957, 0.937, 0.902, 1.0);
uniform float time_offset = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	if (intensity <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV - vec2(0.5, 0.5);
		p.x *= 1.7777; // Match 16:9 aspect ratio so lines radiate evenly
		float dist = length(p);
		float angle = atan(p.y, p.x);

		// Sharp angular wedges radiating from screen center
		float t_step = floor((TIME + time_offset) * 18.0);
		float sector = floor((angle + 3.14159265) * 28.0);
		float rnd = hash11(sector + t_step * 7.13);
		float wave = abs(fract((angle + 3.14159265) * 28.0) - 0.5);
		float spike = smoothstep(0.32, 0.04, wave) * step(0.52, rnd);

		// Keep screen center clear so fighters stay 100% readable!
		float radial_mask = smoothstep(0.28 + rnd * 0.18, 0.78, dist);
		float alpha = spike * radial_mask * intensity * 0.85;

		// Subtle crisp dark outer vignette edge for dramatic contrast
		float vig = smoothstep(0.58, 1.08, dist) * intensity * 0.34;
		vec3 col = mix(vec3(0.03, 0.03, 0.05), line_color.rgb, clamp(alpha * 2.2, 0.0, 1.0));
		COLOR = vec4(col, clamp(alpha + vig, 0.0, 0.92));
	}
}
