shader_type canvas_item;
// ภาพหน้าคนแบบวาด 2D: ฉากหลังสีเรียบสองช่อง ขอบวงแหวนขาวนวล

uniform vec4 paper : source_color = vec4(0.74, 0.85, 0.90, 1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.76, 0.83, 1.0);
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
	// พื้นหลังสองช่องสีขอบคม แสงตกจากซ้ายบนเหมือนตัวคน เส้นขอบตัวคนมีในภาพวาดแล้ว
	float side = (UV.x - 0.5) * 0.8 + (UV.y - 0.5) * 0.6;
	float edge = fwidth(side);
	vec3 back = mix(paper.rgb, shade.rgb, smoothstep(0.10 - edge, 0.10 + edge, side));
	vec3 color = mix(back, who.rgb, who.a);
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
