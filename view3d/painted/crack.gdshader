shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// พื้นแตกเป็นเส้นหยักออกจากจุดกระแทก แกนร้อนเป็นสีของท่าแล้วเย็นลงเป็นรอยดำ

uniform vec4 tint : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float grown = 0.0;
uniform float heat = 1.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

float dice(float n) {
	return fract(sin(n * 91.7 + seed * 13.1) * 4375.85);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU + 0.5;
	float line = 0.0;
	float hot = 0.0;
	for (int i = 0; i < 11; i++) {
		float n = float(i);
		float long = mix(0.45, 0.98, dice(n + 3.0)) * grown;
		float step_at = floor(far * 9.0);
		float bend = mix(dice(n * 7.0 + step_at), dice(n * 7.0 + step_at + 1.0), fract(far * 9.0)) - 0.5;
		float way = (n + 0.7 * dice(n)) / 11.0 + bend * 0.035;
		float off = abs(fract(turn - way + 0.5) - 0.5) * TAU * far;
		float wide = 0.030 * (1.0 - far / max(long, 0.01)) + 0.004;
		float on = step(far, long) * (1.0 - smoothstep(wide * 0.6, wide, off));
		line = max(line, on);
		hot = max(hot, step(far, long) * (1.0 - smoothstep(wide * 0.2, wide * 2.6, off)));
	}
	float pit = 1.0 - smoothstep(0.05, 0.20, far);
	line = max(line, pit * 0.75 * step(0.05, grown));
	vec3 cold = vec3(0.17, 0.12, 0.10);
	ALBEDO = mix(cold, mix(tint.rgb, vec3(1.0, 0.98, 0.85), line * 0.6), heat);
	ALPHA = max(line * 0.92, hot * heat * 0.75) * fade;
}
