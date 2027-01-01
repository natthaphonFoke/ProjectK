// ทางหินเต็มช่อง ข้อมูลจาก StreetPaint หน่วยทั้งหมดเป็นช่อง
// r ด้านที่ทางต่อไป (บิต) g แถวหันทางไหน b ยังไม่ได้วาง (255) หรือรื้อแล้วและจางไปเท่าไร (1 ถึง 254)
uniform sampler2D streets : filter_nearest, repeat_disable;
uniform bool has_streets = false;
// ทางเท้ากว้างข้างละเท่าไร
uniform float walk_wide = 0.14;
// แถวหินต่อช่อง ก้อนต่อช่องในหนึ่งแถว และแถวในหัวโค้งหนึ่งในสี่
const float SETT_ROWS = 9.0;
const float SETTS = 6.0;
const float TURN_ROWS = 7.0;
// หินขอบระหว่างถนนกับทางเท้า
const float KERB = 0.030;
const vec2 SUN_SIDE = vec2(-0.55, -0.83);

float street_luck(vec2 id) {
	return fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
}

ivec3 street_at(vec2 cell, float border) {
	return ivec3(texelFetch(streets, ivec2(cell + border), 0).rgb * 255.0 + 0.5);
}

bool street_open(int sides, int bit) {
	return (sides & bit) != 0;
}

// จุดนี้อยู่บนทางหินหรือบนขอบของมันไหม ตลิ่งไม่ยุบใต้ทาง
bool on_street(vec2 at, float border) {
	return street_at(floor(at + 0.01), border).g + street_at(floor(at - 0.01), border).g + street_at(floor(at + vec2(0.01, -0.01)), border).g + street_at(floor(at + vec2(-0.01, 0.01)), border).g > 0;
}

// ห่างขอบนอกของทางเท่าไร (x ลบคือนอกทาง) y ระยะตามขอบ z ระยะถึงรอยต่อมุม wz ทิศออกนอกทางอยู่ใน out_way
vec3 street_rim(vec2 p, ivec3 cell, out vec2 out_way) {
	vec3 best = vec3(9.0, 0.0, 9.0);
	out_way = vec2(0.0);
	int sides = cell.r;
	if (cell.g >= 3) {
		int corner = cell.g - 3;
		vec2 hub = vec2((corner & 1) != 0 ? 0.5 : -0.5, (corner & 2) != 0 ? 0.5 : -0.5);
		vec2 away = p - hub;
		float far = length(away);
		float turn = atan(abs(away.y), abs(away.x)) / 1.5707963;
		if (far < 0.5) {
			out_way = -away / max(far, 0.001);
			return vec3(far, turn * 0.25, 9.0);
		}
		out_way = away / far;
		return vec3(1.0 - far, turn * 1.5, 9.0);
	}
	for (int i = 0; i < 4; i++) {
		if (!street_open(sides, 1 << i)) {
			vec2 way = i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(-1.0, 0.0) : i == 2 ? vec2(0.0, 1.0) : vec2(0.0, -1.0);
			float far = 0.5 - dot(p, way);
			if (far < best.x) {
				best = vec3(far, i < 2 ? p.y + 0.5 : p.x + 0.5, best.x - far);
				out_way = way;
			} else {
				best.z = min(best.z, far - best.x);
			}
		}
	}
	// มุมในของทางแยก เป็นแผ่นหัวมุม
	for (int i = 0; i < 4; i++) {
		vec2 way = vec2((i & 1) == 0 ? 1.0 : -1.0, i < 2 ? 1.0 : -1.0);
		if (street_open(sides, way.x > 0.0 ? 1 : 2) && street_open(sides, way.y > 0.0 ? 4 : 8) && !street_open(sides, 16 << i)) {
			vec2 far = 0.5 - p * way;
			float most = max(far.x, far.y);
			if (most < best.x) {
				best = vec3(most, 0.125, 9.0);
				out_way = far.x > far.y ? vec2(way.x, 0.0) : vec2(0.0, way.y);
			}
		}
	}
	return best;
}

