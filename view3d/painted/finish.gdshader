shader_type canvas_item;
// ขั้นสุดท้ายของภาพ: เส้นคมขึ้นและสีสดขึ้น ไม่มีลายใดๆ ที่ค้างอยู่กับจอ เลื่อนกล้องแล้วภาพจึงสะอาด

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float sharp = 0.35;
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
	vec3 graded = mix(vec3(0.165, 0.215, 0.235), vec3(1.03, 1.005, 0.980), color);
	color = mix(color, graded, 0.78 * day);
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(light), color, 1.0 - 0.15 * day);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
