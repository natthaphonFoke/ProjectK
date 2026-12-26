// ของที่ใช้ร่วมกันในภาพแนวภาพวาด: ลม จานสี และสีทุ่งหญ้า
// now คือวินาทีที่ผ่านไป ตั้งจาก Look.advance()

uniform float now = 0.0;
// น้ำหนักของฤดู: ใบไม้ผลิ ร้อน ใบไม้ร่วง หิมะ ตั้งจาก Look.set_season()
global uniform vec4 season;
const vec3 SNOW = vec3(0.835, 0.87, 0.91);
const vec2 WIND = vec2(0.93, 0.36);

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

// ทุ่งเป็นปื้นใหญ่สลับสี หญ้าและพื้นใช้สีเดียวกันจึงกลืนกัน
vec3 meadow(float broad, float middle) {
	vec3 color = mix(vec3(0.45, 0.61, 0.47), vec3(0.62, 0.72, 0.45), smoothstep(0.36, 0.62, broad));
	color = mix(color, vec3(0.74, 0.77, 0.50), smoothstep(0.50, 0.78, middle) * 0.7);
	color = mix(color, color * vec3(1.07, 1.04, 0.86), season.y);
	vec3 dry = mix(vec3(0.66, 0.58, 0.38), vec3(0.79, 0.66, 0.40), smoothstep(0.36, 0.66, middle));
	return paint(mix(color, dry, season.z * (0.45 + 0.40 * smoothstep(0.30, 0.60, broad))));
}
