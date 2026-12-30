shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;

uniform float guard = 0.;
uniform float mist = 0.;
uniform float strength = 0.;
uniform float phase = 0.;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float honeycomb(vec2 point) {
	vec2 step_size = vec2(1.73205,1.);
	vec2 a = mod(point,step_size)-step_size*.5;
	vec2 b = mod(point+step_size*.5,step_size)-step_size*.5;
	vec2 p = abs(dot(a,a)<dot(b,b) ? a : b);
	float edge = max(p.y,dot(p,vec2(.866025,.5)));
	return smoothstep(.452,.495,edge);
}

void fragment() {
	float rim = pow(1.-abs(normalize(NORMAL).z),2.);
	float t = TIME+phase;
	float angle = UV.x*6.283185;
	float lattice = honeycomb(vec2(UV.x*15.58846+t*.28,UV.y*7.));
	float shield = guard*(.022+.53*rim+lattice*(.085+.3*rim))*(.91+.09*sin(t*3.));
	float h = local.y+.045*sin(3.*angle+t*1.6)+.062*cos(2.*angle-t);
	float cloud = sin(h*32.+t+2.*sin(angle+t))*.5+.5;
	float veil = mist*(.13+.3*cloud+.29*rim)*(1.-smoothstep(.03,.33,abs(h+.11)));
	ALBEDO = mix(vec3(1.,.76,.24),vec3(.74,.86,1.),veil/max(.001,veil+shield));
	ALPHA = min(.85,shield+veil)*strength;
}