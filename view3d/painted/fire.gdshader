shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// เปลวไฟที่ไหลขึ้นไม่หยุด: ร้อนสว่างที่โคน เย็นลงเป็นส้มแล้วบางใสหายไป ปลายขาดเป็นริ้ว
// ไม่มีขอบคมและไม่แบ่งสีเป็นชั้น มีรอยพู่กันจางๆ ให้เข้ากับภาพของเกม
// แผ่นหันหากล้องเอง โคนแผ่นจมอยู่ในหลังคา

#include "painted.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// เลขสุ่มของแผ่น และแรงไฟ 0 ถึง 1
instance uniform float seed = 0.0;
instance uniform float heat = 1.0;

void vertex() {
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.55));
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + (right * VERTEX.x + up * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

float grain(vec2 at) {
	return textureLod(noise, at + seed * 0.37, 0.0).r;
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// ลมร้อนพาเปลวส่ายไปมา ยิ่งสูงยิ่งส่าย
	float sway = sin(at.y * 4.2 - now * 3.0 + seed) * 0.5 + sin(at.y * 7.5 - now * 4.7 + seed * 2.0) * 0.25;
	float x = at.x + sway * 0.16 * at.y;
	// กระแสที่ม้วนตัว: ใช้ลายใหญ่บิดลายเล็กก่อน เปลวจึงโค้งพลิ้วไม่เป็นก้อน
	float swirl = grain(vec2(x * 0.16, at.y * 0.10 - now * 0.11)) - 0.5;
	vec2 flow = vec2(x + swirl * 0.75 * at.y, at.y);
	float wide = grain(vec2(flow.x * 0.27, flow.y * 0.115 - now * 0.17));
	float lick = grain(vec2(flow.x * 0.62 + 0.3, flow.y * 0.20 - now * 0.31));
	float wisp = grain(vec2(flow.x * 1.30 + 0.6, flow.y * 0.36 - now * 0.46));
	float curl = (wide - 0.5) * 1.9 + (lick - 0.5) * 1.15 + (wisp - 0.5) * 0.45;
	// ทรงรวม: กว้างที่โคน สอบขึ้นไปหาปลาย
	float girth = 0.80 * pow(max(1.0 - at.y, 0.0), 0.80) + 0.02;
	float body = 1.0 - pow(abs(flow.x) / girth, 1.7);
	float hot = body * 0.95 + 0.42 - at.y * 1.34 + curl * (0.22 + 1.05 * at.y);
	hot *= smoothstep(1.0, 0.72, at.y);
	// สีไล่ต่อเนื่องตามความร้อน
	float t = clamp(hot - 0.42 * at.y, 0.0, 1.25);
	vec3 tone = mix(vec3(0.80, 0.27, 0.20), vec3(0.95, 0.45, 0.20), smoothstep(0.02, 0.34, t));
	tone = mix(tone, vec3(1.0, 0.69, 0.30), smoothstep(0.26, 0.66, t));
	tone = mix(tone, vec3(1.0, 0.90, 0.62), smoothstep(0.58, 1.10, t));
	float brush = texture(noise, vec2(x * 0.9 + seed, at.y * 0.26 - now * 0.25)).r - 0.5;
	ALBEDO = paint(tone + brush * 0.10) * 1.25;
	float root = smoothstep(0.0, 0.20, at.y - 0.12 * at.x * at.x + (lick - 0.5) * 0.10);
	ALPHA = smoothstep(0.03, 0.46, hot) * root * smoothstep(1.0, 0.80, abs(at.x)) * mix(0.96, 0.62, smoothstep(0.30, 0.90, at.y));
}
