shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// ต้นไม้ ดอกไม้ สัตว์ เรือ และธง จาก painted.glb
// UV.x ช่องสี (0 คือสีของแต่ละต้น) UV.y แสงที่วาดไว้ UV2.x เลขสุ่มของแต้ม UV2.y ส่วนที่ขยับ: 0 ใบหรือตัว 0.5 ปีก 1 ผ้า
// INSTANCE_CUSTOM.x เวลาที่ถูกฟันล่าสุด

#include "painted.gdshaderinc"

uniform float sway = 1.0;
const vec3 PALETTE[16] = {
	vec3(1.0), vec3(0.42, 0.30, 0.24), vec3(0.86, 0.83, 0.76), vec3(0.95, 0.55, 0.60),
	vec3(0.96, 0.76, 0.32), vec3(0.97, 0.95, 0.90), vec3(0.24, 0.20, 0.22), vec3(0.62, 0.43, 0.29),
	vec3(0.93, 0.64, 0.28), vec3(0.84, 0.29, 0.26), vec3(0.97, 0.94, 0.86), vec3(0.78, 0.30, 0.28),
	vec3(0.42, 0.56, 0.30), vec3(0.95, 0.92, 0.85), vec3(0.32, 0.27, 0.28), vec3(0.47, 0.34, 0.27)};
varying vec3 seen_normal;
varying vec3 tone;

void vertex() {
	VERTEX *= grown(INSTANCE_CUSTOM.y);
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float power = gust(root.xz);
	vec3 push = vec3(0.0);
	float phase = UV2.x * 40.0;
	if (UV2.y > 0.75) {
		// ผ้า ขอบที่ผูกไว้นิ่ง ปลายสะบัดมาก
		float loose = UV2.x;
		float wave = sin(now * (5.0 + 2.0 * power) - loose * 6.5 + root.x) * (0.35 + 0.65 * power);
		push = vec3(-WIND.y, 0.0, WIND.x) * wave * loose * 0.20;
		push.y -= loose * loose * (1.0 - min(power, 1.0)) * 0.35;
	} else if (UV2.y > 0.25) {
		// ปีกนก กระพือเป็นชุดแล้วร่อน
		float beat = now * 9.0 + root.y * 5.0;
		float gliding = smoothstep(-0.2, 0.5, sin(now * 0.7 + root.y * 9.0));
		push.y = abs(VERTEX.x) * mix(0.18, sin(beat) * 0.75, gliding);
	} else if (sway > 0.0) {
		float tall = VERTEX.y * 0.3;
		float bend = tall * tall * sway;
		float bounce = sin(now * 2.1 + root.x * 1.3 + root.z) * 0.055 + sin(now * 4.7 + root.z * 2.0) * 0.02;
		push.xz = WIND * bend * (power * 0.30 + bounce * (0.4 + power));
		push += vec3(sin(now * 5.3 + phase), cos(now * 4.6 + phase * 1.7), sin(now * 6.1 + phase * 2.3)) * 0.022 * power * step(0.001, UV2.x);
		float since = now - INSTANCE_CUSTOM.x;
		if (INSTANCE_CUSTOM.x > 0.0 && since < 1.6) {
			push.xz += vec2(0.8, 0.6) * sin(since * 24.0) * exp(-since * 3.2) * 0.13 * tall;
		}
	}
	mat3 turn = mat3(MODEL_MATRIX);
	VERTEX += transpose(turn) * push / dot(turn[0], turn[0]);
	seen_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	int slot = int(UV.x * 16.0);
	vec3 base = slot == 0 ? COLOR.rgb : PALETTE[slot] * mix(vec3(1.0), COLOR.rgb, 0.0);
	// ด้านมืดเอนไปทางเขียวน้ำเงิน ด้านสว่างอุ่นขึ้น
	vec3 dim = base * vec3(0.60, 0.73, 0.82);
	tone = paint(mix(dim, min(base * vec3(1.10, 1.07, 0.98), vec3(1.0)), UV.y));
}

void fragment() {
	ALBEDO = tone;
	NORMAL = normalize(seen_normal);
	ROUGHNESS = 1.0;
}
