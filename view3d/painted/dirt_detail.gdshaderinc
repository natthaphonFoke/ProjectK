// รายละเอียดของดินบนถนนและในลานของแปลง: รอยล้อ กรวด รอยแตก ฝุ่นหิน และขี้เลื่อย ทั้งหมดเป็นปื้นพู่กัน ไม่ใช่ภาพถ่าย
// ใช้ place, cell_size, noise, soil_paint, nearest_stone() และ sun_way ของ ground.gdshader

uniform bool is_detailed = false;
// r ฝุ่นหิน g ขี้เลื่อย b ลึกจากขอบแปลง a แนวล้อ (YardMarks) กรอบหน่วยเป็นช่อง
uniform sampler2D yard_marks : filter_linear, repeat_disable;
uniform vec2 marks_from = vec2(0.0);
uniform vec2 marks_size = vec2(1.0);
// ค่าของ roads ที่กลางทางดิน ล้อห่างกลางทางกี่ช่อง และรอยล้อกว้างแค่ไหน
const float WAY_MIDDLE = 0.76;
const float WHEEL_OUT = 0.185;
const float WHEEL_WIDE = 0.062;

vec4 yard_mark(vec2 at) {
	vec2 uv = (at / cell_size + 0.5 - marks_from) / marks_size;
	return any(greaterThan(abs(uv - 0.5), vec2(0.5))) ? vec4(0.0) : texture(yard_marks, uv);
}

// ร่องล้อสองเส้นคดนิดๆ ขาดเป็นช่วง 1 คือก้นร่อง
float wheel_rut(float deep, vec2 at) {
	float off = abs(WAY_MIDDLE - deep + (texture(noise, at * 0.05 + 0.27).r - 0.5) * 0.10 - WHEEL_OUT);
	float ragged = (texture(noise, at * 0.55 + 0.4).r - 0.5) * 0.05;
	float lasts = smoothstep(0.34, 0.50, texture(noise, at * 0.045 + 0.71).r);
	return smoothstep(WHEEL_WIDE, WHEEL_WIDE * 0.25, off + ragged) * mix(0.35, 1.0, lasts) * step(0.05, deep);
}

// ผิวดินสูงต่ำ: ร่องล้อจม เนื้อดินเป็นลอนเล็ก
float soil_rise(float rut, vec2 at) {
	return texture(noise, at * 0.42 + 0.13).r * 0.22 + texture(noise, at * 1.15).r * 0.07 - rut * 0.26;
}

