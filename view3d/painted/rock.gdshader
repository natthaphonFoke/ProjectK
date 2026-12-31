shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// หินจาก rocks.glb ผิวมน สีเป็นปื้นแปรงสามชั้น ด้านบนซีดเพราะโดนแดด ร่องเข้ม มีรอยแตก ไลเคน และมอส
// UV.x ช่อง 3 หิน 9 ใบหญ้าและมอส 11 แร่ดิบ 12 หินมีสายแร่ 13 ในถ้ำ UV.y แสงที่วาดไว้ UV2.x โทนของก้อน

#include "painted.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying float above;
varying vec3 facing;
varying flat int slot;

// ลายจุดเดียวกันจากสามทิศ
float around(vec3 part, vec2 wall, float top, float shift) {
	return part.x * texture(noise, at.zy * wall + shift).r + part.z * texture(noise, at.xy * wall + shift).r + part.y * texture(noise, at.xz * top + shift).r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	above = at.y - MODEL_MATRIX[3].y;
	slot = int(UV.x * 16.0);
	if (slot == 9) {
		float phase = UV2.x * 40.0;
		VERTEX += vec3(sin(now * 4.9 + phase), cos(now * 4.1 + phase * 1.7), sin(now * 5.7 + phase * 2.3)) * 0.018 * (0.3 + gust(at.xz));
	}
	VERTEX.y += popped(MODEL_MATRIX[3].xz) / length(MODEL_MATRIX[1].xyz);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 up = normalize(facing);
	float mark = UV2.x;
	vec3 color;
	float cover;
	if (slot == 11) {
		// แร่ดิบ: ทองแดงกับทองหม่น หน้าที่รับแดดสว่างเป็นเหลี่ยม
		vec3 base = mix(vec3(0.80, 0.50, 0.30), vec3(0.82, 0.63, 0.33), step(0.45, mark));
				color = mix(base * vec3(0.62, 0.58, 0.68), base * vec3(1.18, 1.14, 1.02), smoothstep(0.35, 0.95, UV.y + 0.18 * up.y));
		cover = smoothstep(0.70, 0.95, up.y) * season.w * 0.6;
	} else if (slot == 13) {
		// ในถ้ำ ยิ่งลึกยิ่งมืด อมน้ำเงินไม่ดำสนิท
		color = mix(vec3(0.085, 0.090, 0.125), vec3(0.400, 0.390, 0.420), UV.y);
		cover = 0.0;
	} else if (slot == 9) {
		vec3 base = mix(vec3(0.47, 0.62, 0.34), vec3(0.62, 0.70, 0.36), step(0.72, mark));
		base = mix(base, vec3(0.33, 0.52, 0.37), step(mark, 0.35));
		base = mix(base, mix(vec3(0.74, 0.62, 0.32), vec3(0.60, 0.60, 0.33), step(0.5, mark)), season.z * 0.75);
		color = mix(base * vec3(0.58, 0.68, 0.74), base * vec3(1.08, 1.05, 0.98), clamp(UV.y, 0.0, 1.1));
		cover = smoothstep(0.55, 0.80, mark + season.w * 0.5) * season.w;
	} else {
		// ลายฉายจากสามด้านแล้วผสมตามทิศของผิว ด้านข้างลากลงตามแนวน้ำไหล ด้านบนกระจาย
		vec3 part = pow(abs(up), vec3(4.0));
		part /= part.x + part.y + part.z;
		float flat_part = smoothstep(0.55, 0.80, up.y);
		float blot = around(part, vec2(0.115, 0.085), 0.10, 0.3 + mark * 0.4);
		float stroke = around(part, vec2(0.42, 0.13), 0.36, 0.7);
		float fine = around(part, vec2(0.95, 0.60), 0.90, 0.1);
		vec3 cool = vec3(0.690, 0.695, 0.720);
		vec3 warm = vec3(0.780, 0.750, 0.710);
		vec3 base = mix(cool, warm, smoothstep(0.15, 0.85, mark * 0.7 + (blot - 0.5) * 1.6 + 0.12));
		// สามเฉดขอบคมแบบรอยพู่กัน
		float light = UV.y * 0.80 + 0.20 * up.y + (stroke - 0.5) * 0.42 + (fine - 0.5) * 0.10;
		vec3 dim = base * vec3(0.78, 0.81, 0.88);
		vec3 bright = min(base * vec3(1.16, 1.14, 1.09) + 0.03, vec3(1.0));
		color = mix(dim, base * vec3(0.87, 0.89, 0.93), smoothstep(0.26, 0.44, light));
		color = mix(color, base, smoothstep(0.48, 0.62, light));
		color = mix(color, bright, smoothstep(0.74, 0.88, light));
		// รอยแตกเส้นบาง
		float vein = abs(around(part, vec2(0.23, 0.10), 0.2, mark * 0.37) - 0.5);
		float crack = smoothstep(0.016, 0.005, vein) * (1.0 - flat_part) * smoothstep(0.40, 0.55, blot);
		color = mix(color, base * vec3(0.58, 0.60, 0.70), crack * 0.6);
		if (slot == 12) {
			// สายแร่พาดเฉียงผ่านก้อนหิน หนาบ้างบางบ้าง ขอบคล้ำ มีเกล็ดสว่าง
			float path = around(part, vec2(0.105, 0.150), 0.12, 0.55);
			float thick = mix(0.012, 0.042, smoothstep(0.35, 0.65, fine));
			float apart = abs(path - 0.5 + (stroke - 0.5) * 0.05);
			float seam = smoothstep(thick, thick * 0.6, apart);
			color = mix(color, base * vec3(0.60, 0.52, 0.52), smoothstep(thick * 1.7, thick, apart) * 0.7);
			vec3 metal = mix(vec3(0.70, 0.42, 0.26), vec3(0.86, 0.66, 0.32), smoothstep(0.42, 0.56, stroke));
			color = mix(color, metal * mix(0.72, 1.16, smoothstep(0.30, 0.85, light)), seam);
			color = mix(color, vec3(0.98, 0.88, 0.62), seam * smoothstep(0.60, 0.66, fine) * 0.8);
		}
		// ไลเคนเป็นดวงซีด
		float spot = texture(noise, (at.xz + at.y * 0.7) * 0.55 + 0.11).r;
		color = mix(color, vec3(0.83, 0.82, 0.72), smoothstep(0.660, 0.690, spot) * smoothstep(0.1, 0.5, up.y) * 0.65);
		// มอสบนที่ราบและตีนหิน
		float moss = smoothstep(0.55, 0.62, blot * 0.65 + fine * 0.35 + (up.y - 0.75) * 0.30) * smoothstep(0.45, 0.75, up.y);
		moss = max(moss, smoothstep(0.22, 0.02, above + (stroke - 0.5) * 0.40) * 0.65);
		vec3 green = mix(vec3(0.40, 0.53, 0.33), vec3(0.60, 0.68, 0.38), smoothstep(0.45, 0.60, fine));
		green = mix(green, vec3(0.62, 0.55, 0.36), season.z * 0.5);
		color = mix(color, green * mix(0.72, 1.06, clamp(light, 0.0, 1.0)), moss);
		cover = smoothstep(0.42, 0.56, up.y + (stroke - 0.5) * 0.5) * smoothstep(0.05, 0.75, season.w + (blot - 0.5) * 0.6);
	}
	color = mix(color, SNOW * mix(0.80, 1.04, clamp(UV.y, 0.0, 1.0)), cover * 0.95);
	ALBEDO = paint(max(color, vec3(0.0)) * mix(vec3(1.0), LESS_YELLOW, float(slot == 3 || slot == 12))) * COLOR.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
