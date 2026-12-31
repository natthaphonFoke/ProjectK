shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// คลื่นดาบรูปพระจันทร์เสี้ยว: หัวคลื่นวิ่งจากปลายหนึ่งไปอีกปลาย หางจางตาม แกนขาว ขอบสี

uniform vec4 tint : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float head = 0.0;

void fragment() {
	float behind = head - UV.x;
	float tail = step(0.0, behind) * (1.0 - smoothstep(0.15, 0.95, behind));
	float edge = UV.y;
	float body = smoothstep(0.0, 0.35, edge) * (1.0 - smoothstep(0.93, 1.0, edge));
	float core = smoothstep(0.52, 0.80, edge) * (1.0 - smoothstep(0.0, 0.75, behind));
	float streak = 0.88 + 0.12 * sin(edge * 19.0 + UV.x * 4.0);
	// ขอบนอกเข้มกว่า คลื่นจึงเห็นชัดบนพื้นสว่าง
	vec3 color = mix(tint.rgb, tint.rgb * 0.62, smoothstep(0.86, 0.95, edge));
	ALBEDO = mix(color, vec3(1.0, 1.0, 0.94), core);
	ALPHA = tail * body * mix(streak, 1.0, core) * tint.a;
}
