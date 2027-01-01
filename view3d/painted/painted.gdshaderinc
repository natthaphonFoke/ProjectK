// ของที่ใช้ร่วมกันในภาพแนวภาพวาด: ลม จานสี และสีทุ่งหญ้า
// now คือวินาทีที่ผ่านไป ตั้งจาก Look.advance()

uniform float now = 0.0;
// น้ำหนักของฤดู: ใบไม้ผลิ ร้อน ใบไม้ร่วง หิมะ ตั้งจาก Look.set_season()
global uniform vec4 season;
// ความสูงของผิวน้ำที่กล้องสะท้อนใช้อยู่ (WaterMirror)
global uniform float mirror_plane;
// ทิศไปหาดวงอาทิตย์หรือดวงจันทร์ ตั้งจาก Daylight
global uniform vec3 sun_way;
// ที่ดินที่เพิ่งปั้น (LandPop): รูปเดิมต่างจากรูปใหม่เท่าไร กรอบ (มุม, ขนาด) และความต่างที่เหลือ
global uniform sampler2D land_pop : filter_linear, repeat_disable;
global uniform vec4 land_pop_box;
global uniform float land_pop_left;
const vec3 SNOW = vec3(0.835, 0.87, 0.91);
const vec2 WIND = vec2(0.93, 0.36);
// แดดสีเหลืองทำให้ดิน ทราย และหินออกสีกากี ชดเชยให้ยังเป็นน้ำตาลอมชมพูกับเทา
const vec3 LESS_YELLOW = vec3(1.0, 0.99, 1.09);
// พื้นลาดรับแสงเงาแรงกว่าความชันจริงกี่เท่า พื้นกับหญ้าต้องเท่ากัน
const float SWELL = 3.2;

// สีใน GDScript และในโค้ดนี้เขียนแบบที่ตาเห็น แสงคำนวณด้วยค่าเชิงเส้น
vec3 paint(vec3 color) {
	return pow(color, vec3(2.2));
}

// ความแรงลมที่จุดหนึ่ง เป็นระลอกวิ่งไปตามทิศลม 0 คือนิ่ง 1 คือแรง
float gust(vec2 at) {
	float along = dot(at, WIND) * 0.16 - now * 1.35;
	float across = dot(at, vec2(-WIND.y, WIND.x)) * 0.07;
	float wave = sin(along + across) + 0.55 * sin(along * 0.43 + across * 2.1 + 1.7) + 0.3 * sin(along * 2.7 + across * 3.0);
	return clamp(0.40 + 0.34 * wave, 0.04, 1.2);
}

// จุดนี้ยังอยู่สูงหรือต่ำกว่ารูปใหม่เท่าไร บวกเข้ากับความสูงตอนวาด
float popped(vec2 at) {
	if (land_pop_left == 0.0) {
		return 0.0;
	}
	vec2 spot = (at - land_pop_box.xy) / land_pop_box.zw;
	if (min(spot.x, spot.y) < 0.0 || max(spot.x, spot.y) > 1.0) {
		return 0.0;
	}
	return textureLod(land_pop, spot, 0.0).r * land_pop_left;
}

// ของที่เพิ่งงอกโผล่จากพื้นแบบเด้ง born คือเวลาเกิด 0 คือมีอยู่แล้ว
float grown(float born) {
	float age = now - born;
	if (born <= 0.0 || age > 1.6) {
		return 1.0;
	}
	return age <= 0.0 ? 0.0 : max(0.0, 1.0 - exp(-age * 4.5) * cos(age * 10.0));
}

// ค่าถ่วงของช่องรอบจุดแบบ B-spline ผสมกับแบบเส้นตรงเล็กน้อย ขอบระหว่างช่องจึงโค้งมน ไม่ตามเหลี่ยมช่อง
// spot หน่วยเป็นช่องนับจากมุมของภาพ
float rounded(sampler2D map, vec2 spot) {
	vec2 size = vec2(textureSize(map, 0));
	vec2 at = spot - 0.5;
	vec2 cell = floor(at);
	vec2 t = at - cell;
	vec2 s = 1.0 - t;
	vec2 w0 = s * s * s / 6.0;
	vec2 w1 = (3.0 * t * t * t - 6.0 * t * t + 4.0) / 6.0;
	vec2 w3 = t * t * t / 6.0;
	vec2 left = w0 + w1;
	vec2 right = 1.0 - left;
	vec2 a = (cell - 0.5 + w1 / left) / size;
	vec2 b = (cell + 1.5 + w3 / right) / size;
	float soft = left.y * (left.x * textureLod(map, a, 0.0).r + right.x * textureLod(map, vec2(b.x, a.y), 0.0).r)
			+ right.y * (left.x * textureLod(map, vec2(a.x, b.y), 0.0).r + right.x * textureLod(map, b, 0.0).r);
	return mix(soft, textureLod(map, spot / size, 0.0).r, 0.35);
}

