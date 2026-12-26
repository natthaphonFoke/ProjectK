shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled, diffuse_lambert_wrap;
// น้ำสีฟ้าอมเขียว มีแต้มแดดระยิบ ฟองวิ่งเข้าฝั่ง และลายลากแนวตั้งเหมือนเงาสะท้อน

#include "painted.gdshaderinc"

uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size;
uniform float cell_size;
uniform float pad;
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float depth = texture(cells, (place / cell_size + 0.5 + pad) / (map_size + 2.0 * pad)).r;
	float a = texture(noise, place * 0.045 + WIND * now * 0.012).r;
	float b = texture(noise, place * 0.071 - vec2(now * 0.009, now * 0.013)).r;
	float ripple = a + b - 1.0;
	vec3 deep = vec3(0.27, 0.58, 0.66);
	vec3 middle = vec3(0.40, 0.70, 0.73);
	vec3 shallow = vec3(0.66, 0.85, 0.80);
	vec3 color = mix(shallow, middle, smoothstep(0.50, 0.85, depth + ripple * 0.12));
	color = mix(color, deep, smoothstep(0.88, 1.0, depth) * smoothstep(0.30, 0.66, texture(noise, place * 0.008).r + 0.2));
	color = mix(color, color * vec3(0.98, 0.98, 1.06) + vec3(0.06, 0.02, 0.02), season.w);
	// น้ำแข็งบางริมฝั่ง
	float ice = smoothstep(0.86, 0.78, depth + (b - 0.5) * 0.5) * season.w;
	color = mix(color, vec3(0.84, 0.91, 0.95), ice * 0.8);
	// ลายลากตามแนวสายตา
	vec2 screen = SCREEN_UV * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float streak = texture(noise, vec2(place.x * 0.10 + screen.x * 1.2, screen.y * 0.45 + now * 0.004)).r;
	color += (streak - 0.5) * vec3(0.16, 0.14, 0.12);
	color += vec3(0.05, 0.06, 0.05) * smoothstep(0.05, 0.30, ripple);
	// แต้มแดด: ขีดสั้นที่วาบแล้วหาย
	vec2 spot = place * vec2(0.9, 2.1) + vec2(now * 0.10, 0.0);
	vec2 id = floor(spot);
	vec2 inside = fract(spot) - 0.5;
	float seed = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float shine = smoothstep(0.75, 1.0, sin(now * (1.2 + seed * 1.6) + seed * 40.0)) * step(0.45, seed + ripple * 0.6);
	inside.x += (seed - 0.5) * 0.5;
	float dash = smoothstep(0.16, 0.08, abs(inside.y)) * smoothstep(0.40, 0.25, abs(inside.x));
	color = mix(color, vec3(0.96, 0.98, 0.92), dash * shine * 0.8);
	// ฟองสองเส้นวิ่งเข้าหาฝั่ง
	float edge = depth + ripple * 0.22;
	float lap = sin(now * 0.9 + place.x * 0.15 + place.y * 0.11) * 0.03;
	float foam = smoothstep(0.62, 0.56, edge + lap);
	foam = max(foam, smoothstep(0.035, 0.012, abs(edge + lap * 1.6 - 0.74)) * 0.75 * smoothstep(0.42, 0.55, b));
	color = mix(color, vec3(0.94, 0.97, 0.92), foam * 0.85);
	ALBEDO = paint(color);
	NORMAL = normalize((VIEW_MATRIX * vec4(ripple * 0.12, 1.0, (a - b) * 0.12, 0.0)).xyz);
	ROUGHNESS = 1.0;
	ALPHA = mix(0.70, 1.0, smoothstep(0.52, 0.80, depth));
}
