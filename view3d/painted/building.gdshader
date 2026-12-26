shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// อาคารใช้ภาพเดิม ปรับสีให้นวลและมีเถาวัลย์กับมอสไต่จากพื้น

#include "painted.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow_picture : source_color, filter_linear_mipmap, hint_default_black, repeat_enable;
uniform float glow = 0.0;
uniform float ivy = 1.0;
varying vec3 at;
varying vec3 facing;

vec2 scatter(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 color = pow(texture(picture, UV, 0.6).rgb, vec3(1.0 / 2.2));
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	float strong = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
	// หลังคาส้มจัดกลายเป็นอิฐอมชมพู
	float brick = smoothstep(0.22, 0.45, color.r - color.b) * smoothstep(0.42, 0.62, color.r);
	color = mix(color, vec3(0.76, 0.48, 0.38) * (0.36 + light * 1.05), brick * 0.62);
	color = mix(vec3(light), color, mix(0.92, 0.80, smoothstep(0.3, 0.6, strong)));
	// ส่วนมืดไม่ดำ เอนไปทางน้ำเงิน
	color = mix(vec3(0.20, 0.23, 0.31), vec3(0.93, 0.92, 0.88), light) * 0.28 + color * 0.66;

	float wall = 1.0 - smoothstep(0.25, 0.5, abs(facing.y));
	vec2 along = vec2(dot(at.xz, vec2(-facing.z, facing.x)), at.y);
	vec2 grid = along * 7.0;
	float nearest = 9.0;
	float mark = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(grid) + vec2(float(x), float(y));
			vec2 random = scatter(cell);
			vec2 gap = (grid - cell - random) * vec2(1.0, 1.35);
			if (dot(gap, gap) < nearest) {
				nearest = dot(gap, gap);
				mark = random.x;
			}
		}
	}
	// เถาวัลย์ขึ้นสูงไม่เท่ากันในแต่ละช่วงของผนัง
	float reach = 0.9 + 1.5 * sin(along.x * 0.9 + at.x * 0.3 + at.z * 0.5) + 0.5 * sin(along.x * 2.7 + 1.0);
	float covered = smoothstep(reach + 0.5, reach - 0.7, at.y) * step(0.05, reach);
	float leaf = step(nearest, 0.17) * step(mark, covered * 0.85) * wall * ivy;
	color = mix(color, color * vec3(0.72, 0.88, 0.74), smoothstep(0.75, 0.0, at.y + sin(along.x * 5.0) * 0.12) * wall * ivy * 0.8);
	color = mix(color, mix(vec3(0.24, 0.42, 0.26), vec3(0.50, 0.64, 0.30), mark * 1.1), leaf);
	ALBEDO = paint(color);
	EMISSION = texture(glow_picture, UV).rgb * glow * (1.0 - leaf);
	ROUGHNESS = 1.0;
}
