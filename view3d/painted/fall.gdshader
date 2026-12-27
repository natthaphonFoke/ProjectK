shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap, depth_draw_opaque;
// น้ำตก: UV.x ข้ามความกว้าง UV.y หน่วยจากปากน้ำตกลงไป UV2.x 0 ผืนน้ำ 1 ฟองที่ตีน UV2.y ความสูงทั้งหมด
// เส้นน้ำสามเฉดวิ่งลง ขอบแหว่ง ตีนน้ำตกเป็นฟองกลมเดือด

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV2.x > 0.5) {
		// ฟองแต่ละก้อนผุดขึ้นลงไม่พร้อมกัน COLOR.rgb คือกลางก้อน
		float beat = now * 3.2 + UV2.y * 40.0;
		VERTEX += NORMAL * sin(beat) * 0.05;
		VERTEX.y += sin(beat * 0.7) * 0.04;
	} else {
		VERTEX += NORMAL * sin(UV.x * 9.0 + now * 5.0 - UV.y * 2.5) * 0.03;
	}
}

void fragment() {
	if (UV2.x > 0.5) {
		ALBEDO = paint(mix(vec3(0.74, 0.88, 0.90), vec3(0.99, 1.0, 0.98), UV.y));
	} else {
		float fall = UV.y - now * 2.6;
		float strands = texture(noise, vec2(UV.x * 0.42 + at.x * 0.03 + at.z * 0.05, fall * 0.045)).r;
		float thin = texture(noise, vec2(UV.x * 1.15 + 0.4, fall * 0.10)).r;
		float mixd = strands * 0.6 + thin * 0.4;
		vec3 color = mix(vec3(0.33, 0.63, 0.71), vec3(0.55, 0.80, 0.83), smoothstep(0.40, 0.47, mixd));
		color = mix(color, vec3(0.80, 0.93, 0.93), smoothstep(0.50, 0.545, mixd));
		color = mix(color, vec3(0.99, 1.0, 0.98), smoothstep(0.575, 0.61, mixd));
		// ปากน้ำตกและตีนน้ำตกขาวกว่ากลาง
		float ends = max(smoothstep(0.75, 0.25, UV.y) * 0.8, smoothstep(UV2.y - 0.9, UV2.y, UV.y));
		color = mix(color, vec3(0.97, 1.0, 0.98), ends * smoothstep(0.38, 0.52, mixd));
		float rim = min(UV.x, 1.0 - UV.x) + (thin - 0.5) * 0.16;
		if (rim < 0.05) {
			discard;
		}
		color = mix(color, mix(color, vec3(0.86, 0.93, 0.97), 0.7), season.w);
		ALBEDO = paint(color);
	}
	vec3 up = normalize(mix((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, vec3(0.0, 1.0, 0.0), 0.65));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
