shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// ชาวบ้านจาก little.glb UV.x เลือกช่องสี UV.y แสงที่วาดไว้

#include "painted.gdshaderinc"

// ผิว เสื้อ กางเกง ผม ผ้าพันคอ
uniform vec3 colors[5] : source_color;
const vec3 FIXED[16] = {
	vec3(1.0), vec3(1.0), vec3(1.0), vec3(1.0),
	vec3(0.36, 0.26, 0.22), vec3(0.56, 0.37, 0.24), vec3(0.64, 0.45, 0.29), vec3(0.62, 0.66, 0.72),
	vec3(0.91, 0.78, 0.48), vec3(0.17, 0.12, 0.12), vec3(0.93, 0.58, 0.50), vec3(1.0),
	vec3(0.96, 0.93, 0.86), vec3(0.36, 0.49, 0.36), vec3(1.0), vec3(1.0)};

void fragment() {
	int slot = clamp(int(UV.x * 16.0), 0, 15);
	vec3 base = slot < 4 ? colors[slot] : slot == 11 ? colors[4] : paint(FIXED[slot]);
	float light = clamp(UV.y, 0.0, 1.0);
	ALBEDO = base * mix(vec3(0.40, 0.46, 0.62), vec3(1.0), smoothstep(0.35, 1.0, light));
	// ขอบตัวสว่างนิดๆ ให้คนเด่นจากหญ้า
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += base * rim * 0.35;
	ROUGHNESS = 1.0;
}
