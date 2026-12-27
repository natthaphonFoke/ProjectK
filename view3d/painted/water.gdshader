shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled, diffuse_lambert_wrap;
// น้ำนิ่งแบบภาพวาด: ใกล้ฝั่งฟ้านวล ไกลออกไปฟ้าเข้มสด มีแค่จุดแดดเล็กๆ กับฟองขาวเป็นขีดสั้นรอบฝั่งและโคนไม้
// เงาสะท้อนของฝั่ง ป่า และบ้านลากลงมาตรงๆ เฉพาะริมน้ำ บ่อน้ำเป็นสีหยก

#include "painted.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D walls : filter_linear, repeat_disable;
// r ระยะถึงฝั่ง g เป็นบ่อ (Shores)
uniform sampler2D shores : filter_linear, repeat_disable;
uniform sampler2D feet : filter_linear, repeat_disable;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform bool is_hilly = false;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
varying vec2 place;

// ไล่สีจากริมฝั่งออกไปกลางน้ำ และสองสีของบ่อ
const vec3 NEAR = vec3(0.560, 0.745, 0.765);
const vec3 MIDDLE = vec3(0.395, 0.655, 0.715);
const vec3 DEEP = vec3(0.165, 0.545, 0.660);
const vec3 JADE = vec3(0.200, 0.520, 0.430);
const vec3 JADE_LIGHT = vec3(0.330, 0.640, 0.480);

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// เส้นลากแนวตั้งบนจอ ลายสุ่มเอียงไปข้างเดียวเสมอ จึงเฉลี่ยกับภาพกลับด้านของตัวเองให้ตั้งตรง
float drips(vec2 along, vec2 scale) {
	return (texture(noise, along * scale).r + texture(noise, vec2(-along.x, along.y) * scale + 0.37).r) * 0.5;
}

