shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// ต้นไม้ หญ้า และหิน ใช้ภาพเดียวกัน สีต่อต้นมาจาก COLOR ของ MultiMesh

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float sway = 0.0;
uniform float brightness = 1.0;
// 1 ใช้ความสว่างในพุ่มจาก UV2.x ที่คำนวณไว้ตอนสร้างโมเดล
uniform float baked_light = 0.0;
varying vec3 leaf_normal;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = VERTEX.y * VERTEX.y * sway;
	float wind = sin(TIME * 1.3 + at.x * 0.35 + at.z * 0.22) + 0.4 * sin(TIME * 3.1 + at.x * 1.7 + at.y * 2.0);
	VERTEX.x += wind * bend;
	leaf_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec4 paint = texture(atlas, UV);
	ALBEDO = paint.rgb * COLOR.rgb * brightness * mix(1.0, UV2.x, baked_light);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	// แผ่นใบไม้มองจากด้านหลังต้องรับแสงเหมือนด้านหน้า
	NORMAL = normalize(leaf_normal);
	ROUGHNESS = 1.0;
}
