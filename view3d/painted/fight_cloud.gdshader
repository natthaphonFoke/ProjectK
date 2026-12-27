shader_type spatial;
render_mode unshaded, cull_back;
// ก้อนควันของเมฆต่อสู้: ขาวด้านบน เทาอมฟ้าด้านล่าง ขอบมีเส้นหมึกแบบการ์ตูน

uniform vec3 top : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 low : source_color = vec3(0.66, 0.70, 0.80);
uniform vec3 ink : source_color = vec3(0.34, 0.31, 0.36);
varying vec3 up;

void vertex() {
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 way = normalize(up);
	float light = dot(way, normalize(vec3(-0.45, 0.80, 0.38)));
	vec3 color = mix(low, top, smoothstep(-0.42, 0.30, light));
	float edge = dot(NORMAL, VIEW);
	color = mix(ink, color, smoothstep(0.16, 0.30, edge));
	ALBEDO = color;
}
