shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// พื้นแบบภาพวาด ข้อมูลช่องเหมือน ../ground.gdshader

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
// r ทางเดิน ค่ามากคือกลางทาง ลดหนึ่งต่อหนึ่งช่อง ละเอียดกว่า cells  g ผิวทาง 0 ดินย่ำ 0.42 กรวด 1 ปูหิน
uniform sampler2D walls : filter_linear, repeat_disable;
uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D paved : filter_linear, repeat_disable;
uniform sampler2D paving_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// ลายดินที่วาดด้วยรอยพู่กัน: r ดินบนพื้นราบ g หน้าตลิ่ง b หินที่ฝังในตลิ่ง a ขีดพู่กันเล็กๆ (tools/ground/soil.py)
uniform sampler2D soil_paint : filter_linear_mipmap_anisotropic, repeat_enable;
const float SOIL_TILE = 5.0;
const float BANK_TILE = 4.2;
// 1 ใต้ฐานของบ้านและของที่ตั้งอยู่ ลดหนึ่งต่อหนึ่งช่อง (Footings)
uniform sampler2D feet : filter_linear, repeat_disable;
// แผ่นหินแต่ละแผ่นใน paving_paint: rg ทางไปกลางแผ่น b ระยะถึงขอบ a เลขประจำแผ่น (tools/ground/slabs.py)
uniform sampler2D slabs : filter_nearest, repeat_enable;
// ย่อให้ก้อนใหญ่สุดเล็กกว่าตัวคนชัดเจน สามค่านี้กับ PAVE_TILE ต้องย่อพร้อมกัน
const float SLAB_TILE = 1.65;
const float SLAB_REACH = 0.61875;
const float PAVE_TILE = 3.3;
const vec2 SLAB_SEAM = vec2(0.5789, 0.5651);
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
uniform float grid = 0.0;
// r ทราย b ความสูงของหญ้า (Soils)
uniform sampler2D soils : filter_linear, repeat_disable;
// 1 กลางลำธาร 0 ห่างหนึ่งช่อง
uniform sampler2D brooks : filter_linear, repeat_disable;
const float STONE = 0.40;
// ถนนหินเมือง: ความลึกของแถว ช่วงโค้งหนึ่งช่วงกว้างเท่าไร มีกี่ก้อน และโค้งขึ้นเท่าไร (เมตร)
const float COBBLE = 0.27;
const float ARC_WIDE = 1.9;
const float ARC_STONES = 7.0;
const float ARC_RISE = 0.34;
uniform bool is_hilly = false;
// r หน้าหินของผา g ลงมาจากขอบบนแค่ไหน (Relief.crags)
uniform sampler2D crags : filter_linear, repeat_disable;
// หิมะบนยอดเขาเริ่มที่ความสูงนี้
const float SNOW_LINE = 14.0;
varying vec2 place;
varying vec3 where;
// ความชันของตลิ่งที่ยุบลงหาน้ำ แกน xz ชี้ออกน้ำ และความสูงจริงหลังยุบ
varying vec3 bank_way;
varying float sunk;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

// ก้อนของถนนหินที่จุดนี้: xy ห่างจากกลางก้อนเทียบกับครึ่งก้อน z 1 คือขอบก้อน w เลขสุ่มของก้อน
vec4 arc_stone(vec2 at) {
	float arc = floor(at.x / ARC_WIDE);
	float u = fract(at.x / ARC_WIDE);
	float deep = (at.y + ARC_RISE * 4.0 * u * (1.0 - u) + arc * 0.11) / COBBLE;
	float row = floor(deep);
	vec2 seed = vec2(row, arc);
	// แต่ละแถวเริ่มเหลื่อมกัน ก้อนกว้างไม่เท่ากัน
	float x = u * ARC_STONES + (fract(row * 0.5) - 0.25) * 0.9;
	float id = floor(x);
	float left = id + (fract(sin(dot(vec3(seed, id), vec3(127.1, 311.7, 74.7))) * 43758.5453) - 0.5) * 0.34;
	float right = id + 1.0 + (fract(sin(dot(vec3(seed, id + 1.0), vec3(127.1, 311.7, 74.7))) * 43758.5453) - 0.5) * 0.34;
	if (x < left) {
		right = left;
		id -= 1.0;
		left = id + (fract(sin(dot(vec3(seed, id), vec3(127.1, 311.7, 74.7))) * 43758.5453) - 0.5) * 0.34;
	} else if (x > right) {
		left = right;
		id += 1.0;
		right = id + 1.0 + (fract(sin(dot(vec3(seed, id + 1.0), vec3(127.1, 311.7, 74.7))) * 43758.5453) - 0.5) * 0.34;
	}
	float pick = fract(sin(dot(vec3(seed, id), vec3(269.5, 183.3, 246.1))) * 43758.5453);
	vec2 off = vec2((x - (left + right) * 0.5) / ((right - left) * 0.5), (deep - row - 0.5) * 2.0) * (1.06 + 0.10 * pick);
	vec2 curved = pow(abs(off), vec2(3.2));
	return vec4(off, pow(curved.x + curved.y, 1.0 / 3.2), pick);
}

