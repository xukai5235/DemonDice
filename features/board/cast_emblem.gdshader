shader_type canvas_item;
render_mode unshaded;
void fragment(){
 vec2 center = UV - .5;
 vec2 source = vec2(.594,.541) + center*vec2(.163,.29);
 vec3 paint = texture(TEXTURE,source).rgb;
 COLOR = vec4(paint,1.-smoothstep(.315,.485,length(center)));
}
