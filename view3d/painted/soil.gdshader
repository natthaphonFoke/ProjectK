shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// แปลงข้าว: ร่องดินที่ขอบแหว่งไม่เท่ากัน ส่วนที่หายไปเห็นพื้นดินย่ำข้างใต้

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float side = 6.0;
varying vec2 where;

void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 past = abs(UV - 0.5) * side - (side * 0.5 - 0.62);
	float out_by = length(max(past, vec2(0.0))) + min(max(past.x, past.y), 0.0);
	float ragged = (texture(noise, where * 0.10).r - 0.5) * 1.1 + (texture(noise, where * 0.55).r - 0.5) * 0.5;
	if (out_by + ragged > 0.42) {
		discard;
	}
	ALBEDO = texture(soil, UV * 0.956 + vec2(0.0637, 0.0)).rgb;
	ROUGHNESS = 1.0;
}
