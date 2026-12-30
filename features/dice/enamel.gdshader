shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform bool gilded = false;
uniform bool face = false;
uniform bool summon = false;
varying vec3 pos;
void vertex(){
	pos = VERTEX;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	float light = max(0.0,dot(n, normalize(vec3(-0.4,0.52,0.83))));
	float gloss = 0.5+0.5*sin(pos.x*9.0-pos.z*6.3+n.y*4.0);
	vec3 gold = mix(vec3(0.52,0.217,0.029),vec3(1.0,0.84,0.45),gloss);
	vec3 enamel = tint.rgb*(0.69+0.39*light);
	if(gilded){
		enamel = gold;
	}
	if(face){
		vec2 p = abs(pos.xz);
		float r = max(p.x,p.y);
		float d = p.x+p.y;
		enamel *= 1.12-r*0.45;
		if(abs(r-0.386)<0.011 || d>0.696 || abs(d-0.631)<0.01){
			enamel = gold;
		}
		if(summon && (abs(d-0.295)<0.024 || abs(length(p)-0.232)<0.013 || min(p.x,p.y)<0.016)){
			enamel = gold;
		}
	}
	ALBEDO = enamel + vec3(0.16,0.13,0.09)*pow(light,26.0);
}
