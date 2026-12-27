// ของที่ใช้ร่วมกันในภาพแนวภาพวาด: ลม จานสี และสีทุ่งหญ้า
// now คือวินาทีที่ผ่านไป ตั้งจาก Look.advance()

uniform float now = 0.0;
// น้ำหนักของฤดู: ใบไม้ผลิ ร้อน ใบไม้ร่วง หิมะ ตั้งจาก Look.set_season()
global uniform vec4 season;
const vec3 SNOW = vec3(0.835, 0.87, 0.91);
const vec2 WIND = vec2(0.93, 0.36);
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

// ความเป็นน้ำของจุดหนึ่ง ฝั่งคดเคี้ยวเอง ริมน้ำอยู่ที่ 0.59 เสมอ
float wetness(sampler2D cells_map, sampler2D noise_map, vec2 at, float cell_width, float border) {
	vec2 bend = vec2(textureLod(noise_map, at * 0.015, 0.0).r, textureLod(noise_map, at.yx * 0.015 + 0.41, 0.0).r) - 0.5;
	bend += (vec2(textureLod(noise_map, at * 0.05 + 0.2, 0.0).r, textureLod(noise_map, at.yx * 0.05 + 0.7, 0.0).r) - 0.5) * 0.45;
	float wet = rounded(cells_map, (at + bend * 1.7) / cell_width + 0.5 + border);
	return wet < 0.5 ? wet * 1.18 : min(1.0, mix(0.59, 1.0, (wet - 0.5) / 0.34));
}

// ลอนนุ่มๆ ของพื้นที่มีแต่แสงเงา ไม่มีความสูงจริง
vec2 lumps(sampler2D noise_map, vec2 at) {
	return vec2(textureLod(noise_map, at * 0.019 + 0.13, 0.0).r, textureLod(noise_map, at.yx * 0.019 + 0.57, 0.0).r) - 0.5;
}

// ด้านที่หันหาแดดอมเหลืองสด ด้านหลังเนินเขียวเข้มอมฟ้า
// bare 1 คือดินหรือทราย เงาอุ่นกว่าหญ้า
vec3 rolled(vec3 color, vec3 lie, float bare) {
	float lit = dot(lie, vec3(-0.46, 0.76, 0.46));
	color = mix(color, color * mix(vec3(0.46, 0.66, 0.68), vec3(0.66, 0.62, 0.64), bare), smoothstep(0.70, 0.12, lit));
	return color * mix(vec3(1.0), vec3(1.16, 1.12, 0.94), smoothstep(0.72, 0.98, lit));
}

// สีทุ่งเปลี่ยนช้าๆ เป็นผืนกว้าง ไม่เป็นด่าง หญ้าและพื้นใช้สีเดียวกันจึงกลืนกัน
// tall 0 หญ้าสั้นสีเขียวตองสด 1 หญ้าสูงอมเหลือง
vec3 meadow(float broad, float middle, float tall) {
	vec3 color = mix(vec3(0.560, 0.690, 0.395), vec3(0.690, 0.785, 0.420), smoothstep(0.32, 0.66, broad));
	color = mix(color, vec3(0.710, 0.810, 0.425), (1.0 - smoothstep(0.10, 0.60, tall)) * 0.50);
	color = mix(color, vec3(0.750, 0.775, 0.440), smoothstep(0.50, 0.95, tall) * 0.45);
	color *= 0.95 + 0.10 * smoothstep(0.30, 0.70, middle);
	color = mix(color, color * vec3(1.05, 1.02, 0.88), season.y);
	vec3 dry = mix(vec3(0.68, 0.59, 0.37), vec3(0.80, 0.67, 0.40), smoothstep(0.36, 0.66, middle));
	return paint(mix(color, dry, season.z * (0.45 + 0.40 * smoothstep(0.30, 0.60, broad))));
}
