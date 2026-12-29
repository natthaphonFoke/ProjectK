shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// ทะเลหมอกตอนเช้าบนดอย (Fog of War แบบควัน/หมอกบรรยากาศ ไม่มีก้อนโมเดล 3D แข็งๆ)
// พื้นที่ที่ยังไม่สำรวจจะถูกคลุมด้วยม่านหมอกและเงาสีเย็นมัวๆ พอมองเห็นเค้าโครงทาง ป่า และภูเขาลึกเข้าไปจางๆ แต่ไม่เห็นชัด

#include "painted.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// R = ความยังไม่สำรวจ (0=เปิดแล้ว, 1=หมอกทึบ), G = พื้นที่ที่ได้ยินเสียงแว่ว (?)
uniform sampler2D fog_map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
global uniform sampler2D land_heights : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(64.0, 64.0);
uniform float cell_size = 2.0;
// สีหมอกตามช่วงเวลาของวัน (ยอดหมอกสว่างนวล + แอ่งหมอกสีเย็นอมเทาฟ้า)
uniform vec3 mist_bright = vec3(0.91, 0.94, 0.96);
uniform vec3 mist_deep = vec3(0.56, 0.66, 0.76);
uniform vec3 shadow_tint = vec3(0.58, 0.67, 0.77);
uniform float strength = 1.0;

