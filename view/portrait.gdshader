shader_type canvas_item;
// ภาพหน้าคน: พื้นกระดาษวงกลม ตัวคนลงเส้นหมึกรอบนอก ขอบวงแหวนทองเหลือง

uniform vec4 paper : source_color = vec4(0.953, 0.925, 0.855, 1.0);
uniform vec4 ink : source_color = vec4(0.24, 0.18, 0.14, 1.0);
// เลือดที่เหลือ 0 ถึง 1 แสดงที่วงแหวน ค่าลบคือไม่แสดง
uniform float health = -1.0;
uniform float grey = 0.0;
varying float seen;

void vertex() {
	seen = COLOR.a;
}

float outline(sampler2D picture, vec2 at, float far) {
	float most = 0.0;
	float least = 1.0;
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7854;
		float solid = texture(picture, at + vec2(cos(turn), sin(turn)) * far).a;
		most = max(most, solid);
		least = min(least, solid);
	}
	return most - least;
}

void fragment() {
	vec2 from = UV - 0.5;
	float far = length(from);
	float soft = fwidth(far);
	vec4 who = texture(TEXTURE, UV);
	vec3 back = paper.rgb * mix(1.0, 0.86, smoothstep(0.1, 0.5, far + from.y * 0.25));
	vec3 color = mix(back, who.rgb, who.a);
	color = mix(color, ink.rgb, outline(TEXTURE, UV, 0.011) * 0.8);
	color = mix(color, vec3(dot(color, vec3(0.33))), grey);
	// วงแหวน
	float ring = smoothstep(0.418, 0.418 + soft, far);
	vec3 brass = mix(vec3(0.62, 0.46, 0.29), vec3(0.88, 0.74, 0.54), 0.5 - from.y - from.x * 0.4);
	if (health >= 0.0) {
		float turn = fract(atan(from.x, -from.y) / TAU);
		vec3 blood = mix(vec3(0.80, 0.30, 0.22), vec3(0.47, 0.66, 0.34), smoothstep(0.3, 0.7, health));
		brass = turn < health ? blood * (1.12 - from.y * 0.4) : vec3(0.27, 0.30, 0.34);
	}
	color = mix(color, brass, ring);
	float line = max(smoothstep(soft * 1.8, 0.0, abs(far - 0.418)), smoothstep(0.488 - soft, 0.488, far));
	color = mix(color, ink.rgb * 1.3, line * 0.9);
	COLOR = vec4(color, seen * (1.0 - smoothstep(0.5 - soft, 0.5, far)));
}