// ก้อนหินที่ใกล้ที่สุด: xy กลางก้อน z ระยะถึงร่องระหว่างก้อน w เลขสุ่มของก้อน
vec4 nearest_stone(vec2 at) {
	vec2 cell = floor(at);
	vec2 best = vec2(0.0);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 id = cell + vec2(float(x), float(y));
			vec2 pick = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5453);
			vec2 middle_of = id + 0.5 + (pick - 0.5) * 0.62;
			float far = length((at - middle_of) * vec2(1.0, 1.12));
			if (far < first) {
				second = first;
				first = far;
				best = middle_of;
			} else if (far < second) {
				second = far;
			}
		}
	}
	return vec4(best, second - first, fract(sin(dot(best, vec2(12.9898, 78.233))) * 43758.5453));
}

float dip(vec2 at) {
	vec2 wall = textureLod(walls, cell_uv(at), 0.0).rg;
	return bank_drop(behind_wall(wetness(cells, noise, at, cell_size, pad), wall), wall.r);
}

// ลายจากสามด้านผสมตามความเอียง ผืนชันจึงไม่ยืด
vec4 bank_paint(vec3 at, vec3 way) {
	vec3 part = pow(abs(way), vec3(4.0));
	part /= part.x + part.y + part.z;
	vec4 side_x = texture(soil_paint, vec2(at.z, -at.y) / BANK_TILE);
	vec4 side_z = texture(soil_paint, vec2(at.x + 1.7, -at.y) / BANK_TILE);
	vec4 flat_on = texture(soil_paint, at.xz / BANK_TILE + 0.37);
	return side_x * part.x + side_z * part.z + flat_on * part.y;
}

// ลายจุดสามด้าน แต่ละด้านไม่ยืดตามความชัน
float around(vec3 at, vec3 part, float often) {
	return texture(noise, at.zy * often).r * part.x + texture(noise, at.xy * often + 0.31).r * part.z + texture(noise, at.xz * often + 0.17).r * part.y;
}

// หินก้อนใหญ่มน: ด้านรับแสงเทานวล ด้านเงาเทาอมม่วง ร่องเข้มเป็นริ้วโค้ง โคนอมเขียว
vec3 boulder_paint(vec3 at, vec3 way, float down, float big) {
	// ภูเขาลายใหญ่กว่าหน้าผาเตี้ย
	at *= big;
	vec3 part = pow(abs(way), vec3(3.0));
	part /= part.x + part.y + part.z;
	float mass = around(at, part, 0.045);
	float blot = around(at + 11.0, part, 0.13);
	float grit = around(at + 5.0, part, 0.62);
	float lit = 0.5 + 0.5 * dot(way, painted_sun());
	lit = lit * 0.75 + (mass - 0.5) * 0.9 + (blot - 0.5) * 0.55 + (grit - 0.5) * 0.20 + 0.10;
	// รอยพู่กันลากลงตามทางน้ำไหล
	float run = (texture(noise, vec2(at.z * 0.40, at.y * 0.075)).r * part.x + texture(noise, vec2(at.x * 0.40 + 0.31, at.y * 0.075)).r * part.z) / max(part.x + part.z, 0.05);
	lit += (run - 0.5) * 0.55 * (1.0 - part.y);
	vec3 color = mix(vec3(0.560, 0.550, 0.560), vec3(0.675, 0.660, 0.640), smoothstep(0.24, 0.56, lit));
	color = mix(color, vec3(0.790, 0.768, 0.728), smoothstep(0.52, 0.88, lit));
	// แถบม่วงเทาเป็นริ้วแนวตั้ง
	color = mix(color, vec3(0.555, 0.540, 0.570), smoothstep(0.56, 0.64, run * 0.7 + blot * 0.3) * (1.0 - part.y) * 0.55);
	// ร่องระหว่างก้อน ขอบหนึ่งคมขอบหนึ่งจาง
	float seam = around(at + vec3(3.0, 0.0, 8.0), part, 0.052) - 0.5 + (blot - 0.5) * 0.20;
	color *= 1.0 - 0.22 * smoothstep(seam > 0.0 ? 0.03 : 0.11, 0.0, abs(seam)) * smoothstep(0.35, 0.60, mass + (grit - 0.5) * 0.4);
	// ตีนหินอมเขียวมะกอก ขึ้นเป็นเส้นๆ
	color = mix(color, color * vec3(0.86, 0.94, 0.68), smoothstep(0.52, 0.86, down + (blot - 0.5) * 0.7 + (run - 0.5) * 0.9) * 0.80);
	return color * LESS_YELLOW;
}

