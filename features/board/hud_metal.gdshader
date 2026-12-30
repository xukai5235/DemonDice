shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent;
uniform bool circular = false;
uniform bool socket = false;
uniform bool glass = false;
uniform float amount = 1.;
uniform vec4 enamel : source_color = vec4(.1,.1,.1,1.);
uniform float light = 0.;
float grain(vec2 p) {
 vec3 q = fract(vec3(p.xyx)*.1031);
 q += dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z)-.5;
}
void fragment(){
 vec2 p = (UV-.5)*extent;
 vec2 a = extent*.5-abs(p);
 float r = min(extent.x,extent.y)*.5;
 float edge = circular ? r-length(p) : min(min(a.x,a.y),(a.x+a.y-6.)*.707);
 vec2 dir = circular ? normalize(p+vec2(.001)) : (a.x<a.y?vec2(sign(p.x),0.):vec2(0.,sign(p.y)));
 float l = dot(dir,vec2(-.42,-.91));
 float dust = grain(floor(p))*.18+grain(floor(p*.42))*.08;
 float w = min(1.,r/36.);
 float d = edge/w;
 vec3 metal = vec3(.77,.62,.43);
 float v = .12;
 if(d>1.) v=.52+.36*l;
 if(d>3.) v=.22-.17*l;
 if(d>5.) v=.065;
 if(d>6.) v=.44-.37*l;
 if(d>8.) v=.16+.13*l;
 vec3 col = metal*(v+dust+light*.25);
 if(d>9.){
  float b = smoothstep(9.,16.,d);
  col = enamel.rgb*(.86+.48*(1.-UV.y)+dust+light);
  col *= socket ? .52+.48*b : 1.+(.8*l-.08)*(1.-b);
  if(glass){
   vec2 q = p/(r-9.*w);
   float z = sqrt(max(.0,1.-dot(q,q)));
   float level = 1.-2.*amount + .032*sin(q.x*6.+TIME*2.);
   float liquid = smoothstep(level-.04,level+.02,q.y);
   vec3 fluid = enamel.rgb*(.32+1.6*z*z+.25*sin(q.x*8.+TIME)*sin(q.y*6.-TIME)+dust*.42);
   col = mix(vec3(.048,.049,.08)*(.75+z),fluid,liquid);
   col += vec3(.3,.65,.87)*.55*exp(-abs(q.y-level)*52.);
   col += vec3(.65,.8,1.)*(pow(1.-z,2.)*.65+.58*exp(-length((q+vec2(.34,.55))*vec2(5.,11.))));
   col += vec3(.85,.93,1.)*.38*smoothstep(.88,.95,z*.59-q.y*.8)*(1.-smoothstep(.92,.99,z*.59-q.y*.8));
  }
 }
 COLOR = vec4(max(col,vec3(0.)),smoothstep(0.,1.,edge));
}
