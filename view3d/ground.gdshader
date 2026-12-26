shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// หนึ่งพิกเซลของ cells คือหนึ่งช่อง: r น้ำ, g ป่า, b หิน, a ถนน

uniform sampler2D cells : filter_linear, repeat_disable;
// r ลานปูหิน g ลานดินรอบกองไฟ
uniform sampler2D paved : filter_linear, repeat_disable;
uniform sampler2D grass_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
uniform float grid = 0.0;
varying vec2 place;

vec2 cell_uv(vec2 at) {
	return (at / cell_size + 0.5 + pad) / (map_size + 2.0 * pad);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = world.xz;
	float wet = textureLod(cells, cell_uv(place), 0.0).r;
	VERTEX.y -= smoothstep(0.42, 0.95, wet) * 1.5;
}

void fragment() {
	float broad = texture(noise, place * 0.011).r;
	float middle = texture(noise, place * 0.06).r;
	float fine = texture(noise, place * 0.31).r;
	// ขยับขอบด้วย noise ให้รอยต่อไม่เป็นเส้นตรง
	vec2 wobble = (vec2(middle, texture(noise, place.yx * 0.06 + 0.37).r) - 0.5) * 1.5;
	vec4 near = texture(cells, cell_uv(place + wobble));
	vec4 exact = texture(cells, cell_uv(place + wobble * 0.35));

	// ผสมภาพเดียวกันสองขนาด ตาจะจับลายซ้ำได้ยากขึ้น
	vec3 grass = mix(texture(grass_paint, place / 17.0).rgb, texture(grass_paint, place.yx / 41.0 + 0.3).rgb, 0.35);
	grass *= mix(vec3(0.50, 0.62, 0.50), vec3(0.76, 0.80, 0.66), smoothstep(0.35, 0.65, broad));
	vec3 forest = mix(vec3(0.130, 0.195, 0.070), vec3(0.205, 0.195, 0.095), smoothstep(0.4, 0.65, middle)) * (0.8 + 0.4 * fine);
	vec3 rock = mix(vec3(0.270, 0.255, 0.210), vec3(0.360, 0.345, 0.300), smoothstep(0.35, 0.6, fine)) * (0.8 + 0.4 * middle);
	vec3 dirt = texture(road_paint, place / 9.0).rgb * (0.80 + 0.2 * middle);
	vec3 paving = texture(paving_paint, place / 6.0).rgb * (0.78 + 0.2 * middle);
	vec3 sand = vec3(0.560, 0.455, 0.280) * (0.88 + 0.24 * fine);

	vec3 color = mix(grass, forest, smoothstep(0.3, 0.65, near.g));
	color = mix(color, rock, smoothstep(0.35, 0.6, near.b));
	float shore = texture(cells, cell_uv(place)).r;
	color = mix(color, sand, smoothstep(0.30, 0.46, shore + (middle - 0.5) * 0.25));
	color = mix(color, sand * vec3(0.35, 0.55, 0.55), smoothstep(0.55, 0.85, shore));
	float worn = texture(paved, cell_uv(place + wobble * 0.3)).g + (fine - 0.5) * 0.2;
	color = mix(color, dirt * 0.82, smoothstep(0.22, 0.5, worn) * 0.85);
	float road = exact.a + (fine - 0.5) * 0.16;
	color = mix(color, mix(grass, dirt, 0.4) * 0.8, smoothstep(0.30, 0.46, road) * 0.8);
	color = mix(color, dirt, smoothstep(0.44, 0.58, road));

	float yard = texture(paved, cell_uv(place + wobble * 0.2)).r + (fine - 0.5) * 0.12;
	color = mix(color, grass * 0.8, smoothstep(0.34, 0.46, yard) * 0.6);
	color = mix(color, paving, smoothstep(0.45, 0.52, yard));

	vec2 edge = abs(fract(place / cell_size + 0.5) - 0.5) * cell_size;
	float line = 1.0 - smoothstep(0.0, 0.05, (cell_size * 0.5 - max(edge.x, edge.y)));
	color = mix(color, vec3(1.0), line * grid);
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