// ผิวน้ำตัดกับตลิ่งที่ค่านี้ของ wetness()
const float SHORE = 0.62;

// ความเป็นน้ำของจุดหนึ่ง ฝั่งคดเคี้ยวเอง
float wetness(sampler2D cells_map, sampler2D noise_map, vec2 at, float cell_width, float border) {
	vec2 bend = vec2(textureLod(noise_map, at * 0.015, 0.0).r, textureLod(noise_map, at.yx * 0.015 + 0.41, 0.0).r) - 0.5;
	bend += (vec2(textureLod(noise_map, at * 0.05 + 0.2, 0.0).r, textureLod(noise_map, at.yx * 0.05 + 0.7, 0.0).r) - 0.5) * 0.45;
	float wet = rounded(cells_map, (at + bend * 1.7) / cell_width + 0.5 + border);
	return wet < 0.5 ? wet * 1.18 : min(1.0, mix(0.59, 1.0, (wet - 0.5) / 0.34));
}

// แนวไม้กั้นน้ำ (Shores): พื้นราบถึงแนวแล้วตกลงน้ำทันที
// wall r ใกล้แนวแค่ไหน g ระยะจากแนว 0.5 คือบนแนว ±1 ช่อง
float behind_wall(float wet, vec2 wall) {
	// ดินตกลงตั้งแต่หลังแผ่นไม้ ไม่ล้นออกมาบังหน้าไม้
	float beyond = (wall.g - 0.5) * 4.0 + 0.20;
	float sharp = beyond <= 0.0 ? 0.0 : mix(0.42, 1.0, min(beyond / 0.5, 1.0));
	return mix(wet, sharp, smoothstep(0.25, 0.75, wall.r));
}

// ผิวน้ำ ต้องตรงกับ GroundView.WATER_HEIGHT
const float WATER_AT = -0.5;

// หญ้าริมน้ำเหลืองลงเท่านี้
const vec3 WANING = vec3(1.16, 0.96, 1.04);

// พื้นยุบต่อจากหาด (Relief.BEACH_DIP) ลงไปเป็นท้องน้ำเท่าไร หลังแนวไม้ตกลงทันที
float bank_drop(float wet, float walled) {
	return mix(pow(smoothstep(0.30, 0.95, wet), 3.0), pow(smoothstep(0.30, 0.95, wet), 1.4), smoothstep(0.25, 0.75, walled)) * 1.5;
}

// 0 หญ้า 1 ทราย ตามความสูงเหนือผิวน้ำของหาด near คือใกล้น้ำทะเลแค่ไหน
// ฝั่งเป็นหาดทรายกว้างเป็นช่วงๆ ช่วงอื่นหญ้าลงไปถึงริมน้ำ เหลือทรายแค่ขอบบางๆ
float beach_at(sampler2D noise_map, vec2 at, float height, float near, float walled) {
	float wide = smoothstep(0.48, 0.60, textureLod(noise_map, at * 0.021 + 0.93, 0.0).r);
	return smoothstep(mix(0.20, 0.66, wide), mix(-0.10, 0.20, wide), height - WATER_AT) * near * (1.0 - smoothstep(0.1, 0.6, walled));
}

// หย่อมหญ้าสีเข้มเป็นวงกว้างในทุ่งสีสด
float dapple(sampler2D noise_map, vec2 at) {
	return smoothstep(0.50, 0.63, textureLod(noise_map, at * 0.024 + 0.77, 0.0).r * 0.8 + textureLod(noise_map, at * 0.085 + 0.2, 0.0).r * 0.2);
}

// ลอนนุ่มๆ ของพื้นที่มีแต่แสงเงา ไม่มีความสูงจริง
vec2 lumps(sampler2D noise_map, vec2 at) {
	return vec2(textureLod(noise_map, at * 0.019 + 0.13, 0.0).r, textureLod(noise_map, at.yx * 0.019 + 0.57, 0.0).r) * 0.45 - 0.225;
}

// ความฟูของหญ้าเป็นลอนเล็กๆ 0 ร่องระหว่างกอ 1 ยอดกอ หญ้าสูงต่ำและแสงเงาคิดจากค่านี้ พื้นไกลๆ ใช้ด้วยจึงนุ่มเหมือนกัน
float fluff(sampler2D noise_map, vec2 at) {
	return smoothstep(0.30, 0.70, textureLod(noise_map, at * 0.115 + 0.47, 0.0).r * 0.72 + textureLod(noise_map, at * 0.33 + 0.09, 0.0).r * 0.28);
}

// แสงบนลอนหญ้า: ด้านที่หันหาแดดอุ่นสว่าง ด้านหลังกอเป็นเงาเขียวอมฟ้า
vec3 fluffed(vec3 color, float here, float sunward) {
	float lit = clamp((here - sunward) * 1.25 + (here - 0.5) * 0.35, -0.5, 0.5);
	return color * mix(vec3(1.0), lit > 0.0 ? vec3(1.20, 1.15, 0.96) : vec3(0.66, 0.80, 0.80), abs(lit) * 2.0 * 0.75);
}

