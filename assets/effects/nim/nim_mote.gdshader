shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float sparkle_strength : hint_range(0.0, 2.0) = 0.8;
varying vec4 mote_tint;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2] * s.z, MODEL_MATRIX[3]);
	mote_tint = COLOR;
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float falloff = exp(-6.5 * r * r) * (1.0 - smoothstep(0.65, 1.0, r));
	float core = exp(-28.0 * r * r);
	ALBEDO = mix(mote_tint.rgb, vec3(1.0, 0.94, 0.73), core);
	ALPHA = clamp((falloff * 0.65 + core * 0.45) * mote_tint.a * sparkle_strength, 0.0, 0.95);
}
