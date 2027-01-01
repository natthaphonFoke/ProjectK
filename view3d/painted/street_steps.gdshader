shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled;
// บันไดของทางหิน (PathStairs.treads) ก้อนหินลายเดียวกับพื้นถนนตรงนั้น หน้าขั้นเป็นแผ่นหินสีเดียวกับทางเท้า

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"
#include "street.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float cell_size;
uniform float pad;
// แผ่นหินหน้าขั้นลึกและยาวเท่าไร (หน่วยในฉาก)
const float NOSE = 0.15;
const float NOSE_LONG = 0.40;
varying vec3 where;
varying float is_top;

void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	is_top = NORMAL.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float stroke = texture(noise, vec2(dot(where.xz, vec2(0.8, 0.6)) * 0.10, dot(where.xz, vec2(-0.6, 0.8)) * 0.26)).r;
	float grain = texture(noise, where.xz * 2.65 + where.y).r - 0.5;
	float blur = fwidth(UV.x) + fwidth(UV.y);
	float cut = UV.x / NOSE_LONG + floor(where.y * 8.0) * 0.37;
	float luck = street_luck(vec2(floor(cut), floor(where.y * 8.0)));
	float joint = min(fract(cut), 1.0 - fract(cut)) * NOSE_LONG;
	vec3 slab = mix(vec3(0.735, 0.715, 0.690), vec3(0.830, 0.810, 0.780), luck) * (1.0 + (stroke - 0.5) * 0.12 + grain * 0.14);
	vec3 color;
	if (is_top > 0.5) {
		color = street_paint(where.xz / cell_size + 0.5, pad, noise, stroke, 0.5).rgb;
		// ริมหน้าขั้นสึกมนรับแสง ท้ายแผ่นเป็นร่อง
		float body = smoothstep(0.004, 0.004 + max(0.014, blur), min(joint, NOSE - UV.y));
		// บนทางเท้าเป็นแผ่นหินของทางเท้าเอง มีแค่ขอบที่สึก
		vec2 at = where.xz / cell_size + 0.5;
		vec2 out_way;
		float walk = step(street_rim(fract(at) - 0.5, street_at(floor(at), pad), out_way).x, walk_wide);
		color = mix(color, mix(vec3(0.46, 0.44, 0.43), slab, body), step(UV.y, NOSE) * (1.0 - walk));
		color *= 1.0 + 0.08 * smoothstep(0.035, 0.0, UV.y);
	} else {
		color = slab * mix(0.66, 0.42, smoothstep(0.02, 0.14, UV.y)) * mix(0.75, 1.0, smoothstep(0.004, 0.018, joint));
	}
	ALBEDO = paint(color * LESS_YELLOW);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