// ก้อนหินเรียงแถวแบบเบี้ยวๆ: x ระยะเข้าไปจากขอบก้อน (ช่อง) y เลขสุ่มของก้อน zw ทิศจากกลางก้อน
vec4 setts(vec2 at, vec2 cell, ivec3 info) {
	// along ไปตามทาง across ขวางทาง
	float along;
	float across;
	float rows = SETT_ROWS;
	vec2 fwd;
	float seat;
	float stretch = 1.0;
	if (info.g >= 3) {
		int corner = info.g - 3;
		vec2 away = at - cell - vec2((corner & 1) != 0 ? 1.0 : 0.0, (corner & 2) != 0 ? 1.0 : 0.0);
		float far = length(away);
		rows = TURN_ROWS;
		along = atan(abs(away.y), abs(away.x)) / 1.5707963 * rows;
		stretch = far * 1.5707963 / rows * SETT_ROWS;
		across = far;
		fwd = vec2(-away.y, away.x) / max(far, 0.001) * sign(away.x * away.y);
		seat = dot(cell, vec2(17.0, 31.0));
	} else if (info.g == 1) {
		along = at.x * rows;
		across = at.y;
		fwd = vec2(1.0, 0.0);
		seat = 0.0;
	} else {
		along = at.y * rows;
		across = at.x;
		fwd = vec2(0.0, 1.0);
		seat = 500.0;
	}
	// แถวกว้างไม่เท่ากัน ขอบแถวที่ตรงกับขอบช่องไม่ขยับ ลายของช่องข้างๆ จึงต่อกันสนิท
	float row = floor(along);
	float low = row + (mod(row, rows) == 0.0 ? 0.0 : (street_luck(vec2(row, seat)) - 0.5) * 0.44);
	float high = row + 1.0 + (mod(row + 1.0, rows) == 0.0 ? 0.0 : (street_luck(vec2(row + 1.0, seat)) - 0.5) * 0.44);
	if (along < low) {
		row -= 1.0;
		high = low;
		low = row + (mod(row, rows) == 0.0 ? 0.0 : (street_luck(vec2(row, seat)) - 0.5) * 0.44);
	} else if (along >= high) {
		row += 1.0;
		low = high;
		high = row + 1.0 + (mod(row + 1.0, rows) == 0.0 ? 0.0 : (street_luck(vec2(row + 1.0, seat)) - 0.5) * 0.44);
	}
	float luck_row = street_luck(vec2(row + 0.5, seat));
	float spot = across * (SETTS * (0.88 + 0.24 * luck_row)) + luck_row * 7.0;
	float pick = floor(spot);
	float left = pick + (street_luck(vec2(pick, row * 3.1 + seat)) - 0.5) * 0.56;
	float right = pick + 1.0 + (street_luck(vec2(pick + 1.0, row * 3.1 + seat)) - 0.5) * 0.56;
	if (spot < left) {
		pick -= 1.0;
		right = left;
		left = pick + (street_luck(vec2(pick, row * 3.1 + seat)) - 0.5) * 0.56;
	} else if (spot >= right) {
		pick += 1.0;
		left = right;
		right = pick + 1.0 + (street_luck(vec2(pick + 1.0, row * 3.1 + seat)) - 0.5) * 0.56;
	}
	vec2 half_size = vec2((high - low) * stretch / SETT_ROWS, (right - left) / SETTS) * 0.5;
	vec2 off = vec2((along - (low + high) * 0.5) * stretch / SETT_ROWS, (spot - (left + right) * 0.5) / SETTS);
	float curve = min(half_size.x, half_size.y) * 0.55;
	vec2 q = abs(off) - half_size + curve;
	float inside = curve - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
	vec2 side = vec2(-fwd.y, fwd.x);
	vec2 lean = (fwd * off.x / half_size.x + side * off.y / half_size.y);
	return vec4(inside, street_luck(vec2(pick + 0.3, row * 1.7 + seat)), lean);
}

