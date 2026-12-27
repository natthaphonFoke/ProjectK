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
	// ลายเงาสะท้อนลากเข้าหาผู้มอง ติดอยู่กับน้ำ ไม่เลื่อนตามจอ
	vec2 side = normalize(INV_VIEW_MATRIX[0].xz);
	vec2 along = vec2(dot(place, side), dot(place, vec2(-side.y, side.x)));
	float streak = texture(noise, vec2(along.x * 0.11, along.y * 0.016 + now * 0.004)).r;
	color += (streak - 0.5) * vec3(0.17, 0.15, 0.13);
	color += vec3(0.05, 0.06, 0.05) * smoothstep(0.05, 0.30, ripple);
	// เกล็ดแดด: จุดเล็กห่างๆ กลางน้ำ ขีดสั้นถี่ขึ้นใกล้ฝั่ง ไกลเกินจะเห็นชัดแล้วจางไป
	float near_eye = 1.0 - smoothstep(0.05, 0.13, fwidth(along.x));
	vec2 dot_at = along * vec2(0.55, 0.62) + vec2(now * 0.02, 0.0);
	vec2 dot_id = floor(dot_at);
	float dot_seed = fract(sin(dot(dot_id, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 dot_in = fract(dot_at) - 0.5 - (vec2(dot_seed, fract(dot_seed * 57.0)) - 0.5) * 0.7;
	float twinkle = smoothstep(0.2, 0.9, sin(now * (0.6 + dot_seed) + dot_seed * 40.0));
	color = mix(color, vec3(0.97, 0.99, 0.96), smoothstep(0.050, 0.028, length(dot_in)) * step(0.66, dot_seed) * twinkle * near_eye * 0.9);
	vec2 dash_at = along * vec2(1.5, 3.4) + vec2(now * 0.12, sin(now * 0.5) * 0.15);
	vec2 dash_id = floor(dash_at);
	float dash_seed = fract(sin(dot(dash_id, vec2(39.3468, 11.135))) * 43758.5453);
	vec2 dash_in = fract(dash_at) - 0.5;
	dash_in.x += (dash_seed - 0.5) * 0.5;
	float dash = smoothstep(0.20, 0.12, abs(dash_in.y)) * smoothstep(0.42, 0.30, abs(dash_in.x) + dash_seed * 0.12);
	float close = smoothstep(0.93, 0.66, depth + (b - 0.5) * 0.5);
	float shine = smoothstep(0.1, 0.9, sin(now * (0.8 + dash_seed) + dash_seed * 40.0));
	color = mix(color, vec3(0.95, 0.98, 0.95), dash * step(1.0 - close * 0.62, dash_seed) * shine * near_eye * 0.85);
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
