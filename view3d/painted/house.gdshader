shader_type spatial;
#ifdef FAINT
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, depth_prepass_alpha;
#else
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#endif
// อาคารจาก houses.glb สีล้วนไม่มีภาพ
// UV.x ช่องสี (0 หลังคา 6 บานหน้าต่าง เปลี่ยนได้ทีละหลัง 17 กับ 18 ไม้ตากแดดฝนของสะพานและแนวกั้นน้ำ) UV.y แสงที่วาดไว้ UV2.x เลขสุ่มของชิ้นหรือความหลวมของผ้า UV2.y 0 นิ่ง 0.25 ใบไม้ 1 ผ้า

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform bool carved = false;
uniform vec3 roof : source_color = vec3(0.6, 0.4, 0.35);
uniform vec3 shutter : source_color = vec3(0.3, 0.5, 0.45);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float glow = 0.0;
// อาคารที่กำลังสร้างเห็นแค่ความสูงนี้
uniform float built_to = 1000.0;
// พื้นที่อาคารตั้งอยู่ ใช้คู่กับ built_to
uniform float stands_on = 0.0;
const vec3 PALETTE[19] = {
	vec3(0.62, 0.42, 0.36), vec3(0.985, 0.975, 0.960), vec3(0.690, 0.555, 0.475), vec3(0.610, 0.610, 0.655),
	vec3(0.50, 0.53, 0.60), vec3(0.23, 0.26, 0.32), vec3(0.31, 0.52, 0.47), vec3(0.50, 0.38, 0.29),
	vec3(0.69, 0.57, 0.44), vec3(0.47, 0.62, 0.34), vec3(0.92, 0.60, 0.66), vec3(0.93, 0.74, 0.38),
	vec3(0.800, 0.755, 0.690), vec3(0.30, 0.30, 0.34), vec3(0.78, 0.33, 0.29), vec3(0.88, 0.75, 0.44),
	vec3(0.56, 0.80, 0.98), vec3(0.725, 0.630, 0.625), vec3(0.560, 0.505, 0.490)};
global uniform sampler2D land_heights : filter_linear, repeat_disable;
varying vec3 at;
varying float above;
varying vec3 seen_normal;
varying vec3 facing;
varying flat int slot;
// 1 คือบ้านที่ติดน้ำ โคนผนังและเสามีคราบเขียว (HomeBuilder.SOAKED)
varying flat float soaked;
// แต้มกลมที่หันหาคนมอง (facing_dab ใน tools/blender/dabs.py): ตำแหน่งในแต้ม -1 ถึง 1 เลขสุ่มของแต้ม และ 1 ถ้าเป็นแต้ม
varying vec4 dab;
varying flat vec2 dots_out;

// ความกว้างของจุดสีบนพุ่มไม้และเถาวัลย์ เท่ากับ DOT ใน leaf.gdshader
const float LEAF_DOT = 0.085;

// จุดกลมที่ใกล้สุดในแต้ม xy กลางจุด z ระยะถึงกลางจุด เหมือนใน leaf.gdshader
vec3 speckle_flat(vec2 spot) {
	vec2 home = floor(spot - 0.5);
	vec3 best = vec3(0.0, 0.0, 9.0);
	for (int i = 0; i < 4; i++) {
		vec2 cell = home + vec2(float(i & 1), float(i >> 1));
		vec2 middle = cell + 0.5 + (fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 437.585) - 0.5) * 0.5;
		float away = distance(spot, middle);
		best = away < best.z ? vec3(middle, away) : best;
	}
	return best;
}

// จุดสีกลมที่ใกล้สุดในเนื้อพุ่ม x ระยะถึงกลางจุด y เลขสุ่มของจุด
vec2 speckle(vec3 spot) {
	vec3 home = floor(spot - 0.5);
	vec2 best = vec2(9.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec3 cell = home + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 pick = fract(sin(vec3(dot(cell, vec3(127.1, 311.7, 74.7)), dot(cell, vec3(269.5, 183.3, 246.1)), dot(cell, vec3(113.5, 271.9, 124.6)))) * 437.585);
		float away = distance(spot, cell + 0.5 + (pick - 0.5) * 0.5);
		best = away < best.x ? vec2(away, pick.x) : best;
	}
	return best;
}

