shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// เปลวไฟและก้อนควันที่ปั้นเป็นรูป ระบายเป็นชั้นสีทึบแบบสีโปสเตอร์ รอยต่อสีหยาบตามพู่กัน
// UV.y คือสูงจากโคน 0 ถึงปลาย 1

#include "painted.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float is_smoke = 0.0;
varying float beat;
varying vec3 spot;

void vertex() {
	beat = fract(sin(dot(NODE_POSITION_WORLD.xz, vec2(12.99, 78.23))) * 437.5) * 6.28;
	spot = VERTEX;
	if (is_smoke < 0.5) {
		float up = UV.y * UV.y;
		VERTEX.x += sin(now * 3.1 + beat - UV.y * 3.2) * 0.13 * up;
		VERTEX.z += cos(now * 2.6 + beat * 1.7 - UV.y * 2.8) * 0.10 * up;
		VERTEX.y *= 1.0 + 0.09 * sin(now * 4.3 + beat);
	}
}

void fragment() {
	// รอยพู่กันลากขึ้นตามเปลว
	vec2 along = vec2(UV.x * 1.3 + beat, spot.y * 0.24 - now * 0.10);
	float stroke = texture(noise, along).r - 0.5;
	float fine = texture(noise, along * vec2(3.1, 2.3)).r - 0.5;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (is_smoke > 0.5) {
		// ก้อนกลมใช้ลายจากตำแหน่ง ไม่งั้นลายรวมเป็นดาวที่ขั้ว
		stroke = texture(noise, spot.xy * 0.17 + spot.z * 0.11 + beat).r - 0.5;
		fine = texture(noise, spot.zy * 0.42 + spot.x * 0.23 + beat).r - 0.5;
		float lit = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5 + stroke * 0.30 + fine * 0.12;
		vec3 tone = mix(vec3(0.58, 0.53, 0.61), vec3(0.71, 0.66, 0.71), smoothstep(0.36, 0.50, lit));
		ALBEDO = paint(mix(tone, vec3(0.84, 0.80, 0.80), smoothstep(0.70, 0.84, lit)));
	} else {
		float heart = facing - UV.y * 0.58 + stroke * 0.30 + fine * 0.10;
		vec3 tone = mix(vec3(0.82, 0.36, 0.26), vec3(0.93, 0.52, 0.28), smoothstep(0.06, 0.13, heart));
		tone = mix(tone, vec3(0.97, 0.71, 0.36), smoothstep(0.32, 0.39, heart));
		tone = mix(tone, vec3(1.0, 0.89, 0.60), smoothstep(0.54, 0.61, heart));
		ALBEDO = paint(tone + fine * 0.05) * 1.18;
	}
}
