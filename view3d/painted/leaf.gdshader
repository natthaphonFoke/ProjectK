shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// ต้นไม้ ดอกไม้ สัตว์ เรือ และธง จาก painted.glb
// UV.x ช่องสี (0 คือสีของแต่ละต้น) UV.y แสงที่วาดไว้ UV2.x เลขสุ่มของแต้ม UV2.y ส่วนที่ขยับ: 0 ใบหรือตัว 0.12 ผลไม้ 0.22 ขาสัตว์ 0.24 คอกับหัว 0.5 ปีก 1 ผ้า
// INSTANCE_CUSTOM.x เวลาที่ถูกฟันล่าสุด zw ท่าของสัตว์ (Look.gait) ของต้นไม้ z คือหิมะที่ค้างตลอดปี

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform float sway = 1.0;
// จุดหมุนคอของสัตว์ สูงและหน้า
uniform vec2 neck = vec2(0.0);
// 1 คือดอกไม้ในทุ่ง เหี่ยวในฤดูใบไม้ร่วงและหายไปใต้หิมะ
uniform float flower = 0.0;
// 0 คือพืชในไร่ สีมาจากการโตของมันเอง ไม่ใช่ฤดู
uniform float turns = 1.0;
// 1 คือทุ่งข้าว สูงและเหลืองตามฤดู
uniform float field = 0.0;
// b คือทุ่งข้าว (GroundView) ขอบทุ่งจึงโค้งมน ไม่เป็นขั้นตามช่อง
uniform sampler2D paved : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size = vec2(1.0);
uniform float cell_size = 2.0;
uniform float pad = 0.0;
const vec3 PALETTE[16] = {
	vec3(1.0), vec3(0.42, 0.30, 0.24), vec3(0.86, 0.83, 0.76), vec3(0.95, 0.55, 0.60),
	vec3(0.96, 0.76, 0.32), vec3(0.97, 0.95, 0.90), vec3(0.24, 0.20, 0.22), vec3(0.62, 0.43, 0.29),
	vec3(0.93, 0.64, 0.28), vec3(0.84, 0.29, 0.26), vec3(0.97, 0.94, 0.86), vec3(0.78, 0.30, 0.28),
	vec3(0.42, 0.56, 0.30), vec3(0.95, 0.92, 0.85), vec3(0.32, 0.27, 0.28), vec3(0.47, 0.34, 0.27)};
varying vec3 seen_normal;
varying vec3 tone;
// ตำแหน่งในแต้มกลม -1 ถึง 1 และเลขสุ่มของแต้ม
varying vec3 dab;
// 1 คือพุ่มใบ แต้มแต่ละแต้มมีขอบล่างเข้มกว่า
varying float depth_of;