// สีของทางหินที่จุดนี้ a คือเป็นทางไหม
vec4 street_paint(vec2 at, float border, sampler2D noise_map, float stroke, float middle) {
	vec2 cell = floor(at);
	ivec3 info = street_at(cell, border);
	if (info.g == 0) {
		return vec4(0.0);
	}
	vec2 p = at - cell - 0.5;
	vec2 out_way;
	vec3 rim = street_rim(p, info, out_way);
	float blur = fwidth(at.x) + fwidth(at.y);
	float sharp = 1.0 - smoothstep(0.035, 0.10, blur);
	float edge = 0.004 + blur * 0.6;
	float grain = texture(noise_map, at * 5.3).r - 0.5;
	vec3 color;
	if (rim.x > walk_wide) {
		// แถวคดเล็กน้อย แต่ไม่ล้ำไปช่องที่ไม่ใช่ทางหิน
		vec2 bow = (vec2(textureLod(noise_map, at * 0.21, 3.0).r, textureLod(noise_map, at.yx * 0.21 + 0.37, 3.0).r) - 0.5) * 0.16;
		bow += (vec2(textureLod(noise_map, at * 0.9 + 0.2, 3.0).r, textureLod(noise_map, at.yx * 0.9 + 0.6, 3.0).r) - 0.5) * 0.030;
		vec2 moved = at + bow;
		vec2 other = floor(moved);
		ivec3 there = street_at(other, border);
		if (there.g == 0) {
			other = cell;
			there = info;
			moved = clamp(moved, cell + 0.001, cell + 0.999);
		}
		vec4 sett = setts(moved, other, there);
		float body = smoothstep(0.003, 0.003 + max(0.010, blur), sett.x);
		float crown = smoothstep(0.0, 0.040, sett.x);
		vec3 tone = mix(vec3(0.545, 0.545, 0.560), vec3(0.700, 0.690, 0.680), sett.y);
		tone = mix(tone, vec3(0.640, 0.600, 0.560), step(0.80, fract(sett.y * 7.3)) * 0.55);
		tone *= 0.95 + 0.10 * crown + (stroke - 0.5) * 0.16 + grain * 0.14;
		tone += (1.0 - crown * 0.6) * dot(sett.zw, SUN_SIDE) * 0.060 * sharp;
		vec3 joint = vec3(0.395, 0.380, 0.380);
		color = mix(mix(joint, tone, 0.82), mix(joint, tone, body), sharp);
		// เงาของหินขอบทอดลงถนนข้างที่แดดส่องมา ริมถนนคล้ำลงนิดๆ
		float gutter = rim.x - walk_wide;
		color *= 1.0 - 0.34 * smoothstep(0.030, 0.0, gutter) * smoothstep(-0.2, 0.7, dot(out_way, SUN_SIDE)) - 0.10 * smoothstep(0.10, 0.0, gutter);
	} else {
		float slabs = 3.0;
		float cut = rim.y * slabs;
		float number = floor(cut);
		float joint_at = min(min(fract(cut), 1.0 - fract(cut)) / slabs, rim.z * 0.7);
		float luck = street_luck(vec2(number, dot(cell, vec2(3.1, 7.7)) + dot(out_way, vec2(1.3, 2.9))));
		vec3 tone = mix(vec3(0.735, 0.715, 0.690), vec3(0.820, 0.800, 0.770), luck);
		float kerb_at = walk_wide - rim.x;
		float is_kerb = step(kerb_at, KERB);
		tone = mix(tone, vec3(0.850, 0.835, 0.810), is_kerb);
		tone *= 1.0 + (stroke - 0.5) * 0.12 + grain * 0.10 + (middle - 0.5) * 0.06;
		float seam = min(joint_at, min(abs(kerb_at - KERB), rim.x + 0.01));
		float body = smoothstep(0.002, 0.002 + max(0.010, blur), seam);
		color = mix(vec3(0.50, 0.48, 0.47), tone, mix(0.92, body, sharp));
		// หน้าตั้งของหินขอบ ด้านที่แดดส่องสว่าง อีกด้านเข้ม
		color *= 1.0 + smoothstep(0.012, 0.0, kerb_at) * dot(-out_way, SUN_SIDE) * 0.26;
	}
	return vec4(color, smoothstep(-edge, edge, rim.x));
}
