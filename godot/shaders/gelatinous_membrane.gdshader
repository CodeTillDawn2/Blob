shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Screen-space refraction texture (captures dungeon + opaque inner nucleus & engulfed prey)
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Core gelatinous palette (dynamically shifted by BlobGrowthController as Mote grows!)
uniform vec4 jelly_tint : source_color = vec4(0.11, 0.78, 0.46, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.28, 0.19, 1.0);
uniform vec4 rim_glow_color : source_color = vec4(0.45, 1.0, 0.78, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 3.0) = 0.95;

// Optical jelly properties
uniform float base_alpha : hint_range(0.05, 0.95) = 0.36;
uniform float rim_alpha : hint_range(0.1, 1.0) = 0.86;
uniform float refraction_strength : hint_range(0.0, 0.12) = 0.018;
uniform float roughness_val : hint_range(0.01, 0.5) = 0.06;
uniform float clearcoat_val : hint_range(0.0, 1.0) = 0.95;

// Organic bubbling & world-scale UV compensation (prevents texture stretch when Mote grows massive!)
uniform vec3 body_dimensions = vec3(1.0, 1.0, 1.0);
uniform float bubble_speed : hint_range(0.0, 5.0) = 1.15;
uniform float bubble_amplitude : hint_range(0.0, 0.08) = 0.014;
uniform float caustics_strength : hint_range(0.0, 1.5) = 0.28;

// Inertia jiggle & squash-stretch driven from GelatinousHero physics
uniform vec3 jiggle_offset = vec3(0.0, 0.0, 0.0);
uniform float wobble_amount : hint_range(0.0, 1.5) = 0.0;
uniform float digest_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float landing_pulse = 0.0;
uniform float diving = 0.0;

// Exact Zero-Clipping Arc-Length L-Path Ledge Flow!
uniform float ledge_flow_active : hint_range(0.0, 1.0) = 0.0;
uniform float ledge_flow_s_tail = 0.0;
uniform float ledge_flow_lip_height = 1.55;
uniform float ledge_flow_bend_rad = 0.0;
uniform float ledge_flow_stream_len = 2.38;
uniform float ledge_flow_half_thick = 0.325;

// Superpower visual deformation & material modes:
//   1. Multi-Crack / Jail-Bar Straining (splits into parallel vertical slime ribbons around bars!)
uniform float bar_strain_amount : hint_range(0.0, 1.0) = 0.0;
uniform float bar_pitch : hint_range(0.12, 1.2) = 0.30;
uniform float bar_width : hint_range(0.02, 0.25) = 0.06;
//   2. Rigid Crystalline Hardening (taut zero-wobble structural beam for bridging chasms!)
uniform float rigidity_amount : hint_range(0.0, 1.0) = 0.0;
//   3. Tube / Small-Hole Cylindrical Flow (rounds cross-section into a smooth flowing slime slug!)
uniform float tube_squeeze_amount : hint_range(0.0, 1.0) = 0.0;
//   4. Rubber-Band Slingshot Elastic Tension (taut hourglass draw + vibrating energy veins!)
uniform float slingshot_tension : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_local_pos;
varying float v_bar_seam;

float jelly_wave(vec3 p, float t) {
	float w1 = sin(p.x * 5.2 + t * 1.9) * cos(p.y * 4.7 - t * 1.4) * sin(p.z * 5.0 + t * 1.6);
	float w2 = sin((p.x + p.z) * 8.5 - t * 2.7) * cos(p.y * 7.3 + t * 2.1);
	return w1 * 0.65 + w2 * 0.35;
}

