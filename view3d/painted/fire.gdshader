shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// กองไฟระบายด้วยพู่กัน: ลิ้นไฟหลายปลายรวมเป็นกอเดียว ไล่สีสามชั้นจากขอบเข้าหาใจไฟ
// แผ่นหันหากล้องเอง โคนแผ่นจมอยู่ในหลังคา

#include "painted.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// เลขสุ่มของแผ่น และแรงไฟ 0 ถึง 1
instance uniform float seed = 0.0;
instance uniform float heat = 1.0;
const int TONGUES = 7;

void vertex() {
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.55));
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + (right * VERTEX.x + up * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

float luck(float n) {
	return fract(sin(n * 91.7 + seed * 13.1) * 437.58);
}

// ความเป็นไฟของจุด มากกว่า 0 คืออยู่ในเปลว tall ย่อความสูงของชั้นใน thin ย่อความกว้าง
float flame(vec2 at, float tall, float thin) {
	float field = 0.0;
	for (int i = 0; i < TONGUES; i++) {
		float n = float(i);
		float side = (n - 3.0) / 3.0;
		// ลิ้นกลางสูงสุด แต่ละลิ้นยืดหดไม่พร้อมกัน
		float beat = 0.5 + 0.5 * sin(now * (2.0 + luck(n) * 1.6) + luck(n + 9.0) * 6.28);
		float high = (0.92 - 0.50 * pow(abs(side), 1.3)) * (0.56 + 0.26 * luck(n + 4.0) + 0.28 * beat) * tall;
		float u = at.y / high;
		if (u >= 1.0) {
			continue;
		}
		// ปลายงอนสลับซ้ายขวา และเอนเข้าหากลางกอ
		float curl = sin(u * 3.6 - now * 2.7 + n * 2.3 + seed) * 0.13 * u * u + side * -0.16 * u * u;
		float wide = (0.20 + 0.06 * luck(n + 2.0)) * thin * pow(1.0 - u, 0.95) * (0.80 + 0.75 * u);
		float part = 1.0 - abs(at.x - side * 0.52 - curl) / max(wide, 0.001);
		part = max(part, 0.0);
		field += part * part * part * part;
	}
	return pow(field, 0.25);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// รอยพู่กันลากขึ้นไปตามเปลว ทำให้ขอบไม่เรียบเหมือนตัด
	float drag = texture(noise, vec2(at.x * 0.30 + seed, at.y * 0.16 - now * 0.17)).r - 0.5;
	float hair = texture(noise, vec2(at.x * 1.15 + seed, at.y * 0.30 - now * 0.22)).r - 0.5;
	at.x += drag * 0.34 * at.y + hair * 0.05;
	float body = flame(at, heat, 1.0) + hair * 0.16;
	float middle = flame(at, heat * 0.80, 0.80) + hair * 0.24;
	float heart = flame(at, heat * 0.56, 0.62) + hair * 0.24;
	vec3 tone = mix(vec3(0.90, 0.40, 0.27), vec3(0.96, 0.53, 0.27), clamp(body * 1.4 + hair, 0.0, 1.0));
	tone = mix(tone, vec3(1.0, 0.72, 0.34), smoothstep(0.10, 0.26, middle));
	tone = mix(tone, vec3(1.0, 0.92, 0.66), smoothstep(0.12, 0.34, heart) * 0.92);
	// ปลายเปลวบางลงเหมือนสีน้ำที่พู่กันแห้ง
	float dry = smoothstep(0.05, 0.17, body - 0.10 * smoothstep(0.45, 1.0, at.y));
	ALBEDO = paint(tone + drag * 0.10) * 1.22;
	// โคนโค้งมนและแห้งหายไปบนหลังคา ไม่ตัดเป็นเส้นตรง
	float root = smoothstep(0.0, 0.13, at.y - 0.16 * at.x * at.x + hair * 0.16 + drag * 0.10);
	ALPHA = dry * root * mix(1.0, 0.84, smoothstep(0.35, 0.95, at.y));
}