// กอข้างๆ ทางแดดอยู่ห่างแค่นี้
vec2 sunward_of(vec2 at) {
	return at + normalize(sun_way.xz + vec2(0.0001)) * 0.9;
}

// พื้นใต้หญ้าเป็นร่มของใบ ใกล้กล้องเห็นเข้มตามร่อง ไกลจนใบหญ้าหายแล้วสว่างเท่ายอดหญ้า
vec3 under_grass(float far) {
	return mix(vec3(0.60, 0.72, 0.68), vec3(1.0), smoothstep(50.0, 125.0, far));
}


// ทิศแดดสำหรับแสงเงาที่วาดในสี หมุนตามดวงอาทิตย์แต่สูงเท่าเดิมเสมอ พื้นราบจึงสว่างเท่ากันทั้งวัน
vec3 painted_sun() {
	return vec3(normalize(sun_way.xz + vec2(0.0001)) * 0.65, 0.76).xzy;
}

// ด้านที่หันหาแดดอมเหลืองสด ด้านหลังเนินเขียวเข้มอมฟ้า
// bare 1 คือดินหรือทราย เงาอุ่นกว่าหญ้า
vec3 rolled(vec3 color, vec3 lie, float bare) {
	float lit = dot(lie, painted_sun());
	color = mix(color, color * mix(vec3(0.62, 0.80, 0.80), vec3(0.78, 0.75, 0.77), bare), smoothstep(0.70, 0.12, lit));
	return color * mix(vec3(1.0), mix(vec3(1.16, 1.12, 0.94), vec3(1.10, 1.07, 1.06), bare), smoothstep(0.72, 0.98, lit));
}

// โซนภูมิประเทศ (Biomes.Kind หารสี่ อยู่ในช่อง g ของ Soils): 0 ที่ชุ่มน้ำ 1 ที่ราบ 2 เนินป่า 3 ที่ราบสูง 4 ภูเขาหิมะ
// ขอบเขตแหว่งตามลาย middle พื้นและหญ้าต้องเรียกด้วยค่าเดียวกัน
float zone_of(float climate, float middle) {
	return climate * 4.0 + (middle - 0.5) * 0.9 * smoothstep(0.02, 0.25, abs(fract(climate * 4.0 + 0.5) - 0.5));
}

float marshy(float zone) {
	return 1.0 - smoothstep(0.10, 0.90, zone);
}

float highland(float zone) {
	return smoothstep(2.05, 2.95, zone);
}

// หิมะที่ค้างตลอดปีในโซนภูเขา
float frozen(float zone) {
	return smoothstep(3.20, 3.80, zone);
}

// สีหญ้าของแต่ละโซน ที่ราบใช้สีเดิม
vec3 zone_tone(vec3 color, float zone, float middle) {
	float light = 0.97 + 0.08 * smoothstep(0.25, 0.75, middle);
	color = mix(color, vec3(0.440, 0.585, 0.470) * light, marshy(zone) * 0.82);
	color = mix(color, vec3(0.395, 0.570, 0.375) * light, smoothstep(1.10, 1.90, zone) * 0.62);
	return mix(color, mix(vec3(0.800, 0.705, 0.430), vec3(0.835, 0.745, 0.475), middle) * light, highland(zone) * 0.92);
}

// สีทุ่งเปลี่ยนช้าๆ เป็นผืนกว้าง ไม่เป็นด่าง หญ้าและพื้นใช้สีเดียวกันจึงกลืนกัน
// tall 0 หญ้าสั้นสีเขียวตองสด 1 หญ้าสูงอมเหลือง dark คือ dapple()
vec3 meadow(float broad, float middle, float tall, float dark, float zone) {
	// เขียวเต็มผืน (เจ้าของสั่ง) ต่างกันแค่พอไม่แบน เปลี่ยนช้าๆ ไม่มีขอบ
	vec3 color = mix(vec3(0.535, 0.725, 0.400), vec3(0.595, 0.755, 0.420), smoothstep(0.25, 0.75, broad));
	color = mix(color, vec3(0.630, 0.750, 0.425), smoothstep(0.40, 1.0, tall) * 0.30);
	color = mix(color, vec3(0.430, 0.640, 0.390), dark * 0.14);
	color = zone_tone(color, zone, middle);
	color *= 0.98 + 0.04 * smoothstep(0.25, 0.75, middle);
	color = mix(color, color * vec3(1.05, 1.02, 0.88), season.y);
	vec3 dry = mix(vec3(0.68, 0.59, 0.37), vec3(0.80, 0.67, 0.40), smoothstep(0.36, 0.66, middle));
	return paint(mix(color, dry, season.z * (0.45 + 0.40 * smoothstep(0.30, 0.60, broad))));
}
