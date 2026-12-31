shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// เสาแสงหันหาคนดู กลางขาว ขอบนุ่มเป็นสีของท่า จางขึ้นข้างบน

uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float strong = 1.0;
uniform float beat = 0.0;

void fragment() {
	float off = abs(UV.x - 0.5) * 2.0;
	float up = 1.0 - UV.y;
	float thread = 0.80 + 0.20 * sin(UV.x * 31.0 + sin(up * 5.0 - beat * 9.0) * 1.3);
	float glow = pow(1.0 - off, 1.7) * thread;
	float core = 1.0 - smoothstep(0.02, 0.26, off);
	ALBEDO = mix(tint.rgb, vec3(1.0, 1.0, 0.95), core * 0.85);
	ALPHA = clamp(max(glow, core * 0.9) * strong * (1.0 - smoothstep(0.30, 1.0, up)) * smoothstep(0.0, 0.03, up), 0.0, 1.0);
}