// สีของใบเปลี่ยนตามฤดู สนไม่เปลี่ยน (รู้จากสีเขียวอมฟ้าที่ต้นไม้นั้นได้มา)
vec3 turned(vec3 base, vec3 root, float mark) {
	float needle = smoothstep(0.78, 0.86, base.b / max(base.g, 0.01)) * step(base.r, base.g);
	float pick = fract(sin(dot(floor(root.xz * 2.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 warm = pick < 0.30 ? vec3(0.90, 0.70, 0.32) : pick < 0.58 ? vec3(0.89, 0.53, 0.29) : pick < 0.78 ? vec3(0.80, 0.37, 0.28) : vec3(0.74, 0.68, 0.36);
	warm *= 0.92 + 0.16 * mark;
	float pink = step(base.g, base.r);
	base = mix(base, vec3(0.52, 0.69, 0.39), season.y * pink * 0.60 * turns);
	return mix(base, warm, season.z * (1.0 - needle) * 0.92 * turns);
}

// ความกว้างของจุดสีหนึ่งจุดในโลก เท่ากันทุกต้น
const float DOT = 0.085;
// จำนวนจุดจากกลางแต้มถึงขอบตามกว้างและสูง
varying flat vec2 dots_out;

// จุดกลมที่ใกล้สุด xy กลางจุด z ระยะถึงกลางจุด
vec3 speckle(vec2 spot) {
	vec2 home = floor(spot - 0.5);
	vec3 best = vec3(0.0, 0.0, 9.0);
	for (int i = 0; i < 4; i++) {
		vec2 cell = home + vec2(float(i & 1), float(i >> 1));
		vec2 middle = cell + 0.5 + (fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 437.585) - 0.5) * 0.5;
		float away = distance(spot, middle);
		best = away < best.z ? vec3(middle, away) : best;
	}
	return best;
}

void vertex() {
	VERTEX *= grown(INSTANCE_CUSTOM.y) * (1.0 - flower * min(1.0, season.w * 1.6 + season.z * 0.25));
	if (field > 0.5) {
		VERTEX.y *= 1.0 - 0.62 * season.w - 0.10 * season.x;
		vec2 stands = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
		float sown = textureLod(paved, (stands / cell_size + 0.5 + pad) / (map_size + 2.0 * pad), 0.0).b;
		sown += (textureLod(noise, stands * 0.09, 0.0).r - 0.5) * 0.42;
		VERTEX.y = VERTEX.y * smoothstep(0.50, 0.86, sown) - 0.3 * step(sown, 0.52);
	}
	// ผลไม้ร่วงหมดก่อนหิมะลง
	float fruit = step(0.06, UV2.y) * step(UV2.y, 0.20);
	float ripe = 1.0 - fruit * smoothstep(0.3, 0.7, season.w);
	if (sway == 0.0 && UV2.y > 0.205 && UV2.y < 0.245) {
		// UV2.x คือน้ำหนัก: ขา 0 ที่สะโพก 1 ที่เท้า คอ 0 ที่ไหล่ 1 ที่หัว
		if (UV2.y < 0.23 && INSTANCE_CUSTOM.w > 0.0) {
			float runs = step(2.0, INSTANCE_CUSTOM.w);
			float reach = INSTANCE_CUSTOM.w - 2.0 * runs;
			float side = step(0.0, VERTEX.x);
			float fore = step(0.0, VERTEX.z);
			// เดิน: หลังซ้าย หน้าซ้าย หลังขวา หน้าขวา วิ่ง: คู่หน้าแล้วคู่หลัง
			float beat = INSTANCE_CUSTOM.z + 6.2832 * mix(side * 0.5 + fore * 0.75, fore * 0.45 + side * 0.08, runs);
			float lifted = max(cos(beat), 0.0);
			VERTEX.z += (sin(beat) * UV2.x + lifted * UV2.x * (1.0 - UV2.x) * 1.2) * reach;
			VERTEX.y += lifted * reach * mix(0.55, 0.8, runs) * UV2.x;
		} else if (UV2.y >= 0.23 && INSTANCE_CUSTOM.w < 0.0) {
			float bow = -INSTANCE_CUSTOM.w * 1.35 * UV2.x;
			vec2 from = VERTEX.yz - neck;
			VERTEX.yz = neck + vec2(from.x * cos(bow) - from.y * sin(bow), from.x * sin(bow) + from.y * cos(bow));
			NORMAL.yz = vec2(NORMAL.y * cos(bow) - NORMAL.z * sin(bow), NORMAL.y * sin(bow) + NORMAL.z * cos(bow));
		}
	}
	vec3 root = MODEL_MATRIX[3].xyz;
	VERTEX.y += popped(root.xz) / length(MODEL_MATRIX[1].xyz);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float power = gust(root.xz);
	vec3 push = vec3(0.0);
	float phase = UV2.x * 40.0;
	if (UV2.y > 0.75) {
		// ผ้า ขอบที่ผูกไว้นิ่ง ปลายสะบัดมาก
		float loose = UV2.x;
		// ความถี่คงที่ ลมแรงเปลี่ยนแค่ความกว้างของคลื่น ไม่อย่างนั้นยิ่งเปิดเกมนานยิ่งกระพือถี่
		float wave = (sin(now * 2.6 - loose * 5.5 + root.x) + sin(now * 4.1 - loose * 9.0 + root.x * 2.0) * 0.28) * (0.30 + 0.65 * power);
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
	// CUSTOM0 คือ UV ชุดที่สาม แต้มกลมอยู่ที่ x 1 ถึง 2 ส่วนอื่นเป็น 0
	dab = CUSTOM0.x > 0.5 ? vec3(CUSTOM0.x * 2.0 - 3.0, CUSTOM0.y * 2.0 - 1.0, UV2.x) : vec3(0.0);
	mat3 turn = mat3(MODEL_MATRIX);
	dots_out = max(vec2(abs(CUSTOM0.z), CUSTOM0.w) * length(turn[0]) / DOT, vec2(1.5));
	if (CUSTOM0.w > 0.001) {
		// แต้มใบไม้หันหาคนมองเสมอ ขอบจึงกลมทุกมุมกล้องและไม่ตัดกันเป็นเหลี่ยม (facing_dab ใน tools/blender/dabs.py)
		// ขนาดติดลบคือแต้มที่ตั้งตรง ใบสนห้อยลง
		vec2 corner = dab.xy * vec2(abs(CUSTOM0.z), CUSTOM0.w) * length(turn[0]) * ripe;
		float roll = CUSTOM0.z < 0.0 ? (UV2.x - 0.5) * 0.9 : UV2.x * 40.0;
		corner = vec2(corner.x * cos(roll) - corner.y * sin(roll), corner.x * sin(roll) + corner.y * cos(roll));
		push += INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
	}
	// ต้นไม้ถูกยืดให้สูง (PaintedNature.grown) หารแยกแกน ใบจึงยังกลม
	VERTEX += transpose(turn) * push / vec3(dot(turn[0], turn[0]), dot(turn[1], turn[1]), dot(turn[2], turn[2]));
	seen_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	int slot = int(UV.x * 16.0);
	bool grows = slot == 0 && sway > 0.0 && UV2.y < 0.25;
	vec3 base = slot == 0 ? COLOR.rgb : PALETTE[slot];
	if (grows) {
		base = mix(turned(base, root, UV2.x), base * vec3(0.92, 0.80, 0.62), flower * season.z);
	}
	if (field > 0.5) {
		// ทั้งทุ่งเป็นผืนทองเดียว สว่างไม่เท่ากันเป็นปื้นกว้างๆ ฤดูใบไม้ผลิโคนต้นยังอมเขียว
		float patch_of = 0.5 + 0.5 * sin(root.x * 0.31 + sin(root.z * 0.23) * 1.7) * cos(root.z * 0.27);
		vec3 gold = mix(vec3(0.84, 0.68, 0.34), vec3(0.97, 0.83, 0.47), clamp(UV.y * 0.75 + patch_of * 0.35, 0.0, 1.0));
		vec3 young = mix(gold, vec3(0.80, 0.80, 0.40), 0.55 - 0.35 * UV.y);
		base = mix(mix(gold, young, season.x * 0.8), vec3(0.74, 0.64, 0.44), season.w) * COLOR.rgb;
	}
	// ด้านมืดเอนไปทางเขียวน้ำเงิน ด้านสว่างอุ่นขึ้น ในทุ่งข้าวเงาระหว่างต้นยังเป็นสีทอง
	vec3 dim = base * mix(vec3(0.78, 0.86, 0.92), vec3(0.88, 0.84, 0.74), field);
	tone = paint(mix(dim, min(base * vec3(1.12, 1.09, 0.98), vec3(1.0)), UV.y));
	depth_of = 0.0;
	if (grows && flower + field < 0.5) {
		// สีใบหม่นลงให้เข้าชุดกับทุ่งและหลังคา
		base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 0.80);
		// พุ่มใบสามชั้น: ซอกและใต้พุ่มเข้มอมน้ำเงิน เนื้อพุ่ม และใบฝั่งแดดสว่างอมทอง
		vec3 faces = normalize(mat3(MODEL_MATRIX) * NORMAL);
		float sunny = dot(faces, sun_way);
		float light_of = UV.y * 0.76 + sunny * 0.42 - 0.06 + (fract(UV2.x * 7.31) - 0.5) * 0.13;
		vec3 deep = base * vec3(0.38, 0.55, 0.68);
		vec3 body = base * vec3(0.86, 0.93, 0.94);
		// ดอกสีชมพูโดนแดดแล้วอ่อนลงเฉยๆ ไม่กลายเป็นสีส้ม
		float rosy = smoothstep(-0.02, 0.10, base.r - base.g) * smoothstep(-0.12, 0.02, base.b - base.g);
		vec3 gold = min(mix(base * vec3(1.12, 1.09, 0.97) + vec3(0.03, 0.03, 0.01), base * 1.08 + vec3(0.05, 0.05, 0.05), rosy), vec3(1.0));
		deep = mix(deep, base * vec3(0.62, 0.50, 0.72), rosy);
		vec3 layered = mix(deep, body, smoothstep(0.02, 0.46, light_of));
		layered = mix(layered, gold, smoothstep(0.56, 0.98, light_of));
		tone = paint(layered);
		depth_of = 1.0;
	}
	// หิมะเกาะแต้มที่หงายขึ้นและรับแสง
	float top = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	float cap = smoothstep(0.30, 0.62, top * 0.55 + UV.y * 0.42 + (UV2.x - 0.5) * 0.35) * step(0.001, sway) * smoothstep(0.1, 0.8, sway > 0.0 ? max(season.w, INSTANCE_CUSTOM.z) : season.w);
	tone = mix(tone, paint(SNOW) * mix(0.72, 1.0, UV.y), cap);
}

void fragment() {
	// ขอบแต้มเป็นลอนมนเหมือนปลายพู่กันกลม
	float angle = atan(dab.y, dab.x);
	float leaf_tone = 1.0;
	if (depth_of > 0.5) {
		// แต้มของพุ่มใบกลางทึบ ขอบแตกเป็นจุดสีกลมเล็กๆ เหมือนแตะด้วยปลายพู่กัน
		vec2 spot = dab.xy * dots_out + dab.z * 37.0;
		// ไกลจนจุดเล็กกว่าพิกเซลแล้วเหลือแต้มกลมเรียบ ไม่ระยิบ
		float crisp = 1.0 - smoothstep(0.30, 0.80, max(fwidth(spot.x), fwidth(spot.y)));
		vec3 dots = crisp > 0.05 ? speckle(spot) : vec3(spot, 0.0);
		float out_by = length(dab.xy);
		float luck = fract(sin(dot(dots.xy, vec2(12.99, 78.23))) * 437.5);
		// จุดนับจากกลางของมันเอง จึงอยู่ครบทั้งจุดหรือหายทั้งจุด ยิ่งไกลกลางแต้มยิ่งเหลือน้อย
		float dot_out = length((dots.xy - dab.z * 37.0) / dots_out);
		bool kept = dots.z < 0.40 + 0.16 * luck && dot_out + 0.42 * luck < 1.0;
		if (crisp > 0.05 ? out_by > mix(0.78, 0.48, crisp) && !kept : out_by > 0.78) {
			discard;
		}
		// แต่ละจุดสว่างไม่เท่ากัน แต้มใหญ่จึงกลืนเป็นพุ่มเดียว ไม่เห็นเป็นแผ่นๆ
		leaf_tone = 1.0 + (luck - 0.5) * 0.28 * crisp * smoothstep(0.62, 0.40, dots.z);
	} else if (length(dab.xy) > 0.92 + 0.035 * sin(angle * 5.0 + dab.z * 30.0) + 0.045 * sin(angle * 2.0 + dab.z * 17.0)) {
		discard;
	}
	// ในแต้มเดียวกันสีไล่นิดๆ เหมือนสีหมาด ขอบล่างจมลงไปในพุ่ม
	ALBEDO = tone * leaf_tone * (1.0 + mix(0.08, 0.12, depth_of) * dab.y - 0.05 * smoothstep(0.55, 0.95, length(dab.xy)));
	NORMAL = normalize(seen_normal);
	ROUGHNESS = 1.0;
}
