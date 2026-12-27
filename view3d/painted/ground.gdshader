shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// พื้นแบบภาพวาด ข้อมูลช่องเหมือน ../ground.gdshader

#include "painted.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
// r ทางเดิน ค่ามากคือกลางทาง ลดหนึ่งต่อหนึ่งช่อง ละเอียดกว่า cells  g ผิวทาง 0 ดินย่ำ 0.42 กรวด 1 ปูหิน
uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D paved : filter_linear, repeat_disable;
uniform sampler2D paving_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
uniform float grid = 0.0;
const float STONE = 0.40;
const float GRIT = 0.15;
uniform bool is_hilly = false;
// หิมะบนยอดเขาเริ่มที่ความสูงนี้
const float SNOW_LINE = 14.0;
varying vec2 place;
varying vec3 where;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

// ก้อนหินที่ใกล้ที่สุด: xy กลางก้อน z ระยะถึงร่องระหว่างก้อน w เลขสุ่มของก้อน
vec4 nearest_stone(vec2 at) {
	vec2 cell = floor(at);
	vec2 best = vec2(0.0);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 id = cell + vec2(float(x), float(y));
			vec2 pick = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5453);
			vec2 middle_of = id + 0.5 + (pick - 0.5) * 0.62;
			float far = length((at - middle_of) * vec2(1.0, 1.12));
			if (far < first) {
				second = first;
				first = far;
				best = middle_of;
			} else if (far < second) {
				second = far;
			}
		}
	}
	return vec4(best, second - first, fract(sin(dot(best, vec2(12.9898, 78.233))) * 43758.5453));
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = world.xz;
	where = world;
	float wet = textureLod(cells, cell_uv(place), 0.0).r;
	VERTEX.y -= smoothstep(0.42, 0.95, wet) * 1.5;
}

