shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// โต๊ะแผนที่จาก realm.glb สีล้วนไม่มีภาพ
// UV.x ช่องสี UV.y แสงที่วาดไว้ UV2.x ความหลวมของผ้า UV2.y 0.5 ใบไม้ รวงข้าว และเปลวไฟ 1 ผ้า

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

const vec3 PALETTE[16] = {
	vec3(0.62, 0.74, 0.47), vec3(0.76, 0.79, 0.50), vec3(0.47, 0.66, 0.56), vec3(0.93, 0.86, 0.68),
	vec3(0.36, 0.63, 0.70), vec3(0.66, 0.66, 0.70), vec3(0.97, 0.96, 0.93), vec3(0.90, 0.80, 0.62),
	vec3(0.80, 0.50, 0.38), vec3(0.96, 0.92, 0.84), vec3(0.60, 0.44, 0.33), vec3(0.27, 0.25, 0.30),
	vec3(0.96, 0.78, 0.36), vec3(0.83, 0.38, 0.33), vec3(0.41, 0.62, 0.42), vec3(0.58, 0.80, 0.80)};
varying vec3 tone;
varying vec3 seen_normal;

void vertex() {
	int slot = int(UV.x * 16.0);
	vec3 base = PALETTE[slot];
	if (slot <= 2 || slot == 14) {
		base = mix(base, vec3(0.85, 0.66, 0.38), season.z * 0.55);
		base = mix(base, SNOW, season.w * (slot == 14 ? 0.45 : 0.85));
	}
	float power = gust(VERTEX.xz * 5.0);
	if (UV2.y > 0.75) {
		VERTEX += vec3(0.0, 0.0, 1.0) * sin(now * 4.0 - UV2.x * 3.0 + VERTEX.x * 9.0) * 0.035 * (0.3 + power);
	} else if (UV2.y > 0.25) {
		VERTEX.x += sin(now * 2.6 + VERTEX.x * 3.0 + VERTEX.y * 7.0) * 0.012 * (0.4 + power);
	}
	seen_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 dim = base * vec3(0.60, 0.70, 0.80);
	tone = paint(mix(dim, min(base * vec3(1.08, 1.05, 0.98), vec3(1.0)), UV.y));
}

void fragment() {
	ALBEDO = tone;
	NORMAL = normalize(seen_normal);
	ROUGHNESS = 1.0;
}
