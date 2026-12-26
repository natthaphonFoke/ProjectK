shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float depth = texture(cells, (place / cell_size + 0.5 + pad) / (map_size + 2.0 * pad)).r;
	float a = texture(noise, place * 0.045 + vec2(TIME * 0.012, TIME * 0.007)).r;
	float b = texture(noise, place * 0.071 - vec2(TIME * 0.009, TIME * 0.013)).r;
	float ripple = a + b - 1.0;
	vec3 color = mix(vec3(0.150, 0.390, 0.390), vec3(0.060, 0.225, 0.300), smoothstep(0.55, 1.0, depth));
	color += vec3(0.05, 0.07, 0.07) * smoothstep(0.05, 0.40, ripple);
	float foam = smoothstep(0.70, 0.56, depth + ripple * 0.30 + sin(TIME * 0.8 + place.x * 0.2) * 0.02);
	color = mix(color, vec3(0.75, 0.83, 0.80), foam * 0.7);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(ripple * 0.25, 1.0, (a - b) * 0.25, 0.0)).xyz);
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
	ALPHA = mix(0.55, 0.96, smoothstep(0.55, 0.95, depth));
}
