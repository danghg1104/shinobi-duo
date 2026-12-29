shader_type canvas_item;
// Crisp anime cel-shaded VFX shader (replaces milky BLEND_MODE_ADD washout over daylight arenas!).
// - Keys smooth opaque alpha from brightness (no black boxes, no ghost fade!)
// - Applies subtle 4-tap unsharp mask so 512x384 / 360x360 sheets stay razor-sharp when scaled
// - Punches saturation & darkens outer low-luminance fringe like hand-inked anime effects

uniform float sharpness : hint_range(0.0, 1.5) = 0.65;
uniform float sat_boost : hint_range(0.8, 2.0) = 1.32;
uniform float contrast_pow : hint_range(0.6, 1.5) = 0.86;
uniform float gain : hint_range(0.8, 2.0) = 1.18;
uniform float ink_edge : hint_range(0.0, 1.0) = 0.55;
uniform float alpha_low : hint_range(0.0, 0.25) = 0.05;
uniform float alpha_high : hint_range(0.10, 0.70) = 0.30;

varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, UV);
	vec3 n = texture(TEXTURE, UV + vec2(0.0, -px.y)).rgb;
	vec3 s = texture(TEXTURE, UV + vec2(0.0, px.y)).rgb;
	vec3 e = texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb;
	vec3 w = texture(TEXTURE, UV + vec2(-px.x, 0.0)).rgb;

	// Subtle crisp unsharp mask
	vec3 blur = (n + s + e + w) * 0.25;
	vec3 rgb = clamp(c.rgb + (c.rgb - blur) * sharpness, 0.0, 1.0);

	// Always key crisp opaque alpha from peak brightness AND respect source alpha (fixes BOTH RGB & muddy RGBA black-bg sheets!)
	float raw_peak = max(rgb.r, max(rgb.g, rgb.b));
	float luma_a = smoothstep(alpha_low, alpha_high, raw_peak);
	float a = c.a * luma_a;

	// Vivid anime saturation & contrast lift
	float gray = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(vec3(gray), rgb, sat_boost);
	rgb = pow(max(rgb, vec3(0.0)), vec3(contrast_pow)) * gain;

	// Hand-inked dark fringe on outer translucent halo so bright sky NEVER washes out edges!
	float rim_mask = smoothstep(alpha_low, alpha_low + 0.10, raw_peak) * (1.0 - smoothstep(alpha_low + 0.10, alpha_high + 0.06, raw_peak));
	rgb = mix(rgb, rgb * 0.22, rim_mask * ink_edge);

	// Organic jagged anime taper fade on outer frame boundaries (never a straight square cutoff!)
	float jy = sin(UV.y * 29.0) * 0.022 + sin(UV.y * 67.0 + 1.3) * 0.014 + sin(UV.y * 123.0 + 2.7) * 0.008;
	float jx = sin(UV.x * 27.0 + 0.8) * 0.022 + sin(UV.x * 61.0 + 2.1) * 0.014 + sin(UV.x * 117.0 + 0.4) * 0.008;
	float ex = smoothstep(max(0.0, 0.01 + jy), 0.10 + jy, min(UV.x, 1.0 - UV.x));
	float ey = smoothstep(max(0.0, 0.01 + jx), 0.09 + jx, min(UV.y, 1.0 - UV.y));
	float edge_fade = mix(1.0, ex * ey, smoothstep(0.14, 0.36, raw_peak));
	// Keep bright inner cores crisp and luminous
	rgb = clamp(rgb, 0.0, 1.0);
	COLOR = vec4(rgb * v_mod.rgb, clamp(a * edge_fade, 0.0, 1.0) * v_mod.a);
}
