shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// หญ้าหนึ่งกอต่อหนึ่งช่อง โคนสีเดียวกับพื้น หายไปเองตรงถนน และน้ำ

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D walls : filter_linear, repeat_disable;
uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D streets : filter_nearest, repeat_disable;
uniform sampler2D paved : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D feet : filter_linear, repeat_disable;
// รอยเท้า 0.5 คือไม่มีใครเหยียบ มากกว่านั้นคือลู่ลง น้อยกว่าคือดีดกลับ
uniform sampler2D steps : filter_linear, repeat_enable;
uniform vec2 steps_size = vec2(64.0);
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D soils : filter_linear, repeat_disable;
uniform sampler2D brooks : filter_linear, repeat_disable;
uniform bool is_hilly = false;
uniform sampler2D crags : filter_linear, repeat_disable;
varying vec3 low;
varying vec3 high;
varying vec3 lie;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

// ภาพทางเดินครอบเฉพาะรอบกล้องในโลกใบใหญ่ (NearWindow) นอกนั้นอ่านมุมภาพซึ่งว่างเสมอ
uniform vec2 near_from = vec2(-6.0);
uniform vec2 near_size = vec2(76.0);

vec2 near_uv(vec2 at) {
	vec2 uv = (at / cell_size + 0.5 - near_from) / near_size;
	return any(greaterThan(abs(uv - 0.5), vec2(0.5))) ? vec2(0.0) : uv;
}

float pressed(vec2 at) {
	return textureLod(steps, (at / cell_size + 0.5) / steps_size, 0.0).r * 2.0 - 1.0;
}

// ความสูงของพื้นใต้ใบหญ้าแต่ละใบ
float floor_at(vec2 at) {
	vec2 size = vec2(textureSize(heights, 0));
	return textureLod(heights, ((at / cell_size + 0.5) * 4.0 + 0.5) / size, 0.0).r;
}

