shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// หมอกบางติดพื้น ยอดไม้กับหลังคาโผล่พ้น ใกล้คนมองใสเสมอ แผ่นเดียวเต็มจอ คิดจากความลึกของภาพ จึงไม่มีขอบตัดกับของในฉาก
// สามแบบตามรูปอ้างอิง: โดนแดดเป็นเขียวครีม ในร่มใต้ต้นไม้เป็นเขียวน้ำทะเลเข้ม ในเมืองไต่ขึ้นผนังหนาตรงซอกตึก บนน้ำเป็นริ้วขาวนวล

#include "painted.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// 1 ใต้อาคาร ลดหนึ่งต่อหนึ่งช่อง (Footings)
uniform sampler2D feet : filter_linear, repeat_disable;
uniform sampler2D cells : filter_linear, repeat_disable;
// g เป็นบึง (Shores) กลางวันหมอกเปิดให้เห็นน้ำใส clear คือเปิดแค่ไหน
uniform sampler2D shores : filter_linear, repeat_disable;
uniform float clear = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
global uniform sampler2D land_heights : filter_linear, repeat_disable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
// บนน้ำและไกลๆ โดนแดด ในร่ม ในเมือง
uniform vec3 tint = vec3(0.83, 0.89, 0.86);
uniform vec3 sunny = vec3(0.39, 0.62, 0.29);
uniform vec3 shady = vec3(0.03, 0.33, 0.25);
uniform vec3 towny = vec3(0.53, 0.62, 0.34);
uniform float power = 0.5;
// กล้องห่างจากจุดที่มองเท่าไร
uniform float reach = 45.0;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

float land_at(vec2 at) {
	return textureLod(land_heights, ((at / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(land_heights, 0)), 0.0).r;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 eye = CAMERA_POSITION_WORLD;
	// น้ำทะเลใส ความลึกที่อ่านได้คือท้องน้ำ หมอกลอยอยู่บนผิว
	if (at.y < WATER_AT) {
		at = eye + (at - eye) * ((eye.y - WATER_AT) / max(eye.y - at.y, 0.001));
	}
	float far = distance(at, eye);
	// พื้นเฉลี่ยรอบๆ หมอกจึงคลุมลอนเตี้ยและค้างในแอ่ง
	vec4 lands = vec4(land_at(at.xz + vec2(2.6, 0.0)), land_at(at.xz - vec2(2.6, 0.0)), land_at(at.xz + vec2(0.0, 2.6)), land_at(at.xz - vec2(0.0, 2.6)));
	float ground = dot(lands, vec4(0.25));
	// ไม่เกาะหน้าผาและไหล่เขา
	float steep = length(lands.xz - lands.yw) / 5.2;
	float settles = (1.0 - smoothstep(0.55, 1.30, steep)) * (1.0 - smoothstep(5.0, 13.0, ground) * 0.85);
	float above = max(at.y - max(ground, WATER_AT), 0.0);
	vec2 spot = cell_uv(at.xz);
	vec2 step_out = 2.6 / (map_size + 2.0 * pad);
	vec4 here = textureLod(cells, spot, 0.0);
	// รอบตัวมีอาคารแน่นแค่ไหน
	float town = 0.0;
	for (int i = 0; i < 6; i++) {
		float turn = float(i) * 1.0472;
		town += textureLod(feet, spot + vec2(cos(turn), sin(turn)) * step_out, 0.0).r;
	}
	town = smoothstep(0.12, 0.45, town / 6.0);
	float woods = 0.0;
	for (int i = 0; i < 4; i++) {
		float turn = float(i) * 1.5708 + 0.6;
		woods += textureLod(cells, spot + vec2(cos(turn), sin(turn)) * step_out * 0.42, 0.0).g;
	}
	woods = max(here.g, woods * 0.25);
	// ตรงที่ภาพมืดคืออยู่ในร่ม
	vec2 blur = vec2(7.0) / VIEWPORT_SIZE;
	vec3 lit = (textureLod(screen, SCREEN_UV + blur, 0.0).rgb + textureLod(screen, SCREEN_UV - blur, 0.0).rgb
			+ textureLod(screen, SCREEN_UV + blur * vec2(1.0, -1.0), 0.0).rgb + textureLod(screen, SCREEN_UV - blur * vec2(1.0, -1.0), 0.0).rgb) * 0.25;
	float shade = smoothstep(0.42, 0.18, pow(dot(lit, vec3(0.3, 0.59, 0.11)), 0.45)) * (1.0 - here.r);
	shade = max(shade, woods * 0.75);
	// มองทั้งเมืองจากไกล: หมอกสูงขึ้นถึงชายคา หลังคากับยอดไม้โผล่พ้นเป็นชั้นๆ
	float whole = smoothstep(58.0, 105.0, reach);
	float low = exp(-above * mix(mix(0.50, 0.30, town), 0.24, whole)) * settles;
	// หย่อมใหญ่สลับกับที่โล่ง ในหย่อมเป็นริ้ว ทั้งหมดลอยไปตามลมช้าๆ
	vec2 blown = at.xz - WIND * now * 0.35;
	float bank = smoothstep(0.38, 0.76, textureLod(noise, blown * vec2(0.0050, 0.0074) + 0.17, 0.0).r);
	bank = mix(bank, 0.45, smoothstep(60.0, 150.0, far));
	float wisps = textureLod(noise, blown * vec2(0.0085, 0.0125), 0.0).r * 0.62 + textureLod(noise, blown.yx * 0.031 + 0.4, 0.0).r * 0.38;
	wisps = smoothstep(0.32, 0.70, wisps);
	// ไกลมากริ้วเล็กจนเป็นจุดด่าง เหลือเป็นผืนเรียบ
	wisps = mix(wisps, 0.6, smoothstep(80.0, 190.0, far));
	float back = smoothstep(0.60, 1.9, far / reach);
	float bright = mix(0.05, 0.24, back) + bank * mix(0.28, 0.68, back) + smoothstep(45.0, 130.0, far) * 0.12 + town * mix(0.10, 0.24, back);
	// กลางวันฟ้าโปร่ง ทะเลไกลยังเห็นเป็นสีฟ้า
	bright += whole * (0.15 + 0.34 * bank + 0.26 * town) * (1.0 - here.r);
	bright *= mix(1.0, 0.86 - 0.50 * clear, here.r);
	float dim = mix(0.34, 0.80, back) * woods + shade * mix(0.06, 0.30, back);
	float amount = max(bright, dim) * mix(0.55, 1.0, wisps) * low;
	amount *= 1.0 - clear * textureLod(shores, spot, 0.0).g * (1.0 - smoothstep(1.0, 2.4, far / reach));
	// บนบกหมอกอมเขียวตามทุ่ง ไกลออกไปกลายเป็นสีเดียวกับฟ้า
	vec3 color = mix(mix(sunny, towny, town), tint, max(here.r, smoothstep(1.2, 4.0, far / reach) * 0.75));
	color = mix(color, shady, shade * (1.0 - smoothstep(1.4, 4.5, far / reach) * 0.6));
	// แดดส่องหมอกของเมืองเป็นสีครีมอุ่น
	color = mix(color, towny * vec3(1.22, 1.12, 1.12), whole * (0.45 + 0.35 * town) * (1.0 - here.r) * (1.0 - shade * 0.4));
	ALBEDO = paint(color);
	ALPHA = clamp(amount * power * 2.2, 0.0, 0.86) * step(far, 600.0);
}
