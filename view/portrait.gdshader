shader_type canvas_item;
// ภาพหน้าคน: ฉากหลังระบายสีน้ำฟ้าไล่ลงครีมอุ่น ตัวคนมีเส้นน้ำตาลบางๆ รอบนอก ขอบวงแหวนขาวนวล

uniform vec4 paper : source_color = vec4(0.74, 0.85, 0.90, 1.0);
uniform vec4 warm : source_color = vec4(0.98, 0.92, 0.80, 1.0);
uniform vec4 ink : source_color = vec4(0.30, 0.20, 0.20, 1.0);
// เลือดที่เหลือ 0 ถึง 1 แสดงที่วงแหวน ค่าลบคือไม่แสดง
uniform float health = -1.0;
uniform float grey = 0.0;
varying float seen;

void vertex() {
	seen = COLOR.a;
}

void fragment() {
	vec2 from = UV - 0.5;
	float far = length(from);
	float soft = fwidth(far);
	vec4 who = texture(TEXTURE, UV);
	// คราบสีน้ำเป็นปื้นนุ่มๆ ไม่ใช่สีเรียบ
	float stain = sin(UV.x * 9.0 + sin(UV.y * 7.0) * 1.6) * sin(UV.y * 8.0 - UV.x * 3.0);
	vec3 back = mix(paper.rgb, warm.rgb, smoothstep(0.15, 0.85, UV.y + 0.07 * stain)) * (1.0 + 0.025 * stain);
	back *= mix(1.0, 0.90, smoothstep(0.25, 0.5, far));
	vec3 color = mix(back, who.rgb, who.a);
	// เส้นรอบตัวคน วัดจากความทึบเฉลี่ยรอบจุด เส้นจึงโค้งเรียบไม่เป็นขั้น
	float around = 0.0;
	for (int i = 0; i < 16; i++) {
		float angle = float(i) * 0.3927;
		around += texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * 0.013).a;
	}
	around /= 16.0;
	color = mix(color, ink.rgb, smoothstep(0.02, 0.34, around) * (1.0 - who.a) * 0.72);
	color = mix(color, vec3(dot(color, vec3(0.33))), grey);
	// วงแหวน
	float ring = smoothstep(0.418, 0.418 + soft, far);
	vec3 brass = mix(vec3(0.95, 0.93, 0.89), vec3(1.0, 0.995, 0.98), 0.5 - from.y);
	if (health >= 0.0) {
		float turn = fract(atan(from.x, -from.y) / TAU);
		vec3 blood = mix(vec3(0.90, 0.33, 0.27), vec3(0.42, 0.75, 0.29), smoothstep(0.3, 0.7, health));
		brass = turn < health ? blood * (1.12 - from.y * 0.4) : vec3(0.86, 0.88, 0.91);
	}
	color = mix(color, brass, ring);
	float line = max(smoothstep(soft * 1.8, 0.0, abs(far - 0.418)) * 0.35, smoothstep(0.488 - soft, 0.488, far) * 0.22);
	color = mix(color, ink.rgb, line);
	COLOR = vec4(color, seen * (1.0 - smoothstep(0.5 - soft, 0.5, far)));
}
