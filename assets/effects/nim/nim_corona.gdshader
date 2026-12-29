shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 outer_color : source_color = vec4(0.35, 0.20, 1.0, 1.0);
uniform vec4 inner_color : source_color = vec4(1.0, 0.77, 0.33, 1.0);
uniform float aura_intensity : hint_range(0.0, 2.0) = 0.52;
uniform float breath = 0.0;
uniform float wave_progress : hint_range(-1.0, 1.0) = -1.0;
uniform float wave_strength : hint_range(0.0, 2.0) = 0.0;

void vertex() {
	// Face the active camera while retaining world-size scale and depth testing.
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2] * s.z, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float edge = 1.0 - smoothstep(0.70, 0.99, r);
	float halo = exp(-7.2 * r * r) * (0.75 + 0.18 * breath);
	float luminous_rim = exp(-pow((r - (0.40 + 0.035 * breath)) / 0.21, 2.0)) * 0.37;
	float core = exp(-19.0 * r * r) * 0.22;
	float wave = 0.0;
	if (wave_progress >= 0.0 && wave_progress < 1.0) {
		float wave_radius = mix(0.22, 0.94, wave_progress);
		wave = exp(-pow((r - wave_radius) / 0.055, 2.0)) * (1.0 - wave_progress) * wave_strength;
	}
	vec3 color = mix(inner_color.rgb, outer_color.rgb, smoothstep(0.08, 0.70, r));
	ALBEDO = mix(color, vec3(1.0, 0.86, 0.57), clamp(wave, 0.0, 1.0));
	ALPHA = clamp(((halo + luminous_rim + core) * aura_intensity + wave * 0.52) * edge, 0.0, 0.88);
}
