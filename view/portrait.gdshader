shader_type canvas_item;
// ภาพหน้าคน: วงกลมฟ้าอ่อน ตัวคนมีเส้นเข้มรอบนอก ขอบวงแหวนขาว

uniform vec4 paper : source_color = vec4(0.80, 0.90, 0.95, 1.0);
uniform vec4 ink : source_color = vec4(0.12, 0.10, 0.12, 1.0);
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
	vec3 back = paper.rgb * mix(1.0, 0.86, smoothstep(0.1, 0.5, far + from.y * 0.25));
	vec3 color = mix(back, who.rgb, who.a);
	// เส้นหมึกตามขอบตัวคน
	float most = 0.0;
	float least = 1.0;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.7854;
		float solid = texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * 0.011).a;
		most = max(most, solid);
		least = min(least, solid);
	}
	color = mix(color, ink.rgb, (most - least) * 0.8);
	color = mix(color, vec3(dot(color, vec3(0.33))), grey);
	// วงแหวน
	float ring = smoothstep(0.418, 0.418 + soft, far);
	vec3 brass = mix(vec3(0.93, 0.95, 0.97), vec3(1.0), 0.5 - from.y);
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
