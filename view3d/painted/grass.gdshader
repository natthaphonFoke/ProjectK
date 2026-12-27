shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// หญ้าหนึ่งกอต่อหนึ่งช่อง โคนสีเดียวกับพื้น หายไปเองตรงถนน น้ำ และลานดิน

#include "painted.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D paved : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// รอยเท้า 0.5 คือไม่มีใครเหยียบ มากกว่านั้นคือลู่ลง น้อยกว่าคือดีดกลับ
uniform sampler2D steps : filter_linear, repeat_disable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform bool is_hilly = false;
varying vec3 low;
varying vec3 high;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

float pressed(vec2 at) {
	return textureLod(steps, (at / cell_size + 0.5) / map_size, 0.0).r * 2.0 - 1.0;
}

// ความสูงของพื้นใต้ใบหญ้าแต่ละใบ
float floor_at(vec2 at) {
	vec2 size = vec2(textureSize(heights, 0));
	return textureLod(heights, ((at / cell_size + 0.5) * 3.0 + 0.5) / size, 0.0).r;
}

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y -= MODEL_MATRIX[3].y;
	float ground = 0.0;
	float cliff = 0.0;
	if (is_hilly) {
		ground = floor_at(at.xz);
		cliff = max(abs(floor_at(at.xz + vec2(0.35, 0.0)) - floor_at(at.xz - vec2(0.35, 0.0))), abs(floor_at(at.xz + vec2(0.0, 0.35)) - floor_at(at.xz - vec2(0.0, 0.35))));
	}
	float broad = textureLod(noise, at.xz * 0.011, 0.0).r;
	float middle = textureLod(noise, at.xz * 0.06, 0.0).r;
	vec4 here = textureLod(cells, cell_uv(at.xz), 0.0);
	vec2 floor_kind = textureLod(paved, cell_uv(at.xz), 0.0).rg;
	float rough = (middle - 0.5) * 0.5;
	float room = 1.0 - smoothstep(0.18, 0.34, here.r + rough * 0.4);
	// หญ้าเตี้ยลงแล้วล้ำขอบทางเข้าไปนิดหนึ่ง
	float tuft = textureLod(noise, at.xz * 0.62 + 0.21, 0.0).r - 0.5;
	room *= 1.0 - smoothstep(0.24, 0.50, textureLod(roads, cell_uv(at.xz), 0.0).r + rough * 0.25 + tuft * 0.36);
	room *= 1.0 - smoothstep(0.14, 0.40, floor_kind.g + floor_kind.r + rough * 0.25 + tuft * 0.4);
	room *= 1.0 - 0.75 * smoothstep(0.35, 0.65, here.b);
	room *= 1.0 - smoothstep(0.45, 0.80, cliff);
	float tall = room * mix(0.65, 1.25, smoothstep(0.35, 0.65, broad)) * (0.85 + 0.5 * middle);
	tall *= 1.0 - 0.52 * season.w;
	float up = UV.y;
	float power = gust(at.xz);
	float press = pressed(at.xz);
	vec2 away = vec2(pressed(at.xz - vec2(0.4, 0.0)) - pressed(at.xz + vec2(0.4, 0.0)),
			pressed(at.xz - vec2(0.0, 0.4)) - pressed(at.xz + vec2(0.0, 0.4)));
	float flutter = sin(now * 3.4 + UV2.x * 6.0 + at.x * 0.8) * 0.045;
	vec2 lean = WIND * (power * 0.24 + flutter * (0.5 + power)) + away * 0.30;
	at.y = at.y * tall * (1.0 - 0.6 * max(press, 0.0)) - (1.0 - smoothstep(0.0, 0.15, room)) * 0.3;
	at.xz += lean * up * up * tall;
	at.y += ground;
	mat3 turn = mat3(MODEL_MATRIX);
	VERTEX = transpose(turn) * (at - MODEL_MATRIX[3].xyz) / dot(turn[0], turn[0]);
	NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 base = meadow(broad, middle);
	base = mix(base, paint(vec3(0.33, 0.52, 0.40)), smoothstep(0.35, 0.75, here.g) * 0.75);
	float snow = season.w * (0.62 + 0.38 * smoothstep(0.35, 0.60, middle));
	low = mix(base * vec3(0.62, 0.76, 0.76), paint(SNOW * mix(vec3(0.82, 0.88, 0.96), vec3(0.95, 0.96, 0.98), smoothstep(0.35, 0.62, broad))), snow);
	// ลมพัดผ่านแล้วปลายหญ้าพลิกเป็นสีอ่อน เห็นเป็นระลอกวิ่งไปทั้งทุ่ง
	high = base * mix(vec3(1.20, 1.18, 1.0), vec3(1.75, 1.62, 1.30), smoothstep(0.45, 1.0, power) * 0.7) * (0.62 + 0.70 * UV2.x);
	high = mix(high, paint(mix(SNOW * mix(vec3(0.90, 0.94, 1.0), vec3(1.07, 1.05, 1.02), smoothstep(0.35, 0.62, broad)), vec3(0.72, 0.68, 0.56), step(0.66, UV2.x))), snow);
}

void fragment() {
	ALBEDO = mix(low, high, UV.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