float land_at(vec2 at) {
	return textureLod(land_heights, ((at / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(land_heights, 0)), 0.0).r;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	// ไม่คลุมท้องฟ้าเหนือขอบฟ้า
	if (depth >= 0.99995 || strength <= 0.001) {
		discard;
	}
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 eye = CAMERA_POSITION_WORLD;
	if (at.y < WATER_AT) {
		at = eye + (at - eye) * ((eye.y - WATER_AT) / max(eye.y - at.y, 0.001));
	}
	float far = distance(at, eye);
	if (far > 580.0) {
		discard;
	}

	// เส้นควันหมอกไหลช้าๆ ตามลม 3 ชั้น เพื่อให้ขอบหมอกและทะเลหมอกพลิ้วธรรมชาติไม่เป็นวงกลมแข็งๆ
	vec2 drift1 = at.xz - WIND * now * 0.42;
	vec2 drift2 = at.xz * 1.35 + vec2(-WIND.y, WIND.x) * now * 0.24 - WIND * now * 0.18;
	vec2 drift3 = at.xz * 0.55 - WIND * now * 0.16;

	float n_broad = textureLod(noise, drift3 * 0.0065 + vec2(0.11, 0.27), 0.0).r;
	float n_mid = textureLod(noise, drift1 * 0.0135 + vec2(0.43, 0.19), 0.0).r;
	float n_wisp = textureLod(noise, drift2 * 0.0290 + vec2(0.71, 0.61), 0.0).r;
	float billow = n_broad * 0.48 + n_mid * 0.34 + n_wisp * 0.18;

	// บิดพิกัดอ่าน fog_map ด้วยควันเล็กน้อย เพื่อให้ชายขอบหมอกรอบหมู่บ้านม้วนตัวเหมือนหมอกจริง
	vec2 curl = (vec2(n_mid, n_wisp) - 0.5) * 4.4;
	vec2 uv = clamp(((at.xz + curl) / cell_size + 0.5) / map_size, vec2(0.001), vec2(0.999));
	vec4 fog_sample = textureLod(fog_map, uv, 0.0);
	float raw_unseen = fog_sample.r;
	float heard = fog_sample.g;

	// ไล่ระดับความหนาที่ชายขอบอย่างนุ่มนวล
	float mask = smoothstep(0.05, 0.88, raw_unseen + (billow - 0.5) * 0.22 * smoothstep(0.02, 0.35, raw_unseen));
	if (mask <= 0.003) {
		discard;
	}

	// หมอกจะหนาในแอ่งหุบเขาและทางเดินต่ำๆ ยอดเขาและยอดสนสูงๆ จะโผล่เป็นเงารางๆ พ้นทะเลหมอก
	float ground = land_at(at.xz);
	float above_ground = max(at.y - max(ground, WATER_AT), 0.0);
	float valley_hold = mix(1.0, 0.74, smoothstep(2.5, 11.5, above_ground));
	float peak_peek = 1.0 - smoothstep(7.5, 16.0, ground) * 0.26;
	float fog_density = mask * valley_hold * peak_peek;

	// เบลอภาพฉากด้านหลังเบาๆ ในเขตหมอกเพื่อให้ดูมัวลึกลับเหมือนมองผ่านควันหมอกตอนเช้า
	vec2 px = (1.0 / VIEWPORT_SIZE) * mix(1.2, 4.2, fog_density);
	vec3 orig = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 blurred = orig * 0.28;
	blurred += textureLod(screen, SCREEN_UV + vec2(px.x, 0.0), 0.0).rgb * 0.12;
	blurred += textureLod(screen, SCREEN_UV - vec2(px.x, 0.0), 0.0).rgb * 0.12;
	blurred += textureLod(screen, SCREEN_UV + vec2(0.0, px.y), 0.0).rgb * 0.12;
	blurred += textureLod(screen, SCREEN_UV - vec2(0.0, px.y), 0.0).rgb * 0.12;
	blurred += textureLod(screen, SCREEN_UV + px * 0.85, 0.0).rgb * 0.06;
	blurred += textureLod(screen, SCREEN_UV - px * 0.85, 0.0).rgb * 0.06;
	blurred += textureLod(screen, SCREEN_UV + vec2(px.x, -px.y) * 0.85, 0.0).rgb * 0.06;
	blurred += textureLod(screen, SCREEN_UV + vec2(-px.x, px.y) * 0.85, 0.0).rgb * 0.06;

	// ลดความสดและหม่นแสงในหมอกให้ดูลึกลับ แต่ยังพอมองเห็นเค้าโครงทางและป่าด้านในจางๆ
	float lum = dot(blurred, vec3(0.299, 0.587, 0.114));
	vec3 muted_scene = mix(vec3(lum), blurred, 0.34) * paint(shadow_tint) * 0.78;

	// ทะเลหมอก 2 โทน + ริ้วควันหมอกไหลตามสันเขา: ยอดหมอกสว่างนวล ตัดกับแอ่งหมอกสีฟ้าเย็นอมขาว
	float ribbon = smoothstep(0.30, 0.82, n_broad * 0.60 + n_wisp * 0.40);
	float wisp_crest = clamp(smoothstep(0.24, 0.78, billow) * 0.65 + ribbon * 0.45, 0.0, 1.0);
	vec3 mist_col = paint(mix(mist_deep, mist_bright, wisp_crest));
	// จุดที่ได้ยินเสียง (?) ให้ม่านหมอกโปร่งขึ้นนิดหนึ่งพร้อมประกายอุ่นจางๆ
	float heard_thin = 1.0 - heard * 0.18;
	mist_col = mix(mist_col, paint(mist_bright * vec3(1.05, 1.00, 0.90)), heard * 0.28);

	// ผสมภาพเบลอหม่นเข้ากับควันหมอก เพื่อให้มองเห็นเค้าโครงทางลึกเข้าไปได้บ้างแต่ไม่ชัดเท่าพื้นที่เปิดแล้ว
	float veil = clamp(mix(0.48, 0.82, wisp_crest) * fog_density * heard_thin, 0.0, 0.85);
	vec3 final_col = mix(muted_scene, mist_col, veil);

	// ความโปร่งใสโดยรวมที่ขอบหมอกจะค่อยๆ ละลายเข้าสู่โลกปกติอย่างไร้รอยต่อ
	float alpha = clamp(fog_density * strength * mix(0.84, 0.94, wisp_crest) * heard_thin, 0.0, 0.92);
	ALBEDO = final_col;
	ALPHA = alpha;
}
