shader_type canvas_item;
// ผิวพู่กันทั้งจอ: แต่ละจุดใช้สีของด้านที่เรียบที่สุดรอบตัว ลายเล็กจึงรวมเป็นแต้มสีและขอบยังคม

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float radius = 2.0;
uniform float day = 1.0;
const int REACH = 3;

void fragment() {
	// ขนาดแต้มเท่าเดิมไม่ว่าจอละเอียดแค่ไหน
	vec2 dot_size = SCREEN_PIXEL_SIZE * radius / float(REACH) * max(1.0, 1.0 / (SCREEN_PIXEL_SIZE.y * 900.0));
	vec3 best = vec3(0.0);
	float total = 0.0;
	for (int side = 0; side < 4; side++) {
		vec2 way = vec2(side % 2 == 0 ? 1.0 : -1.0, side < 2 ? 1.0 : -1.0);
		vec3 sum = vec3(0.0);
		vec3 squares = vec3(0.0);
		for (int y = 0; y <= REACH; y++) {
			for (int x = 0; x <= REACH; x++) {
				vec3 seen = textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * way * dot_size, 0.0).rgb;
				sum += seen;
				squares += seen * seen;
			}
		}
		float count = float((REACH + 1) * (REACH + 1));
		vec3 mean = sum / count;
		vec3 spread = abs(squares / count - mean * mean);
		float weight = 1.0 / (0.00004 + pow(spread.r + spread.g + spread.b, 2.0));
		best += mean * weight;
		total += weight;
	}
	vec3 color = best / total;
	// กระดาษ
	vec2 paper = SCREEN_UV / SCREEN_PIXEL_SIZE;
	float grain = texture(noise, paper / 210.0).r + texture(noise, paper.yx / 97.0).r - 1.0;
	color *= 1.0 + grain * 0.10;
	// เงายกขึ้นเป็นเขียวน้ำเงิน แสงอุ่น
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	vec3 graded = mix(vec3(0.27, 0.33, 0.33), vec3(0.97, 0.945, 0.88), color);
	color = mix(color, graded, 0.80 * day);
	color = mix(vec3(light), color, 0.80);
	COLOR = vec4(color, 1.0);
}