// color สีดินเดิม deep แนวล้อ amount เป็นดินแค่ไหน mark จาก yard_mark() on_yard 1 คือในแปลง
vec3 detailed_dirt(vec3 color, float deep, float deep_sunward, vec4 mark, float on_yard, float grassy) {
	float coarse = texture(noise, place * 0.19 + 0.09).r;
	float fine = texture(noise, place * 0.83 + 0.33).r;
	float tick = texture(soil_paint, place / 2.6 + 0.17).a - 0.5;
	// แสงลากผิว: เทียบความสูงกับจุดที่ขยับไปทางแดด
	vec2 to_sun = normalize(sun_way.xz + vec2(0.0001)) * 0.10;
	float rut = wheel_rut(deep, place);
	float slope = soil_rise(rut, place) - soil_rise(wheel_rut(deep_sunward, place + to_sun), place + to_sun);
	color *= 1.0 + clamp(slope * 1.5, -0.24, 0.20);
	// ก้นร่องชื้นเข้ม สันกลางทางซีดและแห้ง
	color = mix(color, color * vec3(0.80, 0.76, 0.73), rut * 0.75);
	color *= 1.0 + 0.06 * smoothstep(0.50, 0.66, coarse) - 0.07 * smoothstep(0.46, 0.34, coarse);
	color *= 1.0 + tick * 0.34;
	// ในแปลง: ริมรั้วไม่มีใครเดิน ดินเข้มและมีหญ้าเตี้ยแซม
	float still = on_yard * smoothstep(0.75, 0.15, mark.b + (coarse - 0.5) * 0.9);
	color = mix(color, color * vec3(0.80, 0.78, 0.74), still * 0.8);
	float weeds = max(still * smoothstep(0.56, 0.66, fine * 0.35 + coarse * 0.65), grassy * smoothstep(0.50, 0.60, fine));
	color = mix(color, paint(mix(vec3(0.42, 0.53, 0.30), vec3(0.58, 0.64, 0.34), smoothstep(0.40, 0.66, fine))) * (1.0 + tick * 0.5), weeds * 0.72);

	// ฝุ่นหินซีดจับเป็นปื้นรอบที่ทำงาน ขอบแหว่ง เข้มในร่องล้อ
	float dust = smoothstep(0.36, 0.70, mark.r + (coarse - 0.5) * 0.8 + (fine - 0.5) * 0.25);
	float film = smoothstep(0.05, 0.40, mark.r + (coarse - 0.5) * 0.5);
	vec3 powder = paint(mix(vec3(0.725, 0.695, 0.665), vec3(0.830, 0.800, 0.760), smoothstep(0.30, 0.70, fine * 0.4 + coarse * 0.6))) * (1.0 + tick * 0.20) * (1.0 + clamp(slope * 1.5, -0.25, 0.20));
	color = mix(color, powder, max(dust * 0.72, film * 0.22) * (1.0 - rut * 0.60));
	// ขี้เลื่อยสีทองอ่อน
	float saw = smoothstep(0.34, 0.62, mark.g + (coarse - 0.5) * 0.9 + (fine - 0.5) * 0.5);
	vec3 shavings = paint(mix(vec3(0.760, 0.600, 0.420), vec3(0.880, 0.735, 0.530), smoothstep(0.32, 0.68, fine * 0.5 + coarse * 0.5 + tick * 0.45)));
	color = mix(color, shavings, saw * 0.62 * (1.0 - rut * 0.6));

	// เศษหินเหลี่ยมในลานหิน และกรวดมนริมทาง สองขนาด
	for (int i = 0; i < 2; i++) {
		float block = i == 0 ? 0.34 : 0.17;
		vec2 spot = place / block + float(i) * 19.0;
		float crisp = 1.0 - smoothstep(0.25, 0.75, fwidth(spot.x) + fwidth(spot.y));
		if (crisp <= 0.0) {
			continue;
		}
		vec4 bit = nearest_stone(spot);
		vec2 away = spot - bit.xy;
		// กรวดถูกล้อปัดไปกองริมทางและสันกลาง
		float swept = on_yard > 0.5 ? 0.06 : 0.07 + 0.30 * smoothstep(0.50, 0.38, deep);
		float often = mix(swept, 0.42, clamp(mark.r * 1.2 - 0.20, 0.0, 1.0)) * (1.0 - rut * 0.8) * (1.0 - saw * 0.6);
		float there = step(1.0 - often, bit.w) * crisp;
		float size = mix(0.16, 0.34, fract(bit.w * 17.0));
		// หินในลานแตกเป็นเหลี่ยม ใช้ขอบร่องเป็นรูป กรวดกลมใช้ระยะ
		float angle = fract(bit.w * 31.0) * 6.283;
		vec2 turned = vec2(away.x * cos(angle) - away.y * sin(angle), away.x * sin(angle) + away.y * cos(angle));
		float edgy = max(abs(turned.x) * 1.25, abs(turned.y) * 0.85 + abs(turned.x) * 0.45);
		float out_by = mix(length(turned * vec2(1.0, 1.25)), edgy, step(0.25, mark.r));
		vec2 shade_to = -normalize(sun_way.xz + vec2(0.0001)) * 0.13;
		float shadow = smoothstep(size + 0.14, size - 0.02, length(away - shade_to));
		float body = smoothstep(size, size - 0.07, out_by);
		vec3 tone = mix(vec3(0.60, 0.575, 0.56), vec3(0.80, 0.775, 0.745), fract(bit.w * 7.0));
		tone *= 1.0 + 0.9 * dot(away, normalize(sun_way.xz + vec2(0.0001))) * 0.55;
		color = mix(color, color * vec3(0.56, 0.54, 0.58), shadow * there * 0.85);
		color = mix(color, paint(clamp(tone, vec3(0.0), vec3(1.0))), body * there);
	}
	return color;
}
