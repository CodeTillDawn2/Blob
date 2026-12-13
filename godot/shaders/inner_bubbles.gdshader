shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

void fragment() {
	// A bright crescent around a transparent center, even under the nucleus light.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.25);
	float reflection = smoothstep(0.79, 0.98, dot(NORMAL, normalize(vec3(-0.54, 0.64, 0.54))));
	ALBEDO = mix(vec3(0.28, 0.96, 0.72), vec3(1.05, 1.24, 1.18), reflection);
	ALPHA = 0.06 + 0.6 * rim + 0.60 * reflection;
}