void eval_lpath_meter(float s, float lip_h, float bend_max, float corner_r, out vec2 pos_fy, out vec2 nrm_fy, out vec2 tan_fy) {
	float arc_len = corner_r * bend_max;
	if (s <= lip_h) {
		pos_fy = vec2(0.0, s);
		tan_fy = vec2(0.0, 1.0);
		nrm_fy = vec2(-1.0, 0.0);
	} else if (s <= lip_h + arc_len && bend_max > 0.0001) {
		float alpha = (s - lip_h) / corner_r;
		float ca = cos(alpha);
		float sa = sin(alpha);
		pos_fy = vec2(corner_r * (1.0 - ca), lip_h + corner_r * sa);
		tan_fy = vec2(sa, ca);
		nrm_fy = vec2(-ca, sa);
	} else {
		float s_rem = s - (lip_h + arc_len);
		float ca = cos(bend_max);
		float sa = sin(bend_max);
		vec2 arc_end = vec2(corner_r * (1.0 - ca), lip_h + corner_r * sa);
		tan_fy = vec2(sa, ca);
		nrm_fy = vec2(-ca, sa);
		pos_fy = arc_end + tan_fy * s_rem;
	}
}

void vertex() {
	v_local_pos = VERTEX;
	v_bar_seam = 0.0;

	float h = clamp(VERTEX.y, 0.0, 1.0);
	float h_smooth = h * h * (3.0 - 2.0 * h);
	vec3 safe_dims = max(body_dimensions, vec3(0.18));
	vec3 scaled_p = VERTEX * safe_dims;
	float t = TIME * bubble_speed;

	// Rigidity damps surface wobble & bubbling so rigid-bridge Mote feels solid & taut!
	float flex = 1.0 - rigidity_amount * 0.88;
	float organic = jelly_wave(scaled_p, t);
	float ripple = bubble_amplitude * (1.0 + digest_pulse * 1.4) * organic * h_smooth * flex;

	if (ledge_flow_active > 0.5) {
		float corner_r = ledge_flow_half_thick + 0.015;
		float s_vert = ledge_flow_s_tail + h * ledge_flow_stream_len;
		float u_outward = VERTEX.z * safe_dims.z;
		float flow_pulse = 1.0 + 0.06 * sin(h * 10.0 - TIME * 7.5) * sin(h * 3.14159);
		float x_m = VERTEX.x * safe_dims.x * flow_pulse;

		vec2 c_fy;
		vec2 n_fy;
		vec2 t_fy;
		eval_lpath_meter(s_vert, ledge_flow_lip_height, ledge_flow_bend_rad, corner_r, c_fy, n_fy, t_fy);

		float u_clamped = max(u_outward * flow_pulse, -ledge_flow_half_thick);
		vec2 p_fy = c_fy + n_fy * u_clamped;

		VERTEX = vec3(x_m / safe_dims.x, p_fy.y / safe_dims.y, -p_fy.x / safe_dims.z);

		vec2 local_n_fy = vec2(-NORMAL.z, NORMAL.y);
		vec2 world_n_fy = n_fy * (-local_n_fy.x) + t_fy * local_n_fy.y;
		NORMAL = normalize(vec3(NORMAL.x, world_n_fy.y, -world_n_fy.x));
		VERTEX += NORMAL * (ripple * 0.65);
	} else {
		// 1. Multi-Crack / Jail-Bar Straining:
		//    Pinch jelly cleanly out of vertical iron bars into parallel extruded ribbons!
		if (bar_strain_amount > 0.001) {
			float x_world = VERTEX.x * safe_dims.x;
			float phase = (x_world / max(0.08, bar_pitch)) * 6.2831853;
			// Bar centers sit where cos(phase) is near +1.0; open slots sit where cos(phase) is near -1.0
			float bar_mask = smoothstep(0.15, 0.92, cos(phase));
			// Center band along Z (where the iron bars slice through Mote's belly)
			float mid_z = 1.0 - smoothstep(0.18, 0.52, abs(VERTEX.z));
			float slice = bar_mask * mid_z * bar_strain_amount;
			v_bar_seam = slice;

			// Push vertices laterally away from each iron bar into the adjacent open gap,
			// and bulge the open-slot ribbons forward/backward cleanly through the grate!
			float lateral_push = -sin(phase) * (bar_width * 0.85 / safe_dims.x) * slice;
			float ribbon_bulge = (1.0 - bar_mask) * 0.24 * bar_strain_amount * mid_z;
			VERTEX.x += lateral_push;
			VERTEX.z *= (1.0 + ribbon_bulge);
			// Slight vertical squeeze at bar contact seams
			VERTEX.y = mix(VERTEX.y, 0.5 + (VERTEX.y - 0.5) * 0.88, slice * 0.5);
		}

		// 2. Tube / Small-Hole Cylindrical Extrusion:
		//    Round the square X-Y cross-section smoothly into a sleek flowing slime cylinder!
		if (tube_squeeze_amount > 0.001) {
			vec2 xy_c = vec2(VERTEX.x, VERTEX.y - 0.5);
			float r_len = length(xy_c);
			if (r_len > 0.001) {
				float max_box = max(abs(xy_c.x), abs(xy_c.y));
				vec2 cyl_xy = (xy_c / r_len) * max_box;
				// Traveling peristaltic slime slug wave along -Z (flow direction)
				float slug_wave = 1.0 + 0.08 * sin(VERTEX.z * 11.0 + TIME * 11.0);
				vec2 blended = mix(xy_c, cyl_xy * slug_wave, tube_squeeze_amount);
				VERTEX.x = blended.x;
				VERTEX.y = blended.y + 0.5;
			}
		}

		// 3. Rubber-Band Slingshot Tension:
		//    Taut hourglass waist pinch + rapid elastic vibration while drawn back!
		if (slingshot_tension > 0.001) {
			float mid_z = cos(clamp(VERTEX.z * 3.14159, -1.57, 1.57));
			float pinch = 1.0 - 0.28 * slingshot_tension * mid_z;
			float vib = sin(TIME * 48.0 + VERTEX.z * 18.0) * 0.012 * slingshot_tension * slingshot_tension * mid_z;
			VERTEX.x = VERTEX.x * pinch + vib;
			VERTEX.y = 0.5 + (VERTEX.y - 0.5) * pinch + vib * 0.5;
		}

		vec3 inertia = jiggle_offset * (h_smooth * 0.42 * flex);
		float slosh = sin(t * 7.0 + VERTEX.y * 8.0) * wobble_amount * 0.045 * h_smooth * flex;
		vec3 slosh_vec = vec3(VERTEX.x * slosh, -abs(slosh) * 0.4, VERTEX.z * slosh);
		VERTEX += NORMAL * ripple + inertia + slosh_vec;
		// The impact pulse travels up the body with a short, foot-planted rebound.
		float rebound = landing_pulse * sin(landing_pulse * 5.4 - 0.9) * flex;
		float stretch = 1.0 + 0.12 * rebound + 0.06 * diving;
		VERTEX.y *= stretch;
		VERTEX.xz *= inversesqrt(stretch);
	}
}

