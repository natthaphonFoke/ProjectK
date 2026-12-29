shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// ทะเลหมอกตอนเช้าบนดอยแบบลอยตัว (Volumetric Multi-Layer Floating Sea of Mist)
// ไม่มีก้อนโมเดล 3D แข็งๆ ใช้การไล่แสงผ่านชั้นควันหมอก 8 ชั้นตามแนวสายตา ให้หมอกลอยตัวขึ้นเหนือยอดไม้และหุบเขา
// พื้นที่ที่ยังไม่สำรวจจะเบลอมัวและมีทะเลหมอกลอยคลุม พอมองเห็นเค้าโครงทางและสันเขาลึกเข้าไปจางๆ

#include "painted.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// R = ความยังไม่สำรวจ (0=เปิดแล้ว, 1=หมอกทึบ), G = พื้นที่ที่ได้ยินเสียงแว่ว (?)
uniform sampler2D fog_map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
global uniform sampler2D land_heights : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(64.0, 64.0);
uniform float cell_size = 2.0;
// สีหมอกตามช่วงเวลาของวัน (ยอดหมอกสว่างนวลโดนแดด + แอ่งหมอกสีฟ้าเย็น + เงาหม่นในหมอก)
uniform vec3 mist_bright = vec3(0.96, 0.98, 0.99);
uniform vec3 mist_deep = vec3(0.66, 0.76, 0.87);
uniform vec3 shadow_tint = vec3(0.68, 0.77, 0.88);
uniform float strength = 1.0;