void fragment() {
	float broad = texture(noise, place * 0.011).r;
	float middle = texture(noise, place * 0.06).r;
	float fine = texture(noise, place * 0.31).r;
	// รอยพู่กันลากยาว
	float stroke = texture(noise, vec2(dot(place, vec2(0.8, 0.6)) * 0.10, dot(place, vec2(-0.6, 0.8)) * 0.26)).r;
	vec2 wobble = (vec2(middle, texture(noise, place.yx * 0.06 + 0.37).r) - 0.5) * 1.5;
	vec4 near = texture(cells, cell_uv(place + wobble));

	vec3 grass = meadow(broad, middle) * (0.78 + 0.34 * stroke);
	vec3 forest = paint(mix(vec3(0.33, 0.50, 0.38), vec3(0.44, 0.52, 0.34), smoothstep(0.4, 0.65, middle))) * (0.72 + 0.5 * stroke);
	vec3 rock = paint(mix(vec3(0.50, 0.49, 0.50), vec3(0.64, 0.61, 0.57), smoothstep(0.35, 0.65, stroke)));
	// ดินเป็นแผ่นสีขอบคมซ้อนกันสามชั้น ไม่ใช่ปื้นเบลอ
	float patches = stroke * 0.55 + fine * 0.45;
	vec3 dirt = mix(vec3(0.73, 0.635, 0.53), vec3(0.785, 0.695, 0.585), smoothstep(0.440, 0.465, patches));
	dirt = mix(dirt, vec3(0.835, 0.755, 0.645), smoothstep(0.550, 0.575, patches));
	dirt = paint(dirt);
	vec3 stone = texture(paving_paint, place / 6.0).rgb;
	stone = mix(vec3(dot(stone, vec3(0.3, 0.6, 0.1))), stone, 0.35) * vec3(1.02, 1.0, 1.02);
	vec3 sand = paint(vec3(0.80, 0.69, 0.52)) * (0.85 + 0.3 * stroke);

	vec3 color = mix(grass, forest, smoothstep(0.3, 0.65, near.g));
	color = mix(color, rock, smoothstep(0.35, 0.6, near.b));
	float steep = 0.0;
	vec3 facet = vec3(0.0, 1.0, 0.0);
	float peak_snow = 0.0;
	if (is_hilly) {
		// หน้าผาเป็นเหลี่ยมหินตัดคม แถบชั้นหินตามแนวนอน
		facet = normalize(cross(dFdy(where), dFdx(where)));
		facet *= sign(facet.y);
		steep = smoothstep(0.80, 0.70, facet.y + (stroke - 0.5) * 0.10);
		float layer = where.y * 0.40 + broad * 5.0 + middle * 1.4 + facet.x * 0.6;
		float band = texture(noise, vec2(layer * 0.13, broad * 0.7 + facet.z * 0.05)).r;
		vec3 crag = mix(vec3(0.555, 0.545, 0.575), vec3(0.665, 0.635, 0.61), smoothstep(0.34, 0.64, band));
		// เหลี่ยมที่หันคนละทางสีต่างกัน เห็นเป็นก้อนแม้อยู่ในเงา
		crag *= 0.90 + 0.16 * dot(facet, vec3(0.45, 0.55, 0.70));
		crag = mix(crag, vec3(0.60, 0.55, 0.50), smoothstep(0.55, 0.70, fine) * 0.5);
		crag *= 0.86 + 0.30 * stroke;
		color = mix(color, paint(crag), steep);
		float above = where.y - SNOW_LINE + (middle - 0.5) * 5.0 + (stroke - 0.5) * 2.0;
		float high = smoothstep(-6.6, -4.6, above);
		// เหนือแนวต้นไม้หญ้าบางลงเป็นหิน แล้วเป็นหิมะบนที่ไม่ชันนัก
		color = mix(color, paint(crag * 1.04), high);
		peak_snow = smoothstep(-0.15, 0.15, above * 0.16 + (facet.y - 0.66) * 3.0);
		peak_snow *= step(-1.6, above);
	}
	float shore = texture(cells, cell_uv(place)).r;
	color = mix(color, sand, smoothstep(0.30, 0.40, shore + (middle - 0.5) * 0.25) * (1.0 - steep * 0.8));
	color = mix(color, sand * vec3(0.35, 0.60, 0.58), smoothstep(0.55, 0.85, shore) * (1.0 - steep));
	// ขอบดินแหว่งเป็นนิ้วๆ หญ้าบางลงก่อนถึงดิน ไม่มีเส้นขอบ
	float tuft = texture(noise, place * 0.62 + 0.21).r;
	float fray = (tuft - 0.5) * 0.42 + (fine - 0.5) * 0.16;
	vec3 thin = mix(grass, dirt, 0.42) * 0.92;
	float worn = texture(paved, cell_uv(place + wobble * 0.3)).g + fray * 0.7;
	color = mix(color, thin, smoothstep(0.12, 0.26, worn) * 0.85);
	color = mix(color, dirt, smoothstep(0.28, 0.38, worn) * 0.95);
	vec2 way = texture(roads, cell_uv(place + wobble * 0.30)).rg;
	float road = way.r + fray * 0.55;
	float kind = way.g + (fine - 0.5) * 0.24;
	float paving = step(0.70, kind);
	float gravel = step(0.20, kind) * (1.0 - paving);
	float path = 1.0 - max(paving, gravel);
	// กลางทางที่คนย่ำอัดแน่นจนเข้ม ริมทางยังมีหญ้าเป็นกระจุก
	vec3 earth = mix(dirt * vec3(0.90, 0.86, 0.80), dirt * vec3(0.72, 0.68, 0.64), smoothstep(0.50, 0.64, way.r + (stroke - 0.5) * 0.3) * path);
	earth = mix(earth, dirt * vec3(0.90, 0.91, 0.94), gravel);
	color = mix(color, thin, smoothstep(0.24, 0.38, road) * 0.9);
	color = mix(color, earth, smoothstep(0.38, 0.47, road));
	color = mix(color, grass * 0.92, smoothstep(0.60, 0.68, tuft) * smoothstep(0.38, 0.42, road) * (1.0 - smoothstep(0.50, 0.66, way.r)));
	if (max(road, worn) > 0.20) {
		vec2 spot = place / STONE;
		vec4 rock_at = nearest_stone(spot);
		vec2 away = spot - rock_at.xy;
		// ไกลจนก้อนเล็กกว่าจุดบนจอแล้วไม่ต้องวาดร่อง
		float crisp = 1.0 - smoothstep(0.25, 0.75, fwidth(spot.x) + fwidth(spot.y));
		float slope = dot(away, vec2(-0.55, -0.83)) * 0.10;
		if (paving > 0.0) {
			// ปูหิน ก้อนริมทางหลุดบ้าง หญ้าแทรกร่อง
			float laid = texture(roads, cell_uv(rock_at.xy * STONE + wobble * 0.2)).r + (rock_at.w - 0.5) * 0.30;
			vec3 tone = mix(vec3(0.585, 0.595, 0.625), vec3(0.715, 0.705, 0.70), rock_at.w);
			tone = mix(tone, vec3(0.70, 0.645, 0.585), step(0.80, fract(rock_at.w * 7.0)));
			tone *= 0.96 + 0.10 * smoothstep(0.44, 0.56, patches);
			vec3 gap = mix(paint(vec3(0.47, 0.47, 0.475)), grass * 0.70, smoothstep(0.42, 0.56, middle + (0.60 - way.r) * 0.4));
			vec3 stones = mix(gap, paint(tone + slope), mix(0.75, smoothstep(0.06, 0.13, rock_at.z), crisp));
			color = mix(color, stones, step(0.44, laid));
		}
		if (gravel > 0.0 && road > 0.30) {
			// กรวดเม็ดเล็กเต็มทาง บางลงที่ขอบ
			vec2 fleck = place / GRIT;
			vec4 grit = nearest_stone(fleck);
			float seen = 1.0 - smoothstep(0.35, 0.95, fwidth(fleck.x) + fwidth(fleck.y));
			float cover = step(0.62 - way.r * 0.55, grit.w) * smoothstep(0.36, 0.48, road) * smoothstep(0.05, 0.16, grit.z);
			vec3 tone = mix(vec3(0.60, 0.585, 0.565), vec3(0.80, 0.775, 0.735), fract(grit.w * 5.0));
			color = mix(color, paint(tone + dot(fleck - grit.xy, vec2(-0.55, -0.83)) * 0.12), cover * mix(0.45, 0.92, seen));
		}
		// ก้อนหินกระจายบนทางดิน
		float round_at = length(away);
		float size = 0.08 + 0.13 * fract(rock_at.w * 13.0);
		float pebble = step(0.78, rock_at.w) * smoothstep(0.34, 0.42, max(road, worn)) * crisp * (1.0 - paving * smoothstep(0.34, 0.42, road));
		color = mix(color, dirt * 0.62, pebble * smoothstep(size + 0.05, size + 0.02, length(away - vec2(0.03, 0.05))));
		color = mix(color, paint(vec3(0.72, 0.70, 0.67) + slope * 4.0), pebble * smoothstep(size, size - 0.03, round_at));
	}
	float yard = texture(paved, cell_uv(place + wobble * 0.2)).r + (fine - 0.5) * 0.12;
	color = mix(color, stone * 0.6, smoothstep(0.40, 0.43, yard));
	color = mix(color, stone, smoothstep(0.455, 0.485, yard));

	// หิมะบางตรงที่คนเดินและในป่า เห็นพื้นลอดเป็นปื้น
	float bare = max(max(smoothstep(0.30, 0.50, road), smoothstep(0.26, 0.40, worn)) * 0.75, smoothstep(0.36, 0.52, yard) * 0.65);
	bare = max(bare, smoothstep(0.35, 0.6, near.b) * 0.35);
	bare = max(bare, smoothstep(0.42, 0.60, shore));
	float snow = smoothstep(0.0, 0.35, season.w * 1.25 - bare - (stroke * 0.7 + fine * 0.3) * 0.55 * (0.4 + bare));
	color = mix(color, paint(SNOW * mix(vec3(0.89, 0.93, 0.985), vec3(1.05, 1.03, 1.0), smoothstep(0.30, 0.66, broad * 0.6 + stroke * 0.4))), snow * smoothstep(0.0, 0.3, season.w) * (1.0 - steep * 0.55));
	color = mix(color, paint(SNOW * mix(vec3(0.90, 0.94, 0.99), vec3(1.10, 1.08, 1.05), smoothstep(0.34, 0.62, stroke))), peak_snow);

	vec2 edge = abs(fract(place / cell_size + 0.5) - 0.5) * cell_size;
	float line = 1.0 - smoothstep(0.0, 0.05, (cell_size * 0.5 - max(edge.x, edge.y)));
	ALBEDO = mix(color, vec3(1.0), line * grid);
	if (is_hilly) {
		vec3 bend = normalize(mix((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, facet, max(steep, step(6.2, where.y))));
		NORMAL = normalize((VIEW_MATRIX * vec4(bend, 0.0)).xyz);
	}
	ROUGHNESS = 1.0;
}