void vertex() {
	VERTEX *= grown(INSTANCE_CUSTOM.y);
	vec3 root = MODEL_MATRIX[3].xyz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	above = at.y - root.y;
	// ของในสวน (COLOR.a เป็น 0) ยกหรือลดตามพื้นใต้ตัวเอง รั้วจึงเอียงไปกับเนิน 4 จุดต่อช่อง ช่องละ 2 หน่วย ตรงกับ Relief
	if (COLOR.a < 0.25) {
		float lift = textureLod(land_heights, ((at.xz / 2.0 + 0.5) * 4.0 + 0.5) / vec2(textureSize(land_heights, 0)), 0.0).r - root.y;
		VERTEX.y += lift;
		at.y += lift;
	}
	float power = gust(root.xz);
	vec3 push = vec3(0.0);
	if (UV2.y > 0.75) {
		float loose = UV2.x;
		float wave = sin(now * 2.3 - loose * 5.0 + at.x * 0.7 + at.z) * (0.25 + 0.75 * power);
		push = NORMAL * (0.35 + wave) * loose * 0.14 + vec3(WIND.x, 0.0, WIND.y) * loose * power * 0.10;
	} else if (UV2.y > 0.1) {
		float phase = UV2.x * 40.0;
		push = vec3(sin(now * 4.9 + phase), cos(now * 4.1 + phase * 1.7), sin(now * 5.7 + phase * 2.3)) * 0.018 * (0.3 + power);
	}
	dab = vec4(0.0);
	dots_out = vec2(1.5);
	if (CUSTOM0.x > 0.5 && CUSTOM0.w > 0.001) {
		dab = vec4(CUSTOM0.x * 2.0 - 3.0, CUSTOM0.y * 2.0 - 1.0, UV2.x, 1.0);
		mat3 turn = mat3(MODEL_MATRIX);
		vec2 size = vec2(abs(CUSTOM0.z), CUSTOM0.w);
		dots_out = max(size * length(turn[0]) / LEAF_DOT, vec2(1.5));
		vec2 corner = dab.xy * size;
		float roll = CUSTOM0.z < 0.0 ? (UV2.x - 0.5) * 0.9 : UV2.x * 40.0;
		corner = vec2(corner.x * cos(roll) - corner.y * sin(roll), corner.x * sin(roll) + corner.y * cos(roll));
		push += transpose(turn) * (INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y) / length(turn[0]);
	}
	VERTEX += push;
	slot = int(UV.x * 16.0);
	soaked = step(0.25, COLOR.a) * step(COLOR.a, 0.75);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	seen_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	if (at.y - stands_on > built_to + (texture(noise, at.xz * 0.35).r - 0.5) * 0.7) {
		discard;
	}
	// ในภาพสะท้อน เสาส่วนที่จมน้ำต้องไม่บังสิ่งที่สะท้อน
	if (INV_VIEW_MATRIX[2].y < 0.0 && at.y < mirror_plane) {
		discard;
	}
	float leaf_tone = 1.0;
	if (dab.w > 0.5) {
		float out_by = length(dab.xy);
		if (slot == 9) {
			vec2 spot = dab.xy * dots_out + dab.z * 37.0;
			float crisp = 1.0 - smoothstep(0.30, 0.80, max(fwidth(spot.x), fwidth(spot.y)));
			vec3 dots = crisp > 0.05 ? speckle_flat(spot) : vec3(spot, 0.0);
			float luck = fract(sin(dot(dots.xy, vec2(12.99, 78.23))) * 437.5);
			float dot_out = length((dots.xy - dab.z * 37.0) / dots_out);
			bool kept = dots.z < 0.40 + 0.16 * luck && dot_out + 0.42 * luck < 1.0;
			if (crisp > 0.05 ? out_by > mix(0.78, 0.48, crisp) && !kept : out_by > 0.78) {
				discard;
			}
			leaf_tone = 1.0 + (luck - 0.5) * 0.28 * crisp * smoothstep(0.62, 0.40, dots.z);
		} else if (out_by > 0.92 + 0.06 * sin(atan(dab.y, dab.x) * 3.0 + dab.z * 30.0)) {
			discard;
		}
	}
	vec3 base = PALETTE[slot];
	float mark = UV2.x;
	if (slot == 0) {
		base = pow(roof, vec3(1.0 / 2.2));
		// หลังคาทุกหลังหม่นและอมม่วงเข้าชุดกัน สีของแต่ละย่านยังต่างกันอยู่
		base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 0.80) * vec3(0.97, 0.90, 1.01);
		// กระเบื้องแต่ละแผ่นสีเพี้ยนกันเล็กน้อย บางแผ่นซีด บางแผ่นมีมอส
		base = mix(base, base.gbr, (mark - 0.5) * 0.08);
		base = mix(base, vec3(0.80, 0.72, 0.62), step(0.90, mark) * 0.12);
		base = mix(base, vec3(0.52, 0.58, 0.40), step(mark, 0.07) * 0.20);
	} else if (slot == 6) {
		base = pow(shutter, vec3(1.0 / 2.2));
	} else if (slot == 3 || slot == 4 || slot == 12) {
		base = mix(base, base * vec3(1.04, 0.97, 0.90), step(0.55, mark));
		base = mix(base, base * vec3(0.90, 0.98, 1.06), step(mark, 0.28));
	} else if (slot == 9) {
		base = mix(base, vec3(0.62, 0.70, 0.36), step(0.72, mark) * 0.45);
		base = mix(base, vec3(0.30, 0.50, 0.38), step(mark, 0.35) * 0.45);
	}
	// ฝีแปรง: ปื้นใหญ่บนผนังและเส้นลากตามแนวราบ
	vec2 along = vec2(dot(at.xz, vec2(-facing.z, facing.x)), at.y);
	along = abs(facing.y) > 0.75 ? at.xz : along;
	// รูปสลักผิวโค้งทั้งตัว ลายที่หมุนตามผิวจะกลายเป็นเสี้ยน
	along = carved ? vec2(at.x + at.z * 0.6, at.y + at.z * 0.4) : along;
	float blot = texture(noise, along * 0.16 + 0.3).r - 0.5;
	float stroke = texture(noise, along * vec2(0.22, 0.95)).r - 0.5;
	float light = UV.y + (blot * (slot == 1 ? 0.50 : 0.34) + stroke * 0.22) * (carved ? 0.45 : 1.0);
	// ชื้นและเขียวใกล้พื้น
	float damp = smoothstep(1.15, 0.0, above + blot * 1.6) * (1.0 - smoothstep(0.3, 0.7, abs(facing.y)));
	base = mix(base, base * vec3(0.76, 0.90, 0.76), damp * (slot == 1 || carved ? 0.35 : slot >= 17 ? 0.15 : 0.8));
	if (soaked > 0.5 && slot != 5 && slot != 9 && slot != 10) {
		// คราบตะไคร่ไต่ขึ้นเป็นลิ้นไม่เท่ากัน เข้มสุดที่ผิวน้ำ
		float tongue = texture(noise, along * vec2(0.55, 0.07) + 0.6).r - 0.5;
		float stain = smoothstep(0.62, -0.10, above + blot * 0.7 - tongue * 1.5) * (1.0 - smoothstep(0.4, 0.8, abs(facing.y)));
		base = mix(base, mix(vec3(0.47, 0.58, 0.42), base * vec3(0.62, 0.82, 0.62), 0.45), stain * 0.72);
	}
	// ปูนขาวในเงายังสว่างเหมือนโดนแสงสะท้อนจากน้ำและทุ่ง
	vec3 dim = base * (slot == 1 ? vec3(0.88, 0.90, 0.93) : vec3(0.76, 0.80, 0.87));
	// ร่องของรูปสลักต้องเข้มพอให้เห็นนิ้วมือ เข็มขัด และรอยพับ
	dim = carved ? base * vec3(0.40, 0.44, 0.52) : dim;
	vec3 bright = min(base * vec3(1.08, 1.05, 0.98), vec3(1.0));
	vec3 color = mix(dim, bright, clamp(light, 0.0, 1.12));
	if (slot == 9 || slot == 10) {
		// พุ่มไม้และเถาวัลย์แบ่งสามชั้นและเป็นจุดสีกลมเล็กๆ เหมือนต้นไม้ (leaf.gdshader) ไกลจนจุดเล็กกว่าพิกเซลแล้วเรียบ
		vec3 spot = at / LEAF_DOT;
		vec3 wide = fwidth(spot);
		float crisp = (1.0 - smoothstep(0.30, 0.80, max(wide.x, max(wide.y, wide.z)))) * (1.0 - dab.w);
		vec2 dots = crisp > 0.05 ? speckle(spot) : vec2(0.0, 0.5);
		// ดอกไม้เล็กอยู่แล้ว ไม่เจาะขอบ
		if (slot == 9 && dots.x > 0.60 + 0.12 * dots.y) {
			discard;
		}
		float leaves = mix(0.5, dots.y, crisp);
		base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 0.80);
		float light_of = UV.y * 0.76 + dot(facing, sun_way) * 0.42 - 0.06 + (fract(mark * 7.31) - 0.5) * 0.10 + (leaves - 0.5) * 0.34;
		color = mix(base * (slot == 9 ? vec3(0.42, 0.58, 0.68) : vec3(0.66, 0.54, 0.72)), base * vec3(0.90, 0.95, 0.95), smoothstep(0.02, 0.46, light_of));
		color = mix(color, min(base * vec3(1.12, 1.09, 0.97) + 0.03, vec3(1.0)), smoothstep(0.56, 0.98, light_of));
	}
	color *= leaf_tone * (1.0 + 0.10 * dab.y * dab.w);
	ALBEDO = paint(max(color, vec3(0.0))) * COLOR.rgb;