float land_at(vec2 at) {
	return textureLod(land_heights, ((at / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(land_heights, 0)), 0.0).r;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	if (strength <= 0.001) {
		discard;
	}
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	bool is_sky = depth >= 0.99995;
	float sample_d = is_sky ? 0.5 : depth;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, sample_d) * 2.0 - 1.0, 1.0);
	vec3 world_pt = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 dir = normalize(world_pt - eye);

	vec3 at = world_pt;
	if (!is_sky && at.y < WATER_AT) {
		at = eye + (at - eye) * ((eye.y - WATER_AT) / max(eye.y - at.y, 0.001));
	}
	float surf_dist = is_sky ? 175.0 : min(distance(at, eye), 195.0);

	// 1) ชั้นม่านหมอกและเบลอติดฉากพื้น/ป่า (เฉพาะจุดที่ไม่ใช่ท้องฟ้า) เพื่อให้ด้านในหมอกดูมัวแต่พอมองเห็นเค้าโครงทาง
	float base_alpha = 0.0;
	vec3 base_col = vec3(0.0);
	if (!is_sky && surf_dist < 560.0) {
		vec2 d_a = at.xz - WIND * now * 0.36;
		vec2 d_b = at.xz * 1.3 + vec2(-WIND.y, WIND.x) * now * 0.22;
		float nb = textureLod(noise, d_a * 0.008 + vec2(0.11, 0.27), 0.0).r;
		float nm = textureLod(noise, d_b * 0.020 + vec2(0.43, 0.19), 0.0).r;
		vec2 curl = (vec2(nb, nm) - 0.5) * 4.2;
		vec2 uv = clamp(((at.xz + curl) / cell_size + 0.5) / map_size, vec2(0.001), vec2(0.999));
		vec4 f_surf = textureLod(fog_map, uv, 0.0);
		float surf_mask = smoothstep(0.06, 0.88, f_surf.r + (nb - 0.5) * 0.20 * smoothstep(0.02, 0.35, f_surf.r));
		if (surf_mask > 0.005) {
			vec2 px = (1.0 / VIEWPORT_SIZE) * mix(1.0, 3.8, surf_mask);
			vec3 orig = textureLod(screen, SCREEN_UV, 0.0).rgb;
			vec3 blurred = orig * 0.32;
			blurred += textureLod(screen, SCREEN_UV + vec2(px.x, 0.0), 0.0).rgb * 0.14;
			blurred += textureLod(screen, SCREEN_UV - vec2(px.x, 0.0), 0.0).rgb * 0.14;
			blurred += textureLod(screen, SCREEN_UV + vec2(0.0, px.y), 0.0).rgb * 0.14;
			blurred += textureLod(screen, SCREEN_UV - vec2(0.0, px.y), 0.0).rgb * 0.14;
			blurred += textureLod(screen, SCREEN_UV + px * 0.8, 0.0).rgb * 0.06;
			blurred += textureLod(screen, SCREEN_UV - px * 0.8, 0.0).rgb * 0.06;
			float lum = dot(blurred, vec3(0.299, 0.587, 0.114));
			vec3 muted = mix(vec3(lum), blurred, 0.38) * paint(shadow_tint) * 0.80;
			float bill = nb * 0.62 + nm * 0.38;
			vec3 low_mist = paint(mix(mist_deep, mist_bright, smoothstep(0.30, 0.82, bill)));
			float heard_thin = 1.0 - f_surf.g * 0.16;
			base_col = mix(muted, low_mist, clamp(mix(0.32, 0.58, bill) * surf_mask * heard_thin, 0.0, 0.62));
			base_alpha = clamp(surf_mask * 0.72 * heard_thin, 0.0, 0.74);
		}
	}

	// 2) ชั้นทะเลหมอกลอยตัว 8 ชั้น (Volumetric Rising Sea-of-Mist) ลอยสูงเหนือพื้นและยอดไม้ (h = 1.5m..14m)
	// สร้างมิติความลึกและควันหมอกที่ลอยพริ้วขึ้นไปในอากาศจริง พร้อมจางเนียนก่อนขอบฟ้าไม่ให้เป็นริ้วบนฟ้าไกล
	float t_min = 6.0;
	float t_max = min(surf_dist, 145.0);
	float sky_fade = is_sky ? smoothstep(0.08, -0.02, dir.y) : 1.0;
	vec3 vol_col = vec3(0.0);
	float vol_alpha = 0.0;
	if (t_max > t_min + 1.0 && sky_fade > 0.01) {
		float jitter = hash12(FRAGCOORD.xy) - 0.5;
		const int STEPS = 8;
		vec3 col_deep_lin = paint(mist_deep);
		vec3 col_bright_lin = paint(mist_bright);

		for (int i = 0; i < STEPS; i++) {
			float f = clamp((float(i) + 0.5 + jitter * 0.65) / float(STEPS), 0.01, 0.99);
			// กระจายระยะให้ละเอียดช่วงใกล้-กลาง และครอบคลุมถึงแนวเขาไกล
			float t = mix(t_min, t_max, f * f * 0.42 + f * 0.58);
			vec3 p = eye + dir * t;

			// ตรวจขอบแผนที่อย่างนุ่มนวลและจางลงเมื่อไกลมาก เพื่อไม่ให้เกิดริ้วแนวตั้งตรงขอบฟ้า
			vec2 cell_f = p.xz / cell_size + 0.5;
			vec2 uv = cell_f / map_size;
			if (uv.x <= 0.015 || uv.x >= 0.985 || uv.y <= 0.015 || uv.y >= 0.985) {
				continue;
			}
			float edge_fade = smoothstep(0.015, 0.07, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)));
			float far_fade = smoothstep(148.0, 68.0, t);

			float ground = max(land_at(p.xz), WATER_AT);
			float h = p.y - ground;
			// ช่วงความสูงที่ทะเลหมอกลอยตัวอยู่ (ลอยตั้งแต่ระดับพื้นขึ้นไปจนพ้นยอดไม้ ~14 เมตร)
			if (h < -1.0 || h > 16.0) {
				continue;
			}

			// ควันหมอกแต่ละความสูงไหลเร็วต่างกันเล็กน้อย และมีคลื่นยอดหมอกเป็นลอนนุ่มๆ
			float layer_speed = 0.34 + clamp(h * 0.025, 0.0, 0.30);
			vec2 p_drift1 = p.xz - WIND * now * layer_speed + vec2(h * 0.22, -h * 0.14);
			vec2 p_drift2 = p.xz * 1.45 + vec2(-WIND.y, WIND.x) * now * (layer_speed * 0.55) - WIND * now * 0.15;
			float n1 = textureLod(noise, p_drift1 * 0.0075 + vec2(0.17, 0.31), 0.0).r;
			float n2 = textureLod(noise, p_drift2 * 0.0185 + vec2(0.61, 0.13), 0.0).r;
			float billow = n1 * 0.60 + n2 * 0.40;

			// บิดขอบ fog_map ตามควันหมอก ให้ชายหมอกลอยม้วนตัวเป็นระลอก
			vec2 curl = (vec2(n1, n2) - 0.5) * 4.8;
			vec2 fog_uv = clamp(((p.xz + curl) / cell_size + 0.5) / map_size, vec2(0.001), vec2(0.999));
			vec4 fs = textureLod(fog_map, fog_uv, 0.0);
			float f_mask = smoothstep(0.08, 0.85, fs.r + (billow - 0.5) * 0.24 * smoothstep(0.03, 0.35, fs.r));
			if (f_mask <= 0.01) {
				continue;
			}

			// โปรไฟล์ความลอยตัว: ลอยหนาเป็นแพนุ่มๆ ช่วง h = 1.8m..9.5m (เหนือพื้นและคลอเคลียยอดไม้!) แล้วยอดบนเป็นคลื่นลอนจางสู่ฟ้า
			float rise_bottom = smoothstep(-0.8, 2.4, h);
			float cloud_ceiling = 7.8 + billow * 6.8;
			float soft_top = 1.0 - smoothstep(cloud_ceiling - 4.2, cloud_ceiling + 1.8, h);
			float wisp_shape = smoothstep(0.24, 0.80, billow + 0.14 * (1.0 - smoothstep(1.5, 9.5, h)));
			float heard_thin = 1.0 - fs.g * 0.16;

			float step_density = f_mask * edge_fade * far_fade * sky_fade * rise_bottom * soft_top * wisp_shape * heard_thin * 0.32;

			// แสงแดดตอนเช้าจับยอดหมอกที่ลอยสูงเป็นสีขาวครีมสว่าง ขณะที่ฐานหมอกด้านล่างอมฟ้าเย็นมีมิติ
			float sun_lift = clamp(smoothstep(1.5, 10.5, h) * 0.65 + smoothstep(0.35, 0.82, billow) * 0.45, 0.0, 1.0);
			vec3 slice_col = mix(col_deep_lin, col_bright_lin, sun_lift);
			slice_col = mix(slice_col, col_bright_lin * vec3(1.05, 1.00, 0.90), fs.g * 0.22);

			// ผสมแบบ front-to-back volumetric transmittance
			float contrib = step_density * (1.0 - vol_alpha);
			vol_col += slice_col * contrib;
			vol_alpha += contrib;
			if (vol_alpha > 0.84) {
				break;
			}
		}
	}

	// รวมชั้นหมอกลอยตัวด้านหน้า (vol) ทับลงบนชั้นฉากมัวด้านหลัง (base)
	vec3 out_premult = vol_col + base_col * base_alpha * (1.0 - vol_alpha);
	float out_alpha = clamp((vol_alpha + base_alpha * (1.0 - vol_alpha)) * strength, 0.0, 0.90);
	if (out_alpha <= 0.004) {
		discard;
	}
	ALBEDO = out_premult / max(vol_alpha + base_alpha * (1.0 - vol_alpha), 0.001);
	ALPHA = out_alpha;
}
