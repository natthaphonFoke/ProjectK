shader_type canvas_item;
// ทับฉากสู้ตอนท่าไม้ตาย: เส้นความเร็วพุ่งเข้ากลาง ขอบมืด และแสงวาบสั้นๆ หนึ่งครั้ง

uniform float lines = 0.0;
uniform float flash = 0.0;
uniform float beat = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 middle = vec2(0.5);

float dice(float n) {
	return fract(sin(n * 127.1) * 43758.5);
}

void fragment() {
	vec2 at = (UV - middle) * vec2(2.1, 1.0);
	float far = length(at);
	float turn = (atan(at.y, at.x) / TAU + 0.5) * 130.0;
	float cell = floor(turn) + floor(beat * 14.0) * 131.0;
	float sharp = 1.0 - abs(fract(turn) - 0.5) * 2.0;
	float from = mix(0.62, 0.98, dice(cell));
	float ray = smoothstep(0.35, 0.9, sharp) * smoothstep(from, from + 0.25, far) * step(0.62, dice(cell + 7.0));
	float dark = smoothstep(0.55, 1.25, far) * 0.42 * lines;
	vec3 color = mix(vec3(0.05, 0.04, 0.10), mix(tint.rgb, vec3(1.0), 0.65), ray);
	float alpha = max(dark, ray * lines * 0.6);
	COLOR = vec4(mix(color, vec3(1.0, 0.99, 0.94), flash), max(alpha, flash * 0.45));
}