#ifdef FAINT
	// ของที่ยังไม่ได้วาง (RoadGhost)
	ALPHA = FAINT;
#endif
	vec3 lit = seen_normal;
	// หิมะบนหลังคาและของทุกชิ้นที่หงายขึ้น ขอบเป็นปื้นไม่เรียบ
	if (season.w > 0.0 && slot != 5) {
		float up = facing.y;
		float cover = smoothstep(0.34, 0.50, up + blot * 0.5 + stroke * 0.25);
		// หิมะอุดร่องระหว่างกระเบื้องด้วย ไม่อย่างนั้นขอบแผ่นเห็นเป็นจุดดำทั้งหลังคา
		bool under_roof = facing.y < -0.5 && dot(facing, CAMERA_POSITION_WORLD - at) < 0.0;
		cover = slot == 0 || under_roof ? max(cover, 0.72 + blot * 0.4) : cover;
		cover *= smoothstep(0.05, 0.75, season.w + blot * 0.6);
		lit = under_roof ? mix(lit, -lit, step(0.5, cover)) : lit;
		ALBEDO = mix(ALBEDO, paint(SNOW * mix(0.80, 1.0, clamp(light, 0.0, 1.0))), cover * 0.94);
	}
	if (slot == 1) {
		EMISSION = ALBEDO * vec3(0.050, 0.060, 0.075) * (1.0 - clamp(glow, 0.0, 1.0));
	}
	if (slot == 5) {
		// บานกระจกสว่างไม่เท่ากัน บางบานมืด
		EMISSION = paint(vec3(1.0, 0.74, 0.36)) * glow * mix(0.25, 1.3, step(0.22, fract(mark * 7.0))) * (0.8 + 0.5 * stroke);
	}
	if (slot == 16) {
		// ของวิเศษเรืองแสงเอง กลางวันแค่เรื่อๆ
		EMISSION = paint(vec3(0.49, 0.78, 1.0)) * (0.18 + glow * 1.1) * (0.8 + 0.2 * sin(now * 1.7 + at.x * 3.0 + at.z * 2.0));
	}
	NORMAL = normalize(lit);
	ROUGHNESS = 1.0;
}
