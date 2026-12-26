shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// เปลวไฟหนึ่งแผ่น หันหาคนดูรอบแกนตั้ง

uniform float strength = 1.0;

void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 at = middle + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float lick = sin(TIME * 7.0 + up * 6.0) * 0.16 + sin(TIME * 11.3 - up * 9.0) * 0.09;
	x += lick * up;
	float tongue = 0.80 + 0.20 * sin(TIME * 9.0 + x * 5.0);
	float width = 0.72 * sqrt(up + 0.04) * (1.0 - up / tongue) * 1.9;
	float body = smoothstep(0.0, 0.35, width - abs(x));
	float core = smoothstep(0.25, 0.75, width - abs(x) - up * 0.25);
	ALBEDO = mix(vec3(0.95, 0.24, 0.03), vec3(1.0, 0.72, 0.25), core) * body * strength;
}
