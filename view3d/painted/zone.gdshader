shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
// ผืนสีของ "ดินและลม": UV.x คือความอยู่ในผืนที่เกลี่ยแล้ว 0 ถึง 1 ขอบอยู่ที่ 0.5 จึงโค้งเรียบไม่เป็นขั้นตามช่อง

void fragment() {
	float inside = UV.x - 0.5;
	float soft = fwidth(UV.x) + 0.002;
	float shown = smoothstep(-soft, soft, inside);
	float line = shown * (1.0 - smoothstep(0.085 - soft, 0.085 + soft, inside));
	ALBEDO = COLOR.rgb;
	ALPHA = max(shown * mix(0.52, 0.32, smoothstep(0.05, 0.45, inside)), line * 0.95) * COLOR.a;
}
