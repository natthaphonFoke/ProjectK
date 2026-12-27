shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// พื้นของฉากสู้: หญ้าสองโทนเป็นหย่อม กลางลานดินถูกเหยียบจนเตียน ไกลออกไปกลืนกับฟ้า

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 grass : source_color = vec3(0.60, 0.76, 0.42);
uniform vec3 deep : source_color = vec3(0.42, 0.62, 0.40);
uniform vec3 earth : source_color = vec3(0.80, 0.68, 0.50);
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float broad = texture(noise, at.xz * 0.035).r;
	float fine = texture(noise, at.zx * 0.16 + 0.4).r;
	float tiny = texture(noise, at.xz * 0.7).r;
	vec3 color = mix(deep, grass, smoothstep(0.34, 0.62, broad * 0.6 + fine * 0.4));
	color *= 0.95 + 0.10 * tiny;
	float worn = length(at.xz / vec2(5.4, 3.3)) + (fine - 0.5) * 0.75 + (tiny - 0.5) * 0.18;
	color = mix(color, mix(earth, vec3(1.0), 0.16) * (0.94 + 0.14 * fine), 1.0 - smoothstep(0.72, 0.98, worn));
	ALBEDO = paint(color);
	ROUGHNESS = 1.0;
}
