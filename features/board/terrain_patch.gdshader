shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 tint : source_color;
uniform int biome;
varying vec2 world;

void vertex() {
 world = VERTEX.xz;
}

float rand2(vec2 p) {
 vec3 p3 = fract(p.xyx * vec3(.1031,.1030,.0973));
 p3 += dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}

float noise2(vec2 p) {
 vec2 i=floor(p), t=fract(p);
 t=t*t*(3.0-2.0*t);
 return mix(mix(rand2(i),rand2(i+vec2(1,0)),t.x),
            mix(rand2(i+vec2(0,1)),rand2(i+vec2(1)),t.x),t.y);
}

void fragment() {
 // Only exposed edges receive the shoreline. UV2 holds four side and four diagonal flags.
 int sides=int(UV2.x+0.5);
 int corners=int(UV2.y+0.5);
 vec2 d=min(UV,1.0-UV);
 bool xedge=(sides & (UV.x<0.5 ? 1 : 2))!=0;
 bool yedge=(sides & (UV.y<0.5 ? 4 : 8))!=0;
 int bit=UV.y<0.5 ? (UV.x<0.5 ? 1 : 2) : (UV.x<0.5 ? 4 : 8);
 float edge=min(xedge ? d.x : 1.0,yedge ? d.y : 1.0);
 if (xedge && yedge) {
  edge=0.19-length(max(vec2(0.19)-d,vec2(0.0)));
 } else if (!xedge && !yedge && (corners & bit)!=0) {
  edge=length(d);
 }
 float n=noise2(world*1.8);
 float fine=noise2(world*6.0);
 edge+=0.035*(fine-0.5);
 vec3 col=tint.rgb*(0.73+0.35*n+0.14*fine);
 float vein=sin(world.y*14.0+world.x*3.0+5.0*n);
 if (biome==1) {
  col=mix(col*0.76,col,smoothstep(0.33,0.49,n));
  col+=vec3(0.15,0.15,0.04)*smoothstep(0.75,0.86,fine);
 } else if (biome==2) {
  col*=0.82+0.18*vein;
  col+=vec3(0.29,0.4,0.46)*smoothstep(0.90,1.0,vein)*smoothstep(0.35,0.63,fine);
 } else if (biome==3) {
  col=mix(vec3(0.19,0.065,0.05),col,0.38+0.34*n);
  col=mix(col,vec3(1.0,0.42,0.08),1.0-smoothstep(0.01,0.055,abs(n+fine*0.19-0.61)));
 } else {
  col*=0.87+0.13*step(0.5,fine);
  col+=vec3(0.12)*smoothstep(0.95,1.0,sin(n*20.0));
 }
 vec3 rim=mix(tint.rgb*0.35,vec3(1.0,0.91,0.65),smoothstep(0.015,0.06,edge)*0.8);
 col=mix(rim,col,smoothstep(0.055,0.085,edge));
 float grid=1.0-smoothstep(0.0,0.016,min(d.x,d.y));
 ALBEDO=col*(1.0-0.18*grid);
}
