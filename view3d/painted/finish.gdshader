shader_type canvas_item;
// ขั้นสุดท้ายของภาพ: สีนวล เงาไม่ดำ แสงไม่จ้า เส้นคมขึ้นนิดเดียว ไม่มีลายใดๆ ที่ค้างอยู่กับจอ เลื่อนกล้องแล้วภาพจึงสะอาด

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float sharp = 0.08;
// 0 กลางคืน 1 กลางวัน
uniform float day = 1.0;

void fragment() {
	vec2 dot_size = SCREEN_PIXEL_SIZE;
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 up = textureLod(screen, SCREEN_UV - vec2(0.0, dot_size.y), 0.0).rgb;
	vec3 down = textureLod(screen, SCREEN_UV + vec2(0.0, dot_size.y), 0.0).rgb;
	vec3 left = textureLod(screen, SCREEN_UV - vec2(dot_size.x, 0.0), 0.0).rgb;
	vec3 right = textureLod(screen, SCREEN_UV + vec2(dot_size.x, 0.0), 0.0).rgb;
	// ไม่เกินค่าของเพื่อนบ้าน จึงไม่มีขอบขาวรอบของ
	vec3 least = min(color, min(min(up, down), min(left, right)));
	vec3 most = max(color, max(max(up, down), max(left, right)));
	color = clamp(color + (color - (up + down + left + right) * 0.25) * sharp * 2.0, least, most);
	// เงาอมเขียวน้ำเงินนิดๆ แสงอุ่น สีสด
	vec3 graded = mix(vec3(0.185, 0.232, 0.245), vec3(0.985, 0.965, 0.935), color);
	color = mix(color, graded, 0.78 * day);
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(light), color, 1.0 - 0.24 * day);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
