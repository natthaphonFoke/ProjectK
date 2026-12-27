shader_type canvas_item;
// ขั้นสุดท้ายของภาพ: สีนวล เงาไม่ดำ แสงไม่จ้า เส้นคมขึ้นนิดเดียว ไม่มีลายใดๆ ที่ค้างอยู่กับจอ เลื่อนกล้องแล้วภาพจึงสะอาด

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float sharp = 0.08;
// 0 กลางคืน 1 กลางวัน
uniform float day = 1.0;
// ไอแดดอุ่นจากขอบจอฝั่งดวงอาทิตย์ xy ทิศบนจอ z แรงแค่ไหน (Daylight.haze_on)
uniform vec3 haze = vec3(0.0);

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
	// ฟ้าโปร่ง: ช่วงกลางสว่างขึ้นโดยขาวกับดำอยู่ที่เดิม
	color = pow(color, vec3(mix(1.0, 0.80, day)));
	// เงาอมเขียวน้ำเงินนิดๆ แสงอุ่น สีสด
	vec3 graded = mix(vec3(0.105, 0.150, 0.165), vec3(0.985, 0.970, 0.935), color);
	color = mix(color, graded, 0.78 * day);
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(light), color, 1.0 - 0.10 * day);
	// แสงจันทร์: สีจางลงและอมน้ำเงิน เหลือไฟหน้าต่างกับโคมเป็นสีอุ่น
	float moon = clamp((1.0 - day) / 0.45, 0.0, 1.0);
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	float lamp = smoothstep(0.10, 0.40, color.r - color.b) * smoothstep(0.45, 0.75, color.r);
	color = mix(color, vec3(0.70, 0.90, 1.30) * grey, 0.46 * moon * (1.0 - lamp));
	float near_sun = smoothstep(0.05, 0.75, dot(SCREEN_UV - 0.5, haze.xy));
	vec3 warm = vec3(1.0, 0.83, 0.52) * haze.z * near_sun;
	color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - warm);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
