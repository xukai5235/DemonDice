shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 tint : source_color;
uniform float progress;
uniform float power;
uniform int kind;

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p);
	float a = atan(p.x, -p.y);
	float phase = fract(a / TAU + 1.0);
	float pulse = 0.83 + 0.17 * sin(TIME * 4.0);
	float track = 1.0 - smoothstep(0.012, 0.026, abs(r - 0.438));
	float lit = step(phase, progress);
	float rune = step(0.55,cos(12.0*a)) * (1.0-smoothstep(0.01,0.035,abs(r-0.368)));
	float aura = max(0.0,1.0-abs(r-0.39)*9.0);
	if(kind == 2) {
		aura *= 0.55+0.45*cos(a*3.0+r*38.0-TIME*5.0);
	}
	ALBEDO = mix(vec3(0.04),tint * (1.2+0.65*rune),max(lit,power));
	ALPHA = clamp(track + power*pulse*(rune + aura*0.65),0.0,1.0);
}