// ทางหินเต็มช่อง (StreetPaint) ไม่มีหญ้า นอกโค้งของหัวมุมยังเป็นหญ้า
float bare_of_street(vec2 at) {
	int lay = int(texelFetch(streets, ivec2(floor(at) + pad), 0).g * 255.0 + 0.5);
	if (lay < 3) {
		return float(lay == 0);
	}
	return step(1.0, distance(fract(at), vec2(float((lay - 3) & 1), float((lay - 3) >> 1))));
}

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y -= MODEL_MATRIX[3].y;
	float ground = 0.0;
	float cliff = 0.0;
	vec2 slant = vec2(0.0);
	if (is_hilly) {
		vec4 around = vec4(floor_at(at.xz + vec2(0.35, 0.0)), floor_at(at.xz - vec2(0.35, 0.0)), floor_at(at.xz + vec2(0.0, 0.35)), floor_at(at.xz - vec2(0.0, 0.35)));
		ground = dot(around, vec4(0.25));
		vec2 rise = vec2(around.x - around.y, around.z - around.w);
		cliff = max(abs(rise.x), abs(rise.y));
		slant = -clamp(rise / 0.7, vec2(-0.32), vec2(0.32));
	}
	lie = normalize(vec3(slant.x * 0.5, 1.0, slant.y * 0.5));
	vec2 roll = slant * SWELL + lumps(noise, at.xz);
	float broad = textureLod(noise, at.xz * 0.011, 0.0).r;
	float middle = textureLod(noise, at.xz * 0.06, 0.0).r;
	vec4 here = textureLod(cells, cell_uv(at.xz), 0.0);
	vec4 soil = textureLod(soils, cell_uv(at.xz), 0.0);
	float zone = zone_of(soil.g, middle);
	float winter = max(season.w, frozen(zone));
	// ไกลน้ำไม่ต้องคิดแนวฝั่ง soil.a นับเฉพาะน้ำชั้นล่างสุด ลำธารบนเขาดูจากช่องเอง
	here.r = soil.a < 0.99 || here.r > 0.0 ? wetness(cells, noise, at.xz, cell_size, pad) : 0.0;
	vec2 wall = textureLod(walls, cell_uv(at.xz), 0.0).rg;
	here.r = behind_wall(here.r, wall);
	// หลังแนวไม้เป็นหญ้าถึงขอบ ไม่ใช่หาด
	soil.r *= 1.0 - smoothstep(0.1, 0.7, wall.r);
	vec2 floor_kind = textureLod(paved, cell_uv(at.xz), 0.0).rg;
	float rough = (middle - 0.5) * 0.5;
	float sandy = beach_at(noise, at.xz, ground - bank_drop(here.r, wall.r) + rough * 0.7, smoothstep(0.95, 0.70, soil.a), wall.r);
	float room = (1.0 - smoothstep(mix(0.42, 0.10, smoothstep(0.1, 0.6, wall.r)), mix(0.56, 0.30, smoothstep(0.1, 0.6, wall.r)), here.r + rough * 0.3)) * (1.0 - smoothstep(0.10, 0.75, sandy + (textureLod(noise, at.xz * 0.62 + 0.21, 0.0).r - 0.5) * 0.7));
	// หญ้าเตี้ยลงถึงขอบทาง บนเนื้อดินไม่มีหญ้า
	float tuft = textureLod(noise, at.xz * 0.62 + 0.21, 0.0).r - 0.5;
	float drift = (textureLod(noise, at.xz * 0.043 + 0.11, 0.0).r - 0.5) * 1.1 + (textureLod(noise, at.xz * 0.13 + 0.53, 0.0).r - 0.5) * 0.7;
	vec4 way = textureLod(roads, near_uv(at.xz), 0.0);
	float clear_road = way.r * (1.0 - 0.16 * way.b);
	room *= 1.0 - smoothstep(0.30, 0.48, clear_road + tuft * 0.32 + drift * mix(0.18, 0.42, step(0.70, way.g)) * step(0.02, way.r));
	room *= 1.0 - smoothstep(0.30, 0.38, way.r);
	room *= bare_of_street(at.xz / cell_size + 0.5);
	room *= 1.0 - smoothstep(0.14, 0.40, floor_kind.g + tuft * 0.4 + drift * 0.75 * smoothstep(0.02, 0.10, floor_kind.g));
	room *= 1.0 - smoothstep(0.34, 0.56, floor_kind.r + drift * 0.6 + tuft * 0.3);
	// ขึ้นชิดผนังเป็นหย่อมๆ ไม่ทะลุเข้าไปในตัวบ้าน
	float foot = textureLod(feet, cell_uv(at.xz), 0.0).r;
	room *= (1.0 - 0.6 * smoothstep(0.86, 1.0, foot + tuft * 0.3)) * (1.0 - smoothstep(0.95, 0.99, foot));
	room *= 1.0 - 0.75 * smoothstep(0.35, 0.65, here.b);
	room *= 1.0 - smoothstep(0.14, 0.56, soil.r + rough * 0.3 + tuft * 0.45);
	room *= 1.0 - smoothstep(0.38, 0.60, textureLod(brooks, cell_uv(at.xz), 0.0).r + tuft * 0.3);
	if (is_hilly) {
		// ไม่ขึ้นบนหน้าหิน แต่แทรกเป็นกอตามขอบ
		float stony = textureLod(crags, ((at.xz / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(crags, 0)), 0.0).r;
		room *= 1.0 - smoothstep(0.36, 0.66, stony + tuft * 0.6 + rough * 0.4) * smoothstep(0.10, 0.30, cliff);
	}
	float puffy = fluff(noise, at.xz);
	// สนามเตี้ยติดดิน ทุ่งสูงถึงเข่า เปลี่ยนเป็นหย่อมๆ
	float tall = room * mix(0.72, 1.16, smoothstep(0.12, 0.92, soil.b + (middle - 0.5) * 0.20)) * mix(0.68, 1.28, puffy);
	// ที่ชุ่มน้ำหญ้าแหวกเป็นหย่อม เห็นโคลนและน้ำซึม
	tall *= 1.0 - 0.85 * marshy(zone) * smoothstep(0.48, 0.60, middle * 0.45 + textureLod(noise, at.xz * 0.11 + 0.63, 0.0).r * 0.55);
	tall *= 1.0 - 0.52 * winter;
	float up = UV.y;
	float power = gust(at.xz);
	float press = pressed(at.xz);
	vec2 away = vec2(pressed(at.xz - vec2(0.4, 0.0)) - pressed(at.xz + vec2(0.4, 0.0)),
			pressed(at.xz - vec2(0.0, 0.4)) - pressed(at.xz + vec2(0.0, 0.4)));
	float flutter = sin(now * 3.4 + UV2.x * 6.0 + at.x * 0.8) * 0.045;
	vec2 lean = WIND * (power * 0.24 + flutter * (0.5 + power)) + away * 0.30;
	at.y = at.y * tall * (1.0 - 0.6 * max(press, 0.0)) - (1.0 - smoothstep(0.0, 0.15, room)) * 0.3;
	at.xz += lean * up * up * tall;
	// ริมตลิ่งยุบไปกับพื้น ใบที่ไม่มีที่ขึ้นจมหายไปทั้งใบ
	at.y += ground - bank_drop(here.r, wall.r) - (1.0 - smoothstep(0.02, 0.12, room)) * 1.6;
	// ในภาพสะท้อน ใบที่จมอยู่ใต้ผิวน้ำต้องไม่บังสิ่งที่สะท้อน กดให้แบนอยู่กับที่ ถ้าย้ายไปไกลใบที่จมแค่ครึ่งเดียวจะยืดเป็นริ้วยาว
	if (INV_VIEW_MATRIX[2].y < 0.0) {
		at.y = max(room < 0.10 ? ground - bank_drop(here.r, wall.r) : at.y, mirror_plane);
	}
	at.y += popped(at.xz);
	mat3 turn = mat3(MODEL_MATRIX);
	VERTEX = transpose(turn) * (at - MODEL_MATRIX[3].xyz) / dot(turn[0], turn[0]);
	NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 base = rolled(meadow(broad, middle, soil.b, dapple(noise, at.xz), zone), normalize(vec3(roll.x, 1.0, roll.y)), 0.0);
	// ริมน้ำหญ้าออกเหลืองเหมือนพื้นข้างใต้
	base = mix(base, base * WANING, smoothstep(0.60, 0.10, ground - bank_drop(here.r, wall.r) - WATER_AT) * smoothstep(0.95, 0.70, soil.a) * (1.0 - smoothstep(0.1, 0.6, wall.r)));
	base = mix(base, paint(vec3(0.33, 0.52, 0.40)), smoothstep(0.35, 0.75, here.g) * 0.75);
	float snow = winter * (0.62 + 0.38 * smoothstep(0.35, 0.60, middle));
	base = fluffed(base, puffy, fluff(noise, sunward_of(at.xz)));
	// โคนเข้มเป็นเงาระหว่างกอ ในร่องเข้มกว่าบนยอดกอ ไกลแล้วจางลงเท่าพื้น
	float far = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	low = mix(base * mix(mix(vec3(0.34, 0.50, 0.48), vec3(0.52, 0.66, 0.60), puffy), vec3(0.86, 0.92, 0.90), smoothstep(40.0, 110.0, far)), paint(SNOW * mix(vec3(0.82, 0.88, 0.96), vec3(0.95, 0.96, 0.98), smoothstep(0.35, 0.62, broad))), snow);
	// ลมพัดผ่านแล้วปลายหญ้าพลิกเป็นสีอ่อน เห็นเป็นระลอกวิ่งไปทั้งทุ่ง
	// ส่วนใหญ่ใกล้สีพื้น บางใบเหลืองสด บางใบเขียวเข้ม เหมือนขีดพู่กันบางๆ
	// แดดส่องทะลุปลายใบ เหลืองสว่างขึ้นเมื่อมองย้อนแดด ใบข้างกันต่างกันนิดเดียวจึงดูนุ่ม
	float through = max(dot(normalize(INV_VIEW_MATRIX[2].xz + vec2(0.0001)), -normalize(sun_way.xz + vec2(0.0001))), 0.0);
	high = base * mix(vec3(1.16, 1.14, 1.0), vec3(1.42, 1.36, 1.14), smoothstep(0.45, 1.0, power) * 0.45) * (0.92 + 0.18 * UV2.x);
	high *= mix(vec3(1.0), vec3(1.16, 1.10, 0.88), 0.35 * step(0.80, UV2.x) + 0.40 * through);
	high = mix(high, paint(mix(SNOW * mix(vec3(0.90, 0.94, 1.0), vec3(1.07, 1.05, 1.02), smoothstep(0.35, 0.62, broad)), vec3(0.72, 0.68, 0.56), step(0.66, UV2.x))), snow);
}

void fragment() {
	ALBEDO = mix(low, high, smoothstep(0.0, 1.0, UV.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(lie, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
