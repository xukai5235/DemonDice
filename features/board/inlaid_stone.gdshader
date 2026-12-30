shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform bool floor_tiles = false;
varying vec3 facet;
varying vec2 world;
float hash(vec2 p){
 vec3 q = fract(vec3(p.xyx)*.1031);
 q += dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
 vec2 i = floor(p);
 vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void vertex() {
	facet = MODEL_NORMAL_MATRIX * NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment() {
	vec3 n = normalize(facet);
	vec3 light = normalize(vec3(-.65,.68,-.48));
	float diffuse = dot(n,light);
	float shine = pow(max(dot(n,normalize(light+vec3(0.,1.,0.))),0.),18.);
	vec3 paint = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		paint = 1.055 * pow(paint,vec3(1./2.4)) - .055;
	}
	float stone = grain(world*3.)*.13 + grain(world*12.)*.10 + grain(world*38.)*.09 - .16;
	float brightness = .64 + .49*diffuse + .24*shine;
	if (floor_tiles) {
		vec2 edge = abs(fract(world)-.5);
		float occlusion = smoothstep(.34,.49,max(edge.x,edge.y));
		float border = smoothstep(9.68,10.,max(abs(world.x),abs(world.y)));
		brightness = .54 + .67*diffuse + .25*shine + stone - .14*occlusion - .27*border;
		// Worn compass etched across the centre, below roads and the deployment seal.
		float r = length(world);
		float a = atan(world.y,world.x);
		float ring = min(abs(r-3.67),abs(r-3.54));
		float star = abs(r - 1.4/(1. - .55*pow(abs(cos(a*4.)),8.)));
		float etch = 1.-smoothstep(.009,.033,min(star,ring));
		paint = mix(paint,vec3(.68,.54,.36),etch*.36);
	}
	ALBEDO = paint * tint.rgb * max(.18,brightness);
}