// ทางดินที่คนเดินมานาน: กลางทางอัดแน่นเรียบสีอ่อน มีริ้วยาวตามแนวทาง รอยเท้าตื้นๆ เม็ดกรวด และขอบเป็นดินร่วนสีเข้ม
// deep คือระยะจากขอบถึงกลางทาง (ค่า r ของ roads) ริ้วจึงโค้งตามทางเอง
vec3 trodden_earth(float deep, float cloud, float stroke, vec2 brush) {
	float along = dot(place, vec2(0.71, 0.70));
	float streak = texture(noise, vec2(deep * 1.7 + 0.13, along * 0.035)).r * 0.6 + texture(noise, vec2(deep * 4.1 + 0.57, along * 0.06)).r * 0.4;
	float packed = smoothstep(0.44, 0.64, deep + (stroke - 0.5) * 0.22);
	vec3 soil = mix(vec3(0.545, 0.415, 0.300), vec3(0.700, 0.560, 0.415), smoothstep(0.34, 0.62, cloud * 0.55 + streak * 0.45));
	soil = mix(soil * vec3(0.90, 0.88, 0.86), mix(soil, vec3(0.775, 0.645, 0.495), 0.45), packed);
	soil *= 1.0 + (streak - 0.5) * 0.62 + brush.x * 0.55 + brush.y * 0.60;
	// ไกลจนมองไม่เห็นเม็ดแล้วไม่ต้องวาด
	float near_by = 1.0 - smoothstep(0.05, 0.14, fwidth(place.x) + fwidth(place.y));
	if (near_by > 0.0) {
		// รอยเท้าตื้นๆ ด้านบนซ้ายเป็นเงา ด้านล่างขวารับแสง
		vec2 at = place / 0.62;
		vec4 step_at = nearest_stone(at);
		float turn = step_at.w * 6.283;
		vec2 off = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (at - step_at.xy) * vec2(1.0, 1.9);
		float dent = (1.0 - smoothstep(0.20, 0.36, length(off))) * step(0.45, step_at.w) * packed;
		soil *= 1.0 + dent * (dot(at - step_at.xy, vec2(0.55, 0.83)) * 0.75 - 0.07) * near_by;
		// เม็ดดินกับกรวดเล็ก
		float grit = texture(noise, place * 2.7 + 0.41).r;
		soil *= 1.0 + near_by * (0.10 * smoothstep(0.60, 0.70, grit) - 0.13 * smoothstep(0.40, 0.30, grit));
		vec2 bit_at = place / 0.19;
		vec4 bit = nearest_stone(bit_at);
		vec2 out_from = bit_at - bit.xy;
		float size = (0.16 + 0.16 * fract(bit.w * 17.0)) * step(mix(0.72, 0.88, packed), bit.w);
		soil = mix(soil, soil * 0.66, near_by * smoothstep(size + 0.10, size, length(out_from - vec2(0.06, 0.09))) * step(0.01, size));
		soil = mix(soil, mix(vec3(0.66, 0.60, 0.54), vec3(0.80, 0.74, 0.66), fract(bit.w * 7.0)) * (1.0 + dot(out_from, vec2(-0.55, -0.83)) * 0.5), near_by * smoothstep(size, size - 0.06, length(out_from)) * step(0.01, size));
	}
	return paint(soil);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = world.xz;
	where = world;
	vec2 wall = textureLod(walls, cell_uv(place), 0.0).rg;
	float wet = behind_wall(wetness(cells, noise, place, cell_size, pad), wall);
	sunk = bank_drop(wet, wall.r);
	VERTEX.y += popped(place) - sunk;
	bank_way = vec3(0.0, 1.0, 0.0);
	if (wet > 0.20 && wet < 0.995) {
		vec2 fall = vec2(dip(place + vec2(0.3, 0.0)) - dip(place - vec2(0.3, 0.0)), dip(place + vec2(0.0, 0.3)) - dip(place - vec2(0.0, 0.3))) / 0.6;
		bank_way = normalize(vec3(fall.x, 1.0, fall.y));
	}
}