void fragment() {
	float t = TIME * bubble_speed;
	vec3 scaled_p = v_local_pos * max(body_dimensions, vec3(0.25));
	float flex = 1.0 - rigidity_amount * 0.85;

	// Micro-normal perturbation for wet rippling specular highlights (crisp glass-flat when rigid!)
	float n_a = jelly_wave(scaled_p * 1.7 + vec3(0.0, -t * 0.45, 0.0), t);
	float n_b = jelly_wave(scaled_p * 2.4 + vec3(3.1, -t * 0.65, 1.7), t * 1.2);
	vec3 perturbed_normal = normalize(NORMAL + vec3(n_a, n_b, n_a - n_b) * (0.08 * flex));
	NORMAL = perturbed_normal;

	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, mix(rim_power, 1.85, rigidity_amount));

	// Preserve a clear window through the middle of each face to the nucleus and cargo.
	vec3 face = abs(v_local_pos - vec3(0.0, 0.5, 0.0));
	float edge = max(min(face.x, face.y), min(max(face.x, face.y), face.z));
	float bevel = smoothstep(0.35, 0.49, edge);
	vec2 refract_uv = SCREEN_UV + NORMAL.xy * refraction_strength * (0.07 + 0.73 * bevel + 0.2 * fresnel);
	refract_uv = clamp(refract_uv, vec2(0.002), vec2(0.998));
	vec3 refracted = texture(screen_texture, refract_uv).rgb;

	float depth_grad = smoothstep(0.02, 0.96, v_local_pos.y);
	vec3 body_col = mix(deep_color.rgb, jelly_tint.rgb, 0.13 + 0.87 * depth_grad);
	body_col = mix(body_col, deep_color.rgb, bevel * 0.38);

	// Rigid crystalline sheen: icy teal-cyan structural shimmer lines across hardened beam!
	float crystal_grid = pow(abs(sin(scaled_p.z * 9.0) * cos(scaled_p.x * 9.0 + scaled_p.y * 9.0)), 4.0) * rigidity_amount;
	vec3 rigid_col = vec3(0.42, 0.92, 1.0);
	body_col = mix(body_col, rigid_col, rigidity_amount * 0.36);

	// Slingshot stored elastic energy glow along stretched length
	float band_vein = pow(0.5 + 0.5 * sin(v_local_pos.z * 26.0 - TIME * 14.0), 3.0) * slingshot_tension;
	vec3 elastic_col = vec3(1.0, 0.82, 0.25);

	float caustic = pow(max(0.0, 0.5 + 0.5 * n_a * n_b), 2.5) * caustics_strength;
	vec3 tinted_refract = refracted * mix(vec3(1.0), body_col * 1.25, 0.42);

	ALBEDO = mix(tinted_refract, body_col, 0.38 + fresnel * 0.38 + rigidity_amount * 0.12);
	ROUGHNESS = mix(roughness_val, 0.025, rigidity_amount);
	METALLIC = rigidity_amount * 0.12;
	SPECULAR = mix(0.85, 1.0, rigidity_amount);
	CLEARCOAT = clearcoat_val;
	CLEARCOAT_ROUGHNESS = mix(0.05, 0.015, rigidity_amount);

	float pulse_boost = 1.0 + digest_pulse * (0.55 + 0.45 * sin(TIME * 6.5));
	float waterline = 0.085 + 0.018 * n_a + 0.025 * wobble_amount * n_b;
	float pool = 1.0 - smoothstep(0.005, 0.036, abs(v_local_pos.y - waterline));
	float wavefront = 1.0 - smoothstep(0.01, 0.16, abs(v_local_pos.y - (1.0 - landing_pulse) * 1.4));
	float glint = smoothstep(0.86, 0.98, dot(NORMAL, normalize(vec3(-0.45, 0.77, 0.52))));
	vec3 base_emit = rim_glow_color.rgb * (fresnel * rim_strength + 0.27 * bevel + 0.46 * pool
		+ 1.9 * landing_pulse * wavefront + 0.75 * diving * (1.0 - depth_grad));
	base_emit = (base_emit + jelly_tint.rgb * (caustic + 0.12 * depth_grad)) * pulse_boost;
	base_emit += vec3(0.72, 1.0, 0.94) * glint * (0.42 + bevel);
	vec3 rigid_emit = rigid_col * (crystal_grid * 0.85 + fresnel * rigidity_amount * 0.75);
	vec3 sling_emit = elastic_col * (band_vein * (0.28 + 0.76 * bevel) + fresnel * slingshot_tension * 0.82);
	vec3 bar_emit = rim_glow_color.rgb * v_bar_seam * 0.85;
	EMISSION = base_emit + rigid_emit + sling_emit + bar_emit;

	ALPHA = clamp(mix(base_alpha + rigidity_amount * 0.14, rim_alpha, max(fresnel, bevel * 0.68))
		+ 0.20 * (1.0 - depth_grad) + 0.1 * pool, 0.16, 0.95);
}
