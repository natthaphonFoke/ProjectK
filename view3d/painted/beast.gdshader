shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// สัตว์และมอนสเตอร์สี่ขาจาก beasts.py ใช้ช่องสีและแสงแบบ person.gdshader แต่สีขนไล่เข้าหากันได้และมีรอยพู่กันตามแนวขน
// COLOR น้ำหนักของสีขนสี่สี ที่ขาดไปจนครบ 1 คือมอส  UV2 กับ CUSTOM0.x ตำแหน่งตอนยืนนิ่ง รอยพู่กันจึงติดไปกับตัว  CUSTOM0.y ขนยาวแค่ไหน

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

// ขนหลัก ท้องหรือลาย ส่วนเข้ม สีที่สี่ ผ้าหรือของสีแดง
uniform vec3 colors[5] : source_color;
uniform vec3 felt : source_color = vec3(0.36, 0.49, 0.36);
varying vec4 coat;
varying vec3 at;
varying float hairy;
const vec3 FIXED[16] = {
	vec3(1.0), vec3(1.0), vec3(1.0), vec3(1.0),
	vec3(0.36, 0.26, 0.22), vec3(0.56, 0.37, 0.24), vec3(0.64, 0.45, 0.29), vec3(0.62, 0.66, 0.72),
	vec3(0.91, 0.78, 0.48), vec3(0.17, 0.12, 0.12), vec3(0.93, 0.58, 0.50), vec3(1.0),
	vec3(0.96, 0.93, 0.86), vec3(0.36, 0.49, 0.36), vec3(1.0), vec3(1.0)};

void vertex() {
	coat = COLOR;
	at = vec3(UV2, CUSTOM0.x);
	hairy = CUSTOM0.y;
}

float dice(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloudy(vec3 p) {
	vec3 cell = floor(p);
	vec3 k = fract(p);
	k = k * k * (3.0 - 2.0 * k);
	vec4 low = vec4(dice(cell), dice(cell + vec3(1, 0, 0)), dice(cell + vec3(0, 1, 0)), dice(cell + vec3(1, 1, 0)));
	vec4 high = vec4(dice(cell + vec3(0, 0, 1)), dice(cell + vec3(1, 0, 1)), dice(cell + vec3(0, 1, 1)), dice(cell + vec3(1, 1, 1)));
	vec4 mid = mix(low, high, k.z);
	return mix(mix(mid.x, mid.y, k.x), mix(mid.z, mid.w, k.x), k.y);
}

void fragment() {
	int slot = clamp(int(UV.x * 16.0), 0, 15);
	vec3 base;
	if (slot < 4) {
		// ขนลู่ไปทางหางและลงพื้น ยืดลายตามแนวนั้นจึงเป็นเส้นพู่กันยาว
		const vec3 LIE = vec3(0.0, 0.79, -0.61);
		vec3 across = at - LIE * dot(at, LIE) * 0.86;
		float broad = cloudy(across * 44.0);
		float thin = cloudy(across * 105.0 + 7.0);
		// ไกลจนเส้นเล็กกว่าพิกเซลแล้วเหลือสีเรียบ ไม่ระยิบ
		float near = 1.0 - smoothstep(0.35, 1.0, length(fwidth(across)) * 60.0);
		float stroke = (broad * 0.65 + thin * 0.35 - 0.5) * near;
		// ตรงที่สองสีเจอกัน เส้นขนของสีหนึ่งแทรกเข้าไปในอีกสี
		float rest = clamp(1.0 - dot(coat, vec4(1.0)), 0.0, 1.0);
		vec4 mine = max(coat + vec4(1.0, -1.0, -1.0, 1.0) * stroke * hairy * 1.1 * smoothstep(0.0, 0.25, coat), 0.0);
		mine = pow(mine, vec4(1.5));
		rest = pow(rest, 1.5);
		base = (colors[0] * mine.x + colors[1] * mine.y + colors[2] * mine.z + colors[3] * mine.w + felt * rest) / max(dot(mine, vec4(1.0)) + rest, 0.001);
		base *= 1.0 + stroke * mix(0.12, 0.62, hairy);
	} else {
		base = slot == 11 ? colors[4] : slot == 13 ? felt : paint(FIXED[slot]);
	}
	float light = clamp(UV.y, 0.0, 1.0);
	ALBEDO = base * mix(vec3(0.40, 0.46, 0.62), vec3(1.0), smoothstep(0.35, 1.0, light));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += base * rim * 0.30;
	ROUGHNESS = 1.0;
}
