shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled, diffuse_lambert_wrap;
// น้ำนิ่งแบบภาพวาด: ใกล้ฝั่งฟ้านวล ไกลออกไปฟ้าเข้มสด มีแค่จุดแดดเล็กๆ กับฟองขาวเป็นขีดสั้นรอบฝั่งและโคนไม้
// เงาสะท้อนของฝั่ง ป่า และบ้านลากลงมาตรงๆ เฉพาะริมน้ำ บ่อน้ำเป็นสีหยก

#include "painted.gdshaderinc"
#define UNDER_CLOUD 0.68
#include "sunlight.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D walls : filter_linear, repeat_disable;
// r ระยะถึงฝั่ง g เป็นบ่อ b น้ำไหลแรงแค่ไหน (Shores)
uniform sampler2D shores : filter_linear, repeat_disable;
// r ระยะขวางสายน้ำ g ระยะตามสายน้ำ b ฟองใต้น้ำตก (Currents) หน่วยเป็นช่อง
uniform sampler2D currents : filter_nearest, repeat_disable;
uniform sampler2D feet : filter_linear, repeat_disable;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform bool is_hilly = false;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
// เงาสะท้อนจริงของฉาก กลับหัวอยู่ (WaterMirror) mirror_at คือความสูงของผิวน้ำที่กระจกนี้ใช้ได้
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float mirror_at = -1000.0;
varying vec2 place;
varying float surface;

// ไล่สีจากริมฝั่งออกไปกลางน้ำ และสองสีของบ่อ
const vec3 NEAR = vec3(0.560, 0.745, 0.765);
const vec3 MIDDLE = vec3(0.395, 0.655, 0.715);
const vec3 DEEP = vec3(0.165, 0.545, 0.660);
const vec3 JADE = vec3(0.385, 0.625, 0.520);
const vec3 JADE_LIGHT = vec3(0.440, 0.680, 0.565);

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	surface = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

// เส้นลากแนวตั้งบนจอ ลายสุ่มเอียงไปข้างเดียวเสมอ จึงเฉลี่ยกับภาพกลับด้านของตัวเองให้ตั้งตรง
float drips(vec2 along, vec2 scale) {
	return (texture(noise, along * scale).r + texture(noise, vec2(-along.x, along.y) * scale + 0.37).r) * 0.5;
}

// ที่อยู่บนสายน้ำ เกลี่ยจากช่องรอบๆ ให้โค้งเรียบ
vec3 stream_at(vec2 spot) {
	ivec2 cell = ivec2(floor(spot));
	vec2 t = fract(spot);
	ivec2 most = textureSize(currents, 0) - 1;
	vec2 weight[3] = vec2[3]((1.0 - t) * (1.0 - t) * 0.5, 0.75 - (t - 0.5) * (t - 0.5), t * t * 0.5);
	vec3 sum = vec3(0.0);
	for (int j = 0; j < 3; j++) {
		for (int i = 0; i < 3; i++) {
			sum += texelFetch(currents, clamp(cell + ivec2(i - 1, j - 1), ivec2(0), most), 0).rgb * weight[i].x * weight[j].y;
		}
	}
	return sum;
}

