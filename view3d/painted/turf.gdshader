shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, world_vertex_coords;
// ขอบหญ้านูน หญ้ากลางทาง และกรวดของทางดิน (DirtTurf) สีโคนเดียวกับทุ่งรอบๆ
// COLOR r โคนถึงยอด g เลขสุ่มของใบ b ชนิด: 0 ใบหญ้า 0.1 กรวด 0.6 ถึง 1 ผิวของขอบนูน

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D walls : filter_linear, repeat_disable;
uniform sampler2D soils : filter_linear, repeat_disable;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
uniform bool is_hilly = false;
varying vec3 tone;
varying vec2 place;
varying vec3 facing;
// 1 คือผิวของขอบนูน ใช้รอยพู่กันเดียวกับพื้น
varying float is_sod;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

// ความสูงของพื้น
float floor_at(vec2 at) {
	return textureLod(heights, ((at / cell_size + 0.5) * 4.0 + 0.5) / vec2(textureSize(heights, 0)), 0.0).r;
}

void vertex() {
	vec3 at = VERTEX;
	bool is_blade = COLOR.b < 0.05;
	bool is_pebble = COLOR.b > 0.05 && COLOR.b < 0.3;
	// ทั้งใบยืนบนพื้นจุดเดียวกัน
	vec2 foot = is_blade ? MODEL_MATRIX[3].xz : at.xz;
	place = at.xz;
	float ground = 0.0;
	vec2 slant = vec2(0.0);
	if (is_hilly) {
		ground = floor_at(foot);
		vec2 rise = vec2(floor_at(foot + vec2(0.35, 0.0)) - floor_at(foot - vec2(0.35, 0.0)), floor_at(foot + vec2(0.0, 0.35)) - floor_at(foot - vec2(0.0, 0.35)));
		slant = -clamp(rise / 0.7, vec2(-0.32), vec2(0.32));
	}
	vec2 wall = textureLod(walls, cell_uv(foot), 0.0).rg;
	vec4 soil = textureLod(soils, cell_uv(foot), 0.0);
	float wet = soil.a < 0.99 || textureLod(cells, cell_uv(foot), 0.0).r > 0.0 ? behind_wall(wetness(cells, noise, foot, cell_size, pad), wall) : 0.0;
	float drop = bank_drop(wet, wall.r);
	float broad = textureLod(noise, foot * 0.011, 0.0).r;
	float middle = textureLod(noise, foot * 0.06, 0.0).r;
	float sandy = max(beach_at(noise, foot, ground - drop + (middle - 0.5) * 0.35, smoothstep(0.95, 0.70, soil.a), wall.r), smoothstep(0.14, 0.56, soil.r * (1.0 - smoothstep(0.1, 0.7, wall.r)) + (middle - 0.5) * 0.15));
	is_sod = is_blade || is_pebble ? 0.0 : 1.0;
	float luck = fract(COLOR.g + (is_blade ? INSTANCE_CUSTOM.x : 0.0));
	float up = COLOR.r;
	// ผิวของขอบนูนกับกรวดอยู่บนพื้นมาแล้ว
	at.y += (is_blade ? ground : 0.0) - drop + popped(foot);
	if (!is_pebble) {
		// บนทรายไม่มีหญ้า จมลงใต้พื้น
		at.y -= sandy * 0.6;
	}
	if (is_blade) {
		float power = gust(at.xz);
		at.xz += WIND * (power * 0.05 + sin(now * 3.4 + luck * 6.0 + at.x * 0.8) * 0.010) * up * up;
	}
	VERTEX = at;

	float zone = zone_of(soil.g, middle);
	vec3 base = meadow(broad, middle, soil.b, dapple(noise, foot), zone);
	float snow = max(season.w, frozen(zone)) * (0.62 + 0.38 * smoothstep(0.35, 0.60, middle));
	vec3 white = paint(SNOW * mix(vec3(0.89, 0.93, 0.985), vec3(1.05, 1.03, 1.0), smoothstep(0.35, 0.62, broad)));
	if (is_blade) {
		vec3 tip = base * mix(0.95, 1.35, luck) * mix(vec3(1.0), vec3(1.10, 1.05, 0.85), step(0.8, luck));
		tip *= mix(vec3(1.0), vec3(0.72, 0.86, 0.86), step(luck, 0.18));
		tip = mix(tip, mix(white, paint(vec3(0.72, 0.68, 0.56)), step(0.66, luck)), snow);
		tone = mix(mix(base * vec3(0.58, 0.74, 0.70), white * 0.72, snow), tip, up);
		facing = vec3(0.0, 1.0, 0.0);
	} else if (is_pebble) {
		tone = paint(mix(vec3(0.70, 0.655, 0.61), vec3(0.86, 0.83, 0.78), up)) * mix(0.72, 1.0, smoothstep(0.3, 0.9, NORMAL.y));
		tone = mix(tone, white, snow * 0.5 * smoothstep(0.6, 1.0, NORMAL.y));
		facing = NORMAL;
	} else {
		// ด้านนอกของขอบหายไปในทุ่ง สีและแสงจึงเท่าพื้นราบ
		facing = normalize(mix(vec3(0.0, 1.0, 0.0), NORMAL, smoothstep(0.66, 0.90, COLOR.b)));
		base = fluffed(base, fluff(noise, foot), fluff(noise, sunward_of(foot)));
		vec3 top = rolled(base * under_grass(length((VIEW_MATRIX * vec4(at, 1.0)).xyz)), normalize(vec3(slant * SWELL + lumps(noise, foot), 1.0).xzy + facing * vec3(1.0, 0.0, 1.0)), 0.0);
		// เข้มเฉพาะหน้าตัดที่ติดเนื้อดิน
		float low = (1.0 - up) * smoothstep(0.80, 0.92, COLOR.b);
		// หิมะหนาเท่าพื้นรอบๆ (ground.gdshader)
		tone = mix(mix(top, base * vec3(0.60, 0.74, 0.66), low), white * (1.0 - 0.25 * low), smoothstep(0.0, 0.35, max(season.w, frozen(zone)) * 1.25 - middle * 0.22) * smoothstep(0.0, 0.3, max(season.w, frozen(zone))));
	}
}

void fragment() {
	// รอยพู่กันบนขอบนูนต่อเนื่องกับพื้น (stroke ใน ground.gdshader)
	float stroke = texture(noise, vec2(dot(place, vec2(0.8, 0.6)) * 0.10, dot(place, vec2(-0.6, 0.8)) * 0.26)).r;
	ALBEDO = tone * mix(0.90 + 0.20 * texture(noise, place * vec2(0.9, 0.35)).r, 0.90 + 0.14 * stroke, is_sod);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(facing, vec3(0.0, 1.0, 0.0), 0.35)), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
