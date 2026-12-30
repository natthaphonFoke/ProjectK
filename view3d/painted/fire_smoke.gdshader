shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// สายควันสีน้ำ ม้วนตัวลอยขึ้นและเอนตามลม โคนติดสีส้มของไฟ

#include "painted.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 wind = vec2(0.0);
instance uniform float heat = 1.0;
varying float lean;

void vertex() {
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.55));
	lean = dot(right, vec3(wind.x, 0.0, wind.y));
	vec3 at = MODEL_MATRIX[3].xyz + (right * VERTEX.x + up * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

float thick(vec2 at) {
	float wide = 0.17 + 0.40 * at.y;
	float middle = lean * 0.42 * at.y * at.y + 0.05 * sin(at.y * 7.0 - now * 0.9);
	vec2 flow = vec2(at.x - middle, at.y - now * 0.085);
	float big = texture(noise, flow * vec2(0.17, 0.15)).r;
	float small = texture(noise, flow * vec2(0.42, 0.37) + 0.3).r;
	return 1.0 - abs(at.x - middle) / wide + (big - 0.5) * 1.9 + (small - 0.5) * 0.9;
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float here = thick(at);
	// ด้านที่หันหาแสงสว่างกว่า เห็นเป็นม้วนควันโดยไม่ต้องเป็นลูกกลม
	float lit = here - thick(at + vec2(-0.05, 0.07));
	vec3 tone = mix(vec3(0.64, 0.59, 0.67), vec3(0.75, 0.70, 0.75), smoothstep(-0.10, 0.06, lit));
	tone = mix(tone, vec3(0.88, 0.84, 0.83), smoothstep(0.10, 0.30, lit));
	tone = mix(vec3(0.88, 0.56, 0.42), tone, smoothstep(0.02, 0.30, at.y));
	ALBEDO = paint(tone);
	float ends = smoothstep(0.0, 0.10, at.y) * (1.0 - smoothstep(0.42, 0.98, at.y));
	ALPHA = smoothstep(0.12, 0.42, here) * ends * 0.90 * smoothstep(1.0, 0.86, abs(at.x)) * clamp(heat * 1.6, 0.35, 1.0);
}
