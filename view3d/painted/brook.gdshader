shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// ลำธารเล็ก: UV.x -1 ถึง 1 ข้ามลำธาร UV.y หน่วยตามทางน้ำ UV2.x ครึ่งความกว้าง
// ริ้วขาวไหลตามน้ำ ริมสองข้างเป็นฟองบางๆ แหว่งไปมา

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = UV.x * UV2.x;
	float along = UV.y - now * 1.15;
	float ragged = texture(noise, at.xz * 0.28).r - 0.5;
	float rim = abs(UV.x) + ragged * 0.55;
	if (rim > 0.94) {
		discard;
	}
	float a = texture(noise, vec2(across * 0.55 + 0.3, along * 0.075)).r;
	float b = texture(noise, vec2(across * 0.95 + 0.8, along * 0.17 + 0.2)).r;
	float ripple = a * 0.6 + b * 0.4;
	vec3 color = mix(vec3(0.36, 0.64, 0.68), vec3(0.50, 0.77, 0.77), smoothstep(0.42, 0.50, ripple));
	color = mix(color, vec3(0.68, 0.87, 0.84), smoothstep(0.545, 0.575, ripple));
	color = mix(color, vec3(0.96, 0.99, 0.96), smoothstep(0.605, 0.63, ripple));
	color = mix(color, vec3(0.72, 0.88, 0.84), smoothstep(0.55, 0.80, rim) * 0.6);
	color = mix(color, vec3(0.95, 0.98, 0.94), smoothstep(0.80, 0.88, rim + (b - 0.5) * 0.4) * 0.85);
	color = mix(color, vec3(0.86, 0.92, 0.96), season.w * 0.75);
	ALBEDO = paint(color);
	NORMAL = normalize((VIEW_MATRIX * vec4((a - 0.5) * 0.3, 1.0, (b - 0.5) * 0.3, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