void fragment() {
	vec2 wall = texture(walls, cell_uv(place)).rg;
	float wet = wetness(cells, noise, place, cell_size, pad);
	float depth = behind_wall(wet, wall);
	float a = texture(noise, place * 0.045 + WIND * now * 0.004).r;
	float b = texture(noise, place * 0.071 - vec2(now * 0.003, now * 0.004)).r;
	// ห่างฝั่งกี่หน่วย
	float out_far = max((rounded(shores, place / cell_size + 0.5 + pad) * 10.0 - 0.5) * cell_size, 0.0);
	// น้ำลึกจริงแค่ไหนตรงนี้ คิดจากพื้นหาดเดียวกับที่เห็น ฟองจึงเกาะขอบน้ำพอดี
	float bed = is_hilly ? textureLod(heights, ((place / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(heights, 0)), 0.0).r : 0.0;
	float over = WATER_AT - min(bed, 0.0) + bank_drop(depth, wall.r);
	float out_near = clamp(over, 0.0, 0.7) * 1.9;
	float far = mix(mix(out_near, max(out_far, out_near), smoothstep(0.35, 0.7, over)), max((wall.g - 0.5) * 2.0 * cell_size - 0.12, 0.0), smoothstep(0.25, 0.75, wall.r));
	float calm = texture(shores, cell_uv(place)).g;

	// แกนตามจอแต่ติดอยู่กับน้ำ x ขวาง y ลึกเข้าไปในภาพ
	vec2 side = normalize(INV_VIEW_MATRIX[0].xz);
	vec2 deep = vec2(side.y, -side.x);
	vec2 along = vec2(dot(place, side), dot(place, deep));
	// เงาสะท้อนตั้งตรงบนจอเมื่อลากจากจุดนั้นมาหาคนมอง เส้นเดียวกันใช้ลายเดียวกันตลอดเส้น
	vec2 seen = place - CAMERA_POSITION_WORLD.xz;
	vec2 ahead = normalize(seen);
	vec3 look = -INV_VIEW_MATRIX[2].xyz;
	float middle_at = CAMERA_POSITION_WORLD.y * length(look.xz) / max(-look.y, 0.2);
	vec2 upright = vec2(dot(CAMERA_POSITION_WORLD.xz, side) + dot(seen, side) / max(dot(seen, deep), 1.0) * middle_at, along.y);
	float zoom = fwidth(along.x);
	float near_eye = 1.0 - smoothstep(0.06, 0.16, zoom);

	// ผิวนิ่ง: ใกล้ฝั่งฟ้านวล ไกลออกไปฟ้าเข้มสด รอยต่อเป็นหมอกสีกว้างๆ ไม่มีลายคลื่น
	float haze = (texture(noise, place * 0.0065 + 0.3).r - 0.5) * 14.0 + (texture(noise, place * 0.019 + 0.6).r - 0.5) * 3.0;
	float reach = far + haze * smoothstep(2.0, 12.0, far);
	vec3 color = mix(NEAR, MIDDLE, smoothstep(0.5, 9.0, reach));
	color = mix(color, DEEP, smoothstep(6.0, 22.0, reach));
	color = mix(color, mix(JADE, JADE_LIGHT, smoothstep(0.35, 0.65, texture(noise, place * 0.03).r)), calm);
	color = mix(color, color * vec3(0.98, 0.98, 1.06) + vec3(0.06, 0.02, 0.02), season.w);
	// เนื้อสีบนกระดาษบางๆ เห็นตอนมองใกล้
	color += (texture(noise, place * 0.55).r + texture(noise, place.yx * 0.9 + 0.2).r - 1.0) * 0.014 * near_eye;

	// เงาสะท้อน: มองย้อนเข้าไปหาฝั่งที่อยู่หลังจุดนี้ ลากลงมาตรงๆ
	float drag = smoothstep(0.38, 0.62, drips(upright, vec2(0.46, 0.030)));
	float shiver = (drag - 0.5) * 0.9;
	float bank = 1.0 - texture(cells, cell_uv(place + ahead * (1.1 + shiver))).r;
	float bank_far = 1.0 - texture(cells, cell_uv(place + ahead * (2.2 + shiver))).r;
	float wood = texture(cells, cell_uv(place + ahead * (3.6 + shiver * 2.0))).g + texture(cells, cell_uv(place + ahead * (6.4 + shiver * 2.5))).g * 0.6;
	float house = smoothstep(0.80, 0.98, texture(feet, cell_uv(place + ahead * (2.7 + shiver))).r) + smoothstep(0.80, 0.98, texture(feet, cell_uv(place + ahead * (4.3 + shiver * 1.5))).r) * 0.7;
	color = mix(color, color * vec3(0.80, 0.87, 0.84), clamp(bank * 0.6 + bank_far * 0.35, 0.0, 1.0) * mix(0.42, 0.66, drag));
	wood *= smoothstep(13.0, 1.0, far);
	color = mix(color, color * vec3(0.55, 0.78, 0.78), clamp(wood, 0.0, 1.0) * mix(0.27, 0.37, drag));
	float bars = smoothstep(0.47, 0.60, texture(noise, along * vec2(0.30, 1.0) + vec2(0.0, now * 0.012)).r);
	color = mix(color, vec3(0.86, 0.93, 0.94), clamp(house, 0.0, 1.0) * (bars * 0.20 + 0.10) * drag);

	// โคนตลิ่งและโคนไม้ละลายหายไปในน้ำ ไม่ตัดเป็นเส้น
	float foot = smoothstep(0.75, 0.0, far + shiver * 0.3);
	color = mix(color, mix(vec3(0.680, 0.715, 0.600), vec3(0.400, 0.520, 0.490), smoothstep(0.25, 0.75, wall.r)), foot * 0.55 * (1.0 - calm));

	// เกล็ดแดด: จุดขาวเล็กห่างๆ กลางน้ำ ค่อยๆ ติดดับ
	vec2 dot_at = along * vec2(0.46, 0.50);
	vec2 dot_id = floor(dot_at);
	float dot_seed = fract(sin(dot(dot_id, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 dot_in = (fract(dot_at) - 0.5 - (vec2(dot_seed, fract(dot_seed * 57.0)) - 0.5) * 0.8) * vec2(0.85, 1.0);
	float twinkle = smoothstep(-0.7, 0.3, sin(now * (0.3 + dot_seed * 0.5) + dot_seed * 40.0));
	float size = 0.016 + 0.016 * fract(dot_seed * 31.0);
	color = mix(color, vec3(0.97, 0.99, 0.98), smoothstep(size, size * 0.55, length(dot_in)) * step(0.30, dot_seed) * twinkle * near_eye * smoothstep(1.0, 2.5, far) * 0.95);

	// ฟองขาวเป็นขีดสั้นๆ เล็กๆ เกาะรอบฝั่ง แน่นที่โคนแล้วจางเร็ว ขยับเข้าออกช้าๆ
	float swell = sin(now * 0.6 + a * 9.0 + place.x * 0.12) * 0.07;
	float crumbs = texture(noise, along * vec2(0.26, 0.60) + vec2(now * 0.004, sin(now * 0.3) * 0.015)).r * 0.55
			+ texture(noise, along * vec2(0.80, 1.55) - vec2(now * 0.005, 0.0) + 0.37).r * 0.45;
	// บางช่วงฟองหนา บางช่วงแทบไม่มี
	float patchy = smoothstep(0.34, 0.62, b);
	float band = smoothstep(mix(0.7, 1.7, patchy), 0.10, far + swell);
	float foam = smoothstep(0.0, 0.03, crumbs - mix(0.70, 0.435, band)) * smoothstep(0.0, 0.10, band);
	// ไกลจนเห็นเศษไม่ชัด เหลือเป็นขอบขาวนวล
	foam = mix(band * band * 0.42, foam, 1.0 - smoothstep(0.07, 0.18, zoom));
	foam *= 1.0 - 0.80 * calm;
	color = mix(color, mix(vec3(0.965, 0.985, 0.975), vec3(0.960, 0.945, 0.900), smoothstep(0.6, 0.1, far) * (1.0 - smoothstep(0.25, 0.75, wall.r))), foam * 0.93);
	// น้ำแข็งบางริมฝั่ง
	color = mix(color, vec3(0.84, 0.91, 0.95), smoothstep(1.4, 0.7, far + (b - 0.5) * 1.6) * season.w * 0.8);

	ALBEDO = paint(max(color, vec3(0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	// ริมตื้นใสจนเห็นตลิ่งข้างใต้ บ่อน้ำทึบกว่า
	ALPHA = mix(mix(0.22, 1.0, smoothstep(0.0, 0.62, over)), 1.0, foam * smoothstep(-0.02, 0.05, over));
}
