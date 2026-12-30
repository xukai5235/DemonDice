shader_type canvas_item;
render_mode unshaded;
void fragment(){
 vec3 art = texture(TEXTURE, UV).rgb;
 // Mask the old lettering beneath the bilingual crest and interactive buttons.
 float nav = smoothstep(.29,.344,UV.y)*(1.-smoothstep(.261,.338,UV.x));
 float foot = smoothstep(.83,.903,UV.y)*(1.-smoothstep(.20,.28,UV.x));
 float version = smoothstep(.90,.934,UV.x)*smoothstep(.88,.932,UV.y);
 float grain = fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233)))*43758.5453);
 vec3 ink = vec3(.041,.035,.036)+.011*grain+texture(TEXTURE,UV*vec2(.020,.65)).rgb*.28;
 float title = (1.-smoothstep(.326,.363,UV.x))*smoothstep(.049,.084,UV.y)*(1.-smoothstep(.235,.251,UV.y));
 float tails = (1.-smoothstep(.328,.35,UV.x))*smoothstep(.207,.23,UV.y)*(1.-smoothstep(.29,.32,UV.y))*smoothstep(.08,.117,abs(UV.x-.177));
 art = mix(art,ink,max(max(title,tails),max(max(nav*(1.-smoothstep(.757,.84,UV.y)),foot),version)));
 float flame = sin(TIME*2.1)*.45+.55+sin(TIME*4.74)*.14;
 art += vec3(1.,.28,.035)*flame*.22*exp(-length((UV-vec2(.595,.672))*vec2(32.,39.)));
 COLOR = vec4(art,1.);
}
