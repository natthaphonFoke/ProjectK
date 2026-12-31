shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// ดวงไฟเล็กบนสายไฟงานเทศกาล หันหาคนดู แกนสว่าง รัศมีนุ่ม กะพริบทีละดวงไม่พร้อมกัน

uniform float now = 0.0;
// 0 กลางวัน 1 กลางคืน
uniform float dark = 0.0;
varying vec3 tint;
varying float bright;

void vertex() {
	tint = COLOR.rgb;
	float phase = INSTANCE_CUSTOM.x * 6.2832;
	float slow = 0.5 + 0.5 * sin(now * (1.3 + INSTANCE_CUSTOM.y * 1.7) + phase);
	float quick = 0.5 + 0.5 * sin(now * (5.0 + INSTANCE_CUSTOM.y * 4.0) + phase * 3.0);
	bright = mix(0.45, 1.0, slow) * mix(0.82, 1.0, quick);
	float size = length(MODEL_MATRIX[0].xyz) * mix(0.62, 1.0, dark) * mix(0.85, 1.1, slow);
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	// ดึงเข้าหากล้องนิดหน่อย รัศมีจะได้ไม่จมกับเสาและกำแพง
	middle.xyz += normalize(-middle.xyz) * 0.18;
	POSITION = PROJECTION_MATRIX * (middle + vec4(VERTEX.xy * size, 0.0, 0.0));
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float core = 1.0 - smoothstep(0.09, 0.19, far);
	float halo = pow(max(1.0 - far, 0.0), 2.0);
	vec3 warm = pow(tint, vec3(2.0));
	ALBEDO = (warm * halo * mix(0.30, 0.75, dark) + mix(warm, vec3(1.0, 0.86, 0.55), 0.55) * core * 0.9) * bright;
	ALPHA = 1.0;
}
