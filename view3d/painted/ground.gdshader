shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// พื้นแบบภาพวาด ข้อมูลช่องเหมือน ../ground.gdshader

#include "painted.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D paved : filter_linear, repeat_disable;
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
	// รอยพู่กันลากยาว
	float stroke = texture(noise, vec2(dot(place, vec2(0.8, 0.6)) * 0.10, dot(place, vec2(-0.6, 0.8)) * 0.26)).r;
	vec2 wobble = (vec2(middle, texture(noise, place.yx * 0.06 + 0.37).r) - 0.5) * 1.5;
	vec4 near = texture(cells, cell_uv(place + wobble));
	vec4 exact = texture(cells, cell_uv(place + wobble * 0.35));

	vec3 grass = meadow(broad, middle) * (0.78 + 0.34 * stroke);
	vec3 forest = paint(mix(vec3(0.33, 0.50, 0.38), vec3(0.44, 0.52, 0.34), smoothstep(0.4, 0.65, middle))) * (0.72 + 0.5 * stroke);
	vec3 rock = paint(mix(vec3(0.50, 0.49, 0.50), vec3(0.64, 0.61, 0.57), smoothstep(0.35, 0.65, stroke)));
	vec3 dirt = paint(mix(vec3(0.75, 0.65, 0.54), vec3(0.82, 0.73, 0.61), smoothstep(0.30, 0.70, stroke * 0.7 + fine * 0.3)));
	vec3 stone = texture(paving_paint, place / 6.0).rgb;
	stone = mix(vec3(dot(stone, vec3(0.3, 0.6, 0.1))), stone, 0.35) * vec3(1.02, 1.0, 1.02);
	vec3 sand = paint(vec3(0.80, 0.69, 0.52)) * (0.85 + 0.3 * stroke);

	vec3 color = mix(grass, forest, smoothstep(0.3, 0.65, near.g));
	color = mix(color, rock, smoothstep(0.35, 0.6, near.b));
	float shore = texture(cells, cell_uv(place)).r;
	color = mix(color, sand, smoothstep(0.30, 0.40, shore + (middle - 0.5) * 0.25));
	color = mix(color, sand * vec3(0.35, 0.60, 0.58), smoothstep(0.55, 0.85, shore));
	float worn = texture(paved, cell_uv(place + wobble * 0.3)).g + (fine - 0.5) * 0.2;
	color = mix(color, dirt, smoothstep(0.26, 0.40, worn) * 0.95);
	float road = exact.a + (fine - 0.5) * 0.18;
	color = mix(color, dirt * 0.66, smoothstep(0.30, 0.38, road));
	color = mix(color, dirt, smoothstep(0.42, 0.52, road));
	float yard = texture(paved, cell_uv(place + wobble * 0.2)).r + (fine - 0.5) * 0.12;
	color = mix(color, stone * 0.6, smoothstep(0.36, 0.44, yard));
	color = mix(color, stone, smoothstep(0.45, 0.52, yard));

	// หิมะบางตรงที่คนเดินและในป่า เห็นพื้นลอดเป็นปื้น
	float bare = max(max(smoothstep(0.30, 0.50, road), smoothstep(0.26, 0.40, worn)) * 0.75, smoothstep(0.36, 0.52, yard) * 0.65);
	bare = max(bare, smoothstep(0.35, 0.6, near.b) * 0.35);
	bare = max(bare, smoothstep(0.42, 0.60, shore));
	float snow = smoothstep(0.0, 0.35, season.w * 1.25 - bare - (stroke * 0.7 + fine * 0.3) * 0.55 * (0.4 + bare));
	color = mix(color, paint(SNOW * mix(vec3(0.89, 0.93, 0.985), vec3(1.05, 1.03, 1.0), smoothstep(0.30, 0.66, broad * 0.6 + stroke * 0.4))), snow * smoothstep(0.0, 0.3, season.w));

	vec2 edge = abs(fract(place / cell_size + 0.5) - 0.5) * cell_size;
	float line = 1.0 - smoothstep(0.0, 0.05, (cell_size * 0.5 - max(edge.x, edge.y)));
	ALBEDO = mix(color, vec3(1.0), line * grid);
	ROUGHNESS = 1.0;
}
