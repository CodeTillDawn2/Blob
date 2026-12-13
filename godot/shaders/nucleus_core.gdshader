shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Bioluminescent sentient inner nucleus shader for Mote
uniform vec4 core_color : source_color = vec4(0.98, 0.78, 0.18, 1.0);
uniform vec4 pulse_color : source_color = vec4(0.42, 1.0, 0.82, 1.0);
uniform float pulse_speed : hint_range(0.2, 8.0) = 2.4;
uniform float emission_energy : hint_range(0.2, 6.0) = 1.35;
uniform float heartbeat_intensity : hint_range(0.0, 0.15) = 0.009;
uniform vec2 gaze = vec2(0.0);
uniform float focus = 0.0;
uniform float flinch = 0.0;
uniform float threat_blend : hint_range(0.0, 1.0) = 0.0; // 0 = stealthy jade/gold, 1 = aggressive blazing amber/crimson

void vertex() {
	float beat = sin(TIME * pulse_speed) * 0.5 + 0.5;
	float double_beat = pow(beat, 3.0) + 0.35 * pow(sin(TIME * pulse_speed * 2.0 + 0.8) * 0.5 + 0.5, 4.0);
	float organic = sin(VERTEX.x * 16.0 + TIME * 2.5) * cos(VERTEX.y * 14.0 - TIME * 2.0) * 0.003;
	VERTEX += NORMAL * (double_beat * heartbeat_intensity + organic);
}

void fragment() {
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.0);
	// One suspended amber lens. View-space coordinates keep it readable from behind.
	vec2 p = (NORMAL - VIEW * ndotv).xy - gaze;
	float blink = 1.0 - smoothstep(0.012, 0.094, abs(mod(TIME + 1.1, 4.65) - 2.325));
	float open = max(0.065, 1.0 - max(blink, flinch * 0.86));
	vec2 pupil_uv = p / vec2(mix(0.40, 0.18, focus), 0.52 * open);
	float d = length(pupil_uv) + abs(pupil_uv.x * pupil_uv.y) * 0.42;
	float pupil = 1.0 - smoothstep(0.88, 1.08, d);
	float collar = 1.0 - smoothstep(0.0, 0.20, abs(d - 1.20));
	float gleam = 1.0 - smoothstep(0.085, 0.14, length(p - vec2(-0.13, 0.22)));
	gleam += 1.0 - smoothstep(0.025, 0.065, length(p - vec2(0.12, -0.12)));
	vec3 gold = mix(core_color.rgb, vec3(1.0, 0.22, 0.018), threat_blend * 0.4);
	vec3 iris = mix(gold, vec3(1.0, 0.90, 0.44), 0.62 * collar + 0.25 * (1.0 - ndotv));
	iris = mix(iris, pulse_color.rgb, 0.78 * fresnel);
	iris = mix(iris, vec3(0.006, 0.024, 0.026), pupil);
	ALBEDO = iris * 0.3;
	ROUGHNESS = 0.36;
	SPECULAR = 0.12;
	EMISSION = iris * emission_energy * (0.9 + 0.12 * sin(TIME * pulse_speed) + focus * 0.28)
		+ vec3(1.45, 1.8, 1.65) * gleam * open;
}
