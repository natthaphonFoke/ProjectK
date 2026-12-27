shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// วงพู่กันแบบชอล์ก ขอบหยาบ กลางจาง

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float grain = texture(noise, place * 0.55).r;
	float rough = texture(noise, place * 0.09).r;
	float far = length(at) + (rough - 0.5) * 0.18;
	float ring = smoothstep(0.76, 0.84, far) * (1.0 - smoothstep(0.90, 0.97, far));
	float inside = 1.0 - smoothstep(0.80, 0.92, far);
	float dust = smoothstep(0.38, 0.60, grain);
	ALBEDO = tint.rgb;
	ALPHA = clamp(ring * (0.55 + 0.45 * dust) + inside * (0.12 + 0.16 * dust), 0.0, 1.0);
}
