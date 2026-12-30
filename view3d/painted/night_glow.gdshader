shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, fog_disabled, shadows_disabled;
// แสงตะเกียงที่อาบพื้น กำแพง และคนรอบๆ คิดจากภาพที่วาดแล้ว จึงไม่กินโควตาดวงไฟของ Compatibility
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 warm : source_color = vec3(1.0, 0.62, 0.28);
uniform float power = 1.5;
varying flat vec3 middle;
varying flat vec3 reach;

void vertex() {
	middle = MODEL_MATRIX[3].xyz;
	reach = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
	vec3 place = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 away = (place - middle) / reach;
	float near = max(1.0 - dot(away, away), 0.0);
	ALBEDO = (textureLod(screen, SCREEN_UV, 0.0).rgb + 0.02) * warm * power * near * near;
}
