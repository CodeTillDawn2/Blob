shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 slime_color : source_color = vec4(0.14, 0.88, 0.50, 1.0);
uniform vec4 vein_color : source_color = vec4(0.65, 1.0, 0.78, 1.0);
uniform float whip_phase : hint_range(0.0, 10.0) = 0.0;
uniform float slither_amp : hint_range(0.0, 0.25) = 0.14;
uniform float alpha_val : hint_range(0.2, 1.0) = 0.78;

// Spiral coil-wrap around target exterior (prevents tentacle poking straight through prey!)
uniform float wrap_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wrap_radius : hint_range(0.1, 1.2) = 0.52;
uniform float wrap_start_t : hint_range(0.3, 0.8) = 0.55;

varying float v_len;

void vertex() {
	// Tentacle extends along -Z in Godot (0 at base -> -1 at tip)
	v_len = clamp(-VERTEX.z, 0.0, 1.0);

	// Coil in the transverse plane at the target. The mesh is scaled very
	// differently along Z, so a coil in XZ would grow with firing distance.
	float u = smoothstep(wrap_start_t, 1.0, v_len);
	float angle = 5.25 * u + whip_phase;
	float bend = smoothstep(0.18, wrap_start_t, v_len) * wrap_amount;
	vec2 radial = vec2(cos(angle), sin(angle));
	vec2 wave = vec2(sin(v_len * 7.5 - TIME * 6.0 + whip_phase),
		cos(v_len * 5.2 - TIME * 4.8 + whip_phase) * 0.65);
	float tip = smoothstep(0.72, 0.93, v_len);
	VERTEX.xy *= 1.0 + tip * 0.65;
	VERTEX.xy += wave * slither_amp * sin(v_len * PI) * (1.0 - bend);
	VERTEX.xy += radial * (wrap_radius * bend);
	VERTEX.z = mix(VERTEX.z, -0.92 - u * 0.11, bend);

}

void fragment() {
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);
	float vein = pow(0.5 + 0.5 * sin(v_len * 22.0 - TIME * 8.0), 3.0);

	vec3 coil_color = mix(vein_color.rgb, vec3(1.0, 0.61, 0.12), smoothstep(0.6, 1.0, v_len) * (0.65 + wrap_amount * 0.35));
	ALBEDO = mix(slime_color.rgb, coil_color, vein * 0.35 + fresnel * 0.4);
	ROUGHNESS = 0.08;
	CLEARCOAT = 0.9;
	EMISSION = (slime_color.rgb * 0.28 + coil_color * (fresnel * 0.75 + vein * 0.35)) * (0.5 + 0.5 * v_len);
	ALPHA = clamp(mix(alpha_val * 0.65, 0.94, fresnel), 0.25, 0.95);
}