void fragment() {
	float broad = texture(noise, place * 0.011).r;
	float middle = texture(noise, place * 0.06).r;
	float fine = texture(noise, place * 0.31).r;
	// รอยพู่กันลากยาว
	float stroke = texture(noise, vec2(dot(place, vec2(0.8, 0.6)) * 0.10, dot(place, vec2(-0.6, 0.8)) * 0.26)).r;
	vec2 wobble = (vec2(middle, texture(noise, place.yx * 0.06 + 0.37).r) - 0.5) * 1.5;
	vec4 near = texture(cells, cell_uv(place + wobble));

	vec4 soil = texture(soils, cell_uv(place + wobble * 0.8));
	vec2 wall = texture(walls, cell_uv(place)).rg;
	soil.rg *= 1.0 - smoothstep(0.1, 0.7, wall.r);
	vec3 grass = meadow(broad, middle, soil.b, dapple(noise, place)) * (0.90 + 0.14 * stroke);
	vec3 forest = paint(mix(vec3(0.33, 0.50, 0.38), vec3(0.44, 0.52, 0.34), smoothstep(0.4, 0.65, middle))) * (0.72 + 0.5 * stroke);
	// ลานหินเป็นกรวดซีดสลับหย่อมหญ้า
	vec3 rock = paint(mix(vec3(0.60, 0.59, 0.585), vec3(0.735, 0.71, 0.665), smoothstep(0.35, 0.65, stroke)));
	rock = mix(rock, grass * 0.95, smoothstep(0.50, 0.57, middle * 0.6 + fine * 0.4));
	// ดินและทรายสีน้ำตาลอมส้มเรียบนุ่มเหมือนพ่นสี มีเม็ดละเอียดกับรอยขูดจางๆ
	float patches = stroke * 0.55 + fine * 0.45;
	float cloud = middle * 0.6 + stroke * 0.4;
	float grain = texture(noise, place * 1.35).r - 0.5;
	vec2 brush = texture(soil_paint, place / SOIL_TILE).ra - 0.5;
	// ขีดพู่กันแน่นตรงที่ดินเข้ม บางตรงที่ดินสว่าง
	float ticks = brush.y * mix(0.95, 0.45, smoothstep(0.36, 0.62, cloud));
	vec3 mottle = LESS_YELLOW * vec3(1.03, 1.03, 1.11) * (1.0 + grain * 0.06 + brush.x * 0.80) * (1.0 + ticks * vec3(0.90, 1.0, 1.05));
	vec3 dirt = paint(mix(vec3(0.640, 0.530, 0.455), vec3(0.740, 0.635, 0.550), smoothstep(0.32, 0.66, cloud))) * mottle;
	vec3 stone = texture(paving_paint, place / PAVE_TILE).rgb;
	stone = mix(vec3(dot(stone, vec3(0.3, 0.6, 0.1))), stone, 0.35) * vec3(1.02, 1.0, 1.02);
	vec3 sand = paint(mix(vec3(0.755, 0.650, 0.545), vec3(0.860, 0.760, 0.640), smoothstep(0.32, 0.66, cloud))) * mottle;
	vec3 loam = paint(mix(vec3(0.700, 0.590, 0.490), vec3(0.785, 0.680, 0.575), smoothstep(0.32, 0.66, cloud))) * mottle;

	vec3 color = mix(grass, forest, smoothstep(0.3, 0.65, near.g));
	color = mix(color, rock, smoothstep(0.35, 0.6, near.b));
	// ขอบหญ้ากับดินค่อยๆ จางเข้าหากัน ใบหญ้าเป็นตัวแทรกให้
	float ragged = (fine - 0.5) * 0.30 + (stroke - 0.5) * 0.35;
	float sandy = soil.r + ragged * 0.6;
	color = mix(color, sand, smoothstep(0.16, 0.56, sandy));
	// ตลิ่งลำธารเล็กเป็นดินชื้นปนกรวด ท้องน้ำเข้ม
	float brook = texture(brooks, cell_uv(place)).r;
	color = mix(color, mix(dirt * vec3(0.70, 0.68, 0.64), rock, step(0.52, fine)), smoothstep(0.46, 0.56, brook + ragged * 0.30));
	color = mix(color, paint(vec3(0.42, 0.52, 0.52)), smoothstep(0.72, 0.80, brook));
	float steep = 0.0;
	vec3 facet = vec3(0.0, 1.0, 0.0);
	vec3 lie = normalize(vec3(lumps(noise, place), 1.0).xzy);
	float peak_snow = 0.0;
	if (is_hilly) {
		// หน้าผาเป็นหินผิวมน แถบชั้นหินตามแนวนอน
		facet = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		steep = smoothstep(0.80, 0.68, facet.y + (stroke - 0.5) * 0.14);
		lie = normalize(vec3(clamp(facet.xz / max(facet.y, 0.4), vec2(-0.32), vec2(0.32)) * SWELL + lumps(noise, place), 1.0).xzy);
	}
	color = rolled(color, lie, smoothstep(0.16, 0.56, sandy));
	if (is_hilly) {
		vec2 fell = texture(crags, ((place / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(crags, 0))).rg;
		// หน้าหินกลืนกับหญ้าเป็นขอบแหว่ง ภูเขาเป็นหินล้วน
		float stony = smoothstep(0.42, 0.62, fell.r + (fine - 0.5) * 0.50 + (stroke - 0.5) * 0.45 + (0.82 - facet.y) * 0.8);
		float mount = smoothstep(5.0, 6.5, where.y) * steep;
		stony *= smoothstep(0.97, 0.90, facet.y + (fine - 0.5) * 0.06);
		vec3 crag = boulder_paint(where, facet, fell.g * (1.0 - mount), mix(1.0, 0.42, smoothstep(5.0, 6.5, where.y)));
		// ตลิ่งลาดเป็นหญ้าผืนเดียวกับทุ่ง มีดินโผล่เป็นปื้นเบาๆ
		vec3 bank = rolled(grass, lie, 0.0);
		bank = mix(bank, loam * 0.92, smoothstep(0.56, 0.70, middle * 0.6 + fine * 0.4) * 0.55);
		color = mix(color, bank, steep * (1.0 - mount));
		steep = max(mount, stony);
		color = mix(color, paint(crag), steep);
		float above = where.y - SNOW_LINE + (middle - 0.5) * 4.0 + (broad - 0.5) * 5.0;
		float high = smoothstep(-6.6, -4.6, above);
		// เหนือแนวต้นไม้หญ้าบางลงเป็นหิน แล้วเป็นหิมะบนที่ไม่ชันนัก
		color = mix(color, paint(crag * 1.04), high);
		// หิมะค้างบนไหล่ที่ไม่ชัน หน้าผาชันเห็นหิน
		peak_snow = smoothstep(-2.0, 2.0, above) * smoothstep(0.42, 0.56, facet.y + clamp(above * 0.012, 0.0, 0.12) + (middle - 0.5) * 0.34 + (fine - 0.5) * 0.12);
	}
	// ตลิ่งดินโค้งมน รอยพู่กันลากลงน้ำ โคนตลิ่งเปียกเข้ม ตรงที่เป็นหาดเป็นทราย
	float shore = behind_wall(wetness(cells, noise, place, cell_size, pad), wall);
	vec3 real = vec3(where.x, where.y - sunk, where.z);
	vec3 way_down = normalize(bank_way + vec3(facet.x, 0.0, facet.z) * step(0.0, facet.y) * 0.7);
	vec4 clay = bank_paint(real, way_down);
	// หาดทรายสีน้ำตาลอมชมพู แสงเงาเป็นปื้นกว้าง มีรอยขูดบางๆ กับเม็ดทราย ใกล้น้ำเปียกเข้มขึ้นนิดเดียว
	float hang = texture(noise, vec2(dot(place, vec2(0.7, 0.7)), dot(place, vec2(-0.7, 0.7))) * 0.62 + 0.4).r;
	float above_water = real.y - WATER_AT;
	float near_sea = smoothstep(0.95, 0.70, soil.a);
	float lip = beach_at(noise, place, real.y + (hang - 0.5) * 0.16 + (middle - 0.5) * 0.35, near_sea, wall.r);
	float shade = smoothstep(0.36, 0.64, texture(noise, place * 0.052 + 0.19).r * 0.75 + hang * 0.25);
	vec3 beach = mix(vec3(0.725, 0.615, 0.520), vec3(0.865, 0.755, 0.630), shade);
	float scratch = texture(soil_paint, place * vec2(0.23, 0.17) + 0.21).r;
	beach *= LESS_YELLOW * (0.92 + 0.16 * clay.r + 0.26 * (scratch - 0.5));
	beach *= 1.0 + (clay.a - 0.5) * mix(1.05, 0.40, shade) * vec3(0.90, 1.0, 1.05);
	float speck = texture(noise, place * 2.9 + 0.5).r;
	beach *= 1.0 - 0.05 * smoothstep(0.62, 0.72, speck);
	beach = paint(mix(beach, beach * vec3(0.88, 0.89, 0.91), smoothstep(0.30, 0.02, above_water)));
	float dry = 1.0 - steep * 0.8;
	color = mix(color, color * WANING, smoothstep(0.60, 0.10, above_water) * near_sea * (1.0 - smoothstep(0.1, 0.6, wall.r)) * dry);
	color = mix(color, mix(color * vec3(1.12, 1.0, 0.96), beach, 0.40), smoothstep(0.02, 0.45, lip) * dry);
	color = mix(color, beach, smoothstep(0.25, 0.95, lip) * dry);
	float is_bank = smoothstep(0.30, 0.80, lip) * dry;
	color = mix(color, beach * vec3(0.62, 0.78, 0.74), smoothstep(-0.05, -0.55, above_water) * (1.0 - steep));
	// ดินที่โผล่หน้าโคนแนวไม้เป็นโคลนเปียกสีเดียวกับไม้
	color = mix(color, paint(vec3(0.30, 0.33, 0.27)), smoothstep(0.42, 0.20, above_water) * smoothstep(0.3, 0.8, wall.r) * smoothstep(0.49, 0.53, wall.g) * near_sea);
	// ขอบดินแหว่งเป็นนิ้วๆ หญ้าบางลงก่อนถึงดิน ไม่มีเส้นขอบ
	float tuft = texture(noise, place * 0.62 + 0.21).r;
	float fray = (tuft - 0.5) * 0.42 + (fine - 0.5) * 0.16;
	vec3 thin = mix(grass, dirt, 0.42) * 0.92;
	float drift = (texture(noise, place * 0.043 + 0.11).r - 0.5) * 1.1 + (texture(noise, place * 0.13 + 0.53).r - 0.5) * 0.7;
	float worn = texture(paved, cell_uv(place + wobble * 0.3)).g;
	worn += fray * 0.7 + drift * 0.75 * smoothstep(0.02, 0.10, worn) * (1.0 - smoothstep(0.7, 0.9, worn));
	color = mix(color, thin, smoothstep(0.12, 0.26, worn) * 0.85);
	color = mix(color, dirt, smoothstep(0.28, 0.38, worn) * 0.95);
	// พื้นใต้ทุ่งข้าว: ฟางทองปนดิน ขอบแหว่ง
	float straw = smoothstep(0.34, 0.62, texture(paved, cell_uv(place + wobble * 0.4)).b + fray * 0.5);
	color = mix(color, paint(mix(vec3(0.72, 0.58, 0.32), mix(vec3(0.88, 0.72, 0.37), vec3(0.82, 0.73, 0.38), season.x), 0.45 + 0.55 * tuft)), straw * 0.86);
	// หญ้าขึ้นชิดผนังและฐานของทุกอย่าง เห็นดินแค่เส้นบางๆ ใต้ผนัง
	float foot = texture(feet, cell_uv(place)).r;
	float rim = foot + drift * 0.30 + fray * 0.55;
	color = mix(color, thin, smoothstep(0.88, 1.02, rim) * 0.7);
	vec4 way = texture(roads, cell_uv(place + wobble * 0.30));
	float steps_w = smoothstep(0.35, 0.65, way.b);
	float road = way.r + fray * 0.55 + drift * mix(0.18, 0.42, step(0.70, way.g)) * step(0.02, way.r);
	float kind = way.g + (fine - 0.5) * 0.24;
	float paving = step(0.70, kind) * (1.0 - steps_w);
	float path = (1.0 - paving) * (1.0 - steps_w);
	// กลางทางที่คนย่ำอัดแน่นจนเข้ม ริมทางยังมีหญ้าเป็นกระจุก (ทางแผ่นหินเว้นหญ้าไว้ระหว่างก้อน)
	vec3 earth = dirt * vec3(1.02, 0.99, 0.96);
	if (path > 0.0 && way.r > 0.05) {
		earth = mix(earth, trodden_earth(way.r, cloud, stroke, brush), path);
	}
	float bed_road = road * (1.0 - steps_w * 0.75);
	color = mix(color, thin, smoothstep(0.20, 0.40, bed_road) * 0.9);
	color = mix(color, earth, smoothstep(0.32, mix(0.50, 0.42, path), bed_road));
	color = mix(color, grass * 0.92, smoothstep(0.60, 0.68, tuft) * smoothstep(0.38, 0.42, bed_road) * (1.0 - smoothstep(0.50, 0.66, way.r)));
	float open = sandy - 0.12;
	if (max(max(road, worn), open) > 0.20) {
		float block = STONE;
		vec2 spot = place / block;
		vec4 rock_at = nearest_stone(spot);
		vec2 away = spot - rock_at.xy;
		// ไกลจนก้อนเล็กกว่าจุดบนจอแล้วไม่ต้องวาดร่อง
		float crisp = 1.0 - smoothstep(0.25, 0.75, fwidth(spot.x) + fwidth(spot.y));
		float slope = dot(away, vec2(-0.55, -0.83)) * 0.10;
		if (paving > 0.0) {
			// ถนนหินเมือง: หินก้อนมนเรียงเป็นแถวโค้งต่อกันเป็นช่วง สีอุ่นสลับเทา ร่องเป็นดินและหญ้า
			vec4 sett = arc_stone(place + (vec2(middle, fine) - 0.5) * 0.10);
			float sharp = 1.0 - smoothstep(0.35, 0.95, (fwidth(place.x) + fwidth(place.y)) / COBBLE);
			float laid = way.r + (sett.w - 0.5) * 0.10 + drift * 0.20;
			vec3 tone = mix(vec3(0.600, 0.590, 0.605), vec3(0.700, 0.685, 0.680), fract(sett.w * 3.0));
			tone = mix(tone, vec3(0.775, 0.725, 0.650), step(0.66, sett.w));
			tone *= 0.97 + 0.08 * smoothstep(0.44, 0.56, patches);
			// ใกล้ลานใหญ่สีซีดเข้าหาแผ่นหินของลาน
			tone = mix(tone, vec3(0.70, 0.70, 0.725) * (0.92 + 0.16 * sett.w), smoothstep(0.05, 0.40, texture(paved, cell_uv(place)).r) * 0.75);
			vec3 gap = mix(dirt * 0.74, grass * 0.74, smoothstep(0.50, 0.62, middle + (0.60 - way.r) * 0.4));
			// ก้อนมน: ด้านรับแสงสว่าง ริมก้อนเข้มลง
			float bump = dot(sett.xy, vec2(-0.55, -0.83)) * 0.16 - smoothstep(0.55, 1.0, sett.z) * 0.07;
			vec3 stones = mix(gap, paint(tone + bump * sharp), mix(0.80, 1.0 - smoothstep(0.92, 1.08, sett.z), sharp));
			color = mix(color, stones, smoothstep(0.40, 0.44, laid));
		}
		if (steps_w > 0.05 && way.r > 0.15) {
			// พื้นดินสว่างปนมอสและหญ้าใต้แผ่นหิน 3 มิติ (ตัวก้อนหินหลายขนาดอยู่ใน BridgesView)
			float moss_trail = smoothstep(0.32, 0.68, tuft * 0.6 + middle * 0.4);
			vec3 garden_earth = mix(dirt * vec3(1.06, 1.02, 0.95), grass * 0.96, moss_trail * 0.68);
			float trail_mask = smoothstep(0.24, 0.54, way.r + (tuft - 0.5) * 0.35);
			color = mix(color, garden_earth, trail_mask * steps_w * 0.34);
		}
		// ก้อนหินกระจายบนทางดิน
		float round_at = length(away);
		float size = 0.08 + 0.13 * fract(rock_at.w * 13.0);
		float pebble = max(step(0.78, rock_at.w) * smoothstep(0.34, 0.42, max(bed_road, worn)), step(0.93, rock_at.w) * smoothstep(0.34, 0.42, open) * (1.0 - steep)) * crisp * (1.0 - max(paving, steps_w) * smoothstep(0.34, 0.42, road));
		color = mix(color, dirt * 0.62, pebble * smoothstep(size + 0.05, size + 0.02, length(away - vec2(0.03, 0.05))));
		color = mix(color, paint(vec3(0.72, 0.70, 0.67) + slope * 4.0), pebble * smoothstep(size, size - 0.03, round_at));
	}
	// ลานหินแผ่นใหญ่: ริมลานหินหายไปทีละแผ่น เหลือแผ่นเล็กประปรายในหญ้า ร่องกลายเป็นดินและหญ้า
	float yard = 0.0;
	float spread = texture(paved, cell_uv(place)).r;
	if (spread > 0.02) {
		vec4 slab = texture(slabs, place / SLAB_TILE);
		vec2 middle_of = (floor(place / SLAB_TILE * 512.0) + 0.5) / 512.0 * SLAB_TILE + (slab.rg - 0.5) * SLAB_REACH;
		float luck = fract(slab.a * 17.0 + dot(floor(middle_of / SLAB_TILE + SLAB_SEAM), vec2(0.7548, 0.5698)));
		float bend = (textureLod(noise, middle_of * 0.043 + 0.11, 0.0).r - 0.5) * 0.75 + (textureLod(noise, middle_of * 0.13 + 0.53, 0.0).r - 0.5) * 0.5;
		float laid = texture(paved, cell_uv(middle_of)).r;
		// กลางลานครบทุกแผ่น
		laid += bend * (1.0 - smoothstep(0.62, 0.80, laid));
		float stays = max(smoothstep(0.48, 0.52, laid + (luck - 0.5) * 0.16), step(0.74, luck) * smoothstep(0.22, 0.27, laid));
		float whole = smoothstep(0.52, 0.74, spread + drift * 0.6 + (fine - 0.5) * 0.3) * stays;
		// ร่องกลางลานเป็นทรายตามภาพ ร่องริมลานเห็นพื้นข้างใต้
		float body = smoothstep(0.10, 0.22, slab.b);
		color = mix(color, color * 0.72, stays * smoothstep(0.0, 0.10, slab.b) * (1.0 - body) * (1.0 - whole));
		yard = max(body * stays, whole);
		// ลานหินเทาอมม่วง ไม่เหลืองครีม
		color = mix(color, stone * vec3(0.74, 0.77, 0.98), yard);
	}
	// เงาจางตรงที่ผนังชนพื้น
	color *= 1.0 - 0.26 * smoothstep(0.86, 0.99, foot);

	// หิมะบางตรงที่คนเดินและในป่า เห็นพื้นลอดเป็นปื้น
	float bare = max(max(smoothstep(0.30, 0.50, road), smoothstep(0.26, 0.40, worn)) * 0.75, yard * 0.65);
	bare = max(bare, smoothstep(0.35, 0.6, near.b) * 0.35);
	bare = max(bare, smoothstep(0.42, 0.60, shore));
	float snow = smoothstep(0.0, 0.35, season.w * 1.25 - bare - (stroke * 0.7 + fine * 0.3) * 0.55 * (0.4 + bare));
	color = mix(color, paint(SNOW * mix(vec3(0.89, 0.93, 0.985), vec3(1.05, 1.03, 1.0), smoothstep(0.30, 0.66, broad * 0.6 + stroke * 0.4))), snow * smoothstep(0.0, 0.3, season.w) * mix(1.0, smoothstep(0.40, 0.60, stroke * 0.7 + fine * 0.3) * 0.9 + 0.08, steep));
	color = mix(color, paint(SNOW * mix(vec3(0.90, 0.94, 0.99), vec3(1.08, 1.06, 1.04), smoothstep(0.30, 0.80, 0.5 + 0.5 * dot(facet, painted_sun()) + (middle - 0.5) * 0.5))), peak_snow);

	vec2 edge = abs(fract(place / cell_size + 0.5) - 0.5) * cell_size;
	float line = 1.0 - smoothstep(0.0, 0.05, (cell_size * 0.5 - max(edge.x, edge.y)));
	ALBEDO = mix(color, vec3(1.0), line * grid);
	if (is_hilly) {
		// เงาตามลอนเนินวาดไว้ในสีแล้ว แสงจริงใช้ความชันจริงครึ่งหนึ่ง
		vec3 bend = mix(vec3(0.0, 1.0, 0.0), facet, max(0.5, max(steep, step(6.2, where.y))));
		bend = normalize(mix(bend, way_down, is_bank * 0.45));
		NORMAL = normalize((VIEW_MATRIX * vec4(bend, 0.0)).xyz);
	}
	ROUGHNESS = 1.0;
}
