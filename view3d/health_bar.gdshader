shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled;
// แถบเลือดเล็กๆ หันหากล้องเสมอ

uniform float part = 1.0;
uniform vec3 color : source_color = vec3(0.45, 0.80, 0.38);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 size = vec2(8.0, 1.0);
	vec2 at = (UV - 0.5) * size;
	// ปลายมน
	float edge = length(max(abs(at) - vec2(3.5, 0.0), 0.0)) - 0.5;
	if (edge > 0.0) {
		discard;
	}
	bool inside = edge < -0.16;
	ALBEDO = !inside ? vec3(0.16, 0.11, 0.09) : UV.x < part ? color : vec3(0.36, 0.28, 0.24);
	ALPHA = 0.95;
}
