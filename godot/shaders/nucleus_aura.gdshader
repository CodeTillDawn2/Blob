shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

uniform vec4 glow : source_color = vec4(0.45, 1.0, 0.84, 1.0);
uniform float charge = 0.0;

void fragment() {
	// Clear over the heart, with a luminous meniscus and a clockwise charge indicator.
	float r = length(NORMAL - VIEW * dot(NORMAL, VIEW));
	float rim = smoothstep(0.75, 0.99, r);
	float phase = fract(atan(NORMAL.x, NORMAL.y + 0.00001) / 6.2831853 + 1.0);
	float arc = smoothstep(0.84, 0.90, r) * (1.0 - smoothstep(0.94, 0.99, r));
	float lit = arc * step(phase, charge) * step(0.001, charge);
	ALBEDO = mix(glow.rgb * (0.58 + rim), vec3(1.6, 1.08, 0.32), lit);
	ALPHA = min(1.0, 0.035 + rim * 0.64 + lit);
}
