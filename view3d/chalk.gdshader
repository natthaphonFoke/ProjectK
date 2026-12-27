shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// เส้นชอล์กบนพื้น: ขอบไม่เรียบ มีเม็ดและรอยขาดเป็นช่วงๆ UV.x ระยะตามเส้น UV.y จากขอบหนึ่งไปอีกขอบ

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), at.x), mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0, 1.0)), at.x), at.y);
}

void fragment() {
	float side = abs(UV.y - 0.5) * 2.0;
	float rough = cloud(vec2(UV.x * 26.0, UV.y * 5.0));
	float worn = cloud(vec2(UV.x * 3.1, UV.y * 1.5 + 7.0));
	float solid = 1.0 - smoothstep(0.45, 1.0, side + (rough - 0.5) * 0.75);
	ALBEDO = color.rgb;
	ALPHA = clamp(solid * mix(0.55, 1.0, smoothstep(0.15, 0.6, worn)) * mix(0.72, 1.0, rough), 0.0, 1.0) * color.a * COLOR.a;
}