// ขีดหญ้าใต้น้ำใส: เส้นอ่อนพลิ้วๆ ตั้งเรียงกันเป็นแถว คืนความเข้ม 0 ถึง 1
float blades(vec2 at, vec2 grid, float seed) {
	vec2 spot = at / grid;
	float lane = floor(spot.x);
	spot.y += fract(sin(lane * 12.9898 + seed) * 43758.5453) * 7.0;
	float id = fract(sin(dot(vec2(lane, floor(spot.y)), vec2(39.346, 11.135)) + seed) * 24634.6345);
	vec2 inner = fract(spot);
	float bend = sin(inner.y * 6.5 + id * 40.0 + now * 0.7) * 0.16 + (id - 0.5) * 0.45;
	float line = smoothstep(0.20 + 0.10 * id, 0.05, abs(inner.x - 0.5 - bend));
	return line * smoothstep(0.02, 0.22, inner.y) * smoothstep(0.98, 0.60, inner.y) * step(0.22, id);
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
	vec2 kind = texture(shores, cell_uv(place)).gb;
	float calm = kind.x;
	// แม่น้ำไหลไปทางเดียวกันทั้งสาย ลายทั้งหมดวาดบนแถบที่คลี่ตรงแล้ว
	// ชายน้ำไหลแหว่งเป็นปุยตามลายสุ่ม แล้วจางเข้าหาน้ำนิ่ง
	float flow = smoothstep(0.02, 0.90, kind.y + (texture(noise, place * 0.021 + 0.44).r - 0.5) * 0.55 * smoothstep(0.0, 0.25, kind.y) * smoothstep(0.95, 0.45, kind.y)) * (1.0 - season.w * 0.45);
	vec3 stream = vec3(0.0);
	vec2 run = vec2(0.0);
	if (flow > 0.0) {
		stream = stream_at(place / cell_size + 0.5 + pad);
		run = stream.xy * cell_size;
		run.y -= now * 1.05;
	}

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
	// บึงหน้าหนาวเป็นน้ำแข็งบางสีฟ้าซีด
	color = mix(color, vec3(0.600, 0.735, 0.760), season.w * calm * 0.72);
	// แดดสีเหลืองทำให้น้ำอมเขียว ชดเชยให้ยังเป็นสีฟ้า
	color *= mix(vec3(0.97, 1.00, 1.09), vec3(1.0, 1.0, 1.04), calm);
	// เนื้อสีบนกระดาษบางๆ เห็นตอนมองใกล้
	color += (texture(noise, place * 0.55).r + texture(noise, place.yx * 0.9 + 0.2).r - 1.0) * 0.014 * near_eye;

	// เงาสะท้อน: มองย้อนเข้าไปหาฝั่งที่อยู่หลังจุดนี้ ลากลงมาตรงๆ
	float drag = smoothstep(0.32, 0.68, drips(upright, vec2(0.46, 0.030)));
	float shiver = (drag - 0.5) * 0.9;
	float bank = 1.0 - texture(cells, cell_uv(place + ahead * (1.1 + shiver))).r;
	float bank_far = 1.0 - texture(cells, cell_uv(place + ahead * (2.2 + shiver))).r;
	float wood = texture(cells, cell_uv(place + ahead * (3.6 + shiver * 2.0))).g + texture(cells, cell_uv(place + ahead * (6.4 + shiver * 2.5))).g * 0.6;
	float house = smoothstep(0.80, 0.98, texture(feet, cell_uv(place + ahead * (2.7 + shiver))).r) + smoothstep(0.80, 0.98, texture(feet, cell_uv(place + ahead * (4.3 + shiver * 1.5))).r) * 0.7;
	float mirrored = 1.0 - smoothstep(0.1, 0.5, abs(surface - mirror_at));
	float guessed = 1.0 - mirrored;
	color = mix(color, color * vec3(0.80, 0.87, 0.84), guessed * clamp(bank * 0.6 + bank_far * 0.35, 0.0, 1.0) * mix(0.44, 0.60, drag));
	wood *= smoothstep(13.0, 1.0, far) * guessed;
	house *= guessed;
	color = mix(color, color * vec3(0.55, 0.78, 0.78), clamp(wood, 0.0, 1.0) * mix(0.24, 0.31, drag));
	float bars = smoothstep(0.47, 0.60, texture(noise, along * vec2(0.30, 1.0) + vec2(0.0, now * 0.012)).r);
	color = mix(color, vec3(0.86, 0.93, 0.94), clamp(house, 0.0, 1.0) * (bars * 0.20 + 0.10) * drag);

	// เงาสะท้อนจริง: ลากลงมาตรงๆ แล้วพลิ้วเป็นเส้นพู่กันแบบกอหญ้าในน้ำ ยิ่งไกลฝั่งยิ่งพลิ้ว
	if (mirrored > 0.0) {
		vec2 unit = 1.0 / max(zoom, 0.001) / VIEWPORT_SIZE;
		float loose = mix(0.45, 1.0, smoothstep(0.3, 5.0, far));
		float sway = texture(noise, along * vec2(0.060, 0.170) + vec2(0.0, now * 0.004)).r + texture(noise, along * vec2(0.150, 0.380) - vec2(now * 0.003, now * 0.006) + 0.31).r * 0.5 - 0.75;
		float pull = texture(noise, upright * vec2(0.300, 0.020) + 0.63).r - 0.5;
		vec2 at = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + vec2(sway * 1.25, pull * 2.6) * unit * loose;
		// เฉลี่ยหลายจุดตามแนวตั้ง เงาจึงเป็นรอยลากนุ่มๆ ไม่คมเหมือนกระจก
		vec4 seen_there = vec4(0.0);
		for (int i = 0; i < 5; i++) {
			vec2 off = vec2((float(i % 2) - 0.5) * 0.10, (float(i) - 2.0) * 0.17) * unit * loose;
			seen_there += texture(mirror, clamp(at + off, vec2(0.002), vec2(0.998))) * 0.2;
		}
		vec3 other = seen_there.rgb / max(seen_there.a, 0.05);
		float shown = seen_there.a * mirrored * (1.0 - season.w * 0.4);
		// ในบ่อสีของสิ่งที่สะท้อนอมหยก ยอดหญ้าที่โดนแดดเป็นเส้นสว่าง ในทะเลจางกว่า
		vec3 pond = mix(color * (0.82 + 0.40 * min(dot(other, vec3(0.30, 0.55, 0.15)), 0.62)), other * 0.70 + color * 0.30, 0.24);
		vec3 lake = mix(color * (0.84 + 0.32 * dot(other, vec3(0.30, 0.55, 0.15))), other, 0.16);
		color = mix(color, mix(lake, pond, calm), shown * mix(0.80, 1.0, calm) * (1.0 - 0.45 * flow));
	}
	if (calm > 0.01) {
		// น้ำใสจนเห็นหญ้าใต้น้ำ แน่นใกล้ฝั่ง เว้นเป็นผืนเรียบกลางบึง
		float grown_here = smoothstep(0.40, 0.58, texture(noise, place * 0.026 + 0.17).r + smoothstep(5.0, 0.8, far) * 0.16) * calm * (1.0 - smoothstep(0.09, 0.20, zoom));
		float pale = max(blades(along, vec2(0.21, 0.92), 3.0), blades(along + 0.37, vec2(0.17, 0.70), 8.0) * 0.8);
		float dark = blades(along + 0.71, vec2(0.25, 1.05), 21.0);
		color = mix(color, color * vec3(0.76, 0.88, 0.82), dark * grown_here * 0.55);
		color = mix(color, color * 0.55 + vec3(0.30, 0.42, 0.32), pale * grown_here * 0.55);
	}
	// น้ำทะเลใกล้ฝั่งมีขีดพู่กันแนวตั้งจางๆ เหมือนแสงสะท้อนพลิ้ว
	float shimmer = smoothstep(5.5, 0.8, far) * (1.0 - calm) * (1.0 - flow) * (1.0 - smoothstep(0.09, 0.20, zoom));
	if (shimmer > 0.01) {
		color = mix(color, color * 0.86 + vec3(0.135, 0.150, 0.145), blades(upright + 0.13, vec2(0.17, 0.62), 5.0) * shimmer * 0.36);
		color = mix(color, color * vec3(0.90, 0.95, 0.96), blades(upright + 0.57, vec2(0.21, 0.74), 13.0) * shimmer * 0.30);
	}
	// สาหร่ายใบยาวใต้น้ำตื้น ลู่ไปตามน้ำแล้วส่ายช้าๆ ใต้น้ำตกกับกลางสายไม่มี
	if (flow > 0.0) {
		vec2 bed = stream.xy * cell_size;
		bed.x += sin(bed.y * 1.3 - now * 1.4 + texture(noise, bed * 0.05).r * 9.0) * 0.045;
		float weedy = smoothstep(0.50, 0.62, texture(noise, bed * vec2(0.085, 0.034) + 0.31).r + smoothstep(2.6, 0.5, far) * 0.13);
		weedy *= flow * (1.0 - smoothstep(0.1, 0.6, stream.z)) * (1.0 - smoothstep(0.08, 0.20, zoom)) * (1.0 - 0.8 * season.w);
		color = mix(color, vec3(0.215, 0.400, 0.330), max(blades(bed, vec2(0.17, 1.80), 31.0), blades(bed + 0.23, vec2(0.21, 1.45), 57.0)) * weedy * 0.62);
		color = mix(color, vec3(0.470, 0.640, 0.400), blades(bed + 0.41, vec2(0.15, 1.50), 44.0) * weedy * 0.55);
	}
	// น้ำไหล: ริ้วพู่กันยาวตามสายน้ำ เข้ม นวล และขีดขาวห่างๆ ใต้น้ำตกขาวถี่
	if (flow > 0.0) {
		float wide = texture(noise, run * vec2(0.21, 0.030)).r;
		float thin = texture(noise, run * vec2(0.62, 0.075) + vec2(0.4, now * 0.012)).r;
		float hair = texture(noise, run * vec2(1.30, 0.150) + 0.7).r;
		float ribbon = wide * 0.55 + thin * 0.45;
		// ยิ่งใกล้น้ำนิ่ง ริ้วยิ่งบางและห่าง ไม่ใช่แค่จางลงทั้งแผ่น
		float sparse = (1.0 - flow) * (1.0 - flow);
		float froth = smoothstep(0.0, 1.0, stream.z);
		float seen_near = 1.0 - smoothstep(0.10, 0.24, zoom);
		color = mix(color, color * vec3(0.76, 0.88, 0.90), smoothstep(0.50, 0.43, ribbon + sparse * 0.055) * smoothstep(0.0, 0.8, flow) * 0.36);
		color = mix(color, color * 0.55 + vec3(0.315, 0.405, 0.395), smoothstep(0.510, 0.575, ribbon + froth * 0.05 - sparse * 0.050) * smoothstep(0.0, 0.8, flow) * 0.36);
		color = mix(color, vec3(0.930, 0.980, 0.965), smoothstep(0.640, 0.668, thin * 0.62 + hair * 0.38 + froth * 0.105 - sparse * 0.050) * smoothstep(0.25, 0.95, flow) * mix(0.22, 0.62, seen_near));
		// ใบไม้กับกลีบดอกลอยตามน้ำมาห่างๆ
		vec2 leaf_at = run * vec2(0.62, 0.34);
		vec2 leaf_id = floor(leaf_at);
		float leaf = fract(sin(dot(leaf_id, vec2(41.31, 17.77))) * 9631.17);
		vec2 leaf_in = (fract(leaf_at) - vec2(0.25 + 0.5 * fract(leaf * 71.0), 0.25 + 0.5 * fract(leaf * 37.0))) / vec2(0.62, 0.34);
		float spin = leaf * 40.0 + sin(now * 0.8 + leaf * 60.0) * 0.6;
		leaf_in = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * leaf_in * vec2(1.0, 1.9);
		vec3 leaf_color = mix(mix(vec3(0.40, 0.62, 0.25), vec3(0.93, 0.66, 0.72), season.x * step(0.5, fract(leaf * 13.0))), vec3(0.86, 0.50, 0.24), season.z);
		color = mix(color, leaf_color, smoothstep(0.135, 0.105, length(leaf_in)) * step(leaf, 0.16) * step(0.6, flow) * seen_near * (1.0 - season.w));
	}
	// น้ำนิ่งมีริ้วนวลยาวแบบเดียวกับน้ำไหลแต่จางมาก สองส่วนจึงเป็นผิวเดียวกัน
	float still_ribbon = texture(noise, along * vec2(0.055, 0.34) + vec2(now * 0.010, 0.0)).r * 0.6 + texture(noise, along * vec2(0.12, 0.80) - vec2(now * 0.014, 0.0) + 0.23).r * 0.4;
	float open_water = (1.0 - calm) * (1.0 - flow) * smoothstep(1.2, 4.0, far) * (1.0 - season.w * 0.5);
	color = mix(color, color * vec3(0.80, 0.90, 0.92), smoothstep(0.50, 0.42, still_ribbon) * open_water * 0.30);
	color = mix(color, color * 0.62 + vec3(0.265, 0.340, 0.335), smoothstep(0.515, 0.590, still_ribbon) * open_water * 0.30);
	// กลางบึงเป็นระลอกเส้นนอนเล็กๆ สว่างกว่าผิวน้ำนิดเดียว
	float ripple = smoothstep(0.53, 0.66, texture(noise, along * vec2(0.42, 1.90) + vec2(now * 0.006, 0.0)).r);
	color += vec3(0.075, 0.080, 0.070) * ripple * calm * smoothstep(1.5, 4.5, far) * (1.0 - smoothstep(0.10, 0.22, zoom));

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
	color = mix(color, vec3(0.97, 0.99, 0.98), smoothstep(size, size * 0.55, length(dot_in)) * step(0.30, dot_seed) * twinkle * near_eye * (1.0 - flow) * smoothstep(1.0, 2.5, far) * 0.95);

	// ฟองขาวเป็นขีดสั้นๆ เล็กๆ เกาะรอบฝั่ง แน่นที่โคนแล้วจางเร็ว ขยับเข้าออกช้าๆ
	float swell = sin(now * 0.6 + a * 9.0 + place.x * 0.12) * 0.07;
	float crumbs = texture(noise, along * vec2(0.26, 0.60) + vec2(now * 0.004, sin(now * 0.3) * 0.015)).r * 0.55
			+ texture(noise, along * vec2(0.80, 1.55) - vec2(now * 0.005, 0.0) + 0.37).r * 0.45;
	// ฟองริมแม่น้ำถูกน้ำพาไปตามฝั่ง
	if (flow > 0.0) {
		crumbs = mix(crumbs, texture(noise, run * vec2(0.80, 0.17)).r * 0.55 + texture(noise, run * vec2(1.70, 0.42) + 0.37).r * 0.45, flow);
	}
	// บางช่วงฟองหนา บางช่วงแทบไม่มี
	float patchy = smoothstep(0.34, 0.62, b);
	float band = smoothstep(mix(0.8, 2.3, patchy), 0.10, far + swell);
	float foam = smoothstep(0.0, 0.03, crumbs - mix(0.70, 0.435, band)) * smoothstep(0.0, 0.10, band);
	// ไกลจนเห็นเศษไม่ชัด เหลือเป็นขอบขาวนวล
	foam = mix(band * band * 0.42, foam, 1.0 - smoothstep(0.07, 0.18, zoom));
	foam *= (1.0 - 0.80 * calm) * (1.0 - 0.35 * flow);
	color = mix(color, mix(vec3(0.965, 0.985, 0.975), vec3(0.960, 0.945, 0.900), smoothstep(0.6, 0.1, far) * (1.0 - smoothstep(0.25, 0.75, wall.r))), foam * 0.93);
	// น้ำแข็งบางริมฝั่ง
	color = mix(color, vec3(0.84, 0.91, 0.95), smoothstep(1.4, 0.7, far + (b - 0.5) * 1.6) * season.w * 0.8);

	ALBEDO = paint(max(color, vec3(0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	// ริมตื้นใสจนเห็นตลิ่งข้างใต้ บ่อน้ำทึบกว่า
	ALPHA = mix(mix(0.22, 1.0, smoothstep(0.0, 0.62, over)), 1.0, foam * smoothstep(-0.02, 0.05, over));
}
