shader_type spatial;
// Double-sided cutaway so eating holes reveal hollow raw interiors & inner skeleton!
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Base organic tissue colors
uniform vec4 base_color : source_color = vec4(0.60, 0.36, 0.30, 1.0);
uniform vec4 bruised_flesh_color : source_color = vec4(0.36, 0.08, 0.12, 1.0);
uniform vec4 raw_interior_color : source_color = vec4(0.58, 0.06, 0.09, 1.0);
uniform vec4 acid_foam_color : source_color = vec4(0.66, 1.0, 0.22, 1.0);
uniform vec4 acid_char_color : source_color = vec4(0.18, 0.24, 0.05, 1.0);

// Dissolution state (0.0 = intact, 1.0 = completely liquefied)
uniform float dissolve_amount : hint_range(0.0, 1.05) = 0.0;
uniform float noise_scale : hint_range(1.0, 20.0) = 7.5;
uniform float edge_width : hint_range(0.02, 0.25) = 0.11;
uniform float blister_strength : hint_range(0.0, 0.08) = 0.028;
uniform float melt_sag : hint_range(0.0, 0.25) = 0.09;
uniform float sizzle_speed : hint_range(0.5, 10.0) = 4.2;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_obj_pos;
varying float v_blister_mask;

// Smooth 3D value noise for seamless volumetric acid erosion (no UV seams!)
float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3d(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);

	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));

	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 3; i++) {
		v += amp * noise3d(p);
		p = p * 2.13 + vec3(1.7, 3.1, 2.3);
		amp *= 0.48;
	}
	return v;
}

void vertex() {
	v_obj_pos = VERTEX;
	float d = clamp(dissolve_amount, 0.0, 1.0);

	// Blistering boils & trembling tissue spasms while actively being digested!
	float boil_n = fbm3(VERTEX * (noise_scale * 1.15) + vec3(0.0, TIME * 0.55, 0.0));
	float pulse = 0.5 + 0.5 * sin(TIME * sizzle_speed + boil_n * 14.0);
	float active_acid = smoothstep(0.01, 0.14, d) * (1.0 - smoothstep(0.88, 1.0, d));

	// Blisters bulge outward while softened tissue slowly sags/shrinks toward the skeleton
	float blister = (boil_n - 0.35) * blister_strength * active_acid * (0.65 + 0.7 * pulse);
	float inward_waste = -d * 0.035;
	float droop = -melt_sag * d * d * (0.4 + 0.6 * boil_n);

	VERTEX += NORMAL * (blister + inward_waste);
	VERTEX.y += droop;
	v_blister_mask = boil_n * active_acid;
}

void fragment() {
	float d = dissolve_amount;

	// Volumetric acid-eating pattern: eats from extremities & pits inward organically
	vec3 sample_p = v_obj_pos * noise_scale;
	float cell = fbm3(sample_p);
	// Slight bias so outer limbs/edges start blistering slightly earlier than torso core
	float radial_bias = clamp(length(v_obj_pos) * 0.28, 0.0, 0.18);
	float erode_field = clamp(cell - radial_bias * 0.55 + 0.08, 0.0, 1.0);

	// Animated bubbling distortion right on the acid dissolution boundary
	float fizz = 0.5 + 0.5 * sin(TIME * sizzle_speed * 1.8 + cell * 24.0 + v_obj_pos.y * 16.0);
	float threshold = d * 1.06;

	if (erode_field < threshold && d > 0.005) {
		discard;
	}

	float dist_to_edge = erode_field - threshold;

	// Band 1: Sizzling frothy acid-green foam right at the melting hole rim
	float foam_band = (1.0 - smoothstep(0.0, edge_width * 0.38, dist_to_edge)) * smoothstep(0.005, 0.04, d);
	// Band 2: Darkened acid-charred & raw crimson ulcerated flesh just behind the foam
	float raw_band = (1.0 - smoothstep(edge_width * 0.22, edge_width * 1.35, dist_to_edge)) * smoothstep(0.005, 0.06, d);
	// Band 3: Spreading necrotic bruising across remaining skin as digestion progresses
	float bruise_spread = clamp(d * 1.15 + v_blister_mask * 0.45, 0.0, 1.0);

	vec3 tissue_col = mix(base_color.rgb, bruised_flesh_color.rgb, bruise_spread * 0.78);
	tissue_col = mix(tissue_col, raw_interior_color.rgb, raw_band * 0.85);
	tissue_col = mix(tissue_col, acid_char_color.rgb, foam_band * 0.45);
	tissue_col = mix(tissue_col, acid_foam_color.rgb, foam_band * (0.65 + 0.35 * fizz));

	// Exposed inner backfaces look raw, wet, and glistening crimson-visceral!
	if (!FRONT_FACING) {
		tissue_col = mix(raw_interior_color.rgb * 0.72, acid_foam_color.rgb * 0.55, foam_band);
	}

	ALBEDO = tissue_col;
	// Flesh becomes slick, wet, and slimy once engulfed in digestive acid
	ROUGHNESS = mix(0.68, 0.14, clamp(wetness + d * 0.9 + raw_band * 0.6, 0.0, 1.0));
	METALLIC = 0.0;
	CLEARCOAT = clamp(wetness * 0.9 + d * 0.8, 0.0, 1.0);
	CLEARCOAT_ROUGHNESS = 0.08;

	// Frothy glowing acid sizzle along the active melting rim (clearly visible through Mote's jelly!)
	vec3 sizzle_glow = acid_foam_color.rgb * foam_band * (1.1 + 0.85 * fizz);
	vec3 raw_glow = raw_interior_color.rgb * raw_band * 0.22;
	EMISSION = sizzle_glow + raw_glow;
}
